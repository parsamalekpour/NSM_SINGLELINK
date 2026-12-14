-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: patterns.vhd,v $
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
-- $Revision: 1.4 $ $Date: 2009/10/09 16:09:19 $
--
-- Description:
-- Generates calculated patterns (as opposed to LUT based).  Namely: Black,
-- Pathological, Luma Ramp and YC Ramp.
-- 
-- ------------------------------------------------------------------------------
-- $Id: patterns.vhd,v 1.4 2009/10/09 16:09:19 justin.sibley Exp $
-- $Name: $
-- $Log: patterns.vhd,v $
-- Revision 1.4  2009/10/09 16:09:19  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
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
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


--! Use IEEE Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

--! Use Project defines
library work;
use work.ipt_include.all;

--! Generates fixed/calculated patterns: Black, Pathological and ramps
ENTITY patterns IS
PORT
(
  rstN          : IN STD_LOGIC ;                         --! System reset
  vclk          : IN STD_LOGIC ;                         --! Video clock
  vclken        : IN STD_LOGIC ;                         --! Video clock enable
  format        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      --! Vide format number
  patsel        : IN STD_LOGIC_VECTOR(1 DOWNTO 0) ;      --! Selected pattern number
  trs           : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;      --! Video timing signals
  pat_tim       : IN  STD_LOGIC;                         --! Start pattern generation
  pattrn        : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)      --! Test pattern 20-bit video out
) ;
END patterns;

--! Architecture of patterns
ARCHITECTURE RTL OF patterns IS

  SIGNAL hdel, hrst          : STD_LOGIC ;
  SIGNAL vcount, pswitch    : STD_LOGIC_VECTOR(10 DOWNTO 0) ;
  SIGNAL yrmpinc, frmpinc    : STD_LOGIC_VECTOR(10 DOWNTO 0) ;
  SIGNAL yramp, framp, patho: STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  SIGNAL yrmpcnt,frmpcnt    : STD_LOGIC_VECTOR(19 DOWNTO 0);

BEGIN

  -- Timing signals
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        -- hdel <= trs(0) ;
        -- IF ( trs(0) = '0' AND hdel = '1' ) THEN        -- Reset counter on falling edge of TRS-H
        IF (pat_tim = '1') THEN
          hrst <= '1' ;
        ELSE
          hrst <= '0' ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Pattern 1 : Pathological
  PROCESS (format)
  BEGIN
    CASE format IS
      WHEN I576_50 =>
        pswitch <= "00010010000" ;
      WHEN I486_60 =>
        pswitch <= "00001111001" ;
      WHEN P720_24 | P720_25 | P720_30 | P720_50 | P720_60 =>
        pswitch <= "00101101000" ;
      WHEN S1080_24 | I1080_50 | I1080_60 =>
        pswitch <= "00100001110" ;
      WHEN OTHERS =>
        pswitch <= "01000011100" ;
    END CASE ;
  END PROCESS ;

  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      vcount <= (OTHERS => '0') ;
      patho <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hrst = '1' ) THEN
          IF ( trs(1) = '1' ) THEN
            vcount <= (OTHERS => '0') ;
            patho  <= X"66300" ;
          ELSE
            vcount <= vcount + 1 ;
            IF ( vcount = pswitch ) THEN
              patho <= X"44200" ;
            END IF ;
          END IF ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Pattern 2 : Luma-only ramp
  PROCESS (format)
  BEGIN
    CASE format IS
      WHEN I576_50 | I486_60 =>
        yrmpinc <= "10011011110" ;
      WHEN P720_50 | P720_60 | P720_24 | P720_25 | P720_30 =>
        yrmpinc <= "01010111101" ;
      WHEN OTHERS =>
        yrmpinc <= "00111010011" ;
    END CASE ;
  END PROCESS ;

  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      yrmpcnt <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hrst = '1' ) THEN
          yrmpcnt <= X"10000" ;
        ELSE
          yrmpcnt <= yrmpcnt + ( "000000000" & yrmpinc ) ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  yramp <= ( yrmpcnt(19 DOWNTO 10) & "1000000000" ) ;


  -- Pattern 3 : Y/C full-range ramp
  PROCESS (format)
  BEGIN
    CASE format IS
      WHEN I576_50 | I486_60 =>
        frmpinc <= "10110110000" ;
      WHEN P720_50 | P720_60 | P720_24 | P720_25 | P720_30 =>
        frmpinc <= "01100110011" ;
      WHEN OTHERS =>
        frmpinc <= "01000100010" ;
    END CASE ;
  END PROCESS ;

  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      frmpcnt <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hrst = '1' ) THEN
          frmpcnt <= (OTHERS => '0') ;
        ELSE
          frmpcnt <= frmpcnt + ( "000000000" & frmpinc ) ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  framp <= ( frmpcnt(19 DOWNTO 10) & frmpcnt(19 DOWNTO 10) ) ;


  -- Pattern output bus
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE patsel IS
          WHEN "00" => pattrn <= X"10200" ;    -- Black
          WHEN "01" => pattrn <= patho ;      -- Pathological split-screen
          WHEN "10" => pattrn <= yramp ;      -- Luma legal-range ramp
          WHEN "11" => pattrn <= framp ;      -- Y/C full-range ramp
          WHEN OTHERS => pattrn <= X"10200" ;    -- Black
        END CASE ;
      END IF ;
    END IF ;
  END PROCESS ;


-- Finished
END RTL ;


