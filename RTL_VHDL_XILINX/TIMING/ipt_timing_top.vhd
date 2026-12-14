-----------------------------------------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_timing_top.vhd,v $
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
-- $Revision: 1.5 $ $Date: 2009/10/09 16:09:22 $
--
-- Description:
-- Synchronise video data and timing across rx and tx clock domains.
-- ------------------------------------------------------------------------------
-- $Id: ipt_timing_top.vhd,v 1.5 2009/10/09 16:09:22 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_timing_top.vhd,v $
-- Revision 1.5  2009/10/09 16:09:22  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.4  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.3  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.2  2008/09/12 16:15:46  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/07 19:27:16  justin.sibley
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
library ieee;
use ieee.std_logic_1164.all;

--! Use Unisim Library
library UNISIM;
use UNISIM.vcomponents.all;

--! Use Project Defines
library work;
use work.ipt_include.all;

--! Video timing and genlock top level

--! This module provides the video timing signals for the datapath module.  It also instantiates the
--! genlock interface module, which auto-detects the format of the analogue reference input.
--! This module can be configured to free run or to sync the output timing to either the input
--! video or to the top of frame pulse from the LMH1982 IC.
ENTITY ipt_timing_top IS
  GENERIC
  (
    G_FIX_FREQ        : REAL RANGE 25000.0 to 100000.0:= 25175.0 --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );
  PORT
  (
    fix_clk           : IN  STD_LOGIC;                          --! Fixed rate CPU clock
    fix_rst           : IN  STD_LOGIC;                          --! System reset

    vid_clk           : IN  STD_LOGIC;                          --! Video clock
    vid_clk_en        : IN  STD_LOGIC;                          --! Video clock enable
    vid_rst           : IN  STD_LOGIC;                          --! Video Reset

    rx_fvh            : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);       --! Input video timing
    rx_present        : IN  STD_LOGIC;                          --! Input video detected
    rx_format         : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);       --! Input video format
    rx_freq           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);       --! Input video frequency

    dp_format         : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);       --! Output video format
    dp_freq           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);       --! Output video frequency

    --From LMH1982
    tof_p             : IN  STD_LOGIC;                          --! Top of Frame LVDS P
    tof_n             : IN  STD_LOGIC;                          --! Top of Frame LVDS N
    genlock_no_lock   : IN  STD_LOGIC;                          --! NO_LOCK from LMH1982
    genlock_no_ref    : IN  STD_LOGIC;                          --! NO_REF from LMH1982
        
    freerun           : OUT STD_LOGIC;                          --! LMH1982 Freerun (unused)

    --From LMH1981
    hsync_p           : IN  STD_LOGIC;                          --! HSync LVDS P from LMH1981
    hsync_n           : IN  STD_LOGIC;                          --! HSync LVDS N from LMH1981

    vsync_p           : IN  STD_LOGIC;                          --! VSync LVDS P from LMH1981
    vsync_n           : IN  STD_LOGIC;                          --! VSync LVDS N from LMH1981

    oddeven_p         : IN  STD_LOGIC;                          --! Oddeven LVDS P from LMH1981
    oddeven_n         : IN  STD_LOGIC;                          --! Oddeven LVDS N from LMH1981

    vformat_p         : IN  STD_LOGIC;                          --! VFormat LVDS P from LMH1981
    vformat_n         : IN  STD_LOGIC;                          --! VFormat LVDS N from LMH1981
    
    timing_fvh        : OUT STD_LOGIC_VECTOR(2 DOWNTO 0);       --! Output video timing signals
    timing_line       : OUT STD_LOGIC_VECTOR(10 DOWNTO 0);      --! Output video line number
    timing_freq       : OUT STD_LOGIC_VECTOR(2 DOWNTO 0);       --! Output video frequency
    timing_format     : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);       --! Output video format
    timing_trs        : OUT STD_LOGIC;                          --! Output start of TRS sequence
    ntsc_line20       : OUT STD_LOGIC;                          --! Blank line 20 in NTSC only
    
    ipt_status_timing : OUT IPT_REG_STATUS_TYPE_TIMING ;        --! Timing Status bus output
    ipt_control       : IN  IPT_REG_CONTROL_TYPE;               --! Control bus input
    
    atrig             : OUT STD_LOGIC ;                         --! Trigger to start audio embed on video
    vctrl             : OUT STD_LOGIC ;                         --! Line select for audio control packet
    vswitch           : OUT STD_LOGIC ;                         --! Video switching line
    smpte352_tim      : OUT STD_LOGIC ;                         --! SMPTE 352 insertion timing
    edh_ap_tim        : OUT STD_LOGIC ;                         --! EDH active picture CRC calc enable
    edh_ff_tim        : OUT STD_LOGIC ;                         --! EDH full-field CRC calc enable
    edh_in_tim        : OUT STD_LOGIC ;                         --! EDH packet insert timing
    pat_tim           : OUT STD_LOGIC ;                         --! PAT TIM
    afncnt            : IN  STD_LOGIC_VECTOR(7 DOWNTO 0) ;      --! Audio frame number max count
    audfrm            : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)        --! Audio frame number
  );
end entity;

--! Architecture of ipt_timing_top
ARCHITECTURE RTL OF ipt_timing_top is

  --! Video timing generation component
  COMPONENT TimingGen
  PORT
  (
    rstN            : IN STD_LOGIC ;                         -- System reset
    vclk            : IN STD_LOGIC ;                         -- Video clock
    vclken          : IN STD_LOGIC;                          -- Video clock enable
    format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Format number
    present         : IN STD_LOGIC ;                         -- Input signal detected
    itrs            : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;      -- Input SDI timing signals
    trs_insert      : IN STD_LOGIC;                          -- Enables synchronisation with incoming video for trs isnert, otherwise free run
    tof_sync        : IN STD_LOGIC;                          -- Sync timing to TOF pulse on FVH(1)
    atrig           : OUT STD_LOGIC ;                        -- Trigger to start audio embed on video
    vctrl           : OUT STD_LOGIC ;                        -- Line select for audio control packet
    vswitch         : OUT STD_LOGIC ;                        -- Video switching line
    smpte352_tim    : OUT STD_LOGIC ;                        -- SMPTE 352 insertion timing
    edh_ap_tim      : OUT STD_LOGIC ;                        -- EDH active picture CRC calc enable
    edh_ff_tim      : OUT STD_LOGIC ;                        -- EDH full-field CRC calc enable
    edh_in_tim      : OUT STD_LOGIC ;                        -- EDH packet insert timing
    afncnt          : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Audio frame number max count
    audfrm          : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Audio frame number
    ofvh            : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) ;     -- Output SDI timing signals
    otrs            : OUT STD_LOGIC;                         -- Flag start of trs
    line            : OUT STD_LOGIC_VECTOR(10 DOWNTO 0);     -- Video output line number
    pat_tim         : OUT STD_LOGIC;                         -- Trigger start of pattern generation
    ntsc_line20     : OUT STD_LOGIC;                         --! Signal to blank the first line of field 1 in NTSC only
    status_timing   : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)      -- Timing Gen Status
  ) ;
  END COMPONENT;
  
  --! Genlock interface component
  COMPONENT ipt_genlock_if IS
  GENERIC
  (
    G_FIX_FREQ        : REAL RANGE 25000.0 to 100000.0:= 25175.0 --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );
  PORT
  (
    fix_clk           : IN  std_logic;
    fix_rst           : IN  std_logic;
    
    pll_clk           : IN  std_logic;
    pll_clk_en        : IN  std_logic;
    
    --From LMH1982
    tof               : IN  std_logic;
    genlock_no_lock   : IN  std_logic;
    genlock_no_ref    : IN  std_logic;
    
    --From LMH1981
    hsync             : IN  std_logic;   
    vsync             : IN  std_logic;    
    oddeven           : IN  std_logic;    
    vformat           : IN  std_logic;
    
    --Output
    status_genlock    : OUT std_logic_vector(15 downto 0);
    status_vformat_1  : OUT std_logic_Vector(15 downto 0);
    status_vformat_2  : OUT std_logic_Vector(15 downto 0);
    
    genlock_fvh       : OUT std_logic_vector(2 downto 0);
    format_genlock    : OUT std_logic_Vector(3 downto 0);
    freq_genlock      : OUT std_logic_Vector(2 downto 0);
    genlock_present   : OUT std_logic
  );
  END COMPONENT;

  SIGNAL rstN                 : std_logic;
  SIGNAL format_sel           : std_logic_vector(3 downto 0);
  SIGNAL trs_sel              : std_logic_vector(2 downto 0);
  SIGNAL sync_timing_sel      : std_logic;
  SIGNAL genlock_fvh          : std_logic_vector(2 downto 0);
  SIGNAL genlock_format       : std_logic_vector(3 downto 0);
  SIGNAL genlock_freq         : std_logic_vector(2 downto 0);
  SIGNAL genlock_present      : std_logic;
  SIGNAL freq_sel             : std_logic_vector(2 downto 0);
  SIGNAL rx_present_meta      : std_logic;
  SIGNAL rx_present_sync      : std_logic;
  SIGNAL present_sel          : std_logic;
  
BEGIN
  
  rstN <= NOT vid_rst;
  
 --Register on fix clk domain since.
  PROCESS (fix_clk)
  BEGIN
    IF (rising_edge(fix_clk)) THEN
      rx_present_meta <= rx_present;
      rx_present_sync <= rx_present_meta;
  
      CASE ipt_control.control_genlock(1 DOWNTO 0) IS
        WHEN "01"     =>    format_sel        <= genlock_format;   -- Use genlock detected format
                            sync_timing_sel   <= '0';
                            freq_sel          <= genlock_freq;     -- Use frequency detected from genlock
                            freerun           <= '0';              -- Lock genlock
                            present_sel       <= genlock_present;  -- Sync to genlock if present
        WHEN "10"     =>    format_sel        <= dp_format;        -- Use user specified format
                            sync_timing_sel   <= '0';              -- Freerun timing gen
                            freq_sel          <= dp_freq;          -- User specified frequency
                            freerun           <= '1';              -- Freerun genlock/PLL
                            present_sel       <= '0';              -- Not Present/ freerun anyway
        WHEN "11"     =>    format_sel        <= dp_format;        -- Override format mode
                            sync_timing_sel   <= '0';
                            freq_sel          <= dp_freq;          -- Use genlock frequency
                            freerun           <= '0';              -- Lock genlock
                            present_sel       <= '1';              -- Sync to genlock if present
        WHEN OTHERS   =>    format_sel        <= rx_format;        -- Use received format
                            sync_timing_sel   <= '1';              -- Sync to recovered timing
                            freq_sel          <= rx_freq;          -- Use recovered frequency  
                            freerun           <= '1';              -- Genlock can free-run
                            present_sel       <= rx_present_sync;  -- Sync if received video present
      END CASE;
      timing_format <= format_sel;
      timing_freq   <= freq_sel;
    END IF;    
  END PROCESS;
 
 --Register on vid_clk domain
  PROCESS (vid_clk)
  BEGIN       
    if (rising_Edge(vid_clk)) THEN
      IF (vid_clk_en = '1') THEN
        CASE ipt_control.control_genlock(1 DOWNTO 0) IS
          WHEN "01"   => trs_sel <= genlock_fvh;      -- Genlock timing to drive timing generator                            
          WHEN "10"   => trs_sel <= "000";            -- Free run: Don't care about input timing
          WHEN "11"   => trs_sel <= genlock_fvh;      -- Genlock timing
          WHEN OTHERS => trs_sel <= rx_fvh;           -- Recovered timing
        END CASE;
      END IF;
    END IF;
  END PROCESS;
  
  ipt_status_timing.status_genformat <= "00000" & freq_sel & x"0" & format_sel;
  
  --! Video timing generator
  u_TimingGen : TimingGen
  PORT MAP
  (
    rstN            => rstN,
    vclk            => vid_clk,
    vclken          => vid_clk_en,
    format          => format_sel,
    present         => present_sel,
    itrs            => trs_sel,
    trs_insert      => sync_timing_sel,    
    tof_sync        => ipt_control.control_genlock(0),
    atrig           => atrig,
    vctrl           => vctrl,
    vswitch         => vswitch,
    smpte352_tim    => smpte352_tim,
    edh_ap_tim      => edh_ap_tim,
    edh_ff_tim      => edh_ff_tim,
    edh_in_tim      => edh_in_tim,
    afncnt          => afncnt,
    audfrm          => audfrm,
    ofvh            => timing_fvh,
    otrs            => timing_trs,
    line            => timing_line,
    pat_tim         => pat_tim,
    ntsc_line20     => ntsc_line20,
    status_timing   => ipt_status_timing.status_timing
  ) ;
  
  --! Genlock interface
  u_ipt_genlock_if : ipt_genlock_if
  GENERIC MAP
  (
    G_FIX_FREQ        => G_FIX_FREQ
  )
  PORT MAP
  (    
    fix_clk           => fix_clk,
    fix_rst           => fix_rst,

    pll_clk           => vid_clk,
    pll_clk_en        => vid_clk_en,

    --From LMH1982
    tof               => tof_p,
    genlock_no_lock   => genlock_no_lock,
    genlock_no_ref    => genlock_no_ref,

    --From LMH1981
    hsync             => hsync_p,
    vsync             => vsync_p,      
    oddeven           => oddeven_p,    
    vformat           => vformat_p,
    
    status_genlock    => ipt_status_timing.status_genlock,
    status_vformat_1  => ipt_status_timing.status_vformat_1,
    status_vformat_2  => ipt_status_timing.status_vformat_2,

    genlock_fvh       => genlock_fvh,
    format_genlock    => genlock_format,
    freq_genlock      => genlock_freq,
    genlock_present   => genlock_present   
  );


END ARCHITECTURE;



