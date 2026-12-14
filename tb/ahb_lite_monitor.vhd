-- ======================================================================
--  DexterLab™
--  Copyright (c) DexterLab
--  Released as free example code for educational and non-commercial use.
--  No warranty is provided. Use at your own risk.
--  © 2026 DexterLab
-- ======================================================================
--  File: ahb_lite_monitor.vhd
--  Author: Dexter
--  Date: 2026-12-12
--  Version: 1.0
-- ======================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use std.textio.all;

use work.cmd_cfg.all;
use work.cmd_cmd_pkg.all;
use work.cmd_text_pkg.all;

entity ahb_lite_monitor is
    generic (
        g_ahb_monitor_out : string := "ahb_lite_monitor_out.log"
    );
    port (
        clk      : in std_logic;
        resetn   : in std_logic;

        ------------------------------------------------------------------
        -- AHB LITE - ADDRESS PHASE
        ------------------------------------------------------------------
        haddr    : in std_logic_vector(C_ADDR_WIDTH-1 downto 0);
        htrans   : in std_logic_vector(1 downto 0);   -- IDLE, NONSEQ, SEQ
        hwrite   : in std_logic;                      -- 1=write, 0=read
        hsize    : in std_logic_vector(2 downto 0);   -- byte/halfword/word
        hprot    : in std_logic_vector(3 downto 0);   -- cmd_prot

        ------------------------------------------------------------------
        -- AHB LITE - WRITE DATA PHASE
        ------------------------------------------------------------------
        hwdata   : in std_logic_vector(C_DATA_WIDTH-1 downto 0);

        ------------------------------------------------------------------
        -- AHB LITE - READ DATA PHASE
        ------------------------------------------------------------------
        hrdata   : in std_logic_vector(C_DATA_WIDTH-1 downto 0);

        ------------------------------------------------------------------
        -- AHB LITE - HANDSHAKE + RESPONSE
        ------------------------------------------------------------------
        hready   : in std_logic;                      -- stall
        hresp    : in std_logic                       -- OKAY, ERROR
    );
end entity;


architecture rtl of ahb_lite_monitor is

    file f_out : text;
    signal file_opened : boolean := false;

    type t_mon_state is (
        IDLE,
        NONSEQ_STATE,
        SEQ_STATE
    );

    signal mon_state_curr : t_mon_state := IDLE;
    signal mon_state_next : t_mon_state := IDLE;

	signal s_addr   : std_logic_vector(C_ADDR_WIDTH-1 downto 0);
	signal s_write  : std_logic;
	signal s_hsize  : std_logic_vector(2 downto 0);
	signal s_hprot  : std_logic_vector(3 downto 0);

    --------------------------------------------------------------------
    -- helper function: decode HTRANS
    --------------------------------------------------------------------
    function htrans_to_string(h : std_logic_vector(1 downto 0))
    return string is
    begin
        case h is
            when "00" => return "IDLE  ";
            when "01" => return "BUSY  ";
            when "10" => return "NONSEQ";
            when "11" => return "SEQ   ";
            when others => return "UNKNOWN";
        end case;
    end function;

    --------------------------------------------------------------------
    -- helper function: decode HRESP
    --------------------------------------------------------------------
	function hresp_to_string(
		r : std_logic)
	return string is
	begin

		if r = '0' then
			return "OKAY ";
		else
			return "ERROR";
		end if;

	end function;

begin

    --------------------------------------------------------------------
    -- FILE OPEN
    --------------------------------------------------------------------
    open_file_proc : process(clk, resetn)
        variable l : line;
    begin

        if resetn = '0' then

            if file_opened then
                file_close(f_out);
                file_opened <= false;
            end if;

        elsif rising_edge(clk) then

            if not file_opened then

                file_open(f_out, g_ahb_monitor_out, write_mode);
                file_opened <= true;

                write(l,string'("### AHB FULL MONITOR START ###"));
                writeline(f_out,l);

            end if;

        end if;

    end process;

    --------------------------------------------------------------------
    -- FSM COMBINATORIA
    --------------------------------------------------------------------
    fsm_comb_proc : process(
        mon_state_curr,
        hready,
        htrans
    )
    begin

        mon_state_next <= mon_state_curr;

        case mon_state_curr is

            ------------------------------------------------------------
            -- IDLE
            ------------------------------------------------------------
            when IDLE =>

                if hready='1' and htrans="10" then
                    mon_state_next <= NONSEQ_STATE;
                end if;

            ------------------------------------------------------------
            -- NONSEQ
            ------------------------------------------------------------
            when NONSEQ_STATE =>

                if hready='1' then

                    if htrans="11" then
                        mon_state_next <= SEQ_STATE;

                    elsif htrans="00" then
                        mon_state_next <= IDLE;

                    end if;

                end if;

            ------------------------------------------------------------
            -- SEQ
            ------------------------------------------------------------
            when SEQ_STATE =>

                if hready='1' then

                    if htrans="00" then
                        mon_state_next <= IDLE;

                    else
                        mon_state_next <= SEQ_STATE;
                    end if;

                end if;

        end case;

    end process;

    --------------------------------------------------------------------
    -- FSM SEQUENZIALE + LOGGER
    --------------------------------------------------------------------
    monitor_proc : process(clk, resetn)

        variable l : line;

    begin

        if resetn = '0' then

            mon_state_curr <= IDLE;

            s_addr   <= (others => '0');
            s_write  <= '0';
            s_hsize  <= (others => '0');
            s_hprot  <= (others => '0');

        elsif rising_edge(clk) then

            mon_state_curr <= mon_state_next;

            if file_opened then

                --------------------------------------------------------
                -- CAPTURE INDIRIZZO IN INGRESSO A NONSEQ
                --------------------------------------------------------
                if mon_state_curr = IDLE and
                   mon_state_next = NONSEQ_STATE then

                    s_addr   <= haddr;
                    s_write  <= hwrite;
                    s_hsize  <= hsize;
                    s_hprot  <= hprot;

                end if;

                --------------------------------------------------------
                -- NONSEQ -> SEQ
                -- stampa il primo beat burst
                --------------------------------------------------------
                if mon_state_curr = NONSEQ_STATE and
                   mon_state_next = SEQ_STATE then

                    write(l, "[" & time'image(now) & "] ");
                    write(l, string'("AHB NONSEQ"));

                    if s_write='1' then

                        write(l, string'(" WRITE ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" WDATA="));
                        write(l, slv_to_hex(hwdata));

                    else

                        write(l, string'(" READ  ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" RDATA="));
                        write(l, slv_to_hex(hrdata));

                    end if;

                    write(l, string'(" HSIZE="));
                    write(l, integer'image(to_integer(unsigned(s_hsize))));

                    write(l, string'(" HPROT="));
                    write(l, slv_to_hex(s_hprot));

                    write(l, string'(" HRESP="));
                    write(l, string'(hresp_to_string(hresp)));

                    writeline(f_out,l);

                    s_addr   <= haddr;
                    s_write  <= hwrite;
                    s_hsize  <= hsize;
                    s_hprot  <= hprot;

                end if;

                --------------------------------------------------------
                -- NONSEQ -> IDLE
                -- SINGLE
                --------------------------------------------------------
                if mon_state_curr = NONSEQ_STATE and
                   mon_state_next = IDLE then

                    write(l, "[" & time'image(now) & "] ");
                    write(l, string'("AHB NONSEQ"));

                    if s_write='1' then

                        write(l, string'(" WRITE ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" WDATA="));
                        write(l, slv_to_hex(hwdata));

                    else

                        write(l, string'(" READ  ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" RDATA="));
                        write(l, slv_to_hex(hrdata));

                    end if;

                    write(l, string'(" HSIZE="));
                    write(l, integer'image(to_integer(unsigned(s_hsize))));

                    write(l, string'(" HPROT="));
                    write(l, slv_to_hex(s_hprot));

                    write(l, string'(" HRESP="));
                    write(l, string'(hresp_to_string(hresp)));

                    writeline(f_out,l);

                end if;

                --------------------------------------------------------
                -- SEQ -> SEQ
                -- beat intermedi burst
                --------------------------------------------------------
                if mon_state_curr = SEQ_STATE and
                   mon_state_next = SEQ_STATE then

                    write(l, "[" & time'image(now) & "] ");
                    write(l, string'("AHB SEQ   "));

                    if s_write='1' then

                        write(l, string'(" WRITE ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" WDATA="));
                        write(l, slv_to_hex(hwdata));

                    else

                        write(l, string'(" READ  ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" RDATA="));
                        write(l, slv_to_hex(hrdata));

                    end if;

                    write(l, string'(" HRESP="));
                    write(l, string'(hresp_to_string(hresp)));

                    writeline(f_out,l);

                    s_addr   <= haddr;
                    s_write  <= hwrite;
                    s_hsize  <= hsize;
                    s_hprot  <= hprot;

                end if;

                --------------------------------------------------------
                -- SEQ -> IDLE
                -- ultimo beat burst
                --------------------------------------------------------
                if mon_state_curr = SEQ_STATE and
                   mon_state_next = IDLE then

                    write(l, "[" & time'image(now) & "] ");
                    write(l, string'("AHB SEQ   "));

                    if s_write='1' then

                        write(l, string'(" WRITE ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" WDATA="));
                        write(l, slv_to_hex(hwdata));

                    else

                        write(l, string'(" READ  ADDR="));
                        write(l, slv_to_hex(s_addr));

                        write(l, string'(" RDATA="));
                        write(l, slv_to_hex(hrdata));

                    end if;

                    write(l, string'(" HRESP="));
                    write(l, string'(hresp_to_string(hresp)));

                    writeline(f_out,l);

                end if;

            end if;

        end if;

    end process;


end architecture;
