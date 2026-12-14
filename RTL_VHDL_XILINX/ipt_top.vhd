-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_top.vhd,v $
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
-- $Revision: 1.10 $ $Date: 2009/10/09 16:09:23 $
--
-- Description:
-- Top level module for video IP.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_top.vhd,v 1.10 2009/10/09 16:09:23 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_top.vhd,v $
-- Revision 1.10  2009/10/09 16:09:23  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.9  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.8  2008/11/14 17:32:17  justin.sibley
-- *** empty log message ***
--
-- Revision 1.7  2008/11/07 17:46:29  justin.sibley
-- Fixed some clock/jitter issues
--
-- Revision 1.6  2008/11/04 20:02:12  justin.sibley
-- Use diff clk 1 input
-- Fix verilog 3G
--
-- Revision 1.5  2008/10/24 20:09:40  justin.sibley
-- *** empty log message ***
--
-- Revision 1.4  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.3  2008/08/19 20:43:37  justin.sibley
-- Fixed a few bugs
-- Removed debug from switches IF
--
-- Revision 1.2  2008/08/15 19:28:03  justin.sibley
-- Fix some project build bugs
-- Fix audio timing
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.6  2008/08/14 08:25:04  justin.sibley
-- - Updated software to provide buttons and switches interface
-- - Fixed 3G Standard detection
--
-- Revision 1.5  2008/08/07 19:27:16  justin.sibley
-- Fixed lots of stuff:
--  - Genlock now functions correctly
--  - Create RAM modules for audio and missing testpattern, these should now work
--  - Cleaned up lots of video timing issues
--  - Fixed some timing problems with Xilinx Code
--  - Tidied up datapath / cleaned up video timing and delays
--  - Added TRS and Pattern timing flags
--
-- Revision 1.4  2008/07/30 21:56:15  justin.sibley
-- - Fix Quartus Project Build
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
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

--! Use Work Library
library work;
--! Use IPT Include Definitions
use work.ipt_include.ALL;

--! Top level of IPT Video Processing IP 

--! This module instantiates the top level of the video IP.  This takes the LVDS inputs from
--! The deserialiser and other devices and generates output video.  It also interfaces with
--! a control system via a register interface.
ENTITY ipt_top IS
	GENERIC
	(
    G_RTL_SIM        :   boolean                :=  FALSE;        --! Set to true for RTL Simulation
    G_SIM_FREQ       :   STD_LOGIC_VECTOR(2 downto 0);            --! Force Frequency for simulation
    G_FIX_FREQ       :   REAL RANGE 25000.0 to 100000.0 := 25175.0--! Set fix clock frequency for standard detect- Note x1000 e.g. 25175 = 25.175 MHz
  );
  PORT
  (
    cpu_clk          : IN    std_logic;                         --! Fixed Rate CPU/System Clock
    cpu_rst          : IN    std_logic;                         --! System Wide Reset
    
    rx_lvds_p        : IN    std_logic_vector(4 downto 0);      --! RX Video LVDS Data P
    rx_lvds_n        : IN    std_logic_vector(4 downto 0);      --! RX Video LVDS Data N
    rx_lvds_clk_p    : IN    std_logic;                         --! RX Clock LVDS P
    rx_lvds_clk_n    : IN    std_logic;                         --! RX Clock LVDS N
    
    tx_lvds_p        : OUT   std_logic_vector(4 downto 0);      --! TX Video LVDS Data P
    tx_lvds_n        : OUT   std_logic_vector(4 downto 0);      --! TX Video LVDS Data N
    tx_lvds_clk_p    : OUT   std_logic;                         --! TX Clock LVDS P
    tx_lvds_clk_n    : OUT   std_logic;                         --! TX Clock LVDS N
    
    pll_clk_p        : IN    std_logic;                         --! PLL LVDS Clock P
    pll_clk_n        : IN    std_logic;                         --! PLL LVDS Clock N
    pll_clk_out      : OUT   std_logic;                         --! 27MHz PLL Clock output
    
    clk_24M576_p     : IN    std_logic;                         --! Audio Clock in
    clk_24M576_n     : IN    std_logic;                         --! Audio Clock in
    clk_24M576_out   : OUT   std_logic;                         --! Audio Clock out

    se_clk           : IN    std_logic;                         --! Single Ended Clock Input
    
    deser_ic_lock    : IN    std_logic;                         --! Input Lock Signal from Deserialiser
    ser_ic_lock      : IN    std_logic;                         --! Input Lock Signal from Serialiser
    rst_deser_ic     : OUT   std_logic      := '0';             --! Reset to Deser IC
    rst_ser_ic       : OUT   std_logic      := '0';             --! Reset to Ser IC

    sdi_ck_sel0      : OUT   std_logic;                         --! Selection for pll clk in (HD 0, SD 1)
    sdi_ck_sel1      : OUT   std_logic;                         --! selection for external clock
    sdi_ck_en1       : OUT   std_logic;                         --! enable external clock

    --From LMH1982
    tof_p            : IN    std_logic;                         --! Top of Frame LVDS P
    tof_n            : IN    std_logic;                         --! Top of Frame LVDS N

    genlock_no_lock  : IN    std_logic;                         --! Genlock No Lock signal
    genlock_no_ref   : IN    std_logic;                         --! Genlock no Ref signal
    
    freerun          : OUT   std_logic;                         --! Freerun signal

    --From LMH1981
    hsync_p          : IN    std_logic;                         --! Genlock Hsync LVDS P
    hsync_n          : IN    std_logic;                         --! Genlock Hsync LVDS N
    
    vsync_p          : IN    std_logic;                         --! Genlock Vsync LVDS P
    vsync_n          : IN    std_logic;                         --! Genlock Vsync LVDS N
    
    oddeven_p        : IN    std_logic;                         --! Genlock odd/even frame LVDS P
    oddeven_n        : IN    std_logic;                         --! Genlock odd/even frame LVDS N
    
    vformat_p        : IN    std_logic;                         --! Genlock Vformat data P
    vformat_n        : IN    std_logic;                         --! Genlock VFormat data N

    ref_hsync        : OUT   STD_LOGIC;
    ref_vsync        : OUT   STD_LOGIC;

    i_addr           : IN    std_logic_vector(5 downto 0);      --! Register Address input
    i_wdata          : IN    std_logic_vector(15 downto 0);     --! Register Write Data
    i_rnw            : IN    std_logic;                         --! Register read not write
    o_rdata          : OUT   std_logic_vector(15 downto 0);     --! Register Read Data
            
    TESTCLK          : INOUT std_logic_vector(3 downto 0);

    i2s_ws           : OUT   std_logic;                         --! I2S Word select clock
    i2s_sck          : OUT   std_logic;                         --! I2S Serial clock
    i2s_sdi          : IN    std_logic_vector(7 DOWNTO 0);      --! I2S Serial data in
    i2s_sdo          : OUT   std_logic_vector(7 DOWNTO 0)       --! I2S Serial data out
  );
END ENTITY;

--! @brief Main Architecture
--! @details Implement the main components of the system - video RX, Datapath, Video TX and clock control/reset
ARCHITECTURE RTL OF ipt_top IS

  --! RX IO Component
  COMPONENT ipt_rx_io
	GENERIC
	(
    G_RTL_SIM         : boolean :=  FALSE                           --! Set to true for RTL Simulation
  );
  PORT
  (
    cpu_clk           : IN  std_logic;                              --! Fixed Rate CPU/System Clock
    cpu_rst           : IN  std_logic;                              --! System Wide Reset
    
    rx_lvds_p         : IN  std_logic_vector(4 downto 0);           --! RX Video LVDS Data P
    rx_lvds_n         : IN  std_logic_vector(4 downto 0);           --! RX Video LVDS Data N

    rx_clk1x000       : IN  std_logic;                              --! RX Input clock
    rx_clk2x000       : IN  std_logic;                              --! RX 2x Input clock
    rx_clk2x180       : IN  std_logic;                              --! 2X RX Rate Clock
    
    rx_freq           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);
    
    rx_data 		      : OUT std_logic_vector(19 downto 0);          --! Raw video data out
    rx_clk_en         : OUT std_logic
  );
  END COMPONENT;

  --! TX IO Component
  COMPONENT ipt_tx_io
	GENERIC
	(
    G_RTL_SIM         : BOOLEAN :=  FALSE                             --! Set to true for RTL Simulation
  );
  PORT
  (
    cpu_clk           : IN  STD_LOGIC;                                --! Fixed Rate CPU/System Clock
    cpu_rst           : IN  STD_LOGIC;                                --! System Wide Reset
    
    tx_clk1x000       : IN  STD_LOGIC;                                --! tx Video Clock
    tx_clk2x000       : IN  STD_LOGIC;                                --! Tx 2x video clock
    tx_clk2x180       : IN  STD_LOGIC;                                --! TX 2x180 video clock

    sdclken           : IN  STD_LOGIC;                                --! Standard definition clock phase
    freqselect        : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);             --! Output frequency - to allow SD transmission

    tx_data 		      : IN  STD_LOGIC_VECTOR(19 DOWNTO 0);            --! Raw video data out

    tx_lvds_p         : OUT STD_LOGIC_VECTOR(4 DOWNTO 0);             --! tx Video LVDS Data P
    tx_lvds_n         : OUT STD_LOGIC_VECTOR(4 DOWNTO 0);             --! tx Video LVDS Data N

    test              : OUT STD_LOGIC
  );
  END COMPONENT;
  
  --! Clock control and generation component  
  COMPONENT ipt_clock_top
  GENERIC
  (
    G_RTL_SIM           :   BOOLEAN;
    G_INCLUDE_AUDIO_HW  :   boolean := TRUE
  );
  PORT
  (
    fix_clk         : in  std_logic;    --! Fixed rate/cpu bus clk
    fix_rst         : in  std_logic;    --! Fixed/cpu reset signal
    
    rx_lvds_clk_p   : in  std_logic;    --! LVDS RX P clock
    rx_lvds_clk_n   : in  std_logic;    --! LVDS RX N clock
    rx_lvds_clk     : out std_logic;    --! Clock out for test
    
    rx_clk1x000     : out std_logic;    --! 1X RX rate clock
    rx_clk2x000     : out std_logic;    --! 2X RX Rate Clock
    rx_clk2x180     : out std_logic;    --! 2X RX Rate Clock

    sdfreq          : in  std_Logic;    --! RX Clock is SD?

    deser_ic_lock   : in  std_logic;    --! Deserialiser Lock
    ser_ic_lock     : in  std_logic;    --! Serialiser Lock    
    
    pll_clk_p       : in  std_logic;    --! PLL LVDS Clock in P
    pll_clk_n       : in  std_logic;    --! PLL LVDS Clock in N
    pll_clk_out     : out std_logic;    --! 27MHz PLL Clock output
    
    clk_24M576_p    : in  std_logic;    --! Audio Clock in
    clk_24M576_n    : in  std_logic;    --! Audio Clock in
    clk_24M576_out  : out std_logic;    --! Audio Clock out
    
    aud_clk         : OUT STD_LOGIC;    --! Synchronous 48KHz audio clock derived from 27MHz pll_clk_p/n input
    i2s_bit_clk     : OUT STD_LOGIC;    --! 3.072MHz bit clock for i2s output (64*48KHz)
    i2s_bit_en      : OUT STD_LOGIC;    --! 3.072MHz pulse on 24.576MHz clock (high for one cycle, once per bit)
    i2s_ws_clk      : OUT STD_LOGIC;    --! 48KHz clock for i2s l/r
    
    se_clk          : in  std_logic;    --! Single Ended Clock Input
    
    tx_clk1x000     : out std_logic;    --! Transmit 1X Rate Clock
    tx_clk2x000     : out std_logic;    --! Transmit 2X Rate Clock
    tx_clk2x180     : out std_logic;    --! Transmit 2X 180 Phase clock (Xilinx Only)
    tx_clk1x000_en  : out std_logic;    --! Transmit 1X Rate Clock enable
    
    tx_lvds_clk_p   : out std_logic;    --! LVDS TX P Clock
    tx_lvds_clk_n   : out std_logic;    --! LVDS TX N Clock    
    
    freqselect      : in  std_logic_vector(2 downto 0); --! Selected frequency
    
    status_clk      : out std_logic_vector(15 downto 0);
    control_clk     : in  std_logic_vector(15 downto 0)
  );
  END COMPONENT;
  
  --! Video timing component
  COMPONENT ipt_timing_top
  GENERIC
  (
    G_FIX_FREQ    : REAL RANGE 25000.0 to 100000.0:= 25175.0 --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );
  PORT
  (
    fix_clk           : IN  STD_LOGIC;
    fix_rst           : IN  STD_LOGIC;

    vid_clk           : IN  STD_LOGIC;
    vid_clk_en        : IN  STD_LOGIC;
    vid_rst           : IN  STD_LOGIC;

    rx_fvh            : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);
    rx_present        : IN  STD_LOGIC;
    rx_format         : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);
    rx_freq           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);

    dp_format         : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);
    dp_freq           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);
    
    --From LMH1982
    tof_p             : IN  STD_LOGIC;
    tof_n             : IN  STD_LOGIC;
    genlock_no_lock   : IN  STD_LOGIC;
    genlock_no_ref    : IN  STD_LOGIC;
    
    freerun           : OUT STD_LOGIC;
        
    --From LMH1981
    hsync_p           : IN  STD_LOGIC;
    hsync_n           : IN  STD_LOGIC;
    
    vsync_p           : IN  STD_LOGIC;
    vsync_n           : IN  STD_LOGIC;
    
    oddeven_p         : IN  STD_LOGIC;
    oddeven_n         : IN  STD_LOGIC;
    
    vformat_p         : IN  STD_LOGIC;
    vformat_n         : IN  STD_LOGIC;
    
    timing_fvh        : OUT STD_LOGIC_VECTOR(2 DOWNTO 0);
    timing_line       : OUT STD_LOGIC_VECTOR(10 DOWNTO 0);
    timing_format     : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);
    timing_freq       : OUT STD_LOGIC_VECTOR(2 DOWNTO 0);
    timing_trs        : OUT STD_LOGIC;
    ntsc_line20       : OUT STD_LOGIC;

    ipt_status_timing : OUT IPT_REG_STATUS_TYPE_TIMING;
    ipt_control       : IN  IPT_REG_CONTROL_TYPE;
    
    atrig             : OUT STD_LOGIC ;                        -- Trigger to start audio embed on video
    vctrl             : OUT STD_LOGIC ;                        -- Line select for audio control packet
    vswitch           : OUT STD_LOGIC ;                        -- Video switching line
    smpte352_tim      : OUT STD_LOGIC ;                        -- SMPTE 352 insertion timing
    edh_ap_tim        : OUT STD_LOGIC ;                        -- EDH active picture CRC calc enable
    edh_ff_tim        : OUT STD_LOGIC ;                        -- EDH full-field CRC calc enable
    edh_in_tim        : OUT STD_LOGIC ;                        -- EDH packet insert timing
    pat_tim           : OUT STD_LOGIC ;                        -- Test pattern generation start flag
    afncnt            : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Audio frame number max count
    audfrm            : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)      -- Audio frame number
  );
  END COMPONENT;

  --! Firmware register interface component
  COMPONENT ipt_reg
  GENERIC
  (
    G_ID_STRING   : STD_LOGIC_VECTOR:= x"1234"
  );
  PORT
  (
    i_rst         : in  std_logic;
    i_clk         : in  std_logic;
    i_addr        : in  std_logic_vector(5 downto 0);
    i_wdata       : in  std_logic_vector(15 downto 0);
    i_rnw         : in  std_logic;
    o_rdata       : out std_logic_vector(15 downto 0);
    
    --Status and Control Connections
    ipt_status    : IN  IPT_REG_STATUS_TYPE;
    ipt_control   : OUT IPT_REG_CONTROL_TYPE
  );
  END COMPONENT;
    
  --! RX Video processing component
  COMPONENT ipt_rx_vid_top
  GENERIC
  (
    G_SIMULATION  : BOOLEAN := FALSE;
    G_SIM_FREQ    : STD_LOGIC_VECTOR(2 downto 0) := "000";
    G_FIX_FREQ    : REAL RANGE 25000.0 to 100000.0:= 25175.0    --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );  
  PORT
  (
    --Video in:
    vid_clk           : in  std_logic;
    vid_clk_en        : in  std_logic;
    vid_2x_toggle     : IN STD_LOGIC ;                          --! Toggle signal generated from 2x (LVDS) clock
    vid_rst           : in  std_logic;
    vid_data_in       : in  std_logic_vector(19 downto 0);
    
    deser_lock        : in  std_logic;
    
    --Video out
    vid_data_out      : out std_logic_vector(19 downto 0);
    vid_trs_out       : out std_logic;
    vid_fvh_out       : out std_logic_vector(2 downto 0);
    vid_format_out    : out std_logic_vector(3 downto 0);
    vid_freq_out      : out std_logic_vector(2 downto 0);
    vid_present_out   : out std_logic;
    
    -- I2S audio output from embedded video
    i2s_sck           : IN  STD_LOGIC;                          --! I2S bit clock input (at 50x audio sample rate)
    i2s_ws            : IN  STD_LOGIC;                          --! I2S word select input
    i2s_sdo           : OUT STD_LOGIC;                          --! I2S serial audio data output

    --CPU Bus / fixed rate clock for std_detect
    fix_clk           : in  std_logic;

    --Status and control Registers:
    ipt_status_rx_vid : out IPT_REG_STATUS_TYPE_RX_VID;
    ipt_control       : in  IPT_REG_CONTROL_TYPE
  );
  END COMPONENT;    

  --! Input datapath Component
  COMPONENT ipt_datapath
  PORT
  (
    vid_rx_clk            : IN STD_LOGIC;
    vid_rx_data           : IN STD_LOGIC_VECTOR(19 DOWNTO 0);   -- Descrambled data from vid_rx_top
    
    vid_clk               : IN STD_LOGIC;                       -- PLL Generated video clock
    vid_clk_en            : IN STD_LOGIC;                       -- PLL Generated video clock enable
    vid_rst               : IN STD_LOGIC;                       -- Reset
    fix_clk               : IN STD_LOGIC;

    vid_data_out          : OUT STD_LOGIC_VECTOR(19 DOWNTO 0);

    timing_format         : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);
    timing_fvh            : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);
    timing_Freq           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);
    timing_line           : IN  STD_LOGIC_VECTOR(10 DOWNTO 0);
    timing_trs            : IN  STD_LOGIC;
    ntsc_line20           : IN  STD_LOGIC;                        -- Blank line 20 in NTSC only

    atrig                 : IN STD_LOGIC ;                        -- Trigger to start audio embed on video
    vctrl                 : IN STD_LOGIC ;                        -- Line select for audio control packet
    vswitch               : IN STD_LOGIC ;                        -- Video switching line
    smpte352_tim          : IN STD_LOGIC ;                        -- SMPTE 352 insertion timing
    edh_ap_tim            : IN STD_LOGIC ;                        -- EDH active picture CRC calc enable
    edh_ff_tim            : IN STD_LOGIC ;                        -- EDH full-field CRC calc enable
    edh_in_tim            : IN STD_LOGIC ;                        -- EDH packet insert timing
    afncnt                : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;    -- Audio frame number max count
    audfrm                : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Audio frame number
    pat_tim               : IN STD_LOGIC ;                        -- Test pattern generation start flag
    
    -- I2S audio input for embedding on SDI output
    i2s_sck               : IN STD_LOGIC;                         --! I2S bit clock input (at 50x audio sample rate)
    i2s_ws                : IN STD_LOGIC;                         --! I2S word select input
    i2s_sdi               : IN STD_LOGIC;                         --! I2S serial audio data input

    -- Control & status
    ipt_status_datapath   : OUT IPT_REG_STATUS_TYPE_DATAPATH;
    ipt_control           : IN  IPT_REG_CONTROL_TYPE;

    -- Test point
    test                  : OUT STD_LOGIC
  );
  END COMPONENT;

  --! SMPTE Scrambler component
  COMPONENT ipt_scrambler
  PORT
  (
    vid_rst        : IN  STD_LOGIC ;                      -- System reset
    vid_clk        : IN  STD_LOGIC ;                      -- Recovered input video clock at 74.25MHz nominal
    vid_clk_en     : IN  STD_LOGIC ;
    i              : IN  STD_LOGIC_VECTOR(19 DOWNTO 0) ;  -- Unscrambled video input
    o              : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)    -- Scrambled video output
  ) ;
  END COMPONENT;
    
  --! Clock domain sync fifo component    
  COMPONENT ipt_sync_fifo
  GENERIC
  (
    G_FIFO_WIDTH  :   integer
  );
  PORT
  (    
    rst           : in  std_logic;
  
    clk_in        : in  STD_LOGIC;
    clk_in_en     : in  STD_LOGIC;
    data_in       : in  STD_LOGIC_VECTOR(G_FIFO_WIDTH - 1 DOWNTO 0);
    
    clk_out       : in  STD_LOGIC;
    clk_out_en    : in  STD_LOGIC;
    data_out      : out STD_LOGIC_VECTOR(G_FIFO_WIDTH - 1 DOWNTO 0)   
  );
  END COMPONENT;

  --! Output timing generator component
  COMPONENT ipt_sync_gen
  PORT
  (
    rx_clk    : IN  STD_LOGIC;
    rx_fvh    : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);
    rx_format : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);

    hsync     : OUT STD_LOGIC;
    vsync     : OUT STD_LOGIC
  );
  END COMPONENT;

  SIGNAL rx_clk1x000      : STD_LOGIC;
  SIGNAL rx_clk2x000      : STD_LOGIC;
  SIGNAL rx_clk2x180      : STD_LOGIC;
  SIGNAL rx_clk1x000_en   : STD_LOGIC;
  
  SIGNAL rx_vid_data_raw  : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL rx_vid_data      : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL rx_lvds_clk      : STD_LOGIC;
  
  SIGNAL rx_vid_fvh       : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL rx_vid_freq      : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL rx_vid_format    : STD_LOGIC_VECTOR(3 DOWNTO 0);
  SIGNAL rx_vid_trs       : STD_LOGIC;
  SIGNAL rx_vid_present   : STD_LOGIC;
  
  SIGNAL tx_clk1x000      : STD_LOGIC;
  SIGNAL tx_clk2x000      : STD_LOGIC;
  SIGNAL tx_clk2x180      : STD_LOGIC;
  SIGNAL tx_vid_data      : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL tx_vid_data_raw  : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL tx_lvds_clk      : STD_LOGIC;
  SIGNAL tx_clk1x000_en   : STD_LOGIC;

  SIGNAL cpu_rst_n        : STD_LOGIC; 
  SIGNAL test_sig         : STD_LOGIC;

  SIGNAL timing_format    : STD_LOGIC_VECTOR(3 DOWNTO 0);
  SIGNAL timing_fvh       : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL timing_line      : STD_LOGIC_VECTOR(10 DOWNTO 0);
  SIGNAL timing_freq      : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL timing_trs       : STD_LOGIC;

  SIGNAL atrig            : STD_LOGIC ;                        -- Trigger to start audio embed on video
  SIGNAL vctrl            : STD_LOGIC ;                        -- Line select for audio control packet
  SIGNAL vswitch          : STD_LOGIC ;                        -- Video switching line
  SIGNAL smpte352_tim     : STD_LOGIC ;                        -- SMPTE 352 insertion timing
  SIGNAL edh_ap_tim       : STD_LOGIC ;                        -- EDH active picture CRC calc enable
  SIGNAL edh_ff_tim       : STD_LOGIC ;                        -- EDH full-field CRC calc enable
  SIGNAL edh_in_tim       : STD_LOGIC ;                        -- EDH packet insert timing
  SIGNAL afncnt           : STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Audio frame number max count
  SIGNAL audfrm           : STD_LOGIC_VECTOR(7 DOWNTO 0);      -- Audio frame number
  SIGNAL pat_tim          : STD_LOGIC;                         -- Test pattern generation start flag

  SIGNAL rx_data_sync_in  : STD_LOGIC_VECTOR(22 downto 0);
  SIGNAL rx_data_sync_out : STD_LOGIC_VECTOR(22 DOWNTO 0);
  SIGNAL rx_fvh_sync      : STD_LOGIC_VECTOR(2  DOWNTO 0);
  SIGNAL rx_data_sync     : STD_LOGIC_VECTOR(19  DOWNTO 0);
  
  SIGNAL vid_2x_toggle    : STD_LOGIC := '0';
  SIGNAL sdfreq           : STD_LOGIC ;
  SIGNAL ntsc_line20      : STD_LOGIC ;
  
  SIGNAL ipt_status       : IPT_REG_STATUS_TYPE ;  
  SIGNAL ipt_control      : IPT_REG_CONTROL_TYPE;

  SIGNAL clk_24M576       :  STD_LOGIC;                         --! Audio clock
  
  ATTRIBUTE keep : string;
  ATTRIBUTE keep of rx_clk1x000 : signal is "TRUE";
  ATTRIBUTE keep of rx_clk2x000 : signal is "TRUE";
  ATTRIBUTE keep of tx_clk1x000 : signal is "TRUE";
  ATTRIBUTE keep of tx_clk2x000 : signal is "TRUE";
  
  SIGNAL i_i2s_ws         : STD_LOGIC;
  SIGNAL i_i2s_sck        : STD_LOGIC;  
  SIGNAL i_i2s_sdo        : STD_LOGIC;  
  

BEGIN

  ipt_status.ipt_status_reset.status_rst <= X"000" & deser_ic_lock & ser_ic_lock & cpu_rst_n & cpu_rst;

  cpu_rst_n <= not cpu_rst; 

  --! RX IO Component
  --! Performs input DDR and 5 bit to 20 bit (1:4) demultiplex
  u_ipt_rx_io : ipt_rx_io
	GENERIC MAP
	(
    G_RTL_SIM     => G_RTL_SIM           
  )
  PORT MAP
  (
    cpu_clk       => cpu_clk,
    cpu_rst       => cpu_rst,
    
    rx_lvds_p     => rx_lvds_p,
    rx_lvds_n     => rx_lvds_n,

    rx_clk1x000   => rx_clk1x000,
    rx_clk2x000   => rx_clk2x000,
    rx_clk2x180   => '0',
    
    rx_freq       => rx_vid_freq,
    
    rx_data 		  => rx_vid_data_raw,
    rx_clk_en     => rx_clk1x000_en
  );
      
  --! RX Video analysis component
  --! Performs input descrambling, standard detection and analysis
  u_ipt_rx_vid_top : ipt_rx_vid_top
  GENERIC MAP
  (
    G_SIMULATION  => G_RTL_SIM,
    G_SIM_FREQ    => G_SIM_FREQ,
    G_FIX_FREQ    => G_FIX_FREQ    
  )
  PORT MAP
  (
    -- Video in:
    vid_clk               => rx_clk1x000,
    vid_clk_en            => rx_clk1x000_en,
    vid_2x_toggle         => vid_2x_toggle,
    vid_rst               => cpu_rst,
    vid_data_in           => rx_vid_data_raw,
    
    deser_lock            => '1',
    
    -- Video out
    vid_data_out          => rx_vid_data,
    vid_trs_out           => rx_vid_trs,
    vid_fvh_out           => rx_vid_fvh,
    vid_format_out        => rx_vid_format,
    vid_freq_out          => rx_vid_freq,
    vid_present_out       => rx_vid_present,

    -- I2S audio output from embedded video
    i2s_sck               => i_i2s_sck,
    i2s_ws                => i_i2s_ws,
    i2s_sdo               => i_i2s_sdo,

    -- CPU Bus / fixed rate clock for std_detect
    fix_clk               => cpu_clk,
    
    -- Status and control Registers:
    ipt_status_rx_vid     => ipt_status.ipt_status_rx_vid,
    ipt_control           => ipt_control
  );

  i2s_sck <= i_i2s_sck ;
  i2s_ws  <= i_i2s_ws ;
  i2s_sdo <= (OTHERS => i_i2s_sdo) ;
  
  --! Output h+v sync generator component.
  --! Take extracted timing and generate sync signals for the PLL  
  u_ipt_sync_gen : ipt_sync_gen
  PORT MAP
  (
    rx_clk    => rx_clk1x000,
    rx_fvh    => rx_vid_fvh,
    rx_format => rx_vid_format,
    
    hsync     => ref_hsync,
    vsync     => ref_vsync   
  );
  
  rx_data_sync_in  <= rx_vid_fvh & rx_vid_data;
  
  --! FIFO to sync between rx and tx clock domains.
  u_sync_fifo : ipt_sync_fifo
  GENERIC MAP
  (
    G_FIFO_WIDTH  => 23
  )
  PORT MAP
  (
    rst           => cpu_rst,
    
    clk_in        => rx_clk1x000,
    clk_in_en     => rx_clk1x000_en,
    data_in       => rx_data_sync_in,
    
    clk_out       => tx_clk1x000,
    clk_out_en    => tx_clk1x000_en,
    data_out      => rx_data_sync_out
  );

  rx_data_sync     <= rx_data_sync_out(19 downto 0);
  rx_fvh_sync      <= rx_data_sync_out(22 downto 20);
  
  --! Datapath component.
  --! Instantiates test pattern generator and ancillary data insertion modules.
  u_ipt_datapath : ipt_datapath
  PORT MAP
  (
    vid_rx_clk          => tx_clk1x000,
    vid_rx_data         => rx_data_sync,
    
    vid_clk             => tx_clk1x000,
    vid_clk_en          => tx_clk1x000_en,
    vid_rst             => cpu_rst,
    fix_clk             => cpu_clk,

    timing_format       => timing_format,
    timing_fvh          => timing_fvh,
    timing_line         => timing_line,
    timing_freq         => timing_freq,
    timing_trs          => timing_trs,
    ntsc_line20         => ntsc_line20,

    vid_data_out        => tx_vid_data,

    atrig               => atrig,
    vctrl               => vctrl,
    vswitch             => vswitch,
    smpte352_tim        => smpte352_tim,
    edh_ap_tim          => edh_ap_tim,
    edh_ff_tim          => edh_ff_tim,
    edh_in_tim          => edh_in_tim,
    afncnt              => afncnt,
    audfrm              => audfrm,
    pat_tim             => pat_tim,
    
    i2s_sck             => '0',
    i2s_sdi             => '0',
    i2s_ws              => '0',
    
    ipt_status_datapath => ipt_status.ipt_status_datapath,
    ipt_control         => ipt_control,

    test                => test_sig
  );


  sdfreq <= '1' when rx_vid_freq = "000" else '0';
  --! Clock generation and control component.
  --! Generate DDR and Video rate clocks and control switching between them.
  u_ipt_clock_top : ipt_clock_top
  GENERIC map
  (
    G_RTL_SIM           => G_RTL_SIM, 
    G_INCLUDE_AUDIO_HW  => FALSE
  )
  PORT MAP
  (
    fix_clk         => cpu_clk,
    fix_rst         => cpu_rst,

    rx_lvds_clk_p   => rx_lvds_clk_p,
    rx_lvds_clk_n   => rx_lvds_clk_n,
    rx_lvds_clk     => open,

    rx_clk1x000     => rx_clk1x000,
    rx_clk2x000     => rx_clk2x000,
    rx_clk2x180     => open,

    deser_ic_lock   => deser_ic_lock,
    ser_ic_lock     => ser_ic_lock,

    sdfreq          => sdfreq,

    i2s_bit_clk     => i_i2s_sck,
    i2s_bit_en      => OPEN,
    i2s_ws_clk      => i_i2s_ws,

    pll_clk_p       => pll_clk_p,
    pll_clk_n       => pll_clk_n,
    pll_clk_out     => pll_clk_out,

    clk_24M576_p    => clk_24M576_p,
    clk_24M576_n    => clk_24M576_n,
    clk_24M576_out  => clk_24M576,

    aud_clk         => OPEN,

    se_clk          => se_clk,

    tx_clk1x000     => tx_clk1x000,
    tx_clk2x000     => tx_clk2x000,
    tx_clk2x180     => open,
    tx_clk1x000_en  => tx_clk1x000_en,

    tx_lvds_clk_p   => tx_lvds_clk_p,
    tx_lvds_clk_n   => tx_lvds_clk_n,

    freqselect      => timing_freq,

    status_clk      => ipt_status.ipt_status_clock.status_clk,
    control_clk     => ipt_control.control_clk
  );
  
  clk_24M576_out <= clk_24M576;
  
  sdi_ck_sel0 <= '0' when timing_freq = "000" else '1';  
  sdi_ck_sel1 <= '0' when timing_freq = "000" else '1';
  sdi_ck_en1  <= '1';
  
  
  --! Video timing and genlock component
  --! Generate all necessary video timing signals, and interface with genlock.
  u_ipt_timing_top : ipt_timing_top
  GENERIC MAP
  (
    G_FIX_FREQ        => G_FIX_FREQ
  )
  PORT MAP
  (
    fix_clk           => cpu_clk,
    fix_rst           => cpu_rst,
    
    vid_clk           => tx_clk1x000,
    vid_clk_en        => tx_clk1x000_en,
    vid_rst           => cpu_rst,
    
    rx_fvh            => rx_fvh_sync,   
    rx_present        => rx_vid_present,
    rx_format         => rx_vid_format,
    rx_freq           => rx_vid_freq,
    
    dp_format         => ipt_control.control_dp_format(3 downto 0),
    dp_freq           => ipt_control.control_dp_freq(2 downto 0),

    --From LMH1982
    tof_p             => tof_p,
    tof_n             => tof_n,
    genlock_no_lock   => genlock_no_lock ,
    genlock_no_ref    => genlock_no_ref,
        
    freerun           => freerun,
        
    --From LMH1981
    hsync_p           => hsync_p,
    hsync_n           => hsync_n,
    
    vsync_p           => vsync_p,
    vsync_n           => vsync_n,
    
    oddeven_p         => oddeven_p,
    oddeven_n         => oddeven_n,
    
    vformat_p         => vformat_p,
    vformat_n         => vformat_n,
    
    timing_fvh        => timing_fvh,
    timing_line       => timing_line,
    timing_format     => timing_format,
    timing_freq       => timing_freq,
    timing_trs        => timing_trs,
    ntsc_line20       => ntsc_line20,

    ipt_status_timing => ipt_status.ipt_status_timing,
    ipt_control       => ipt_control, 
    
    atrig             => atrig,
    vctrl             => vctrl,
    vswitch           => vswitch,
    smpte352_tim      => smpte352_tim,
    edh_ap_tim        => edh_ap_tim,
    edh_ff_tim        => edh_ff_tim,
    edh_in_tim        => edh_in_tim,
    afncnt            => afncnt,
    audfrm            => audfrm,
    pat_tim           => pat_tim
  );

  --! Output video scrambler component.
  --! Perform SMPTE polynomial scrambling for output video
  u_ipt_scrambler : ipt_scrambler
  PORT MAP
  (
    vid_rst       => cpu_rst,
    vid_clk       => tx_clk1x000,
    vid_clk_en    => tx_clk1x000_en,
    i             => tx_vid_data,
    o             => tx_vid_data_raw
  ) ;

  --! Transmit IO component
  --! Perform 20 bit to 5 bit (4:1) multiplex and DDR output.
  u_ipt_tx_io : ipt_tx_io
	GENERIC MAP
	(
    G_RTL_SIM     => G_RTL_SIM           
  )
  PORT MAP
  (
    cpu_clk       => cpu_clk,
    cpu_rst       => cpu_rst,

    tx_clk1x000   => tx_clk1x000,
    tx_clk2x000   => tx_clk2x000,
    tx_clk2x180   => '0',

    sdclken       => tx_clk1x000_en,
    freqselect    => timing_freq,

    tx_data       => tx_vid_data_raw,

    tx_lvds_p     => tx_lvds_p,
    tx_lvds_n     => tx_lvds_n,
    
    test          => open
  );

  --! Video firmware register interface component.
  --! Provide access to control and status registers for system microcontroller.
  u_ipt_reg : ipt_reg
  GENERIC MAP
  (
    G_ID_STRING   => X"1234"
  )
  PORT MAP
  (
    i_rst         => cpu_rst,
    i_clk         => cpu_clk,
    i_addr        => i_addr,
    i_wdata       => i_wdata,
    i_rnw         => i_rnw,
    o_rdata       => o_rdata,

    -- Status and Control bus connections
    ipt_status    => ipt_status,
    ipt_control   => ipt_control
  );


  TESTCLK(0) <= tof_p;
  TESTCLK(1) <= test_sig;
  
  PROCESS (rx_clk2x000)
  BEGIN
    IF (rising_edge(rx_clk2x000)) THEN
      vid_2x_toggle <= not vid_2x_toggle;
    END IF;
  END PROCESS;
  
  
END ARCHITECTURE;
