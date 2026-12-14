//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_sync_fifo.v,v $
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
// Synchronises Data across clock domains
// ------------------------------------------------------------------------------
// $Id: ipt_sync_fifo.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_sync_fifo.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:17  justin.sibley
// Initial Checkin post divide
//
// Revision 1.5  2008/08/11 13:42:32  justin.sibley
// - Fixed timing for all formats
// - Genlock operation correct
// - Altera PLLs lock correctly
// - Xilinx now meets timing
// - Pulse bar broken
//
// Revision 1.4  2008/08/07 19:27:16  justin.sibley
// Fixed lots of stuff:
//  - Genlock now functions correctly
//  - Create RAM modules for audio and missing testpattern, these should now work
//  - Cleaned up lots of video timing issues
//  - Tidied up datapath / cleaned up video timing and delays
//  - Added TRS and Pattern timing flags
//
//
// Revision 1.2  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_sync_fifo
(
  rst,
  clk_in,
  clk_in_en,
  data_in,
  clk_out,
  clk_out_en,
  data_out
);

  parameter G_FIFO_WIDTH = 23;
  
  input rst;
  input clk_in;
  input clk_in_en;
  input [G_FIFO_WIDTH - 1:0] data_in;
  input clk_out;
  input clk_out_en;
  
  output [G_FIFO_WIDTH - 1:0] data_out;
  reg [G_FIFO_WIDTH - 1:0] data_out;

  reg  [3:0] r_ptr, w_ptr ;
  wire [8:0] r_addr, w_addr ;
  reg  w_meta, wsync, rsync ;
  wire [31:0] w_data, r_data ;


  // FIFO write address
  always @(posedge clk_in or posedge rst)
  begin
    if ( rst )
    begin
      w_ptr <= {4{1'b0}};
      wsync <= 1'b0 ;
    end
    else if ( clk_in_en )
    begin
      w_ptr <= w_ptr + 1 ;
      if ( w_ptr == 4'b1111 )
        wsync <= 1'b1 ;
      else
        wsync <= 1'b0 ;
    end
  end

  assign w_addr = { 5'b00000, w_ptr } ;
  assign w_data = { 8'b00000000, data_in } ;
  

	// Clock resync FIFO: 512 x 32-bit
  ram_dual_generic_w32 i2s_output_fifo  
  (
    .CLKA   (clk_in),
    .ADDRA  (w_addr),
    .ENA    (clk_in_en),
    .WEA    (1'b1),
    .DIA    (w_data),

    .CLKB   (clk_out),
    .ADDRB  (r_addr),
    .ENB    (clk_out_en),
    .DOB    (r_data)
  ) ;


  // FIFO read address
  always @(posedge clk_out or posedge rst)  begin
    if ( rst )
      r_ptr <= 4'b0000;
    else if ( clk_out_en )
    begin
      if ( r_ptr[3:1] == 3'b000 && rsync )      //Check for pointer clash
         r_ptr <= 4'b1001 ;
      else
        r_ptr <= r_ptr + 1 ;
    end
  end

  assign r_addr = { 5'b00000, r_ptr } ;
  
  // Write pointer re-clocking
  always @ (posedge rsync or posedge wsync)
  begin
    if ( rsync )
      w_meta <= 1'b0 ;
    else
      w_meta <= 1'b1 ;
  end

  always @ ( posedge rst or posedge clk_out)
  begin
    if ( rst )
      rsync <= 1'b0 ;
    else if ( clk_out_en == 1'b1 )
      rsync <= w_meta ;
  end


  // Data output register
  always @ ( posedge clk_out )
  begin
    if ( clk_out_en )
      data_out <= r_data[G_FIFO_WIDTH-1:0] ;
  end

endmodule
