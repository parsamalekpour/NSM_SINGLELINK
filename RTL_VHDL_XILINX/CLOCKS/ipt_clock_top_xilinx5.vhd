-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_clock_top_xilinx5.vhd,v $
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
-- $Id: ipt_clock_top_xilinx5.vhd,v 1.1 2009/10/09 16:08:07 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_clock_top_xilinx5.vhd,v $
-- Revision 1.1  2009/10/09 16:08:07  justin.sibley
-- Updated clocking for audio firmware
--
---------------------------------------------------------------------------------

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

--! Instantiates DCMs and Clock buffers as required for system
entity ipt_clock_top is
  GENERIC
  (
    G_RTL_SIM             :   boolean := FALSE;
    G_INCLUDE_AUDIO_HW    :   boolean := TRUE    
  );
  PORT
  (
    fix_clk       :   in    std_logic;    --! Fixed rate/cpu bus clk
    fix_rst       :   in    std_logic;    --! Fixed/cpu reset signal
    
    rx_lvds_clk_p :   in    std_logic;    --! LVDS RX P clock
    rx_lvds_clk_n :   in    std_logic;    --! LVDS RX N clock
    rx_lvds_clk   :   out   std_logic;    --! Clock out for test.
    
    rx_clk1x000   :   out   std_logic;    --! 1X RX rate clock
    rx_clk2x000   :   out   std_logic;    --! 2X RX Rate Clock
    rx_clk2x180   :   out   std_logic;    --! 2X RX Rate Clock

    sdfreq        :   in    std_Logic;    --! RX Clock is SD?
    
    deser_ic_lock :   in    std_logic;    --! Lock from deserialiser (LMH0341) IC
    ser_ic_lock   :   in    std_logic;    --! Lock from serialiser (LMH0340) IC
    
    aud_clk       :   OUT   STD_LOGIC;    --! Synchronous 48KHz audio clock derived from 27MHz pll_clk_p/n input

    i2s_bit_clk   :   out   std_logic;    --! 3.072MHz bit clock for i2s output (64*48KHz)
    i2s_bit_en    :   out   std_logic;    --! 3.072MHz pulse on 24.576MHz clock (high for one cycle, once per bit)
    i2s_ws_clk    :   out   std_logic;    --! 48KHz clock for i2s l/r
    
    pll_clk_p     :   in    std_logic;    --! PLL LVDS Clock in P
    pll_clk_n     :   in    std_logic;    --! PLL LVDS Clock in N
    pll_clk_out   :   out   std_logic;    --! 27MHz PLL Clock output
    
    clk_24M576_p  :   in    std_logic;    --! Audio Clock in
    clk_24M576_n  :   in    std_logic;    --! Audio Clock in
    clk_24M576_out:   out   std_logic;    --! Audio Clock out

    se_clk        :   in    std_logic;    --! Single Ended Clock Input
    
    tx_clk1x000   :   out   std_logic;    --! Transmit 1X Rate Clock
    tx_clk2x000   :   out   std_logic;    --! Transmit 2X Rate Clock
    tx_clk2x180   :   out   std_logic;    --! Transmit 2X 180 Phase clock (Unused)

    tx_clk1x000_en:   out   std_logic;    --! Clock enable for tx datapath

    
    tx_lvds_clk_p :   out   std_logic;    --! LVDS TX P Clock
    tx_lvds_clk_n :   out   std_logic;    --! LVDS TX N Clock    

    freqselect    :   in    std_logic_vector(2 downto 0); --! selected frequency
    
    status_clk    :   out   std_logic_vector(15 downto 0);--! Clock lock and reset status
    control_clk   :   in    std_logic_vector(15 downto 0) --! Clock control register
        
  );
END ENTITY;

ARCHITECTURE RTL OF ipt_clock_top IS
  
  COMPONENT ipt_rx_clocks IS
  GENERIC
  (
    G_RTL_SIM     :   boolean := FALSE
  );
  PORT
  (
    fix_clk       :   in    std_logic;    --! Fixed rate/cpu bus clk
    fix_rst       :   in    std_logic;    --! Fixed/cpu reset signal
    
    rx_lvds_clk_p :   in    std_logic;    --! LVDS RX P clock
    rx_lvds_clk_n :   in    std_logic;    --! LVDS RX N clock
    rx_lvds_clk   :   out   std_logic;    --! Clock out for test.
    
    rx_clk1x000   :   out   std_logic;    --! 1X RX rate clock
    rx_clk2x000   :   out   std_logic;    --! 2X RX Rate Clock
    rx_clk2x180   :   out   std_logic;    --! 2X RX Rate Clock
    
    deser_ic_lock :   in    std_logic;    --! Lock from deserialiser (LMH0341) IC
    sdfreq        :   in    std_Logic;    --! RX Clock is SD?
    
    locked        :   out   std_logic     --! DCM Locked
  );
  END COMPONENT;
  
  COMPONENT ipt_tx_clocks IS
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
  END COMPONENT;
  
  COMPONENT ipt_audio_clocks IS
  GENERIC
  (
    G_RTL_SIM             :   boolean := FALSE;
    G_INCLUDE_AUDIO_HW    :   boolean := TRUE    
  );
  PORT
  (
    fix_clk       :   in    std_logic;    --! Fixed rate/cpu bus clk
    fix_rst       :   in    std_logic;    --! Fixed/cpu reset signal
    
    pll_clk_p     :   in    std_logic;    --! 27MHz LVDS clock from LMH1982
    pll_clk_n     :   in    std_logic;    --! 27MHz LVDS clock from LMH1982
    pll_clk_out   :   out   std_logic;    --! 27MHz PLL Clock output
    
    pll_48Khz_clk :   out   std_logic;    --! 48KHz Clock derived from 27MHz PLL
    
    clk_24M576_p  :   in    std_logic;    --! Audio Clock in
    clk_24M576_n  :   in    std_logic;    --! Audio Clock in    
    clk_24M576_out:   out   std_logic;    --! Audio Clock out   
    
    i2s_bit_clk   :   out   std_logic;    --! 3.072MHz bit clock for i2s output (64*48KHz)
    i2s_bit_en    :   out   std_logic;    --! 3.072MHz pulse on 24.576MHz clock (high for one cycle, once per bit)
    i2s_ws_clk    :   out   std_logic     --! 48KHz clock for i2s l/r

  );
  END COMPONENT;

  SIGNAL dcm_locked   :   STD_LOGIC_VECTOR(1 DOWNTO 0);
  SIGNAL tx_clkin     :   STD_LOGIC;
  SIGNAL i_rx_clk1x000:   STD_LOGIC;

BEGIN

  u_ipt_rx_clocks : ipt_rx_clocks
  GENERIC MAP
  (
    G_RTL_SIM     => G_RTL_SIM     
  )
  PORT MAP
  (
    fix_clk       => fix_clk,
    fix_rst       => fix_rst,
    
    rx_lvds_clk_p => rx_lvds_clk_p ,
    rx_lvds_clk_n => rx_lvds_clk_n ,
    rx_lvds_clk   => rx_lvds_clk,
    
    rx_clk1x000   => i_rx_clk1x000,
    rx_clk2x000   => rx_clk2x000,
    rx_clk2x180   => rx_clk2x180,
    
    deser_ic_lock => deser_ic_lock,
    sdfreq        => sdfreq,
    
    locked        => dcm_locked(0)
  );
  
  u_txclkin_bufgmux : BUFGMUX
  PORT MAP
  (
    I0 => se_clk,
    I1 => i_rx_clk1x000,
    S  => control_clk(0),
    O  => tx_clkin
  );

  rx_clk1x000 <= i_rx_clk1x000;
    
  u_ipt_tx_clocks : ipt_tx_clocks
  GENERIC MAP
  (
    G_RTL_SIM => G_RTL_SIM     
  )
  PORT MAP
  (
    fix_clk         => fix_clk,
    fix_rst         => fix_rst,

    se_clk          => tx_clkin,

    tx_clk1x000     => tx_clk1x000,
    tx_clk2x000     => tx_clk2x000,
    tx_clk2x180     => tx_clk2x180,

    tx_clk1x000_en  => tx_clk1x000_en,

    tx_lvds_clk_p   => tx_lvds_clk_p,
    tx_lvds_clk_n   => tx_lvds_clk_n,

    freqselect      => freqselect,

    ser_ic_lock     => ser_ic_lock,
    locked          => dcm_locked(1)
  );
  
  u_ipt_audio_clocks : ipt_audio_clocks
  GENERIC MAP
  (
    G_RTL_SIM           => G_RTL_SIM,
    G_INCLUDE_AUDIO_HW  => G_INCLUDE_AUDIO_HW    
  )
  PORT MAP
  (
    fix_clk         => fix_clk,
    fix_rst         => fix_rst,

    pll_clk_p       => pll_clk_p,
    pll_clk_n       => pll_clk_n,
    pll_clk_out     => pll_clk_out, 

    pll_48KHz_clk   => aud_clk,

    clk_24M576_p    => clk_24M576_p,
    clk_24M576_n    => clk_24M576_n,
    clk_24M576_out  => clk_24M576_out,

    i2s_bit_clk     => i2s_bit_clk,
    i2s_bit_en      => i2s_bit_en,
    i2s_ws_clk      => i2s_ws_clk    
  );
  
  status_clk(1 DOWNTO 0) <= dcm_locked;
  
END ARCHITECTURE;
