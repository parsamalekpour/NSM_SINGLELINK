//-----------------------------------------------------------------------------
//
// Filename: ACPcreate.v
//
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
// $Revision: 1.2 $ $Date: 2008/11/14 17:32:17 $
//
// Description:
//
//-----------------------------------------------------------------------------

`define ACP_IDLE    0
`define ACP_ADF1    1
`define ACP_ADF2    2
`define ACP_ADF3    3
`define ACP_DID     4
`define ACP_DBN     5
`define ACP_DC      6
`define ACP_AF      7
`define ACP_RATE    8
`define ACP_ACT     9
`define ACP_DELY    10
`define ACP_CSS     11
`define ACP_PAD1    12
`define ACP_PAD2    13


module ACPcreate
(
  input wire rstN,               // global reset input
  input wire vclk,               // Output video clock
  input wire sd_hdN,             // 0=HD, 1=SD
  input wire atrig,              // H-start pulse to initiate packet creation
  input wire vctrl,              // V-line for insertion
  input wire [7:0] audfrm,       // Audio frame count value
  input wire [1:0] acpgrp,       // Number of audio group
  input wire [3:0] acprate,      // Rate value for group
  output reg acpok,              // ACP packet enable
  output reg [9:0] acpout        // ACP packet data
) ;  

  
  wire p ;
  reg parena, invena, csena, csdel ;
  reg [2:0]  ucnt ;
  reg [3:0]  state ;
  reg [9:0]  acp, par ;
  reg [12:0] cs ;


  // Audio control packet state machine
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      acp   <= 10'H000 ;
      state <= `ACP_IDLE ;
    end
    else
    begin
      case ( state )
        `ACP_IDLE :
        begin
          acp <= 10'H000 ;
          if ( atrig && vctrl && ~sd_hdN )
            state <= `ACP_ADF1 ;
        end
        `ACP_ADF1 :
        begin
          acp <= 10'H000 ;
          state <= `ACP_ADF2 ;
        end
        `ACP_ADF2 :
        begin
          acp <= 10'H3FF ;
          state <= `ACP_ADF3 ;
        end
        `ACP_ADF3 :
        begin
          acp <= 10'H3FF ;
          state <= `ACP_DID ;
        end
        `ACP_DID :
        begin
          acp <= { 8'H38, ~acpgrp } ;
          state <= `ACP_DBN ;
        end
        `ACP_DBN :
        begin
          acp <= 10'H200 ;
          state <= `ACP_DC ;
        end
        `ACP_DC :
        begin
          acp <= 10'H10B ;
          state <= `ACP_AF ;
        end
        `ACP_AF :
        begin
          acp <= { 2'B10, audfrm } ;
          state <= `ACP_RATE ;
        end
        `ACP_RATE :
        begin
          acp <= { 6'B100000, acprate } ;
          state <= `ACP_ACT ;
        end
        `ACP_ACT :
        begin
          acp <= 10'H00F ;
          state <= `ACP_DELY ;
        end
        `ACP_DELY :
        begin
          acp <= 10'H000 ;
          if ( ucnt == 3'B111 )
            state <= `ACP_CSS ;
        end
        `ACP_CSS :
        begin
          acp <= 10'H000 ;
          state <= `ACP_PAD1 ;
        end
        `ACP_PAD1 :
        begin
          acp <= 10'H000 ;
          state  <= `ACP_PAD2 ;
        end
        `ACP_PAD2 :
        begin
          acp <= 10'H000 ;
          state  <= `ACP_IDLE ;
        end
        default :
        begin
          acp <= 10'H000 ;
          state  <= `ACP_IDLE ;
        end
      endcase
    end
  end


  // User Data Word counter
  always @ ( posedge vclk )
  begin
    if ( state == `ACP_DELY )
      ucnt <= ucnt + 1 ;
    else
      ucnt <= 3'B000 ;
  end


  // Parity & invert bit control
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      parena <= 0 ;
      invena <= 0 ;
      csena  <= 0 ;
    end
    else
    begin
      if ( state == `ACP_DID || state == `ACP_ACT )
        parena <= 1 ;
      else
        parena <= 0 ;

      if ( state == `ACP_DELY || state == `ACP_CSS )
        invena <= 1 ;
      else
        invena <= 0 ;

      if ( state == `ACP_DBN )
        csena <= 1 ;
      else if ( state == `ACP_CSS )
        csena <= 0 ;

    end
  end


  // Parity generator
  assign p = acp[7] ^ acp[6] ^ acp[5] ^ acp[4] ^ acp[3] ^ acp[2] ^ acp[1] ^ acp[0] ;

  always @ ( posedge vclk )
  begin
    par[7:0] <= acp[7:0] ;
    if ( invena )
    begin
      par[9] <= ~acp[8] ;
      par[8] <= acp[8] ;
    end
    else if ( parena )
    begin
      par[9] <= ~p ;
      par[8] <= p ;
    end
    else
      par[9:8] <= acp[9:8] ;
  end


  // Checksum generator
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
      cs <= 0 ;
    else
    begin
      if ( csena || invena )
        cs <= cs + { 4'B0000, par[8:0] } ;
      else
        cs <= 0 ;
    end
  end


  // Output
  always @ ( posedge vclk )
  begin
    csdel <= invena ;
    if ( csdel && ~invena )
      acpout <= { ~cs[8], cs[8:0] } ;
    else
      acpout <= par ;
  end


  // ACP packet enable
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
      acpok <= 0 ;
    else
    begin
      if ( state == `ACP_ADF3 )
        acpok <= 1 ;
      else if ( state == `ACP_IDLE )
        acpok <= 0 ;
    end
  end

endmodule