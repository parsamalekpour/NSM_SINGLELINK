//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_edh_chk.v,v $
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
// Check EDH on input video.  Counts errors and has holdover mode option.
//
// ------------------------------------------------------------------------------
// $Id: ipt_edh_chk.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_edh_chk.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.3  2008/09/02 09:09:46  justin.sibley
// Fix EDH Check
//
// Revision 1.2  2008/08/19 20:43:37  justin.sibley
// Fixed a few bugs
// Removed debug from switches IF
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
// Initial Checkin post divide
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_edh_chk
(
  input wire rstN,                      // System reset
  input wire vclk,                      // Video clock
  input wire vclken,                    // Clock enable for SD
  input wire present,                   // Input video present
  input wire [3:0] format,              // Input video format bus
  input wire [2:0] trs,                 // Input TRS
  input wire [19:0] vdata,              // Input video bus
  input wire rst_cnt,                   // EDH Error Counter Reset
  input wire edh_cnt_inhibit,

  output wire [31:0] edh_data,          // EDH input status
  output wire [15:0] status_apcrc_err,  // Full 16 bit err counters
  output wire [15:0] status_ffcrc_err
);

  `include "..\ipt_include.v"

  //enumerated states
  `define IDLE    4'b0000
  `define EDH_HDR 4'b0001
  `define DBN_DID 4'b0010
  `define UDW1    4'b0011
  `define UDW2    4'b0100
  `define UDW3    4'b0101
  `define UDW4    4'b0110
  `define UDW5    4'b0111
  `define UDW6    4'b1000
  `define UDW7    4'b1001
  `define DONE    4'b1010

  reg [3:0] state;
  reg pdet;
  reg edh_det;
  reg vpic;
  reg vfll;
  reg aperr;
  reg fferr;
  reg edh_ap_tim;
  reg edh_ff_tim;
  reg ap_v;
  reg delv;
  reg [4:0] ancflg;
  reg [4:0] picflg;
  reg [4:0] fllflg;
  reg [11:0] hcnt;
  reg [11:0] vcnt;
  reg [11:0] hmax;
  reg [11:0] vmax;
  reg [11:0] hload;
  reg [11:0] vload;
  reg [11:0] edh_h1;
  reg [11:0] edh_h2;
  reg [11:0] edh_h3;
  reg [11:0] edh_h4;
  reg [11:0] edh_v2;
  reg [11:0] edh_v3;
  reg [11:0] edh_v4;
  reg [11:0] edh_v5;
  reg [11:0] edh_v6;
  reg [11:0] edh_v7;
  reg [11:0] edh_v8;
  reg [11:0] edh_v9;
  reg [15:0] picture;
  reg [15:0] fullfld;
  reg [15:0] apcrc;
  reg [15:0] ffcrc;
  reg [19:0] vbuf;
  reg apcrc_cnt_inc;
  reg ffcrc_cnt_inc;
  reg [15:0] apcrc_err_cnt;
  reg [15:0] ffcrc_err_cnt;
  reg [2:0] edh_pres_cnt;
  reg edh_pres_dly;
  wire err_cnt_rst;
  wire [1:0] rst_trapped;
  reg i_edh_cnt_inhibit_meta;
  reg i_edh_cnt_inhibit;

  function [31:0] edh_crc  ;
    input [19:0] data_in;
    input [15:0] crc_in;
    reg [15:0] crc;
  begin
    crc[15] = crc_in[8] ^ crc_in[0] ^ data_in[0] ^ data_in[8] ^ crc_in[15] ^ crc_in[11] ^ crc_in[7] ^ data_in[7] ^ data_in[11] ^ data_in[15] ^ data_in[19];
    crc[14] = crc_in[7] ^ data_in[7] ^ crc_in[14] ^ crc_in[10] ^ crc_in[6] ^ data_in[6] ^ data_in[10] ^ data_in[14] ^ data_in[18];
    crc[13] = crc_in[6] ^ data_in[6] ^ crc_in[13] ^ crc_in[9] ^ crc_in[5] ^ data_in[5] ^ data_in[9] ^ data_in[13] ^ data_in[17];
    crc[12] = crc_in[5] ^ data_in[5] ^ crc_in[12] ^ crc_in[8] ^ crc_in[4] ^ data_in[4] ^ data_in[8] ^ data_in[12] ^ data_in[16];
    crc[11] = crc_in[15] ^ crc_in[4] ^ data_in[4] ^ crc_in[11] ^ crc_in[7] ^ crc_in[3] ^ data_in[3] ^ data_in[7] ^ data_in[11] ^ data_in[15];
    crc[10] = crc_in[14] ^ crc_in[3] ^ data_in[3] ^ crc_in[10] ^ crc_in[6] ^ crc_in[2] ^ data_in[2] ^ data_in[6] ^ data_in[10] ^ data_in[14] ^ crc_in[8] ^ crc_in[0] ^ data_in[0] ^ data_in[8] ^ crc_in[15] ^ crc_in[11] ^ crc_in[7] ^ data_in[7] ^ data_in[11] ^ data_in[15] ^ data_in[19];
    crc[9] = crc_in[13] ^ crc_in[2] ^ data_in[2] ^ crc_in[9] ^ crc_in[5] ^ crc_in[1] ^ data_in[1] ^ data_in[5] ^ data_in[9] ^ data_in[13] ^ crc_in[7] ^ data_in[7] ^ crc_in[14] ^ crc_in[10] ^ crc_in[6] ^ data_in[6] ^ data_in[10] ^ data_in[14] ^ data_in[18];
    crc[8] = crc_in[12] ^ crc_in[1] ^ data_in[1] ^ crc_in[8] ^ crc_in[4] ^ crc_in[0] ^ data_in[0] ^ data_in[4] ^ data_in[8] ^ data_in[12] ^ crc_in[6] ^ data_in[6] ^ crc_in[13] ^ crc_in[9] ^ crc_in[5] ^ data_in[5] ^ data_in[9] ^ data_in[13] ^ data_in[17];
    crc[7] = crc_in[11] ^ crc_in[0] ^ data_in[0] ^ crc_in[7] ^ crc_in[3] ^ data_in[3] ^ data_in[7] ^ data_in[11] ^ crc_in[5] ^ data_in[5] ^ crc_in[12] ^ crc_in[8] ^ crc_in[4] ^ data_in[4] ^ data_in[8] ^ data_in[12] ^ data_in[16];
    crc[6] = crc_in[10] ^ crc_in[6] ^ crc_in[2] ^ data_in[2] ^ data_in[6] ^ data_in[10] ^ crc_in[15] ^ crc_in[4] ^ data_in[4] ^ crc_in[11] ^ crc_in[7] ^ crc_in[3] ^ data_in[3] ^ data_in[7] ^ data_in[11] ^ data_in[15];
    crc[5] = crc_in[9] ^ crc_in[5] ^ crc_in[1] ^ data_in[1] ^ data_in[5] ^ data_in[9] ^ crc_in[14] ^ crc_in[3] ^ data_in[3] ^ crc_in[10] ^ crc_in[6] ^ crc_in[2] ^ data_in[2] ^ data_in[6] ^ data_in[10] ^ data_in[14];
    crc[4] = crc_in[8] ^ crc_in[4] ^ crc_in[0] ^ data_in[0] ^ data_in[4] ^ data_in[8] ^ crc_in[13] ^ crc_in[2] ^ data_in[2] ^ crc_in[9] ^ crc_in[5] ^ crc_in[1] ^ data_in[1] ^ data_in[5] ^ data_in[9] ^ data_in[13];
    crc[3] = crc_in[3] ^ data_in[3] ^ crc_in[12] ^ crc_in[1] ^ data_in[1] ^ crc_in[4] ^ data_in[4] ^ data_in[12] ^ crc_in[15] ^ crc_in[11] ^ data_in[11] ^ data_in[15] ^ data_in[19];
    crc[2] = crc_in[2] ^ data_in[2] ^ crc_in[11] ^ crc_in[0] ^ data_in[0] ^ crc_in[3] ^ data_in[3] ^ data_in[11] ^ crc_in[14] ^ crc_in[10] ^ data_in[10] ^ data_in[14] ^ data_in[18];
    crc[1] = crc_in[1] ^ data_in[1] ^ crc_in[10] ^ crc_in[2] ^ data_in[2] ^ data_in[10] ^ crc_in[13] ^ crc_in[9] ^ data_in[9] ^ data_in[13] ^ data_in[17];
    crc[0] = crc_in[0] ^ data_in[0] ^ crc_in[9] ^ crc_in[1] ^ data_in[1] ^ data_in[9] ^ crc_in[12] ^ crc_in[8] ^ data_in[8] ^ data_in[12] ^ data_in[16];
    edh_crc = crc;
  end
  endfunction

  //Clock domain cross inhibit signals
  always @(posedge vclk)
  begin
    if ( vclken == 1'b1 )
    begin
      i_edh_cnt_inhibit_meta <= edh_cnt_inhibit;
      i_edh_cnt_inhibit <= i_edh_cnt_inhibit_meta;
    end
  end

  // EDH Data Packet state machine
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      state <= `IDLE ;
    end
    else if ( vclken == 1'b1 )
    begin
      case (state)
        `IDLE : begin
          if ( ( format == `I576_50 || format == `I486_60 ) && vdata[19:10] == 10'b0000000000 ) begin
            state <= `EDH_HDR ;
          end
        end
        `EDH_HDR : begin
          if ( vdata == 20'b11111111111111111111 ) begin
            state <= `DBN_DID ;
          end else begin
            state <= `IDLE ;
          end
        end
        `DBN_DID : begin                // DBN & DID
          if ( vdata == { 10'b1000000000 , 10'b0111110100 } ) begin
            state <= `UDW1 ;
          end else begin
            state <= `IDLE ;
          end
        end
        `UDW1 : begin                  // Picture word 0 & DC
          if ( vdata[9:0] == 10'b0100010000 ) begin
            state <= `UDW2 ;
          end else begin
            state <= `IDLE ;
          end
        end
        `UDW2 : begin                  // Picture word 2 & Picture word 1
          state <= `UDW3 ;
        end
        `UDW3 : begin                  // Full-field 1 & Full-field 0
          state <= `UDW4 ;
        end
        `UDW4 : begin                  // ANC errors & Full-field 2
          state <= `UDW5 ;
        end
        `UDW5 : begin                  // Full-field errors & Picture errors
          state <= `UDW6 ;
        end
        `UDW6 : begin                  // Reserved words
          state <= `UDW7 ;
        end
        `UDW7 : begin                  // Reserved words
          state <= `DONE ;
        end
        `DONE : begin                  // Finished
          state <= `IDLE ;
        end
        default : begin
          state <= `IDLE ;
        end
      endcase
    end
  end


  // Latch the data bytes
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 ) begin
      picture <= {16{1'b0}} ;
      vpic <= 1'b0 ;
      fullfld <= {16{1'b0}} ;
      vfll <= 1'b0 ;
      ancflg <= {5{1'b0}} ;
      picflg <= {5{1'b0}} ;
      fllflg <= {5{1'b0}} ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( state == `UDW1 ) begin
        picture[5:0] <= vdata[17:12] ;
      end
      if ( state == `UDW2 ) begin
        picture[11:6] <= vdata[7:2] ;
        picture[15:12] <= vdata[15:12] ;
        vpic <= vdata[17] ;
      end
      if ( state == `UDW3 ) begin
        fullfld[5:0] <= vdata[7:2] ;
        fullfld[11:6] <= vdata[17:12] ;
      end
      if ( state == `UDW4 ) begin
        fullfld[15:12] <= vdata[5:2] ;
        vfll <= vdata[7] ;
        ancflg <= vdata[16:12] ;
      end
      if ( state == `UDW5 ) begin
        picflg <= vdata[6:2] ;
        fllflg <= vdata[16:12] ;
      end
    end
  end

  assign edh_data = (edh_det == 1'b1) ? { 1'b1 , edh_pres_cnt , ffcrc_err_cnt[3:0] , apcrc_err_cnt[3:0] , fferr , aperr , vfll , vpic , 1'b0 , fllflg , picflg , ancflg } : 32'h00000000 ;



  // Packet present indication
  always @(posedge vclk)
  begin
    if ( vclken == 1'b1 )
    begin
      delv <= trs[1] ;
      vbuf <= vdata ;

      if ( trs == 3'b011 && delv == 1'b0 ) begin    // Rising edge of TRS-V when TRS-H = 1 and TRS-F = 0
        pdet <= 1'b0 ;
      end
      else if (( state == `DONE )) begin
        pdet <= 1'b1 ;
      end

      if ( present == 1'b0 ) begin
        edh_det <= 1'b0 ;
      end
      else if (( trs == 3'b011 && delv == 1'b0 )) begin
        edh_det <= pdet ;
      end

      edh_pres_dly <= edh_det;
      if (edh_pres_dly == 1'b0 && edh_det == 1'b1) begin
        edh_pres_cnt <= edh_pres_cnt + 1;   //Count number of times edh is detected
      end
    end
  end


  // Calculate the FF and AP CRCs
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 ) begin
      apcrc <= {16{1'b0}} ;
      ffcrc <= {16{1'b0}} ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( state == `DONE ) begin
        apcrc <= {16{1'b0}} ;
      end
      else if (( edh_ap_tim == 1'b1 )) begin
        apcrc <= edh_crc( vbuf, apcrc ) ;
      end

      if ( state == `DONE ) begin
        ffcrc <= {16{1'b0}} ;
      end
      else if (( edh_ff_tim == 1'b1 )) begin
        ffcrc <= edh_crc( vbuf, ffcrc ) ;
      end
    end
  end


  //bring the counter reset onto the vclk
  // PROCESS(vclk) BEGIN
    // IF (rising_edge(vclk)) THEN
      // IF (rst_cnt = '1') THEN
        // err_cnt_rst <= '1';
      // ELSIF (rst_cnt = '0' and rst_trapped = "11") THEN
        // err_cnt_rst <= '0';
      // END IF;
    // END IF;
  // END PROCESS;

  // Check the CRC results
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 ) begin
      aperr <= 1'b0 ;
      fferr <= 1'b0 ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( state == `DONE ) begin
        if ( apcrc != picture ) begin
          aperr <= vpic ;
          apcrc_cnt_inc <= vpic;
        end else begin
          aperr <= 1'b0 ;
          apcrc_cnt_inc <= 1'b0;
        end

        if ( ffcrc != fullfld ) begin
          fferr <= vfll ;
          ffcrc_cnt_inc <= vfll;
        end else begin
          fferr <= 1'b0 ;
          ffcrc_cnt_inc <= 1'b0;
        end
      end else begin
        apcrc_cnt_inc <= 1'b0;
        ffcrc_cnt_inc <= 1'b0;
      end
    end
  end

  always @(posedge vclk)
  begin
    if ( vclken == 1'b1 )
    begin
      if (rst_cnt == 1'b1) begin
        apcrc_err_cnt <= {16{1'b0}};
        ffcrc_err_cnt <= {16{1'b0}};
      end else begin
        if ((apcrc_cnt_inc == 1'b1) && (i_edh_cnt_inhibit == 1'b0)) begin
          apcrc_err_cnt <= apcrc_err_cnt + 1;
        end

        if ((ffcrc_cnt_inc == 1'b1) && (i_edh_cnt_inhibit == 1'b0)) begin
          ffcrc_err_cnt <= ffcrc_err_cnt + 1;
        end

      end
    end
  end

  assign status_apcrc_err = apcrc_err_cnt;
  assign status_ffcrc_err = ffcrc_err_cnt;


  // Timing vlaues for EDH (Use same values as edh inserter module, for consistency)
  always @(format)
  begin
    if ( format == `I486_60 )
    begin
      hload  = 12'h2D4 ;
      vload  = 12'h107 ;
      hmax   = 12'h359 ;
      vmax   = 12'h20C ;
      edh_h1 = 12'h003 ;    // AP CRC H start
      edh_h2 = 12'h2D3 ;    // AP CRC H end
      edh_h3 = 12'h2D5 ;    // FF CRC H start
      edh_h4 = 12'h2D3 ;    // FF CRC H end
      edh_v2 = 12'h015 ;    // AP CRC start field 1
      edh_v3 = 12'h11C ;    // AP CRC start field 2
      edh_v4 = 12'h107 ;    // AP CRC end field 1
      edh_v5 = 12'h001 ;    // AP CRC end field 2
      edh_v6 = 12'h00B ;    // FF CRC V start field 1
      edh_v7 = 12'h112 ;    // FF CRC V start field 2
      edh_v8 = 12'h008 ;    // FF CRC V end field 1
      edh_v9 = 12'h10F ;    // FF CRC V end field 2
    end
    else
    begin
      hload  = 12'h2D3 ;
      vload  = 12'h136 ;
      hmax   = 12'h35F ;
      vmax   = 12'h270 ;
      edh_h1 = 12'h002 ;    // AP CRC H start
      edh_h2 = 12'h2D2 ;    // AP CRC H end
      edh_h3 = 12'h2D4 ;    // FF CRC H start
      edh_h4 = 12'h2D2 ;    // FF CRC H end
      edh_v2 = 12'h018 ;    // AP CRC start field 1
      edh_v4 = 12'h137 ;    // AP CRC end field 1
      edh_v3 = 12'h150 ;    // AP CRC start field 2
      edh_v5 = 12'h26F ;    // AP CRC end field 2
      edh_v6 = 12'h007 ;    // FF CRC V start field 1
      edh_v7 = 12'h140 ;    // FF CRC V start field 2
      edh_v8 = 12'h004 ;    // FF CRC V end field 1
      edh_v9 = 12'h13D ;    // FF CRC V end field 2
    end
  end


  // Horiz & vert counters
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      hcnt <= {12{1'b0}} ;
      vcnt <= {12{1'b0}} ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( trs == 3'b011 && delv == 1'b0 ) begin    // Rising edge of TRS-V when TRS-F=0
        hcnt <= hload ;
        vcnt <= vload ;
      end else begin
        if ( hcnt == hmax ) begin
          if ( vcnt == vmax ) begin
            vcnt <= 12'h000 ;
          end else begin
            vcnt <= vcnt + 1'b1 ;
          end
          hcnt <= 12'h000 ;
        end else begin
          hcnt <= hcnt + 1'b1 ;
        end
      end
    end
  end


  // EDH CRC calculation timing
  always @(posedge vclk or negedge rstN)
  begin
    if ( rstN == 1'b0 )
    begin
      ap_v <= 1'b0 ;
      edh_ap_tim <= 1'b0 ;
      edh_ff_tim <= 1'b0 ;
    end
    else if ( vclken == 1'b1 )
    begin
      if ( vcnt == edh_v2 || vcnt == edh_v3 ) begin
        ap_v <= 1'b1 ;
      end
      else if (( vcnt == edh_v4 || vcnt == edh_v5 )) begin
        ap_v <= 1'b0 ;
      end

      if ( hcnt == edh_h1 ) begin
        edh_ap_tim <= ap_v ;
      end
      else if (( hcnt == edh_h2 )) begin
        edh_ap_tim <= 1'b0 ;
      end

      if ( hcnt == edh_h3 && ( vcnt == edh_v6 || vcnt == edh_v7 ) ) begin
        edh_ff_tim <= 1'b1 ;
      end
      else if (( hcnt == edh_h4 && ( vcnt == edh_v8 || vcnt == edh_v9 ) )) begin
        edh_ff_tim <= 1'b0 ;
      end
    end
  end

  //undefine enumerated states
  `undef IDLE
  `undef EDH_HDR
  `undef DBN_DID
  `undef UDW1
  `undef UDW2
  `undef UDW3
  `undef UDW4
  `undef UDW5
  `undef UDW6
  `undef UDW7
  `undef DONE

// Done
endmodule
