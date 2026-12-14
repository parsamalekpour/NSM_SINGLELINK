//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_crc_ctrl.v,v $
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
// Provides enhanced control of CRC checking functions.  Two modes of operation
// are provided.  In standard mode the CRC check is enabled whenever video is 
// detected.  Upon loss of signal the CRC error counter is reset to zero.  In 
// holdover mode, the CRC error checking is disabled upon loss of video,
// a timeout is used to disable the error count for approx 1ms after the signal
// is regained.
//
// ------------------------------------------------------------------------------
// $Id: ipt_crc_ctrl.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_crc_ctrl.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_crc_ctrl
(
  input wire fix_clk,                // Fixed rate clock for timeout
  input wire vid_rst,                // System master reset
  input wire vid_clk,                // SDI video input clock 74.25MHz
  input wire vid_clk_en,             // clock enable
  input wire present,                // Valid signal present
  input wire lock,                   // Any signal present?
  input wire crc_rst_req,            // Manual Override for CRC reset
  input wire holdover_mode_sel,      // Select holdover mode behaviour.
  output reg crc_cnt_rst,            // Reset CRC error counter
  output reg crc_cnt_inhibit         // Prevent CRC error counter from incrementing
);


  reg [15:0] dly_count;  //Count approx 1 ms for delay


  always @( posedge fix_clk )
  begin
    if ( present && ~dly_count[15] )
      dly_count <= dly_count + 1;
    else
      dly_count <= 0 ;
  end

  always @( posedge fix_clk )
  begin
    if ( ~holdover_mode_sel )
    begin
      //Basic Mode, reset on loss of video:
      crc_cnt_inhibit <= 1'b0;
      crc_cnt_rst <= ~present | crc_rst_req;
    end
    else
    begin
      //Holdover mode.  Set inhibit on loss of video, and clear on timeout after video present
      if ( ~lock )
      begin
        crc_cnt_inhibit <= 1'b1;
        crc_cnt_rst <= 1'b0;
      end
      else if ( dly_count[15] )
      begin
        crc_cnt_inhibit <= 1'b0;
        crc_cnt_rst <= crc_rst_req;   //Only reset on request when not inhibit        
      end
      else
        crc_cnt_rst <= 1'b0;
    end
  end

endmodule
