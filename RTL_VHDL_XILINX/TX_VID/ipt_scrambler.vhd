-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_scrambler.vhd,v $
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
-- $Revision: 1.3 $ $Date: 2009/10/09 16:09:22 $
--
-- Description:
-- SMPTE Scrambler for output video
-- ------------------------------------------------------------------------------
-- $Id: ipt_scrambler.vhd,v 1.3 2009/10/09 16:09:22 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_scrambler.vhd,v $
-- Revision 1.3  2009/10/09 16:09:22  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.2  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

--! Use IEEE Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

--! SMPTE Scrambler component
ENTITY ipt_scrambler IS
PORT
(
  vid_rst        : IN  STD_LOGIC ;                        --! System reset
  vid_clk        : IN  STD_LOGIC ;                        --! Recovered input video clock at 74.25MHz nominal
  vid_clk_en     : IN  STD_LOGIC ;
  i              : IN  STD_LOGIC_VECTOR(19 DOWNTO 0) ;  --! Unscrambled video input
  o              : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)    --! Scrambled video output
) ;
END ipt_scrambler ;  

--! Architecture of ipt_scrambler
ARCHITECTURE RTL OF ipt_scrambler IS

  SIGNAL n : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
  
BEGIN

  -- SMPTE scrambler
  PROCESS (vid_rst,vid_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      o <= (OTHERS => '0') ;
      n <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        o(0)  <= n(0) ;
        o(1)  <= n(0) XOR n(1) ;
        o(2)  <= n(0) XOR n(1) XOR n(2) ;
        o(3)  <= n(0) XOR n(1) XOR n(2) XOR n(3) ;
        o(4)  <= n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(4) ;
        o(5)  <= n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(4) XOR n(5) ;
        o(6)  <= n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(4) XOR n(5) XOR n(6) ;
        o(7)  <= n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(4) XOR n(5) XOR n(6) XOR n(7) ;
        o(8)  <= n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(4) XOR n(5) XOR n(6) XOR n(7) XOR n(8) ;
        o(9)  <= n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(4) XOR n(5) XOR n(6) XOR n(7) XOR n(8) XOR n(9) ; 
        o(10) <= i(0) XOR n(0) XOR n(2) XOR n(3) XOR n(4) XOR n(6) XOR n(7) XOR n(8) XOR n(9) ;
        o(11) <= i(0) XOR i(1) XOR n(0) XOR n(3) XOR n(4) XOR n(7) XOR n(8) XOR n(9) ;
        o(12) <= i(0) XOR i(1) XOR i(2) XOR n(0) XOR n(4) XOR n(8) XOR n(9) ;
        o(13) <= i(0) XOR i(1) XOR i(2) XOR i(3) XOR n(0) XOR n(9) ;
        o(14) <= i(0) XOR i(1) XOR i(2) XOR i(3) XOR i(4) XOR n(0) XOR n(5) ;
        o(15) <= i(1) XOR i(2) XOR i(3) XOR i(4) XOR i(5) XOR n(0) XOR n(1) XOR n(6) ;
        o(16) <= i(2) XOR i(3) XOR i(4) XOR i(5) XOR i(6) XOR n(0) XOR n(1) XOR n(2) XOR n(7) ;
        o(17) <= i(3) XOR i(4) XOR i(5) XOR i(6) XOR i(7) XOR n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(8) ;
        o(18) <= i(4) XOR i(5) XOR i(6) XOR i(7) XOR i(8) XOR n(0) XOR n(1) XOR n(2) XOR n(3) XOR n(4) XOR n(9) ;
        o(19) <= i(0) XOR i(5) XOR i(6) XOR i(7) XOR i(8) XOR i(9) XOR n(0) XOR n(2) XOR n(3) XOR n(4) ;

        n(0) <= i(1) XOR i(6) XOR i(7) XOR i(8)  XOR i(9)  XOR i(10) XOR n(0)  XOR n(1) XOR n(3) XOR n(4) XOR n(5) ;
        n(1) <= i(1) XOR i(2) XOR i(6) XOR i(11) XOR n(2)  XOR n(3)  XOR n(6) ;
        n(2) <= i(2) XOR i(3) XOR i(7) XOR i(12) XOR n(3)  XOR n(4)  XOR n(7) ;
        n(3) <= i(3) XOR i(4) XOR i(8) XOR i(13) XOR n(4)  XOR n(5)  XOR n(8) ;
        n(4) <= i(4) XOR i(5) XOR i(9) XOR i(14) XOR n(5)  XOR n(6)  XOR n(9) ;
        n(5) <= i(0) XOR i(5) XOR i(6) XOR i(10) XOR i(15) XOR n(1)  XOR n(5)  XOR n(6) XOR n(7) ;
        n(6) <= i(1) XOR i(6) XOR i(7) XOR i(11) XOR i(16) XOR n(2)  XOR n(6)  XOR n(7) XOR n(8) ;
        n(7) <= i(2) XOR i(7) XOR i(8) XOR i(12) XOR i(17) XOR n(3)  XOR n(7)  XOR n(8) XOR n(9) ;
        n(8) <= i(0) XOR i(3) XOR i(8) XOR i(9)  XOR i(13) XOR i(18) XOR n(1)  XOR n(4) XOR n(5) XOR n(8) XOR n(9) ;
        n(9) <= i(0) XOR i(1) XOR i(4) XOR i(9)  XOR i(10) XOR i(14) XOR i(19) XOR n(1) XOR n(2) XOR n(6) XOR n(9) ;
      END IF;
    END IF ;
  END PROCESS ;


-- Finished
END ARCHITECTURE RTL ;

