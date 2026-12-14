//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_genlock_if_v2.vhd,v $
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
// $Revision: 1.2 $ $Date: 2008/11/14 17:32:17 $
//
// Description:
// Genlock Interface - This module interprets the signals from the LMH1981 and 
// LMH1982 Devices.  It determines the format of an analogue sync input by
// counting the time taken for several thousand lines of video, as well as
// other information in order to determine the format of the reference input.
// It also scans for a VFormat code from the LMH1981 and any matching codes are
// presented to the register map.  This module outputs format, frequency and
// timing information that can be used to genlock the video timing generator.
//
// ------------------------------------------------------------------------------
// $Id: ipt_genlock_if_v2.vhd,v 1.2 2008/11/14 17:32:17 justin.sibley Exp $
// $Name: $
// $Log: ipt_genlock_if_v2.vhd,v $
// Revision 1.2  2008/11/14 17:32:17  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/10/29 17:38:05  justin.sibley
// Update for Testing Release
//
// Revision 1.2  2008/09/12 16:15:46  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/08/15 14:41:17  justin.sibley
// Initial Checkin post divide
//
// Revision 1.5  2008/08/11 13:42:32  justin.sibley
// - Fixed timing for all formats
// - Genlock operation correct
// - Altera PLLs lock correctly
// - Xilinx now meets timing
// - Pulse bar broken
//
// Revision 1.4  2008/08/07 19:27:16  justin.sibley
// Fixed lots of stuff:
//  - Genlock now functions correctly
//  - Create RAM modules for audio and missing testpattern, these should now work
//  - Cleaned up lots of video timing issues
//  - Fixed some timing problems with Xilinx Code
//  - Tidied up datapath / cleaned up video timing and delays
//  - Added TRS and Pattern timing flags
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-----------------------------------------------------------------------------
module ipt_genlock_if
(
  input wire fix_clk,
  input wire fix_rst,

  input wire pll_clk,
  input wire pll_clk_en,

  //From LMH1982
  input wire tof,
  input wire genlock_no_lock,
  input wire genlock_no_ref,

  //From LMH1981
  input wire hsync,
  input wire vsync,
  input wire oddeven,
  input wire vformat,

  //Output
  output wire [15:0] status_genlock,
  output wire [15:0] status_vformat_1,
  output wire [15:0] status_vformat_2,

  output wire [2:0] genlock_fvh,
  output wire [3:0] format_genlock,
  output wire [2:0] freq_genlock,
  output wire genlock_present
);

  parameter G_FIX_FREQ = 25175.0;

  `include "..\ipt_include.v"

  //local parameters
  parameter FRAME_TIM_60        = 16'h199B;
  parameter FRAME_TIM_59        = 16'h19A2;
  parameter FRAME_TIM_50        = 16'h1EBB;
  parameter FRAME_TIM_30        = 16'h3337;
  parameter FRAME_TIM_29        = 16'h3345;
  parameter FRAME_TIM_25        = 16'h3D76;
  parameter FRAME_TIM_24        = 16'h4005;
  parameter FRAME_TIM_23        = 16'h4016;

  parameter C_FORMAT_TYP_576I   = 3'b001;
  parameter C_FORMAT_TYP_480I   = 3'b010;
  parameter C_FORMAT_TYP_576P   = 3'b011;
  parameter C_FORMAT_TYP_480P   = 3'b100;
  parameter C_FORMAT_TYP_720P   = 3'b101;
  parameter C_FORMAT_TYP_1080I  = 3'b110;
  parameter C_FORMAT_TYP_1080P  = 3'b111;
  parameter C_FORMAT_TYP_UNK    = 3'b000;

  parameter C_FRAME_60          = 3'b111;
  parameter C_FRAME_59          = 3'b110;
  parameter C_FRAME_50          = 3'b101;
  parameter C_FRAME_30          = 3'b100;
  parameter C_FRAME_29          = 3'b011;
  parameter C_FRAME_25          = 3'b010;
  parameter C_FRAME_24          = 3'b001;
  parameter C_FRAME_23          = 3'b000;

  wire [3:0] tof_dly;
  wire [3:0] ftof_dly;

  reg tof_toggle;
  reg genlock_fvh_tmp;

  reg [2:0] p_tof;
  reg [1:0] vsync_dly;
  reg [1:0] hsync_dly;
  reg [3:0] hsync_cnt;
  wire [3:0] h_cnt;
  reg [10:0] vformat_sr;
  reg [10:0] vformat_latch;

  reg [2:0] format_typ;
  wire [2:0] format_typ_decode;

  reg [3:0] i_format_genlock;
  reg [2:0] i_freq_genlock;

  reg [15:0] frame_tim_sto;
  reg [2:0] frame_typ;
  reg [24:0] frame_cnt;
  reg [3:0] cnt_frames;
  reg [1:0] oddeven_last;
  wire prog_video;


  always @( posedge pll_clk )
  begin
    if ( pll_clk_en )
    begin
      p_tof <= { p_tof[1:0], tof };
      
      if ( p_tof[2] && ~p_tof[1] )
        genlock_fvh_tmp <= 1'b1;
      else
        genlock_fvh_tmp <= 1'b0;

      if ( ~p_tof[1] )
        tof_toggle <= ~tof_toggle;
    end
  end

  assign genlock_fvh = {1'b0, genlock_fvh_tmp, 1'b0 };

  always @( posedge fix_clk )
  begin
    hsync_dly <= { hsync_dly[0], hsync };

    if ( hsync_dly[1] && ~hsync_dly[0] )
      hsync_cnt <= 4'h0 ;
    else if ( hsync_cnt != 4'hF )
      hsync_cnt <= hsync_cnt + 1 ;

    if ( hsync_cnt == 4'hE )
      vsync_dly[0] <= vsync ;

    vsync_dly[1] <= vsync_dly[0] ;

    if ( vsync_dly[1] && ~vsync_dly[0] )
      oddeven_last <= { oddeven_last[0], oddeven } ;
  end

  always @( posedge fix_clk )
  begin
    if ( hsync_dly[1] && ~hsync_dly[0] )
    begin
      vformat_sr <= { vformat_sr[9:0], vformat } ;
      if ( hsync_cnt == 4'hD )
        vformat_latch <= vformat_sr;
    end
  end

  always @( posedge fix_clk )
  begin
    case ( vformat_sr )
      11'b00100110110 : format_typ <= C_FORMAT_TYP_576I;  //PAL  / 576 I
      11'b00100110101 : format_typ <= C_FORMAT_TYP_576I;  //PAL  / 576 I        
      11'b00100000100 : format_typ <= C_FORMAT_TYP_480I;  //NTSC / 480 I
      11'b00100000011 : format_typ <= C_FORMAT_TYP_480I;  //NTSC / 480 I 
      11'b01000001010 : format_typ <= C_FORMAT_TYP_480P;  //480P
      11'b01001101110 : format_typ <= C_FORMAT_TYP_576P;  //576P
      11'b01011101011 : format_typ <= C_FORMAT_TYP_720P;  //720P
      11'b01000110000 : format_typ <= C_FORMAT_TYP_1080I; //1080I  560
      11'b01000101111 : format_typ <= C_FORMAT_TYP_1080I; //1080I  559
      11'b10001100010 : format_typ <= C_FORMAT_TYP_1080P; //1080P
      default : ;
    endcase
  end

  always @( posedge fix_clk )
  begin
    if ( vsync_dly[1] && ~vsync_dly[0] )
      cnt_frames <= cnt_frames + 1 ;
    else if ( cnt_frames[3] )
    begin
      cnt_frames <= 4'b0000 ;
      if ( ~prog_video )        // Double time in interlaced modes to get a frame rate.
        frame_tim_sto <= frame_cnt[23:8];
      else
        frame_tim_sto <= frame_cnt[24:9];

      frame_cnt <= 25'h0000000 ;
    end
    else
      frame_cnt <= frame_cnt + 1;
  end

  always @( posedge fix_clk )
  begin
    case ( frame_tim_sto[15:4] )
      FRAME_TIM_60[15:4] : frame_typ <= C_FRAME_60;
      FRAME_TIM_59[15:4] : frame_typ <= C_FRAME_59;
      FRAME_TIM_50[15:4] : frame_typ <= C_FRAME_50;
      FRAME_TIM_30[15:4] : frame_typ <= C_FRAME_30;
      FRAME_TIM_29[15:4] : frame_typ <= C_FRAME_29;
      FRAME_TIM_25[15:4] : frame_typ <= C_FRAME_25;
      FRAME_TIM_24[15:4] : frame_typ <= C_FRAME_24;
      FRAME_TIM_23[15:4] : frame_typ <= C_FRAME_23;
      default : ;
    endcase
  end

  assign prog_video = ( oddeven_last[1] != oddeven_last[0] ) ? 1'b0 : 1'b1;  //Oddeven should toggle each field for interlace

  always @( posedge fix_clk )
  begin
    if ( format_typ == C_FORMAT_TYP_1080P )
    begin
      if ( frame_typ == C_FRAME_60 )
      begin
        i_format_genlock <= `P1080_60;
        i_freq_genlock <= `CLK_148_50;
      end
      else if ( frame_typ == C_FRAME_59 )
      begin
        i_format_genlock <= `P1080_60;
        i_freq_genlock <= `CLK_148_35;
      end
      else if ( frame_typ == C_FRAME_50 )
      begin
        i_format_genlock <= `P1080_50;
        i_freq_genlock <= `CLK_148_50;
      end
      else if ( frame_typ == C_FRAME_30 )
      begin
        i_format_genlock <= `P1080_30;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_29 )
      begin
        i_format_genlock <= `P1080_30;
        i_freq_genlock <= `CLK_74_176;
      end
      else if ( frame_typ == C_FRAME_25 )
      begin
        i_format_genlock <= `P1080_25;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_24 )
      begin
        i_format_genlock <= `P1080_24;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_23 )
      begin
        i_format_genlock <= `P1080_24;
        i_freq_genlock <= `CLK_74_176;
      end
      else
        i_format_genlock <= `UNKNOWN_VIDEO;
    end
    else if ( format_typ == C_FORMAT_TYP_1080I )
    begin
      if ( frame_typ == C_FRAME_30 )
      begin
        i_format_genlock <= `I1080_60;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_29 )
      begin
        i_format_genlock <= `I1080_60;
        i_freq_genlock <= `CLK_74_176;
      end
      else if ( frame_typ == C_FRAME_25 )
      begin
        i_format_genlock <= `I1080_50;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_24 )
      begin
        i_format_genlock <= `S1080_24;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_23 )
      begin
        i_format_genlock <= `S1080_24;
        i_freq_genlock <= `CLK_74_176;
      end
      else
        i_format_genlock <= `UNKNOWN_VIDEO;
    end
    else if ( format_typ == C_FORMAT_TYP_720P )
    begin
      if ( frame_typ == C_FRAME_60 )
      begin
        i_format_genlock <= `P720_60;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_59 )
      begin
        i_format_genlock <= `P720_60;
        i_freq_genlock <= `CLK_74_176;
      end
      else if ( frame_typ == C_FRAME_50 )
      begin
        i_format_genlock <= `P720_50;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_30 )
      begin
        i_format_genlock <= `P720_30;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_29 )
      begin
        i_format_genlock <= `P720_30;
        i_freq_genlock <= `CLK_74_176;
      end
      else if ( frame_typ == C_FRAME_25 )
      begin
        i_format_genlock <= `P720_25;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_24 )
      begin
        i_format_genlock <= `P720_24;
        i_freq_genlock <= `CLK_74_250;
      end
      else if ( frame_typ == C_FRAME_23 )
      begin
        i_format_genlock <= `P720_24;
        i_freq_genlock <= `CLK_74_176;
      end
      else
        i_format_genlock <= `UNKNOWN_VIDEO;
    end
    else if ( format_typ == C_FORMAT_TYP_480I )
    begin
      i_format_genlock <= `I486_60;
      i_freq_genlock <= `CLK_13_500;
    end
    else if ( format_typ == C_FORMAT_TYP_576I )
    begin
      i_format_genlock <= `I576_50;
      i_freq_genlock <= `CLK_13_500;
    end
    else
    begin
      i_format_genlock <= `UNKNOWN_VIDEO;
      i_freq_genlock <= `CLK_13_500;
    end
  end

  assign status_genlock   = { prog_video, 1'b0, oddeven_last, tof_toggle, 1'b0, genlock_no_lock, genlock_no_ref, 1'b0, i_freq_genlock, i_format_genlock };
  assign status_vformat_1 = { 1'b0, format_typ, 1'b0, frame_typ, 8'h00 };
  assign status_vformat_2 = frame_tim_sto ;
  assign format_genlock   = i_format_genlock ;
  assign freq_genlock     = i_freq_genlock ;


endmodule
