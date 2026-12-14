-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_rx_vid_mon.vhd,v $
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
-- Monitor received video.  Outputs flags that indicate a loss of deserialiser
-- lock, loss of descrambler lock, and video reset signal.
--
-- ------------------------------------------------------------------------------

-- $Id: ipt_rx_vid_mon.vhd,v 1.4 2010/11/29 11:48:05 justin.sibley Exp $
-- $Name: 1.3 $
-- $Log: ipt_rx_vid_mon.vhd,v $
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
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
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

--! This module performs input video status monitoring.

--! It monitors for resets, loss of deserialiser lock and loss of descrambler lock

entity ipt_rx_vid_mon is
  port (
    fix_clk         :   in    std_logic;    --! Fix Rate CPU Clock
      
    vid_clk         :   in    std_logic;    --! Video Rate clock
    vid_clk_en      :   in    std_logic;    --! Video Rate clock enable
    vid_rst         :   in    std_logic;    --! Video reset signal
    
    deser_lock      :  in    std_logic;     --! Deserialiser (LMH0341) lock
    descram_lock    :  in    std_logic;     --! Descrambler lock (present)
    
    rst_flag        :  in    std_logic;     --! Reset status flags
    
    deser_flag    :   out   std_logic;      --! Indicates the deserialiser lock has toggled
    descram_flag  :   out   std_logic;      --! Indicates the descrambler lock has toggled
    vid_rst_flag  :   out   std_logic       --! Indicates the video reset has toggled
    
  );
end entity;
  
--! Architecture of ipt_rx_vid_mon
  
architecture RTL of ipt_rx_vid_mon is
  
  
  SIGNAL vid_rst_cnt : std_logic_vector(3 downto 0);
  SIGNAL vid_rst_dly : std_logic;
  
  SIGNAL deser_lock_dly : std_logic;
  SIGNAL descram_lock_dly: std_logic;

  SIGNAL i_vid_rst_flag : std_logic;
  SIGNAL i_deser_flag   : std_logic;
  SIGNAL i_descram_flag : std_logic;
begin
  
  --Count signal to mark that the vid_rst signal has been asserted
  process (fix_clk) begin
    if (rising_edge(fix_clk)) then
      vid_rst_dly <= vid_rst;
      if (vid_rst_dly = '1' and vid_rst = '0') then
        vid_rst_cnt <= vid_rst_cnt + 1;
      end if;
      if (rst_flag = '1') then
        i_vid_rst_flag <= '0';
      elsif (vid_rst_dly /= vid_rst) then
        i_vid_rst_flag <= '1';
      end if;
    end if;
  end process;
    
  vid_rst_flag <= i_vid_rst_flag;
    
  --Latch if descrambler present drops
  process (fix_clk) begin
    if (rising_edge(fix_clk)) then
      descram_lock_dly <= descram_lock;
      if (rst_flag = '1') then
        i_descram_flag <= '0';
      elsif (descram_lock_dly  /= descram_lock) then
        i_descram_flag <= '1';
      end if;        
    end if;
  end process;
  
  descram_flag <= i_descram_flag;
  
  --Latch if deserialiser lock drops
  process (fix_clk) begin
    if (rising_edge(fix_clk)) then
      deser_lock_dly <= deser_lock;
      if (rst_flag = '1') then
        i_deser_flag <= '0';
      elsif (deser_lock_dly /= deser_lock) then
        i_deser_flag <='1';
      end if;        
    end if;
  end process;

  deser_flag <= i_deser_flag;
  
  
end architecture;