//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: timing_pattern_v2.v,v $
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
// This module generates the 100% colour bars.
//
// ------------------------------------------------------------------------------
// $Id: timing_pattern_v2.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: timing_pattern_v2.v,v $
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
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module timing_pattern
(
  input wire vid_clk,
  input wire vid_clk_en,
  input wire vid_rst,
  input wire [3:0] format,
  input wire pat_tim,
  input wire [2:0] fvh,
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

  wire rom_len_zero;

  wire [5:0] vid_len;
  wire [9:0] vid_cb;
  wire [9:0] vid_cr;
  wire [9:0] vid_y;

  reg [5:0] len_count;
  wire len_count_zero;

  reg [8:0] read_addr;
  wire [8:0] read_addr_nxt;
  wire [31:0] read_data;
  wire [3:0] read_flag;

  reg unv;

  reg update;
  wire update_d1;

  reg h_dly;
  reg tim_wait;

  wire cur_state;


  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      // IF fvh(0) = '1' THEN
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
        len_count      <= 0;
        rom_len        <= 0;
        rom_len_dly    <= 0;
        update         <= 1'b1;

        if ( format == `I486_60 || format == `I576_50 )
          read_addr <= 9'b000000000;
        else if ( format == `P720_50 || format == `P720_60 || format == `P720_24 || format == `P720_25 || format == `P720_30 )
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
          rom_len <= { read_flag, read_data[31:30] };
          rom_cr <= read_data[29:20];
          rom_cb <= read_data[19:10];
          rom_y <= read_data[9:0];
          rom_cb_dly <= rom_cb;
          rom_cr_dly <= rom_cr;
          rom_y_dly <= rom_y;
        end
      end
    end
  end

  assign vid_y  = rom_y_dly;
  assign vid_cr = rom_cr_dly;
  assign vid_cb = rom_cb_dly;

  ram_generic
  #(
    // SD 720 wide
    .INIT_00	(256'H0006E7A4E00803ACA00803AC0008036A20000294000801572000008100080040),
    .INIT_01	(256'H00027B3BE4A10348E4A103482460034800014B4822E0034F0003976720B0038C),
    .INIT_02	(256'H0009429EC40A62A6C40A62A6056002A60009FAA6101002B20006E6D91F700314),
    .INIT_03	(256'H0004D236C8935E42C8935E42085002420003A64206D002490005F66104B00286),
    .INIT_04	(256'H000B89A2F78CA5AAF78CA5AA358001AA000C3DAA261001B5000935DA0FF00211),
    .INIT_05	(256'H00071D39FC05A546FC05A5463BC001460005ED463A50014D000839653830018A),
    .INIT_06	(256'H000DE49CDB6F00A4DB6F00A41CC000A4000E98A4277000B0000B88D736D00112),
    .INIT_07	(256'H0000000000000000A0080040E0080040000848401E400047000A945F1C100084),
    .INIT_08	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_09	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_0A	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_0B	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_0C	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_0D	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_0E	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_0F	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_00	(256'H005F000004F0000004F0000004F0000004F0000004F0000004F0000004F00000),
    .INITP_01	(256'H0000000000000000000000000000000000000000000000000000000000000000),

    // HD 1280 Wide
    .INIT_10	(256'H600803AC600803ACA00803AC0008036A20000294000801572000008100080040),
    .INIT_11	(256'HE291036D2270036D00014B6D2190037100039781206003970006E7A7600803AC),
    .INIT_12	(256'H00093EF20F5002FB00066B191DB0034500025F636291036D6291036D6291036D),
    .INIT_13	(256'H000532C7046002DD000882ED44099EF244099EF244099EF2C4099EF2054002F2),
    .INIT_14	(256'H0004529646929EB346929EB346929EB3C6929EB3067002B30002E6B3059002B7),
    .INIT_15	(256'H797D6539797D6539F97D653937400139000CED3926900155000965B10E90023A),
    .INIT_16	(256'HFC0664FA3BE000FA0006ACFE3B00010E0008F90E39D00124000C4934797D6539),
    .INIT_17	(256'H000EA07F28C00088000BCCA6372000D20007C0F07C0664FA7C0664FA7C0664FA),
    .INIT_18	(256'H000A94541E40006A000DE47A5D7F007F5D7F007F5D7F007FDD7F007F1EB0007F),
    .INIT_19	(256'H00000000E00800406008004060080040E00800401FE00040000848401F000044),
    .INIT_1A	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_1B	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_1C	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_1D	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_1E	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_1F	(256'H0000000000000000000000000000000000000000000000000000000000000000),                                                                                    
    .INITP_02	(256'H0000099990000009999000000999900000099990000009999000000999900000),
    .INITP_03	(256'H0000000000000000000000000000000000000000000000000999900000099990),

    // HD 1920 Wide
    .INIT_20	(256'HA00803ACA00803ACA00803AC0008036A20000294000801572000008100080040),
    .INIT_21	(256'HA291036D2270036D00014B6D2190037100039781206003970006E7A7E00803AC),
    .INIT_22	(256'H00093EF20F5002FB00066B191DB0034500025F63E291036DA291036DE291036D),
    .INIT_23	(256'H000532C7046002DD000882EDC4099EF284099EF2C4099EF284099EF2054002F2),
    .INIT_24	(256'H00045296C6929EB386929EB3C6929EB386929EB3067002B30002E6B3059002B7),
    .INIT_25	(256'HB97D6539F97D6539B97D653937400139000CED3926900155000965B10E90023A),
    .INIT_26	(256'HBC0664FA3BE000FA0006ACFE3B00010E0008F90E39D00124000C4934F97D6539),
    .INIT_27	(256'H000EA07F28C00088000BCCA6372000D20007C0F0FC0664FABC0664FAFC0664FA),
    .INIT_28	(256'H000A94541E40006A000DE47ADD7F007F9D7F007FDD7F007F9D7F007F1EB0007F),
    .INIT_29	(256'H0000000060080040A0080040E0080040A00800401FE00040000848401F000044),
    .INIT_2A	(256'H8000000080000000800000000000000000000000000000000000000000000000),
    .INIT_2B	(256'H0000000000000000000000000000000000000000000000000000000080000000),
    .INIT_2C	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_2D	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_2E	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_2F	(256'H0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_04	(256'H00000DEEE000000DEEE000000DEEE000000DEEE000000DEEE000000DEEE00000),
    .INITP_05	(256'H000000000000000000000000000000000000000EEEE000000EEEE000000DEEE0)
  )
  u_ram
  (
    .CLK   (vid_clk),
    .SSR   (vid_rst),
    .ADDR  (read_addr),
    .EN    (vid_clk_en),
    .WE    (0),
    .DI    (0),
    .DIP   (0),
    .DO    (read_data),
    .DOP   (read_flag)
  ) ;


  //these registers should be merged with the RAMB36 block
  always @ ( posedge vid_clk )
  begin
    if ( vid_clk_en )
    begin
      if ( unv )
        vid_data <= { vid_y, vid_cb } ;
      else
        vid_data <= { vid_y, vid_cr } ;
    end
  end


endmodule
