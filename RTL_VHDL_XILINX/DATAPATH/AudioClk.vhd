-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: AudClk.vhd,v $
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
-- $Revision: 1.0 $ $Date: 2008/11/20 18:00:35 $
--
-- Description:
-- This module contains the clock generator divider logic
-- to enable the creation of an audio clock which is locked
-- to a reference video clock.
--
-- The difficulty with this task is generating a 48kHz signal from
-- the video clock. There is no easy divide ratio between 74.25/1.001
-- or 74.176MHz and the audio clock at 48kHz. The actual required ratio
-- is approximately 1545.33, or to be more exact, 1543 + (30/91).
--
-- In order to get an overall divide ratio of 1545.33, we use a
-- "91-cycle" sequencer where we divide the input clock by 1546 for
-- 30 times out of 91, and divide the clock by 1545 for 61 times out
-- of 91. This means we have counted a total of (1546*30)+(1545*61)
-- = 140625 clocks in 91 cycles, which is the correct ratio.
--
-- The 48kHz clock may simple be taken from the MSBs of the 1545 count.
-- Note that there is a little jitter in this signal due to the extra
-- clock count once in every 3 cycles.
--
-- All the divider cycle and count values are input to this module
-- either from CPU-loaded registers or standard-dependent constants
-- which allows alternate ratios to be programmed as necessary to
-- support other video and audio clock frequencies.
--
-- ------------------------------------------------------------------------------
-- $Id: AudioClk.vhd,v 1.0 2008/11/20 18:00:35 justin.sibley Exp $
-- $Name: $
-- $Log: AudioClk.vhd,v $
-- Revision 1.0  2008/11/20 18:00:35  justin.sibley
-- *** empty log message ***
--
-----------------------------------------------

LIBRARY ieee;
USE ieee.numeric_std.ALL;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;


ENTITY AudioClk IS
PORT
(
	rstb		: IN STD_LOGIC ;											-- Master reset input
	clk			: IN STD_LOGIC ;											-- Reference video clock
	freq    : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;   -- Video clock frequency ident
	clk48		: OUT STD_LOGIC												-- 48kHz output clock derived from video
) ;
END ENTITY ;


ARCHITECTURE RTL OF AudioClk IS

	SIGNAL numer	: STD_LOGIC_VECTOR(8 DOWNTO 0) ;		-- Number of cycles of "count1" (e.g. 30)
	SIGNAL denom	: STD_LOGIC_VECTOR(8 DOWNTO 0) ;		-- Total number of cycles in a sequence (e.g. 91)
	SIGNAL count1	: STD_LOGIC_VECTOR(11 DOWNTO 0) ;   -- First cycle count value (e.g. 1545)
	SIGNAL count2	: STD_LOGIC_VECTOR(11 DOWNTO 0) ;   -- First cycle count value (e.g. 1546)
  SIGNAL f 		  : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
	SIGNAL c		  : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
	SIGNAL t		  : STD_LOGIC_VECTOR(11 DOWNTO 0) ;

BEGIN

  -- Audio sample clock generator:  
  -- Divide video clock appropriately to generate synchronous 48kHz source.
  -- 27MHz/562.5 or 74.176MHz/1545.3297 or 74.25MHz/1546.875 or 148.35MHz/3090.659 or 148.50MHz/3093.75
  -- Some jitter introduced on 48kHz clock, but good enough for embedded audio tone generator.

  PROCESS (freq)
  BEGIN
    CASE (freq) IS
      WHEN "000" =>                 -- 27.000MHz
        numer  <=    "000000001";   -- 1
        denom  <=    "000000010";   -- 2
        count1 <= "001000110011";   -- 563
        count2 <= "001000110010";   -- 562
      WHEN "001" =>                 -- 74.176MHz
        numer  <=    "000011110";   -- 30
        denom  <=    "001011011";   -- 91
        count1 <= "011000001010";   -- 1546
        count2 <= "011000001001";   -- 1545
      WHEN "010" =>                 -- 74.250MHz
        numer  <=    "000000111";   -- 7
        denom  <=    "000001000";   -- 8
        count1 <= "011000001011";   -- 1547
        count2 <= "011000001010";   -- 1546
      WHEN "011" =>                 -- 148.35MHz
        numer  <=    "000111100";   -- 60
        denom  <=    "001011011";   -- 91
        count1 <= "110000010011";   -- 3091
        count2 <= "110000010010";   -- 3090
      WHEN OTHERS =>                -- 148.50MHz
        numer  <=    "000000011";   -- 3
        denom  <=    "000000100";   -- 4
        count1 <= "110000010110";   -- 3094
        count2 <= "110000010101";   -- 3093
    END CASE;
  END PROCESS;


  -- "Ring" counter to calculate terminal count
	PROCESS (clk,rstb)
	BEGIN
		IF ( rstb = '0' ) THEN
			f <= "000000001" ;
			c <= "000000000001" ;
			t <= "000000000001" ;
		ELSIF  RISING_EDGE(clk) THEN
			IF ( c = t ) THEN
			  IF ( f = numer ) THEN
	  		  f <= f + 1 ;
			    t <= count2 ;
			  ELSIF ( f = denom ) THEN
	  		  f <= "000000001" ;
  			  t <= count1 ;
  			ELSE
	  		  f <= f + 1 ;
	  		END IF ;
			  c <= "000000000001" ;
			ELSE
			  c <= c + 1 ;
		  END IF ;
		END IF ;
	END PROCESS ;


  -- Output 48kHz clock in pseudo-square-wave
	PROCESS (clk)
	BEGIN
		IF RISING_EDGE(clk) THEN
			clk48 <= c(11) OR c(10) OR c(9) OR c(8);
		END IF;
	END PROCESS ;

-- Finshed
END ARCHITECTURE RTL ;

