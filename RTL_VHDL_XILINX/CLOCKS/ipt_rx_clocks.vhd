-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_rx_clocks.vhd,v $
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
-- $Revision: 1.1 $ $Date: 2009/10/09 16:08:07 $
--
-- Description:
-- Top level module for xilinx clocks.  Implements two DCMS, with state machines
-- to control automatic reset on change of settigns or input.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_rx_clocks.vhd,v 1.1 2009/10/09 16:08:07 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_rx_clocks.vhd,v $
-- Revision 1.1  2009/10/09 16:08:07  justin.sibley
-- Updated clocking for audio firmware
--
-- ------------------------------------------------------------------------------

--! Use IEEE Library
library ieee;
--! Use Logic Elements
use ieee.std_logic_1164.all;
--! Use Arith Elements
use ieee.std_logic_arith.all;
--! Use Unsigned Elements
use ieee.std_logic_unsigned.all;

--! Use Unisim Library
library unisim;
use unisim.vcomponents.all;

--  ********************************************
--! @brief RX Clock Generation
--  ********************************************
--! Instantiate DCM and clock muxes for RX clock
--! 

ENTITY ipt_rx_clocks IS
  GENERIC (
    G_RTL_SIM     :   boolean := FALSE
  );
  PORT (
    fix_clk       :   in    std_logic;    --! Fixed rate/cpu bus clk
    fix_rst       :   in    std_logic;    --! Fixed/cpu reset signal
    
    rx_lvds_clk_p :   in    std_logic;    --! LVDS RX P clock
    rx_lvds_clk_n :   in    std_logic;    --! LVDS RX N clock
    rx_lvds_clk   :   out   std_logic;    --! Clock out for test.
    
    rx_clk1x000   :   out   std_logic;    --! 1X RX rate clock
    rx_clk2x000   :   out   std_logic;    --! 2X RX Rate Clock
    rx_clk2x180   :   out   std_logic;    --! 2X RX Rate Clock
    
    deser_ic_lock :   in    std_logic;    --! Lock from deserialiser (LMH0341) IC
    sdfreq        :   in    std_logic;    --! SD Frequency input
    
    locked        :   out   std_logic     --! DCM Locked
  );
END ENTITY;

--! @brief    RTL
ARCHITECTURE RTL OF ipt_rx_clocks IS
  
  SIGNAL dcm_rst          :   STD_LOGIC;
  SIGNAL dcm_locked       :   STD_LOGIC;

  SIGNAL d_clk1x000       :   STD_LOGIC;
  SIGNAL d_clk2x000       :   STD_LOGIC;
  SIGNAL d_clk2x180       :   STD_LOGIC;
  
  SIGNAL buf_d_clk1x000   :   STD_LOGIC;
  SIGNAL buf_d_clk2x000   :   STD_LOGIC;
  SIGNAL buf_d_clk2x180   :   STD_LOGIC;
  
  SIGNAL i_rx_lvds_clk    :   STD_LOGIC;
  
  SIGNAL timeout          :   STD_LOGIC_VECTOR(16 DOWNTO 0);  
  
BEGIN 
  
  --! Input LVDS Buffer for DDR clock from LMH0341 Deserialiser.
  --! This input buffer uses the IBUF_DELAY feature to shift the
  --! input clock in order that the DDR data can be recovered
  u_lvds_ibufGds:IBUFGDS
  GENERIC MAP (
    IOSTANDARD => "LVDS_25",
    DIFF_TERM => TRUE,
    IBUF_DELAY_VALUE => "6"
  )
  PORT MAP (
    I  => rx_lvds_clk_p,

    IB => rx_lvds_clk_n,
    O  => i_rx_lvds_clk
  );
  
  
  DCM_SP_inst : DCM_SP
  generic map (
    CLK_FEEDBACK         => "2X",
    CLKDV_DIVIDE         => 2.0,
    CLKFX_DIVIDE         => 1,
    CLKFX_MULTIPLY       => 4,
    CLKIN_DIVIDE_BY_2    => TRUE,
    CLKIN_PERIOD         => 3.367,
    CLKOUT_PHASE_SHIFT   => "NONE",
    DESKEW_ADJUST        => "SOURCE_SYNCHRONOUS",
    PHASE_SHIFT          => 0,
    STARTUP_WAIT         => FALSE
  )
  port map (
    CLKIN    => i_rx_lvds_clk,
    CLKFB    => buf_d_clk2x000,
    DSSEN    => '0',
    PSINCDEC => '0',
    PSEN     => '0',
    PSCLK    => '0',
    RST      => dcm_rst,
    CLK0     => d_clk1x000,
    CLK90    => open,
    CLK180   => open,
    CLK270   => open,
    CLK2X    => d_clk2x000,
    CLK2x180 => d_clk2x180,
    CLKDV    => open,
    CLKFX    => open,
    CLKFX180 => open,
    LOCKED   => dcm_locked,
    PSDONE   => open ,
    STATUS   => open
  );

    --! Global Buffer for RX Video Clock
  u_rx1_clk1x000_BUFG:BUFGMUX
  PORT MAP (
    I0 => d_clk1x000,
    I1 => d_clk2x000,
    S  => sdfreq,
    O  => buf_d_clk1x000
  );
  --! Global Buffer for RX DDR Clock
  u_rx1_clk2x000_BUFG:BUFG
  PORT MAP (
    I=> d_clk2x000,
    O=> buf_d_clk2x000
  );

  rx_clk1x000 <= buf_d_clk1x000;
  rx_clk2x000 <= buf_d_clk2x000;    
  rx_clk2x180 <= '0';

  PROCESS (fix_clk) BEGIN
    IF (rising_edge(fix_clk)) THEN
      IF (timeout(16) = '0') THEN
        timeout <= timeout + 1;
      ELSIF (timeout(16) = '1') and (dcm_locked = '0') and (deser_ic_lock = '1') THEN
        timeout <= timeout + 1;
      ELSIF (dcm_locked /= '1') or (deser_ic_lock /= '1') THEN
        timeout <= (Others => '0');
      END IF;
    END IF;
  END PROCESS;
  
  dcm_rst <= not timeout(16);
  
  locked <= dcm_locked;
  
END ARCHITECTURE;