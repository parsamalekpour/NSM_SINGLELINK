-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_tx_clocks.vhd,v $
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
-- $Id: ipt_tx_clocks.vhd,v 1.1 2009/10/09 16:08:07 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_tx_clocks.vhd,v $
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
--! @brief TX Clock Generation
--  ********************************************
--! Instantiate DCM and clock muxes for TX clock
--! 
ENTITY ipt_tx_clocks IS
GENERIC
(
  G_RTL_SIM     :   boolean := FALSE
);
PORT
(
  fix_clk       :   in    std_logic;    --! Fixed rate/cpu bus clk
  fix_rst       :   in    std_logic;    --! Fixed/cpu reset signal

  se_clk        :   in    std_logic;    --! Single Ended Clock Input

  tx_clk1x000   :   out   std_logic;    --! Transmit 1X Rate Clock
  tx_clk2x000   :   out   std_logic;    --! Transmit 2X Rate Clock
  tx_clk2x180   :   out   std_logic;    --! Transmit 2X 180 Phase clock (Unused)
  
  tx_clk1x000_en:   out   std_logic;    --! Clock enable for tx datapath
  
  tx_lvds_clk_p :   out   std_logic;    --! LVDS TX P Clock
  tx_lvds_clk_n :   out   std_logic;    --! LVDS TX N Clock    

  freqselect    :   in    std_logic_vector(2 downto 0); --! selected frequency
  
  ser_ic_lock   :   in    std_logic;    --! Lock from serialiser (LMH0340) IC
  locked        :   out   std_logic     --! DCM Locked
);
END ENTITY;

--! @Brief  RTL
ARCHITECTURE rtl OF ipt_tx_clocks IS

  SIGNAL dcm_rst          :   STD_LOGIC;
  SIGNAL dcm_locked       :   STD_LOGIC;

  SIGNAL d_clk1x000       :   STD_LOGIC;
  SIGNAL d_clk2x000       :   STD_LOGIC;
  SIGNAL d_clk2x180       :   STD_LOGIC;
  
  SIGNAL buf_d_clk1x000   :   STD_LOGIC;
  SIGNAL buf_d_clk2x000   :   STD_LOGIC;
  SIGNAL buf_d_clk2x180   :   STD_LOGIC;
  
  SIGNAL i_tx_lvds_clk    :   STD_LOGIC;
  
  SIGNAL timeout          :   STD_LOGIC_VECTOR(16 DOWNTO 0);

  SIGNAL freqselect_dly   :   STD_LOGIC_VECTOR(2 DOWNTO 0);
  
  SIGNAL tx_clk_ddr       :   STD_LOGIC;

  SIGNAL en_toggle        :   STD_LOGIC := '0'; 
  SIGNAL clkout_toggle    :   STD_LOGIC := '0'; 
  
  SIGNAL sdfreq           :   STD_LOGIC;
  
BEGIN
  
  sdfreq <= '1' when freqselect = "000" else '0';
  
  DCM_SP_inst : DCM_SP
  GENERIC MAP
  (
    CLK_FEEDBACK         => "1X",
    CLKDV_DIVIDE         => 2.0,
    CLKFX_DIVIDE         => 1,
    CLKFX_MULTIPLY       => 4,
    CLKIN_DIVIDE_BY_2    => FALSE,
    CLKIN_PERIOD         => 6.734,
    CLKOUT_PHASE_SHIFT   => "NONE",
    DESKEW_ADJUST        => "SOURCE_SYNCHRONOUS",
    PHASE_SHIFT          => 0,
    STARTUP_WAIT         => FALSE,   
    DUTY_CYCLE_CORRECTION=> TRUE --  Duty cycle correction, TRUE or FALSE
  )
  PORT MAP
  (
    CLKIN    => se_clk,
    CLKFB    => buf_d_clk1x000,
    DSSEN    => '0',
    PSINCDEC => '0',
    PSEN     => '0',
    PSCLK    => '0',
    RST      => dcm_rst,
    CLK0     => d_clk1x000,
    CLK90    => OPEN,
    CLK180   => OPEN,
    CLK270   => OPEN,
    CLK2X    => d_clk2x000,
    CLK2x180 => d_clk2x180,
    CLKDV    => OPEN,
    CLKFX    => OPEN,
    CLKFX180 => OPEN,
    LOCKED   => dcm_locked,
    PSDONE   => OPEN,
    STATUS   => OPEN
  );

    --! Global Buffer for tx Video Clock
  u_tx1_clk1x000_BUFG : BUFG
  PORT MAP
  (
    I   => d_clk1x000,
    O   => buf_d_clk1x000
  );

  --! Global Buffer for Tx DDR Clock
  u_tx1_clk2x000_BUFG : BUFGMUX
  PORT MAP
  (
    I0  => d_clk2x000,
    I1  => d_clk1x000,
    S   => sdfreq,
    O   => buf_d_clk2x000
  );

  buf_d_clk2x180 <= NOT buf_d_clk2x000;
  
  tx_clk1x000 <= buf_d_clk1x000;  
  tx_clk2x000 <= buf_d_clk2x000;    
  tx_clk2x180 <= '0';

  PROCESS (fix_clk)
  BEGIN
    IF (rising_edge(fix_clk)) THEN
      freqselect_dly <= freqselect;
      IF (timeout(16) = '0') THEN
        timeout <= timeout + 1;
      ELSIF (timeout(16) = '1') and (dcm_locked = '0') THEN -- or (ser_ic_lock = '0')) THEN
        timeout <= timeout + 1;
      ELSIF (dcm_locked /= '1') or (freqselect_dly /= freqselect) THEN
        timeout <= (Others => '0');
      END IF;
    END IF;
  END PROCESS;

  dcm_rst <= not timeout(16);
  
  locked <= dcm_locked;

  PROCESS (buf_d_clk2x000)
  BEGIN
    IF (rising_edge(buf_d_clk2x000)) THEN
      clkout_toggle <= not clkout_toggle;
    END IF;
  END PROCESS;
  
  --! Generate output DDR Clock for Serialiser (LMH0340)
  u_lvds_oddr2_0 : ODDR2
  PORT MAP
  (
    D0 => '1',
    D1 => '0',
    C0 => buf_d_clk2x000,
    C1 => buf_d_clk2x180,
    CE => '1',
    R => '0',
    S => '0',
    Q => tx_clk_ddr
  );

  --! LVDS Output buffer for TX DDR Clock
  u_tx_clk_obufds : OBUFDS
  GENERIC MAP
  (
    IOSTANDARD => "LVDS_25"
  )
  PORT MAP
  (
    I  => tx_clk_ddr,
    O  => tx_lvds_clk_p,
    OB => tx_lvds_clk_n
  );
  
  
  PROCESS (buf_d_clk1x000)
  BEGIN
    IF (rising_edge(buf_d_clk1x000)) THEN
      IF (sdfreq = '1') THEN
        en_toggle <= not en_toggle;
      ELSE
        en_toggle <= '1';
      END IF;
    END IF;
  END PROCESS;
  
  tx_clk1x000_en <= en_toggle;
  
END ARCHITECTURE;
    