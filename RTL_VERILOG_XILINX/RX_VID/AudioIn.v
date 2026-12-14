//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: AudioIn.v,v $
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
// Analyse input audio and output to I2S
// ------------------------------------------------------------------------------
// $Id: AudioIn.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: AudioIn.v,v $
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
// Revision 1.3  2008/08/07 19:27:15  justin.sibley
// Fixed lots of stuff:
//  - Genlock now functions correctly
//  - Create RAM modules for audio and missing testpattern, these should now work
//  - Cleaned up lots of video timing issues
//  - Fixed some timing problems with Xilinx Code
//  - Tidied up datapath / cleaned up video timing and delays
//  - Added TRS and Pattern timing flags
//
// Revision 1.2  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module AudioIn
(
  input wire rstN,                // Master reset input
  input wire vclk,                // Video clock input
  input wire vclken,              // Clock enable for standard definition
  input wire present,             // Input video present
  input wire [3:0] format,        // Current video format
  input wire [2:0] vtrs,          // Input TRS
  input wire [19:0] vdata,        // Video data input with embedded audio

  output wire [3:0] aud_grp_det,  // Detected audio groups

  input wire i2s_outen,           // I2S output enable
  input wire sck,                 // I2S bit clock input (at 64x audio sample rate)
  input wire ws,                  // I2S word select input
  output wire sdo,                // I2S serial audio data output
  input wire i2s_test             // Enable i2s alignment/test pattern
);

  `include "..\ipt_include.v"

  //enumerated states
  `define HD_IDLE 4'b0000
  `define HD_3FFA 4'b0001
  `define HD_3FFB 4'b0010
  `define HD_DID 4'b0011
  `define HD_DBN 4'b0100
  `define HD_DC 4'b0101
  `define HD_UDW 4'b0110
  `define HD_DONE 4'b0111
    
  `define SD_IDLE 4'b0000
  `define SD_DID_3FF 4'b0001
  `define SD_DC_DBN 4'b0010
  `define SD_UDWA 4'b0011
  `define SD_3FF_3FF 4'b0100
  `define SD_DBN_DID 4'b0101
  `define SD_UDW_DC 4'b0110
  `define SD_UDWB 4'b0111
  `define SD_DONE 4'b1000

  reg hdstate;
  reg [3:0] sdstate;
  reg wena;
  reg wsdel;
  wire ramrst;
  wire sd;
  wire hd;
  reg delv;
  wire frst;
  reg [3:0] grp;
  reg [3:0] grpdet;
  reg [3:0] i_grp_det;
  reg [3:0] udwcnt;
  reg [6:0] dccnt;
  reg [7:0] read_addr;
  reg [8:0] radd;
  reg [8:0] wadd;
  reg [23:0] audio1;
  reg [23:0] audio2;
  wire [31:0] rdat;
  reg [31:0] wdat;
  wire incr;
  reg [19:0] vdata_dly;
  reg [1:0] vdata_ones;
  reg [1:0] vdata_zeroes;

  function [31:0] hd_grp_det  ;
    input [7:0] i;
    reg [3:0] grp;
  begin
    if (i == 8'hE4)
    begin
      grp = 4'b1000;
    end
    else if (i == 8'hE5)
    begin
      grp = 4'b0100 ;
    end
    else if (i == 8'hE6)
    begin
      grp = 4'b0010 ;
    end
    else if (i == 8'hE7)
    begin
      grp = 4'b0001 ;
    end
    else
    begin
      grp = 4'b0000 ;
    end
    hd_grp_det = grp ;
  end
  endfunction

  function [31:0] sd_grp_det  ;
    input [7:0] i;
    reg [3:0] grp;
  begin
    if (i == 8'hF9)
    begin
      grp = 4'b1000 ;
    end
    else if (i == 8'hFB)
    begin
      grp = 4'b0100 ;
    end
    else if (i == 8'hFD)
    begin
      grp = 4'b0010 ;
    end
    else if (i == 8'hFF)
    begin
      grp = 4'b0001 ;
    end
    else
    begin
      grp = 4'b0000 ;
    end
    sd_grp_det = grp ;
  end
  endfunction


  // SD HD detect
  assign sd = ( format == `I576_50 || format == `I486_60 ) ? 1'b1 : 1'b0 ;
  assign hd = ~sd ;

  always @(posedge vclk)
  begin
    if ( vclken == 1'b1 )
    begin
      vdata_dly <= vdata;
      if (vdata[19:10] == 10'b1111111111) begin
        vdata_ones[1] <= 1'b1;
      end else begin
        vdata_ones[1] <= 1'b0;
      end

      if (vdata[9:0] == 10'b1111111111) begin
        vdata_ones[0] <= 1'b1;
      end else begin
        vdata_ones[0] <= 1'b0;
      end

      if (vdata[19:10] == 10'b0000000000) begin
        vdata_zeroes[1] <= 1'b1;
      end else begin
        vdata_zeroes[1] <= 1'b0;
      end

      if (vdata[9:0] == 10'b0000000000) begin
        vdata_zeroes[0] <= 1'b1;
      end else begin
        vdata_zeroes[0] <= 1'b0;
      end
    end
  end


  // Audio data packet state machine: HD
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      hdstate <= `HD_IDLE ;
    end
    else if ( vclken == 1'b1 )
    begin
      case (hdstate)
        `HD_IDLE : begin
          if ( hd == 1'b1 && vdata_zeroes[0] == 1'b1) begin
            hdstate <= `HD_3FFA ;
          end
        end
        `HD_3FFA : begin
          if ( vdata_ones[0] == 1'b1 ) begin
            hdstate <= `HD_3FFB ;
          end else begin
            hdstate <= `HD_IDLE ;
          end
        end
        `HD_3FFB : begin
          if ( vdata_ones[0] == 1'b1 ) begin
            hdstate <= `HD_DID ;
          end else begin
            hdstate <= `HD_IDLE ;
          end
        end
        `HD_DID : begin
					// IF ( vdata_dly(9 DOWNTO 0) = "--111001--" ) THEN
          if (vdata_dly[7:2] == 6'b111001) begin
            hdstate <= `HD_DBN ;
          end else begin
            hdstate <= `HD_IDLE ;
          end
        end
        `HD_DBN : begin
          hdstate <= `HD_DC ;
        end
        `HD_DC : begin
          hdstate <= `HD_UDW ;
        end
        `HD_UDW : begin
          if ( udwcnt == 4'b1111 ) begin
            hdstate <= `HD_DONE ;
          end
        end
        `HD_DONE : begin
          hdstate <= `HD_IDLE ;
        end
        default : begin
          hdstate <= `HD_IDLE ;
        end
      endcase
    end
  end


  // Audio data packet state machine: SD
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      sdstate <= `SD_IDLE ;
    end
    else if ( vclken == 1'b1 )
    begin
      case (sdstate)
        `SD_IDLE : begin
          if ( sd == 1'b1 && vdata_ones[1] == 1'b1 && vdata_zeroes[0] == 1'b1 ) begin
            sdstate <= `SD_DID_3FF ;
          end
          else if (( sd == 1'b1 && vdata_zeroes[1] == 1'b1 )) begin
            sdstate <= `SD_3FF_3FF ;
          end
        end
        `SD_DID_3FF : begin
          // IF ( vdata_dly = ( "--11111--1" & "1111111111" ) ) THEN
          if ((vdata_dly[17:13] == 5'b11111) && (vdata_dly[10] == 1'b1) && (vdata_ones[0] == 1'b1)) begin
            sdstate <= `SD_DC_DBN ;
          end else begin
            sdstate <= `SD_IDLE ;
          end
        end
        `SD_DC_DBN : begin
          sdstate <= `SD_UDWA ;
        end
        `SD_UDWA : begin
          if ( dccnt == 7'b0000010 ) begin
            sdstate <= `SD_DONE ;
          end

        end
        `SD_3FF_3FF : begin
          if ( vdata_ones == 2'b11 ) begin
            sdstate <= `SD_DBN_DID ;
          end else begin
            sdstate <= `SD_IDLE ;
          end
        end
        `SD_DBN_DID : begin
          // IF ( vdata_dly(9 DOWNTO 0) = "--11111--1" ) THEN
          if ((vdata_dly[7:3] == 5'b11111) && (vdata_dly[0] == 1'b1)) begin
            sdstate <= `SD_UDW_DC ;
          end else begin
            sdstate <= `SD_IDLE ;
          end
        end
        `SD_UDW_DC : begin
          sdstate <= `SD_UDWB ;
        end
        `SD_UDWB : begin
          if ( dccnt == 7'b0000010 ) begin
            sdstate <= `SD_DONE ;
          end

        end
        `SD_DONE : begin
          sdstate <= `SD_IDLE ;
        end
        default : begin
          sdstate <= `SD_IDLE ;
        end
      endcase
    end
  end


	// Data packet UDW counters
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      udwcnt <= {4{1'b0}} ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( hdstate == `HD_UDW )
      begin
        udwcnt <= udwcnt + 1'b1 ;
      end
      else if ( sdstate == `SD_UDWA || sdstate == `SD_UDWB || sdstate == `SD_UDW_DC )
      begin
        if ( udwcnt == 4'b0101 )
        begin
          udwcnt <= {4{1'b0}} ;
        end
        else
        begin
          udwcnt <= udwcnt + 1'b1 ;
        end
      end
      else
      begin
        udwcnt <= {4{1'b0}} ;
      end
    end
  end


	// SD only: Get DC value & counter
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      dccnt <= {7{1'b0}} ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( sdstate == `SD_DC_DBN )
      begin
        dccnt <= vdata_dly[17:11] ;
      end
      else if ( sdstate == `SD_UDW_DC )
      begin
        dccnt <= vdata_dly[7:1] ;
      end
      else if ( sdstate == `SD_UDWA || sdstate == `SD_UDWB )
      begin
        dccnt <= dccnt - 1'b1 ;
      end
      else
      begin
        dccnt <= {7{1'b0}} ;
      end
    end
  end


  // Delay TRS-V and create frame reset pulse
  always @(posedge vclk)
  begin
    if ( vclken == 1'b1 )
    begin
      delv <= vtrs[1] ;
    end
  end

  assign frst = (( vtrs[2] == 1'b0 && vtrs[1] == 1'b1 && delv == 1'b0 )) ? 1'b1 : 1'b0 ;    // Rising edge of TRS-V when TRS-F=0


  // Latch audio groups present
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      grp <= 4'b0000 ;
      grpdet <= 4'b0000 ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( hdstate == `HD_DID ) begin
        grp <= hd_grp_det ( vdata_dly[7:0] ) ;
      end
      else if (( sdstate == `SD_DBN_DID )) begin
        grp <= sd_grp_det ( vdata_dly[7:0] ) ;
      end
      else if (( sdstate == `SD_DID_3FF )) begin
        grp <= sd_grp_det ( vdata_dly[17:10] ) ;
      end
      if ( frst == 1'b1 ) begin
        grpdet <= 4'b0000 ;
      end
      else if (( hdstate == `HD_DONE || sdstate == `SD_DONE )) begin
        grpdet <= grpdet | grp ;
      end
    end
  end


  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      i_grp_det <= 4'b0000 ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( present == 1'b0 ) begin
        i_grp_det <= 4'b0000 ;
      end
      else if (( frst == 1'b1 )) begin
        i_grp_det <= grpdet ;
      end
    end
  end

  assign aud_grp_det = i_grp_det ;
  assign ramrst = ( ~ i_grp_det[0] ) | ( ~ i2s_outen ) ;


	// Get the sample values
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      audio1 <= {24{1'b0}} ;
      audio2 <= {24{1'b0}} ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( hdstate == `HD_UDW )
      begin
        case (udwcnt)
          4'b0010 :
          begin
            audio1[3:0] <= vdata_dly[7:4] ;
          end
          4'b0011 :
          begin
            audio1[11:4] <= vdata_dly[7:0] ;
          end
          4'b0100 :
          begin
            audio1[19:12] <= vdata_dly[7:0] ;
          end
          4'b0101 :
          begin
            audio1[23:20] <= vdata_dly[3:0] ;
          end
          4'b0110 :
          begin
            audio2[3:0] <= vdata_dly[7:4] ;
          end
          4'b0111 :
          begin
            audio2[11:4] <= vdata_dly[7:0] ;
          end
          4'b1000 :
          begin
            audio2[19:12] <= vdata_dly[7:0] ;
          end
          4'b1001 :
          begin
            audio2[23:20] <= vdata_dly[3:0] ;
          end
          default :
          begin
          end
        endcase
      end
      else if ( sdstate == `SD_UDWA )
      begin
        audio1[3:0] <= 4'b0000 ;
        audio2[3:0] <= 4'b0000 ;
        case (udwcnt)
          4'b0000 :
          begin
            audio1[9:4] <= vdata_dly[8:3] ;
            audio1[18:10] <= vdata_dly[18:10] ;
          end
          4'b0001 :
          begin
            audio1[23:19] <= vdata_dly[4:0] ;
            audio2[9:4] <= vdata_dly[18:13] ;
          end
          4'b0010 :
          begin
            audio2[18:10] <= vdata_dly[8:0] ;
            audio2[23:19] <= vdata_dly[14:10] ;
          end
          default :
          begin
          end
        endcase
      end
      else if ( sdstate == `SD_UDWB || sdstate == `SD_UDW_DC )
      begin
        audio1[3:0] <= 4'b0000 ;
        audio2[3:0] <= 4'b0000 ;
        case (udwcnt)
          4'b0000 :
          begin
            audio1[9:4] <= vdata_dly[18:13] ;
          end
          4'b0001 :
          begin
            audio1[18:10] <= vdata_dly[8:0] ;
            audio1[23:19] <= vdata_dly[14:10] ;
          end
          4'b0010 :
          begin
            audio2[9:4] <= vdata_dly[8:3] ;
            audio2[18:10] <= vdata_dly[18:10] ;
          end
          4'b0011 :
          begin
            audio2[23:19] <= vdata_dly[4:0] ;
          end
          default :
          begin
          end
        endcase
      end
    end
  end


	// Audio FIFO control
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      wdat <= {32{1'b0}} ;
      wena <= 1'b0 ;
      //wadd <= (OTHERS => '0') ;
      wadd <= {1'b1 , 8'h00};
    end
    else if ( vclken == 1'b1 )
    begin
      if ( grp == 4'b0001 )
      begin
        if (( hdstate == `HD_UDW  && udwcnt == 4'b0110 ) ||
           ( sdstate == `SD_UDWA && udwcnt == 4'b0010 ) ||
           ( sdstate == `SD_UDWB && udwcnt == 4'b0010 ))
        begin
          wdat <= { 8'h00 , audio1 } ;
          // wdat <= X"00905501";
          wena <= 1'b1 ;
        end
        else if (( hdstate == `HD_UDW  && udwcnt == 4'b1010 ) ||
              ( sdstate == `SD_UDWA && udwcnt == 4'b0100 ) ||
              ( sdstate == `SD_UDWB && udwcnt == 4'b0100 ))
        begin
          wdat <= { 8'h80 , audio2 } ;
		      // wdat <= X"0080C301";
          wena <= 1'b1 ;
        end
        else
        begin
          wena <= 1'b0 ;
        end
      end
      else
      begin
        wena <= 1'b0 ;
      end
      if ( wena == 1'b1 )
      begin
        wadd <= wadd + 1'b1 ;
      end
    end
  end


  // BlockRAM mapping: Port A = Audio out, Port B = Audio in
  // Ram for fifo
  ram_dual_generic_w32
  #(
    .INIT_00 (256'H00096A9000096A90000647D9000647D90003242A0003242A0000000000000000),
    .INIT_01 (256'H0015E2140015E2140012C8100012C810000FAB27000FAB27000C8BD3000C8BD3),
    .INIT_02 (256'H002223A4002223A4001F19F9001F19F9001C0B82001C0B820018F8B80018F8B8),
    .INIT_03 (256'H002E110A002E110A002B1F34002B1F34002826B9002826B90025280C0025280C),
    .INIT_04 (256'H00398CDC00398CDC0036BA1F0036BA1F0033DEF20033DEF20030FBC50030FBC5),
    .INIT_05 (256'H00447ACD00447ACD0041CE1E0041CE1E003F1749003F1749003C56BA003C56BA),
    .INIT_06 (256'H004EBFE8004EBFE8004C3FDF004C3FDF0049B4140049B41400471CEC00471CEC),
    .INIT_07 (256'H005842DC005842DC0055F5A40055F5A400539B2A00539B2A005133CC005133CC),
    .INIT_08 (256'H0060EC370060EC37005ED77C005ED77C005CB420005CB420005A8279005A8279),
    .INIT_09 (256'H0068A69E0068A69E0066CF800066CF800064E8880064E8880062F2010062F201),
    .INIT_0A (256'H006F5F02006F5F02006DCA0C006DCA0C006C2428006C2428006A6D98006A6D98),
    .INIT_0B (256'H007504D2007504D20073B5EB0073B5EB0072552C0072552C0070E2CB0070E2CB),
    .INIT_0C (256'H00798A2300798A23007884830078848300776C4E00776C4E007641AE007641AE),
    .INIT_0D (256'H007CE3CE007CE3CE007C29FB007C29FB007B5D03007B5D03007A7D04007A7D04),
    .INIT_0E (256'H007F0991007F0991007E9D55007E9D55007E1D93007E1D93007D8A5E007D8A5E),
    .INIT_0F (256'H007FF621007FF621007FD887007FD887007FA736007FA736007F6236007F6236),
    .INIT_10 (256'H007FA736007FA736007FD887007FD887007FF621007FF621007FFFFF007FFFFF),
    .INIT_11 (256'H007E1D93007E1D93007E9D55007E9D55007F0991007F0991007F6236007F6236),
    .INIT_12 (256'H007B5D03007B5D03007C29FB007C29FB007CE3CE007CE3CE007D8A5E007D8A5E),
    .INIT_13 (256'H00776C4E00776C4E007884830078848300798A2300798A23007A7D04007A7D04),
    .INIT_14 (256'H0072552C0072552C0073B5EB0073B5EB007504D2007504D2007641AE007641AE),
    .INIT_15 (256'H006C2428006C2428006DCA0C006DCA0C006F5F02006F5F020070E2CB0070E2CB),
    .INIT_16 (256'H0064E8880064E8880066CF800066CF800068A69E0068A69E006A6D98006A6D98),
    .INIT_17 (256'H005CB420005CB420005ED77C005ED77C0060EC370060EC370062F2010062F201),
    .INIT_18 (256'H00539B2A00539B2A0055F5A40055F5A4005842DC005842DC005A8279005A8279),
    .INIT_19 (256'H0049B4140049B414004C3FDF004C3FDF004EBFE8004EBFE8005133CC005133CC),
    .INIT_1A (256'H003F1749003F17490041CE1E0041CE1E00447ACD00447ACD00471CEC00471CEC),
    .INIT_1B (256'H0033DEF20033DEF20036BA1F0036BA1F00398CDC00398CDC003C56BA003C56BA),
    .INIT_1C (256'H002826B9002826B9002B1F34002B1F34002E110A002E110A0030FBC50030FBC5),
    .INIT_1D (256'H001C0B82001C0B82001F19F9001F19F9002223A4002223A40025280C0025280C),
    .INIT_1E (256'H000FAB27000FAB270012C8100012C8100015E2140015E2140018F8B80018F8B8),
    .INIT_1F (256'H0003242A0003242A000647D9000647D900096A9000096A90000C8BD3000C8BD3),
    .INIT_20 (256'HFFF69570FFF69570FFF9B827FFF9B827FFFCDBD6FFFCDBD60000000000000000),
    .INIT_21 (256'HFFEA1DECFFEA1DECFFED37F0FFED37F0FFF054D9FFF054D9FFF3742DFFF3742D),
    .INIT_22 (256'HFFDDDC5CFFDDDC5CFFE0E607FFE0E607FFE3F47EFFE3F47EFFE70748FFE70748),
    .INIT_23 (256'HFFD1EEF6FFD1EEF6FFD4E0CCFFD4E0CCFFD7D947FFD7D947FFDAD7F4FFDAD7F4),
    .INIT_24 (256'HFFC67324FFC67324FFC945E1FFC945E1FFCC210EFFCC210EFFCF043BFFCF043B),
    .INIT_25 (256'HFFBB8533FFBB8533FFBE31E2FFBE31E2FFC0E8B7FFC0E8B7FFC3A946FFC3A946),
    .INIT_26 (256'HFFB14018FFB14018FFB3C021FFB3C021FFB64BECFFB64BECFFB8E314FFB8E314),
    .INIT_27 (256'HFFA7BD24FFA7BD24FFAA0A5CFFAA0A5CFFAC64D6FFAC64D6FFAECC34FFAECC34),
    .INIT_28 (256'HFF9F13C9FF9F13C9FFA12884FFA12884FFA34BE0FFA34BE0FFA57D87FFA57D87),
    .INIT_29 (256'HFF975962FF975962FF993080FF993080FF9B1778FF9B1778FF9D0DFFFF9D0DFF),
    .INIT_2A (256'HFF90A0FEFF90A0FEFF9235F4FF9235F4FF93DBD8FF93DBD8FF959268FF959268),
    .INIT_2B (256'HFF8AFB2EFF8AFB2EFF8C4A15FF8C4A15FF8DAAD4FF8DAAD4FF8F1D35FF8F1D35),
    .INIT_2C (256'HFF8675DDFF8675DDFF877B7DFF877B7DFF8893B2FF8893B2FF89BE52FF89BE52),
    .INIT_2D (256'HFF831C32FF831C32FF83D605FF83D605FF84A2FDFF84A2FDFF8582FCFF8582FC),
    .INIT_2E (256'HFF80F66FFF80F66FFF8162ABFF8162ABFF81E26DFF81E26DFF8275A2FF8275A2),
    .INIT_2F (256'HFF8009DFFF8009DFFF802779FF802779FF8058CAFF8058CAFF809DCAFF809DCA),
    .INIT_30 (256'HFF8058CAFF8058CAFF802779FF802779FF8009DFFF8009DFFF800001FF800001),
    .INIT_31 (256'HFF81E26DFF81E26DFF8162ABFF8162ABFF80F66FFF80F66FFF809DCAFF809DCA),
    .INIT_32 (256'HFF84A2FDFF84A2FDFF83D605FF83D605FF831C32FF831C32FF8275A2FF8275A2),
    .INIT_33 (256'HFF8893B2FF8893B2FF877B7DFF877B7DFF8675DDFF8675DDFF8582FCFF8582FC),
    .INIT_34 (256'HFF8DAAD4FF8DAAD4FF8C4A15FF8C4A15FF8AFB2EFF8AFB2EFF89BE52FF89BE52),
    .INIT_35 (256'HFF93DBD8FF93DBD8FF9235F4FF9235F4FF90A0FEFF90A0FEFF8F1D35FF8F1D35),
    .INIT_36 (256'HFF9B1778FF9B1778FF993080FF993080FF975962FF975962FF959268FF959268),
    .INIT_37 (256'HFFA34BE0FFA34BE0FFA12884FFA12884FF9F13C9FF9F13C9FF9D0DFFFF9D0DFF),
    .INIT_38 (256'HFFAC64D6FFAC64D6FFAA0A5CFFAA0A5CFFA7BD24FFA7BD24FFA57D87FFA57D87),
    .INIT_39 (256'HFFB64BECFFB64BECFFB3C021FFB3C021FFB14018FFB14018FFAECC34FFAECC34),
    .INIT_3A (256'HFFC0E8B7FFC0E8B7FFBE31E2FFBE31E2FFBB8533FFBB8533FFB8E314FFB8E314),
    .INIT_3B (256'HFFCC210EFFCC210EFFC945E1FFC945E1FFC67324FFC67324FFC3A946FFC3A946),
    .INIT_3C (256'HFFD7D947FFD7D947FFD4E0CCFFD4E0CCFFD1EEF6FFD1EEF6FFCF043BFFCF043B),
    .INIT_3D (256'HFFE3F47EFFE3F47EFFE0E607FFE0E607FFDDDC5CFFDDDC5CFFDAD7F4FFDAD7F4),
    .INIT_3E (256'HFFF054D9FFF054D9FFED37F0FFED37F0FFEA1DECFFEA1DECFFE70748FFE70748),
    .INIT_3F (256'HFFFCDBD6FFFCDBD6FFF9B827FFF9B827FFF69570FFF69570FFF3742DFFF3742D)
  )
  i2s_output_fifo  
  (
    .CLKB   (sck),
    .ENB    (incr),
    .ADDRB  (radd),
    .DOB    (rdat),

    .CLKA   (vclk),
    .ENA    (vclken),
    .WEA    (wena),
    .ADDRA  (wadd),
    .DIA    (wdat)
  ) ;


  i2s_transmit u_i2s_transmit
  (
    .SCK    (sck),
    .SDA    (sdo),
    .WS     (ws),
    .EN     (i2s_outen),
    .TEST   (i2s_test),
    .D      (rdat[23:0]),
    .INCR   (incr)
  );

  always @(negedge rstN or posedge sck)
  begin
    if ( ~rstN )
      read_addr <= 0;
    else
    begin
      wsdel <= ws;
      if ( incr )
      begin
        if ( ws )
          read_addr <= read_addr + 1;

        radd <= { read_addr, wsdel };
      end
    end
  end

  //undefine enumerated states
  `undef SD_IDLE
  `undef SD_DID_3FF
  `undef SD_DC_DBN
  `undef SD_UDWA
  `undef SD_3FF_3FF
  `undef SD_DBN_DID
  `undef SD_UDW_DC
  `undef SD_UDWB
  `undef SD_DONE
  `undef HD_IDLE 
  `undef HD_3FFA 
  `undef HD_3FFB 
  `undef HD_DID 
  `undef HD_DBN 
  `undef HD_DC 
  `undef HD_UDW 
  `undef HD_DONE 

endmodule
