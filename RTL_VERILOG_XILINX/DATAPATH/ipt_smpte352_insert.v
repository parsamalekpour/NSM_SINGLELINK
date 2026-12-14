//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_smpte352_insert.v,v $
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
// SMPTE352 Video Identification packet inserter
//
// ------------------------------------------------------------------------------
// $Id: ipt_smpte352_insert.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_smpte352_insert.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.4  2008/08/11 13:42:32  justin.sibley
// - Fixed timing for all formats
// - Genlock operation correct
// - Altera PLLs lock correctly
// - Xilinx now meets timing
// - Pulse bar broken
//
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_smpte352_insert
(
  input wire rstN,                // System reset
  input wire vclk,                // Video clock
  input wire vclken,              // Video clock
  input wire [2:0] clkfrq,        // Input video clock frequency
  input wire [3:0] format,        // Input video format bus
  input wire insert,              // Enable packet insertion
  input wire smpte352_tim,        // Pulse to start packet insertion
  input wire [15:0] smpte352_ins, // SMPTE 352 bytes 3,4 for insertion
  input wire [19:0] vin,          // Video input bus
  output wire [19:0] vout         // Video with SMPTE 352 inserted
) ;

  `include "..\ipt_include.v"

  //enumerated states
  `define HD_IDLE     4'b0000
  `define HD_HDR_1    4'b0001
  `define HD_HDR_2    4'b0010
  `define HD_HDR_3    4'b0011
  `define HD_DID      4'b0100
  `define HD_SDID     4'b0101
  `define HD_DCNT     4'b0110
  `define HD_BYTE_1   4'b0111
  `define HD_BYTE_2   4'b1000
  `define HD_BYTE_3   4'b1001
  `define HD_BYTE_4   4'b1010
  `define HD_CSUM     4'b1011

  //enumerated states
  `define SD_IDLE     3'b000
  `define SD_HDR_1    3'b001
  `define SD_HDR_2    3'b010
  `define SD_SDID_DC  3'b011
  `define SD_BYTE_12  3'b100
  `define SD_BYTE_34  3'b101
  `define SD_CSUM     3'b110

  reg [3:0] hdstate;
  reg [2:0] sdstate;
  reg p1;
  reg p2;
  reg p3;
  reg p4;
  reg [2:0] dcnt;
  reg [7:0] byte1;
  reg [7:0] byte2;
  wire [7:0] byte3;
  wire [7:0] byte4;
  reg [8:0] csum;
  reg [19:0] sdvout;
  reg [19:0] hdvout;


  // Decide the value for bytes 1,2 depending on format & clock rate
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      case ( format )
        `I576_50 :
        begin
          byte1 <= 8'h81 ;
          byte2 <= 8'h05 ;
        end
        `I486_60 :
        begin
          byte1 <= 8'h81 ;
          byte2 <= 8'h06 ;
        end
        `P720_24 :
        begin
          byte1 <= 8'h84 ;
          if ( clkfrq == `CLK_74_176 )
            byte2 <= 8'h42 ;
          else
            byte2 <= 8'h43 ;
        end
        `P720_25 :
        begin
          byte1 <= 8'h84 ;
          byte2 <= 8'h45 ;
        end
        `P720_30 :
        begin
          byte1 <= 8'h84 ;
          if ( clkfrq == `CLK_74_176 )
            byte2 <= 8'h46 ;
          else
            byte2 <= 8'h47 ;
        end
        `P720_50 :
        begin
          byte1 <= 8'h84 ;
          byte2 <= 8'h49 ;
        end
        `P720_60 :
        begin
          byte1 <= 8'h84 ;
          if ( clkfrq == `CLK_74_176 )
            byte2 <= 8'h4A ;
          else
            byte2 <= 8'h4B ;
        end
        `S1080_24 :
        begin
          byte1 <= 8'h85 ;
          if ( clkfrq == `CLK_74_176 )
            byte2 <= 8'h42 ;
          else
            byte2 <= 8'h43 ;
        end
        `I1080_50 :
        begin
          byte1 <= 8'h85 ;
          byte2 <= 8'h05 ;
        end
        `I1080_60 :
        begin
          byte1 <= 8'h85 ;
          if ( clkfrq == `CLK_74_176 )
            byte2 <= 8'h06 ;
          else
            byte2 <= 8'h07 ;
        end
        `P1080_24 :
        begin
          byte1 <= 8'h85 ;
          if ( clkfrq == `CLK_74_176 )
            byte2 <= 8'hC2 ;
          else
            byte2 <= 8'hC3 ;
        end
        `P1080_25 :
        begin
          byte1 <= 8'h85 ;
          byte2 <= 8'hC5 ;
        end
        `P1080_30 :
        begin
          byte1 <= 8'h85 ;
          if ( clkfrq == `CLK_74_176 )
            byte2 <= 8'hC6 ;
          else
            byte2 <= 8'hC7 ;
        end
        `P1080_50 :
        begin
          byte1 <= 8'h89 ;
          byte2 <= 8'hC9 ;
        end
        `P1080_60 :
        begin
          byte1 <= 8'h89 ;
          if ( clkfrq == `CLK_148_35 )
            byte2 <= 8'hCA ;
          else
            byte2 <= 8'hCB ;
        end
        default :
        begin
          byte1 <= 8'h81 ;
          byte2 <= 8'h05 ;
        end
      endcase
    end
  end

  assign byte3 = smpte352_ins[7:0] ;
  assign byte4 = smpte352_ins[15:8] ;


  // SMPTE 352 Insert Data Packet state machine
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      hdstate <= `HD_IDLE ;
      hdvout <= { 10'h040, 10'h200 } ;
    end
    else if ( vclken )
    begin
      case ( hdstate )
        `HD_IDLE :
        begin
          hdvout <= vin ;
          if ( insert && smpte352_tim )   // HD ANC packet encode
            hdstate <= `HD_HDR_1 ;
        end
        `HD_HDR_1 :
        begin
          hdstate <= `HD_HDR_2 ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { 10'h000, 10'h000 } ;
          else
            hdvout <= { 10'h000, vin[9:0] } ;
        end
        `HD_HDR_2 :
        begin
          hdstate <= `HD_HDR_3 ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { 10'h3FF, 10'h3FF } ;
          else
            hdvout <= { 10'h3FF, vin[9:0] } ;
        end
        `HD_HDR_3 :
        begin
          hdstate <= `HD_DID ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { 10'h3FF, 10'h3FF } ;
          else
            hdvout <= { 10'h3FF, vin[9:0] } ;
        end
        `HD_DID :
        begin
          hdstate <= `HD_SDID ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { 10'h241, 10'h241 } ;
          else
            hdvout <= { 10'h241, vin[9:0] } ;
        end
        `HD_SDID :
        begin
          hdstate <= `HD_DCNT ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { 10'h101, 10'h101 } ;
          else
            hdvout <= { 10'h101, vin[9:0] } ;
        end
        `HD_DCNT :
        begin
          hdstate <= `HD_BYTE_1 ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { 10'h104, 10'h104 } ;
          else
            hdvout <= { 10'h104, vin[9:0] } ;
        end
        `HD_BYTE_1 :
        begin
          hdstate <= `HD_BYTE_2 ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { ~p1, p1, byte1, ~p1, p1, byte1 } ;
          else
            hdvout <= { ~p1, p1, byte1, vin[9:0] } ;
        end
        `HD_BYTE_2 :
        begin
          hdstate <= `HD_BYTE_3 ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { ~p2, p2, byte2, ~p2, p2, byte2 } ;
          else
            hdvout <= { ~p2, p2, byte2, vin[9:0] } ;
        end
        `HD_BYTE_3 :
        begin
          hdstate <= `HD_BYTE_4 ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { ~p3, p3, byte3, ~p3, p3, byte3 } ;
          else
            hdvout <= { ~p3, p3, byte3, vin[9:0] } ;
        end
        `HD_BYTE_4 :
        begin
          hdstate <= `HD_CSUM ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { ~p4, p4, byte4, ~p4, p4, byte4 } ;
          else
            hdvout <= { ~p4, p4, byte4, vin[9:0] } ;
        end
        `HD_CSUM :
        begin
          hdstate <= `HD_IDLE ;
          if ( format == `P1080_60 || format == `P1080_50 )
            hdvout <= { ~csum[8], csum[8:0], ~csum[8], csum[8:0] } ;
          else
            hdvout <= { ~csum[8], csum[8:0], vin[9:0] } ;
        end
        default :
		    begin
          hdstate <= `HD_IDLE ;
          hdvout <= { 10'h040, 10'h200 } ;
		    end
      endcase
    end
  end

  // SMPTE 352 Insert Data Packet state machine
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      sdstate <= `SD_IDLE ;
      sdvout <= { 10'h040, 10'h200 } ;
    end
    else if ( vclken )
    begin
      case ( sdstate )
        `SD_IDLE :
        begin
          sdvout <= vin ;
          if ( insert && smpte352_tim )   // HD ANC packet encode
            sdstate <= `SD_HDR_1 ;
        end
        // SD sdstate machine (type A)
        `SD_HDR_1 :
        begin
          sdvout <= { 10'h3FF, 10'h000 } ;
          sdstate <= `SD_HDR_2 ;
        end
        `SD_HDR_2 :
        begin
          sdvout <= { 10'h241, 10'h3FF } ;
          sdstate <= `SD_SDID_DC ;
        end
        `SD_SDID_DC :
        begin
          sdvout <= { 10'h104, 10'h101 } ;
          sdstate <= `SD_BYTE_12 ;
        end
        `SD_BYTE_12 :
        begin
          sdvout <= { ~p2, p2, byte2, ~p1, p1, byte1 } ;
          sdstate <= `SD_BYTE_34 ;
        end
        `SD_BYTE_34 :
        begin
          sdvout <= { ~p4, p4, byte4, ~p3, p3, byte3 } ;
          sdstate <= `SD_CSUM ;
        end
        `SD_CSUM :
        begin
          sdvout <= { 10'h040, ~csum[8], csum[8:0] } ;
          sdstate <= `SD_IDLE ;
        end
        default :
        begin
          sdvout <= { 10'h040, 10'h200 } ;
          sdstate <= `SD_IDLE ;
        end
      endcase
    end
  end


  // Output data mux
  assign vout = ( format == `I486_60 || format == `I576_50 ) ? sdvout : hdvout ;


  // Calculate the parity bits
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      p1 <= ^byte1 ;
      p2 <= ^byte2 ;
      p3 <= ^byte3 ;
      p4 <= ^byte4 ;
    end
  end


  // Calculate the checksum
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      dcnt <= 0 ;
      csum <= 0 ;
    end
    else if ( vclken )
    begin
      if ( smpte352_tim && ( dcnt == 3'b000 ) )
        dcnt <= 3'b001 ;
      else if ( dcnt != 3'b000 )
        dcnt <= dcnt + 1 ;

      if ( smpte352_tim && ( dcnt == 3'b000 ) )
        csum <= 9'h046 ;
      else if ( dcnt == 3'b001 )
        csum <= csum + { p1, byte1 } ;
      else if ( dcnt == 3'b010 )
        csum <= csum + { p2, byte2 } ;
      else if ( dcnt == 3'b011 )
        csum <= csum + { p3, byte3 } ;
      else if ( dcnt == 3'b100 )
        csum <= csum + { p4, byte4 } ;

    end
  end

  //undefine enumerated states
  `undef HD_IDLE
  `undef HD_HDR_1
  `undef HD_HDR_2
  `undef HD_HDR_3
  `undef HD_DID
  `undef HD_SDID
  `undef HD_DCNT
  `undef HD_BYTE_1
  `undef HD_BYTE_2
  `undef HD_BYTE_3
  `undef HD_BYTE_4
  `undef HD_CSUM

  //undefine enumerated states
  `undef SD_IDLE
  `undef SD_HDR_1
  `undef SD_HDR_2
  `undef SD_SDID_DC
  `undef SD_BYTE_12
  `undef SD_BYTE_34
  `undef SD_CSUM

// Done
endmodule
