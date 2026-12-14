//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: Descrambler.v,v $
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
// Descramble input video.  Uses a barrel shift to search for input TRS sequences
// in order to lock onto incoming video.
//
// ------------------------------------------------------------------------------
// $Id: Descrambler.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: Descrambler.v,v $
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
module Descrambler
(
  input wire rstN,              // System reset
  input wire clk,               // Input video clock at 74.25MHz nominal
  input wire clken,             // Clock enable for standard-definition
  input wire [2:0] clkfrq,      // Detected input clock frequency
  input wire [19:0] i,          // Scrambled video input from LVDS I/F
  output reg [2:0] trs,         // Input TRS signals
  output wire present,          // Valid signal present
  output reg [19:0] vout        // Descrambled input video
);

  parameter G_SIMULATION = "FALSE";

  reg [7:0] t ;
  reg [4:0] s ;
  reg [9:0] n, ok ;
  reg [13:0] u ;
  reg [19:0] e, o, p ;
  reg [35:0] d;
  reg [39:0] a, b, c ;
  wire [39:0] w ;
  reg [19:0] e_d1 ;
  reg [19:0] e_d2 ;
  reg [19:0] e_d3 ;
  reg [19:0] e_d4 ;

  reg [2:0] trs_reg ;


  // SMPTE descrambler
  always @(posedge clk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      o <= 0 ;
      n <= 0 ;
      p <= 0 ;
    end
    else if ( clken )
    begin
      o[0] <= n[0] ^ n[4]  ^ n[9]  ^ i[0] ;
      o[1] <= n[1] ^ n[5]  ^ i[0]  ^ i[1] ;
      o[2] <= n[2] ^ n[6]  ^ i[1]  ^ i[2] ;
      o[3] <= n[3] ^ n[7]  ^ i[2]  ^ i[3] ;
      o[4] <= n[4] ^ n[8]  ^ i[3]  ^ i[4] ;
      o[5] <= n[5] ^ n[9]  ^ i[0]  ^ i[5]  ^ i[4] ;
      o[6] <= n[6] ^ i[0]  ^ i[1]  ^ i[5]  ^ i[6] ;
      o[7] <= n[7] ^ i[1]  ^ i[2]  ^ i[6]  ^ i[7] ;
      o[8] <= n[8] ^ i[2]  ^ i[3]  ^ i[7]  ^ i[8] ;
      o[9] <= n[9] ^ i[0]  ^ i[3]  ^ i[4]  ^ i[8]  ^ i[9] ;
      o[10] <= i[0] ^ i[1]  ^ i[4]  ^ i[5]  ^ i[9]  ^ i[10] ;
      o[11] <= i[1] ^ i[2]  ^ i[5]  ^ i[6]  ^ i[10] ^ i[11] ;
      o[12] <= i[2] ^ i[3]  ^ i[6]  ^ i[7]  ^ i[11] ^ i[12] ;
      o[13] <= i[3] ^ i[4]  ^ i[7]  ^ i[8]  ^ i[12] ^ i[13] ;
      o[14] <= i[4] ^ i[5]  ^ i[8]  ^ i[9]  ^ i[13] ^ i[14] ;
      o[15] <= i[5] ^ i[6]  ^ i[9]  ^ i[10] ^ i[14] ^ i[15] ;
      o[16] <= i[6] ^ i[7]  ^ i[10] ^ i[11] ^ i[15] ^ i[16] ;
      o[17] <= i[7] ^ i[8]  ^ i[11] ^ i[12] ^ i[16] ^ i[17] ;
      o[18] <= i[8] ^ i[9]  ^ i[12] ^ i[13] ^ i[17] ^ i[18] ;
      o[19] <= i[9] ^ i[10] ^ i[13] ^ i[14] ^ i[18] ^ i[19] ;

      n[0] <= i[10] ^ i[11] ;
      n[1] <= i[11] ^ i[12] ;
      n[2] <= i[12] ^ i[13] ;
      n[3] <= i[13] ^ i[14] ;
      n[4] <= i[14] ^ i[15] ;
      n[5] <= i[15] ^ i[16] ;
      n[6] <= i[16] ^ i[17] ;
      n[7] <= i[17] ^ i[18] ;
      n[8] <= i[18] ^ i[19] ;
      n[9] <= i[19] ;

      p <= o ;
    end
  end

  assign w = { o, p } ;


  // Barrel shift decoded data by "s" bits
  always @(posedge clk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      a <= 0 ;
      b <= 0 ;
      c <= 0 ;
      d <= 0 ;
      e <= 0 ;
    end
    else if ( clken )
    begin
      if ( s[0] )
        a <= { 1'b0, w[39:1] } ;
      else
        a <= w ;

      if ( s[1] )
        b <= { 2'b00, a[39:2] } ;
      else
        b <= a ;

      if ( s[2] )
        c <= { 4'b0000, b[39:4] } ;
      else
        c <= b ;

      if ( s[3] )
        d <= { 4'b0000, c[39:8] } ;
      else
        d <= c[35:0] ;

      if ( s[4] )
        e <= d[35:16] ;
      else
        e <= d[19:0] ;
    end
  end


  // Detect trs pattern
  always @(posedge clk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      t <= 0 ;
      trs_reg <= 0 ;
    end
    else if ( clken )
    begin
      if ( clkfrq != 3'b000 )     // HD & 3G operation
      begin
        if ( e == 20'hFFFFF )
          t[0] <= 1'b1 ;
        else
          t[0] <= 1'b0 ;

        if ( ( e == 20'h00000 ) && t[0] )
          t[1] <= 1'b1 ;
        else
          t[1] <= 1'b0 ;

        if ( ( e == 20'h00000 ) && t[1] )
          t[2] <= 1'b1 ;
        else
          t[2] <= 1'b0 ;

        if ( t[2] )
          trs_reg <= e[8:6] ;
      end
      else                        // SD operation
      begin
        if ( e == 20'h003FF )
          t[0] <= 1'b1 ;
        else
          t[0] <= 1'b0 ;

        if ( e[19] && ( e[9:0] == 10'h000 ) && t[0] )
        begin
          trs_reg <= e[18:16] ;
          t[2] <= 1'b1 ;
        end
        else
          t[2] <= 1'b0 ;
      end
      t[7:3] <= t[6:2] ;
    end
  end


  // trs detect time-out
  always @(posedge clk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      s <= 0 ;
      u <= 0 ;
      ok <= 0 ;
    end
    else if ( clken )
    begin
      if ( t[2] || u[13] )
        u <= 0 ;
      else
        u <= u + 1 ;

      if ( u[13] )
        s <= s + 1 ;

      if ( u[13] )
        ok <= 0 ;
      else if ( t[2] && ~ok[9] )
        ok <= ok + 1 ;

    end
  end

  assign present = ok[9] ;
 

  // Output registers
  always @(posedge clk or negedge rstN)
  begin
    if ( ~rstN )
      vout <= 0 ;
    else if ( clken )
    begin
      e_d1 <= e;
      e_d2 <= e_d1;
      e_d3 <= e_d2;
      e_d4 <= e_d3;

      vout <= e_d4;
      //Fiddle with the timing slightly so that it appears around the TRS Sequences
      //The rising edge H and edges of F and V should occur with the first 3FF of EAV
      //and falling edge H should occur with the first pixel of the line.

      if ( clkfrq == 3'b000 )
      begin
        if ( t[4] && trs_reg[0] )
          trs <= trs_reg;
        else if ( t[6] && ~trs_reg[0] )
          trs <= trs_reg;
      end
      else
      begin
        if ( t[3] && trs_reg[0] )
          trs <= trs_reg;
        else if ( t[7] && ~trs_reg[0] )
          trs <= trs_reg;
      end
    end
  end


// Finished
endmodule
