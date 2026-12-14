-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: Descrambler.vhd,v $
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
-- $Revision: 1.4 $ $Date: 2010/11/29 11:48:05 $
--
-- Description:
-- Descramble input video.  Uses a barrel shift to search for input TRS sequences
-- in order to lock onto incoming video.
--
-- ------------------------------------------------------------------------------
-- $Id: Descrambler.vhd,v 1.4 2010/11/29 11:48:05 justin.sibley Exp $
-- $Name: 1.3 $
-- $Log: Descrambler.vhd,v $
-- Revision 1.4  2010/11/29 11:48:05  justin.sibley
-- Clock enable RX datapath
--
-- Revision 1.3  2009/10/09 16:09:21  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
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
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

--! Performs SMPTE Descrambling

--! This module takes the scrambled input data and the detected video frequency, and outputs descrambled and aligned video data.
--! Input data is descrambled and barrel shifted.  If TRS sequences are detected the descrambler locks and the barrel shift is
--! held at the same position.  If not the barrel shift is increased until a lock is found.  The descrambler also outputs
--! extraced timing data from the video.
ENTITY Descrambler IS
GENERIC
(
  G_SIMULATION  : BOOLEAN := FALSE
);
PORT
(
  rstN      : IN  STD_LOGIC ;                       --! System reset
  clk       : IN  STD_LOGIC ;                       --! Input video clock at 74.25MHz nominal
  clken     : IN  STD_LOGIC ;                       --! Input video clock enable
  clkfrq    : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Detected input clock frequency
  i         : IN  STD_LOGIC_VECTOR(19 DOWNTO 0) ;   --! Scrambled video input from LVDS I/F
  trs       : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Input TRS signals
  present   : OUT STD_LOGIC ;                       --! Valid signal present
  vout      : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Descrambled input video
) ;
END ENTITY Descrambler ;  

--! Main Architecture of Descrambler
ARCHITECTURE RTL OF Descrambler IS

  SIGNAL t               : STD_LOGIC_VECTOR(7  DOWNTO 0) ;
  SIGNAL s               : STD_LOGIC_VECTOR(4  DOWNTO 0) ;
  SIGNAL n, ok           : STD_LOGIC_VECTOR(9  DOWNTO 0) ;
  SIGNAL u               : STD_LOGIC_VECTOR(13 DOWNTO 0) ;
  SIGNAL e, o, p         : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  SIGNAL d               : STD_LOGIC_VECTOR(35 DOWNTO 0) ;
  SIGNAL a, b, c, w      : STD_LOGIC_VECTOR(39 DOWNTO 0) ;
  SIGNAL e_d1            : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  SIGNAL e_d2            : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  SIGNAL e_d3            : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  SIGNAL e_d4            : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  
  SIGNAL trs_reg         : STD_LOGIC_VECTOR(2  DOWNTO 0) ;
  
  
BEGIN

  -- SMPTE descrambler
  PROCESS (rstN,clk)
  BEGIN
    IF ( rstN = '0' ) THEN
      o <= (OTHERS => '0') ;
      n <= (OTHERS => '0') ;
      p <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(clk) THEN
      IF (clken = '1') THEN
        o(0)  <= n(0) XOR n(4)  XOR n(9)  XOR i(0) ;
        o(1)  <= n(1) XOR n(5)  XOR i(0)  XOR i(1) ;
        o(2)  <= n(2) XOR n(6)  XOR i(1)  XOR i(2) ;
        o(3)  <= n(3) XOR n(7)  XOR i(2)  XOR i(3) ;
        o(4)  <= n(4) XOR n(8)  XOR i(3)  XOR i(4) ;
        o(5)  <= n(5) XOR n(9)  XOR i(0)  XOR i(5)  XOR i(4) ;
        o(6)  <= n(6) XOR i(0)  XOR i(1)  XOR i(5)  XOR i(6) ;
        o(7)  <= n(7) XOR i(1)  XOR i(2)  XOR i(6)  XOR i(7) ;
        o(8)  <= n(8) XOR i(2)  XOR i(3)  XOR i(7)  XOR i(8) ;
        o(9)  <= n(9) XOR i(0)  XOR i(3)  XOR i(4)  XOR i(8)  XOR i(9) ;
        o(10) <= i(0) XOR i(1)  XOR i(4)  XOR i(5)  XOR i(9)  XOR i(10) ;
        o(11) <= i(1) XOR i(2)  XOR i(5)  XOR i(6)  XOR i(10) XOR i(11) ;
        o(12) <= i(2) XOR i(3)  XOR i(6)  XOR i(7)  XOR i(11) XOR i(12) ;
        o(13) <= i(3) XOR i(4)  XOR i(7)  XOR i(8)  XOR i(12) XOR i(13) ;
        o(14) <= i(4) XOR i(5)  XOR i(8)  XOR i(9)  XOR i(13) XOR i(14) ;
        o(15) <= i(5) XOR i(6)  XOR i(9)  XOR i(10) XOR i(14) XOR i(15) ;
        o(16) <= i(6) XOR i(7)  XOR i(10) XOR i(11) XOR i(15) XOR i(16) ;
        o(17) <= i(7) XOR i(8)  XOR i(11) XOR i(12) XOR i(16) XOR i(17) ;
        o(18) <= i(8) XOR i(9)  XOR i(12) XOR i(13) XOR i(17) XOR i(18) ;
        o(19) <= i(9) XOR i(10) XOR i(13) XOR i(14) XOR i(18) XOR i(19) ;

        n(0) <= i(10) XOR i(11) ;
        n(1) <= i(11) XOR i(12) ;
        n(2) <= i(12) XOR i(13) ;
        n(3) <= i(13) XOR i(14) ;
        n(4) <= i(14) XOR i(15) ;
        n(5) <= i(15) XOR i(16) ;
        n(6) <= i(16) XOR i(17) ;
        n(7) <= i(17) XOR i(18) ;
        n(8) <= i(18) XOR i(19) ;
        n(9) <= i(19) ;

        p <= o ;
      END IF;
    END IF ;
  END PROCESS ;

  w <= ( o & p ) ;


  -- Barrel shift decoded data by "s" bits
  PROCESS (rstN,clk)
  BEGIN
    IF ( rstN = '0' ) THEN
      a <= (OTHERS => '0') ;
      b <= (OTHERS => '0') ;
      c <= (OTHERS => '0') ;
      d <= (OTHERS => '0') ;
      e <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(clk) THEN
      IF (clken = '1') THEN
        IF ( s(0) = '1' ) THEN
          a <= ( '0' & w(39 DOWNTO 1) ) ;
        ELSE
          a <= w ;
        END IF ;
        IF ( s(1) = '1' ) THEN
          b <= ( "00" & a(39 DOWNTO 2) ) ;
        ELSE
          b <= a ;
        END IF ;
        IF ( s(2) = '1' ) THEN
          c <= ( "0000" & b(39 DOWNTO 4) ) ;
        ELSE
          c <= b ;
        END IF ;
        IF ( s(3) = '1' ) THEN
          d <= ( "0000" & c(39 DOWNTO 8) ) ;
        ELSE
          d <= c(35 DOWNTO 0) ;
        END IF ;
        IF ( s(4) = '1' ) THEN
          e <= d(35 DOWNTO 16) ;
        ELSE
          e <= d(19 DOWNTO 0) ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Detect trs pattern
  PROCESS (rstN,clk)
  BEGIN
    IF ( rstN = '0' ) THEN
      t   <= (OTHERS => '0') ;
      trs_reg <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(clk) THEN
      IF (clken = '1' ) THEN
        IF ( clkfrq /= "000" ) THEN      -- HD & 3G operation
          IF ( e = X"FFFFF" ) THEN
            t(0) <= '1' ;
          ELSE
            t(0) <= '0' ;
          END IF ;
          IF ( e = X"00000" ) AND ( t(0) = '1' ) THEN
            t(1) <= '1' ;
          ELSE
            t(1) <= '0' ;
          END IF ;
          IF ( e = X"00000" ) AND ( t(1) = '1' ) THEN
            t(2) <= '1' ;
          ELSE
            t(2) <= '0' ;
          END IF ;
          IF ( t(2) = '1' ) THEN
            trs_reg <= e(8 DOWNTO 6) ;
          END IF ;
        ELSE                            -- SD operation
          IF ( e = X"003FF" ) THEN
            t(0) <= '1' ;
          ELSE
            t(0) <= '0' ;
          END IF ;
          IF ( e(19) = '1' AND e(9 DOWNTO 0) = "0000000000" AND t(0) = '1' ) THEN
            trs_reg <= e(18 DOWNTO 16) ;
            t(2) <= '1' ;
          ELSE
            t(2) <= '0' ;
          END IF ;
        END IF ;
        t(7 downto 3) <= t(6 downto 3) & t(2);
      END IF ;
    END IF ;
  END PROCESS ;


  -- trs detect time-out
  PROCESS (rstN,clk)
  BEGIN
    IF ( rstN = '0' ) THEN
      s  <= (OTHERS => '0') ;
      u  <= (OTHERS => '0') ;
      ok <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(clk) THEN
      IF (clken = '1') THEN
        IF ( t(2) = '1' ) OR ( u(13) = '1' ) THEN
          u <= (OTHERs => '0') ;
        ELSE
          u <= u + 1 ;
        END IF ;
        IF ( u(13) = '1' ) THEN
          s <= s + 1 ;
        END IF ;
        IF ( u(13) = '1' ) THEN
          ok <= (OTHERS => '0') ;
        ELSIF ( t(2) = '1' AND ok(9) = '0' ) THEN
          ok <= ok + 1 ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  --Simulation Speedup
  G_SIM_SPEEDUP:IF (G_SIMULATION = TRUE) GENERATE
    SIGNAL i_present : STD_LOGIC;
  BEGIN
    i_present <= '1' WHEN (i_present = '0' and ok(3 downto 0) = "1111") or (i_present = '1') else '0';    --Create present latch for simulation
    present <= i_present;
  END GENERATE;
  
  
  G_NO_SPEEDUP:IF (G_SIMULATION = FALSE) GENERATE    
    present <= ok(9) ;
  END GENERATE;


  -- Output registers
  PROCESS (rstN,clk)
  BEGIN
    IF ( rstN = '0' ) THEN
      vout <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(clk) THEN
      IF (clken = '1') THEN
        e_d1 <= e;
        e_d2 <= e_d1;
        e_d3 <= e_d2;
        e_d4 <= e_d3;
        
        vout <= e_d4;
        --Fiddle with the timing slightly so that it appears around the TRS Sequences
        --The rising edge H and edges of F and V should occur with the first 3FF of EAV
        --and falling edge H should occur with the first pixel of the line.

        if (clkfrq = "000") then
          if (t(4) = '1') and (trs_reg(0) = '1') then
            trs <= trs_reg;
          elsif (t(6) = '1') and (trs_reg(0) = '0') then
            trs <= trs_reg;
          end if;
        else
          if (t(3) = '1') and (trs_reg(0) = '1') then
            trs <= trs_reg;
          elsif (t(7) = '1') and (trs_reg(0) = '0') then
            trs <= trs_reg;
          end if;
        end if;
      END IF;
    END IF ;
  END PROCESS ;


-- Finished
END RTL ;

