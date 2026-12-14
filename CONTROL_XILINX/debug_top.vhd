--------------------------------------------------------------------------------------------------------------------------------------------------------------
--
-- Filename: $RCSfile: debug_top.vhd,v $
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
-- $Revision: 1.2 $ $Date: 2008/09/12 16:15:46 $
--
-- Description:
-- Provides interface between debug (switches and LEDs) and wishbone.
--
-- ------------------------------------------------------------------------------
-- $Id: debug_top.vhd,v 1.2 2008/09/12 16:15:46 justin.sibley Exp $
-- $Name: $
-- $Log: debug_top.vhd,v $
-- Revision 1.2  2008/09/12 16:15:46  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/09/09 13:50:25  justin.sibley
-- Initial Checkin For ML571 Project
-- This is the IBC Version of the code
--
-- Revision 1.1  2008/08/15 14:41:15  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/14 08:25:03  justin.sibley
-- - Updated software to provide buttons and switches interface
-- - Fixed 3G Standard detection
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

entity debug_top is
  generic (
    G_FIX_FREQ  :   REAL RANGE 25000.0 to 133000.0 := 33000.0 --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );
  port (
    clk       :   in    std_logic;
    rst       :   in    std_logic;
    wb_dat_o  : out std_logic_vector(31 downto 0);
    wb_ack_o  : out std_logic;
    wb_dat_i  : in  std_logic_vector(31 downto 0);
    wb_we_i   : in  std_logic;
    wb_sel_i  : in  std_logic_vector(3 downto 0);
    wb_adr_i  : in  std_logic_vector(3 downto 0);
    wb_cyc_i  : in  std_logic;
    wb_stb_i  : in  std_logic;    
    led       : out std_logic_Vector(15 downto 0);
    i2c_sel   : out std_logic;
    pb        : in  std_logic_vector(3 downto 0);
    sw        : in  std_logic_Vector(7 downto 0)
  );
end entity;

architecture rtl of debug_top is

  SIGNAL pb_dly     : std_logic_vector(20 downto 0);--Debounce delay
  SIGNAL pb_reg     : std_logic_vector(3 downto 0); --Debounce buttons
  SIGNAL pb_latch   : std_logic_vector(3 downto 0); --latches so that buttons only appear once
  SIGNAL pb_latched : std_logic_vector(3 downto 0);
  SIGNAL pb_clear : std_logic;
  
  SIGNAL sys_timer  : STD_LOGIC_VECTOR(14 downto 0);
  
  CONSTANT C_TIMEOUT : STD_LOGIC_VECTOR(13 DOWNTO 0) := CONV_STD_LOGIC_VECTOR(integer(G_FIX_FREQ/10.0),14);
  
begin

  --Latch pushbutton signals until cleared by a read
  process (clk) begin  
    if (rising_edge(clk)) then
      
      if (pb_dly(20) = '1') then    --NB Reverse order here
        pb_reg(3) <= pb(0);
        pb_reg(2) <= pb(1);
        pb_reg(1) <= pb(2);
        pb_reg(0) <= pb(3);
      end if;
      
      if (pb_dly(20) = '1') then  
        pb_dly <= (Others => '0');
      else
        pb_dly <= pb_dly + 1;
      end if;
      
      --if (((wb_cyc_i and wb_stb_i and (not wb_we_i)) = '1') and (wb_addr_i = x"0")) then
      if (wb_cyc_i = '1') and (wb_stb_i = '1') and (wb_we_i = '0') and (wb_adr_i = x"0") then
        pb_clear <= '1';
      else
        pb_clear <= '0';
      end if;
      
      for i in 0 to 3 loop
        if (pb_reg(i) = '1' ) then
          pb_latch(i) <= '1';
        elsif (pb_reg(i) = '0') and (pb_clear ='1') then
          pb_latch(i) <= '0';
        end if;
        
        if (pb_latch(i) = '1') and (pb_reg(i) = '0') then
          pb_latched(i) <= '1';
        elsif (pb_clear = '1') then
          pb_latched(i) <= '0';
        end if;
      end loop;
          
      
    end if;
  end process;
      
  PROCESS (CLK) BEGIN
    if (rising_Edge(clk)) then
      --Generate a 100 us pulse signal for use by the software to time things.
      if (rst = '1') then
        sys_timer <= (Others => '0');
      elsif (sys_timer(13 downto 0) = C_TIMEOUT) then
        sys_timer(14) <= not sys_timer(14);
        sys_timer(13 downto 0) <= (Others => '0');
      else
        sys_timer <= sys_timer + 1;
      end if;
    end if;
  end process;
      
  process (clk) begin
    if (rising_edge(clk)) then
      if (wb_adr_i = x"0") then
        wb_dat_o <= x"00000" & pb_latched & sw;
      elsif (wb_adr_i = x"1") then
        wb_dat_o <= x"0000000" & "000" & sys_timer(14);
      end if;
      
      if (rst = '1') then
        led <= (Others => '0');
      elsif (wb_cyc_i and wb_stb_i and wb_we_i) = '1' then
        if (wb_adr_i = x"0") then
          led <= wb_dat_i(15 downto 0);
        elsif (wb_adr_i = x"1") then
          i2c_sel <= wb_dat_i(0);
        end if;
      end if;
    end if;
  end process;
    
  
  -- process (clk) begin
    -- if (rising_edge(clk)) then
      wb_ack_o <= wb_cyc_i and wb_stb_i;
    -- end if;
  -- end process;
  

end architecture;


 