-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_rx_io_xilinx.vhd,v $
-- Project: National Semiconductor Corp. SDI Development Platform
--
-- Copyright (c) 2007 Image Processing Techniques Ltd. www.imageproc.com.
--
-- This file is owned and controlled by Image Processing Techniques Ltd. and
-- must be used solely for design, simulation, implementation and creation of
-- design files used in conjunction with National Semiconductor Corp. devices
-- or technologies. Use in other designs is expressly prohibited and immediately
-- terminates the license to use this file.
--
-- This file is provided without any express or implied warranties, including,
-- but not limited to, the implied warranties of merchantability and fitness
-- for a particular purpose. It is not intended for use in life support
-- appliances, devices, or systems. Use in such applications is expressly
-- prohibited.
--
-- Image Processing Techniques Ltd. and National Semiconductor Corp. make no
-- guarantee or representation regarding the use of, or the results of the use
-- of, the software and documentation in terms of correctness, accuracy,
-- reliability, currentness, or otherwise; Reliance upon the results, software,
-- or documentation is solely at the users own risk.
--
-- $Revision: 1.5 $ $Date: 2009/10/09 16:09:20 $
--
-- Description:
-- Performs high speed 5 bit to 20 bit deserialisation.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_rx_io_xilinx.vhd,v 1.5 2009/10/09 16:09:20 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_rx_io_xilinx.vhd,v $
-- Revision 1.5  2009/10/09 16:09:20  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.4  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.3  2008/11/04 20:02:12  justin.sibley
-- Use diff clk 1 input
-- Fix verilog 3G
--
-- Revision 1.2  2008/10/29 17:38:04  justin.sibley
-- Update for Testing Release
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

--! Use IEEE Library
library ieee;
use ieee.std_logic_1164.all;

--! Use Unisim Library
library UNISIM;
use UNISIM.VComponents.all;

--! Top Level for receive IO

--! This module implements the 5->20 bit demux, taking the input DDR LVDS at up to 600MBps * 5 channels
--! and outputting 20 bit data at 150 MHz by 20 bits
entity ipt_rx_io is
  generic (
    G_RTL_SIM     :   boolean := FALSE                    --! Set to true to enable simulation speedups
  );
  port (
  
    cpu_clk       :   in    std_logic;                    --! Fixed rate CPU clock
    cpu_rst       :   in    std_logic;                    --! System wide CPU reset
  
    rx_lvds_p     :   in    std_logic_vector(4 downto 0); --! LVDS DDR P Input
    rx_lvds_n     :   in    std_logic_vector(4 downto 0); --! LVDS DDR N Input
    rx_clk1x000   :   in    std_logic;                    --! Video rate clock input
    rx_clk2x000   :   in    std_logic;                    --! DDR Rate clock input
    rx_clk2x180   :   in    std_logic;                    --! 180 degree shifted DDR Rate clock input
    rx_freq       :   in    std_logic_vector(2 DOWNTO 0); --! input frequency

    rx_data       :   out   std_logic_vector(19 downto 0);--! Output 20 bit video data
    rx_clk_en     :   out   std_logic                     --! Output enable
    
  );
end entity;

--! Architecture of ipt_rx_io

architecture RTL of ipt_rx_io is

  SIGNAL rxd_msw : std_logic_vector(4 downto 0);
  SIGNAL rxd_lsw : std_logic_vector(4 downto 0);
  SIGNAL rxd_ddr : std_logic_vector(4 downto 0);
  
  SIGNAL rxd_msw_a : std_logic_vector(4 downto 0);
  SIGNAL rxd_msw_b : std_logic_vector(4 downto 0);
  SIGNAL rxd_lsw_a : std_logic_vector(4 downto 0);
  SIGNAL rxd_lsw_b : std_logic_vector(4 downto 0);
  
  SIGNAL rxd_demux : std_logic_vector(19 downto 0);
  
  SIGNAL toggle_1x  : std_logic;
  SIGNAL toggle_1x_n: std_logic;
  SIGNAL toggle_smp : std_logic;
  SIGNAL toggle_smp_dly : std_logic;
  SIGNAL toggle_smp_xor : std_logic;
  SIGNAL toggle   :   std_logic;

  SIGNAL rx_data_d1 : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL rx_data_sd : STD_LOGIC_VECTOR(19 DOWNTO 0);
  
  SIGNAL demux_en     :   STD_LOGIC;
  
  SIGNAL sdfreq       :   STD_LOGIC;
  SIGNAL rx_clk2x000_n:   STD_LOGIC;
  
begin

  rx_clk2x000_n <= not rx_clk2x000;

  g_lvds_io:for I in 0 to 4 generate
    --! Input LVDS Buffers
    u_ibuf2:IBUFDS
    GENERIC MAP (
      IOSTANDARD => "LVDS_25",
      IBUF_DELAY_VALUE => "0",
      IFD_DELAY_VALUE => "0", 
      DIFF_TERM => TRUE
    )
    PORT MAP (
      O  => rxd_ddr(I),
      I  => rx_lvds_p(I),
      IB => rx_lvds_n(I)
    );
    
    --! Input DDR2 Registers
    u_lvds_in_iddr2:IDDR2
    GENERIC MAP (
      DDR_ALIGNMENT => "C0",
      INIT_Q0 => '0',
      INIT_Q1 => '0',
      SRTYPE => "ASYNC"
    )
    PORT MAP (
      Q0 => rxd_msw(I),
      Q1 => rxd_lsw(I),
      C0 => rx_clk2x000,
      C1 => rx_clk2x000_n,
      
      CE => '1',
      D  => rxd_ddr(I),
      R  => '0',
      S  => '0'
    );
  end generate;
  
  --Shift register to hold two deserialised bits 
  g_rx_sr:for i in 0 to 4 generate
    u_msw_a:FDCPE PORT MAP (D => rxd_msw(I),   Q => rxd_msw_a(I), C => rx_clk2x000, CE => '1', CLR => '0', PRE => '0');
    u_msw_b:FDCPE PORT MAP (D => rxd_msw_a(I), Q => rxd_msw_b(I), C => rx_clk2x000, CE => '1', CLR => '0', PRE => '0');
    u_lsw_a:FDCPE PORT MAP (D => rxd_lsw(I),   Q => rxd_lsw_a(I), C => rx_clk2x000, CE => '1', CLR => '0', PRE => '0');
    u_lsw_b:FDCPE PORT MAP (D => rxd_lsw_a(I), Q => rxd_lsw_b(I), C => rx_clk2x000, CE => '1', CLR => '0', PRE => '0');
  end generate;
  
  --Create a 'toggle' signal that is a match with the 1x clock so we don't have to try and sample the 1x clock
  --directly. This signal is generated in the 2x clock domain
  --This is required so that we can output the data as ABCD rather BADC (where A-D are 5 bit chunks)
  
  --Signals:
  --1x Clock    ....----....----....----....----....----....----
  --Toggle_1x   ....--------........--------........--------........
  --2x Clock    --..--..--..--..--..--..--..--..--..--..--..--..--..--
  --Toggle_smp  ........--------........--------........--------.......
  --SMP XOR     ....----....----....----....----....----....----....
  --Toggle      ----....----....----....----....----....----....----  
  
  toggle_1x_n <= not toggle_1x;
  u_toggle_1x  : FDCPE PORT MAP(D => toggle_1x_n,     Q => toggle_1x,       C => rx_clk1x000, CE => '1', CLR => '0', PRE => '0');
  u_toggle_smp : FDCPE PORT MAP(D => toggle_1x,       Q => toggle_smp,      C => rx_clk2x000, CE => '1', CLR => '0', PRE => '0');
  u_tog_smp_dly: FDCPE PORT MAP(D => toggle_smp,      Q => toggle_smp_dly,  C => rx_clk2x000, CE => '1', CLR => '0', PRE => '0');
  sdfreq <= '1' when rx_freq = "000" else '0'; 
  toggle_smp_xor <= (toggle_smp xnor toggle_smp_dly);
  u_toggle     : FDCPE PORT MAP(D => toggle_smp_xor,  Q => toggle,          C => rx_clk2x000, CE => '1', CLR => '0', PRE => sdfreq); --Preset with SDFREQ

  
  --Demux the signals.  Use the toggle as a clock enable.
  --We receive data as: Which are aligned as:
  --MSW   C A C A       C A C A
  --LSW    D B D B      D B D B
  --These are stored in the two shift registers as:
  --MSW_A   C A C A                              A    A
  --MSW_B     C   C                              B    B
  --LSW_A   D B D B -->Demux + reorder -->       C    C
  --LSW_B     D   D                              D    D
  --Toggle  0 1 0 1  
  
  g_rx_demux: for i in 0 to 4 generate
    u_demux_1:FDCPE PORT MAP (D => rxd_msw_a(I),   Q => rxd_demux(I + 15), C => rx_clk2x000, CE => toggle, CLR => '0', PRE => '0');
    u_demux_2:FDCPE PORT MAP (D => rxd_lsw_a(I),   Q => rxd_demux(I + 10), C => rx_clk2x000, CE => toggle, CLR => '0', PRE => '0');
    u_demux_3:FDCPE PORT MAP (D => rxd_msw_b(I),   Q => rxd_demux(I + 5 ), C => rx_clk2x000, CE => toggle, CLR => '0', PRE => '0');
    u_demux_4:FDCPE PORT MAP (D => rxd_lsw_b(I),   Q => rxd_demux(I     ), C => rx_clk2x000, CE => toggle, CLR => '0', PRE => '0');
  end generate;
    
  PROCESS (rx_clk1x000) BEGIN
    if (rising_edge(rx_clk1x000)) then
      IF (sdfreq = '1') THEN
        IF (toggle_1x = '0') THEN
          rx_clk_en <= '1';
        ELSE
          rx_clk_en <= '0';
        END IF;
      ELSE
        rx_clk_en <= '1';
      END IF;      
      rx_data <= rxd_demux;
    END IF;
  END PROCESS;
end architecture;
    