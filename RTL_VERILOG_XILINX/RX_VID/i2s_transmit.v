//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: i2s_transmit.v,v $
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
// Output data over I2S.  This module is designed to read directly from a FIFO
// When the INCR signal is set the next sample should be presented on the D
// input.
//
// ------------------------------------------------------------------------------
// $Id: i2s_transmit.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: i2s_transmit.v,v $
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
module i2s_transmit (
  SCK,
  SDA,
  WS,
  EN,
  TEST,
  D,
  INCR);

  input SCK;
  output SDA;
  wire SDA;
  input WS;
  input EN;
  input TEST;
  input [23:0] D;
  output INCR;
  reg INCR;

  reg WSD;
  reg WSD2;
  wire WSP;
  reg [23:0] SR;

//------------------------------------------------------------------------------
//MODULE BODY
//------------------------------------------------------------------------------

  always @(posedge SCK)  begin
    begin
      WSD <= WS;
      WSD2 <= WSD;
    end
  end

  assign WSP = WS ^ WSD;

  always @(posedge SCK)  begin
    begin
      if (WSP == 1'b1) begin
        if (TEST == 1'b0) begin
          SR <= D;
        end
        else if ((TEST == 1'b1)) begin
          if (WS == 1'b1) begin
            SR <= 24'h905501;
          end else begin
            SR <= 24'h80C301;
          end
        end
        INCR <= 1'b1;
      end else begin
        INCR <= 1'b0;
        SR <= {SR[22:0] , 1'b0};
      end
    end
  end

  assign SDA = SR[23] & EN;

endmodule
