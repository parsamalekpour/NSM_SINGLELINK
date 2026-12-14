//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_sync_gen.v,v $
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
// Sync signal output generator
//
// ------------------------------------------------------------------------------
// $Id: ipt_sync_gen.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_sync_gen.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
//-------------------------------------------------------------------------------
//! Use IEEE Library
//! Use Logic Elements
//! Use Arith Elements
//! Use Unsigned Elements
//! Use Work Library
//! Use IPT Include Definitions

// Output sync (to LMH1982 PLL) module
module ipt_sync_gen
(
  input wire rx_clk,
  input wire [2:0] rx_fvh,
  input wire [3:0] rx_format,

  output reg hsync,
  output reg vsync
);

  `include "..\ipt_include.v"

  reg [2:0] fvh_dly_1;
  reg [2:0] fvh_dly_2;
  wire prog;

  assign prog = ( rx_format == `I576_50 || rx_format == `I486_60 || rx_format == `S1080_24 || rx_format == `I1080_50 || rx_format == `I1080_60 ) ? 1'b0 : 1'b1 ;

  always @(posedge rx_clk)
  begin
    fvh_dly_1 <= rx_fvh;
    fvh_dly_2 <= fvh_dly_1;
    hsync <= ~fvh_dly_1[0];

    if ( ~fvh_dly_2[0] && fvh_dly_1[0] )
    begin
      //On rising edge hsync, generate vsync output if in first field.
      if ( ~fvh_dly_2[1] && fvh_dly_1[1] && ( prog || fvh_dly_1[2] ) )
        vsync <= 1'b0;
      else if ( fvh_dly_2[1] && ~fvh_dly_1[1] )
        vsync <= 1'b1;
    end
  end

endmodule
