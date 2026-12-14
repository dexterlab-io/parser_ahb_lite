-- ======================================================================
--  DexterLab™
--  Copyright (c) DexterLab
--  Released as free example code for educational and non-commercial use.
--  No warranty is provided. Use at your own risk.
--  © 2026 DexterLab
-- ======================================================================
--  File: tb_ahb_lite.vhd
--  Author: Dexter
--  Date: 2026-11-05
--  Version: 1.0
-- ======================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.cmd_cfg.all;
use work.cmd_cmd_pkg.all;
use work.cmd_pkg.all;

entity tb_ahb_lite is
end entity;

architecture tb of tb_ahb_lite is


    --------------------------------------------------------------------
    -- Clock / Reset / Start (generati da ckrst)
    --------------------------------------------------------------------
    signal s_clk        : std_logic;
    signal s_resetn     : std_logic;
    signal s_start      : std_logic;
    signal s_interrupts : std_logic_vector(7 downto 0);

    --------------------------------------------------------------------
    -- Parser (record interface)
    --------------------------------------------------------------------
    signal s_parser_valid   : std_logic;
    signal s_parser_ready   : std_logic;

    signal s_parser_cmd : t_cmd_out := (
		cmd_write	=> '0',
		cmd_burst	=> '0',
		cmd_wrap	=> '0',
		cmd_fifo	=> '0',
		cmd_id		=> (others => '0'),
		cmd_addr	=> (others => '0'),
		cmd_len		=> 0,
		cmd_data	=> (others => (others => '0')),
		cmd_wstrb	=> (others => '0'),
		cmd_prot	=> (others => '0'),
		cmd_size	=> (others => '0'),
		cmd_lock	=> '0',
		cmd_cache	=> (others => '0'),
		cmd_qos			=> (others => '0'),
		cmd_region		=> (others => '0'),
		cmd_err_code	=> (others => '0')
    );

    signal s_parser_rsp_ready : t_rsp_out := (
        rsp_ready     => '0',
        rsp_err_ready => '0'
    );

    signal s_parser_rsp_valid : t_rsp_in := (
        rsp_end_cmd   => '0',
        rsp_valid     => '0',
        rsp_last      => '0',
        rsp_data      => (others => '0'),
        rsp_id        => (others => '0'),
        rsp_err_valid => '0',
        rsp_err_code  => (others => '0'),
        rsp_err_addr  => (others => '0'),
        rsp_err_beat  => (others => '0'),
        rsp_err_id    => (others => '0')
    );

    --------------------------------------------------------------------
    -- Master (record interface)
    --------------------------------------------------------------------
    signal s_master_valid   : std_logic;
    signal s_master_ready   : std_logic;

    signal s_master_cmd : t_cmd_out := (
		cmd_write	=> '0',
		cmd_burst	=> '0',
		cmd_wrap	=> '0',
		cmd_fifo	=> '0',
		cmd_id		=> (others => '0'),
		cmd_addr	=> (others => '0'),
		cmd_len		=> 0,
		cmd_data	=> (others => (others => '0')),
		cmd_wstrb	=> (others => '0'),
		cmd_prot	=> (others => '0'),
		cmd_size	=> (others => '0'),
		cmd_lock	=> '0',
		cmd_cache	=> (others => '0'),
		cmd_qos			=> (others => '0'),
		cmd_region		=> (others => '0'),
		cmd_err_code	=> (others => '0')
    );

    signal s_master_rsp_ready : t_rsp_out := (
        rsp_ready     => '0',
        rsp_err_ready => '0'
    );

    signal s_master_rsp_valid : t_rsp_in := (
        rsp_end_cmd   => '0',
        rsp_valid     => '0',
        rsp_last      => '0',
        rsp_data      => (others => '0'),
        rsp_id        => (others => '0'),
        rsp_err_valid => '0',
        rsp_err_code  => (others => '0'),
        rsp_err_addr  => (others => '0'),
        rsp_err_beat  => (others => '0'),
        rsp_err_id    => (others => '0')
    );


    --------------------------------------------------------------------
    -- Arbiter <-> Wrapper (record interface)
    --------------------------------------------------------------------
    signal s_cmd_valid : std_logic;
    signal s_cmd_ready : std_logic;

    signal s_cmd : t_cmd_out;
    signal s_rsp_ready  : t_rsp_out;
    signal s_rsp_valid  : t_rsp_in;

        ----------------------------------------------------------------
        -- AHB LITE - ADDRESS PHASE
        ----------------------------------------------------------------
    signal s_haddr    : std_logic_vector(C_ADDR_WIDTH-1 downto 0);
    signal s_htrans   : std_logic_vector(1 downto 0);   -- IDLE, NONSEQ, SEQ
    signal s_hwrite   : std_logic;                      -- 1=write, 0=read
    signal s_hsize    : std_logic_vector(2 downto 0);   --
    signal s_hprot    : std_logic_vector(3 downto 0);   -- cmd_prot

        ----------------------------------------------------------------
        -- AHB LITE - WRITE DATA PHASE
        ----------------------------------------------------------------
    signal s_hwdata   : std_logic_vector(C_DATA_WIDTH-1 downto 0);

        ----------------------------------------------------------------
        -- AHB LITE - READ DATA PHASE
        ----------------------------------------------------------------
    signal s_hrdata   : std_logic_vector(C_DATA_WIDTH-1 downto 0);

        ----------------------------------------------------------------
        -- AHB LITE - HANDSHAKE + RESPONSE
        ----------------------------------------------------------------
    signal s_hready   : std_logic;	-- stall
    signal s_hresp    : std_logic;	-- OKAY, ERROR

begin

    --------------------------------------------------------------------
    -- TB START message (unico processo del TB)
    --------------------------------------------------------------------
    process(s_clk, s_start)
        variable start_prev : std_logic := '0';
    begin
        if rising_edge(s_clk) then
            if start_prev = '0' and s_start = '1' then
                report "TB START" severity note;
            end if;

            start_prev := s_start;
        end if;
    end process;

    --------------------------------------------------------------------
    -- Clock + Reset + Start generator
    --------------------------------------------------------------------
    i_ckrst : entity work.ckrst
        port map (
            clk     => s_clk,
            resetn  => s_resetn,
            start   => s_start
        );

    --------------------------------------------------------------------
    -- Parser
    --------------------------------------------------------------------
    i_cmd_parser : entity work.cmd_parser
        generic map (
            FILENAME => "cmd.txt",
            DRY_RUN  => false
        )
        port map (
            clk        => s_clk,
            resetn     => s_resetn,
            start      => s_start,

            cmd_valid  => s_parser_valid,
            cmd_ready  => s_parser_ready,

            cmd        => s_parser_cmd,
            rsp_out    => s_parser_rsp_ready,
            rsp_in     => s_parser_rsp_valid
        );

    --------------------------------------------------------------------
    -- Master
    --------------------------------------------------------------------
    i_cmd_master : entity work.cmd_master
        port map (
            clk         => s_clk,
            resetn      => s_resetn,
            start       => s_start,
            interrupts  => s_interrupts,

            cmd_valid   => s_master_valid,
            cmd_ready   => s_master_ready,

            cmd         => s_master_cmd,
            rsp_out     => s_master_rsp_ready,
            rsp_in      => s_master_rsp_valid
        );

    --------------------------------------------------------------------
    -- Arbiter MUX (record interface)
    --------------------------------------------------------------------
    i_arbiter_mux : entity work.arbiter_mux
        port map (
            clk             => s_clk,
            resetn          => s_resetn,

            parser_valid    => s_parser_valid,
            parser_ready    => s_parser_ready,
            parser_cmd      => s_parser_cmd,
            parser_rsp_in   => s_parser_rsp_ready,
            parser_rsp_out  => s_parser_rsp_valid,

            master_valid    => s_master_valid,
            master_ready    => s_master_ready,
            master_cmd      => s_master_cmd,
            master_rsp_in   => s_master_rsp_ready,
            master_rsp_out  => s_master_rsp_valid,

            valid           => s_cmd_valid,
            ready           => s_cmd_ready,
            cmd             => s_cmd,
            rsp_out         => s_rsp_ready,
            rsp_in          => s_rsp_valid
        );

	--------------------------------------------------------------------
	-- Wrapper AHB FULL (record interface)
	--------------------------------------------------------------------
	i_cmd_ahb_lite : entity work.cmd_ahb_lite
		port map (
			clk		=> s_clk,
			resetn	=> s_resetn,

			valid	=> s_cmd_valid,
			ready	=> s_cmd_ready,

			cmd		=> s_cmd,
			rsp_in	=> s_rsp_ready,
			rsp_out	=> s_rsp_valid,

			haddr	=> s_haddr,
			htrans	=> s_htrans,
			hwrite	=> s_hwrite,
			hsize	=> s_hsize,
			hprot	=> s_hprot,

			hwdata	=> s_hwdata,

			hrdata	=> s_hrdata,

			hready	=> s_hready,
			hresp	=> s_hresp

        );

	--------------------------------------------------------------------
	-- AXI Slave model
	--------------------------------------------------------------------
	i_ahb_lite_slave : entity work.ahb_lite_slave
		port map (
			clk			=> s_clk,
			resetn		=> s_resetn,
			interrupts	=> s_interrupts,

			haddr		=> s_haddr,
			htrans		=> s_htrans,
			hwrite		=> s_hwrite,
			hsize		=> s_hsize,
			hprot		=> s_hprot,

			hwdata		=> s_hwdata,

			hrdata		=> s_hrdata,

			hready		=> s_hready,
			hresp		=> s_hresp
        );

	--------------------------------------------------------------------
	-- AHB Monitor (invariato)
	--------------------------------------------------------------------
	u_ahb_lite_monitor : entity work.ahb_lite_monitor
		generic map (
			g_ahb_monitor_out => "ahb_monitor_out.log"
		)
		port map (
			clk		=> s_clk,
			resetn	=> s_resetn,

			haddr	=> s_haddr,
			htrans	=> s_htrans,
			hwrite	=> s_hwrite,
			hsize	=> s_hsize,
			hprot	=> s_hprot,

			hwdata	=> s_hwdata,

			hrdata	=> s_hrdata,

			hready	=> s_hready,
			hresp	=> s_hresp
        );

end architecture tb;

