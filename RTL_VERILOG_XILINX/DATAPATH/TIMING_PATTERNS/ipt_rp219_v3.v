//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_rp219_v3.v,v $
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
// Generates the RP219 testpattern.  It uses four lookup tables containing the
// various colour bar and other patterns, as well as a ramp module.
//
// ------------------------------------------------------------------------------
// $Id: ipt_rp219_v3.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_rp219_v3.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.2  2008/09/02 09:09:46  justin.sibley
// Fix EDH Check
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
// LIBRARY unisim;
// USE unisim.vcomponents.ALL;
module ipt_rp219
(
  input wire vid_clk,
  input wire vid_clk_en,
  input wire vid_rst,
  input wire [10:0] line,
  input wire [3:0] format,
  input wire [2:0] sub_patsel,
  input wire [2:0] fvh,
  input wire pat_tim,
  input wire [19:0] vid_tim_data,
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

  wire [9:0] vid_cb;
  wire [9:0] vid_cr;
  wire [9:0] vid_y;

  reg [5:0] len_count;

  reg [8:0] read_addr;
  reg [8:0] read_addr_nxt;
  reg [8:0] read_addr_219_2_a;
  reg [8:0] read_addr_219_2_b;
  reg [8:0] read_addr_219_2_c;
  reg [8:0] read_addr_219_2_d;

  reg [8:0] read_addr_219_2_nxt_a;
  reg [8:0] read_addr_219_2_nxt_b;
  reg [8:0] read_addr_219_2_nxt_c;
  reg [8:0] read_addr_219_2_nxt_d;

  reg [8:0] read_addr_219_2;
  reg [8:0] read_addr_219_3;

  reg [8:0] read_addr_219_3_nxt;

  wire [35:0] read_data;

  wire [35:0] read_data_1;
  wire [35:0] read_data_2;
  wire [35:0] read_data_3;
  wire [35:0] read_data_4;
  reg [35:0] read_data_1_reg;
  reg [35:0] read_data_2_reg;
  reg [35:0] read_data_3_reg;
  reg [35:0] read_data_4_reg;

  wire [19:0] read_data_ramp;

  wire ramp_en;
  reg unv;
  reg update;

  reg [3:0] line_patsel;
  reg [3:0] line_patsel1;
  reg [3:0] line_patsel2;
  reg [3:0] line_patsel3;
  reg [3:0] line_patsel4;
  reg [3:0] line_patsel5;

  reg  [4:0] format_typ;
  wire [1:0] addr_rst;
  reg  [10:0] i_line;

  reg h_dly;
  reg tim_wait;
  wire rom_len_zero;
  wire len_count_zero;


  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      if ( pat_tim )
        unv <= 1'b1;
      else
        unv <= ~ unv;

      h_dly <= fvh[0];

      if ( fvh[0] && ~h_dly )
        tim_wait <= 1'b1;
      else if ( pat_tim )
        tim_wait <= 1'b0;

    end
  end


  assign addr_rst[1] = format_typ[4] | format_typ[3] ;
  assign addr_rst[0] = format_typ[2] ;

  assign rom_len_zero   = ( rom_len   == 6'b000000 ) ? 1'b1 : 1'b0 ;
  assign len_count_zero = ( len_count == 6'b000000 ) ? 1'b1 : 1'b0 ;

  always @( posedge vid_clk )
  begin
    if ( vid_clk_en )
    begin
      if ( tim_wait && ~pat_tim )
      begin
        len_count         <= 6'b000000;
        rom_len           <= 6'b000000;
        update            <= 1'b1;
        read_addr         <= { addr_rst, 7'b0000000 };
        read_addr_219_2_a <= { addr_rst, 7'b0000000 };
        read_addr_219_2_b <= { addr_rst, 7'b0000000 };
        read_addr_219_2_c <= { addr_rst, 7'b0000000 };
        read_addr_219_2_d <= { addr_rst, 7'b0000000 };
        read_addr_219_3   <= { addr_rst, 7'b0000000 };
      end
      else
		begin
        if ( ( rom_len_zero && len_count_zero ) || ( len_count == rom_len_dly && ~len_count_zero ) )
        begin
          read_addr         <= read_addr_nxt;
          read_addr_219_2_a <= read_addr_219_2_nxt_a;
          read_addr_219_2_b <= read_addr_219_2_nxt_b;
          read_addr_219_2_c <= read_addr_219_2_nxt_c;
          read_addr_219_2_d <= read_addr_219_2_nxt_d;
          read_addr_219_3   <= read_addr_219_3_nxt;
            
          len_count         <= 6'b000000;
          update            <= 1'b1;
        end
        else
        begin
          len_count      <= len_count + 1;
          update         <= 1'b0;
        end

        if ( update )
        begin
          if ( line_patsel[0] )
          begin
            rom_len <= read_data_1[35:30];
            rom_cr  <= read_data_1[29:20];
            rom_cb  <= read_data_1[19:10];
            rom_y   <= read_data_1[9:0];
          end
          else if ( line_patsel[1] )
          begin
            rom_len <= read_data_2[35:30];
            rom_cr  <= read_data_2[29:20];
            rom_cb  <= read_data_2[19:10];
            rom_y   <= read_data_2[9:0];
          end
          else if ( line_patsel[2] )
          begin
            rom_len <= read_data_3[35:30];
            rom_cr  <= read_data_3[29:20];
            rom_cb  <= read_data_3[19:10];
            rom_y   <= read_data_3[9:0];
          end
          else if ( line_patsel[3] )
          begin
            rom_len <= read_data_4[35:30];
            rom_cr  <= read_data_4[29:20];
            rom_cb  <= read_data_4[19:10];
            rom_y   <= read_data_4[9:0];
          end

          rom_cb_dly  <= rom_cb;
          rom_cr_dly  <= rom_cr;
          rom_y_dly   <= rom_y;
          rom_len_dly <= rom_len;
        end
      end
    end
  end

  always @(read_addr_219_2_a,read_addr_219_2_b,read_addr_219_2_c,read_addr_219_2_d,sub_patsel )
  begin
    case ( sub_patsel[1:0] )
      2'b00   : read_addr_219_2 = read_addr_219_2_a;
      2'b01   : read_addr_219_2 = read_addr_219_2_b;
      2'b10   : read_addr_219_2 = read_addr_219_2_c;
      2'b11   : read_addr_219_2 = read_addr_219_2_d;
      default : read_addr_219_2 = read_addr_219_2_a;
    endcase
  end

  //Perform all the magic 'jumps' required to select sub-patterns     
  always @( read_addr_219_2_a,read_addr_219_2_b,read_addr_219_2_c,read_addr_219_2_d,read_addr_219_3,sub_patsel,read_addr,read_addr)
  begin
    read_addr_219_2_nxt_a = read_addr_219_2_a + 1;

    case ( read_addr_219_2_b )
      9'h007  : read_addr_219_2_nxt_b = 9'h040;
      9'h04D  : read_addr_219_2_nxt_b = 9'h010;
      9'h08A  : read_addr_219_2_nxt_b = 9'h0C0;
      9'h0D1  : read_addr_219_2_nxt_b = 9'h096;
      9'h10B  : read_addr_219_2_nxt_b = 9'h140;
      9'h152  : read_addr_219_2_nxt_b = 9'h118;
      default : read_addr_219_2_nxt_b = read_addr_219_2_b + 1;
    endcase

    case ( read_addr_219_2_c )
      9'h007  : read_addr_219_2_nxt_c = 9'h054;
      9'h061  : read_addr_219_2_nxt_c = 9'h010;
      9'h08A  : read_addr_219_2_nxt_c = 9'h0D4;
      9'h0E6  : read_addr_219_2_nxt_c = 9'h096;
      9'h10B  : read_addr_219_2_nxt_c = 9'h154;
      9'h167  : read_addr_219_2_nxt_c = 9'h118;
      default : read_addr_219_2_nxt_c = read_addr_219_2_c + 1;
    endcase

    case ( read_addr_219_2_d )
      9'h007  : read_addr_219_2_nxt_d = 9'h06A;
      9'h077  : read_addr_219_2_nxt_d = 9'h010;
      9'h08A  : read_addr_219_2_nxt_d = 9'h0EA;
      9'h0FC  : read_addr_219_2_nxt_d = 9'h096;
      9'h10B  : read_addr_219_2_nxt_d = 9'h16A;
      9'h17D  : read_addr_219_2_nxt_d = 9'h118;
      default : read_addr_219_2_nxt_d = read_addr_219_2_d + 1;
    endcase

    if ( sub_patsel[2] )
    begin
      case ( read_addr_219_3 )
        9'h007  : read_addr_219_3_nxt = 9'h060;
        9'h06B  : read_addr_219_3_nxt = 9'h010;
        9'h08A  : read_addr_219_3_nxt = 9'h0E0;
        9'h0F2  : read_addr_219_3_nxt = 9'h096;
        9'h10B  : read_addr_219_3_nxt = 9'h160;
        9'h173  : read_addr_219_3_nxt = 9'h118;
        default : read_addr_219_3_nxt = read_addr_219_3 + 1;
      endcase
    end
    else
      read_addr_219_3_nxt = read_addr_219_3 + 1;

    read_addr_nxt = read_addr + 1;
  end


  assign vid_y = rom_y_dly;
  assign vid_cr = rom_cr_dly;
  assign vid_cb = rom_cb_dly;

  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      if ( line_patsel == 4'b0100 && ramp_en )
        vid_data <= read_data_ramp;
      else if ( unv )
        vid_data <= { vid_y, vid_cb };
      else
        vid_data <= { vid_y, vid_cr };
    end
  end

  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      case ( format )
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
        `P1080_60 : format_typ <= 5'b10000;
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
        11'h001 : line_patsel1 <= 4'b0001;  //Start First Pattern
        11'h0BF : line_patsel1 <= 4'b0010;
        11'h0D7 : line_patsel1 <= 4'b0100;
        11'h0EF : line_patsel1 <= 4'b1000;
        11'h14F : line_patsel1 <= 4'b0001;
        11'h1F8 : line_patsel1 <= 4'b0010;
        11'h210 : line_patsel1 <= 4'b0100;
        11'h228 : line_patsel1 <= 4'b1000;
        default : ; 
      endcase
      case (i_line)
        11'h001 : line_patsel2 <= 4'b0001;
        11'h0A3 : line_patsel2 <= 4'b0010;
        11'h0B8 : line_patsel2 <= 4'b0100;
        11'h0CD : line_patsel2 <= 4'b1000;
        11'h11A : line_patsel2 <= 4'b0001;
        11'h1A9 : line_patsel2 <= 4'b0010;
        11'h1BE : line_patsel2 <= 4'b0100;
        11'h1D3 : line_patsel2 <= 4'b1000;
        default : ;
      endcase
      case (i_line)
        11'h001 : line_patsel3 <= 4'b0001;
        11'h1BE : line_patsel3 <= 4'b0010;
        11'h1FA : line_patsel3 <= 4'b0100;
        11'h236 : line_patsel3 <= 4'b1000;
        default : ;
      endcase
      case (i_line)
        11'h001 : line_patsel4 <= 4'b0001;
        11'h150 : line_patsel4 <= 4'b0010;
        11'h17D : line_patsel4 <= 4'b0100;
        11'h1AA : line_patsel4 <= 4'b1000;
        11'h244 : line_patsel4 <= 4'b0001;
        11'h383 : line_patsel4 <= 4'b0010;
        11'h3B0 : line_patsel4 <= 4'b0100;
        11'h3DD : line_patsel4 <= 4'b1000;
        default : ;
      endcase
      case (i_line)
        11'h001 : line_patsel5 <= 4'b0001;
        11'h29F : line_patsel5 <= 4'b0010;
        11'h2F9 : line_patsel5 <= 4'b0100;
        11'h353 : line_patsel5 <= 4'b1000;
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


  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      read_data_1_reg <= read_data_1;
      read_data_2_reg <= read_data_2;
      read_data_3_reg <= read_data_3;
      read_data_4_reg <= read_data_4;
    end
  end


  //LUTS
  // First Section RLE LUT
  rle_rp_219_1 u_rle_rp_219_1
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .read_addr               (read_addr),
    .read_data               (read_data_1)
  );

  rle_rp_219_2 u_rle_rp_219_2
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .read_addr               (read_addr_219_2),
    .read_data               (read_data_2)
  );

  rle_rp_219_3 u_rle_rp_219_3
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .read_addr               (read_addr_219_3),
    .read_data               (read_data_3)
  );

  rle_rp_219_4 u_rle_rp_219_4
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .read_addr               (read_addr),
    .read_data               (read_data_4)
  );

  ipt_rp219_ramp u_ipt_rp219_ramp
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .format                  (format),
    .fvh                     (fvh),
    .out_en                  (ramp_en),
    .vid_data                (read_data_ramp)
  );

endmodule
