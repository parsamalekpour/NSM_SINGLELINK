//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: patterns.v,v $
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
// $Revision: 1.2 $ $Date: 2008/11/04 20:02:12 $
//
// Description:
// Generates calculated patterns (as opposed to LUT based).  Namely: Black,
// Pathological, Luma Ramp and YC Ramp.
// 
// ------------------------------------------------------------------------------
// $Id: patterns.v,v 1.2 2008/11/04 20:02:12 justin.sibley Exp $
// $Name: $
// $Log: patterns.v,v $
// Revision 1.2  2008/11/04 20:02:12  justin.sibley
// Use diff clk 1 input
// Fix verilog 3G
//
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
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module patterns
(
  input  wire rstN,             // System reset
  input  wire vclk,             // Video clock
  input  wire vclken,           // Video clock enable
  input  wire [3:0]  format,    // Video format number
  input  wire [1:0]  patsel,    // Selected pattern number
  input  wire [2:0]  trs,       // Video timing signals
  input  wire        pat_tim,
  output reg  [19:0] pattrn     // Test pattern 20-bit video out
) ;

  `include "..\..\ipt_include.v"

  reg  hdel, hrst ;
  reg  [10:0] vcount, pswitch ;
  reg  [10:0] yrmpinc, frmpinc ;
  wire [19:0] yramp, framp ;
  reg  [19:0] patho ;
  reg  [19:0] yrmpcnt, frmpcnt ;


  // Timing signals
  always @ ( posedge vclk )
  begin
    if ( vclken )
    begin
//    hdel <= trs[0] ;
//    if ( ~trs[0] && hdel )       // Reset counter on falling edge of TRS-H
      if ( pat_tim )
        hrst <= 1 ;
      else
        hrst <= 0 ;
    end
  end


  // Pattern 1 : Pathological
  always @ ( format )
  begin
    case ( format )
      `I576_50 :
        pswitch <= 11'H090 ;
      `I486_60 :
        pswitch <= 11'H079 ;
      `P720_24, `P720_25, `P720_30, `P720_50, `P720_60 :
        pswitch <= 11'H168 ;
      `S1080_24, `I1080_50, `I1080_60 :
        pswitch <= 11'H10E ;
      default :
        pswitch <= 11'H21C ;
    endcase
  end


  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      vcount <= 0 ;
      patho  <= 0 ;
    end
    else if ( vclken )
    begin
      if ( hrst )
      begin
        if ( trs[1] )
        begin
          vcount <= 0 ;
          patho  <= 20'H66300 ;
        end
        else
        begin
          vcount <= vcount + 1 ;
          if ( vcount == pswitch )
            patho <= 20'H44200 ;
        end
      end
    end
  end


  // Pattern 2 : Luma-only ramp
  always @ ( format )
  begin
    case ( format )
      `I576_50, `I486_60 :
        yrmpinc <= 11'H4DE ;
      `P720_24, `P720_25, `P720_30, `P720_50, `P720_60 :
        yrmpinc <= 11'H2BD ;
      default :
        yrmpinc <= 11'H1D3 ;
    endcase
  end


  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
      yrmpcnt <= 0 ;
    else if ( vclken )
    begin
      if ( hrst )
        yrmpcnt <= 20'H10000 ;
      else
        yrmpcnt <= yrmpcnt + { 9'H000, yrmpinc } ;
    end
  end

  assign yramp = { yrmpcnt[19:10], 10'H200 } ;


  // Pattern 3 : Y/C full-range ramp
  always @ ( format )
  begin
    case ( format )
      `I576_50, `I486_60 :
        frmpinc <= 11'H5B0 ;
      `P720_24, `P720_25, `P720_30, `P720_50, `P720_60 :
        frmpinc <= 11'H333 ;
      default :
        frmpinc <= 11'H222 ;
    endcase
  end


  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
      frmpcnt <= 0 ;
    else if ( vclken )
    begin
      if ( hrst )
        frmpcnt <= 0 ;
      else
        frmpcnt <= frmpcnt + { 9'H000, frmpinc } ;
    end
  end

  assign framp = { frmpcnt[19:10], frmpcnt[19:10] } ;


  // Pattern output bus
  always @ ( posedge vclk )
  begin
    if ( vclken )
    begin
      case ( patsel )
        2'B00   : pattrn <= 20'H10200 ;    // Black
        2'B01   : pattrn <= patho ;        // Pathological split-screen
        2'B10   : pattrn <= yramp ;        // Luma legal-range ramp
        2'B11   : pattrn <= framp ;        // Y/C full-range ramp
        default : pattrn <= 20'H10200 ;    // Black
      endcase
    end
  end

endmodule
