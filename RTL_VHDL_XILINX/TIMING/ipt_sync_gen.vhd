-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_sync_gen.vhd,v $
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
-- $Revision: 1.2 $ $Date: 2008/11/28 18:32:41 $
--
-- Description:
-- Sync signal output generator
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_sync_gen.vhd,v 1.2 2008/11/28 18:32:41 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_sync_gen.vhd,v $
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.1  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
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

--! Output sync (to LMH1982 PLL) module
ENTITY ipt_sync_gen IS
PORT
(
  rx_clk    : IN  STD_LOGIC;                    --! Video clock in
  rx_fvh    : IN  STD_LOGIC_VECTOR(2 DOWNTO 0); --! Extracted timing in
  rx_format : IN  STD_LOGIC_VECTOR(3 DOWNTO 0); --! Input video format

  hsync     : OUT STD_LOGIC;                    --! Generated HSync signal to PLL 
  vsync     : OUT STD_LOGIC                     --! Generated VSync signal to PLL 
);
END ENTITY;

--! Architecture of ipt_sync_gen

ARCHITECTURE RTL OF ipt_sync_gen IS

  SIGNAL fvh_dly_1  : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL fvh_dly_2  : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL prog       : STD_LOGIC ;
  
BEGIN

  prog <= '0' WHEN ( rx_format = I576_50 OR rx_format = I486_60 OR rx_format = S1080_24 OR rx_format = I1080_50 OR rx_format = I1080_60 ) ELSE '1' ;
 
  PROCESS (rx_clk)
  BEGIN
    IF RISING_EDGE(rx_clk) THEN
      fvh_dly_1 <= rx_fvh;
      fvh_dly_2 <= fvh_dly_1;
      hsync <= NOT fvh_dly_1(0);

      IF ( fvh_dly_2(0) = '0' AND fvh_dly_1(0) = '1' ) THEN
        -- On rising edge hsync, generate vsync output if at the end of the second field / start of first field.
        IF ( fvh_dly_2(1) = '0' AND fvh_dly_1(1) = '1' AND ( prog = '1' OR fvh_dly_1(2) = '1' ) ) THEN
          vsync <= '0';
        ELSIF ( fvh_dly_2(1) = '1' AND fvh_dly_1(1) = '0' ) THEN
          vsync <= '1';
        END IF;
      END IF;
    END IF;
  END PROCESS;

END ARCHITECTURE;
  