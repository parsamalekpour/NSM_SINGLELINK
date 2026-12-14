-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_rx_vid_top.vhd,v $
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
-- $Revision: 1.5 $ $Date: 2010/11/29 11:48:05 $
--
-- Description:
-- Performs input video analysis.  This module descrambles the input video.  It 
-- is then fed to modules which perform error checking, audio extraction, 
-- SMPTE352 ID Extraction and status monitoring.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_rx_vid_top.vhd,v 1.5 2010/11/29 11:48:05 justin.sibley Exp $
-- $Name: 1.4 $
-- $Log: ipt_rx_vid_top.vhd,v $
-- Revision 1.5  2010/11/29 11:48:05  justin.sibley
-- Clock enable RX datapath
--
-- Revision 1.4  2009/10/09 16:09:21  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/11/20 18:00:35  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/07 19:27:15  justin.sibley
-- Fixed lots of stuff:
--  - Genlock now functions correctly
--  - Create RAM modules for audio and missing testpattern, these should now work
--  - Cleaned up lots of video timing issues
--  - Fixed some timing problems with Xilinx Code
--  - Tidied up datapath / cleaned up video timing and delays
--  - Added TRS and Pattern timing flags
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


--! Use IEEE Library
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

--! Use project defines
library work;
use work.ipt_include.all;

--! Performs all input video processing

--! This module performs input descrambling, standard detection and analysis.
ENTITY ipt_rx_vid_top IS
GENERIC
(
  G_SIMULATION  : BOOLEAN := FALSE;                              --! Set to enable simulation speedups
  G_SIM_FREQ    : STD_LOGIC_VECTOR(2 downto 0) := "000";         --! Force frequency for RTL simulation
  G_FIX_FREQ    : REAL RANGE 25000.0 to 100000.0:= 25175.0       --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
);
PORT
(
  --Video in:
  vid_clk               : in  std_logic;                         --! Input video Clock
  vid_clk_en            : in  std_logic;                         --! Input video Clock enable
  vid_2x_toggle         : IN  STD_LOGIC ;                        --! Toggle signal generated from 2x (LVDS) clock
  vid_rst               : in  std_logic;                         --! Input reset
  vid_data_in           : in  std_logic_vector(19 downto 0);     --! Input (scrambled) video data

  deser_lock            : in  std_logic;                         --! Lock from deserialiser for status monitoring
  
  --Video out
  vid_data_out          : out std_logic_vector(19 downto 0);     --! Descrambled video data out
  vid_trs_out           : out std_logic;                         --! Extracted timing (mark start of TRS Sequence)
  vid_fvh_out           : out std_logic_vector(2 downto 0);      --! Extracted video timing (Field, Vertical, Horizontal)
  vid_format_out        : out std_logic_vector(3 downto 0);      --! Detected video format
  vid_freq_out          : out std_logic_vector(2 downto 0);      --! Detected video frequency
  vid_present_out       : out std_logic;                         --! Video Present

  -- I2S audio output from embedded video
  i2s_sck               : IN  STD_LOGIC;                         --! I2S bit clock input (at 50x audio sample rate)
  i2s_ws                : IN  STD_LOGIC;                         --! I2S word select input
  i2s_sdo               : OUT STD_LOGIC;                         --! I2S serial audio data output

  --CPU Bus / fixed rate clock for std_detect
  fix_clk               : in  std_logic;                         --! Fixed rate CPU clock

  --Status and control Registers:
  ipt_status_rx_vid     : out IPT_REG_STATUS_TYPE_RX_VID;        --! Output video input status bus
  ipt_control           : in  IPT_REG_CONTROL_TYPE               --! Input control bus
);  
END ENTITY;

--! Architecture of ipt_rx_vid_top

ARCHITECTURE RTL OF ipt_rx_vid_top IS
  
  --! SMPTE Descrambler
  COMPONENT Descrambler IS
  GENERIC (
    G_SIMULATION   :   BOOLEAN := FALSE
  );
  PORT
  (
    rstN          : IN STD_LOGIC ;                        --! System reset
    clk           : IN STD_LOGIC ;                        --! Input video clock at 74.25MHz nominal
    clken         : IN STD_LOGIC ;
    clkfrq        : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Detected input clock frequency
    i             : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    --! Scrambled video input from LVDS I/F
    trs           : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Input TRS signals
    present       : OUT STD_LOGIC ;                       --! Valid signal present
    vout          : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Descrambled input video
  ) ;
  END COMPONENT;  

  --! Standard Detection Component:
  COMPONENT ipt_std_detect
  GENERIC
  (
    G_RTL_SIM     : BOOLEAN := FALSE;
    G_SIM_FREQ    : STD_LOGIC_VECTOR(2 downto 0) := "010";
    G_FIX_FREQ    : REAL RANGE 25000.0 to 100000.0:= 25175.0 --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz

  );
  PORT
  (
    vid_rst       : IN STD_LOGIC ;                        -- System reset
    vid_clk       : IN STD_LOGIC ;                        -- Input video clock
    vid_clk_en    : IN STD_LOGIC ;                        -- Input video clock enable
    vid_2x_toggle : IN STD_LOGIC ;                        --! Toggle signal generated from 2x (LVDS) clock
    fix_clk       : IN STD_LOGIC ;                        -- CPU bus fixed-frequency clock
    present       : IN STD_LOGIC ;                        -- Input signal present
    fvh           : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     -- Video timing signals
    clkfrq        : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) ;    -- Detected clock frequency
    format        : OUT STD_LOGIC_VECTOR(3 DOWNTO 0) ;    -- Input format number
    status_clk_cnt: out std_logic_vector(15 downto 0)     --Count of video clocks
  ) ;
  END COMPONENT;  
  
  --! CRC Check controller:
  COMPONENT ipt_crc_ctrl IS
  PORT
  (
    fix_clk                    : IN  STD_LOGIC ;                      -- Fixed rate clock for timeout
    vid_rst                    : IN  STD_LOGIC ;                      -- System master reset
    vid_clk                    : IN  STD_LOGIC ;                      -- SDI video input clock 74.25MHz
    vid_clk_en                 : IN  STD_LOGIC ;                      -- clock enable
    present                    : IN  STD_LOGIC ;                      -- Valid signal present
    lock                       : IN  STD_LOGIC ;                      -- Any signal present?
    crc_rst_req                : IN  STD_LOGIC ;                      -- Manual Override for CRC reset
    holdover_mode_sel          : IN  STD_LOGIC ;                      -- Select holdover mode behaviour.
    crc_cnt_rst                : OUT STD_LOGIC ;                      -- Reset CRC error counter
    crc_cnt_inhibit            : OUT STD_LOGIC                        -- Prevent CRC error counter from incrementing
  ) ;
  END COMPONENT;

  --! CRC Checking component:
  COMPONENT ipt_crc_chk
  PORT
  (
    vid_rst                    : IN  STD_LOGIC ;                      -- System master reset
    vid_clk                    : IN  STD_LOGIC ;                      -- SDI video input clock 74.25MHz
    vid_clk_en                 : IN  STD_LOGIC ;                      -- clock enable
    format                     : IN  STD_LOGIC_VECTOR(3 DOWNTO 0) ;   -- Format number
    vin                        : IN  STD_LOGIC_VECTOR(19 DOWNTO 0) ;  -- SDI video input
    present                    : IN  STD_LOGIC ;                      -- Valid signal present
    crcvid_rst                 : IN  STD_LOGIC ;                      -- Reset CRC error counter
    crc_cnt_inhibit            : IN  STD_LOGIC ;                      -- Prevent CRC error counter from incrementing  
    crc_good                   : OUT STD_LOGIC ;                      -- Flag to mark CRC good (e.g. checking is running);
    crccnt                     : OUT STD_LOGIC_VECTOR(14 DOWNTO 0)    -- CRC error counter output
  ) ;
  END COMPONENT;
  
  --! EDH Checking component:
  COMPONENT ipt_edh_chk
  PORT
  (
    rstN          : IN STD_LOGIC ;                        -- System reset
    vclk          : IN STD_LOGIC ;                        -- Video clock
    vclken        : IN STD_LOGIC ;                        -- Video clock enable
    present       : IN STD_LOGIC ;                        -- Input video present
    format        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     -- Input video format bus
    trs           : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     -- Input TRS
    vdata         : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    -- Input video bus
    rst_cnt       : IN STD_LOGIC;                         -- EDH Error Counter Reset
    edh_cnt_inhibit: IN STD_LOGIC;                        -- Prevent EDH errors from being counted
    edh_data      : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);    -- EDH input status
    status_apcrc_err: OUT STD_LOGIC_VECTOR(15 DOWNTO 0);  --16 bit edh error counters
    status_ffcrc_err: OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
  ) ;
  END COMPONENT ;

  --! SMPTE 352 packet extract
  COMPONENT ipt_smpte352_extract
  PORT
  (
    rstN          : IN STD_LOGIC ;                        -- System reset
    vclk          : IN STD_LOGIC ;                        -- Video clock
    vclken        : IN STD_LOGIC ;                        -- Video clock enable
    present       : IN STD_LOGIC ;                        -- Input video present
    format        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     -- Input video format
    vtrs          : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     -- Input TRS
    vdata         : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    -- Input video bus
    smpte352_ext  : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) ;   -- SMPTE 352 extracted data bytes
    smpte352_det  : OUT STD_LOGIC                         -- SMPTE 352 packet detected
  ) ;
  END COMPONENT ;

  --! Read the embedded audio input status (and output channels 1 & 2 to I2S)
  COMPONENT AudioIn
  PORT 
  (
    rstN        : IN STD_LOGIC ;                        --! Master reset input
    vclk        : IN STD_LOGIC ;                        --! Video clock input
    vclken      : IN STD_LOGIC ;                        --! Video clock enable
    present     : IN STD_LOGIC ;                        --! Input video present
    format      : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     --! Current video format
    vtrs        : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Input TRS
    vdata       : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    --! Video data input with embedded audio
    aud_grp_det : OUT STD_LOGIC_VECTOR(15 DOWNTO 0) ;   --! Detected audio groups
    i2s_outen   : IN STD_LOGIC ;                        --! I2S output enable
    sck         : IN STD_LOGIC ;                        --! I2S bit clock input (at 64x audio sample rate)
    ws          : IN STD_LOGIC ;                        --! I2S word select input
    sdo         : OUT STD_LOGIC;                        --! I2S serial audio data output
    i2s_test    : IN  STD_LOGIC                         --! Enable i2s alignment/test pattern
  ) ;
  END COMPONENT ;

--  COMPONENT audio_extract_top IS
--  GENERIC (
--    G_AUDEXT_OUTPUT_I2S     : integer RANGE 0 TO 2 := 0
--  );
--  PORT (
--    vid_clk       :         IN    STD_LOGIC;                        --! Input video clock
--    vid_clk_en    :         IN    STD_LOGIC;                        --! Video clock enable
--    vid_freq      :         IN    STD_LOGIC_VECTOR(2  DOWNTO 0);     --! Input video frequency
--    vid_format    :         IN    STD_LOGIC_VECTOR(3  DOWNTO 0);     --! Input video format
--    vid_data      :         IN    STD_LOGIC_VECTOR(19 DOWNTO 0);     --! Video data input
--    vid_present   :         IN    STD_LOGIC;                        --! Video input present
--    
--    cpu_clk       :         IN    STD_LOGIC;                        --! Register interface clock
--    audio_control :         IN  std_logic_vector(7 DOWNTO 0);
--    audio_presence:         OUT std_logic_vector(7 DOWNTO 0);
--    audio_status  :         OUT std_logic_vector(7 DOWNTO 0);
--    error_status  :         OUT std_logic_vector(7 DOWNTO 0);
--    error_reset   :         IN  std_logic_vector(7 DOWNTO 0);
--    fifo_status   :         OUT std_logic_vector(7 DOWNTO 0);
--    csram_addr    :         IN  std_logic_vector(5 DOWNTO 0);
--    csram_data    :         OUT std_logic_vector(7 DOWNTO 0);
--    
--    aud_aes_clk   :         IN  std_logic;                          --! 24.576MHz clock for AES output
--    aud_clk       :         IN  std_logic;                          --! I2S bit clock input (at 64x audio sample rate)
--    aud_de        :         OUT std_logic;                          --! Audio output data enable
--    aud_ext_ws    :         IN  std_logic;                          --! External ws input
--    aud_ws        :         OUT std_logic;                          --! I2S word select input
--    aud_data      :         OUT std_logic;                          --! I2S serial audio data output
--    aud_aes_data  :         OUT std_logic                           --! AES Serial data output    
--  );
--  END COMPONENT;  
  
  --! RX Video status monitor
  COMPONENT ipt_rx_vid_mon 
  port
  (
    fix_clk      : in std_logic;
    vid_clk      : in std_logic;
    vid_clk_en   : IN STD_LOGIC ;                        -- Video clock enable
    vid_rst      : in std_logic;
    
    deser_lock   : in std_logic;
    descram_lock : in std_logic;
    
    rst_flag     : in std_logic;
    
    deser_flag   : out std_logic;
    descram_flag : out std_logic;
    vid_rst_flag : out std_logic
    
  );
  end COMPONENT;


  SIGNAL    vid_descram_fvh    : STD_LOGIC_VECTOR(2 downto 0);
  SIGNAL    vid_descram_trs    : STD_LOGIC;
  SIGNAL    vid_descram_present: STD_LOGIC;
  SIGNAL    vid_descram_out    : STD_LOGIC_VECTOR(19 downto 0);
  
  SIGNAL    vid_std_freq       : STD_LOGIC_VECTOR(2 downto 0);
  SIGNAL    vid_std_format     : STD_LOGIC_VECTOR(3 downto 0);
  
  SIGNAL    edh_data           : STD_LOGIC_VECTOR(31 DOWNTO 0);
  SIGNAL    vid_rstN           : STD_LOGIC;
  
  SIGNAL    deser_flag       : STD_LOGIC;
  SIGNAL    descram_flag     : STD_LOGIC;
  SIGNAL    vid_rst_flag     : STD_LOGIC;
  
  SIGNAL    crc_cnt_rst      : STD_LOGIC;
  SIGNAL    crc_cnt_inhibit  : STD_LOGIC;
  SIGNAL    crc_rst_req      : STD_LOGIC;
  
  SIGNAL    smpte_352_det    : STD_LOGIC;
    
BEGIN
  
  vid_rstN <= NOT vid_rst;

  -------------------------------------------------------------------------------------------------
  --! DESCRAMBLER COMPONENT:
  -------------------------------------------------------------------------------------------------
  u_descrambler : Descrambler
  GENERIC MAP
  (
    G_SIMULATION=> G_SIMULATION   
  )
  PORT MAP
  (
    rstN        => vid_rstN,
    clk         => vid_clk,
    clken       => vid_clk_en,
    clkfrq      => vid_std_freq,
    i           => vid_data_in,
    trs         => vid_descram_fvh,
    present     => vid_descram_present,
    vout        => vid_descram_out
  ) ;
    
  
  -------------------------------------------------------------------------------------------------
  --! STANDARD DETECT:
  -------------------------------------------------------------------------------------------------
  u_ipt_std_detect : ipt_std_detect
  GENERIC MAP
  (
    G_RTL_SIM     => G_SIMULATION,
    G_SIM_FREQ    => G_SIM_FREQ,
    G_FIX_FREQ    => G_FIX_FREQ
  )
  PORT MAP
  (
    vid_rst         => vid_rst,
    vid_clk         => vid_clk,
    vid_clk_en      => vid_clk_en,
    vid_2x_toggle   => vid_2x_toggle ,
    fix_clk         => fix_clk,
    present         => vid_descram_present,
    fvh             => vid_descram_fvh,
    clkfrq          => vid_std_freq,
    format          => vid_std_format,
    status_clk_cnt  => ipt_status_rx_vid.status_clk_cnt
  ) ;

  crc_rst_req <= '1' when (vid_descram_present = '0') or (ipt_control.control_rx_vid_crc(0)='1') else '0';
  
  -------------------------------------------------------------------------------------------------
  --! CRC/EDH CHECK CONTROLLER:
  -------------------------------------------------------------------------------------------------
  u_ipt_crc_ctrl : ipt_crc_ctrl
  PORT MAP
  (
    fix_clk           => fix_clk,
    vid_rst           => vid_rst,
    vid_clk           => vid_clk,
    vid_clk_en        => vid_clk_en,
    present           => vid_descram_present,
    lock              => deser_lock,
    crc_rst_req       => crc_rst_req,
    holdover_mode_sel => ipt_control.control_rx_vid_crc(2),
    crc_cnt_rst       => crc_cnt_rst,
    crc_cnt_inhibit   => crc_cnt_inhibit            
  ) ;

  -------------------------------------------------------------------------------------------------
  --! CRC CHECK:
  -------------------------------------------------------------------------------------------------
  u_ipt_crc_chk : ipt_crc_chk
  PORT MAP
  (
    vid_rst         => vid_rst,
    vid_clk         => vid_clk,
    vid_clk_en      => vid_clk_en,
    format          => vid_std_format,
    vin             => vid_descram_out,
    present         => vid_descram_present,
    crcvid_rst      => crc_cnt_rst,
    crc_cnt_inhibit => crc_cnt_inhibit,
    crc_good        => ipt_status_rx_vid.status_rx_vid_crc(15),
    crccnt          => ipt_status_rx_vid.status_rx_vid_crc(14 downto 0)    
  ) ;


  -------------------------------------------------------------------------------------------------
  --! EDH CHECK:
  -------------------------------------------------------------------------------------------------
  u_ipt_edh_chk : ipt_edh_chk
  PORT MAP
  (
    rstN             => vid_rstN,
    vclk             => vid_clk,
    vclken           => vid_clk_en,
    present          => vid_descram_present,
    format           => vid_std_format,
    trs              => vid_descram_fvh,
    vdata            => vid_descram_out,
    rst_cnt          => crc_cnt_rst,
    edh_cnt_inhibit  => crc_cnt_inhibit,
    edh_data         => edh_data,
    status_apcrc_err => ipt_status_rx_vid.status_rx_vid_edh_ap,
    status_ffcrc_err => ipt_status_rx_vid.status_rx_vid_edh_ff
  ) ;

  ipt_status_rx_vid.status_rx_vid_edh1 <= edh_data(15 DOWNTO 0);
  ipt_status_rx_vid.status_rx_vid_edh2 <= edh_data(31 DOWNTO 16);

  -----------------------------------------------------------------------------
  --! SMPTE 352 "video payload ID" packet detect/extract
  -----------------------------------------------------------------------------
  u_smpte352_extract : ipt_smpte352_extract
  PORT MAP
  (
    rstN                        => vid_rstN,
    vclk                        => vid_clk,
    vclken                      => vid_clk_en,    
    present                     => vid_descram_present,
    format                      => vid_std_format,
    vtrs                        => vid_descram_fvh,
    vdata                       => vid_descram_out,
    smpte352_ext(31 DOWNTO 16)  => ipt_status_rx_vid.status_smpte352_in1,
    smpte352_ext(15 DOWNTO 0)   => ipt_status_rx_vid.status_smpte352_in2,
    smpte352_det                => smpte_352_det
  ) ;

  -----------------------------------------------------------------------------
  --! Input embedded audio detector and extractor
  -----------------------------------------------------------------------------
  --! Read the embedded audio input status (and output channels 1 & 2 to I2S)
  u_audio_in : AudioIn
  PORT MAP
  (
    rstN                        => vid_rstN,
    vclk                        => vid_clk,
    vclken                      => vid_clk_en,    
    present                     => vid_descram_present,
    format                      => vid_std_format,
    vtrs                        => vid_descram_fvh,
    vdata                       => vid_descram_out,
    aud_grp_det                 => ipt_status_rx_vid.status_audio_in,       --! Detected audio groups
    i2s_outen                   => ipt_control.control_audio_in(0),         --! I2S output enable
    sck                         => i2s_sck,                                 --! I2S bit clock input (at 64x audio sample rate)
    ws                          => i2s_ws,                                  --! I2S word select input
    sdo                         => i2s_sdo,                                 --! I2S serial audio data output
    i2s_test                    => '0'                                      --! Enable i2s alignment/test pattern
  ) ;
  

  -------------------------------------------------------------------------------------------------
  -- OUTPUT MAPPINGS:
  -------------------------------------------------------------------------------------------------
  vid_data_out    <= vid_descram_out;
  vid_freq_out    <= vid_std_freq;
  vid_format_out  <= vid_std_format;
  vid_trs_out     <= vid_descram_trs;       
  vid_fvh_out     <= vid_descram_fvh;
  vid_present_out <= vid_descram_present;

  
  -------------------------------------------------------------------------------------------------
  -- STATUS AND CONTROL MAPPING:
  -------------------------------------------------------------------------------------------------
  PROCESS (fix_clk)
  BEGIN
    IF (rising_edge(fix_clk)) THEN
      ipt_status_rx_vid.status_rx_vid      <= ( "000000000000" & vid_rst_flag & deser_flag & descram_flag & vid_descram_present );
      ipt_status_rx_vid.status_rx_vid_std  <= ( "000" & smpte_352_det & "0" & vid_std_freq & "0000" & vid_std_format );
    END IF;
  END PROCESS;
  
  --Status Monitor
  u_ipt_rx_vid_mon : ipt_rx_vid_mon 
  PORT MAP
  (
    fix_clk         => fix_clk,
    
    vid_clk         => vid_clk,
    vid_clk_en      => vid_clk_en,
    vid_rst         => vid_rst,
    
    rst_flag        => ipt_control.control_rx_vid_crc(1),
    
    deser_lock      => deser_lock,
    descram_lock    => vid_descram_present,
    
    deser_flag      => deser_flag,
    descram_flag    => descram_flag,
    vid_rst_flag    => vid_rst_flag  
  );
  
  
END ARCHITECTURE;