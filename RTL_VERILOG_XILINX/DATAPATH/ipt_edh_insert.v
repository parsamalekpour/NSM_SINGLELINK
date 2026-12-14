//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_edh_insert.v,v $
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
// EDH Error detection inserter
//
// ------------------------------------------------------------------------------
// $Id: ipt_edh_insert.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_edh_insert.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.2  2008/09/02 09:09:46  justin.sibley
// Fix EDH Check
//
// Revision 1.1  2008/08/15 14:41:17  justin.sibley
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
module ipt_edh_insert
(
  input wire rstN,            // System reset
  input wire vclk,            // Video clock
  input wire vclken,          // Video clock enable
  input wire [3:0] format,    // Input video format bus
  input wire insert,          // Enable packet insertion
  input wire [2:0] fvh,
  input wire edh_err_ins,     // Deliberately insert EDH error
  input wire edh_ap_tim,      // Timing for packet insertion
  input wire edh_ff_tim,      // Timing for packet insertion
  input wire edh_in_tim,      // Timing for packet insertion
  input wire [19:0] vin,      // Video input bus
  output wire [19:0] vout     // Video with EDH packets inserted
) ;

  `include "..\ipt_include.v"

  //enumerated states
  `define IDLE      4'b0000
  `define EDH_HDR1  4'b0001
  `define EDH_HDR2  4'b0010
  `define DBN_DID   4'b0011
  `define UDW1      4'b0100
  `define UDW2      4'b0101
  `define UDW3      4'b0110
  `define UDW4      4'b0111
  `define UDW5      4'b1000
  `define UDW6      4'b1001
  `define UDW7      4'b1010
  `define UDW8      4'b1011
  `define CHECK     4'b1100

  reg [3:0] state;
  wire [2:0] edherr;
  reg [2:0] ap;
  reg [2:0] ff;
  reg [8:0] csum;
  reg [8:0] lsum;
  reg [8:0] msum;
  reg [15:0] ffcrc;
  reg [15:0] apcrc;
  reg [19:0] ivout;
  reg [9:0] hcnt;
  reg [9:0] vcnt;
  reg h_dly;

  function [31:0] edh_crc ;
    input [19:0] data_in ;
    input [15:0] crc_in ;
    reg [15:0] crc;
  begin
    crc[15] = crc_in[8] ^ crc_in[0] ^ data_in[0] ^ data_in[8] ^ crc_in[15] ^ crc_in[11] ^ crc_in[7] ^ data_in[7] ^ data_in[11] ^ data_in[15] ^ data_in[19];
    crc[14] = crc_in[7] ^ data_in[7] ^ crc_in[14] ^ crc_in[10] ^ crc_in[6] ^ data_in[6] ^ data_in[10] ^ data_in[14] ^ data_in[18];
    crc[13] = crc_in[6] ^ data_in[6] ^ crc_in[13] ^ crc_in[9] ^ crc_in[5] ^ data_in[5] ^ data_in[9] ^ data_in[13] ^ data_in[17];
    crc[12] = crc_in[5] ^ data_in[5] ^ crc_in[12] ^ crc_in[8] ^ crc_in[4] ^ data_in[4] ^ data_in[8] ^ data_in[12] ^ data_in[16];
    crc[11] = crc_in[15] ^ crc_in[4] ^ data_in[4] ^ crc_in[11] ^ crc_in[7] ^ crc_in[3] ^ data_in[3] ^ data_in[7] ^ data_in[11] ^ data_in[15];
    crc[10] = crc_in[14] ^ crc_in[3] ^ data_in[3] ^ crc_in[10] ^ crc_in[6] ^ crc_in[2] ^ data_in[2] ^ data_in[6] ^ data_in[10] ^ data_in[14] ^ crc_in[8] ^ crc_in[0] ^ data_in[0] ^ data_in[8] ^ crc_in[15] ^ crc_in[11] ^ crc_in[7] ^ data_in[7] ^ data_in[11] ^ data_in[15] ^ data_in[19];
    crc[9]  = crc_in[13] ^ crc_in[2] ^ data_in[2] ^ crc_in[9] ^ crc_in[5] ^ crc_in[1] ^ data_in[1] ^ data_in[5] ^ data_in[9] ^ data_in[13] ^ crc_in[7] ^ data_in[7] ^ crc_in[14] ^ crc_in[10] ^ crc_in[6] ^ data_in[6] ^ data_in[10] ^ data_in[14] ^ data_in[18];
    crc[8]  = crc_in[12] ^ crc_in[1] ^ data_in[1] ^ crc_in[8] ^ crc_in[4] ^ crc_in[0] ^ data_in[0] ^ data_in[4] ^ data_in[8] ^ data_in[12] ^ crc_in[6] ^ data_in[6] ^ crc_in[13] ^ crc_in[9] ^ crc_in[5] ^ data_in[5] ^ data_in[9] ^ data_in[13] ^ data_in[17];
    crc[7]  = crc_in[11] ^ crc_in[0] ^ data_in[0] ^ crc_in[7] ^ crc_in[3] ^ data_in[3] ^ data_in[7] ^ data_in[11] ^ crc_in[5] ^ data_in[5] ^ crc_in[12] ^ crc_in[8] ^ crc_in[4] ^ data_in[4] ^ data_in[8] ^ data_in[12] ^ data_in[16];
    crc[6]  = crc_in[10] ^ crc_in[6] ^ crc_in[2] ^ data_in[2] ^ data_in[6] ^ data_in[10] ^ crc_in[15] ^ crc_in[4] ^ data_in[4] ^ crc_in[11] ^ crc_in[7] ^ crc_in[3] ^ data_in[3] ^ data_in[7] ^ data_in[11] ^ data_in[15];
    crc[5]  = crc_in[9] ^ crc_in[5] ^ crc_in[1] ^ data_in[1] ^ data_in[5] ^ data_in[9] ^ crc_in[14] ^ crc_in[3] ^ data_in[3] ^ crc_in[10] ^ crc_in[6] ^ crc_in[2] ^ data_in[2] ^ data_in[6] ^ data_in[10] ^ data_in[14];
    crc[4]  = crc_in[8] ^ crc_in[4] ^ crc_in[0] ^ data_in[0] ^ data_in[4] ^ data_in[8] ^ crc_in[13] ^ crc_in[2] ^ data_in[2] ^ crc_in[9] ^ crc_in[5] ^ crc_in[1] ^ data_in[1] ^ data_in[5] ^ data_in[9] ^ data_in[13];
    crc[3]  = crc_in[3] ^ data_in[3] ^ crc_in[12] ^ crc_in[1] ^ data_in[1] ^ crc_in[4] ^ data_in[4] ^ data_in[12] ^ crc_in[15] ^ crc_in[11] ^ data_in[11] ^ data_in[15] ^ data_in[19];
    crc[2]  = crc_in[2] ^ data_in[2] ^ crc_in[11] ^ crc_in[0] ^ data_in[0] ^ crc_in[3] ^ data_in[3] ^ data_in[11] ^ crc_in[14] ^ crc_in[10] ^ data_in[10] ^ data_in[14] ^ data_in[18];
    crc[1]  = crc_in[1] ^ data_in[1] ^ crc_in[10] ^ crc_in[2] ^ data_in[2] ^ data_in[10] ^ crc_in[13] ^ crc_in[9] ^ data_in[9] ^ data_in[13] ^ data_in[17];
    crc[0]  = crc_in[0] ^ data_in[0] ^ crc_in[9] ^ crc_in[1] ^ data_in[1] ^ data_in[9] ^ crc_in[12] ^ crc_in[8] ^ data_in[8] ^ data_in[12] ^ data_in[16];
    edh_crc = crc;
  end
  endfunction

  // EDH error insertion
  assign edherr = ( ~edh_err_ins ) ? 3'b100 : 3'b011 ;

  //DEBUG: EDH Position Counters  
  always @ ( posedge vclk )
  begin
    if ( vclken )
    begin
      h_dly <= fvh[0];
      if ( h_dly && ~fvh[0] )
        hcnt <= 10'h001;
      else
        hcnt <= hcnt + 1;
    end
  end

  // EDH Data Packet state machine
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      state <= `IDLE ;
      ivout <= 0 ;
    end
    else if ( vclken )
    begin
      case ( state )
        `IDLE :
        begin
          ivout <= vin ;
          if ( ( format == `I576_50 || format == `I486_60 ) && insert && edh_in_tim )
            state <= `EDH_HDR1 ;
        end
        `EDH_HDR1 :
        begin
          ivout <= { 10'h000 , vin[9:0] } ;
          state <= `EDH_HDR2 ;
        end
        `EDH_HDR2 :
        begin
          ivout <= { 10'h3FF, 10'h3FF } ;
          state <= `DBN_DID ;
        end
        `DBN_DID :
        begin
          ivout <= { 10'h200, 10'h1F4 } ;
          state <= `UDW1 ;
        end
        `UDW1 :
        begin                  // Picture word 0 & DC
          ivout <= { ~ap[0], ap[0], apcrc[5:0], 2'b00, 10'h110 } ;
          state <= `UDW2 ;
        end
        `UDW2 :
        begin                  // Picture word 2 & Picture word 1
          ivout <= { ~ap[2], ap[2], 2'b10, apcrc[15:12], 2'b00, ~ap[1], ap[1], apcrc[11:6], 2'b00 } ;
          state <= `UDW3 ;
        end
        `UDW3 :
        begin                  // Full-field 1 & Full-field 0
          ivout <= { ~ff[1], ff[1], ffcrc[11:6], 2'b00, ~ff[0], ff[0], ffcrc[5:0], 2'b00 } ;
          state <= `UDW4 ;
        end
        `UDW4 :
        begin                  // ANC flags & Full-field 2
          ivout <= { 10'h200, ~ff[2], ff[2], 2'b10, ffcrc[15:12], 2'b00 } ;
          state <= `UDW5 ;
        end
        `UDW5 :
        begin                  // Full-field flags & Picture flags
          ivout <= { 10'h200, 10'h200 } ;
          state <= `UDW6 ;
        end
        `UDW6 :
        begin                  // Reserved words 1,2
          ivout <= { 10'h200, 10'h200 } ;
          state <= `UDW7 ;
        end
        `UDW7 :
        begin                  // Reserved words 3,4
          ivout <= { 10'h200, 10'h200 } ;
          state <= `UDW8 ;
        end
        `UDW8 :
        begin                  // Reserved words 5,6
          ivout <= { 10'h200, 10'h200 } ;
          state <= `CHECK ;
        end
        `CHECK :
        begin                  // Checksum & Reserved word 7
          ivout <= { ~csum[8], csum, 10'h200 } ;
          state <= `IDLE ;
        end
        default :
        begin
          ivout <= vin ;
          state <= `IDLE ;
        end
      endcase
    end
  end

  assign vout = ivout ;


  // Active picture & full-field CRC calculations      
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      apcrc <= 0 ;
      ffcrc <= 0 ;
    end
    else if ( vclken )
    begin
      if ( state == `CHECK )
        apcrc <= { 15'h0000 , edh_err_ins } ;
      else if ( edh_ap_tim )
        apcrc <= edh_crc ( vin, apcrc ) ;

      if ( state == `CHECK )
        ffcrc <= 0 ;
      else if ( edh_ff_tim )
        ffcrc <= edh_crc ( vin, ffcrc ) ;
    end
  end


  // Latch CRC parity bits      
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      ap <= 0 ;
      ff <= 0 ;
    end
    else if ( vclken )
    begin
      if ( state == `DBN_DID )
      begin
        ap[0] <= ^apcrc[5:0] ;
        ap[1] <= ^apcrc[11:6] ;
        ap[2] <= ~^apcrc[15:12] ;

        ff[0] <= ^ffcrc[5:0] ;
        ff[1] <= ^ffcrc[11:6] ;
        ff[2] <= ~^ffcrc[15:12] ;
      end
    end
  end


  // ANC packet checksum calculation      
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      msum <= 0 ;
      lsum <= 0 ;
      csum <= 0 ;
    end
    else if ( vclken )
    begin
      if ( state == `DBN_DID )
      begin
        lsum <= 0 ;
        msum <= 0 ;
      end
      else
      begin
        lsum <= lsum + ivout[8:0] ;
        msum <= msum + ivout[18:10] ;
      end
      csum <= lsum + msum ;
    end
  end

  //undefine enumerated states
  `undef IDLE
  `undef EDH_HDR1
  `undef EDH_HDR2
  `undef DBN_DID
  `undef UDW1
  `undef UDW2
  `undef UDW3
  `undef UDW4
  `undef UDW5
  `undef UDW6
  `undef UDW7
  `undef UDW8
  `undef CHECK

// Done
endmodule
