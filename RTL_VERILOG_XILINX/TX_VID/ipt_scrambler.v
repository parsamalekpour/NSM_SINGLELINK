//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_scrambler.vhd,v $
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
// $Revision: 1.3 $ $Date: 2009/10/09 16:09:22 $
//
// Description:
// SMPTE Scrambler for output video
// ------------------------------------------------------------------------------
// $Id: ipt_scrambler.vhd,v 1.3 2009/10/09 16:09:22 justin.sibley Exp $
// $Name: $
// $Log: ipt_scrambler.vhd,v $
// Revision 1.3  2009/10/09 16:09:22  justin.sibley
// Checkin audio support modifications
//
// Revision 1.2  2008/11/28 18:32:41  justin.sibley
// Updated documentation
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
// Initial Checkin post divide
//
// Revision 1.2  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------

module ipt_scrambler
(
  input  wire vid_rst,                // System reset
  input  wire vid_clk,                // Recovered input video clock at 74.25MHz nominal
  input  wire vid_clk_en,             // Video clock enable for standard-definition
  input  wire [19:0] i,               // Unscrambled video input
  output reg  [19:0] o                // Scrambled video output
) ;

  reg [9:0] n ;

  // SMPTE scrambler
  always @ ( posedge vid_rst or posedge vid_clk )
  begin
    if ( vid_rst )
    begin
      o <= 20'H00000 ;
      n <= 10'H000 ;
    end
    else
    begin
      if ( vid_clk_en )
      begin
        o[0]  <= n[0] ;
        o[1]  <= n[0] ^ n[1] ;
        o[2]  <= n[0] ^ n[1] ^ n[2] ;
        o[3]  <= n[0] ^ n[1] ^ n[2] ^ n[3] ;
        o[4]  <= n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[4] ;
        o[5]  <= n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[4] ^ n[5] ;
        o[6]  <= n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[4] ^ n[5] ^ n[6] ;
        o[7]  <= n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[4] ^ n[5] ^ n[6] ^ n[7] ;
        o[8]  <= n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[4] ^ n[5] ^ n[6] ^ n[7] ^ n[8] ;
        o[9]  <= n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[4] ^ n[5] ^ n[6] ^ n[7] ^ n[8] ^ n[9] ; 
        o[10] <= i[0] ^ n[0] ^ n[2] ^ n[3] ^ n[4] ^ n[6] ^ n[7] ^ n[8] ^ n[9] ;
        o[11] <= i[0] ^ i[1] ^ n[0] ^ n[3] ^ n[4] ^ n[7] ^ n[8] ^ n[9] ;
        o[12] <= i[0] ^ i[1] ^ i[2] ^ n[0] ^ n[4] ^ n[8] ^ n[9] ;
        o[13] <= i[0] ^ i[1] ^ i[2] ^ i[3] ^ n[0] ^ n[9] ;
        o[14] <= i[0] ^ i[1] ^ i[2] ^ i[3] ^ i[4] ^ n[0] ^ n[5] ;
        o[15] <= i[1] ^ i[2] ^ i[3] ^ i[4] ^ i[5] ^ n[0] ^ n[1] ^ n[6] ;
        o[16] <= i[2] ^ i[3] ^ i[4] ^ i[5] ^ i[6] ^ n[0] ^ n[1] ^ n[2] ^ n[7] ;
        o[17] <= i[3] ^ i[4] ^ i[5] ^ i[6] ^ i[7] ^ n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[8] ;
        o[18] <= i[4] ^ i[5] ^ i[6] ^ i[7] ^ i[8] ^ n[0] ^ n[1] ^ n[2] ^ n[3] ^ n[4] ^ n[9] ;
        o[19] <= i[0] ^ i[5] ^ i[6] ^ i[7] ^ i[8] ^ i[9] ^ n[0] ^ n[2] ^ n[3] ^ n[4] ;
        
        n[0] <= i[1] ^ i[6] ^ i[7] ^ i[8]  ^ i[9]  ^ i[10] ^ n[0]  ^ n[1] ^ n[3] ^ n[4] ^ n[5] ;
        n[1] <= i[1] ^ i[2] ^ i[6] ^ i[11] ^ n[2]  ^ n[3]  ^ n[6] ;
        n[2] <= i[2] ^ i[3] ^ i[7] ^ i[12] ^ n[3]  ^ n[4]  ^ n[7] ;
        n[3] <= i[3] ^ i[4] ^ i[8] ^ i[13] ^ n[4]  ^ n[5]  ^ n[8] ;
        n[4] <= i[4] ^ i[5] ^ i[9] ^ i[14] ^ n[5]  ^ n[6]  ^ n[9] ;
        n[5] <= i[0] ^ i[5] ^ i[6] ^ i[10] ^ i[15] ^ n[1]  ^ n[5]  ^ n[6] ^ n[7] ;
        n[6] <= i[1] ^ i[6] ^ i[7] ^ i[11] ^ i[16] ^ n[2]  ^ n[6]  ^ n[7] ^ n[8] ;
        n[7] <= i[2] ^ i[7] ^ i[8] ^ i[12] ^ i[17] ^ n[3]  ^ n[7]  ^ n[8] ^ n[9] ;
        n[8] <= i[0] ^ i[3] ^ i[8] ^ i[9]  ^ i[13] ^ i[18] ^ n[1]  ^ n[4] ^ n[5] ^ n[8] ^ n[9] ;
        n[9] <= i[0] ^ i[1] ^ i[4] ^ i[9]  ^ i[10] ^ i[14] ^ i[19] ^ n[1] ^ n[2] ^ n[6] ^ n[9] ;
      end
    end
  end

endmodule

