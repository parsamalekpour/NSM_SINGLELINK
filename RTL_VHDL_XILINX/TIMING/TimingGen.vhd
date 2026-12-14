-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: TimingGen.vhd,v $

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
-- $Revision: 1.9 $ $Date: 2009/10/09 16:09:22 $
--
-- Description:
-- TimingGen contains a lookup table of the various supported video formats and
-- relevant timing data.  It outputs signals to control the SMPTE352, Audio,EDH
-- etc. inserters.  It can be configured to free-run or to lock to an input
-- video source.
--
-- ------------------------------------------------------------------------------
-- $Id: TimingGen.vhd,v 1.9 2009/10/09 16:09:22 justin.sibley Exp $
-- $Name: $
-- $Log: TimingGen.vhd,v $
-- Revision 1.9  2009/10/09 16:09:22  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.8  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.7  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.6  2008/09/12 16:15:46  justin.sibley
-- *** empty log message ***
--
-- Revision 1.5  2008/09/02 09:09:47  justin.sibley
-- Fix EDH Check
--
-- Revision 1.4  2008/08/21 20:10:55  justin.sibley
-- Fixed EDH
--
-- Revision 1.3  2008/08/19 20:43:37  justin.sibley
-- Fixed a few bugs
-- Removed debug from switches IF
--
-- Revision 1.2  2008/08/18 19:32:03  justin.sibley
-- Fixed EDH Insertion
-- Fixed some 3G Bugs
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.5  2008/08/11 13:42:32  justin.sibley
-- - Fixed timing for all formats
-- - Genlock operation correct
-- - Altera PLLs lock correctly
-- - Xilinx now meets timing
-- - Pulse bar broken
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
-------------------------------------------------------------------------------

--! Use IEEE Library
LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

--! Use Project defines
LIBRARY work ;
USE work.ipt_include.ALL ;

--! Master video timing generator.

--! This module provides the timing signals required for the datapath module.  It can be synchronised to either
--! a start of frame pulse or the extracted timing from input video.
ENTITY TimingGen IS
PORT
(
  rstN          : IN STD_LOGIC ;                        --! System reset
  vclk          : IN STD_LOGIC ;                        --! Video clock
  vclken        : IN STD_LOGIC ;                        --! Video clock enable
  format        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     --! Format number
  present       : IN STD_LOGIC ;                        --! Input signal detected
  itrs          : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Input SDI timing signals
  trs_insert    : IN STD_LOGIC ;                        --! Enables synchronisation with incoming video for trs insert, otherwise free run
  tof_sync      : IN STD_LOGIC  ;                       --! Sync to TOF pulse on FVH(1)
  atrig         : OUT STD_LOGIC ;                       --! Trigger to start audio embed on video
  vctrl         : OUT STD_LOGIC ;                       --! Line select for audio control packet
  vswitch       : OUT STD_LOGIC ;                       --! Video switching line
  smpte352_tim  : OUT STD_LOGIC ;                       --! SMPTE 352 packet insertion start
  edh_ap_tim    : OUT STD_LOGIC ;                       --! EDH active picture enable
  edh_ff_tim    : OUT STD_LOGIC ;                       --! EDH full-field enable
  edh_in_tim    : OUT STD_LOGIC ;                       --! EDH packet insert timing
  afncnt        : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     --! Audio frame number maximum count
  audfrm        : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;    --! Audio frame number
  ofvh          : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Output SDI timing signals
  otrs          : OUT STD_LOGIC;                        --! Flag start of trs
  line          : OUT STD_LOGIC_VECTOR(10 DOWNTO 0);    --! Video output line number
  pat_tim       : OUT STD_LOGIC;                        --! Trigger start of pattern generation
  ntsc_line20   : OUT STD_LOGIC;                        --! Signal to blank the first line of field 1 in NTSC only
  status_timing : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)     --! Timing status output
) ;
END TimingGen ;

--! Architecture of TimingGen
ARCHITECTURE RTL OF TimingGen IS

  SIGNAL vtrs          : STD_LOGIC ;
  SIGNAL freset        : STD_LOGIC ;
  SIGNAL iaudfrm       : STD_LOGIC_VECTOR(7 DOWNTO 0) ;

  SIGNAL hcnt          : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL hcnt_nxt      : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL vdel          : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL vcnt          : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL vcnt_nxt      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;

  SIGNAL hcnt_max      : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL hcnt_load     : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL vcnt_max      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL vcnt_load     : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL trs_h_s       : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL trs_h_e       : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL trs_v0_s      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL trs_v0_e      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL trs_v1_s      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL trs_v1_e      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL trs_f0_s      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL trs_f1_s      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL audio_h       : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL audio_v0      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL audio_v1      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL switch_v0     : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL switch_v1     : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL smpte_h       : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL smpte_v0      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL smpte_v1      : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_h0        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_h1        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_h2        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_h3        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_h4        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v0        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v1        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v2        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v3        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v4        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v5        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v6        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v7        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v8        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v9        : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL patstart      : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  
  SIGNAL m_hcnt_max    : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL m_hcnt_load   : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL m_vcnt_max    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_vcnt_load   : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_trs_h_s     : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL m_trs_h_e     : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL m_trs_v0_s    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_trs_v0_e    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_trs_v1_s    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_trs_v1_e    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_trs_f0_s    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_trs_f1_s    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_audio_h     : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL m_audio_v0    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_audio_v1    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_switch_v0   : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_switch_v1   : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_smpte_h     : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL m_smpte_v0    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_smpte_v1    : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL m_patstart    : STD_LOGIC_VECTOR(12 DOWNTO 0) ;

  SIGNAL trs_flags     : STD_LOGIC_VECTOR(5 downto 0);
  SIGNAL hsmpte        : STD_LOGIC;
  SIGNAL vsmpte        : STD_LOGIC;
  SIGNAL hedh          : STD_LOGIC;
  SIGNAL vedh          : STD_LOGIC;
  SIGNAL ap_v          : STD_LOGIC;  

  SIGNAL freset_cnt    : STD_LOGIC_VECTOR(7 DOWNTO 0);
  SIGNAL hcnt_pre      : STD_LOGIC_VECTOR(12 DOWNTO 0);
  SIGNAL hcnt_rst      : STD_LOGIC;
  
  CONSTANT C_TRS_H_S   : STD_LOGIC_VECTOR(12 DOWNTO 0) := '0' & X"000";
  
BEGIN

  -- Look-up table of format timings
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE format IS
          WHEN I576_50 =>            -- 576i50
            m_hcnt_max  <= '0' & X"35F" ;
            m_hcnt_load <= '0' & X"2D3" ;
            m_vcnt_max  <= X"270" ; 
            m_vcnt_load <= X"136" ;
            m_trs_h_s   <= '0' & X"35C" ;
            m_trs_h_e   <= '0' & X"2CE" ;
            m_trs_v0_s  <= X"015" ;
            m_trs_v0_e  <= X"135" ;
            m_trs_v1_s  <= X"14E" ;
            m_trs_v1_e  <= X"26E" ;
            m_trs_f0_s  <= X"270" ;
            m_trs_f1_s  <= X"137" ;
            m_audio_h   <= '0' & X"2CF" ;
            m_audio_v0  <= X"FFF" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"006" ;
            m_switch_v1 <= X"13F" ;
            m_smpte_h   <= '0' & X"2D1" ;
            m_smpte_v0  <= X"008" ;
            m_smpte_v1  <= X"141" ;          
            m_patstart  <= '0' & X"358" ;
          WHEN I486_60 =>            -- 486i60
            m_hcnt_max  <= '0' & X"359" ;
            m_hcnt_load <= '0' & X"2D4" ;
            m_vcnt_max  <= X"20C" ;
            m_vcnt_load <= X"107" ;
            m_trs_h_s   <= '0' & X"357" ;
            m_trs_h_e   <= '0' & X"2CF" ;
            m_trs_v0_s  <= X"012" ;     -- One line early in NTSC
            m_trs_v0_e  <= X"106" ;
            m_trs_v1_s  <= X"119" ;
            m_trs_v1_e  <= X"20C" ;
            m_trs_f0_s  <= X"002" ;
            m_trs_f1_s  <= X"108" ;
            m_audio_h   <= '0' & X"2D0" ;
            m_audio_v0  <= X"FFF" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"00A" ;
            m_switch_v1 <= X"111" ;
            m_smpte_h   <= '0' & X"2D2" ;
            m_smpte_v0  <= X"00C" ;
            m_smpte_v1  <= X"113" ;
            m_patstart  <= '0' & X"353" ;
          WHEN P720_24 =>
            m_hcnt_max  <= '1' & X"01C" ;
            m_hcnt_load <= '0' & X"503" ;
            m_vcnt_max  <= X"2ED" ;
            m_vcnt_load <= X"2E9" ;
            m_trs_h_s   <= '1' & X"019" ;
            m_trs_h_e   <= '0' & X"500" ;
            m_trs_v0_s  <= X"018" ;
            m_trs_v0_e  <= X"2E8" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"FFF" ;
            m_trs_f0_s  <= X"000" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"507" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"509" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '1' & X"017" ;
          WHEN P720_25 =>
            m_hcnt_max  <= '0' & X"F77" ;
            m_hcnt_load <= '0' & X"503" ;
            m_vcnt_max  <= X"2ED" ;
            m_vcnt_load <= X"2E9" ;
            m_trs_h_s   <= '0' & X"F74" ;
            m_trs_h_e   <= '0' & X"500" ;
            m_trs_v0_s  <= X"018" ;
            m_trs_v0_e  <= X"2E8" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"FFF" ;
            m_trs_f0_s  <= X"000" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"507" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"509" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"F72" ;
          WHEN P720_30 =>
            m_hcnt_max  <= '0' & X"CE3" ;
            m_hcnt_load <= '0' & X"503" ;
            m_vcnt_max  <= X"2ED" ;
            m_vcnt_load <= X"2E9" ;
            m_trs_h_s   <= '0' & X"CE0" ;
            m_trs_h_e   <= '0' & X"500" ;
            m_trs_v0_s  <= X"018" ;
            m_trs_v0_e  <= X"2E8" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"FFF" ;
            m_trs_f0_s  <= X"000" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"507" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"509" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"CDE" ;
          WHEN P720_50 =>            -- 720p50
            m_hcnt_max  <= '0' & X"7BB" ;
            m_hcnt_load <= '0' & X"503" ;
            m_vcnt_max  <= X"2ED" ;
            m_vcnt_load <= X"2E9" ;
            m_trs_h_s   <= '0' & X"7B8" ;
            m_trs_h_e   <= '0' & X"500" ;
            m_trs_v0_s  <= X"018" ;
            m_trs_v0_e  <= X"2E8" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"FFF" ;
            m_trs_f0_s  <= X"000" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"507" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"509" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"7B6" ;
          WHEN P720_60 =>            -- 720p60
            m_hcnt_max  <= '0' & X"671" ;
            m_hcnt_load <= '0' & X"503" ;
            m_vcnt_max  <= X"2ED" ;
            m_vcnt_load <= X"2E9" ;
            m_trs_h_s   <= '0' & X"66E" ; 
            m_trs_h_e   <= '0' & X"500" ;
            m_trs_v0_s  <= X"018" ;
            m_trs_v0_e  <= X"2E8" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"FFF" ;
            m_trs_f0_s  <= X"000" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"507" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"509" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"66C" ;
          WHEN S1080_24 =>            -- 1080sf24
            m_hcnt_max  <= '0' & X"ABD" ;
            m_hcnt_load <= '0' & X"782" ;   -- 782
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"230" ;
            m_trs_h_s   <= '0' & X"AB9" ;
            m_trs_h_e   <= '0' & X"77F" ;
            m_trs_v0_s  <= X"013" ;
            m_trs_v0_e  <= X"22F" ;
            m_trs_v1_s  <= X"246" ;
            m_trs_v1_e  <= X"462" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"232" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"23A" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"239" ;
            m_smpte_h   <= '0' & X"788" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"23B" ;
            m_patstart  <= '0' & X"AB7" ;
          WHEN I1080_50 =>            -- 1080i50
            m_hcnt_max  <= '0' & X"A4F" ;
            m_hcnt_load <= '0' & X"782" ;   -- 782
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"230" ;
            m_trs_h_s   <= '0' & X"A4B" ;
            m_trs_h_e   <= '0' & X"77F" ;
            m_trs_v0_s  <= X"013" ;
            m_trs_v0_e  <= X"22F" ;
            m_trs_v1_s  <= X"246" ;
            m_trs_v1_e  <= X"462" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"232" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"23A" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"239" ;
            m_smpte_h   <= '0' & X"788" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"23B" ;
            m_patstart  <= '0' & X"A49" ;
          WHEN I1080_60 =>            -- 1080i60
            m_hcnt_max  <= '0' & X"897" ;
            m_hcnt_load <= '0' & X"782" ;   -- 782
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"230" ;
            m_trs_h_s   <= '0' & X"893" ;
            m_trs_h_e   <= '0' & X"77F" ;
            m_trs_v0_s  <= X"013" ;
            m_trs_v0_e  <= X"22F" ;
            m_trs_v1_s  <= X"246" ;
            m_trs_v1_e  <= X"462" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"232" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"23A" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"239" ;
            m_smpte_h   <= '0' & X"788" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"23B" ;
            m_patstart  <= '0' & X"891" ;
          WHEN P1080_24 =>            -- 1080p24
            m_hcnt_max  <= '0' & X"ABD" ;
            m_hcnt_load <= '0' & X"782" ;   -- 782
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"461" ;
            m_trs_h_s   <= '0' & X"AB9" ;
            m_trs_h_e   <= '0' & X"77F" ;
            m_trs_v0_s  <= X"028" ;
            m_trs_v0_e  <= X"460" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"000" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"788" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"AB7" ;
          WHEN P1080_25 =>            -- 1080p25
            m_hcnt_max  <= '0' & X"A4F" ;
            m_hcnt_load <= '0' & X"782" ;   -- 782
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"461" ;
            m_trs_h_s   <= '0' & X"A4B" ;
            m_trs_h_e   <= '0' & X"77F" ;
            m_trs_v0_s  <= X"028" ;
            m_trs_v0_e  <= X"460" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"000" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"788" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"A49" ;
          WHEN P1080_30 =>            -- 1080p30
            m_hcnt_max  <= '0' & X"897" ;
            m_hcnt_load <= '0' & X"782" ;   -- 782
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"461" ;
            m_trs_h_s   <= '0' & X"893" ;
            m_trs_h_e   <= '0' & X"77F" ;
            m_trs_v0_s  <= X"028" ;
            m_trs_v0_e  <= X"460" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"000" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_h   <= '0' & X"788" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"891" ;
          WHEN P1080_50 =>            -- 1080p50
            m_hcnt_max  <= '0' & X"A4F" ;
            m_hcnt_load <= '0' & X"782" ;
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"461" ;
            m_trs_h_s   <= '0' & X"A4B" ;
            m_trs_h_e   <= '0' & X"77F" ;
            m_smpte_h   <= '0' & X"788" ;
            m_trs_v0_s  <= X"028" ;
            m_trs_v0_e  <= X"460" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"000" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"A49" ;
          WHEN P1080_60 =>            -- 1080p60
            m_hcnt_max  <= '0' & X"897" ;
            m_hcnt_load <= '0' & X"782" ;
            m_vcnt_max  <= X"464" ;
            m_vcnt_load <= X"461" ;
            m_trs_h_s   <= '0' & X"893" ;
            m_trs_h_e   <= '0' & X"77F" ; 
            m_smpte_h   <= '0' & X"788" ;
            m_trs_v0_s  <= X"028" ;
            m_trs_v0_e  <= X"460" ;
            m_trs_v1_s  <= X"FFF" ;
            m_trs_v1_e  <= X"000" ;
            m_trs_f0_s  <= X"464" ;
            m_trs_f1_s  <= X"FFF" ;
            m_audio_h   <= '0' & X"786" ;
            m_audio_v0  <= X"008" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"007" ;
            m_switch_v1 <= X"FFF" ;
            m_smpte_v0  <= X"009" ;
            m_smpte_v1  <= X"FFF" ;
            m_patstart  <= '0' & X"891" ;
          WHEN OTHERS =>            -- Default is 576i50
            m_hcnt_max  <= '0' & X"35F" ;
            m_hcnt_load <= '0' & X"2D3" ;
            m_vcnt_max  <= X"270" ; 
            m_vcnt_load <= X"136" ;
            m_trs_h_s   <= '0' & X"35C" ;
            m_trs_h_e   <= '0' & X"2CE" ;
            m_trs_v0_s  <= X"015" ;
            m_trs_v0_e  <= X"135" ;
            m_trs_v1_s  <= X"14E" ;
            m_trs_v1_e  <= X"26E" ;
            m_trs_f0_s  <= X"270" ;
            m_trs_f1_s  <= X"137" ;
            m_audio_h   <= '0' & X"2CF" ;
            m_audio_v0  <= X"FFF" ;
            m_audio_v1  <= X"FFF" ;
            m_switch_v0 <= X"006" ;
            m_switch_v1 <= X"13F" ;
            m_smpte_h   <= '0' & X"2D1" ;
            m_smpte_v0  <= X"008" ;
            m_smpte_v1  <= X"141" ;          
            m_patstart  <= '0' & X"358" ;
        END CASE ;
        
        -- Look-up table of EDH timings (SD only)
        IF ( format = I486_60 ) THEN
          edh_h0 <= X"34D" ;    -- ANC packet insert H start
          edh_h1 <= X"003" ;    -- AP CRC H start
          edh_h2 <= X"2D3" ;    -- AP CRC H end
          edh_h3 <= X"2D5" ;    -- FF CRC H start
          edh_h4 <= X"2D3" ;    -- FF CRC H end
          edh_v0 <= X"008" ;    -- ANC packet insert field 1
          edh_v1 <= X"10F" ;    -- ANC packet insert field 2
          edh_v2 <= X"015" ;    -- AP CRC start field 1
          edh_v4 <= X"107" ;    -- AP CRC end field 1
          edh_v3 <= X"11C" ;    -- AP CRC start field 2
          edh_v5 <= X"001" ;    -- AP CRC end field 2
          edh_v6 <= X"00B" ;    -- FF CRC V start field 1
          edh_v7 <= X"112" ;    -- FF CRC V start field 2
          edh_v8 <= X"008" ;    -- FF CRC V end field 1
          edh_v9 <= X"10F" ;    -- FF CRC V end field 2
        ELSE
          edh_h0 <= X"352" ;    -- ANC packet insert H start
          edh_h1 <= X"002" ;    -- AP CRC H start
          edh_h2 <= X"2D2" ;    -- AP CRC H end
          edh_h3 <= X"2D4" ;    -- FF CRC H start
          edh_h4 <= X"2D2" ;    -- FF CRC H end
          edh_v0 <= X"004" ;    -- ANC packet insert field 1
          edh_v1 <= X"13D" ;    -- ANC packet insert field 2
          edh_v2 <= X"018" ;    -- AP CRC start field 1
          edh_v3 <= X"150" ;    -- AP CRC start field 2
          edh_v4 <= X"137" ;    -- AP CRC end field 1
          edh_v5 <= X"26F" ;    -- AP CRC end field 2
          edh_v6 <= X"007" ;    -- FF CRC V start field 1
          edh_v7 <= X"140" ;    -- FF CRC V start field 2
          edh_v8 <= X"004" ;    -- FF CRC V end field 1
          edh_v9 <= X"13D" ;    -- FF CRC V end field 2
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  hcnt_max  <= m_hcnt_max;
  hcnt_load <= m_hcnt_load;
  vcnt_max  <= m_vcnt_max;
  vcnt_load <= m_vcnt_load;
  trs_h_s   <= m_trs_h_s;
  trs_h_e   <= m_trs_h_e;
  trs_v0_s  <= m_trs_v0_s;
  trs_v0_e  <= m_trs_v0_e;
  trs_v1_s  <= m_trs_v1_s;
  trs_v1_e  <= m_trs_v1_e;
  trs_f0_s  <= m_trs_f0_s;
  trs_f1_s  <= m_trs_f1_s;
  audio_h   <= m_audio_h;
  audio_v0  <= m_audio_v0;
  audio_v1  <= m_audio_v1;
  switch_v0 <= m_switch_v0;
  switch_v1 <= m_switch_v1;
  smpte_h   <= m_smpte_h;
  smpte_v0  <= m_smpte_v0;
  smpte_v1  <= m_smpte_v1;
  patstart  <= m_patstart;  

  -- Generate master frame reset from input TRS: Rising edge of TRS-V when TRS-F is low
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        vtrs <= itrs(1) ;
        IF (present = '1' and itrs = "011" and vtrs = '0' and trs_insert = '1') or ((tof_sync = '1') and (itrs(1) = '1')) then
          freset <= '1' ;
        ELSE
          freset <= '0' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Video H, V counter
  hcnt_nxt <= ( hcnt + 1 ) ;
  vcnt_nxt <= ( vcnt + 1 ) WHEN ( vcnt /= vcnt_max ) ELSE (OTHERS => '0');
  
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      hcnt <= (OTHERS => '0') ;
      vcnt <= (OTHERS => '0') ;
      vdel <= (OTHERS => '0') ;
      hcnt_rst <= '0' ;
      hcnt_pre <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        
        IF ( freset = '1' ) THEN
          vcnt <= vcnt_load ;
          hcnt <= hcnt_load ;
        ELSIF ( hcnt = hcnt_max ) THEN
          vcnt <= vcnt_nxt;
          vdel <= vcnt ;
          hcnt <= (OTHERS => '0') ;
        ELSE
          hcnt <= hcnt_nxt;
        END IF ;

        IF ( hcnt = hcnt_max ) THEN
          hcnt_rst <= '1';
          hcnt_pre <= (OTHERS => '0');
        ELSE
          hcnt_rst <= '0';
          hcnt_pre <= hcnt_nxt;
        END IF;

      END IF ;      
    END IF ;
  END PROCESS ;


  --Keep a count of the number of times freset has 'jumped' the timing
  process (vclk,rstN) begin
    if (rstN = '0') then
      freset_cnt <= (Others => '0');
    elsif (rising_edge(vclk)) Then      
      if (vclken = '1') then
        IF (freset = '1') THEN                --If the freset pulse has been triggered
          IF (hcnt_pre /= hcnt) or (vcnt_load /= vcnt) then
            freset_cnt <= freset_cnt + 1;
          END IF;
        END IF;
      end if;
    END IF;
  END PROCESS;
  
  status_timing <= (present & "000" & trs_insert & "000" & freset_cnt);
  
  -- Video timing pulses
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      ofvh <= "010" ;
      line <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN    
      IF (vclken = '1') THEN
          --Precalculate these values:
        IF ( vdel = trs_v0_e)  THEN
          trs_flags(0) <= '1' ;
        ELSE
          trs_flags(0) <= '0';
        END IF;
        IF (vdel = trs_v1_e ) THEN
          trs_flags(1) <= '1';
        ELSE
          trs_flags(1) <= '0';
        END IF;
        
        IF ( vdel = trs_v0_s ) THEN
          trs_flags(2) <= '1' ;
        ELSE
          trs_flags(2) <= '0';
        END IF ;
        IF ( vdel = trs_v1_s ) THEN
          trs_flags(3) <= '1' ;
        ELSE
          trs_flags(3) <= '0';
        END IF ;
        
        IF ( vdel = trs_f1_s ) THEN
          trs_flags(4) <= '1' ;
        ELSE
          trs_flags(4) <= '0';
        END IF;
        IF ( vdel = trs_f0_s ) THEN
          trs_flags(5) <= '1' ;
        ELSE
          trs_flags(5) <= '0';
        END IF ;

        --And capture them when required.
        IF ( hcnt = trs_h_e ) THEN
          IF (trs_flags(0) = '1') or (trs_flags(1) = '1') then
            ofvh(1) <= '1';
          ELSIF (trs_flags(2) = '1') or (trs_flags(3) = '1') THEN
            ofvh(1) <= '0';
          END IF;

          IF (trs_flags(4) = '1') then
            ofvh(2) <= '1';
          ELSIF (trs_flags(5) = '1') THEN
            ofvh(2) <= '0';
          END IF;

          IF ( format = I486_60 ) THEN
            ntsc_line20 <= trs_flags(2) ;
          ELSE
            ntsc_line20 <= '0' ;
          END IF ;
        END IF;
        
        IF ( hcnt = trs_h_e ) THEN
          ofvh(0) <= '1' ;       
        ELSIF ( hcnt = hcnt_max ) THEN
          ofvh(0) <= '0' ;
        END IF ;

        line <= vcnt(10 DOWNTO 0) + '1' ;
        
        if (hcnt = trs_h_s) or (hcnt = trs_h_e) then
          otrs <= '1';
        else
          otrs <= '0';
        end if;
      END IF;
    END IF ;
  END PROCESS ;
  
  -- Audio timing signals
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      atrig   <= '0' ;
      vctrl   <= '0' ;
      vswitch <= '0' ;
      iaudfrm <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hcnt = audio_h ) THEN
          atrig <= '1' ;
        ELSE
          atrig <= '0' ;
        END IF ;
        IF ( vcnt = audio_v0 OR vcnt = audio_v1 ) THEN
          vctrl <= '1' ;
        ELSE
          vctrl <= '0' ;
        END IF ;
        IF ( vcnt = switch_v0 OR vcnt = switch_v1 ) THEN
          vswitch <= '1' ;
        ELSE
          vswitch <= '0' ;
        END IF ;
        IF ( hcnt = audio_h AND vcnt = audio_v0 ) THEN
          IF ( afncnt = X"00" ) THEN
            iaudfrm <= X"00" ;
          ELSIF ( iaudfrm = afncnt ) THEN
            iaudfrm <= X"01" ;
          ELSE
            iaudfrm <= iaudfrm + '1' ;
          END IF ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  audfrm <= iaudfrm ;


  -- SMPTE 352 Insertion timing
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hcnt = smpte_h ) THEN
          hsmpte <= '1' ;
        ELSE
          hsmpte <= '0' ;
        END IF ;
        IF ( vcnt = smpte_v0 OR vcnt = smpte_v1 ) THEN
          vsmpte <= '1' ;
        ELSE
          vsmpte <= '0' ;
        END IF ;
        smpte352_tim <= hsmpte AND vsmpte ;
      END IF ;
    END IF;
  END PROCESS ;


  -- EDH packet insertion timing
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hcnt = edh_h0 ) THEN
          hedh <= '1' ;
        ELSE
          hedh <= '0' ;
        END IF ;
        IF ( vcnt = edh_v0 OR vcnt = edh_v1 ) THEN
          vedh <= '1' ;
        ELSE
          vedh <= '0' ;
        END IF ;
        edh_in_tim <= hedh AND vedh ;
      END IF;
    END IF ;
  END PROCESS ;


  -- EDH CRC calculation timing
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      ap_v <= '0' ;
      edh_ap_tim <= '0' ;
      edh_ff_tim <= '0' ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( vcnt = edh_v2 OR vcnt = edh_v3 ) THEN
          ap_v <= '1' ;
        ELSIF ( vcnt = edh_v4 OR vcnt = edh_v5 ) THEN
          ap_v <= '0' ;
        END IF ;

        IF ( hcnt = edh_h1 ) THEN
          edh_ap_tim <= ap_v ;
        ELSIF ( hcnt = edh_h2 ) THEN
          edh_ap_tim <= '0' ;
        END IF ;

        IF ( hcnt = edh_h3 AND ( vcnt = edh_v6 OR vcnt = edh_v7 ) ) THEN
          edh_ff_tim <= '1' ;
        ELSIF ( hcnt = edh_h4 AND ( vcnt = edh_v8 OR vcnt = edh_v9 ) ) THEN
          edh_ff_tim <= '0' ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  -- TEST PATTERN GENERATION START FLAG
  PROCESS (vclk)
  BEGIN     
    IF (rising_edge(vclk)) THEN
      IF (vclken = '1') THEN
        IF ( hcnt_pre = patstart ) THEN
          pat_tim <= '1';
        ELSE
          pat_tim <= '0';
        END IF;
      END IF;
    END IF;
  END PROCESS;
  
--All done
END RTL ;

