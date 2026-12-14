//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_smpte75.v,v $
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
// $Revision: 1.2 $ $Date: 2008/11/21 15:53:34 $
//
// Description:
// Generate SMPTE 75% Colour Bars: Generates the 75% bars, chroma bars and IQ/pluge
// pattern.
// ------------------------------------------------------------------------------
// $Id: ipt_smpte75.v,v 1.2 2008/11/21 15:53:34 justin.sibley Exp $
// $Name: $
// $Log: ipt_smpte75.v,v $
// Revision 1.2  2008/11/21 15:53:34  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.4  2008/08/07 19:27:15  justin.sibley
// Fixed lots of stuff:
//  - Genlock now functions correctly
//  - Create RAM modules for audio and missing testpattern, these should now work
//  - Cleaned up lots of video timing issues
//  - Fixed some timing problems with Xilinx Code
//  - Tidied up datapath / cleaned up video timing and delays
//  - Added TRS and Pattern timing flags
//
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------

module ipt_smpte75
(
  input wire vid_clk,
  input wire vid_clk_en,
  input wire vid_rst,

  input wire [3:0] format,
  input wire [1:0] patsel,
  input wire [2:0] fvh,
  input wire pat_tim,
  input wire [19:0] vid_tim_data,
  input wire [10:0] line,

  output reg [19:0] vid_data
);

  `include "..\..\ipt_include.v"

  reg [5:0] rom_len;
  reg [9:0] rom_cb;
  reg [9:0] rom_cr;
  reg [9:0] rom_y;

  reg [5:0] rom_len_dly;
  reg [9:0] rom_cb_dly;
  reg [9:0] rom_cr_dly;
  reg [9:0] rom_y_dly;

  wire [5:0] vid_len;
  wire [9:0] vid_cb;
  wire [9:0] vid_cr;
  wire [9:0] vid_y;

  reg [5:0] len_count;

  reg [8:0] read_addr;
  wire [8:0] read_addr_nxt;
  reg [35:0] read_data;

  wire [35:0] read_data_1;
  wire [35:0] read_data_2;
  wire [35:0] read_data_3;

  reg unv;

  reg update;
  wire update_d1;

  reg [2:0] line_patsel;
  reg [2:0] line_patsel1;
  reg [2:0] line_patsel2;
  reg [2:0] line_patsel3;
  reg [2:0] line_patsel4;
  reg [2:0] line_patsel5;

  reg [4:0] format_typ;
  reg [10:0] i_line;

  wire fvh_d1;

  reg h_dly;
  wire rom_len_zero;
  wire len_count_zero;
  reg tim_wait;


  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      if ( pat_tim )
        unv <= 1'b1;
      else
        unv <= ~unv;

      h_dly <= fvh[0];

      if ( fvh[0] && ~h_dly )
        tim_wait <= 1'b1;
      else if ( pat_tim )
        tim_wait <= 1'b0;
    end
  end


  assign rom_len_zero   = ( rom_len   == 6'b000000 ) ? 1'b1 : 1'b0 ;
  assign len_count_zero = ( len_count == 6'b000000 ) ? 1'b1 : 1'b0 ;

  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      if ( tim_wait && ~pat_tim )
      begin
        len_count      <= 6'b000000;
        rom_len        <= 6'b000000;
        rom_len_dly    <= 6'b000000;
        update         <= 1'b1;
        //Reset addresses here.
        if ( format_typ == 5'b00001 || format_typ == 5'b00010 )
          read_addr <= 9'b000000000;
        else if ( format_typ == 5'b00100 )
          read_addr <= 9'b010000000;
        else
          read_addr <= 9'b100000000;
      end
      else
      begin
        if ( ( rom_len_zero && len_count_zero ) || ( len_count == rom_len_dly && ~len_count_zero ) )
        begin
          read_addr <= read_addr + 1;
          len_count <= 6'b000000;
          update    <= 1'b1;
        end
        else
        begin
          len_count <= len_count + 1;
          update    <= 1'b0;
        end

        if ( update )
        begin
          rom_len_dly <= rom_len;
          rom_len     <= read_data[35:30];
          rom_cr      <= read_data[29:20];
          rom_cb      <= read_data[19:10];
          rom_y       <= read_data[9:0];
          rom_cb_dly  <= rom_cb;
          rom_cr_dly  <= rom_cr;
          rom_y_dly   <= rom_y;
        end
      end
    end
  end

  assign vid_y  = rom_y_dly;
  assign vid_cr = rom_cr_dly;
  assign vid_cb = rom_cb_dly;

  //these registers should be merged with the RAMB36 block
  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      if ( unv )
        vid_data <= { vid_y, vid_cb };
      else
        vid_data <= { vid_y, vid_cr };
    end
  end

  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      case (format)
        `I576_50  : format_typ <= 5'b00001;
        `I486_60  : format_typ <= 5'b00010;
        `P720_24  : format_typ <= 5'b00100;
        `P720_25  : format_typ <= 5'b00100;
        `P720_30  : format_typ <= 5'b00100;
        `P720_50  : format_typ <= 5'b00100;
        `P720_60  : format_typ <= 5'b00100;
        `S1080_24 : format_typ <= 5'b01000;
        `I1080_50 : format_typ <= 5'b01000;
        `I1080_60 : format_typ <= 5'b01000;
        `P1080_24 : format_typ <= 5'b10000;
        `P1080_25 : format_typ <= 5'b10000;
        `P1080_30 : format_typ <= 5'b10000;
        `P1080_50 : format_typ <= 5'b10000;
        default   : format_typ <= 5'b10000;
      endcase
    end
  end

  //Generate pattern selection signals
  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      i_line <= line ;
      
      case (i_line)
        11'h001 : line_patsel1 <= 3'b001;  //Start First Pattern
        11'h0D6 : line_patsel1 <= 3'b010;
        11'h0EE : line_patsel1 <= 3'b100;
        11'h14E : line_patsel1 <= 3'b001;
        11'h20F : line_patsel1 <= 3'b010;
        11'h227 : line_patsel1 <= 3'b100;
        default : ;
      endcase
      case (i_line)
        11'h001 : line_patsel2 <= 3'b001;
        11'h0B7 : line_patsel2 <= 3'b010;
        11'h0CB : line_patsel2 <= 3'b100;
        11'h11B : line_patsel2 <= 3'b001;
        11'h1BD : line_patsel2 <= 3'b010;
        11'h1D1 : line_patsel2 <= 3'b100;
        default : ;
      endcase
      case (i_line)
        11'h001 : line_patsel3 <= 3'b001;
        11'h1FA : line_patsel3 <= 3'b010;
        11'h236 : line_patsel3 <= 3'b100;
        default : ;
      endcase
      case (i_line)
        11'h001 : line_patsel4 <= 3'b001;
        11'h17D : line_patsel4 <= 3'b010;
        11'h1AA : line_patsel4 <= 3'b100;
        11'h233 : line_patsel4 <= 3'b001;
        11'h3AF : line_patsel4 <= 3'b010;
        11'h3DC : line_patsel4 <= 3'b100;
        default : ;
      endcase
      case (i_line)
        11'h001 : line_patsel5 <= 3'b001;
        11'h2F9 : line_patsel5 <= 3'b010;
        11'h353 : line_patsel5 <= 3'b100;
        default : ;
      endcase
      if ( fvh[0] )
      begin
        case (format_typ)
          5'b00001 : line_patsel <= line_patsel1;
          5'b00010 : line_patsel <= line_patsel2;
          5'b00100 : line_patsel <= line_patsel3;
          5'b01000 : line_patsel <= line_patsel4;
          default  : line_patsel <= line_patsel5;
        endcase
      end
    end
  end


  always @( read_data_1, read_data_2, read_data_3, line_patsel )
  begin
    case (line_patsel)
      3'b001  : read_data <= read_data_1;
      3'b010  : read_data <= read_data_2;
      3'b100  : read_data <= read_data_3;
      default : read_data <= read_data_1;
    endcase
  end


  rle_75_75_bars_lut u_rle_75_75_bars_lut
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .read_addr               (read_addr),
    .read_data               (read_data_1)
  );

  rle_chroma_bars_lut u_rle_chroma_bars_lut
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .read_addr               (read_addr),
    .read_data               (read_data_2)
  );

  rle_iq_pluge_lut u_rle_iq_pluge_lut
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .read_addr               (read_addr),
    .read_data               (read_data_3)
  );


endmodule
