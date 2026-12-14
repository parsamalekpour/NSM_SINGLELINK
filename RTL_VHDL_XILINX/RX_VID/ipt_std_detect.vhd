-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_std_detect.vhd,v $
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
-- Standard detection module.  Provides two main functions: Detection of the
-- input video clock frequency, and detection of input video format.
-- 
-- Frequency detection is performed by measuring the time taken for a number of
-- video clocks to occur using a fixed rate clock (can be specified in a generic)
-- 
-- Standard detection is performed by counting the total number of pixels in a
-- horizontal line and using the clock frequency and number of active vertical 
-- lines.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_std_detect.vhd,v 1.5 2009/10/09 16:09:22 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_std_detect.vhd,v $
-- Revision 1.5  2009/10/09 16:09:22  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.4  2008/12/01 17:52:36  justin.sibley
-- *** empty log message ***
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.6  2008/08/14 08:25:04  justin.sibley
-- - Updated software to provide buttons and switches interface
-- - Fixed 3G Standard detection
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
---------------------------------------------------------------------------------


--! Use IEEE Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;
USE ieee.std_logic_arith.ALL;

--! Use project defines
LIBRARY work;
USE work.ipt_include.ALL;

--! Video Standard Detection Module

--! This module performs input video standard detection.  It comprises two functions: Frequency detection and video format detection.
--! Frequency detection is performed by timing a number of video clock periods using the fixed (CPU) clock.  Format detection is
--! achieved by counting the total line length and number of active lines.
ENTITY ipt_std_detect IS
GENERIC (
    G_RTL_SIM        :   boolean                        :=  FALSE; --! Set to true for RTL Simulation
    G_SIM_FREQ       :   STD_LOGIC_VECTOR(2 downto 0);             --! Force Frequency for simulation
    G_FIX_FREQ       :   REAL RANGE 25000.0 to 100000.0 := 25175.0 --! Set fix clock frequency for standard detect- Note x1000 e.g. 25175 = 25.175 MHz
);
PORT
(
  vid_rst       : IN  STD_LOGIC ;                       --! System reset
  vid_clk       : IN  STD_LOGIC ;                       --! Input video clock
  vid_clk_en    : IN  STD_LOGIC ;                       --! Input video clock enable
  vid_2x_toggle : IN  STD_LOGIC ;                       --! Toggle signal generated from 2x (LVDS) clock
  fix_clk       : IN  STD_LOGIC ;                       --! CPU bus fixed-frequency clock
  present       : IN  STD_LOGIC ;                       --! Input signal present
  fvh           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Video timing signals  
  clkfrq        : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Detected clock frequency
  format        : OUT STD_LOGIC_VECTOR(3 DOWNTO 0) ;    --! Input format number
  status_clk_cnt: out std_logic_vector(15 downto 0)     --! 16 MSB Count of video clocks
) ;
END ENTITY ipt_std_detect ;  


ARCHITECTURE RTL OF ipt_std_detect IS

  SIGNAL hdel, vdel, vdel2      : STD_LOGIC ;
  SIGNAL cena                   : STD_LOGIC_VECTOR(1  DOWNTO 0) ;
  SIGNAL iclkfrq                : STD_LOGIC_VECTOR(2  DOWNTO 0) ;
  SIGNAL vcnt, vact             : STD_LOGIC_VECTOR(10 DOWNTO 0) ;
  SIGNAL hcnt, htot             : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL h_rise                 : STD_LOGIC;
  
  --Calculate some constant values for the frequency detection:
  
  --Counting 2^C_VID_CLK_POWER vid clocks:
  CONSTANT C_VID_CLK_POWER     : INTEGER := 20;
  CONSTANT C_NUM_VID_CLKS      : REAL    := REAL(2**(C_VID_CLK_POWER));		
  
  CONSTANT C_VECTOR_SIZE       : INTEGER := 24;
  CONSTANT C_VECTOR_DIVIDE     : INTEGER := 8;
  
  CONSTANT C_FIX_FREQ_13_5     : REAL := (1.0   / 13.5  )* (C_NUM_VID_CLKS / 1000000.0);   --Total time for C_NUM_VID_CLKS at different rates
  CONSTANT C_FIX_FREQ_27_0     : REAL := (1.0   / 27.0  )* (C_NUM_VID_CLKS / 1000000.0);   
  CONSTANT C_FIX_FREQ_74_17    : REAL := (1.001 / 74.25 )* (C_NUM_VID_CLKS / 1000000.0);   
  CONSTANT C_FIX_FREQ_74_25    : REAL := (1.0   / 74.25 )* (C_NUM_VID_CLKS / 1000000.0);
  CONSTANT C_FIX_FREQ_148_35   : REAL := (1.001 / 148.5 )* (C_NUM_VID_CLKS / 1000000.0);
  CONSTANT C_FIX_FREQ_148_5    : REAL := (1.0   / 148.5 )* (C_NUM_VID_CLKS / 1000000.0);
  
  --Calculate frequency specific versions
  CONSTANT C_SCALE_FREQ_13_5   : INTEGER := INTEGER( C_FIX_FREQ_13_5   / (1.0/(G_FIX_FREQ * 1000.0)));   --Number of clocks required to get the value
  CONSTANT C_SCALE_FREQ_27_0   : INTEGER := INTEGER( C_FIX_FREQ_27_0   / (1.0/(G_FIX_FREQ * 1000.0)));
  CONSTANT C_SCALE_FREQ_74_17  : INTEGER := INTEGER( C_FIX_FREQ_74_17  / (1.0/(G_FIX_FREQ * 1000.0)));
  CONSTANT C_SCALE_FREQ_74_25  : INTEGER := INTEGER( C_FIX_FREQ_74_25  / (1.0/(G_FIX_FREQ * 1000.0)));
  CONSTANT C_SCALE_FREQ_148_5  : INTEGER := INTEGER( C_FIX_FREQ_148_5  / (1.0/(G_FIX_FREQ * 1000.0)));
  CONSTANT C_SCALE_FREQ_148_35 : INTEGER := INTEGER( C_FIX_FREQ_148_35 / (1.0/(G_FIX_FREQ * 1000.0)));
  
  --Convert these to 24 bit std_logic_vectors:
  CONSTANT C_FREQ_VECT_13_5    : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := CONV_STD_LOGIC_VECTOR(C_SCALE_FREQ_13_5  /(2**C_VECTOR_DIVIDE),C_VECTOR_SIZE-C_VECTOR_DIVIDE);
  CONSTANT C_FREQ_VECT_27_0    : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := CONV_STD_LOGIC_VECTOR(C_SCALE_FREQ_27_0  /(2**C_VECTOR_DIVIDE),C_VECTOR_SIZE-C_VECTOR_DIVIDE);
  CONSTANT C_FREQ_VECT_74_17   : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := CONV_STD_LOGIC_VECTOR(C_SCALE_FREQ_74_17 /(2**C_VECTOR_DIVIDE),C_VECTOR_SIZE-C_VECTOR_DIVIDE);
  CONSTANT C_FREQ_VECT_74_25   : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := CONV_STD_LOGIC_VECTOR(C_SCALE_FREQ_74_25 /(2**C_VECTOR_DIVIDE),C_VECTOR_SIZE-C_VECTOR_DIVIDE);
  CONSTANT C_FREQ_VECT_148_5   : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := CONV_STD_LOGIC_VECTOR(C_SCALE_FREQ_148_5 /(2**C_VECTOR_DIVIDE),C_VECTOR_SIZE-C_VECTOR_DIVIDE);
  CONSTANT C_FREQ_VECT_148_35  : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := CONV_STD_LOGIC_VECTOR(C_SCALE_FREQ_148_35/(2**C_VECTOR_DIVIDE),C_VECTOR_SIZE-C_VECTOR_DIVIDE); 


  SIGNAL ccnt            : STD_LOGIC_VECTOR(C_VID_CLK_POWER - 1 DOWNTO 0) ;
  SIGNAL pcnt            : STD_LOGIC_VECTOR(C_VECTOR_SIZE - 1   DOWNTO 0) ;
  SIGNAL ctim            : STD_LOGIC_VECTOR(C_VECTOR_SIZE - 1   DOWNTO 0) ;

  --synthesis translate_off
  SIGNAL S_FREQ_VECT_13_5      : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := C_FREQ_VECT_13_5;
  SIGNAL S_FREQ_VECT_27_0      : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := C_FREQ_VECT_13_5;
  SIGNAL S_FREQ_VECT_74_17     : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := C_FREQ_VECT_74_17;
  SIGNAL S_FREQ_VECT_74_25     : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := C_FREQ_VECT_74_25;
  SIGNAL S_FREQ_VECT_148_5     : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := C_FREQ_VECT_148_5;
  SIGNAL S_FREQ_VECT_148_35    : STD_LOGIC_VECTOR(C_VECTOR_SIZE - C_VECTOR_DIVIDE - 1 DOWNTO 0) := C_FREQ_VECT_148_35;
  --synthesis translate_on
BEGIN

  -- Count 2^C_VID_CLK_POWER vid_clks
  PROCESS (vid_rst,vid_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      ccnt <= (OTHERS => '0') ; 
    ELSIF RISING_EDGE(vid_clk) THEN
      ccnt <= ccnt + '1' ;
    END IF ;
  END PROCESS ;


  -- Use fix_clk to count the period of 2^C_VID_CLK_POWER vid_clks
  PROCESS (vid_rst,fix_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      cena <= (OTHERS => '0') ;
      pcnt <= (OTHERS => '0') ;
      ctim <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(fix_clk) THEN
      cena <= ( cena(0), ccnt(C_VID_CLK_POWER - 1) ) ;
      IF ( cena = "10" ) THEN   --On falling edge of ccnt
        ctim <= pcnt ;          --Capture time take n
        pcnt <= (OTHERS => '0') ;
      -- ELSIF (pcnt /= X"FFFFFFF" ) THEN  --Otherwise increment Pcnt.  Note limit to prevent spurious detections
        -- pcnt <= pcnt + '1' ;      
      ELSE      
        pcnt <= pcnt + '1';
      END IF ;
    END IF ;
  END PROCESS ;

  status_clk_cnt <= ctim(C_VECTOR_SIZE - 1 downto C_VECTOR_SIZE-16);
  
  PROCESS (vid_rst,fix_clk) BEGIN
    IF (vid_rst = '1') THEN
      iclkfrq <= NO_CLK;
    ELSIF (RISING_EDGE(fix_clk)) THEN
      if     (ctim(C_VECTOR_SIZE-1 downto C_VECTOR_DIVIDE) = C_FREQ_VECT_13_5)     THEN iclkfrq <= CLK_13_500;
      elsif  (ctim(C_VECTOR_SIZE-1 downto C_VECTOR_DIVIDE) = C_FREQ_VECT_27_0 )    THEN iclkfrq <= CLK_13_500;
      elsif  (ctim(C_VECTOR_SIZE-1 downto C_VECTOR_DIVIDE) = C_FREQ_VECT_74_17)    THEN iclkfrq <= CLK_74_176;
      elsif  (ctim(C_VECTOR_SIZE-1 downto C_VECTOR_DIVIDE) = C_FREQ_VECT_74_25)    THEN iclkfrq <= CLK_74_250;
      elsif  (ctim(C_VECTOR_SIZE-1 downto C_VECTOR_DIVIDE) = C_FREQ_VECT_148_35)   THEN iclkfrq <= CLK_148_35;
      elsif  (ctim(C_VECTOR_SIZE-1 downto C_VECTOR_DIVIDE) = C_FREQ_VECT_148_5)    THEN iclkfrq <= CLK_148_50;
      else                                                                              iclkfrq <= NO_CLK;
      end if;
      
      
    END IF;
  END PROCESS;
        

  G_FORCE_SIM_FREQ:IF (G_RTL_SIM = TRUE) GENERATE
    clkfrq <= G_SIM_FREQ;
  END GENERATE;
  
  G_NOFORCE_SIM_FREQ: IF (G_RTL_SIM = FALSE) GENERATE
    clkfrq <= iclkfrq ;
  END GENERATE;


  -- Count the H line length & V active lines
  PROCESS (vid_rst,vid_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      hdel <= '0' ;
      hcnt <= (OTHERS => '0') ;
      htot <= (OTHERS => '0') ;
      vdel <= '0' ;
      vcnt <= (OTHERS => '0') ;
      vact <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        hdel <= fvh(0) ;
        vdel2 <= vdel;
        IF ( hdel = '0' AND fvh(0) = '1' ) THEN
          vdel <= fvh(1) ;
          h_rise <= '1';
        ELSE
          h_rise <= '0';
        END IF;
        
        IF (h_rise = '1') THEN
          hcnt <= (OTHERS => '0') ;
          htot <= hcnt ;
          IF ( fvh(1) = '1' ) THEN
            IF ( vdel2 = '0' ) THEN
              vact <= vcnt ;
              vcnt <= (OTHERS => '0') ;
            END IF ;
          ELSE
            vcnt <= vcnt + '1' ;
          END IF ;
        ELSE
          hcnt <= hcnt + 1 ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Generate the format number from fvh timing
  PROCESS (vid_rst,vid_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      format <= DEFAULT_VIDEO ;
    ELSIF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        IF ( present = '1' ) THEN
          IF ( htot = 857 ) THEN
            format <= I486_60 ;
          ELSIF ( htot = 863 ) THEN
            format <= I576_50 ;
          ELSIF ( htot = 1649 ) THEN
            format <= P720_60 ;
          ELSIF ( htot = 1979 ) THEN
            format <= P720_50 ;
          ELSIF ( htot = 2199 ) THEN
            IF ( vact(10) = '1' ) THEN
              IF ( iclkfrq = CLK_148_35 OR iclkfrq = CLK_148_50 ) THEN
                format <= P1080_60 ;
              ELSE
                format <= P1080_30 ;
              END IF ;
            ELSE
              format <= I1080_60 ;
            END IF ;
          ELSIF ( htot = 2639 ) THEN
            IF ( vact(10) = '1' ) THEN
              IF ( iclkfrq = CLK_148_35 OR iclkfrq = CLK_148_50 ) THEN
                format <= P1080_50 ;
              ELSE
                format <= P1080_25 ;
              END IF ;
            ELSE
              format <= I1080_50 ;
            END IF ;
          ELSIF ( htot = 2749 ) THEN
            IF ( vact(10) = '1' ) THEN
              format <= P1080_24 ;
            ELSE
              format <= S1080_24 ;
            END IF ;
          ELSIF ( htot = 3299 ) THEN
            format <= P720_30 ;
          ELSIF ( htot = 3959 ) THEN
            format <= P720_25 ;
          ELSIF ( htot = 4124 ) THEN
            format <= P720_24 ;
          ELSE
            format <= UNKNOWN_VIDEO ;
          END IF ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


-- Finished
END RTL ;

