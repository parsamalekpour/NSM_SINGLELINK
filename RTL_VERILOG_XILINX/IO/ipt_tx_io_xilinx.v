//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_tx_io_xilinx.v,v $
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
// $Revision: 1.3 $ $Date: 2008/11/14 17:32:17 $
//
// Description:
// High speed serialisation of video data.  Input is 20 bit at up to 150MHz,
// output is 5 bit LVDS DDR at 300 MHz (600Mbps x 5 -> 3Gb/s)
//
// ------------------------------------------------------------------------------
// $Id: ipt_tx_io_xilinx.v,v 1.3 2008/11/14 17:32:17 justin.sibley Exp $
// $Name: $
// $Log: ipt_tx_io_xilinx.v,v $
// Revision 1.3  2008/11/14 17:32:17  justin.sibley
// *** empty log message ***
//
// Revision 1.2  2008/11/04 20:02:12  justin.sibley
// Use diff clk 1 input
// Fix verilog 3G
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.2  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/08/15 14:41:17  justin.sibley
// Initial Checkin post divide
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------

module ipt_tx_io 
(
  input wire cpu_clk,
  input wire cpu_rst,

  input wire tx_clk1x000,
  input wire tx_clk2x000,
  input wire tx_clk2x180,
    
  input wire sdclken,
  input wire [2:0] freqselect,

  input wire [19:0] tx_data,

  output wire [4:0] tx_lvds_p,
  output wire [4:0] tx_lvds_n,
  
  output wire test
);
  
  parameter G_RTL_SIM = "FALSE" ;

  reg [4:0] tx_data_a ;
  reg [4:0] tx_data_b ;
  reg [4:0] tx_data_c ;
  reg [4:0] tx_data_d ;

  wire [4:0] tx_ddr ;

  reg [4:0] tx_data_msw_a_early ;
  reg [4:0] tx_data_lsw_early ;
  reg [4:0] tx_data_msw_a ;
  reg [4:0] tx_data_lsw ;
  reg [4:0] tx_data_msw ;

  reg  toggle ;
  wire toggle_1x ;
  wire toggle_1x_n ;
  wire toggle_smp ;
  wire toggle_smp_dly ;
  wire toggle_smp_xor ;


  wire sdfreq = ( freqselect == 3'b000 ) ? 1'b1 : 1'b0 ;

  wire tx_clk2x000_n = ~tx_clk2x000;  
  
  always @ ( posedge tx_clk2x000 )
  begin
    if ( sdclken )
    begin
      tx_data_a <= tx_data[19:15] ;
      tx_data_b <= tx_data[14:10] ;
      tx_data_c <= tx_data[9:5] ;
      tx_data_d <= tx_data[4:0] ;
    end
  end
  
  assign toggle_1x_n = ~toggle_1x ;

  FDCPE u_toggle_1x
	(
		.D   (toggle_1x_n),
		.Q   (toggle_1x),
		.C   (tx_clk1x000),
		.CE  (1'b1),
		.CLR (1'b0),
		.PRE (1'b0)
	);

  FDCPE u_toggle_smp
	(
		.D   (toggle_1x),
		.Q   (toggle_smp),
		.C   (tx_clk2x000),
		.CE  (1'b1),
		.CLR (1'b0),
		.PRE (1'b0)
	);

  FDCPE u_tog_smp_dly
	(
		.D   (toggle_smp),
		.Q   (toggle_smp_dly),
		.C   (tx_clk2x000),
		.CE  (1'b1),
		.CLR (1'b0),
		.PRE (1'b0)
	);

  assign toggle_smp_xor = ( toggle_smp ^ toggle_smp_dly ) & ~sdfreq ;

	//---------------------------------------
	// Output DDR registers
	//---------------------------------------

  always @ ( toggle or sdfreq or sdclken or tx_data_a or tx_data_b or tx_data_c or tx_data_d )
  begin
    if ( toggle || ( sdclken && sdfreq ) )
    begin
      tx_data_msw_a_early <= tx_data_a ;
      tx_data_lsw_early   <= tx_data_b ;
    end
    else
    begin
      tx_data_msw_a_early <= tx_data_c ;
      tx_data_lsw_early   <= tx_data_d ;
    end
  end

  always @ ( posedge tx_clk2x000 )
  begin
    toggle        <= toggle_smp_xor ;
    tx_data_lsw   <= tx_data_lsw_early ;
    tx_data_msw_a <= tx_data_msw_a_early ;
  end

  always @ ( negedge tx_clk2x000 )
  begin
    tx_data_msw <= tx_data_msw_a ;
  end

  ODDR2 #(.DDR_ALIGNMENT("NONE")) u_lvds_oddr2_0 ( .D0(tx_data_lsw[0]), .D1(tx_data_msw[0]), .C0(tx_clk2x000), .C1(tx_clk2x000_n), .CE(1'b1), .R(1'b0), .S(1'b0), .Q(tx_ddr[0]) ) ;
  ODDR2 #(.DDR_ALIGNMENT("NONE")) u_lvds_oddr2_1 ( .D0(tx_data_lsw[1]), .D1(tx_data_msw[1]), .C0(tx_clk2x000), .C1(tx_clk2x000_n), .CE(1'b1), .R(1'b0), .S(1'b0), .Q(tx_ddr[1]) ) ;
  ODDR2 #(.DDR_ALIGNMENT("NONE")) u_lvds_oddr2_2 ( .D0(tx_data_lsw[2]), .D1(tx_data_msw[2]), .C0(tx_clk2x000), .C1(tx_clk2x000_n), .CE(1'b1), .R(1'b0), .S(1'b0), .Q(tx_ddr[2]) ) ;
  ODDR2 #(.DDR_ALIGNMENT("NONE")) u_lvds_oddr2_3 ( .D0(tx_data_lsw[3]), .D1(tx_data_msw[3]), .C0(tx_clk2x000), .C1(tx_clk2x000_n), .CE(1'b1), .R(1'b0), .S(1'b0), .Q(tx_ddr[3]) ) ;
  ODDR2 #(.DDR_ALIGNMENT("NONE")) u_lvds_oddr2_4 ( .D0(tx_data_lsw[4]), .D1(tx_data_msw[4]), .C0(tx_clk2x000), .C1(tx_clk2x000_n), .CE(1'b1), .R(1'b0), .S(1'b0), .Q(tx_ddr[4]) ) ;

  OBUFDS #(.IOSTANDARD("LVDS_25")) u_lvds_obufds_0 ( .I(tx_ddr[0]), .O(tx_lvds_p[0]), .OB(tx_lvds_n[0]) ) ;
  OBUFDS #(.IOSTANDARD("LVDS_25")) u_lvds_obufds_1 ( .I(tx_ddr[1]), .O(tx_lvds_p[1]), .OB(tx_lvds_n[1]) ) ;
  OBUFDS #(.IOSTANDARD("LVDS_25")) u_lvds_obufds_2 ( .I(tx_ddr[2]), .O(tx_lvds_p[2]), .OB(tx_lvds_n[2]) ) ;
  OBUFDS #(.IOSTANDARD("LVDS_25")) u_lvds_obufds_3 ( .I(tx_ddr[3]), .O(tx_lvds_p[3]), .OB(tx_lvds_n[3]) ) ;
  OBUFDS #(.IOSTANDARD("LVDS_25")) u_lvds_obufds_4 ( .I(tx_ddr[4]), .O(tx_lvds_p[4]), .OB(tx_lvds_n[4]) ) ;

  assign test = toggle_1x ;
  
endmodule
