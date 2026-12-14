//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_rx_vid_mon.v,v $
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
// Monitor received video.  Outputs flags that indicate a loss of deserialiser
// lock, loss of descrambler lock, and video reset signal.
//
// ------------------------------------------------------------------------------
// $Id: ipt_rx_vid_mon.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_rx_vid_mon.v,v $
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
module ipt_rx_vid_mon
(
  input wire fix_clk,
  input wire vid_clk,
  input wire vid_clk_en,
  input wire vid_rst,
  input wire rst_flag,
  input wire deser_lock,
  input wire descram_lock,

  output wire deser_flag,
  output wire descram_flag,
  output wire vid_rst_flag
);

  reg [3:0] vid_rst_cnt;
  reg vid_rst_dly;
  reg deser_lock_dly;
  reg descram_lock_dly;
  reg i_vid_rst_flag;
  reg i_deser_flag;
  reg i_descram_flag;


  //Count signal to mark that the vid_rst signal has been asserted
  always @(posedge fix_clk)
  begin
    vid_rst_dly <= vid_rst;
    
    if ( vid_rst_dly && ~vid_rst )
      vid_rst_cnt <= vid_rst_cnt + 1;

    if ( rst_flag )
      i_vid_rst_flag <= 1'b0;
    else if ( vid_rst_dly != vid_rst )
      i_vid_rst_flag <= 1'b1;
  end

  assign vid_rst_flag = i_vid_rst_flag;

  //Latch if descrambler present drops
  always @(posedge fix_clk)
  begin
    descram_lock_dly <= descram_lock;
    if ( rst_flag )
      i_descram_flag <= 1'b0;
    else if ( descram_lock_dly  != descram_lock )
      i_descram_flag <= 1'b1;
  end

  assign descram_flag = i_descram_flag;

  //Latch if deserialiser lock drops
  always @(posedge fix_clk)
  begin
    deser_lock_dly <= deser_lock;
    if ( rst_flag )
      i_deser_flag <= 1'b0;
    else if ( deser_lock_dly != deser_lock )
      i_deser_flag <= 1'b1;   
  end

  assign deser_flag = i_deser_flag;


endmodule
