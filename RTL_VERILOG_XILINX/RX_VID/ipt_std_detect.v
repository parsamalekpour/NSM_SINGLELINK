//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_std_detect.v,v $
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
// $Revision: 1.2 $ $Date: 2008/11/20 18:00:34 $
//
// Description:
// Standard detection module.  Provides two main functions: Detection of the
// input video clock frequency, and detection of input video format.
// 
// Frequency detection is performed by measuring the time taken for a number of
// video clocks to occur using a fixed rate clock (can be specified in a generic)
// 
// Standard detection is performed by counting the total number of pixels in a
// horizontal line and using the clock frequency and number of active vertical 
// lines.
//
// ------------------------------------------------------------------------------
// $Id: ipt_std_detect.v,v 1.2 2008/11/20 18:00:34 justin.sibley Exp $
// $Name: $
// $Log: ipt_std_detect.v,v $
// Revision 1.2  2008/11/20 18:00:34  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.6  2008/08/14 08:25:04  justin.sibley
// - Updated software to provide buttons and switches interface
// - Fixed 3G Standard detection
//
// Revision 1.5  2008/08/11 13:42:32  justin.sibley
// - Fixed timing for all formats
// - Genlock operation correct
// - Altera PLLs lock correctly
// - Xilinx now meets timing
// - Pulse bar broken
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
module ipt_std_detect
(
  input wire vid_rst,               // System reset
  input wire vid_clk,               // Input video clock
  input wire vid_clk_en,            // Clock enable for standard definition
  input wire vid_2x_toggle,         // Toggle signal generated from 2x (LVDS) clock
  input wire fix_clk,               // CPU bus fixed-frequency clock
  input wire present,               // Input signal present
  input wire [2:0] fvh,             // Video timing signals  

  output wire [2:0] clkfrq,         // Detected clock frequency
  output reg [3:0] format,          // Input format number
  output wire [15:0] status_clk_cnt // 16 MSB Count of video clocks
);

  parameter G_SIMULATION = "FALSE";
  parameter G_SIM_FREQ = 3'b000;
  parameter real G_FIX_FREQ = 25175.0;

  `include "..\ipt_include.v"

  //local parameters
  `define C_VID_CLK_POWER 20
  `define C_NUM_VID_CLKS  (2**(`C_VID_CLK_POWER))

  `define C_VECTOR_SIZE   24
  `define C_VECTOR_DIVIDE 8
  
  parameter real C_FIX_FREQ_13_5   = (1.0   / 13.5  ) * (`C_NUM_VID_CLKS / 1000000.0);
  parameter real C_FIX_FREQ_27_0   = (1.0   / 27.0  ) * (`C_NUM_VID_CLKS / 1000000.0);
  parameter real C_FIX_FREQ_74_17  = (1.001 / 74.25 ) * (`C_NUM_VID_CLKS / 1000000.0);
  parameter real C_FIX_FREQ_74_25  = (1.0   / 74.25 ) * (`C_NUM_VID_CLKS / 1000000.0);
  parameter real C_FIX_FREQ_148_35 = (1.001 / 148.5 ) * (`C_NUM_VID_CLKS / 1000000.0);
  parameter real C_FIX_FREQ_148_5  = (1.0   / 148.5 ) * (`C_NUM_VID_CLKS / 1000000.0);
  
  parameter integer C_SCALE_FREQ_13_5   = ( C_FIX_FREQ_13_5   / (1.0 / (G_FIX_FREQ * 1000.0)));
  parameter integer C_SCALE_FREQ_27_0   = ( C_FIX_FREQ_27_0   / (1.0 / (G_FIX_FREQ * 1000.0)));
  parameter integer C_SCALE_FREQ_74_17  = ( C_FIX_FREQ_74_17  / (1.0 / (G_FIX_FREQ * 1000.0)));
  parameter integer C_SCALE_FREQ_74_25  = ( C_FIX_FREQ_74_25  / (1.0 / (G_FIX_FREQ * 1000.0)));
  parameter integer C_SCALE_FREQ_148_5  = ( C_FIX_FREQ_148_5  / (1.0 / (G_FIX_FREQ * 1000.0)));
  parameter integer C_SCALE_FREQ_148_35 = ( C_FIX_FREQ_148_35 / (1.0 / (G_FIX_FREQ * 1000.0)));
  
  wire[`C_VECTOR_SIZE-`C_VECTOR_DIVIDE-1:0 ] C_FREQ_VECT_13_5  ;
  wire[`C_VECTOR_SIZE-`C_VECTOR_DIVIDE-1:0 ] C_FREQ_VECT_27_0  ;
  wire[`C_VECTOR_SIZE-`C_VECTOR_DIVIDE-1:0 ] C_FREQ_VECT_74_17 ;
  wire[`C_VECTOR_SIZE-`C_VECTOR_DIVIDE-1:0 ] C_FREQ_VECT_74_25 ;
  wire[`C_VECTOR_SIZE-`C_VECTOR_DIVIDE-1:0 ] C_FREQ_VECT_148_5 ;
  wire[`C_VECTOR_SIZE-`C_VECTOR_DIVIDE-1:0 ] C_FREQ_VECT_148_35;

  assign C_FREQ_VECT_13_5   = C_SCALE_FREQ_13_5  /(2**8);
  assign C_FREQ_VECT_27_0   = C_SCALE_FREQ_27_0  /(2**8);
  assign C_FREQ_VECT_74_17  = C_SCALE_FREQ_74_17 /(2**8);
  assign C_FREQ_VECT_74_25  = C_SCALE_FREQ_74_25 /(2**8);
  assign C_FREQ_VECT_148_5  = C_SCALE_FREQ_148_5 /(2**8);
  assign C_FREQ_VECT_148_35 = C_SCALE_FREQ_148_35/(2**8);
  
  reg hdel, vdel, vdel2;
  reg [1:0] cena;
  reg [2:0] iclkfrq;
  reg [10:0] vcnt, vact;
  reg [12:0] hcnt, htot;
  reg h_rise;
  
  reg [`C_VID_CLK_POWER-1:0] ccnt;
  reg [`C_VECTOR_SIZE-1:0] pcnt;
  reg [`C_VECTOR_SIZE-1:0] ctim;


  // Count 2^`C_VID_CLK_POWER vid_clks
  always @( posedge vid_clk or posedge vid_rst )
  begin
    if ( vid_rst )
      ccnt <= 0 ;
    else
      ccnt <= ccnt + 1 ;
  end


  // Use fix_clk to count the period of 2^`C_VID_CLK_POWER vid_clks
  always @( posedge fix_clk or posedge vid_rst )
  begin
    if ( vid_rst )
    begin
      cena <= 0 ;
      pcnt <= 0 ;
      ctim <= 0 ;
    end
    else
    begin
      cena <= { cena[0], ccnt[`C_VID_CLK_POWER-1] } ;
      if ( cena == 2'b10 )
      begin                     //On falling edge of ccnt
        ctim <= pcnt ;          //Capture time take n
        pcnt <= 0 ;
      // ELSIF (pcnt /= X"FFFFFFF" ) THEN  --Otherwise increment Pcnt.  Note limit to prevent spurious detections
        // pcnt <= pcnt + '1' ;      
      end
      else
        pcnt <= pcnt + 1 ;
    end
  end

  assign status_clk_cnt = ctim[`C_VECTOR_SIZE-1:`C_VECTOR_SIZE-16];

  always @( posedge fix_clk or posedge vid_rst )
  begin
    if ( vid_rst )
      iclkfrq <= `NO_CLK;
    else
    begin
      if ( ctim[`C_VECTOR_SIZE-1:`C_VECTOR_DIVIDE] == C_FREQ_VECT_13_5)
        iclkfrq <= `CLK_13_500;
      else if (ctim[`C_VECTOR_SIZE-1:`C_VECTOR_DIVIDE] == C_FREQ_VECT_27_0)
        iclkfrq <= `CLK_13_500;
      else if (ctim[`C_VECTOR_SIZE-1:`C_VECTOR_DIVIDE] == C_FREQ_VECT_74_17)
        iclkfrq <= `CLK_74_176;
      else if (ctim[`C_VECTOR_SIZE-1:`C_VECTOR_DIVIDE] == C_FREQ_VECT_74_25)
        iclkfrq <= `CLK_74_250;
      else if (ctim[`C_VECTOR_SIZE-1:`C_VECTOR_DIVIDE] == C_FREQ_VECT_148_35)
        iclkfrq <= `CLK_148_35;
      else if (ctim[`C_VECTOR_SIZE-1:`C_VECTOR_DIVIDE] == C_FREQ_VECT_148_5)
        iclkfrq <= `CLK_148_50;
      else
        iclkfrq <= `NO_CLK;
    end
  end


  // generate
  // if ((G_SIMULATION == "TRUE") ) begin : G_FORCE_SIM_FREQ
    // assign clkfrq = G_SIM_FREQ;
  // end
  // endgenerate

  // generate
  // if ((G_SIMULATION == "FALSE") ) begin : G_NOFORCE_SIM_FREQ
  assign clkfrq = iclkfrq ;
  // end
  // endgenerate


  // Count the H line length & V active lines
  always @( posedge vid_clk or posedge vid_rst )
  begin
    if ( vid_rst )
    begin
      hdel <= 1'b0 ;
      hcnt <= 0;
      htot <= 0;
      vdel <= 1'b0 ;
      vcnt <= 0;
      vact <= 0;
    end
    else if ( vid_clk_en )
    begin
      hdel <= fvh[0] ;
      vdel2 <= vdel;
      if ( ~hdel && fvh[0] )
      begin
        vdel <= fvh[1] ;
        h_rise <= 1'b1;
      end
      else
        h_rise <= 1'b0;

      if ( h_rise )
      begin
        hcnt <= 0;
        htot <= hcnt ;
        
        if ( fvh[1] )
        begin
          if ( ~vdel2 )
          begin
            vact <= vcnt ;
            vcnt <= 0;
          end
        end
        else
          vcnt <= vcnt + 1 ;
      end
      else
        hcnt <= hcnt + 1 ;
    end
  end


  // Generate the format number from fvh timing
  always @(posedge vid_clk or posedge vid_rst)
  begin
    if ( vid_rst )
      format <= `DEFAULT_VIDEO ;
    else if ( vid_clk_en )
    begin
      if ( present )
      begin
        if ( htot == 857 )
          format <= `I486_60 ;
        else if ( htot == 863 )
          format <= `I576_50 ;
        else if ( htot == 1649 )
          format <= `P720_60 ;
        else if ( htot == 1979 )
          format <= `P720_50 ;
        else if ( htot == 2199 )
        begin
          if ( vact[10] )
          begin
            if ( iclkfrq == `CLK_148_35 || iclkfrq == `CLK_148_50 )
              format <= `P1080_60 ;
            else
              format <= `P1080_30 ;
          end
          else
            format <= `I1080_60 ;
        end
        else if ( htot == 2639 )
        begin
          if ( vact[10] )
          begin
            if ( iclkfrq == `CLK_148_35 || iclkfrq == `CLK_148_50 )
              format <= `P1080_50 ;
            else
              format <= `P1080_25 ;
          end
          else
            format <= `I1080_50 ;
        end
        else if ( htot == 2749 )
        begin
          if ( vact[10] )
            format <= `P1080_24 ;
          else
            format <= `S1080_24 ;
        end
        else if ( htot == 3299 )
          format <= `P720_30 ;
        else if ( htot == 3959 )
          format <= `P720_25 ;
        else if ( htot == 4124 )
          format <= `P720_24 ;
        else
          format <= `UNKNOWN_VIDEO ;
      end
    end
  end


// Finished
endmodule
