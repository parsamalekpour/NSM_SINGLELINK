-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: zpu_config.vhd,v $
-- Project: National Semiconductor Corp. SDI Development Platform
-- 
-- This file is provided as part of the ZPU Package.
-- See SOFTWARE/COPYING for ZPU Licensing Terms
--
-- $Revision: 1.1 $ $Date: 2008/08/15 14:41:15 $
--
-- Description:
-- Constants used to define the ZPU Memory space.
--
-- ------------------------------------------------------------------------------
-- $Id: zpu_config.vhd,v 1.1 2008/08/15 14:41:15 justin.sibley Exp $
-- $Name: $
-- $Log: zpu_config.vhd,v $
-- Revision 1.1  2008/08/15 14:41:15  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

package zpu_config is
	-- generate trace output
	constant	Generate_Trace		: boolean := false;
	constant 	wordPower			: integer := 5;
	-- during simulation, set this to '0' to get matching trace.txt 
	constant	DontCareValue		: std_logic := '0';
	-- Clock frequency in MHz.
	constant	ZPU_Frequency		: std_logic_vector(7 downto 0) := x"64";
	-- This is the msb address bit. bytes=2^(maxAddrBitIncIO+1)
	constant 	maxAddrBitIncIO		: integer := 14;
	constant 	maxAddrBitBRAM		: integer := 13;
	constant 	maxAddrBitDRAM		: integer := 13;
		
	-- start byte address of stack. 
	-- point to top of RAM - 2*words
	constant 	spStart				: std_logic_vector(maxAddrBitIncIO downto 0) := "011" & x"FF8"; 	
end zpu_config;
