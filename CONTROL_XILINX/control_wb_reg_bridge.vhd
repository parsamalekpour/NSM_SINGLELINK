-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: control_wb_reg_bridge.vhd,v $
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
-- $Revision: 1.1 $ $Date: 2008/08/15 14:41:15 $
--
-- Description:
-- Bridge module between Wishbone bus and ipt register interface.
--
-- ------------------------------------------------------------------------------
-- $Id: control_wb_reg_bridge.vhd,v 1.1 2008/08/15 14:41:15 justin.sibley Exp $
-- $Name: $
-- $Log: control_wb_reg_bridge.vhd,v $
-- Revision 1.1  2008/08/15 14:41:15  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity control_wb_reg_bridge is
  port (
    clk       :   in     std_logic;
    rst       :   in     std_logic;
    
    i_addr    :   out    std_logic_vector(7 downto 0);
    i_wdata   :   out    std_logic_vector(15 downto 0);
    i_rnw     :   out    std_logic;
    o_rdata   :   in     std_logic_vector(15 downto 0);

    wb_dat_o  :   out    std_logic_vector(15 downto 0);
    wb_ack_o  :   out    std_logic;
    wb_dat_i  :   in     std_logic_vector(15 downto 0);
    wb_we_i   :   in     std_logic;
    wb_sel_i  :   in     std_logic_vector(3 downto 0);
    wb_adr_i  :   in     std_logic_vector(7 downto 0);
    wb_cyc_i  :   in     std_logic;
    wb_stb_i  :   in     std_logic
  );
end entity;

architecture rtl of control_wb_reg_bridge is
  
begin
  
  i_addr <= wb_adr_i;
  i_wdata <= wb_dat_i(15 downto 0);
  i_rnw <= not (wb_cyc_i and wb_stb_i and wb_we_i);   
 
  wb_dat_o <= o_rdata;
  
  process (clk) begin
    if (rising_edge(clk)) then
      wb_ack_o <= wb_cyc_i and wb_stb_i;
    end if;
  end process;
  
end architecture;