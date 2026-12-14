//-----------------------------------------------------------------------------
//
// Filename: AudioPkt.v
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
// $Revision: 1.3 $ $Date: 2008/11/28 18:32:40 $
//
// Description:
//
//-----------------------------------------------------------------------------

`include "..\ipt_include.v"

// HD state machine
`define HD_ENC_IDLE     0
`define HD_ENC_ADF1     1
`define HD_ENC_ADF2     2
`define HD_ENC_ADF3     3
`define HD_ENC_DID      4
`define HD_ENC_DBN      5
`define HD_ENC_DC       6
`define HD_ENC_CLK1     7
`define HD_ENC_CLK2     8
`define HD_ENC_AUD      9
`define HD_ENC_ECCS     10
`define HD_ENC_CSS      11
`define HD_ENC_PAD1     12
`define HD_ENC_PAD2     13

// SD state machine
`define SD_ENC_IDLE     0
`define SD_ENC_ADF      1 
`define SD_ENC_DID      2 
`define SD_ENC_DBN      3 
`define SD_ENC_AUD      4 
`define SD_ENC_CSS      5 
`define SD_ENC_PAD1     6 
`define SD_ENC_PAD2     7 


module AudioPkt
(
  input  wire rstN,                 // Master reset input
  input  wire vclk,                 // Reference video clock at 74.25MHz
  input  wire vclken,               // Clock enable
  input  wire [3:0] format,         // Selected video format
  input  wire aclk,                 // Audio sample word clock at 48kHz
  input  wire [1:0] grpsel,         // Group embed ID
  input  wire extsel,               // External I2S Input Selection
  input  wire atrig,                // Trigger pulse to start embedded sequence
  output reg  rtrig,                // Read trigger for audio FIFO
  input  wire vswitch,              // Vertical line where audio is prohibited
  input  wire [7:0] hdpckt,         // HD audio packets from tone generator
  input  wire [19:0] sdpckt,        // SD audio packets from tone generator
  input  wire [7:0] ehdpckt,        // HD audio packets from I2S Input
  input  wire [19:0] esdpckt,       // SD audio packets from I2S Input

  output reg  adpok,                // ADP packet valid
  output reg  [19:0] adpout         // ADP packet output
) ;

  
  wire done, sd_hdN, mux ;
  reg  samp, csena, rena, adel ;
  reg  csdel, parena, eccena ;
  wire dcpar, dbpar, gppar, hdpar ;
  reg  [1:0] w ;
  reg  [2:0] sdstate ;
  reg  [2:0] qty ;
  wire [3:0] size ;
  reg  [3:0] hdstate ;
  reg  [3:0] scnt, ucnt, mpfq ;
  wire [7:0] ecci ;
  reg  [7:0] ecc0, ecc1, ecc2, ecc3, ecc4, ecc5 ;
  reg  [7:0] dbnum, dcnum ;
  reg  [8:0] cs ;
  reg  [9:0] hdadp ;
  reg  [12:0] ckcnt ;
  wire [12:0] phdat ;
  reg  [19:0] sdadp, par ;
  

  // Synchrononus FIFO for HD clock phase data storage
  AudClkFifo AudClkFifo1
  (
    .rstN   (rstN),         // Master reset input                 
    .clk    (vclk),         // Reference video clock at 74.25MHz 
    .clken  (vclken),       // Video clock enable
    .wena   (samp),         // Write enable                       
    .rena   (rena),         // Read enable                        
    .wdata  (ckcnt),        // Input clock phase data            
    .rdata  (phdat),        // Output clock phase data          
    .load   (size)          // Number of data points in FIFO grp A
  ) ;


  // SD or HD format
  assign sd_hdN = ( format == `I486_60 || format == `I576_50 ) ? 1 : 0 ;


  // Generate clock timing word 
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
      ckcnt <= 0 ;
    else if ( vclken )
    begin
      if ( atrig )
        ckcnt <= 0 ;
      else
        ckcnt <= ckcnt + 1 ;
    end
  end


  // Derive audio sample pulse synchronous with video clock
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      adel <= aclk ;
      if ( aclk && ~adel )
        samp <= 1'b1 ;
      else
        samp <= 1'b0 ;
    end
  end


  // Count the number of audio samples in each line
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( atrig )
        scnt <= 0 ;
      else if ( samp )
        scnt <= scnt + 1 ;
    end
  end


  // Count the number of MPF bits to set
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( atrig )
        mpfq <= size - scnt ;
      else if ( ( hdstate == `HD_ENC_CLK2 ) && ( mpfq != 0 ) )
        mpfq <= mpfq - 1 ;
    end
  end

  assign mux = ( mpfq != 4'B0000 ) ? 1 : 0 ;


  // Clock phase FIFO read control
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( hdstate == `HD_ENC_CLK1 || ( sdstate == `SD_ENC_AUD && ucnt == 4'B0000 ) )
        rena <= 1 ;
      else
        rena <= 0 ;
    end
  end


  // Count the quantity of samples to insert (limit: 4/line in SD, 3/line in 720p24-25-30, 2/line in other HD formats)
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( atrig )
       begin
        if ( ( format == `I576_50 || format == `I486_60 ) && ( size > 3 ) )
          qty <= 3'B100 ;
        else if ( ( format == `P720_24 || format == `P720_25 || format == `P720_30 ) && ( size > 2 ) )
          qty <= 3'B011 ;
        else if ( ( format == `P1080_50 || format == `P1080_60 ) && ( size > 0 ) )
          qty <= 3'B001 ;
        else if ( size > 1 )
          qty <= 3'B010 ;
        else
          qty <= { 2'B00, size[0] } ;
      end
      else if ( ( hdstate == `HD_ENC_AUD || sdstate == `SD_ENC_AUD ) && ucnt == 4'B0000 )
      begin
        if ( qty != 3'B000 )
          qty <= qty - 1 ;
      end
    end
  end

  assign done = ( qty == 3'B000 ) ? 1 : 0 ;


  // Value of "DC" word
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( hdstate == `HD_ENC_ADF3 )
        dcnum <= 8'H18 ;                                               // HD: Number of words per packet fixed at 0x18
      else if ( sdstate == `SD_ENC_DID )
        dcnum <= { 2'B00, qty, 3'B000 } + { 3'B000, qty, 2'B00 }  ;    // SD: Number of words = (Qty*3)*4
    end
  end

  assign dcpar = ^dcnum ;


  // Data Block Numbers
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
      dbnum <= 0 ;
    else if ( vclken )
    begin
      if ( hdstate == `HD_ENC_DBN || sdstate == `SD_ENC_DBN )
      begin
        if ( dbnum == 8'HFF )
          dbnum <= 8'H01 ;
        else
          dbnum <= dbnum + 1 ;
      end
    end
  end

  assign dbpar = ^dbnum ;


  // Trigger to start audio tone generator read operation
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( sdstate == `SD_ENC_ADF || ( sdstate == `SD_ENC_AUD && ucnt == 4'B0011 && ~done ) || hdstate == `HD_ENC_DBN )
        rtrig <= 1 ;
      else
        rtrig <= 0 ;
    end
  end


  // Group parity
  assign gppar = ^grpsel ;


  // Audio Data Packet state machine (HD)
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      hdadp <= 0 ;
      hdstate <= `HD_ENC_IDLE ;
    end
    else
    begin
      case ( hdstate )
        `HD_ENC_IDLE :
        begin
          hdadp <= 10'H200 ;
          if ( ~sd_hdN && atrig && ~vswitch && size != 4'B0000 )
            hdstate <= `HD_ENC_ADF1 ;
        end
        `HD_ENC_ADF1 :
        begin
          hdadp <= 10'H000 ;
          hdstate <= `HD_ENC_ADF2 ;
        end
        `HD_ENC_ADF2 :
        begin
          hdadp <= 10'H3FF ;
          hdstate <= `HD_ENC_ADF3 ;
        end
        `HD_ENC_ADF3 :
        begin
          hdadp <= 10'H3FF ;
          hdstate <= `HD_ENC_DID ;
        end
        `HD_ENC_DID :
        begin
          hdadp <= { 1'B0, gppar, 6'B111001, ~grpsel } ;
          hdstate <= `HD_ENC_DBN ;
        end
        `HD_ENC_DBN :
        begin
          hdadp <= { 1'B0, dbpar, dbnum } ;
          hdstate <= `HD_ENC_DC ;
        end
        `HD_ENC_DC :
        begin
          hdadp <= { 2'B00, dcnum } ;
          hdstate <= `HD_ENC_CLK1 ;
        end
        `HD_ENC_CLK1 :
        begin
          hdadp <= { 2'B00, phdat[7:0] } ;
          hdstate <= `HD_ENC_CLK2 ;
        end
        `HD_ENC_CLK2 :
        begin
          hdadp <= { 4'B0000, phdat[12], mux, phdat[11:8] } ;
          hdstate <= `HD_ENC_AUD ;
        end
        `HD_ENC_AUD :
        begin
          if (extsel == 1'b1) hdadp <= {2'b00 , ehdpckt} ;
          else                hdadp <= { 2'B00, hdpckt } ;
          if ( ucnt == 4'B1111 )
            hdstate <= `HD_ENC_ECCS ;
        end
        `HD_ENC_ECCS :
        begin
          case ( ucnt )
            4'B0000 : hdadp <= { 2'B00, ( ecci ^ ecc1 ) } ;
            4'B0001 : hdadp <= { 2'B00, ecc1 } ;
            4'B0010 : hdadp <= { 2'B00, ecc2 } ;
            4'B0011 : hdadp <= { 2'B00, ecc3 } ;
            4'B0100 : hdadp <= { 2'B00, ecc4 } ;
            4'B0101 :
            begin
              hdadp <= { 2'B00, ecc5 } ;
              hdstate <= `HD_ENC_CSS ;
            end
            default : ;
          endcase
        end
        `HD_ENC_CSS :
        begin
          hdadp <= 10'H200 ;
          if ( ~done )
            hdstate <= `HD_ENC_ADF1 ;
          else
            hdstate <= `HD_ENC_PAD1 ;
        end
        `HD_ENC_PAD1 :
        begin
          hdadp <= 10'H200 ;
          hdstate <= `HD_ENC_PAD2 ;
        end
        `HD_ENC_PAD2 :
        begin
          hdadp <= 10'H200 ;
          hdstate <= `HD_ENC_IDLE ;
        end
        default :
        begin
          hdadp <= 10'H200 ;
          hdstate <= `HD_ENC_IDLE ;
        end
      endcase
    end
  end


  // Audio Data Packet state machine (SD)
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      sdadp <= 0 ;
      sdstate <= `SD_ENC_IDLE ;
    end
    else if ( vclken )
    begin
      case ( sdstate )
        `SD_ENC_IDLE :
        begin
          sdadp <= { 10'H040, 10'H200 } ;
          if ( sd_hdN && atrig && ~vswitch )
            sdstate <= `SD_ENC_ADF ;
        end
        `SD_ENC_ADF :
        begin
          sdadp <= { 10'H3FF, 10'H000 } ;
          sdstate <= `SD_ENC_DID ;
        end
        `SD_ENC_DID :
        begin
          sdadp <= { ~gppar, gppar, 5'B11111, ~grpsel, 1'B1, 10'H3FF } ;
          sdstate <= `SD_ENC_DBN ;
        end
        `SD_ENC_DBN :
        begin
          sdadp <= { ~dcpar, dcpar, dcnum, ~dbpar, dbpar, dbnum } ;
          sdstate <= `SD_ENC_AUD ;
        end
        `SD_ENC_AUD :
        begin
          if (extsel == 1'b1) sdadp <= esdpckt;
          else                sdadp <= sdpckt ;
          if ( ucnt == 4'B0101 && done )
            sdstate <= `SD_ENC_CSS ;
        end
        `SD_ENC_CSS :
        begin
          sdadp <= { 10'H040, 10'H200 } ;
          if ( ~done )
            sdstate <= `SD_ENC_ADF ;
          else
            sdstate <= `SD_ENC_PAD1 ;
        end
        `SD_ENC_PAD1 :
        begin
          sdadp <= { 10'H040, 10'H200 } ;
          sdstate <= `SD_ENC_PAD2 ;
        end
        `SD_ENC_PAD2 :
        begin
          sdadp <= { 10'H040, 10'H200 } ;
          sdstate <= `SD_ENC_IDLE ;
        end
        default :
        begin
          sdadp <= { 10'H040, 10'H200 } ;
          sdstate <= `SD_ENC_IDLE ;
        end
      endcase
    end
  end


  // User Data Word counter
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( hdstate == `HD_ENC_AUD || hdstate == `HD_ENC_ECCS || ( sdstate == `SD_ENC_AUD && ucnt != 4'B0101 ) )
        ucnt <= ucnt + 1 ;
      else
        ucnt <= 0 ;
    end
  end


  // Parity & ECC control signals
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      eccena <= 0 ;
      parena <= 0 ;
    end
    else
    begin
      if ( hdstate == `HD_ENC_ADF1 )
        eccena <= 1 ;
      else if ( hdstate == `HD_ENC_ECCS )
        eccena <= 0 ;

      if ( hdstate == `HD_ENC_DID )
        parena <= 1 ;
      else if ( hdstate == `HD_ENC_CSS )
        parena <= 0 ;
    end
  end


  // ECC calculations
  assign ecci = ecc0 ^ hdadp[7:0] ;

  always @ ( posedge vclk )
  begin
    if ( eccena )
    begin
      ecc0 <= ecci ^ ecc1 ;
      ecc1 <= ecc2 ;
      ecc2 <= ecci ^ ecc3 ;
      ecc3 <= ecci ^ ecc4 ;
      ecc4 <= ecci ^ ecc5 ;
      ecc5 <= ecci ;
    end
    else if ( hdstate == `HD_ENC_CSS )
    begin
      ecc0 <= 0 ;
      ecc1 <= 0 ;
      ecc2 <= 0 ;
      ecc3 <= 0 ;
      ecc4 <= 0 ;
      ecc5 <= 0 ;
    end
  end


  // Parity generator (for HD formats)
  assign hdpar = ^hdadp[7:0] ;

  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( ~sd_hdN )
      begin
        if ( parena )
          par <= { 10'H000, ~hdpar, hdpar, hdadp[7:0] } ;
        else
          par <= { 10'H000, hdadp } ;
      end
      else
        par <= sdadp ;
    end
  end


  // Checksum generator
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( ~sd_hdN )
      begin
        csena <= parena ;
        if ( ~csena )
          cs <= 0 ;
        else
          cs <= cs + par[18:10] + par[8:0] ;
      end
      else
      begin
        if ( sdstate == `SD_ENC_DBN )
          csena <= 1 ;
        else
          csena <= 0 ;
  
        if ( csena )
          cs <= par[18:10] ;
        else  
          cs <= cs + par[18:10] + par[8:0] ;
      end
  
      csdel <= csena ;
  
      if ( ( ~sd_hdN && csdel && ~csena ) || sdstate == `SD_ENC_PAD2 )
        adpout <= { 10'H040, ~cs[8], cs } ;
      else
        adpout <= par ;
    end
  end


  // Packet valid output
  always @ ( posedge vclk )
  begin
    if ( vclken )
	 begin
      if ( hdstate == `HD_ENC_ADF3 || sdstate == `SD_ENC_DBN )
        adpok <= 1 ;
      else if ( ( ~sd_hdN && hdstate == `HD_ENC_IDLE ) || ( sd_hdN && sdstate == `SD_ENC_IDLE ) )
        adpok <= 0 ;
    end
  end


endmodule
