-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: zpu_wb_if.vhd,v $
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
-- Interface module between the ZPU microcontroller and the wishbone bus.
-- ------------------------------------------------------------------------------
-- $Id: zpu_wb_if.vhd,v 1.1 2008/08/15 14:41:15 justin.sibley Exp $
-- $Name: $
-- $Log: zpu_wb_if.vhd,v $
-- Revision 1.1  2008/08/15 14:41:15  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.2  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
-- use work.wishbone_pkg.all;
use work.zpupkg.all;
use work.zpu_config.all;

entity zpu_wb_if is
  generic (
    G_ALTERA_N_XILINX : boolean := FALSE;
    G_RTL_SIM         : boolean := FALSE
  );

  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    
    zpu_dat_i : in  std_logic_vector(31 downto 0);
    zpu_ack_i : in  std_logic;
    zpu_dat_o : out  std_logic_vector(31 downto 0);
    zpu_we_o  : out  std_logic;
    zpu_sel_o : out  std_logic_vector(3 downto 0);
    zpu_adr_o : out  std_logic_vector(14 downto 0);
    zpu_cyc_o : out  std_logic;
    zpu_stb_o : out  std_logic

  );

end entity;

architecture rtl of zpu_wb_if is

  --ZPU Core
  component zpu_core 
    generic (
      G_RTL_SIM         : boolean := FALSE
    );  
    Port ( 
        clk : in std_logic;
	 		  areset : in std_logic;
	 		  enable : in std_logic; 
	 		  in_mem_busy : in std_logic; 
	 		  mem_read : in std_logic_vector(wordSize-1 downto 0);
	 		  mem_write : out std_logic_vector(wordSize-1 downto 0);			  
	 		  out_mem_addr : out std_logic_vector(maxAddrBitIncIO downto 0);
			  out_mem_writeEnable : out std_logic; 
			  out_mem_readEnable : out std_logic;
	 		  mem_writeMask: out std_logic_vector(wordBytes-1 downto 0);
	 		  interrupt : in std_logic;
	 		  break : out std_logic);
  end component;

  SIGNAL  enable             : std_logic; 
  SIGNAL  in_mem_busy        : std_logic := '0'; 
  SIGNAL  reg_in_mem_busy    : std_logic := '0'; 
  
  SIGNAL  mem_read           : std_logic_vector(wordSize-1 downto 0) := (Others => '0');
  SIGNAL  mem_write          : std_logic_vector(wordSize-1 downto 0);     
  SIGNAL  out_mem_addr       : std_logic_vector(maxAddrBitIncIO downto 0);
  SIGNAL  out_mem_writeEnable: std_logic; 
  SIGNAL  out_mem_readEnable : std_logic;
  SIGNAL  mem_writeMask      : std_logic_vector(wordBytes-1 downto 0);
  SIGNAL  interrupt          : std_logic := '0';
  SIGNAL  break              : std_logic;
  SIGNAL  out_mem_writeEnable_reg : std_logic := '0';
  
  SIGNAL mem_write_reg       : std_logic_vector(31 downto 0);
  SIGNAL out_mem_addr_reg  : std_logic_vector(14 downto 0) := (Others => '0');
  
  
begin  
  
  --Use small zpu core instead.
  u_zpu_core:zpu_core   
    generic map (
      G_RTL_SIM         => G_RTL_SIM
    )
    Port map ( 
      clk => clk ,
      areset => rst,
      enable => enable ,
      in_mem_busy => in_mem_busy ,
      mem_read => mem_read ,
      mem_write => mem_write ,
      out_mem_addr => out_mem_addr ,
      out_mem_writeEnable => out_mem_writeEnable ,
      out_mem_readEnable => out_mem_readEnable ,
      mem_writeMask=> mem_writeMask,
      interrupt => interrupt ,
      break => break 
    );
    
    enable <= '1';
    
    --ReadEnable and WriteEnable are fired off for a single cycle.  This should cause the mem_busy flag to be set on the next cycle, unless we already received an ack
    process (clk) begin
      if (rising_edge(clk)) then
        if (out_mem_writeEnable = '1') or (out_mem_readEnable = '1') then
          reg_in_mem_busy <= '1';
        elsif (zpu_ack_i = '1') then
          reg_in_mem_busy <= '0';
        end if;
      end if;
    end process;
    in_mem_busy <= reg_in_mem_busy or (out_mem_readEnable or out_mem_writeEnable);
    
    --STB and CYC should be set on read/write and held for complete cycle.  Use mem_busy to hold the signal until ACK is received
    zpu_stb_o <= out_mem_writeEnable or out_mem_readEnable or reg_in_mem_busy;
    zpu_cyc_o <= out_mem_writeEnable or out_mem_readEnable or reg_in_mem_busy;
    
    mem_read <= zpu_dat_i;
    
    --Data output is only valid when mem_write = '1'.  Data is reged on falling edge ack, so we must hold it
    process (clK) begin
      if (rising_edge(clk)) then
        if out_mem_writeEnable = '1' then
          mem_write_reg <= mem_write;
        end if;
      end if;
    end process;
    zpu_dat_o <= mem_write when out_mem_writeEnable = '1' else mem_write_reg;
    
    process(clk) begin
      if (rising_edge(clk)) then
        if (out_mem_writeEnable = '1') then
          out_mem_writeEnable_reg <= '1';    --Set on write enable
        elsif (zpu_ack_i = '1') then               --Clear on ack? 
          out_mem_writeEnable_reg <= '0';
        end if;
      end if;
    end process;
    zpu_we_o <= out_mem_writeEnable_reg or out_mem_writeEnable;
    
    zpu_sel_o <= "0000";
    
    process (clk) begin
      if (rising_edge(clk)) then
        if (out_mem_writeEnable or out_mem_readEnable) = '1' then
          out_mem_addr_reg <= out_mem_addr;
        end if;
      end if;
    end process;
    
    process (out_mem_writeEnable,out_mem_readEnable,out_mem_addr_reg,out_mem_addr) begin 
      if (out_mem_writeEnable or out_mem_readEnable) = '1' then
        zpu_adr_o <= out_mem_addr;
      else
        zpu_adr_o <= out_mem_addr_reg;
      end if;
    end process;

    
end architecture;
