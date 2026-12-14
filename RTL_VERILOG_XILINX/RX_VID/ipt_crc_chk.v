//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_crc_chk.v,v $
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
// Checks input video CRC.  Maintains a count of detected errors. 
//
// ------------------------------------------------------------------------------
// $Id: ipt_crc_chk.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_crc_chk.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.2  2008/08/15 19:28:03  justin.sibley
// Fix some project build bugs
// Fix audio timing
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
// Initial Checkin post divide
//
// Revision 1.4  2008/08/11 13:42:32  justin.sibley
// - Fixed timing for all formats
// - Genlock operation correct
// - Altera PLLs lock correctly
// - Xilinx now meets timing
// - Pulse bar broken
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_crc_chk
(
  input wire vid_rst,             // System master reset
  input wire vid_clk,             // SDI video input clock 74.25MHz
  input wire vid_clk_en,          // clock enable
  input wire [3:0] format,        // Format number
  input wire [19:0] vin,          // SDI video input
  input wire present,             // Valid signal present
  input wire crcvid_rst,          // Reset CRC error counter
  input wire crc_cnt_inhibit,     // Prevent CRC error counter from incrementing  
  output reg crc_good,            // Flag to mark CRC good (e.g. checking is running);
  output wire [14:0] crccnt       // CRC error counter output
);

  //enumerated states
  `define TRS_IDLE    3'b000
  `define TRS_ZERO_1  3'b001
  `define TRS_ZERO_2  3'b010
  `define TRS_CODE    3'b011
  `define TRS_LINE_1  3'b100
  `define TRS_LINE_2  3'b101
  `define TRS_CRC_1   3'b110
  `define TRS_CRC_2   3'b111

  //enumerated states
  `define IDLE    3'b000
  `define CALC    3'b001
  `define COMP1A  3'b010
  `define COMP2A  3'b011
  `define COMP1   3'b100
  `define COMP2   3'b101

  reg [2:0] trsstate;
  reg [2:0] crcstate;
  reg hcrc;
  reg crclsb;
  reg crcerr;
  wire [9:0] yin;
  reg [9:0] yd;
  wire [9:0] cin;
  reg [9:0] cd;
  reg [17:0] ycrc;
  reg [17:0] ccrc;
  reg [14:0] ccnt;
  reg i_crc_cnt_inhibit_meta;
  reg i_crc_cnt_inhibit;

  function [17:0] crc18gen;
    input [9:0] i;
    input [17:0] c;
    reg [17:0] result;
  begin
    result[0] = c[10] ;
    result[1] = c[11] ;
    result[2] = c[12] ;
    result[3] = i[0] ^ c[0] ^ c[13] ;
    result[4] = i[0] ^ i[1] ^ c[0] ^ c[1] ^ c[14] ;
    result[5] = i[1] ^ i[2] ^ c[1] ^ c[2] ^ c[15] ;
    result[6] = i[2] ^ i[3] ^ c[2] ^ c[3] ^ c[16] ;
    result[7] = i[3] ^ i[4] ^ c[3] ^ c[4] ^ c[17] ;
    result[8] = i[0] ^ i[4] ^ i[5] ^ c[0] ^ c[4] ^ c[5] ;
    result[9] = i[1] ^ i[5] ^ i[6] ^ c[1] ^ c[5] ^ c[6] ;
    result[10] = i[2] ^ i[6] ^ i[7] ^ c[2] ^ c[6] ^ c[7] ;
    result[11] = i[3] ^ i[7] ^ i[8] ^ c[3] ^ c[7] ^ c[8] ;
    result[12] = i[4] ^ i[8] ^ i[9] ^ c[4] ^ c[8] ^ c[9] ;
    result[13] = i[5] ^ i[9] ^ c[5] ^ c[9] ;
    result[14] = i[6] ^ c[6] ;
    result[15] = i[7] ^ c[7] ;
    result[16] = i[8] ^ c[8] ;
    result[17] = i[9] ^ c[9] ;
    crc18gen = result ;
  end
  endfunction

  //Register inhibit for clock cross
  always @(posedge vid_clk)
  begin
      i_crc_cnt_inhibit_meta <= crc_cnt_inhibit;
      i_crc_cnt_inhibit <= i_crc_cnt_inhibit_meta;
  end

  // Video input 
  assign yin = vin[19:10] ;
  assign cin = vin[9:0] ;

  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      yd <= yin ;
      cd <= cin ;
    end
  end

  // Chroma TRS packet state machine
  always @(posedge vid_clk or posedge vid_rst)
  begin
    if ( vid_rst )
      trsstate <= `TRS_IDLE ;
    else if ( vid_clk_en )
    begin
      case (trsstate)
        `TRS_IDLE :
        begin
          if ( cin == 10'h3FF )
            trsstate <= `TRS_ZERO_1 ;
          else
            trsstate <= `TRS_IDLE ;
        end
        `TRS_ZERO_1 :
        begin
          if ( cin == 10'h000 )
            trsstate <= `TRS_ZERO_2 ;
          else
            trsstate <= `TRS_IDLE ;
        end
        `TRS_ZERO_2 :
        begin
          if ( cin == 10'h000 )
            trsstate <= `TRS_CODE ;
          else
            trsstate <= `TRS_IDLE ;
        end
        `TRS_CODE :
        begin
          if ( ~cin[9] )
            trsstate <= `TRS_IDLE ;
          else if ( cin[6] )
            trsstate <= `TRS_LINE_1 ;
          else
            trsstate <= `TRS_IDLE ;
        end
        `TRS_LINE_1 : trsstate <= `TRS_LINE_2 ;
        `TRS_LINE_2 : trsstate <= `TRS_CRC_1 ;
        `TRS_CRC_1  : trsstate <= `TRS_CRC_2 ;
        `TRS_CRC_2  : trsstate <= `TRS_IDLE ;
        default     : trsstate <= `TRS_IDLE ;
      endcase
    end
  end


  // CRC H-enable pulse & U/V select
  always @(posedge vid_clk or posedge vid_rst)
  begin
    if ( vid_rst )
      hcrc <= 1'b0 ;
    else if ( vid_clk_en )
    begin
      if ( trsstate == `TRS_LINE_2 )
        hcrc <= 1'b0 ;
      else if ( ( trsstate == `TRS_CODE ) && ~cin[6] )
        hcrc <= 1'b1 ;
    end
  end


  // Line-based CRC check state machine
  always @(posedge vid_clk or posedge vid_rst)
  begin
    if ( vid_rst )
    begin
      crcstate <= `IDLE ;
      ccrc <= {18{1'b0}} ;
      ycrc <= {18{1'b0}} ;
      crclsb <= 1'b0 ;
      crcerr <= 1'b0 ;
    end
    else if ( vid_clk_en )
    begin
      case (crcstate)
        `IDLE :
        begin
          ccrc <= {18{1'b0}} ;
          ycrc <= {18{1'b0}} ;
          crcerr <= 1'b0 ;
          if ( hcrc )
            crcstate <= `CALC ;
        end
        `CALC :
        begin
          ccrc <= crc18gen(cd,ccrc) ;
          ycrc <= crc18gen(yd,ycrc) ;
          crcerr <= 1'b0 ;
          if ( ~hcrc )
            crcstate <= `COMP1 ;
        end
        `COMP1 :
        begin
          if ( ( cd != { ~ccrc[8], ccrc[8:0] } ) || ( yd != { ~ycrc[8], ycrc[8:0] } ) )
            crclsb <= 1'b1 ;
          else
            crclsb <= 1'b0 ;

          crcstate <= `COMP2 ;
        end
        `COMP2 :
        begin
          if ( ( cd != { ~ccrc[17], ccrc[17:9] } ) || ( yd != { ~ycrc[17], ycrc[17:9] } ) || crclsb )
          begin
            crcerr <= 1'b1;
            crc_good <= 1'b0;
          end
          else
          begin
            crc_good <= 1'b1;
            crcerr <= 1'b0 ;
          end
          crcstate <= `IDLE ;
        end
        default : crcstate <= `IDLE ;
      endcase
    end
  end


  // Error counter
  // PROCESS (vid_rst,vid_clk)
  always @(posedge vid_clk)
  begin
    // IF ( vid_rst = '1' ) THEN
      // ccnt <= (OTHERS => '0') ;
    // ELSIF RISING_EDGE(vid_clk) THEN
    if ( vid_clk_en )
    begin
      if ( crcvid_rst )
        ccnt <= 0 ;
      else if ( crcerr && ~i_crc_cnt_inhibit )
        ccnt <= ccnt + 1 ;
    end
  end

  assign crccnt = ccnt ;

  //undefine enumerated states
  `undef TRS_IDLE
  `undef TRS_ZERO_1
  `undef TRS_ZERO_2
  `undef TRS_CODE
  `undef TRS_LINE_1
  `undef TRS_LINE_2
  `undef TRS_CRC_1
  `undef TRS_CRC_2

  //undefine enumerated states
  `undef IDLE
  `undef CALC
  `undef COMP1A
  `undef COMP2A
  `undef COMP1
  `undef COMP2

// All done
endmodule
