-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_crc_ctrl.vhd,v $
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
-- Provides enhanced control of CRC checking functions.  Two modes of operation
-- are provided.  In standard mode the CRC check is enabled whenever video is 
-- detected.  Upon loss of signal the CRC error counter is reset to zero.  In 
-- holdover mode, the CRC error checking is disabled upon loss of video,
-- a timeout is used to disable the error count for approx 1ms after the signal
-- is regained.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_crc_ctrl.vhd,v 1.2 2008/11/28 18:32:41 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_crc_ctrl.vhd,v $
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
LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

--! CRC/EDH Check control module

--! This module provides the CRC/EDH holdover and reset signals.  Normally CRC/EDH counters are reset
--! on loss of input video.  This module can be configure in a 'holdover' mode whereby this reset can
--! only be performed when requested.
ENTITY ipt_crc_ctrl IS
PORT
(
  fix_clk                    : IN  STD_LOGIC ;                      --! Fixed rate clock for timeout
  vid_rst                    : IN  STD_LOGIC ;                      --! System master reset
  vid_clk                    : IN  STD_LOGIC ;                      --! SDI video input clock 74.25MHz
  vid_clk_en                 : IN  STD_LOGIC ;                      --! clock enable
  present                    : IN  STD_LOGIC ;                      --! Valid signal present
  lock                       : IN  STD_LOGIC ;                      --! Any signal present?
  crc_rst_req                : IN  STD_LOGIC ;                      --! Manual Override for CRC reset
  holdover_mode_sel          : IN  STD_LOGIC ;                      --! Select holdover mode behaviour.
  crc_cnt_rst                : OUT STD_LOGIC ;                      --! Reset CRC error counter
  crc_cnt_inhibit            : OUT STD_LOGIC                        --! Prevent CRC error counter from incrementing
) ;
END ipt_crc_ctrl ;

--! Architecture of ipt_crc_ctrl
ARCHITECTURE rtl OF ipt_crc_ctrl IS

  SIGNAL dly_count  :   std_logic_vector(15 downto 0);              --Count approx 1 ms for delay
  
BEGIN
  
  PROCESS (fix_clk) BEGIN
    IF (rising_edge(fix_clk)) THEN
      IF (present = '1') and (dly_count(15) = '0') then
        dly_count <= dly_count + 1;
      ELSE
        dly_count <= (Others => '0');
      END IF;
    END IF;
  END PROCESS;
  
  PROCESS (fix_clk) BEGIN
    IF (rising_edge(fix_clk)) THEN
      IF (holdover_mode_sel = '0') THEN
        --Basic Mode, reset on loss of video:
        crc_cnt_inhibit <= '0';   
        crc_cnt_rst <= (not present) or crc_rst_req;  
      ELSE
        --Holdover mode.  Set inhibit on loss of video, and clear on timeout after video present
        IF (lock = '0') THEN
          crc_cnt_inhibit <= '1';
          crc_cnt_rst <= '0';
        ELSIF (dly_count(15) = '1') THEN
          crc_cnt_inhibit <= '0';
          crc_cnt_rst <= crc_rst_req;   --Only reset on request when not inhibit        
        ELSE
          crc_cnt_rst <= '0';          
        END IF;
      END IF;
    END IF;
  END PROCESS;

END ARCHITECTURE;
        
    
        
  