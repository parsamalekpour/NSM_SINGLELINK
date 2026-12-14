//-----------------------------------------------------------------------------
//
// Filename: AudioOut.v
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
// $Revision: 1.4 $ $Date: 2008/12/01 17:52:36 $
//
// Description:
//
//-----------------------------------------------------------------------------

`include "..\ipt_include.v"


module AudioOut
(                                           
  input wire rstN,                  // Master reset input
  input wire vclk,                  // Internal pixel clock
  input wire vclken,                // Clock enable for standard definition
  input wire pclk,                  // Cpu clock 48MHz
  input wire aclk,                  // Aux clock (not used)
  output wire audclk,               // Audio clock at 1000 x 48kHz = 48MHz
  input  wire sck,                  //I2S IO bit clock
  input  wire ws,                   //I2S Word clock
  input  wire sdi,                  //I2S Serial Data
  input wire csN,                   // CPU chip select
  input wire weN,                   // CPU write enable
  input wire [8:0] addr,            // CPU address bus
  input wire [31:0] data,           // CPU data bus
  input wire [3:0] format,          // Selected video format
  input wire [2:0] freq,            // Input video freq
  input wire insert,                // Insert audio enable
  input wire atrig,                 // Trigger to start audio embed on video
  input wire vctrl,                 // Line select for audio control packet
  input wire vswitch,               // Video switching line
  input wire [1:0] grpsel,          // Selected group number
  input wire extsel,                //External I2S Input select
  input wire [3:0] acprate,         // Sampling frequency & sync/async
  input wire [7:0] incr1,           // Frequency increment, channel 1
  input wire [7:0] incr2,           // Frequency increment, channel 2
  input wire [7:0] incr3,           // Frequency increment, channel 3
  input wire [7:0] incr4,           // Frequency increment, channel 4
  input wire [31:0] csb,            // Channel status block
  input wire [7:0] audfrm,          // Audio frame number
  input wire smpte352_in,           // SMPTE 352 enable pulse in
  output reg smpte352_out,          // SMPTE 352 enable pulse out - delayed
  input wire [19:0] vin,            // Channel A video ready for audio insertion
  output reg [19:0] vout            // Video A with embedded audio
) ;


  wire hdN;
  wire clk48 ;
  wire acpok, adpok, rtrig ;
  reg  adel, smpte_en ;
  wire [7:0]  hdpckt, ehdpckt ;
  reg  [9:0]  acnt ;
  reg  [7:0]  a2cnt ;
  wire [9:0]  acpdat ;
  wire [19:0] sdpckt, adpdat, esdpckt ;

  reg [8:0] numer ;		
  reg [8:0] denom ;		
  reg [8:0] ndsum ;		
  reg [10:0] count1 ;	
  reg [10:0] count2 ;	
  reg csel ;


  // Format select
  assign hdN = ( format == `I576_50 || format == `I486_60 ) ? 1 : 0 ;


  //I2S Input block
  i2s_input i2s_input1
  (
    .rstN     (rstN),
    .sck      (sck),
    .ws       (ws),
    .sdi      (sdi),
    .vclk     (vclk),
    .vclken   (vclken),
    .rtrig    (rtrig),
    .hdN      (hdN),
    .csb      (csb),
    .hdpckt   (ehdpckt),
    .sdpckt   (esdpckt)
  );
  
  // Create audio control packet
  ACPcreate ACPcreate1
  (
    .rstN     (rstN),              // global reset input 
    .vclk     (vclk),              // Output video clock 
    .sd_hdN   (hdN),               // 0=HD, 1=SD
    .atrig    (atrig),             // H-start pulse to initiate packet creation
    .vctrl    (vctrl),             // V-line for insertion    
    .audfrm   (audfrm),            // Audio frame count value 
    .acpgrp   (grpsel),            // Selected group number                   
    .acprate  (acprate),           // Rate value for group
    .acpok    (acpok),             // ACP packet enable
    .acpout   (acpdat)             // ACP packet data
  ) ;


  // Create audio data stream
  ADPcreate ADPcreate1
  (
    .rstN     (rstN),              // Master reset input                
    .pclk     (pclk),              // cpu clock at 64M                  
    .csN      (csN),               // CPU chip select                  
    .weN      (weN),               // CPU write enable                 
    .addr     (addr),              // CPU address bus                  
    .data     (data),              // CPU data bus                      
    .vclk     (vclk),              // Reference video clock at 74.25MHz 
    .vclken   (vclken),            // Clock enable for standard definition
    .rtrig    (rtrig),             // Read trigger for audio FIFO      
    .hdN      (hdN),               // 0=HD, 1=SD                       
    .csb      (csb),               // Channel status block            
    .incr1    (incr1),             // Frequency increment, channel 1   
    .incr2    (incr2),             // Frequency increment, channel 2   
    .incr3    (incr3),             // Frequency increment, channel 3   
    .incr4    (incr4),             // Frequency increment, channel 4   
    .hdpckt   (hdpckt),            // HD audio packets to inserter      
    .sdpckt   (sdpckt)             // SD audio packets to inserter     
  ) ;


  // Create audio data packets from stream
  AudioPkt AudioPkt1
  (
    .rstN     (rstN),              // Master reset input                       
    .vclk     (vclk),              // Output video clock                       
    .vclken   (vclken),            // Clock enable for standard definition
    .format   (format),            // Video format
    .aclk     (clk48),             // Audio sample word clock at 48kHz         
    .grpsel   (grpsel),            // Selected group number                   
    .extsel   (extsel),
    .atrig    (atrig),             // Trigger pulse to start embedded sequence
    .rtrig    (rtrig),             // Read trigger for audio FIFO            
    .vswitch  (vswitch),           // Vertical line where audio is prohibited 
    .hdpckt   (hdpckt),            // HD audio packets from tone gen.        
    .sdpckt   (sdpckt),            // SD audio packets from tone gen.         
    .ehdpckt  (ehdpckt),
    .esdpckt  (esdpckt),
    .adpok    (adpok),             // ADP packet valid                       
    .adpout   (adpdat)             // ADP packet output                       
  ) ;


  // Create 48kHz clock from video clock
  AudioClk u_AudioClk
  (
    .rstb     (rstN),
    .clk			(vclk),
    .freq     (freq),
    .clk48		(clk48)
  ) ;

  assign audclk = clk48 ;


  // Embedded audio insertion
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
      vout <= 0 ;
    else
    begin
      if ( vclken )
      begin
        if ( insert && acpok && ~hdN )
          vout[19:10] <= acpdat ;
        else if ( insert && adpok && hdN )
          vout[19:10] <= adpdat[19:10] ;
        else
          vout[19:10] <= vin[19:10] ;
      
        if ( insert && adpok )
          vout[9:0] <= adpdat[9:0] ;
        else
          vout[9:0] <= vin[9:0] ;
      end
    end
  end


  // Delay the SMPTE 352 insert pulse until after the audio packet in SD
  always @ ( posedge vclk )
  begin
    if ( vclken )
    begin
      if ( smpte352_in )
        smpte_en <= 1'b1 ;
      else if ( atrig )
        smpte_en <= 1'b0 ;

      adel <= adpok ;

      if ( ~hdN || ~insert )
        smpte352_out <= smpte352_in ;
      else if ( ~adpok && adel )
        smpte352_out <= smpte_en ;
      else
        smpte352_out <= 1'b0 ;
    end
  end


// Finished
endmodule
