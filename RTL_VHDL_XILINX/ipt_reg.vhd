-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_reg.vhd,v $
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
-- $Revision: 1.4 $ $Date: 2009/10/09 16:09:23 $
--
-- Description:
-- Provides access to the firmware registers.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_reg.vhd,v 1.4 2009/10/09 16:09:23 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_reg.vhd,v $
-- Revision 1.4  2009/10/09 16:09:23  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/11/20 18:00:35  justin.sibley
-- *** empty log message ***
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

--! Use Project Defines
library work;
use work.ipt_include.ALL;

--! Register interface for video firmware.

--! This module contains the main register interface for the video firmware.  Registers
--! can either be status (read only) or control (read/write).  Each is 16 bits long, and
--! addressed by an 8 bit number.  Addresses are defined in the ipt_include module, as
--! are the control and status busses.
entity ipt_reg is
  GENERIC
  (
    G_ID_STRING   : STD_LOGIC_VECTOR:= x"1234"              --! Fixed ID string in reg 00
  );              
  PORT            
  (               
    i_rst         : in  std_logic;                          --! Reset
    i_clk         : in  std_logic;                          --! Clock
    i_addr        : in  std_logic_vector(5 downto 0);       --! Address
    i_wdata       : in  std_logic_vector(15 downto 0);      --! Write data
    i_rnw         : in  std_logic;                          --! Read-not-write  (!WE)
    o_rdata       : out std_logic_vector(15 downto 0);      --! Read data
                  
    ipt_status    : in  IPT_REG_STATUS_TYPE;                --! Status output bus
    ipt_control   : out IPT_REG_CONTROL_TYPE                --! Control output bus
  );
END ENTITY;

--! Architecture of ipt_reg
ARCHITECTURE RTL OF ipt_reg IS
  
  SIGNAL i_ipt_control                    :   IPT_REG_CONTROL_TYPE;
 
BEGIN
 
  ipt_control <= i_ipt_control;
  
  --Write decode.  
  PROCESS (i_clk, i_rst)
  BEGIN
    --Reset defaults
    IF (i_rst = '1') then
      i_ipt_control.control_rx_io               <= (OTHERS => '0');
      i_ipt_control.control_reset               <= (OTHERS => '0');
      i_ipt_control.control_rx_vid_crc          <= (OTHERS => '0');
      i_ipt_control.control_dp                  <= (OTHERS => '0');
      i_ipt_control.control_dp_format           <= X"0000";            -- Manual format override
      i_ipt_control.control_dp_freq             <= (OTHERS => '0');
      i_ipt_control.control_clk                 <= X"0000";            -- Use external clock
      i_ipt_control.control_audio_in            <= (OTHERS => '0');
      i_ipt_control.control_audio_in_csr        <= (OTHERS => '0');      
      i_ipt_control.control_audio_out           <= X"0010";            -- Group 0, Async, Frame count off
      i_ipt_control.control_audio_out_incr1     <= X"0408";            -- Ch1 = 400Hz, Ch2 = 800Hz
      i_ipt_control.control_audio_out_incr2     <= X"0C10";            -- Ch3 = 1200Hz, Ch4 = 1600Hz
      i_ipt_control.control_audio_out_csb1      <= X"F404";            -- CSB = 48kHz async, 2-channel, 24/20 bit default
      i_ipt_control.control_audio_out_csb2      <= X"0081";
      i_ipt_control.control_pattern             <= (OTHERS => '0');  
      i_ipt_control.control_smpte352_out        <= X"0100";            -- 10-bit data format
      i_ipt_control.control_pattern_update_1    <= (OTHERS => '0');
      i_ipt_control.control_pattern_update_2    <= (OTHERS => '0');
      i_ipt_control.control_pattern_update_addr <= (OTHERS => '0');
      i_ipt_control.control_genlock             <= (OTHERS => '0');
    ELSIF (rising_edge(i_clk)) THEN
      IF (i_rnw = '0') THEN
        CASE CONV_INTEGER(i_addr) IS
--        WHEN C_ADDR_RX_IO_CONTROL         => i_ipt_control.control_rx_io                <= i_wdata;
          WHEN C_ADDR_RESET_CONTROL         => i_ipt_control.control_reset                <= i_wdata;
          WHEN C_ADDR_RX_VID_CRC_CONTROL    => i_ipt_control.control_rx_vid_crc           <= i_wdata;
          WHEN C_ADDR_DP_CONTROL            => i_ipt_control.control_dp                   <= i_wdata;
          WHEN C_ADDR_DP_FORMAT_CONTROL     => i_ipt_control.control_dp_format            <= i_wdata;
          WHEN C_ADDR_DP_FREQ_CONTROL       => i_ipt_control.control_dp_freq              <= i_wdata;
          WHEN C_ADDR_CLK_CONTROL           => i_ipt_control.control_clk                  <= i_wdata;
          WHEN C_ADDR_AUDIO_IN_CTRL         => i_ipt_control.control_audio_in             <= i_wdata;
          WHEN C_ADDR_AUDIO_IN_CSR_CTRL     => i_ipt_control.control_audio_in_csr         <= i_wdata;          
          WHEN C_ADDR_AUDIO_OUT_CTRL        => i_ipt_control.control_audio_out            <= i_wdata;
          WHEN C_ADDR_AUDIO_OUT_INCR1       => i_ipt_control.control_audio_out_incr1      <= i_wdata;
          WHEN C_ADDR_AUDIO_OUT_INCR2       => i_ipt_control.control_audio_out_incr2      <= i_wdata;
          WHEN C_ADDR_AUDIO_OUT_CSB1        => i_ipt_control.control_audio_out_csb1       <= i_wdata;
          WHEN C_ADDR_AUDIO_OUT_CSB2        => i_ipt_control.control_audio_out_csb2       <= i_wdata;
          WHEN C_ADDR_CTRL_PATTERN          => i_ipt_control.control_pattern              <= i_wdata;
          WHEN C_ADDR_CTRL_SMPTE352_OUT     => i_ipt_control.control_smpte352_out         <= i_wdata;
          WHEN C_ADDR_CTRL_PAT_UPDATE_1     => i_ipt_control.control_pattern_update_1     <= i_wdata;            
          WHEN C_ADDR_CTRL_PAT_UPDATE_2     => i_ipt_control.control_pattern_update_2     <= i_wdata;            
          WHEN C_ADDR_CTRL_PAT_UPDATE_ADDR  => i_ipt_control.control_pattern_update_addr  <= i_wdata;            
          WHEN C_ADDR_GENLOCK_CONTROL       => i_ipt_control.control_genlock              <= i_wdata;
          WHEN OTHERS =>
            --synthesis translate_off
            ASSERT i_addr /= x"00"
            REPORT "Write to non writeable address!"
            SEVERITY warning;
            --synthesis translate_on
        END CASE;
      END IF;
    END IF;
  END PROCESS;
  

  --Read Mux
  process (i_clk)
  begin
    if (rising_edge(i_clk)) then
      case CONV_INTEGER(i_addr) is
        --Fixed ID Code
        WHEN C_ADDR_IPT_ID                  => o_rdata <= G_ID_STRING;

        --RX VID        
        WHEN C_ADDR_RX_VID_STATUS           => o_rdata <= ipt_status.ipt_status_rx_vid.status_rx_vid;
        WHEN C_ADDR_RX_VID_STD              => o_rdata <= ipt_status.ipt_status_rx_vid.status_rx_vid_std;
        WHEN C_ADDR_RX_VID_CRC_STATUS       => o_rdata <= ipt_status.ipt_status_rx_vid.status_rx_vid_crc;
        WHEN C_ADDR_RX_VID_EDH_STATUS1      => o_rdata <= ipt_status.ipt_status_rx_vid.status_rx_vid_edh1;
        WHEN C_ADDR_RX_VID_EDH_STATUS2      => o_rdata <= ipt_status.ipt_status_rx_vid.status_rx_vid_edh2;
        WHEN C_ADDR_RX_VID_EDH_AP           => o_rdata <= ipt_status.ipt_status_rx_vid.status_rx_vid_edh_ap;
        WHEN C_ADDR_RX_VID_EDH_FF           => o_rdata <= ipt_status.ipt_status_rx_vid.status_rx_vid_edh_ff;        
        WHEN C_ADDR_AUDIO_IN_STATUS         => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in;
        WHEN C_ADDR_STAT_SMPTE352_IN1       => o_rdata <= ipt_status.ipt_status_rx_vid.status_smpte352_in1;
        WHEN C_ADDR_STAT_SMPTE352_IN2       => o_rdata <= ipt_status.ipt_status_rx_vid.status_smpte352_in2;
        WHEN C_ADDR_CLK_CNT                 => o_rdata <= ipt_status.ipt_status_rx_vid.status_clk_cnt;
        
        --Audio Input status
--      WHEN C_ADDR_AUDIO_IN_STATUS_0       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(0);
--      WHEN C_ADDR_AUDIO_IN_STATUS_1       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(1);
--      WHEN C_ADDR_AUDIO_IN_STATUS_2       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(2);
--      WHEN C_ADDR_AUDIO_IN_STATUS_3       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(3);
--      WHEN C_ADDR_AUDIO_IN_STATUS_4       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(4);
--      WHEN C_ADDR_AUDIO_IN_STATUS_5       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(5);
--      WHEN C_ADDR_AUDIO_IN_STATUS_6       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(6);
--      WHEN C_ADDR_AUDIO_IN_STATUS_7       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(7);
--      WHEN C_ADDR_AUDIO_IN_STATUS_8       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(8);
--      WHEN C_ADDR_AUDIO_IN_STATUS_9       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(9);
--      WHEN C_ADDR_AUDIO_IN_STATUS_A       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(10);
--      WHEN C_ADDR_AUDIO_IN_STATUS_B       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(11);
--      WHEN C_ADDR_AUDIO_IN_STATUS_C       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(12);
--      WHEN C_ADDR_AUDIO_IN_STATUS_D       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(13);
--      WHEN C_ADDR_AUDIO_IN_STATUS_E       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(14);
--      WHEN C_ADDR_AUDIO_IN_STATUS_F       => o_rdata <= ipt_status.ipt_status_rx_vid.status_audio_in(15);
        
        --Datapath
        WHEN C_ADDR_STAT_AUDIO_OUT          => o_rdata <= ipt_status.ipt_status_datapath.status_audio_out;
        
        --Clocking
        WHEN C_ADDR_CLK_STATUS              => o_rdata <= ipt_status.ipt_status_clock.status_clk;
        --Reset
        WHEN C_ADDR_RESET_STATUS            => o_rdata <= ipt_status.ipt_status_reset.status_rst;
        
        --Timing
        WHEN C_ADDR_GENLOCK_STATUS          => o_rdata <= ipt_status.ipt_status_timing.status_genlock;
        WHEN C_ADDR_VFORMAT1_STATUS         => o_rdata <= ipt_status.ipt_status_timing.status_vformat_1; 
        WHEN C_ADDR_VFORMAT2_STATUS         => o_rdata <= ipt_status.ipt_status_timing.status_vformat_2;         
        WHEN C_ADDR_GENFORMAT_STATUS        => o_rdata <= ipt_status.ipt_status_timing.status_genformat;
        WHEN C_ADDR_TIMING_STATUS           => o_rdata <= ipt_status.ipt_status_timing.status_timing;

        --Control Readback
        WHEN C_ADDR_RX_VID_CRC_CONTROL      => o_rdata <= i_ipt_control.control_rx_vid_crc;
        WHEN C_ADDR_RESET_CONTROL           => o_rdata <= i_ipt_control.control_reset;
        WHEN C_ADDR_DP_CONTROL              => o_rdata <= i_ipt_control.control_dp;
        WHEN C_ADDR_DP_FORMAT_CONTROL       => o_rdata <= i_ipt_control.control_dp_format;
        WHEN C_ADDR_DP_FREQ_CONTROL         => o_rdata <= i_ipt_control.control_dp_freq;
        WHEN C_ADDR_CLK_CONTROL             => o_rdata <= i_ipt_control.control_clk;
        WHEN C_ADDR_AUDIO_IN_CTRL           => o_rdata <= i_ipt_control.control_audio_in;
        WHEN C_ADDR_AUDIO_IN_CSR_CTRL       => o_rdata <= i_ipt_control.control_audio_in_csr;
        WHEN C_ADDR_AUDIO_OUT_CTRL          => o_rdata <= i_ipt_control.control_audio_out;
        WHEN C_ADDR_AUDIO_OUT_INCR1         => o_rdata <= i_ipt_control.control_audio_out_incr1;
        WHEN C_ADDR_AUDIO_OUT_INCR2         => o_rdata <= i_ipt_control.control_audio_out_incr2;
        WHEN C_ADDR_AUDIO_OUT_CSB1          => o_rdata <= i_ipt_control.control_audio_out_csb1;
        WHEN C_ADDR_AUDIO_OUT_CSB2          => o_rdata <= i_ipt_control.control_audio_out_csb2;
        WHEN C_ADDR_CTRL_PATTERN            => o_rdata <= i_ipt_control.control_pattern;
        WHEN C_ADDR_CTRL_SMPTE352_OUT       => o_rdata <= i_ipt_control.control_smpte352_out;
        WHEN C_ADDR_CTRL_PAT_UPDATE_1       => o_rdata <= i_ipt_control.control_pattern_update_1;
        WHEN C_ADDR_CTRL_PAT_UPDATE_2       => o_rdata <= i_ipt_control.control_pattern_update_2;
        WHEN C_ADDR_CTRL_PAT_UPDATE_ADDR    => o_rdata <= i_ipt_control.control_pattern_update_addr;
        WHEN C_ADDR_GENLOCK_CONTROL         => o_rdata <= i_ipt_control.control_genlock;        
--      WHEN C_ADDR_RX_IO_CONTROL           => o_rdata <= i_ipt_control.control_rx_io;
        
        WHEN OTHERS                         => o_rdata <= x"DEAD";      
      end case;
    end if;
  end process;


END ARCHITECTURE;
