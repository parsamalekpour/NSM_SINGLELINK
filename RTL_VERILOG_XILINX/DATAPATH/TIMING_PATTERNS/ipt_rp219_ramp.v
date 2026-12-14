//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_rp219_ramp.v,v $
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
// Generate the ramp portion of the RP219 Patterns
// ------------------------------------------------------------------------------
// $Id: ipt_rp219_ramp.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_rp219_ramp.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.4  2008/08/14 08:25:04  justin.sibley
// - Updated software to provide buttons and switches interface
// - Fixed 3G Standard detection
//
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_rp219_ramp
(
  vid_clk,
  vid_clk_en,
  vid_rst,
  out_en,
  format,
  fvh,
  vid_data
);

  `include "..\..\ipt_include.v"

  //local parameters
  parameter C_START_720   = 12'h0A8;
  parameter C_START_1280  = 12'h12E;
  parameter C_START_1920  = 12'h1C2;

  parameter C_END_720     = 12'h252;
  parameter C_END_1280    = 12'h41E;
  parameter C_END_1920    = 12'h62A;

  parameter C_INC_720     = 10'h20F;  // b1000001111;
  parameter C_INC_1280    = 10'h129;  // b0100101001;
  parameter C_INC_1920    = 10'h0C6;  // b0011000110;

  input vid_clk;
  input vid_clk_en;
  input vid_rst;
  output out_en;
  wire out_en;
  input [3:0] format;
  input [2:0] fvh;
  output [19:0] vid_data;
  wire [19:0] vid_data;

  reg [17:0] rampcnt;
  reg [9:0] rampinc;
  reg fvh0_dly;
  reg [11:0] h_cnt;
  reg i_out_en;


  always @( format )
  begin
    case (format)
      `I576_50  : rampinc = C_INC_720;
      `I486_60  : rampinc = C_INC_720;
      `P720_24  : rampinc = C_INC_1280;
      `P720_25  : rampinc = C_INC_1280;
      `P720_30  : rampinc = C_INC_1280;
      `P720_50  : rampinc = C_INC_1280;
      `P720_60  : rampinc = C_INC_1280;
      `S1080_24 : rampinc = C_INC_1920;
      `I1080_50 : rampinc = C_INC_1920;
      `I1080_60 : rampinc = C_INC_1920;
      `P1080_24 : rampinc = C_INC_1920;
      `P1080_25 : rampinc = C_INC_1920;
      `P1080_30 : rampinc = C_INC_1920;
      `P1080_50 : rampinc = C_INC_1920;
      `P1080_60 : rampinc = C_INC_1920;
      default   : rampinc = C_INC_1920;
    endcase
  end

  always @( posedge vid_clk )
  begin
    if ( vid_clk_en )
    begin
      case (format)
        `I576_50  : if (h_cnt == C_START_720)  i_out_en <= 1'b1; else if (h_cnt == C_END_720)  i_out_en <= 1'b0;
        `I486_60  : if (h_cnt == C_START_720)  i_out_en <= 1'b1; else if (h_cnt == C_END_720)  i_out_en <= 1'b0;
        `P720_24  : if (h_cnt == C_START_1280) i_out_en <= 1'b1; else if (h_cnt == C_END_1280) i_out_en <= 1'b0;
        `P720_25  : if (h_cnt == C_START_1280) i_out_en <= 1'b1; else if (h_cnt == C_END_1280) i_out_en <= 1'b0;
        `P720_30  : if (h_cnt == C_START_1280) i_out_en <= 1'b1; else if (h_cnt == C_END_1280) i_out_en <= 1'b0;
        `P720_50  : if (h_cnt == C_START_1280) i_out_en <= 1'b1; else if (h_cnt == C_END_1280) i_out_en <= 1'b0;
        `P720_60  : if (h_cnt == C_START_1280) i_out_en <= 1'b1; else if (h_cnt == C_END_1280) i_out_en <= 1'b0;
        `S1080_24 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        `I1080_50 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        `I1080_60 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        `P1080_24 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        `P1080_25 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        `P1080_30 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        `P1080_50 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        `P1080_60 : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
        default   : if (h_cnt == C_START_1920) i_out_en <= 1'b1; else if (h_cnt == C_END_1920) i_out_en <= 1'b0;
      endcase
    end
  end


  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      fvh0_dly <= fvh[0];
      if ( fvh[0] )
        h_cnt <= 12'h000;
      else
        h_cnt <= h_cnt + 1;

      if (i_out_en)
        rampcnt <= rampcnt + rampinc;
      else
        rampcnt <= 18'b000100001100000000;
    end
  end

  assign vid_data = {rampcnt[17:8] , 10'b1000000000};

//out_en <= '1' when rampcnt /= "000000000000000000" else '0';  --Enable ramp output
  assign out_en = i_out_en;

endmodule
