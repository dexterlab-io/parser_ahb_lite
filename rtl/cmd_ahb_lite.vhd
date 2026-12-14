-- ======================================================================
--  DexterLab™
--  Copyright (c) DexterLab
--  Released as free example code for educational and non-commercial use.
--  No warranty is provided. Use at your own risk.
--  © 2026 DexterLab
-- ======================================================================
--  File: cmd_ahb_lite.vhd
--  Author: Dexter
--  Date: 2026-12-12
--  Version: 1.0
-- ======================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.cmd_cfg.all;
use work.cmd_cmd_pkg.all;
use work.cmd_math_pkg.all;

entity cmd_ahb_lite is
    port (
        clk     : in  std_logic;
        resetn  : in  std_logic;

        valid    : in  std_logic;
        ready    : out std_logic;

        cmd      : in  t_cmd_out;
        rsp_in   : in  t_rsp_out;
        rsp_out  : out t_rsp_in;

        haddr    : out std_logic_vector(C_ADDR_WIDTH-1 downto 0);
        htrans   : out std_logic_vector(1 downto 0);
        hwrite   : out std_logic;
        hsize    : out std_logic_vector(2 downto 0);
--        hburst   : out std_logic_vector(2 downto 0);
        hprot    : out std_logic_vector(3 downto 0);

        hwdata   : out std_logic_vector(C_DATA_WIDTH-1 downto 0);

        hrdata   : in  std_logic_vector(C_DATA_WIDTH-1 downto 0);

        hready   : in  std_logic;
        hresp    : in  std_logic
    );
end entity cmd_ahb_lite;

architecture rtl of cmd_ahb_lite is

	type t_state is (
		idle,
		wr_addr,
		wr_data,
		wr_resp,
		rd_addr,
		rd_data,
		rd_resp,
		err_drain
	);

    signal state_current : t_state := idle;
    signal state_next    : t_state := idle;

    type t_burst_kind is (BK_SINGLE, BK_INCR, BK_WRAP, BK_FIFO);
    signal s_burst_kind : t_burst_kind := BK_SINGLE;

    signal s_cmd_id_cur : std_logic_vector(C_ID_WIDTH-1 downto 0) := (others => '0');
    signal s_addr_start : std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');

    signal s_data_cur   : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');

    signal s_burst_len_cur : integer range 1 to 256 := 1;

    type t_burst_buf is array (0 to 255)
        of std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal s_burst_buf_cur : t_burst_buf := (others => (others => '0'));

    signal s_beat_bytes   : integer range 1 to 16 := C_DATA_WIDTH / 8;
    signal s_wrap_size    : integer range 0 to 4096 := 0;
    signal s_wrap_base    : std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');
    signal s_start_offset : integer range 0 to 4096 := 0;

    signal s_rd_valid : std_logic := '0';
    signal s_rd_last  : std_logic := '0';
    signal s_rd_data  : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');
    signal s_rd_id    : std_logic_vector(C_ID_WIDTH-1 downto 0) := (others => '0');

    signal s_wr_valid : std_logic := '0';
    signal s_wr_last  : std_logic := '0';
    signal s_wr_data  : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');
    signal s_wr_id    : std_logic_vector(C_ID_WIDTH-1 downto 0) := (others => '0');

    signal s_err_valid : std_logic := '0';
    signal s_err_code  : std_logic_vector(7 downto 0) := (others => '0');
    signal s_err_addr  : std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');
    signal s_err_beat  : std_logic_vector(7 downto 0) := (others => '0');
    signal s_err_id    : std_logic_vector(C_ID_WIDTH-1 downto 0) := (others => '0');

    signal s_ack      : std_logic := '0';
    signal s_cmd_done : std_logic := '0';

    signal s_cmd_is_write : std_logic := '0';

    signal s_ready     : std_logic := '0';
    signal s_ready_reg : std_logic := '0';

    signal s_timeout_cnt      : integer range 0 to C_MAX_AXI_TIMEOUT := 0;
    signal s_timeout          : std_logic := '0';
    signal s_timeout_recovery : std_logic := '0';

    signal s_4k_check_ok    : std_logic := '1';
    signal s_burst_check_ok : std_logic := '1';
    signal s_wstrb_ok       : std_logic := '1';

    signal s_haddr  : std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');
    signal s_htrans : std_logic_vector(1 downto 0) := "00";
    signal s_hwrite : std_logic := '0';
    signal s_hsize  : std_logic_vector(2 downto 0) := "010";
    signal s_hburst : std_logic_vector(2 downto 0) := "000";
    signal s_hprot  : std_logic_vector(3 downto 0) := (others => '0');

    signal s_hwdata : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');

    --------------------------------------------------------------------
    -- Refactoring new signals declaration
    --------------------------------------------------------------------
	signal s_addr_phase_addr	: std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');
	signal s_addr_phase_idx		: integer range 0 to 255 := 0;

	signal s_data_phase_addr	: std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');
	signal s_data_phase_idx		: integer range 0 to 255 := 0;

    signal s_resp : std_logic_vector(1 downto 0) := "00";


begin

    haddr  <= s_haddr;
    htrans <= s_htrans;
    hwrite <= s_hwrite;
    hsize  <= s_hsize;
--    hburst <= s_hburst;
    hprot  <= s_hprot;

    hwdata <= s_hwdata;

    ready  <= s_ready_reg;

    s_resp <= '0' & hresp;

    --------------------------------------------------------------------
    -- Boundary check
    --------------------------------------------------------------------
    boundary_check_proc : process(cmd)
        variable start_addr      : unsigned(C_ADDR_WIDTH-1 downto 0);
        variable end_addr        : unsigned(C_ADDR_WIDTH-1 downto 0);
        variable next_4k         : unsigned(C_ADDR_WIDTH-1 downto 0);
        variable burst_len_live  : integer;
        variable beat_bytes      : integer;
    begin
        s_4k_check_ok <= '1';

        if cmd.cmd_burst = '0' or cmd.cmd_fifo = '1' then
            s_4k_check_ok <= '1';
        else
            if cmd.cmd_len < 1 then
                burst_len_live := 1;
            elsif cmd.cmd_len > 256 then
                burst_len_live := 256;
            else
                burst_len_live := cmd.cmd_len;
            end if;

            beat_bytes := C_DATA_WIDTH / 8;

            start_addr := unsigned(cmd.cmd_addr);
            end_addr   := start_addr + to_unsigned(burst_len_live * beat_bytes, C_ADDR_WIDTH);
            next_4k    := next_4k_boundary(cmd.cmd_addr);

            if end_addr > next_4k then
                s_4k_check_ok <= '0';
            else
                s_4k_check_ok <= '1';
            end if;
        end if;
    end process;

    --------------------------------------------------------------------
    -- Burst semantic check
    --------------------------------------------------------------------
    burst_check_proc : process(cmd)
        variable burst_len_live : integer;
        variable beat_bytes     : integer;
        variable addr_int       : integer;
    begin
        s_burst_check_ok <= '1';

        if cmd.cmd_len < 1 then
            burst_len_live := 1;
        elsif cmd.cmd_len > 256 then
            burst_len_live := 256;
        else
            burst_len_live := cmd.cmd_len;
        end if;

        beat_bytes := C_DATA_WIDTH / 8;
        addr_int   := to_integer(unsigned(cmd.cmd_addr));

        if cmd.cmd_burst = '0' then
            s_burst_check_ok <= '1';
        elsif cmd.cmd_fifo = '1' then
            s_burst_check_ok <= '1';
        elsif (addr_int mod beat_bytes) /= 0 then
            s_burst_check_ok <= '0';
        elsif cmd.cmd_wrap = '1' then
            if not (burst_len_live = 4 or
                    burst_len_live = 8 or
                    burst_len_live = 16) then
                s_burst_check_ok <= '0';
            else
                s_burst_check_ok <= '1';
            end if;
        else
            s_burst_check_ok <= '1';
        end if;
    end process;

	--------------------------------------------------------------------
	-- WSTRB semantic check (solo per SINGLE write)
	--------------------------------------------------------------------
	wstrb_check_proc : process(cmd)
		variable beat_bytes : integer;
	begin
		-- Default: OK
		s_wstrb_ok <= '1';

		-- Solo SINGLE write (burst=0)
		if cmd.cmd_write = '1' and cmd.cmd_burst = '0' then

			beat_bytes := C_DATA_WIDTH / 8;

			case beat_bytes is
				when 1 =>
					-- 8-bit bus: qualsiasi strobe è valido
					s_wstrb_ok <= '1';

				when 2 =>
					-- 16-bit bus
					if cmd.cmd_wstrb /= "0011" then
						s_wstrb_ok <= '0';
					end if;

				when 4 =>
					-- 32-bit bus: determina la dimensione SOLO dal pattern WSTRB

					-- BYTE: un solo bit a 1
					if    (cmd.cmd_wstrb = "0001") or
						(cmd.cmd_wstrb = "0010") or
						(cmd.cmd_wstrb = "0100") or
						(cmd.cmd_wstrb = "1000") then
						s_wstrb_ok <= '1';

					-- HALFWORD: due bit contigui
					elsif (cmd.cmd_wstrb = "0011") or
						(cmd.cmd_wstrb = "0110") or
						(cmd.cmd_wstrb = "1100") then
						s_wstrb_ok <= '1';

					-- WORD: tutti e quattro i bit
					elsif (cmd.cmd_wstrb = "1111") then
						s_wstrb_ok <= '1';

					else
						-- pattern non valido
						s_wstrb_ok <= '0';
					end if;

				when others =>
					s_wstrb_ok <= '0';
			end case;

		else
			-- Non è SINGLE write → nessun check
			s_wstrb_ok <= '1';
		end if;
	end process;

    --------------------------------------------------------------------
    -- Timeout management (AHB FULL)
    --------------------------------------------------------------------
    fsm_sync_timeout_proc : process(clk, resetn)
    begin
        if resetn = '0' then
            s_timeout_cnt      <= 0;
            s_timeout          <= '0';
            s_timeout_recovery <= '0';

        elsif rising_edge(clk) then

			if state_current = wr_addr or
			state_current = wr_data or
			state_current = rd_addr or
			state_current = rd_data then

				if hready = '1' then
					s_timeout_cnt <= 0;
					s_timeout     <= '0';

				elsif s_timeout_cnt < C_MAX_AXI_TIMEOUT and s_timeout = '0' then
					s_timeout_cnt <= s_timeout_cnt + 1;
					s_timeout     <= '0';

				elsif s_timeout_cnt = C_MAX_AXI_TIMEOUT then
					s_timeout_cnt <= 0;
					s_timeout     <= '1';

				else
					s_timeout_cnt <= 0;
					s_timeout     <= '0';
				end if;

			else

				s_timeout_cnt <= 0;
				s_timeout     <= '0';

			end if;

			if s_timeout_cnt = C_MAX_AXI_TIMEOUT then
				s_timeout_recovery <= '1';
			elsif state_current = wr_resp then
				s_timeout_recovery <= '0';
			elsif state_current = rd_resp then
				s_timeout_recovery <= '0';
			end if;
        end if;
    end process;


	--------------------------------------------------------------------
	-- PROCESSO 2: Command Context Latch
	--------------------------------------------------------------------
	cmd_latch_proc : process(clk, resetn)
		variable v_len        : integer;
		variable beat_bytes   : integer;
		variable wrap_mask    : unsigned(C_ADDR_WIDTH-1 downto 0);
		variable wrap_base_u  : unsigned(C_ADDR_WIDTH-1 downto 0);
		variable addr_u       : unsigned(C_ADDR_WIDTH-1 downto 0);
	begin
		if resetn = '0' then

			s_cmd_id_cur    <= (others => '0');
			s_addr_start    <= (others => '0');
			s_data_cur      <= (others => '0');

			s_burst_len_cur <= 1;
			s_burst_buf_cur <= (others => (others => '0'));

			s_cmd_is_write  <= '0';

			s_burst_kind    <= BK_SINGLE;
			s_beat_bytes    <= C_DATA_WIDTH / 8;
			s_wrap_size     <= 0;
			s_wrap_base     <= (others => '0');
			s_start_offset  <= 0;

		elsif rising_edge(clk) then

			----------------------------------------------------------------
			-- Latch del comando (solo in IDLE)
			----------------------------------------------------------------
			if state_current = idle and valid = '1' and s_ready = '1' then

				if s_4k_check_ok = '1' and s_burst_check_ok = '1' and s_wstrb_ok = '1' then

					v_len := cmd.cmd_len;
					if v_len < 1 then
						v_len := 1;
					elsif v_len > 256 then
						v_len := 256;
					end if;

					s_burst_len_cur <= v_len;
					beat_bytes := C_DATA_WIDTH / 8;
					s_beat_bytes <= beat_bytes;

					s_cmd_is_write <= cmd.cmd_write;
					s_cmd_id_cur   <= std_logic_vector(cmd.cmd_id);
					s_addr_start   <= std_logic_vector(cmd.cmd_addr);
					s_data_cur     <= cmd.cmd_data(0);

					s_burst_buf_cur <= (others => (others => '0'));
					if v_len > 1 then
						for i in 0 to v_len-1 loop
							s_burst_buf_cur(i) <= cmd.cmd_data(i);
						end loop;
					end if;

					if cmd.cmd_burst = '0' then
						s_burst_kind <= BK_SINGLE;
					elsif cmd.cmd_fifo = '1' then
						s_burst_kind <= BK_FIFO;
					elsif cmd.cmd_wrap = '1' then
						s_burst_kind <= BK_WRAP;
					else
						s_burst_kind <= BK_INCR;
					end if;

					if cmd.cmd_wrap = '1' then
						s_wrap_size <= v_len * beat_bytes;

						wrap_mask   := not to_unsigned((v_len * beat_bytes) - 1, C_ADDR_WIDTH);
						addr_u      := unsigned(cmd.cmd_addr);
						wrap_base_u := addr_u and wrap_mask;

						s_wrap_base    <= std_logic_vector(wrap_base_u);
						s_start_offset <= to_integer(addr_u - wrap_base_u);
					else
						s_wrap_size    <= 0;
						s_wrap_base    <= (others => '0');
						s_start_offset <= 0;
					end if;


				end if;
			end if;

		end if;
	end process;

	addr_phase_proc : process(clk, resetn)

		variable offset     : integer;
		variable next_addr  : unsigned(C_ADDR_WIDTH-1 downto 0);

	begin

		if resetn = '0' then

			s_addr_phase_addr <= (others => '0');
			s_addr_phase_idx  <= 0;

		elsif rising_edge(clk) then

			----------------------------------------------------------------
			-- Init command
			----------------------------------------------------------------
			if state_current = idle and valid = '1' and s_ready = '1' then

				if s_4k_check_ok = '1' and
				s_burst_check_ok = '1' and
				s_wstrb_ok = '1' then

					s_addr_phase_addr <= std_logic_vector(cmd.cmd_addr);
					s_addr_phase_idx  <= 0;

				end if;

			end if;

			----------------------------------------------------------------
			-- First address accepted
			----------------------------------------------------------------
			if (state_current = wr_addr or state_current = rd_addr) and
			hready = '1' then

				if s_burst_len_cur > 1 then

					case s_burst_kind is

						when BK_INCR =>

							next_addr :=
								unsigned(s_addr_phase_addr) +
								to_unsigned(s_beat_bytes, C_ADDR_WIDTH);

							s_addr_phase_addr <= std_logic_vector(next_addr);

						when BK_WRAP =>

							offset := s_start_offset + s_beat_bytes;

							if s_wrap_size > 0 then
								offset := offset mod s_wrap_size;
							end if;

							next_addr :=
								unsigned(s_wrap_base) +
								to_unsigned(offset, C_ADDR_WIDTH);

							s_addr_phase_addr <= std_logic_vector(next_addr);

						when others =>
							null;

					end case;

					s_addr_phase_idx <= 1;

				end if;

			end if;

			----------------------------------------------------------------
			-- Remaining address phases
			----------------------------------------------------------------
			if (state_current = wr_data or state_current = rd_data) and
			hready = '1' then

				if s_burst_len_cur > 1 and
				s_addr_phase_idx < s_burst_len_cur - 1 then

					case s_burst_kind is

						when BK_INCR =>

							next_addr :=
								unsigned(s_addr_phase_addr) +
								to_unsigned(s_beat_bytes, C_ADDR_WIDTH);

							s_addr_phase_addr <= std_logic_vector(next_addr);

						when BK_WRAP =>

							offset :=
								s_start_offset +
								(s_addr_phase_idx + 1) * s_beat_bytes;

							if s_wrap_size > 0 then
								offset := offset mod s_wrap_size;
							else
								offset := 0;
							end if;

							next_addr :=
								unsigned(s_wrap_base) +
								to_unsigned(offset, C_ADDR_WIDTH);

							s_addr_phase_addr <= std_logic_vector(next_addr);

						when others =>
							null;

					end case;

					s_addr_phase_idx <= s_addr_phase_idx + 1;

				end if;

			end if;

		end if;

	end process;

	data_phase_proc : process(clk, resetn)
	begin

		if resetn = '0' then

			s_data_phase_addr <= (others => '0');
			s_data_phase_idx  <= 0;

		elsif rising_edge(clk) then

			------------------------------------------------------------
			-- Init command
			------------------------------------------------------------
			if state_current = idle and
			valid = '1' and
			s_ready = '1' then

				if s_4k_check_ok = '1' and
				s_burst_check_ok = '1' and
				s_wstrb_ok = '1' then

					s_data_phase_addr <= std_logic_vector(cmd.cmd_addr);
					s_data_phase_idx  <= 0;

				end if;

			end if;

			------------------------------------------------------------
			-- Data phase completed
			------------------------------------------------------------
			if (state_current = wr_data or
				state_current = rd_data) and
				hready = '1' and
				s_resp = "00" then

				if s_data_phase_idx < s_burst_len_cur - 1 then

					s_data_phase_addr <= s_addr_phase_addr;
					s_data_phase_idx  <= s_data_phase_idx + 1;

				end if;

			end if;

		end if;

	end process;

	rd_capture_proc : process(clk, resetn)
	begin

		if resetn = '0' then

			s_rd_valid <= '0';
			s_rd_last  <= '0';
			s_rd_data  <= (others => '0');
			s_rd_id    <= (others => '0');

		elsif rising_edge(clk) then

			s_rd_valid <= '0';
			s_rd_last  <= '0';

			if state_current = rd_data and
			hready = '1' and
			s_resp = "00" then

				s_rd_valid <= '1';

				if s_data_phase_idx = s_burst_len_cur - 1 then
					s_rd_last <= '1';
				end if;

				s_rd_data <= hrdata;
				s_rd_id   <= s_cmd_id_cur;

			end if;

		end if;

	end process;

	--------------------------------------------------------------------
    -- PROCESSO 1: Registro di stato
    --------------------------------------------------------------------
    fsm_sync_state_proc : process(clk, resetn)
    begin
        if resetn = '0' then
            state_current <= idle;
        elsif rising_edge(clk) then
            state_current <= state_next;
        end if;
    end process;

	--------------------------------------------------------------------
	-- PROCESSO 3A: Next-state FSM (VERSIONE FINALE CORRETTA)
	--------------------------------------------------------------------
	fsm_next_proc : process(
		state_current,
		valid,
		cmd,
		s_4k_check_ok,
		s_burst_check_ok,
		s_wstrb_ok,
		s_burst_len_cur,
		s_data_phase_idx,
		hready,
		s_resp,
		s_timeout,
		s_timeout_recovery,
		s_cmd_is_write
	)
	begin
		state_next <= state_current;

		case state_current is

			----------------------------------------------------------------
			-- IDLE → WR_ADDR / RD_ADDR oppure ERR_DRAIN
			----------------------------------------------------------------
			when idle =>

				if valid = '1' then

					-- ERRORE PRE-BUS (BOUNDARY, BURST, WSTRB)
					if s_4k_check_ok = '0' or
					s_burst_check_ok = '0' or
					s_wstrb_ok = '0' then

						state_next <= err_drain;

					-- COMANDO OKAY → vai a ADDR
					else
						if cmd.cmd_write = '1' then
							state_next <= wr_addr;
						else
							state_next <= rd_addr;
						end if;
					end if;

				end if;


			----------------------------------------------------------------
			-- WRITE ADDRESS → WRITE DATA
			----------------------------------------------------------------
			when wr_addr =>
				if s_timeout = '1' then
						state_next <= err_drain;
				elsif hready = '1' then
					state_next <= wr_data;
				end if;


			----------------------------------------------------------------
			-- WRITE DATA
			----------------------------------------------------------------
			when wr_data =>

				-- TIMEOUT → errore
				if s_timeout = '1' then
					state_next <= wr_resp;

				elsif hready = '1' then

					-- ERRORE BUS → errore
					if s_resp /= "00" then
						state_next <= wr_resp;

					-- FINE BURST OKAY → percorso OKAY
					elsif s_data_phase_idx = s_burst_len_cur - 1 then
						state_next <= wr_resp;

					end if;
				end if;


			----------------------------------------------------------------
			-- READ ADDRESS → READ DATA
			----------------------------------------------------------------
			when rd_addr =>
				if s_timeout = '1' then
						state_next <= err_drain;
				elsif hready = '1' then
					state_next <= rd_data;
				end if;


			----------------------------------------------------------------
			-- READ DATA
			----------------------------------------------------------------
			when rd_data =>

				-- TIMEOUT → errore
				if s_timeout = '1' then
					state_next <= rd_resp;

				elsif hready = '1' then

					-- ERRORE BUS → errore
					if s_resp /= "00" then
						state_next <= rd_resp;

					-- FINE BURST OKAY → percorso OKAY
					elsif s_data_phase_idx = s_burst_len_cur - 1 then
						state_next <= rd_resp;

					end if;
				end if;


			----------------------------------------------------------------
			-- ERR_DRAIN → transizione neutra verso RESP_ERR
			----------------------------------------------------------------
			when err_drain =>
				if s_cmd_is_write = '1' then
					state_next <= wr_resp;
				else
					state_next <= rd_resp;
				end if;

			----------------------------------------------------------------
			-- WRITE RESP OKAY → IDLE
			----------------------------------------------------------------
			when wr_resp =>
				state_next <= idle;

			----------------------------------------------------------------
			-- READ RESP OKAY → IDLE
			----------------------------------------------------------------
			when rd_resp =>
				state_next <= idle;

			when others =>
				state_next <= idle;

		end case;
	end process;

	--------------------------------------------------------------------
	-- PROCESSO 3B: Drive AHB (VERSIONE FINALE CON ERR_DRAIN + *_RESP_ERR)
	--------------------------------------------------------------------
	ahb_out_proc : process(
		state_current,
		cmd,
		s_cmd_is_write,
		s_addr_phase_addr,
		s_addr_start,
		s_burst_len_cur,
		s_burst_kind,
		s_data_phase_idx,
		s_burst_buf_cur,
		s_data_cur,
		s_wstrb_ok
	)
		variable v_hburst   : std_logic_vector(2 downto 0);
		variable v_haddr    : std_logic_vector(C_ADDR_WIDTH-1 downto 0);
		variable v_hsize    : std_logic_vector(2 downto 0);
		variable w          : std_logic_vector((C_DATA_WIDTH/8)-1 downto 0);
		variable first      : integer := -1;
		variable last       : integer := -1;
		variable w_nonzero  : boolean;
	begin
		s_ready <= '0';

		----------------------------------------------------------------
		-- HADDR / HSIZE base
		----------------------------------------------------------------
		if cmd.cmd_write = '0' then
			v_haddr := s_addr_phase_addr;
			v_hsize := "010";
		else
			v_haddr := s_addr_phase_addr;
			v_hsize := "010";
		end if;

		----------------------------------------------------------------
		-- WSTRB override (solo WSTRB_WRITE)
		----------------------------------------------------------------
		w := cmd.cmd_wstrb;
		w_nonzero := false;
		for j in 0 to (C_DATA_WIDTH/8)-1 loop
			if w(j) = '1' then
				w_nonzero := true;
			end if;
		end loop;

		if (cmd.cmd_write = '1') and
		(cmd.cmd_burst = '0') and
		w_nonzero and
		(s_wstrb_ok = '1') then

			first := -1;
			last  := -1;

			for j in 0 to (C_DATA_WIDTH/8)-1 loop
				if w(j) = '1' then
					if first = -1 then
						first := j;
					end if;
					last := j;
				end if;
			end loop;

			if (last = first) then
				v_hsize := "000"; -- BYTE
				v_haddr := std_logic_vector(unsigned(cmd.cmd_addr) + to_unsigned(first, C_ADDR_WIDTH));

			elsif (last = first + 1) then
				v_hsize := "001"; -- HALFWORD
				v_haddr := std_logic_vector(unsigned(cmd.cmd_addr) + to_unsigned(first, C_ADDR_WIDTH));

			elsif (last = first + 3) then
				v_hsize := "010"; -- WORD
				v_haddr := std_logic_vector(cmd.cmd_addr);

			else
				v_hsize := cmd.cmd_size;
				v_haddr := s_addr_phase_addr;
			end if;
		end if;

		----------------------------------------------------------------
		-- Drive segnali AHB base
		----------------------------------------------------------------
		s_haddr  <= v_haddr;
		s_hwrite <= s_cmd_is_write;
		s_hsize  <= v_hsize;
		s_hprot  <= cmd.cmd_prot & '0';

		----------------------------------------------------------------
		-- BURST
		----------------------------------------------------------------
		v_hburst := "000";
		case s_burst_kind is
			when BK_SINGLE => v_hburst := "000";
			when BK_FIFO   =>
				if s_burst_len_cur = 4 then v_hburst := "011";		-- INCR4
				elsif s_burst_len_cur = 8 then v_hburst := "101";	-- INCR8
				elsif s_burst_len_cur = 16 then v_hburst := "111";	-- INCR16
				else v_hburst := "001";								-- INCR
				end if;
			when BK_INCR   =>
				if s_burst_len_cur = 4 then v_hburst := "011";		-- INCR4
				elsif s_burst_len_cur = 8 then v_hburst := "101";	-- INCR8
				elsif s_burst_len_cur = 16 then v_hburst := "111";	-- INCR16
				else v_hburst := "001";								-- INCR
				end if;
			when BK_WRAP   =>
				if s_burst_len_cur = 4 then v_hburst := "010";		-- WRAP4
				elsif s_burst_len_cur = 8 then v_hburst := "100";	-- WRAP8
				elsif s_burst_len_cur = 16 then v_hburst := "110";	-- WRAP16
				else v_hburst := "001";								-- INCR
				end if;
		end case;
		s_hburst <= v_hburst;

		----------------------------------------------------------------
		-- HTRANS + HWDATA
		----------------------------------------------------------------
		s_htrans <= "00";
		s_hwdata <= (others => '0');

		case state_current is

			----------------------------------------------------------------
			-- IDLE: master pronto, nessun trasferimento
			----------------------------------------------------------------
			when idle =>
				s_ready   <= '1';
				s_htrans  <= "00";

			----------------------------------------------------------------
			-- WRITE ADDRESS
			----------------------------------------------------------------
			when wr_addr =>
				s_hwrite <= '1';
				s_htrans <= "10"; -- NONSEQ

			----------------------------------------------------------------
			-- WRITE DATA
			----------------------------------------------------------------
			when wr_data =>
				s_hwrite <= '1';

				if s_burst_len_cur = 1 then
					s_htrans <= "00";
				elsif s_data_phase_idx < s_burst_len_cur - 1 then
					s_htrans <= "11";
				else
					s_htrans <= "00";
				end if;

				-- Dato write
				if s_burst_len_cur = 1 then
					s_hwdata <= s_data_cur;
				else
					s_hwdata <= s_burst_buf_cur(s_data_phase_idx);
				end if;

			----------------------------------------------------------------
			-- WRITE RESP OKAY: nessun nuovo trasferimento
			----------------------------------------------------------------
			when wr_resp =>
				s_htrans <= "00";

			----------------------------------------------------------------
			-- READ ADDRESS
			----------------------------------------------------------------
			when rd_addr =>
				s_hwrite <= '0';
				s_htrans <= "10"; -- NONSEQ

			----------------------------------------------------------------
			-- READ DATA
			----------------------------------------------------------------
			when rd_data =>
				s_hwrite <= '0';

				if s_burst_len_cur = 1 then
					s_htrans <= "00";
				elsif s_data_phase_idx < s_burst_len_cur - 1 then
					s_htrans <= "11";
				else
					s_htrans <= "00";
				end if;

			----------------------------------------------------------------
			-- READ RESP OKAY: nessun nuovo trasferimento
			----------------------------------------------------------------
			when rd_resp =>
				s_htrans <= "00";

			----------------------------------------------------------------
			-- ERR_DRAIN: nessun nuovo trasferimento, solo IDLE
			----------------------------------------------------------------
			when err_drain =>
				s_htrans <= "00";

			when others =>
				s_htrans <= "00";

		end case;
	end process;



	--------------------------------------------------------------------
	-- READY verso parser (VERSIONE FINALE)
	--------------------------------------------------------------------
	ready_proc : process(clk, resetn)
	begin
		if resetn = '0' then
			s_ready_reg <= '0';

		elsif rising_edge(clk) then

			-- Pronto SOLO in IDLE
			if state_current = idle then
				s_ready_reg <= '1';
			else
				s_ready_reg <= '0';
			end if;

		end if;
	end process;

	--------------------------------------------------------------------
	-- LOG WRITE verso parser (burst + single) - VERSIONE CORRETTA
	--------------------------------------------------------------------
	wr_copy_proc : process(clk, resetn)
	begin
		if resetn = '0' then
			s_wr_valid <= '0';
			s_wr_last  <= '0';
			s_wr_data  <= (others => '0');
			s_wr_id    <= (others => '0');

		elsif rising_edge(clk) then
			-- default: nessun beat
			s_wr_valid <= '0';
			s_wr_last  <= '0';

			----------------------------------------------------------------
			-- SINGLE WRITE (solo se OKAY)
			----------------------------------------------------------------
			if state_current = wr_data and
			s_cmd_is_write = '1' and
			s_burst_len_cur = 1 and
			hready = '1' and
			s_resp = "00" then

				s_wr_valid <= '1';
				s_wr_last  <= '1';
				s_wr_data  <= s_data_cur;      -- dato singolo
				s_wr_id    <= s_cmd_id_cur;

			----------------------------------------------------------------
			-- BURST WRITE (FIFO / INCR / WRAP) - solo beat OKAY
			----------------------------------------------------------------
			elsif state_current = wr_data and
				s_cmd_is_write = '1' and
				s_burst_len_cur > 1 and
				hready = '1' and
				s_resp = "00" then

				s_wr_valid <= '1';

				if s_data_phase_idx = s_burst_len_cur - 1 then
					s_wr_last <= '1';
				else
					s_wr_last <= '0';
				end if;

				-- dato corrente di burst
				s_wr_data <= s_burst_buf_cur(s_data_phase_idx);
				s_wr_id   <= s_cmd_id_cur;

			end if;
		end if;
	end process;


	fsm_sync_resp_proc : process(clk, resetn)

		variable w_nonzero : boolean;

	begin

		if resetn = '0' then

			s_err_valid <= '0';

			s_err_code <= std_logic_vector(to_unsigned(48,8));
			s_err_addr <= (others => '0');
			s_err_beat <= (others => '0');
			s_err_id   <= (others => '0');

			s_ack      <= '0';
			s_cmd_done <= '0';

		elsif rising_edge(clk) then

			------------------------------------------------------------
			-- default
			------------------------------------------------------------
			s_err_valid <= '0';
			s_ack       <= '0';
			s_cmd_done  <= '0';

			------------------------------------------------------------
			-- FASE 1
			-- Acquisizione risultato comando
			------------------------------------------------------------

			--
			-- TIMEOUT
			--
			if s_timeout = '1' then

				s_err_code <= std_logic_vector(to_unsigned(52,8));

				s_err_addr <= s_data_phase_addr;
				s_err_beat <= std_logic_vector(to_unsigned(s_data_phase_idx,8));
				s_err_id   <= s_cmd_id_cur;

			------------------------------------------------------------
			-- BOUNDARY_ERR
			------------------------------------------------------------
			elsif state_current = idle and
				valid = '1' and
				s_ready = '1' and
				s_4k_check_ok = '0' then

				s_err_code <= std_logic_vector(to_unsigned(54,8));

				s_err_addr <= std_logic_vector(cmd.cmd_addr);
				s_err_beat <= (others => '0');
				s_err_id   <= std_logic_vector(cmd.cmd_id);

			------------------------------------------------------------
			-- BURST_ERR
			------------------------------------------------------------
			elsif state_current = idle and
				valid = '1' and
				s_ready = '1' and
				s_burst_check_ok = '0' then

				s_err_code <= std_logic_vector(to_unsigned(55,8));

				s_err_addr <= std_logic_vector(cmd.cmd_addr);
				s_err_beat <= (others => '0');
				s_err_id   <= std_logic_vector(cmd.cmd_id);

			------------------------------------------------------------
			-- WSTRB_ERR
			------------------------------------------------------------
			elsif state_current = idle and
				valid = '1' and
				s_ready = '1' and
				cmd.cmd_write = '1' and
				cmd.cmd_burst = '0' then

				w_nonzero := false;

				for j in 0 to (C_DATA_WIDTH/8)-1 loop
					if cmd.cmd_wstrb(j) = '1' then
						w_nonzero := true;
					end if;
				end loop;

				if w_nonzero and (s_wstrb_ok = '0') then

					s_err_code <= std_logic_vector(to_unsigned(57,8));

					s_err_addr <= std_logic_vector(cmd.cmd_addr);
					s_err_beat <= (others => '0');
					s_err_id   <= std_logic_vector(cmd.cmd_id);

				end if;

			------------------------------------------------------------
			-- HRESP ERROR
			------------------------------------------------------------
			elsif (state_current = wr_data or state_current = rd_data) and
				hready = '1' and
				s_resp /= "00" then

				s_err_addr <= s_data_phase_addr;
				s_err_beat <= std_logic_vector(to_unsigned(s_data_phase_idx,8));
				s_err_id   <= s_cmd_id_cur;

				case s_resp is
					when "01" =>
						s_err_code <= std_logic_vector(to_unsigned(49,8));

					when "10" =>
						s_err_code <= std_logic_vector(to_unsigned(50,8));

					when "11" =>
						s_err_code <= std_logic_vector(to_unsigned(51,8));

					when others =>
						s_err_code <= std_logic_vector(to_unsigned(48,8));
				end case;

			------------------------------------------------------------
			-- FINE COMANDO OKAY
			------------------------------------------------------------
			elsif (state_current = wr_data or state_current = rd_data) and
				hready = '1' and
				s_resp = "00" and
				s_data_phase_idx  = s_burst_len_cur - 1 then

				s_err_code <= std_logic_vector(to_unsigned(48,8));

				s_err_addr <= s_data_phase_addr;
				s_err_beat <= std_logic_vector(to_unsigned(s_data_phase_idx ,8));
				s_err_id   <= s_cmd_id_cur;

			end if;

			------------------------------------------------------------
			-- FASE 2
			-- Pubblicazione risultato verso parser
			------------------------------------------------------------
			if state_current = wr_resp or
			state_current = rd_resp then

				s_err_valid <= '1';

				s_ack       <= '1';
				s_cmd_done  <= '1';

			end if;

		end if;

	end process;


    --------------------------------------------------------------------
    -- Uscite verso wrapper: RECORD rsp
    --------------------------------------------------------------------
    rsp_out.rsp_valid <= s_rd_valid when s_cmd_is_write = '0'
                         else s_wr_valid when s_cmd_is_write = '1'
                         else '0';

    rsp_out.rsp_last  <= s_rd_last  when s_cmd_is_write = '0'
                         else s_wr_last;

    rsp_out.rsp_data  <= s_rd_data  when s_cmd_is_write = '0'
                         else s_wr_data;

    rsp_out.rsp_id    <= s_rd_id    when s_cmd_is_write = '0'
                         else s_wr_id;

    rsp_out.rsp_end_cmd   <= s_cmd_done;
    rsp_out.rsp_err_valid <= s_err_valid;
    rsp_out.rsp_err_code  <= s_err_code;
    rsp_out.rsp_err_addr  <= s_err_addr;
    rsp_out.rsp_err_beat  <= s_err_beat;
    rsp_out.rsp_err_id    <= s_err_id;

end architecture rtl;
