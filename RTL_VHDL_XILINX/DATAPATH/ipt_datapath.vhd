-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_datapath.vhd,v $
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
-- Top level for the datapath.  This module instantiates the test pattern
-- generators, audio, edh, trs&crc and smpte352 modules.  It can operate either
-- using data from the test pattern generator, or from the received video.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_datapath.vhd,v 1.5 2009/10/09 16:09:20 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_datapath.vhd,v $
-- Revision 1.5  2009/10/09 16:09:20  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.4  2008/12/11 16:33:31  justin.sibley
-- Fixed Genlock Bug
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/11/14 17:32:17  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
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
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

--! Use IEEE Library
library ieee;
use ieee.std_logic_1164.all;

--! Use Project Defines
library work;
use work.ipt_include.all;

--! Main Datapath component

--! This module instantiates test pattern generators, ancillary packet insertion modules, and 
--! timing/crc insertion modules to generate the output video.
ENTITY ipt_datapath IS
  PORT 
  (
    vid_rx_clk                : IN STD_LOGIC;                        --! Input rx video clock
    vid_rx_data               : IN STD_LOGIC_VECTOR(19 DOWNTO 0);    --! Descrambled data from vid_rx_top
    
    vid_clk                   : IN STD_LOGIC;                        --! PLL Generated video clock
    vid_clk_en                : IN STD_LOGIC;                        --! Video clock enable
    vid_rst                   : IN STD_LOGIC;                        --! Reset
    fix_clk                   : IN STD_LOGIC;                        --! Fixed CPU Clcok
    
    vid_data_out              : OUT STD_LOGIC_VECTOR(19 DOWNTO 0);   --! Output video Data

    timing_format             : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);    --! Output video format
    timing_fvh                : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);    --! Output video timing
    timing_line               : IN  STD_LOGIC_VECTOR(10 DOWNTO 0);   --! Output video line number
    timing_freq               : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);    --! Output video frequency
    timing_trs                : IN  STD_LOGIC;                       --! Output video trs signal
    ntsc_line20               : IN  STD_LOGIC;                       --! Blank line 20 in NTSC only
    
    --Timing input control signals
    atrig                     : IN STD_LOGIC ;                        --! Trigger to start audio embed on video
    vctrl                     : IN STD_LOGIC ;                        --! Line select for audio control packet
    vswitch                   : IN STD_LOGIC ;                        --! Video switching line
    smpte352_tim              : IN STD_LOGIC ;                        --! SMPTE 352 insertion timing
    edh_ap_tim                : IN STD_LOGIC ;                        --! EDH active picture CRC calc enable
    edh_ff_tim                : IN STD_LOGIC ;                        --! EDH full-field CRC calc enable
    edh_in_tim                : IN STD_LOGIC ;                        --! EDH packet insert timing
    afncnt                    : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;    --! Audio frame number max count
    audfrm                    : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     --! Audio frame number
    pat_tim                   : IN STD_LOGIC ;                        --! Test pattern generation start flag
    
    -- I2S audio input for embedding on SDI output
    i2s_sck                   : IN STD_LOGIC;                         --! I2S bit clock input (at 50x audio sample rate)
    i2s_ws                    : IN STD_LOGIC;                         --! I2S word select input
    i2s_sdi                   : IN STD_LOGIC;                         --! I2S serial audio data input

    --Control and Status
    ipt_status_datapath       : OUT IPT_REG_STATUS_TYPE_DATAPATH;    --! Status output bus
    ipt_control               : IN  IPT_REG_CONTROL_TYPE;            --! control input bus

    -- Test point
    test                      : OUT STD_LOGIC
  );
END ENTITY;
        
--! Architecture or ipt_datapath    
architecture rtl of ipt_datapath is
  
  --! Test Pattern generation component
  COMPONENT testpattern_top
  PORT
  (
    vid_rst                    : IN STD_LOGIC ;                         -- System reset
    vid_clk                    : IN STD_LOGIC ;                         -- Video clock
    vid_clk_en                 : IN STD_LOGIC ;                         -- Video clock enable
    fix_clk                    : IN STD_LOGIC;
    format                     : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Video format number
    line                       : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
    trs                        : IN STD_LOGIC;
    fvh                        : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;      -- Video timing signals
    pat_tim                    : IN STD_LOGIC;
    pattrn                     : OUT STD_LOGIC_VECTOR(19 DOWNTO 0);     -- Test pattern 20-bit video out
    
    control_pattern            : IN STD_LOGIC_VECTOR(15 downto 0);     --Control Bbus to select signals
    control_pattern_update_1   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);    --Y Sample for pattern update
    control_pattern_update_2   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);    --U sample for pattern update
    control_pattern_update_addr: IN STD_LOGIC_VECTOR(15 DOWNTO 0)  --Address and write enable for pattern update
  ) ;
  END COMPONENT;

  --! TRS & CRC insertion component
  COMPONENT Trs_Crc
  PORT
  (
    rstN                       : IN STD_LOGIC ;                         -- System reset
    vclk                       : IN STD_LOGIC ;                         -- Video clock
    vclken                     : IN STD_LOGIC ;                         -- Video clock enable
    format                     : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Format number
    crc_err_ins                : IN STD_LOGIC ;                         -- Insert CRC error deliberately
    trs                        : IN STD_LOGIC ;                         -- Flag start of TRS Sequence
    fvh                        : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;      -- Video timing signals
    ntsc_line20                : IN STD_LOGIC ;                         -- Blank line 20 in NTSC only
    line                       : IN STD_LOGIC_VECTOR(10 DOWNTO 0) ;     -- Video output line number
    vin                        : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;     -- Video input
    vout                       : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)      -- Video output with TRS, LIN, and CRC
  ) ;
  END COMPONENT;
  
  --! Audio Insertion Module
  COMPONENT AudioOut
  PORT
  (                                           
    rstN                       : IN STD_LOGIC ;                         -- Master reset input
    vclk                       : IN STD_LOGIC ;                         -- Internal pixel clock
    vclken                     : IN STD_LOGIC ;                         -- Pixel clock enable
    pclk                       : IN STD_LOGIC ;                         -- Cpu clock 64M
    aclk                       : IN STD_LOGIC ;                         -- Audio clock at 128x 48kHz = 6.144MHz
    audclk                     : OUT STD_LOGIC ;                        -- 48 K Audio clock out for test
    sck                        : IN STD_LOGIC ;                         -- I2S bit clock input (at 50x audio sample rate = 2.4MHz)
    ws                         : IN STD_LOGIC ;                         -- I2S word select input
    sdi                        : IN STD_LOGIC ;                         -- I2S serial audio data input
    csN                        : IN STD_LOGIC ;                         -- CPU chip select
    weN                        : IN STD_LOGIC ;                         -- CPU write enable
    addr                       : IN STD_LOGIC_VECTOR(8 DOWNTO 0) ;      -- CPU address bus
    data                       : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;     -- CPU data bus
    format                     : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Selected video format
    freq                       : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;      -- Video clock frequency
    insert                     : IN STD_LOGIC ;                         -- Enable audio insertion
    atrig                      : IN STD_LOGIC ;                         -- Trigger to start audio embed on video
    vctrl                      : IN STD_LOGIC ;                         -- Line select for audio control packet
    vswitch                    : IN STD_LOGIC ;                         -- Video switching line
    grpsel                     : IN STD_LOGIC_VECTOR(1 DOWNTO 0) ;      -- Selected group number
    extsel                     : IN STD_LOGIC ;                         -- External I2S audio input select
    acprate                    : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Sampling frequency & sync/async
    incr1                      : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 1
    incr2                      : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 2
    incr3                      : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 3
    incr4                      : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 4
    csb                        : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;     -- Channel status block
    audfrm                     : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Audio frame number
    smpte352_in                : IN STD_LOGIC ;                         -- SMPTE 352 enable pulse in
    smpte352_out               : OUT STD_LOGIC ;                        -- SMPTE 352 enable pulse out - delayed
    vin                        : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;     -- Channel A video ready for audio insertion
    vout                       : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)      -- Video A with embedded audio
  ) ;
  END COMPONENT ;

  --! SMPTE352 Packet inserter
  COMPONENT ipt_smpte352_insert
  PORT
  (
    rstN            : IN STD_LOGIC ;                         -- System reset
    vclk            : IN STD_LOGIC ;                         -- Video clock
    vclken          : IN STD_LOGIC ;                         -- Video clock enable
    clkfrq          : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;      -- Input video clock frequency
    format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Input video format bus
    insert          : IN STD_LOGIC ;                         -- Enable packet insertion
    smpte352_tim    : IN STD_LOGIC ;                         -- Pulse to start packet insertion
    smpte352_ins    : IN STD_LOGIC_VECTOR(15 DOWNTO 0) ;     -- SMPTE 352 insertion bytes 3/4
    vin             : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;     -- Video input bus
    vout            : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)      -- Video with SMPTE 352 inserted
  ) ;
  END COMPONENT ;

  --! SD EDH Inserter
  COMPONENT ipt_edh_insert
  PORT
  (
    rstN            : IN STD_LOGIC ;                         -- System reset
    vclk            : IN STD_LOGIC ;                         -- Video clock
    vclken          : IN STD_LOGIC ;                         -- Video clock enable
    format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Input video format bus
    insert          : IN STD_LOGIC ;                         -- Enable packet insertion
    fvh             : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
    edh_err_ins     : IN STD_LOGIC ;                         -- Deliberately insert EDH error
    edh_ap_tim      : IN STD_LOGIC ;                         -- Timing for active picture CRC calc
    edh_ff_tim      : IN STD_LOGIC ;                         -- Timing for full field CRC calc
    edh_in_tim      : IN STD_LOGIC ;                         -- Timing for packet insertion
    vin             : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;     -- Video input bus
    vout            : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)      -- Video with EDH packets inserted
  ) ;
  END COMPONENT ;

  SIGNAL vid_data             : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL vid_trs              : STD_LOGIC;
  SIGNAL vid_fvh              : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL vid_format           : STD_LOGIC_VECTOR(3 DOWNTO 0);
  SIGNAL vid_freq             : STD_LOGIC_VECTOR(2 DOWNTO 0);
  
  SIGNAL vid_fvh_d1           : STD_LOGIC_VECTOR(2 DOWNTO 0);
  
  SIGNAL vid_out_format       : STD_LOGIC_VECTOR(3 DOWNTO 0);
  SIGNAL vid_out_freq         : STD_LOGIC_VECTOR(2 DOWNTO 0);
  
  SIGNAL vid_pattern          : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL vid_trs_in           : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL vid_trs_out          : STD_LOGIC_VECTOR(19 DOWNTO 0);
    
  SIGNAL vid_rst_n            : STD_LOGIC;
  SIGNAL vid_aud_out          : STD_LOGIC_VECTOR(19 DOWNTO 0);

  SIGNAL smpte352_del         : STD_LOGIC;
  SIGNAL vid_smpte_out        : STD_LOGIC_VECTOR(19 DOWNTO 0);
  
  SIGNAL pat_fvh              : STD_LOGIC_VECTOR(2 DOWNTO 0);

  SIGNAL edh_in               : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL edh_tim              : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL vid_edh_out          : STD_LOGIC_VECTOR(19 DOWNTO 0);

  SIGNAL vid_timing_fvh       : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL vid_timing_fvh_d1    : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL vid_timing_line      : STD_LOGIC_VECTOR(10 DOWNTO 0);
  SIGNAL vid_timing_line_d1   : STD_LOGIC_VECTOR(10 DOWNTO 0);
  SIGNAL vid_timing_trs       : STD_LOGIC;
  SIGNAL vid_timing_trs_d1    : STD_LOGIC;

  SIGNAL vid_data_d1          : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL vid_data_d2          : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL vid_data_d3          : STD_LOGIC_VECTOR(19 DOWNTO 0);
  
  SIGNAL aud_352_p            : STD_LOGIC;
  SIGNAL smpte352_latch       : STD_LOGIC;

BEGIN
  
  vid_rst_n <= not vid_rst;

  vid_data        <= vid_rx_data;
  vid_freq        <= timing_freq;
  vid_timing_fvh  <= timing_fvh;
  vid_format      <= timing_format;
  vid_timing_line <= timing_line;
  vid_timing_trs  <= timing_trs;

  -----------------------------------------------------------------------------
  --! TEST PATTERN GENERATOR
  -----------------------------------------------------------------------------
  u_testpattern_top : testpattern_top
  PORT MAP
  (
    vid_rst                    => vid_rst,
    vid_clk                    => vid_clk,
    vid_clk_en                 => vid_clk_en,
    fix_clk                    => fix_clk,
    format                     => vid_format, 
    line                       => vid_timing_line,
    trs                        => vid_timing_trs,
    fvh                        => vid_timing_fvh,
    pat_tim                    => pat_tim,
    pattrn                     => vid_pattern,
    control_pattern            => ipt_control.control_pattern,
    control_pattern_update_1   => ipt_control.control_pattern_update_1 ,
    control_pattern_update_2   => ipt_control.control_pattern_update_2 ,
    control_pattern_update_addr=> ipt_control.control_pattern_update_addr 
  ) ;  

  
  -----------------------------------------------------------------------------
  -- DATA MUX
  -----------------------------------------------------------------------------
  --Select between test pattern and input video data
  --Setting bit 0 causes input trs  to be passed to the TRS and CRC inserter, 
  --otherwise the TRS and CRC are generated by the timing generator
  --Compensate for H timing delays
  process (vid_clk)
  begin
    if (rising_edge(vid_clk)) then
      if (vid_clk_en = '1') then
        vid_fvh_d1         <= vid_fvh;
        
        if (ipt_control.control_dp(1) = '1') then
          vid_trs_in       <= vid_data;
          edh_tim          <= edh_in ;
        else  
          vid_trs_in       <= vid_pattern;
          edh_tim          <= edh_in ;
        end if;

        edh_tim            <= ( edh_ap_tim & edh_ff_tim & edh_in_tim ) ;
        vid_timing_line_d1 <= vid_timing_line;   --Note line is not used when passing input video through
        vid_timing_trs_d1  <= vid_timing_trs;
      end if;
    end if;
  end process;

  
  -----------------------------------------------------------------------------
  --! TRS AND CRC INSERT
  -----------------------------------------------------------------------------  
  u_trs_crc : Trs_Crc
  PORT MAP
  (
    rstN        => vid_rst_n,
    vclk        => vid_clk,
    vclken      => vid_clk_en,
    format      => vid_format,
    crc_err_ins => ipt_control.control_dp(6),
    fvh         => vid_timing_fvh,
    ntsc_line20 => ntsc_line20,
    trs         => vid_timing_trs,
    line        => vid_timing_line_d1,
    vin         => vid_trs_in,
    vout        => vid_trs_out  
  ) ;


  -----------------------------------------------------------------------------
  --! Insert embedded audio ANC packets
  -----------------------------------------------------------------------------  
  u_audio_out : AudioOut
  PORT MAP
  (                                           
    rstN              => vid_rst_n,
    vclk              => vid_clk,
    vclken            => vid_clk_en,
    pclk              => fix_clk,
    aclk              => fix_clk,
    audclk            => test,
    sck               => i2s_sck,
    ws                => i2s_ws,
    sdi               => i2s_sdi,
    csN               => '1',
    weN               => '1',
    addr              => (OTHERS => '0'),
    data              => (OTHERS => '0'),
    format            => vid_format,
    freq              => vid_freq,
    insert            => ipt_control.control_dp(3),
    atrig             => atrig,
    vctrl             => vctrl,
    vswitch           => vswitch,
    grpsel            => ipt_control.control_audio_out(1 DOWNTO 0),
    extsel            => ipt_control.control_audio_out(2),
    acprate           => ipt_control.control_audio_out(7 DOWNTO 4),
    incr1             => ipt_control.control_audio_out_incr1(7 DOWNTO 0),
    incr2             => ipt_control.control_audio_out_incr1(15 DOWNTO 8),
    incr3             => ipt_control.control_audio_out_incr2(7 DOWNTO 0),
    incr4             => ipt_control.control_audio_out_incr2(15 DOWNTO 8),
    csb(31 DOWNTO 16) => ipt_control.control_audio_out_csb1,
    csb(15 DOWNTO 0)  => ipt_control.control_audio_out_csb2,
    audfrm            => audfrm,
    smpte352_in       => smpte352_tim,
    smpte352_out      => smpte352_del,
    vin               => vid_trs_out,
    vout              => vid_aud_out
  ) ;


  -----------------------------------------------------------------------------
  --! SMPTE 352 "video payload ID" packet insertion
  -----------------------------------------------------------------------------
  u_smpte352_insert : ipt_smpte352_insert
  PORT MAP
  (
    rstN          => vid_rst_n,
    vclk          => vid_clk,
    vclken        => vid_clk_en,
    clkfrq        => vid_freq,
    format        => vid_format,
    insert        => ipt_control.control_dp(4),
    smpte352_tim  => smpte352_del,
    smpte352_ins  => ipt_control.control_smpte352_out,
    vin           => vid_aud_out,
    vout          => vid_smpte_out  
  ) ;


  -----------------------------------------------------------------------------
  --! Insert EDH packets (486i and 576i formats only)
  -----------------------------------------------------------------------------
  u_edh_insert : ipt_edh_insert
  PORT MAP
  (
    rstN          => vid_rst_n,
    vclk          => vid_clk,
    vclken        => vid_clk_en,
    format        => vid_format,
    fvh           => vid_timing_fvh,
    insert        => ipt_control.control_dp(5),
    edh_err_ins   => ipt_control.control_dp(6),
    edh_ap_tim    => edh_tim(2),
    edh_ff_tim    => edh_tim(1),
    edh_in_tim    => edh_tim(0),
    vin           => vid_smpte_out,
    vout          => vid_edh_out  
  ) ;


  -----------------------------------------------------------------------------
  -- OUTPUT DATA MUX
  -----------------------------------------------------------------------------  
  --Select between direct descrambler -> scrambler passthrough or trs/crc inserted
  --data/test pattern.  Setting control dp bit 1 to 1 causes descrambled data to be passed through
  PROCESS (vid_clk)
  BEGIN
    IF (rising_edge(vid_clk)) THEN
      IF (vid_clk_en = '1') THEN
        IF (ipt_control.control_dp(0) = '1') THEN
          vid_data_out <= vid_rx_data;
        ELSIF (ipt_control.control_dp(5) = '1') THEN  --Extra loop around EDH since it only
          vid_data_out <= vid_edh_out;       --Obeys SD timing constraints
        ELSE
          vid_data_out <= vid_smpte_out;
        END IF;
      END IF;
    END IF;
  END PROCESS;
  
  
END ARCHITECTURE;
  
