-- ======================================================================
--  DexterLab™
--  Copyright (c) DexterLab
--  Released as free example code for educational and non-commercial use.
--  No warranty is provided. Use at your own risk.
--  © 2026 DexterLab
-- ======================================================================
--  File: ahb_lite_slave.vhd
--  Author: Dexter
--  Date: 2026-11-19
--  Version: 1.0
-- ======================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ahb_lite_slave is
    port (
        clk        : in  std_logic;
        resetn     : in  std_logic;
        interrupts : out std_logic_vector(7 downto 0);

        -- AHB inputs
        haddr      : in  std_logic_vector(31 downto 0);
        htrans     : in  std_logic_vector(1 downto 0);
        hwrite     : in  std_logic;
        hsize      : in  std_logic_vector(2 downto 0);
        hprot      : in  std_logic_vector(3 downto 0);
        hwdata     : in  std_logic_vector(31 downto 0);

        -- AHB outputs
        hrdata     : out std_logic_vector(31 downto 0);
        hready     : out std_logic;
        hresp      : out std_logic
    );
end entity;

architecture rtl of ahb_lite_slave is

	type t_ahb_state is (
		IDLE,
		WR_BURST,
		RD_WAIT,
		RD_BURST
	);
	signal state_current		: t_ahb_state := IDLE;
	signal state_next			: t_ahb_state := IDLE;

	-- segnali registrati
	signal s_addr				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_write				: std_logic := '0';
	signal s_size				: std_logic_vector(2 downto 0) := (others => '0');

	signal s_dec_ram			: std_logic := '0';
	signal s_dec_reg			: std_logic := '0';
	signal s_dec_fifo_in		: std_logic := '0';
	signal s_dec_fifo_out		: std_logic := '0';
	signal s_dec_test_error		: std_logic_vector(2 downto 0) := (others => '0');
	signal s_dec_error			: std_logic := '0';

	signal s_is_ram				: std_logic := '0';
	signal s_is_reg				: std_logic := '0';
	signal s_is_fifo_in			: std_logic := '0';
	signal s_is_fifo_out		: std_logic := '0';
	signal s_is_test_error		: std_logic_vector(2 downto 0) := (others => '0');

	signal s_endpoint_error		: std_logic := '0';
	signal s_first_beat			: std_logic;

	-- REGISTRI
	signal s_reg0				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg1				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg2				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg3				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg4				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg5				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg6				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg7				: std_logic_vector(31 downto 0) := (others => '0');
	signal s_reg_rdata			: std_logic_vector(31 downto 0) := (others => '0');

	-- RAM
	signal s_ram_addr			: unsigned(9 downto 0) := (others => '0');
	signal s_ram_cs				: std_logic := '0';
	signal s_ram_we				: std_logic := '0';
	signal s_ram_wstrb			: std_logic_vector(3 downto 0) := (others => '0');
	signal s_ram_din			: std_logic_vector(31 downto 0) := (others => '0');
	signal s_ram_dout			: std_logic_vector(31 downto 0);
	signal s_ram_rdata			: std_logic_vector(31 downto 0) := (others => '0');

	-- FIFO IN/OUT
	signal s_fifo_in_valid		: std_logic := '0';
	signal s_fifo_in_data		: std_logic_vector(31 downto 0) := (others => '0');
	signal s_fifo_in_ready		: std_logic;
	signal s_fifo_out_ready		: std_logic := '0';
	signal s_fifo_out_valid		: std_logic;
	signal s_fifo_out_data		: std_logic_vector(31 downto 0);
	signal s_fifo_rdata			: std_logic_vector(31 downto 0) := (others => '0');
	signal s_fifo_error			: std_logic := '0';

	signal s_ready				: std_logic := '1';
	signal s_resp				: std_logic := '0';
	signal s_rdata				: std_logic_vector(31 downto 0) := (others => '0');


begin

    hready     <= s_ready;
    hresp      <= s_resp;
    hrdata     <= s_rdata;
    interrupts <= (others => '0');

	ahb_dec_proc : process(haddr)
	begin
		----------------------------------------------------------
		-- DECODINF ENDPOINTS
		----------------------------------------------------------
		if unsigned(haddr) >= x"00001000" and unsigned(haddr) <= x"00002FFF" then
			s_dec_ram			<= '1';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= (others => '0');
			s_dec_error			<= '0';
		elsif unsigned(haddr) >= x"00000000" and unsigned(haddr) <= x"0000001F" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '1';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= (others => '0');
			s_dec_error			<= '0';
		elsif haddr = x"00003000" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '1';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= (others => '0');
			s_dec_error			<= '0';
		elsif haddr = x"00003100" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '1';
			s_dec_test_error	<= (others => '0');
			s_dec_error			<= '0';
		elsif haddr = x"00003100" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '1';
			s_dec_test_error	<= (others => '0');
			s_dec_error			<= '0';
		elsif haddr = x"00004000" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= "100";
			s_dec_error			<= '0';
		elsif haddr = x"00004004" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= "101";
			s_dec_error			<= '0';
		elsif haddr = x"00004008" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= "110";
			s_dec_error			<= '0';
		elsif haddr = x"0000400C" then
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= "111";
			s_dec_error			<= '0';
		else
			s_dec_ram			<= '0';
			s_dec_reg			<= '0';
			s_dec_fifo_in		<= '0';
			s_dec_fifo_out		<= '0';
			s_dec_test_error	<= (others => '0');
			s_dec_error			<= '1';
		end if;
	end process;

	----------------------------------------------------------------------
	-- Registrazione segnali bus
	----------------------------------------------------------------------
	ahb_reg_proc : process(clk, resetn)
	begin

		if resetn = '0' then
			s_addr				<= (others => '0');
			s_write				<= '0';
			s_size				<= (others => '0');

			s_is_ram			<= '0';
			s_is_reg			<= '0';
			s_is_fifo_in		<= '0';
			s_is_fifo_out		<= '0';
			s_is_test_error		<= (others => '0');

			s_first_beat		<= '0';

		elsif rising_edge(clk) then

			--------------------------------------------------------------
			-- ADDRESS PHASE
			--------------------------------------------------------------
			if htrans = "10" or htrans = "11" then
				s_addr				<= haddr;
				s_write				<= hwrite;
				s_size				<= hsize;

				s_is_ram			<= s_dec_ram;
				s_is_reg			<= s_dec_reg;
				s_is_fifo_in		<= s_dec_fifo_in;
				s_is_fifo_out		<= s_dec_fifo_out;
				s_is_test_error		<= s_dec_test_error;

			end if;

			--------------------------------------------------------------
			-- FIRST WRITE BEAT
			--------------------------------------------------------------
			if htrans = "10" then
				s_first_beat <= '1';
			else
				s_first_beat <= '0';
			end if;

		end if;

	end process;

	ahb_endpoint_check_proc : process(
		state_current,
		s_is_ram,
		s_is_reg,
		s_is_fifo_in,
		s_is_fifo_out,
		s_dec_ram,
		s_dec_reg,
		s_dec_fifo_in,
		s_dec_fifo_out
	)
	begin

		s_endpoint_error <= '0';

		if state_current /= IDLE then

			if s_is_ram   /= s_dec_ram      or
			s_is_reg      /= s_dec_reg      or
			s_is_fifo_in  /= s_dec_fifo_in  or
			s_is_fifo_out /= s_dec_fifo_out or
			s_is_test_error /= s_dec_test_error then

				s_endpoint_error <= '1';

			end if;

		end if;

	end process;



	----------------------------------------------------------------------
    -- FSM stato
    ----------------------------------------------------------------------
    fsm_state_reg_proc : process(clk, resetn)
    begin
        if resetn = '0' then
            state_current <= IDLE;
        elsif rising_edge(clk) then
            state_current <= state_next;
        end if;
    end process fsm_state_reg_proc;

	----------------------------------------------------------------------
	-- FSM next-state
	----------------------------------------------------------------------
	fsm_next_state_proc : process(
		state_current,
		htrans,
		hwrite,
		s_dec_ram,
		s_dec_test_error
	)
	begin

		case state_current is
			when IDLE =>
				if htrans = "10" then
					if hwrite = '1' then
						state_next <= WR_BURST;
					elsif s_dec_ram = '1' then
						state_next <= RD_WAIT;
					else
						state_next <= RD_BURST;
					end if;
				else
					state_next <= IDLE;
				end if;
			when WR_BURST =>

				if htrans = "00" then
					state_next <= IDLE;
				else
					state_next <= WR_BURST;
				end if;

			when RD_WAIT =>

				state_next <= RD_BURST;

			when RD_BURST =>

				if htrans = "00" then
					state_next <= IDLE;
				elsif s_dec_ram = '1' then
					state_next <= RD_WAIT;
				else
					state_next <= RD_BURST;
				end if;

			when others =>
				state_next <= IDLE;

		end case;

	end process;



	----------------------------------------------------------------------
	-- REGISTER BANK WRITE
	----------------------------------------------------------------------
	reg_write_proc : process(clk, resetn)
	begin

		if resetn = '0' then

			s_reg0 <= (others => '0');
			s_reg1 <= (others => '0');
			s_reg2 <= (others => '0');
			s_reg3 <= (others => '0');
			s_reg4 <= (others => '0');
			s_reg5 <= (others => '0');
			s_reg6 <= (others => '0');
			s_reg7 <= (others => '0');

		elsif rising_edge(clk) then

			if state_current = WR_BURST and s_is_reg = '1' then

				if s_first_beat = '1' or htrans = "11" then
					case haddr(4 downto 2) is

						when "000" =>
							s_reg0 <= hwdata;

						when "001" =>
							s_reg1 <= hwdata;

						when "010" =>
							s_reg2 <= hwdata;

						when "011" =>
							s_reg3 <= hwdata;

						when "100" =>
							s_reg4 <= hwdata;

						when "101" =>
							s_reg5 <= hwdata;

						when "110" =>
							s_reg6 <= hwdata;

						when "111" =>
							s_reg7 <= hwdata;

						when others =>
							null;

					end case;

				end if;

			end if;

		end if;

	end process reg_write_proc;

	----------------------------------------------------------------------
	-- REGISTER BANK READ
	----------------------------------------------------------------------
	reg_read_proc : process(state_current, haddr,
			s_reg0, s_reg1, s_reg2, s_reg3,
			s_reg4, s_reg5, s_reg6, s_reg7)
	begin

		s_reg_rdata <= (others => '0');

		if state_current = RD_BURST then
			case haddr(4 downto 2) is

				when "000" =>
					s_reg_rdata <= s_reg0;

				when "001" =>
					s_reg_rdata <= s_reg1;

				when "010" =>
					s_reg_rdata <= s_reg2;

				when "011" =>
					s_reg_rdata <= s_reg3;

				when "100" =>
					s_reg_rdata <= s_reg4;

				when "101" =>
					s_reg_rdata <= s_reg5;

				when "110" =>
					s_reg_rdata <= s_reg6;

				when "111" =>
					s_reg_rdata <= s_reg7;

				when others =>
					null;

			end case;
		end if;

	end process reg_read_proc;


	----------------------------------------------------------------------
	-- RAM common signals
	----------------------------------------------------------------------
	ram_common_proc : process(
		haddr,
		hwdata,
		s_ram_dout
	)
	begin
		s_ram_addr  <= unsigned(haddr(11 downto 2));
		s_ram_din   <= hwdata;
		s_ram_rdata <= s_ram_dout;

	end process;

	----------------------------------------------------------------------
	-- RAM INTERFACE
	----------------------------------------------------------------------
	ram_if_proc : process(
		state_current,
		htrans,
		s_first_beat,
		s_is_ram,
		s_write,
		haddr,
		s_size
	)
	begin

		s_ram_cs    <= '0';
		s_ram_we    <= '0';
		s_ram_wstrb <= (others => '0');

		if state_current = WR_BURST and s_is_ram = '1' then

			if s_first_beat = '1' or htrans = "11" then

				s_ram_cs <= '1';
				s_ram_we <= '1';

			end if;

			case s_size is

				when "000" =>

					case haddr(1 downto 0) is
						when "00"   => s_ram_wstrb <= "0001";
						when "01"   => s_ram_wstrb <= "0010";
						when "10"   => s_ram_wstrb <= "0100";
						when "11"   => s_ram_wstrb <= "1000";
						when others => s_ram_wstrb <= "0000";
					end case;

				when "001" =>

					case haddr(1 downto 0) is
						when "00"   => s_ram_wstrb <= "0011";
						when "10"   => s_ram_wstrb <= "1100";
						when others => s_ram_wstrb <= "0000";
					end case;

				when "010" =>

					s_ram_wstrb <= "1111";

				when others =>

					s_ram_wstrb <= "0000";

			end case;

		elsif ((state_current = RD_WAIT) or (state_current = RD_BURST))and s_is_ram = '1' then

			if s_first_beat = '1' or htrans = "11" then

				s_ram_cs <= '1';

			end if;

		end if;

	end process;

	----------------------------------------------------------------------
	-- FIFO interface
	----------------------------------------------------------------------
	fifo_if_proc : process(
		state_current,
		s_is_fifo_in,
		s_is_fifo_out,
		hwrite,
		hwdata,
		s_fifo_in_ready,
		s_fifo_out_valid,
		s_fifo_out_data)
	begin

		------------------------------------------------------------------
		-- DEFAULT
		------------------------------------------------------------------

		s_fifo_in_valid  <= '0';
		s_fifo_in_data   <= hwdata;

		s_fifo_out_ready <= '0';

		s_fifo_rdata     <= s_fifo_out_data;

		s_fifo_error     <= '0';

		------------------------------------------------------------------
		-- FIFO IN WRITE
		------------------------------------------------------------------

		if state_current = WR_BURST and s_is_fifo_in = '1' and s_write = '1' then

			if s_first_beat = '1' or htrans = "11" then

				if s_fifo_in_ready='1' then

					s_fifo_in_valid <= '1';

				else

					s_fifo_error <= '1';

				end if;

			end if;

		end if;

		------------------------------------------------------------------
		-- FIFO OUT READ
		------------------------------------------------------------------

		if state_current = RD_BURST and s_is_fifo_out = '1' and s_write = '0' then

			if s_first_beat = '1' or htrans = "11" then
				if s_fifo_out_valid='1' then

					s_fifo_out_ready <= '1';

				else

					s_fifo_error <= '1';

				end if;

			end if;

		end if;

	end process fifo_if_proc;


	----------------------------------------------------------------------
	-- AHB response generation
	----------------------------------------------------------------------
	ahb_response_proc : process(
		state_current,
		htrans,
		s_is_ram,
		s_ram_rdata,
		s_is_reg,
		s_reg_rdata,
		s_is_fifo_out,
		s_fifo_out_data,
		s_is_test_error,
		s_dec_error,
		s_fifo_error
	)
	begin

		--------------------------------------------------------------
		-- DEFAULT
		--------------------------------------------------------------


		if s_is_test_error = "100" then
			s_resp <= '1';
		elsif s_is_test_error = "101" then
			s_resp <= '1';
		elsif s_is_test_error = "110" then
			s_resp <= '1';
		elsif s_is_test_error = "111" then
			s_resp <= '1';
		elsif s_dec_error = '1' then
			s_resp <= '1';
		elsif s_fifo_error = '1' then
			s_resp <= '1';
		else
			s_resp   <= '0';
		end if;

		--------------------------------------------------------------
		-- READ WAIT STATE
		--------------------------------------------------------------

		if state_current = RD_WAIT then
			s_ready <= '0';
		elsif s_is_test_error = "111" then
			s_ready <= '0';
		else
			s_ready  <= '1';
		end if;

		--------------------------------------------------------------
		-- READ DATA
		--------------------------------------------------------------

		if state_current = RD_BURST then
			if s_is_ram = '1' then
				s_rdata <= s_ram_rdata;
			elsif s_is_reg = '1' then
				s_rdata <= s_reg_rdata;
			elsif s_is_fifo_out = '1' then
				s_rdata <= s_fifo_out_data;
			else
				s_rdata <= (others => '0');
			end if;
		else
			s_rdata <= (others => '0');
		end if;

	end process;

    ----------------------------------------------------------------------
    -- FIFO
    ----------------------------------------------------------------------
    u_fifo : entity work.gen_fifo
        generic map (
            gen_width => 32,
            gen_depth => 256
        )
        port map (
            clk          => clk,
            rstn         => resetn,
            s_in_tdata   => s_fifo_in_data,
            s_in_tvalid  => s_fifo_in_valid,
            s_in_tready  => s_fifo_in_ready,
            m_out_tdata  => s_fifo_out_data,
            m_out_tvalid => s_fifo_out_valid,
            m_out_tready => s_fifo_out_ready
        );

    ----------------------------------------------------------------------
    -- RAM
    ----------------------------------------------------------------------
    u_ram : entity work.ram_sync_wstrb
        generic map (
            g_depth    => 2048,
            g_aw       => 10,
            g_cde_file => "ram_init.cde"
        )
        port map (
            clk   => clk,
            cs    => s_ram_cs,
            we    => s_ram_we,
            addr  => std_logic_vector(s_ram_addr),
            wstrb => s_ram_wstrb,
            din   => s_ram_din,
            dout  => s_ram_dout
        );

end architecture;
