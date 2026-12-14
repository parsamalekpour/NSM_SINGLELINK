//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_reg.vhd,v $
// Project: National Semiconductor Corp. SDI Development Platform
//
// Copyright (c) 2007 Image Processing Techniques Ltd. www.imageproc.com.
//
// This file is owned and controlled by Image Processing Techniques Ltd. and
// must be used solely for design, simulation, implementation and creation of
// design files used in conjunction with National Semiconductor Corp. devices
// or technologies. Use in other designs is expressly prohibited and immediately
// terminates the license to use this file.
//
// This file is provided without any express or implied warranties, including,
// but not limited to, the implied warranties of merchantability and fitness
// for a particular purpose. It is not intended for use in life support
// appliances, devices, or systems. Use in such applications is expressly
// prohibited.
//
// Image Processing Techniques Ltd. and National Semiconductor Corp. make no
// guarantee or representation regarding the use of, or the results of the use
// of, the software and documentation in terms of correctness, accuracy,
// reliability, currentness, or otherwise; Reliance upon the results, software,
// or documentation is solely at the users own risk.
//
// $Revision: 1.1 $ $Date: 2008/11/03 15:02:45 $
//
// Description:
// Provides access to the firmware registers.
//
// ------------------------------------------------------------------------------
// $Id: ipt_reg.vhd,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_reg.vhd,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:17  justin.sibley
// Initial Checkin post divide
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------

module ipt_reg
(
  input wire i_rst,
  input wire i_clk,
  input wire [7:0] i_addr,
  input wire [15:0] i_wdata,
  input wire i_rnw,
  output reg [15:0] o_rdata,
  
  //status ports
  input wire [15:0] status_rx_vid,
  input wire [15:0] status_rx_vid_std,
  input wire [15:0] status_rx_vid_crc,
  input wire [15:0] status_rx_vid_edh1,
  input wire [15:0] status_rx_vid_edh2,
  input wire [15:0] status_rx_vid_edh_ap,
  input wire [15:0] status_rx_vid_edh_ff,
  input wire [15:0] status_audio_in,
  input wire [15:0] status_smpte352_in1,
  input wire [15:0] status_smpte352_in2,
  input wire [15:0] status_audio_out,
  input wire [15:0] status_clk,
  input wire [15:0] status_clk_cnt,
  input wire [15:0] status_rst,
  input wire [15:0] status_genlock,
  input wire [15:0] status_vformat_1,
  input wire [15:0] status_vformat_2,
  input wire [15:0] status_genformat,
  input wire [15:0] status_timing,

  //control ports
  output reg [15:0] control_rx_io,
  output reg [15:0] control_reset ,
  output reg [15:0] control_rx_vid_crc,
  output reg [15:0] control_dp,
  output reg [15:0] control_dp_format,
  output reg [15:0] control_dp_freq,
  output reg [15:0] control_clk,
  output reg [15:0] control_audio_in,
  output reg [15:0] control_audio_in_csr,
  output reg [15:0] control_audio_out,
  output reg [15:0] control_audio_out_incr1,
  output reg [15:0] control_audio_out_incr2,
  output reg [15:0] control_audio_out_csb1,
  output reg [15:0] control_audio_out_csb2,
  output reg [15:0] control_pattern,
  output reg [15:0] control_smpte352_out,
  output reg [15:0] control_pattern_update_1,
  output reg [15:0] control_pattern_update_2,
  output reg [15:0] control_pattern_update_addr,
  output reg [15:0] control_genlock
);
  
  `include "ipt_include.v"

  parameter G_ID_STRING = 16'H1234 ;
  

  //Write decode.  
  always @( posedge i_clk or posedge i_rst )
  begin
    //Reset defaults
    if ( i_rst )
    begin
      control_rx_io               <= 16'h0000;
      control_reset               <= 16'h0000;
      control_rx_vid_crc          <= 16'h0000;
      control_dp                  <= 16'h0000;
      control_dp_format           <= 16'h0000;    // Manual format override
      control_dp_freq             <= 16'h0000;
      control_clk                 <= 16'h0000;    // Use external clock
      control_audio_in            <= 16'h0000;
      control_audio_in_csr        <= 16'h0000;
      control_audio_out           <= 16'h0010;    // Group 0, Async, Frame count off
      control_audio_out_incr1     <= 16'h0408;    // Ch1 = 400Hz, Ch2 = 800Hz
      control_audio_out_incr2     <= 16'h0C10;    // Ch3 = 1200Hz, Ch4 = 1600Hz
      control_audio_out_csb1      <= 16'hF404;    // CSB = 48kHz async, 2-channel, 20/24-bit default
      control_audio_out_csb2      <= 16'h0081;
      control_pattern             <= 16'h0000;
      control_smpte352_out        <= 16'h0100;    // 10-bit data format
      control_pattern_update_1    <= 16'h0000;
      control_pattern_update_2    <= 16'h0000;
      control_pattern_update_addr <= 16'h0000;
      control_genlock             <= 16'h0000;
    end
    else
    begin
      if ( ~i_rnw )
      begin
        case ( i_addr )
          //`C_ADDR_RX_IO_CONTROL       : control_rx_io               <= i_wdata ;
          `C_ADDR_RESET_CONTROL         : control_reset               <= i_wdata ;
          `C_ADDR_RX_VID_CRC_CONTROL    : control_rx_vid_crc          <= i_wdata ;
          `C_ADDR_DP_CONTROL            : control_dp                  <= i_wdata ;
          `C_ADDR_DP_FORMAT_CONTROL     : control_dp_format           <= i_wdata ;
          `C_ADDR_DP_FREQ_CONTROL       : control_dp_freq             <= i_wdata ;
          `C_ADDR_CLK_CONTROL           : control_clk                 <= i_wdata ;
          `C_ADDR_AUDIO_IN_CTRL         : control_audio_in            <= i_wdata ;
          `C_ADDR_AUDIO_IN_CSR_CTRL     : control_audio_in_csr        <= i_wdata ;
          `C_ADDR_AUDIO_OUT_CTRL        : control_audio_out           <= i_wdata ;
          `C_ADDR_AUDIO_OUT_INCR1       : control_audio_out_incr1     <= i_wdata ;
          `C_ADDR_AUDIO_OUT_INCR2       : control_audio_out_incr2     <= i_wdata ;
          `C_ADDR_AUDIO_OUT_CSB1        : control_audio_out_csb1      <= i_wdata ;
          `C_ADDR_AUDIO_OUT_CSB2        : control_audio_out_csb2      <= i_wdata ;
          `C_ADDR_CTRL_PATTERN          : control_pattern             <= i_wdata ;
          `C_ADDR_CTRL_SMPTE352_OUT     : control_smpte352_out        <= i_wdata ;
          `C_ADDR_CTRL_PAT_UPDATE_1     : control_pattern_update_1    <= i_wdata ;
          `C_ADDR_CTRL_PAT_UPDATE_2     : control_pattern_update_2    <= i_wdata ;
          `C_ADDR_CTRL_PAT_UPDATE_ADDR  : control_pattern_update_addr <= i_wdata ;
          `C_ADDR_GENLOCK_CONTROL       : control_genlock             <= i_wdata ;
          default :
          begin
            //synthesis translate_off
            if ( i_addr != 8'h00 ) $display("Write to non writeable address!");
            //synthesis translate_on
          end
        endcase
      end
    end
  end
  
  //Read Mux
  always @ ( posedge i_clk )
  begin
    case (i_addr)
      //Fixed ID Code
      `C_ADDR_IPT_ID                : o_rdata <= G_ID_STRING;

      //RX VID        
      `C_ADDR_RX_VID_STATUS         : o_rdata <= status_rx_vid;
      `C_ADDR_RX_VID_STD            : o_rdata <= status_rx_vid_std;
      `C_ADDR_RX_VID_CRC_STATUS     : o_rdata <= status_rx_vid_crc;
      `C_ADDR_RX_VID_EDH_STATUS1    : o_rdata <= status_rx_vid_edh1;
      `C_ADDR_RX_VID_EDH_STATUS2    : o_rdata <= status_rx_vid_edh2;
      `C_ADDR_RX_VID_EDH_AP         : o_rdata <= status_rx_vid_edh_ap;
      `C_ADDR_RX_VID_EDH_FF         : o_rdata <= status_rx_vid_edh_ff;
      `C_ADDR_AUDIO_IN_STATUS       : o_rdata <= status_audio_in;
      `C_ADDR_STAT_SMPTE352_IN1     : o_rdata <= status_smpte352_in1;
      `C_ADDR_STAT_SMPTE352_IN2     : o_rdata <= status_smpte352_in2;
      `C_ADDR_CLK_CNT               : o_rdata <= status_clk_cnt;

      //Datapath
      `C_ADDR_STAT_AUDIO_OUT        : o_rdata <= status_audio_out;

      //Clocking
      `C_ADDR_CLK_STATUS            : o_rdata <= status_clk;
      //Reset
      `C_ADDR_RESET_STATUS          : o_rdata <= status_rst;

      //Timing
      `C_ADDR_GENLOCK_STATUS        : o_rdata <= status_genlock;
      `C_ADDR_VFORMAT1_STATUS       : o_rdata <= status_vformat_1;
      `C_ADDR_VFORMAT2_STATUS       : o_rdata <= status_vformat_2;
      `C_ADDR_GENFORMAT_STATUS      : o_rdata <= status_genformat;
      `C_ADDR_TIMING_STATUS         : o_rdata <= status_timing;

      //Control Readback
      `C_ADDR_RX_VID_CRC_CONTROL    : o_rdata <= control_rx_vid_crc;
      `C_ADDR_RESET_CONTROL         : o_rdata <= control_reset;
      `C_ADDR_DP_CONTROL            : o_rdata <= control_dp;
      `C_ADDR_DP_FORMAT_CONTROL     : o_rdata <= control_dp_format;
      `C_ADDR_DP_FREQ_CONTROL       : o_rdata <= control_dp_freq;
      `C_ADDR_CLK_CONTROL           : o_rdata <= control_clk;
      `C_ADDR_AUDIO_IN_CTRL         : o_rdata <= control_audio_in;
      `C_ADDR_AUDIO_IN_CSR_CTRL     : o_rdata <= control_audio_in_csr;
      `C_ADDR_AUDIO_OUT_CTRL        : o_rdata <= control_audio_out;
      `C_ADDR_AUDIO_OUT_INCR1       : o_rdata <= control_audio_out_incr1;
      `C_ADDR_AUDIO_OUT_INCR2       : o_rdata <= control_audio_out_incr2;
      `C_ADDR_AUDIO_OUT_CSB1        : o_rdata <= control_audio_out_csb1;
      `C_ADDR_AUDIO_OUT_CSB2        : o_rdata <= control_audio_out_csb2;
      `C_ADDR_CTRL_PATTERN          : o_rdata <= control_pattern;
      `C_ADDR_CTRL_SMPTE352_OUT     : o_rdata <= control_smpte352_out;
      `C_ADDR_CTRL_PAT_UPDATE_1     : o_rdata <= control_pattern_update_1;
      `C_ADDR_CTRL_PAT_UPDATE_2     : o_rdata <= control_pattern_update_2;
      `C_ADDR_CTRL_PAT_UPDATE_ADDR  : o_rdata <= control_pattern_update_addr;
      `C_ADDR_GENLOCK_CONTROL       : o_rdata <= control_genlock;
      // `C_ADDR_RX_IO_CONTROL      : o_rdata <= .control_rx_io;
      default                       : o_rdata <= 16'hDEAD;
    endcase
  end


endmodule
