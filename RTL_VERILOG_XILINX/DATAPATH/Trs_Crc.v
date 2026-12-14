//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: Trs_Crc.v,v $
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
// TRS and HD CRC inserter
//
// ------------------------------------------------------------------------------
// $Id: Trs_Crc.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: Trs_Crc.v,v $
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
module Trs_Crc
(
  input wire rstN,               // System reset
  input wire vclk,               // Video clock
  input wire vclken,             // Video clock enable for SD
  input wire [3:0] format,       // Format number
  input wire crc_err_ins,        // Deliberately insert CRC error
  input wire trs,                // Flag to mark start of TRS/CRC Sequence
  input wire [2:0] fvh,          // Video timing signals
  input wire ntsc_line20,        // Line 20 indicator for NTSC
  input wire [10:0] line,        // Video output line number
  input wire [19:0] vin,         // Video input
  output reg [19:0] vout         // Video output with TRS, LIN, and CRC
);

  `include "..\ipt_include.v"

  //enumerated states
  `define TRS_IDLE 4'b0000
  `define TRS_SDA  4'b0001
  `define TRS_SDB  4'b0010
  `define TRS_HDA  4'b0011
  `define TRS_HDB  4'b0100
  `define TRS_HDC  4'b0101
  `define TRS_HAMM 4'b0110
  `define TRS_LINA 4'b0111
  `define TRS_LINB 4'b1000
  `define TRS_CRCA 4'b1001
  `define TRS_CRCB 4'b1010
  `define TRS_BLNK 4'b1011

  //enumerated states
  `define CRC_IDLE 2'b00
  `define CRC_CALC 2'b01
  `define CRC_OUTA 2'b10
  `define CRC_OUTB 2'b11

  reg [3:0] trs_state;
  reg [1:0] crc_state;
  wire sd_hdN;
  reg [3:0] hamming;
  reg [19:0] vclip;
  reg [19:0] vwtrs;
  wire [9:0] yt;
  wire [9:0] ct;
  reg [17:0] ycrc;
  reg [17:0] ccrc;
  reg [4:0] eav;
  wire [2:0] hammfvh;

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


  // HD or SD format
  assign sd_hdN = ( format == `I486_60 || format == `I576_50 ) ? 1'b1 : 1'b0 ;


  // Output max/min value clip
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      if ( vin[19:12] == 8'h00 )
        vclip[19:10] <= 10'h004 ;
      else if ( vin[19:12] == 8'hFF )
        vclip[19:10] <= 10'h3FB ;
      else
        vclip[19:10] <= vin[19:10] ;

      if ( vin[9:2] == 8'h00 )
        vclip[9:0] <= 10'h004 ;
      else if ( vin[9:2] == 8'hFF )
        vclip[9:0] <= 10'h3FB ;
      else
        vclip[9:0] <= vin[9:0] ;
    end
  end


  // Look up the current TRS Hamming code word
  assign hammfvh[0] = ( sd_hdN & eav[2] ) | ( ~sd_hdN & eav[4] );
  assign hammfvh[2:1] = fvh[2:1];
  
  always @(hammfvh)
  begin
    case (hammfvh)
      3'b000  : hamming <= 4'b0000 ;
      3'b001  : hamming <= 4'b1101 ;
      3'b010  : hamming <= 4'b1011 ;
      3'b011  : hamming <= 4'b0110 ;
      3'b100  : hamming <= 4'b0111 ;
      3'b101  : hamming <= 4'b1010 ;
      3'b110  : hamming <= 4'b1100 ;
      3'b111  : hamming <= 4'b0001 ;
      default :;
    endcase
  end

  always @(posedge vclk)
  begin
    if ( vclken )
      eav <= { eav[3:0], ~fvh[0] };
  end


  // TRS, line number, CRC insertion
  always @( negedge rstN or posedge vclk)
  begin
    if ( ~rstN )
    begin
      trs_state <= `TRS_IDLE ;
      vwtrs <= 0 ;
    end
    else
    begin
      if ( vclken )
      begin
        case ( trs_state )
          `TRS_IDLE :
          begin
            if ( fvh[1] || ntsc_line20 )
              vwtrs <= { 10'h040, 10'h200 } ;                 // Vertical blanking: output black
            else
              vwtrs <= vclip ;                                // Active video
  
            if ( trs )
              trs_state <= sd_hdN ? `TRS_SDA : `TRS_HDA ;
          end
          `TRS_SDA :
          begin
            vwtrs <= { 10'h000 , 10'h3FF } ;
            trs_state <= `TRS_SDB ;
          end
          `TRS_SDB :
          begin
            vwtrs <= { 1'b1 , hammfvh , hamming , 2'b00 , 10'h000 } ;
  
            if ( eav[2] )
              trs_state <= `TRS_BLNK ;
            else
              trs_state <= `TRS_IDLE ;
          end
          `TRS_HDA :
          begin
            vwtrs <= { 10'h3FF, 10'h3FF } ;
            trs_state <= `TRS_HDB ;
          end
          `TRS_HDB :
          begin
            vwtrs <= { 10'h000 , 10'h000 } ;
            trs_state <= `TRS_HDC ;
          end
          `TRS_HDC :
          begin
            vwtrs <= { 10'h000 , 10'h000 } ;
            trs_state <= `TRS_HAMM ;
          end
          `TRS_HAMM :
          begin
            vwtrs <= { 1'b1 , hammfvh , hamming , 3'b001 , hammfvh , hamming , 2'b00 } ;
            if ( ~sd_hdN && eav[4] )
              trs_state <= `TRS_LINA ;
            else
              trs_state <= `TRS_IDLE ;
          end
          `TRS_LINA :
          begin
            vwtrs <= { ~line[6], line[6:0], 2'b00, ~line[6], line[6:0], 2'b00 } ;
            trs_state <= `TRS_LINB ;
          end
          `TRS_LINB :
          begin
            vwtrs <= { 4'b1000, line[10:7], 2'b00, 4'b1000, line[10:7], 2'b00 } ;
            trs_state <= `TRS_CRCA ;
          end
          `TRS_CRCA :
          begin
            vwtrs <= { 10'h040, 10'h200 } ;
            trs_state <= `TRS_CRCB ;
          end
          `TRS_CRCB :
          begin
            vwtrs <= { 10'h040, 10'h200 } ;
            trs_state <= `TRS_BLNK ;
          end
          `TRS_BLNK :
          begin
            vwtrs <= { 10'h040, 10'h200 } ;        // Horiz blanking: output black
            if ( sd_hdN && trs )
              trs_state <= `TRS_SDA ;
            else if ( ~sd_hdN && trs )
              trs_state <= `TRS_HDA ;
          end
          default :
          begin
            vwtrs <= vclip ;
            trs_state <= `TRS_IDLE ;
          end
        endcase
      end
    end
  end


  // Line CRC calculations
  assign yt = vwtrs[19:10] ;
  assign ct = vwtrs[9:0] ;

  always @( negedge rstN or posedge vclk)
  begin
    if ( ~rstN )
    begin
      crc_state <= `CRC_IDLE ;
      ycrc <= 0 ;
      ccrc <= 0 ;
      vout <= 0 ;
    end
    else
    begin
      if ( vclken )
      begin
        case ( crc_state )
          `CRC_IDLE :
          begin
            ycrc <= 0 ;
            ccrc <= 0 ;
            vout <= vwtrs ;
            if ( ( trs_state == `TRS_IDLE ) && ~sd_hdN )
              crc_state <= `CRC_CALC ;
          end
          `CRC_CALC :
          begin
            ycrc <= crc18gen(yt,ycrc) ;
            ccrc <= crc18gen(ct,ccrc) ;
            if ( trs_state == `TRS_CRCA )
              crc_state <= `CRC_OUTA ;
  
            vout <= vwtrs ;
          end
          `CRC_OUTA :
          begin
            vout <= { ~ycrc[8], ycrc[8:0], ~ccrc[8], ccrc[8:0] } ;
            crc_state <= `CRC_OUTB ;
          end
          `CRC_OUTB :
          begin
            if ( ( line == 11'h001 ) && crc_err_ins )
              vout <= { 10'h200, 10'h200 } ;
            else
              vout <= { ~ycrc[17], ycrc[17:9], ~ccrc[17], ccrc[17:9] } ;
  
            crc_state <= `CRC_IDLE ;
          end
          default :
			 begin
            vout <= vwtrs ;
            crc_state <= `CRC_IDLE ;
          end
        endcase
      end
    end
  end

  //undefine enumerated states
  `undef TRS_IDLE
  `undef TRS_SDA
  `undef TRS_SDB
  `undef TRS_HDA
  `undef TRS_HDB
  `undef TRS_HDC
  `undef TRS_HAMM
  `undef TRS_LINA
  `undef TRS_LINB
  `undef TRS_CRCA
  `undef TRS_CRCB
  `undef TRS_BLNK

  //undefine enumerated states
  `undef CRC_IDLE
  `undef CRC_CALC
  `undef CRC_OUTA
  `undef CRC_OUTB

// Done
endmodule
