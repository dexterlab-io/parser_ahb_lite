-- ======================================================================
--  DexterLab™
--  Copyright (c) DexterLab
--  Released as free example code for educational and non-commercial use.
--  No warranty is provided. Use at your own risk.
--  © 2026 DexterLab
-- ======================================================================
--  File: ahb_lite_monitor.vhd
--  Author: Dexter
--  Date: 2026-11-19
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
        -- AHB FULL - ADDRESS PHASE
        ------------------------------------------------------------------
        haddr    : in std_logic_vector(C_ADDR_WIDTH-1 downto 0);
        htrans   : in std_logic_vector(1 downto 0);   -- IDLE, NONSEQ, SEQ
        hwrite   : in std_logic;                      -- 1=write, 0=read
        hsize    : in std_logic_vector(2 downto 0);   -- byte/halfword/word
        hprot    : in std_logic_vector(3 downto 0);   -- cmd_prot

        ------------------------------------------------------------------
        -- AHB FULL - WRITE DATA PHASE
        ------------------------------------------------------------------
        hwdata   : in std_logic_vector(C_DATA_WIDTH-1 downto 0);

        ------------------------------------------------------------------
        -- AHB FULL - READ DATA PHASE
        ------------------------------------------------------------------
        hrdata   : in std_logic_vector(C_DATA_WIDTH-1 downto 0);

        ------------------------------------------------------------------
        -- AHB FULL - HANDSHAKE + RESPONSE
        ------------------------------------------------------------------
        hready   : in std_logic;	-- stall
        hresp    : in std_logic		-- OKAY, ERROR
    );
end entity;


architecture rtl of ahb_lite_monitor is

    file f_out : text;
    signal file_opened : boolean := false;

	type t_mon_state is (
		IDLE,
		WRITE_DATA,
		READ_DATA
	);

	signal mon_state : t_mon_state := IDLE;

    -- helper function: decode HTRANS
    function htrans_to_string(h : std_logic_vector(1 downto 0)) return string is
    begin
        case h is
            when "00" => return "IDLE  ";
            when "01" => return "BUSY  ";
            when "10" => return "NONSEQ";
            when "11" => return "SEQ   ";
            when others => return "UNKNOWN";
        end case;
    end function;

    -- helper function: decode HRESP
    function hresp_to_string(r : std_logic) return string is
    begin
        case r is
            when '0' => return "OKAY ";
            when '1' => return "ERROR";  -- in molti design AHB-Lite solo OKAY/ERROR
            when others => return "UNKNOWN";
        end case;
    end function;

begin

    --------------------------------------------------------------------
    -- Apertura file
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

                write(l, string'("### AHB FULL MONITOR START ###"));
                writeline(f_out, l);
            end if;
        end if;
    end process;


    --------------------------------------------------------------------
    -- Monitor AHB FULL
    --------------------------------------------------------------------
	monitor_proc : process(clk, resetn)

		variable l : line;

	begin

		if resetn = '0' then
			null;
		elsif rising_edge(clk) then

			if file_opened then

				case mon_state is

					------------------------------------------------------
					-- IDLE
					------------------------------------------------------
					when IDLE =>

						--------------------------------------------------
						-- WRITE
						--------------------------------------------------
						if hready='1' and htrans="10" and hwrite='1' then

							write(l, "[" & time'image(now) & "] ");
							write(l, string'("AHB "));
							write(l, string'(htrans_to_string(htrans)));
							write(l, string'(" WRITE ADDR="));
							write(l, slv_to_hex(haddr));

							write(l, string'("  HSIZE="));
							write(l, integer'image(to_integer(unsigned(hsize))));

							write(l, string'(" HPROT="));
							write(l, slv_to_hex(hprot));

							writeline(f_out, l);

							mon_state <= WRITE_DATA;

						--------------------------------------------------
						-- READ REQUEST
						--------------------------------------------------
						elsif hready='1' and htrans="10" and hwrite='0' then

							write(l, "[" & time'image(now) & "] ");
							write(l, string'("AHB "));
							write(l, string'(htrans_to_string(htrans)));
							write(l, string'(" READ  ADDR="));
							write(l, slv_to_hex(haddr));

							write(l, string'("  HSIZE="));
							write(l, integer'image(to_integer(unsigned(hsize))));

							write(l, string'(" HPROT="));
							write(l, slv_to_hex(hprot));

							writeline(f_out, l);

							mon_state <= READ_DATA;

						end if;

					when WRITE_DATA =>

						if hready='1' and htrans="11" and hwrite='1' then

							write(l, "[" & time'image(now) & "] ");
							write(l, string'("AHB "));
							write(l, string'(htrans_to_string(htrans)));
							write(l, string'(" WRITE ADDR="));
							write(l, slv_to_hex(haddr));

							write(l, string'(" WDATA="));
							write(l, slv_to_hex(hwdata));

							write(l, string'(" HRESP="));
							write(l, string'(hresp_to_string(hresp)));
							writeline(f_out, l);

						elsif hready='1' and htrans="00" then

							mon_state <= IDLE;

						elsif htrans="01" then

							-- BUSY
							null;

						end if;

					------------------------------------------------------
					-- WAIT_READ_RESP
					------------------------------------------------------
					when READ_DATA =>

						if hready='1' and htrans="11" and hwrite='0' then

							write(l, "[" & time'image(now) & "] ");
							write(l, string'("AHB "));
							write(l, string'(htrans_to_string(htrans)));
							write(l, string'("  READ ADDR="));
							write(l, slv_to_hex(haddr));

							write(l, string'(" RDATA="));
							write(l, slv_to_hex(hrdata));

							write(l, string'(" HRESP="));
							write(l, string'(hresp_to_string(hresp)));
							writeline(f_out, l);

						elsif hready='1' and htrans="00" then

							mon_state <= IDLE;

						elsif htrans="01" then

							-- BUSY
							null;

						end if;

					end case;

			end if;

		end if;

	end process;

end architecture;
