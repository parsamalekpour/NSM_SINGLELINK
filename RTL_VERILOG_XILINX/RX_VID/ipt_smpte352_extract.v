//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_smpte352_extract.v,v $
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
// Extracts data from SMPTE352 VPID packets in incoming video.
//
// ------------------------------------------------------------------------------
// $Id: ipt_smpte352_extract.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_smpte352_extract.v,v $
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
module ipt_smpte352_extract
(
  input wire rstN,                  // System reset
  input wire vclk,                  // Video clock
  input wire vclken,                // Clock enable for SD
  input wire present,               // Input video present
  input wire [3:0] format,          // Input video format bus
  input wire [2:0] vtrs,            // Input TRS
  input wire [19:0] vdata,          // Input video bus

  output wire [31:0] smpte352_ext,  // SMPTE 352 bytes 1,2,3,4
  output reg smpte352_det           // SMPTE 352 packet detected
);

  `include "..\ipt_include.v"
  
  //enumerated states
  `define HD_IDLE 4'b0000
  `define HD_HDR_1 4'b0001
  `define HD_HDR_2 4'b0010
  `define HD_DID 4'b0011
  `define HD_SDID 4'b0100
  `define HD_DCNT 4'b0101
  `define HD_BYTE_1 4'b0110
  `define HD_BYTE_2 4'b0111
  `define HD_BYTE_3 4'b1000
  `define HD_BYTE_4 4'b1001
  `define HD_DONE 4'b1010

  //enumerated states
  `define SD_IDLE 4'b0000
  `define SD_HDR_A1 4'b0001
  `define SD_HDR_A2 4'b0010
  `define SD_BYTE_A1 4'b0011
  `define SD_BYTE_A2 4'b0100
  `define SD_HDR_B1 4'b0101
  `define SD_HDR_B2 4'b0110
  `define SD_HDR_B3 4'b0111
  `define SD_BYTE_B1 4'b1000
  `define SD_BYTE_B2 4'b1001
  `define SD_DONE 4'b1010

  reg [3:0] hdstate;
  reg [3:0] sdstate;
  reg delv;
  reg pdet;
  reg [7:0] hdbyte1;
  reg [7:0] hdbyte2;
  reg [7:0] hdbyte3;
  reg [7:0] hdbyte4;
  reg [7:0] sdbyte1;
  reg [7:0] sdbyte2;
  reg [7:0] sdbyte3;
  reg [7:0] sdbyte4;
  reg [1:0] vdata_ones;
  reg [1:0] vdata_zero;
  reg [1:0] vdata_did;
  reg [1:0] vdata_sdid;
  reg [1:0] vdata_dcnt;
  reg [19:0] vdata_dly;

  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      vdata_dly <= vdata;

      if (vdata[19:10] == 10'h000)
        vdata_zero[1] <= 1'b1;
      else
        vdata_zero[1] <= 1'b0;
        
      if (vdata[9:0] == 10'h000)
        vdata_zero[0] <= 1'b1;
      else
        vdata_zero[0] <= 1'b0;

      if (vdata[19:10] == 10'h3FF)
        vdata_ones[1] <= 1'b1;
      else
        vdata_ones[1] <= 1'b0;

      if (vdata[9:0] == 10'h3FF)
        vdata_ones[0] <= 1'b1;
      else
        vdata_ones[0] <= 1'b0;

      if (vdata[19:10] == 10'h241)
        vdata_did[1] <= 1'b1;
      else
        vdata_did[1] <= 1'b0;

      if (vdata[9:0] == 10'h241)
        vdata_did[0] <= 1'b1;
      else
        vdata_did[0] <= 1'b0;

      if (vdata[19:10] == 10'h101)
        vdata_sdid[1] <= 1'b1;
      else
        vdata_sdid[1] <= 1'b0;

      if (vdata[9:0] == 10'h101)
        vdata_sdid[0] <= 1'b1;
      else
        vdata_sdid[0] <= 1'b0;

      if (vdata[19:10] == 10'h104)
        vdata_dcnt[1] <= 1'b1;
      else
        vdata_dcnt[1] <= 1'b0;

      if (vdata[9:0] == 10'h104)
        vdata_dcnt[0] <= 1'b1;
      else
        vdata_dcnt[0] <= 1'b0;
    end
  end

  // Audio Data Packet state machine
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
      hdstate <= `HD_IDLE ;
    else if ( vclken )
    begin
      case (hdstate)
        `HD_IDLE :
          if ( vdata_zero[1] )          // HD ANC packet decode
            hdstate <= `HD_HDR_1 ;

        // HD hdstate machine
        `HD_HDR_1 :
        begin
          // IF ( vdata_dly(19 DOWNTO 10) = "1111111111" ) THEN
          if ( vdata_ones[1] )
            hdstate <= `HD_HDR_2 ;
          else
            hdstate <= `HD_IDLE ;
        end
        `HD_HDR_2 :
        begin
          // IF ( vdata_dly(19 DOWNTO 10) = "1111111111" ) THEN
          if ( vdata_ones[1] )
            hdstate <= `HD_DID ;
          else
            hdstate <= `HD_IDLE ;
        end
        `HD_DID :
        begin
          // IF ( vdata_dly(19 DOWNTO 10) = "1001000001" ) THEN
          if ( vdata_did[1] )
            hdstate <= `HD_SDID ;
          else
            hdstate <= `HD_IDLE ;
        end
        `HD_SDID :
        begin
          // IF ( vdata_dly(19 DOWNTO 10) = "0100000001" ) THEN
          if ( vdata_sdid[1] )
            hdstate <= `HD_DCNT ;
          else
            hdstate <= `HD_IDLE ;
        end
        `HD_DCNT :
        begin
          // IF ( vdata_dly(19 DOWNTO 10) = "0100000100" ) THEN
          if ( vdata_dcnt[1] )
            hdstate <= `HD_BYTE_1 ;
          else
            hdstate <= `HD_IDLE ;
        end
        `HD_BYTE_1 : hdstate <= `HD_BYTE_2 ;
        `HD_BYTE_2 : hdstate <= `HD_BYTE_3 ;
        `HD_BYTE_3 : hdstate <= `HD_BYTE_4 ;
        `HD_BYTE_4 : hdstate <= `HD_DONE ;
        default    : hdstate <= `HD_IDLE ;
      endcase
    end
  end

  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
      sdstate <= `SD_IDLE ;
    else if ( vclken )
    begin
      case (sdstate)
        `SD_IDLE :
        begin
          if ( vdata_ones[1] && vdata_zero[0] )
            sdstate <= `SD_HDR_A1 ;
          // ELSIF ( vdata_dly(19 DOWNTO 10) = "0000000000" ) THEN
          else if ( vdata_zero[1] )
            sdstate <= `SD_HDR_B1 ;
        end
        // SD sdstate machine (type A)
        `SD_HDR_A1 :
        begin
          // IF ( vdata_dly = "10010000011111111111" ) THEN
          if ( vdata_did[1] && vdata_ones[0] )
            sdstate <= `SD_HDR_A2 ;
          else
            sdstate <= `SD_IDLE ;
        end
        `SD_HDR_A2 :
        begin
          // IF ( vdata_dly = "01000001000100000001" ) THEN
          if ( vdata_dcnt[1] && vdata_sdid[0] )
            sdstate <= `SD_BYTE_A1 ;
          else
            sdstate <= `SD_IDLE ;
        end
        `SD_BYTE_A1 : sdstate <= `SD_BYTE_A2 ;
        `SD_BYTE_A2 : sdstate <= `SD_DONE ;

        // SD sdstate machine (type B)
        `SD_HDR_B1 :
        begin
          // IF ( vdata_dly = "11111111111111111111" ) THEN
          if ( vdata_ones == 2'b11 )
            sdstate <= `SD_HDR_B2 ;
          else
            sdstate <= `SD_IDLE ;
        end
        `SD_HDR_B2 :
        begin
          // IF ( vdata_dly = "0100000001 1001000001" ) THEN
          if ( vdata_sdid[1] && vdata_did[0] )
            sdstate <= `SD_HDR_B3 ;
          else
            sdstate <= `SD_IDLE ;
        end
        `SD_HDR_B3 :
        begin
          // IF ( vdata_dly(9 DOWNTO 0) = "0100000100" ) THEN
          if ( vdata_dcnt[0] )
            sdstate <= `SD_BYTE_B1 ;
          else
            sdstate <= `SD_IDLE ;
        end
        `SD_BYTE_B1 : sdstate <= `SD_BYTE_B2 ;
        `SD_BYTE_B2 : sdstate <= `SD_DONE ;
        `SD_DONE    : sdstate <= `SD_IDLE ;
        default     : sdstate <= `SD_IDLE ;
      endcase
    end
  end


  // Latch the data bytes
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      hdbyte1 <= 0 ;
      hdbyte2 <= 0 ;
      hdbyte3 <= 0 ;
      hdbyte4 <= 0 ;
      sdbyte1 <= 0 ;
      sdbyte2 <= 0 ;
      sdbyte3 <= 0 ;
      sdbyte4 <= 0 ;
    end
    else if ( vclken )
    begin
      if ( hdstate == `HD_BYTE_1 )
        hdbyte1 <= vdata_dly[17:10] ;

      if ( hdstate == `HD_BYTE_2 )
        hdbyte2 <= vdata_dly[17:10] ;

      if ( hdstate == `HD_BYTE_3 )
        hdbyte3 <= vdata_dly[17:10] ;

      if ( hdstate == `HD_BYTE_4 )
        hdbyte4 <= vdata_dly[17:10] ;

      if ( sdstate == `SD_BYTE_A1 )
      begin
        sdbyte1 <= vdata_dly[7:0] ;
        sdbyte2 <= vdata_dly[17:10] ;
      end

      if ( sdstate == `SD_BYTE_A2 )
      begin
        sdbyte3 <= vdata_dly[7:0] ;
        sdbyte4 <= vdata_dly[17:10] ;
      end
      if ( sdstate == `SD_HDR_B3 )
        sdbyte1 <= vdata_dly[17:10] ;

      if ( sdstate == `SD_BYTE_B1 )
      begin
        sdbyte2 <= vdata_dly[7:0] ;
        sdbyte3 <= vdata_dly[17:10] ;
      end

      if ( sdstate == `SD_BYTE_B2 )
        sdbyte4 <= vdata_dly[7:0] ;
    end
  end

  assign smpte352_ext = ( format == `I486_60 || format == `I576_50 ) ? { sdbyte4, sdbyte3, sdbyte2, sdbyte1 } : { hdbyte4, hdbyte3, hdbyte2, hdbyte1 } ;

  // Packet present indication
  always @( posedge vclk )
  begin
    if ( vclken )
    begin
      delv <= vtrs[1] ;

      if ( ~vtrs[2] && vtrs[1] && ~delv )    // Rising edge of TRS-V when TRS-F=0
        pdet <= 1'b0 ;
      else if ( ( sdstate == `SD_DONE ) || ( hdstate == `HD_DONE ) )
        pdet <= 1'b1 ;

      if ( ~present )
        smpte352_det <= 1'b0 ;
      else if ( ~vtrs[2] && vtrs[1] && ~delv )
        smpte352_det <= pdet ;
    end
  end

  //undefine enumerated states
  `undef HD_IDLE
  `undef HD_HDR_1
  `undef HD_HDR_2
  `undef HD_DID
  `undef HD_SDID
  `undef HD_DCNT
  `undef HD_BYTE_1
  `undef HD_BYTE_2
  `undef HD_BYTE_3
  `undef HD_BYTE_4
  `undef HD_DONE

  //undefine enumerated states
  `undef SD_IDLE
  `undef SD_HDR_A1
  `undef SD_HDR_A2
  `undef SD_BYTE_A1
  `undef SD_BYTE_A2
  `undef SD_HDR_B1
  `undef SD_HDR_B2
  `undef SD_HDR_B3
  `undef SD_BYTE_B1
  `undef SD_BYTE_B2
  `undef SD_DONE

// Done
endmodule
