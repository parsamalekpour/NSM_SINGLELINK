-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_sync_fifo.vhd,v $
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
-- $Revision: 1.3 $ $Date: 2009/10/09 16:09:23 $
--
-- Description:
-- Synchronises Data across clock domains
-- ------------------------------------------------------------------------------
-- $Id: ipt_sync_fifo.vhd,v 1.3 2009/10/09 16:09:23 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_sync_fifo.vhd,v $
-- Revision 1.3  2009/10/09 16:09:23  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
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
-- Revision 1.4  2008/08/07 19:27:16  justin.sibley
-- Fixed lots of stuff:
--  - Genlock now functions correctly
--  - Create RAM modules for audio and missing testpattern, these should now work
--  - Cleaned up lots of video timing issues
--  - Fixed some timing problems with Xilinx Code
--  - Tidied up datapath / cleaned up video timing and delays
--  - Added TRS and Pattern timing flags
--
-- Revision 1.3  2008/07/30 21:56:15  justin.sibley
-- - Fix Quartus Project Build
--
-- Revision 1.2  2008/07/30 19:56:44  justin.sibley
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

--! This module implements a small FIFO to pass data cleanly across clock domains
ENTITY ipt_sync_fifo is
GENERIC
(
  G_FIFO_WIDTH  :   integer                                         --! Width of FIFO
);
PORT
(    
  rst           : IN  STD_LOGIC;                                    --! Reset
  clk_in        : IN  STD_LOGIC;                                    --! Input Clock
  clk_in_en     : IN  STD_LOGIC;                                    --! Input Clock Enable
  data_in       : IN  STD_LOGIC_VECTOR(G_FIFO_WIDTH - 1 DOWNTO 0);  --! Input Data
  clk_out       : IN  STD_LOGIC;                                    --! Output Clock
  clk_out_en    : IN  STD_LOGIC;                                    --! Output Clock Enable
  data_out      : OUT STD_LOGIC_VECTOR(G_FIFO_WIDTH - 1 DOWNTO 0)   --! Output Data
);
END ipt_sync_fifo;


ARCHITECTURE RTL OF ipt_sync_fifo IS

  COMPONENT ram_dual_generic_w32
  PORT
  (
    CLKA  : IN  STD_LOGIC;
    ADDRA : IN  STD_LOGIC_VECTOR(8  DOWNTO 0);
    ENA   : IN  STD_LOGIC;    
    WEA   : IN  STD_LOGIC;
    DIA   : IN  STD_LOGIC_VECTOR(31 DOWNTO 0);        

    CLKB  : IN  STD_LOGIC;
    ADDRB : IN  STD_LOGIC_VECTOR(8  DOWNTO 0);
    ENB   : IN  STD_LOGIC;    
    DOB   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
  );
  END COMPONENT;

  SIGNAL r_ptr, w_ptr   : STD_LOGIC_VECTOR(3 DOWNTO 0);
  SIGNAL r_addr, w_addr : STD_LOGIC_VECTOR(8 DOWNTO 0);
  SIGNAL w_meta, wsync  : STD_LOGIC;
  SIGNAL rsync          : STD_LOGIC;
  SIGNAL r_data, w_data : STD_LOGIC_VECTOR(31 DOWNTO 0);

BEGIN

  -- FIFO write address
  PROCESS (rst, clk_in)
  BEGIN
    IF ( rst = '1' ) THEN
      w_ptr <= (OTHERS => '0') ;
      wsync <= '0' ;
    ELSIF RISING_EDGE(clk_in) THEN
      IF ( clk_in_en = '1' ) THEN
        w_ptr <= w_ptr + 1 ;
        IF ( w_ptr = "1111" ) THEN
          wsync <= '1' ;
        ELSE
          wsync <= '0' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  w_addr <= ( "00000" & w_ptr ) ;
  w_data <= ( X"00" & data_in ) ;


	-- Clock resync FIFO: 512 x 32-bit
	ram : ram_dual_generic_w32
  PORT MAP
  (
		CLKA		=> clk_in,
		ADDRA		=> w_addr,
		ENA			=> clk_in_en,
		WEA			=> '1',
		DIA			=> w_data,

		CLKB		=> clk_out,
		ADDRB		=> r_addr,
		ENB			=> clk_out_en,
		DOB			=> r_data
	) ;
	

  -- FIFO read address
  PROCESS (rst, clk_out)
  BEGIN
    IF ( rst = '1' ) THEN
      r_ptr <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(clk_out) THEN
      IF ( clk_out_en = '1' ) THEN
        IF ( rsync = '1' AND r_ptr(3 DOWNTO 1) = "000" ) THEN    -- Check for pointer clash
          r_ptr <= "1001" ;          
        ELSE
          r_ptr <= r_ptr + 1 ;        
        END IF;
      END IF ;
    END IF ;
  END PROCESS ;

  r_addr <= ( "00000" & r_ptr ) ;

  -- Write pointer re-clocking
  PROCESS (rsync, wsync)
  BEGIN
    IF ( rsync = '1' ) THEN
      w_meta <= '0' ;
    ELSIF RISING_EDGE(wsync) THEN
      w_meta <= '1' ;
    END IF;
  END PROCESS;

  PROCESS (rst, clk_out)
  BEGIN
    IF ( rst = '1' ) THEN
      rsync <= '0' ;
    ELSIF RISING_EDGE(clk_out) THEN
      IF ( clk_out_en = '1' ) THEN
        rsync <= w_meta ;
      END IF ;
    END IF;
  END PROCESS;


  -- Data output register
  PROCESS (clk_out)
  BEGIN
    IF RISING_EDGE(clk_out) THEN
      IF ( clk_out_en = '1' ) THEN
        data_out <= r_data(G_FIFO_WIDTH - 1 DOWNTO 0) ;
      END IF;
    END IF;
  END PROCESS;

END RTL ;
