//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_rx_io_xilinx.v,v $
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
// Performs high speed 5 bit to 20 bit deserialisation.
//
// ------------------------------------------------------------------------------
// $Id: ipt_rx_io_xilinx.v,v 1.3 2008/11/14 17:32:17 justin.sibley Exp $
// $Name: $
// $Log: ipt_rx_io_xilinx.v,v $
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
// Revision 1.1  2008/08/15 14:41:17  justin.sibley
// Initial Checkin post divide
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_rx_io
(
  input wire cpu_clk,
  input wire cpu_rst,

  input wire [4:0] rx_lvds_p,
  input wire [4:0] rx_lvds_n,
  input wire rx_clk1x000,
  input wire rx_clk2x000,
  input wire rx_clk2x180,
  input wire [2:0] rx_freq,
  
  output reg  [19:0] rx_data,
  output reg  rx_clk_en
);

  parameter G_RTL_SIM = "FALSE" ;
  
  wire [4:0] rxd_msw ;
  wire [4:0] rxd_lsw ;
  wire [4:0] rxd_ddr ;

  wire [4:0] rxd_msw_a ;
  wire [4:0] rxd_msw_b ;
  wire [4:0] rxd_lsw_a ;
  wire [4:0] rxd_lsw_b ;

  wire [19:0] rxd_demux ;

  wire toggle_1x ;
  wire toggle_1x_n ;
  wire toggle_smp ;
  wire toggle_smp_dly ;
  wire toggle_smp_xor ;
  wire toggle ;

  wire rx_clk2x000_n = ~rx_clk2x000;
  
  wire sdfreq ;

  IBUFDS #( .IOSTANDARD("LVDS_25"), .IBUF_DELAY_VALUE("0"), .IFD_DELAY_VALUE("0"), .DIFF_TERM("TRUE") ) u_ibuf2_0 ( .O(rxd_ddr[0]), .I(rx_lvds_p[0]), .IB(rx_lvds_n[0]) ) ;
  IBUFDS #( .IOSTANDARD("LVDS_25"), .IBUF_DELAY_VALUE("0"), .IFD_DELAY_VALUE("0"), .DIFF_TERM("TRUE") ) u_ibuf2_1 ( .O(rxd_ddr[1]), .I(rx_lvds_p[1]), .IB(rx_lvds_n[1]) ) ;
  IBUFDS #( .IOSTANDARD("LVDS_25"), .IBUF_DELAY_VALUE("0"), .IFD_DELAY_VALUE("0"), .DIFF_TERM("TRUE") ) u_ibuf2_2 ( .O(rxd_ddr[2]), .I(rx_lvds_p[2]), .IB(rx_lvds_n[2]) ) ;
  IBUFDS #( .IOSTANDARD("LVDS_25"), .IBUF_DELAY_VALUE("0"), .IFD_DELAY_VALUE("0"), .DIFF_TERM("TRUE") ) u_ibuf2_3 ( .O(rxd_ddr[3]), .I(rx_lvds_p[3]), .IB(rx_lvds_n[3]) ) ;
  IBUFDS #( .IOSTANDARD("LVDS_25"), .IBUF_DELAY_VALUE("0"), .IFD_DELAY_VALUE("0"), .DIFF_TERM("TRUE") ) u_ibuf2_4 ( .O(rxd_ddr[4]), .I(rx_lvds_p[4]), .IB(rx_lvds_n[4]) ) ;

  IDDR2 #( .DDR_ALIGNMENT("C0"), .INIT_Q0(1'B0), .INIT_Q1(1'B0), .SRTYPE("ASYNC") ) u_lvds_in_iddr2_0 ( .Q0(rxd_msw[0]), .Q1(rxd_lsw[0]), .C0(rx_clk2x000), .C1(rx_clk2x000_n), .CE(1'b1), .D(rxd_ddr[0]), .R(1'b0), .S(1'b0) ) ;
  IDDR2 #( .DDR_ALIGNMENT("C0"), .INIT_Q0(1'B0), .INIT_Q1(1'B0), .SRTYPE("ASYNC") ) u_lvds_in_iddr2_1 ( .Q0(rxd_msw[1]), .Q1(rxd_lsw[1]), .C0(rx_clk2x000), .C1(rx_clk2x000_n), .CE(1'b1), .D(rxd_ddr[1]), .R(1'b0), .S(1'b0) ) ;
  IDDR2 #( .DDR_ALIGNMENT("C0"), .INIT_Q0(1'B0), .INIT_Q1(1'B0), .SRTYPE("ASYNC") ) u_lvds_in_iddr2_2 ( .Q0(rxd_msw[2]), .Q1(rxd_lsw[2]), .C0(rx_clk2x000), .C1(rx_clk2x000_n), .CE(1'b1), .D(rxd_ddr[2]), .R(1'b0), .S(1'b0) ) ;
  IDDR2 #( .DDR_ALIGNMENT("C0"), .INIT_Q0(1'B0), .INIT_Q1(1'B0), .SRTYPE("ASYNC") ) u_lvds_in_iddr2_3 ( .Q0(rxd_msw[3]), .Q1(rxd_lsw[3]), .C0(rx_clk2x000), .C1(rx_clk2x000_n), .CE(1'b1), .D(rxd_ddr[3]), .R(1'b0), .S(1'b0) ) ;
  IDDR2 #( .DDR_ALIGNMENT("C0"), .INIT_Q0(1'B0), .INIT_Q1(1'B0), .SRTYPE("ASYNC") ) u_lvds_in_iddr2_4 ( .Q0(rxd_msw[4]), .Q1(rxd_lsw[4]), .C0(rx_clk2x000), .C1(rx_clk2x000_n), .CE(1'b1), .D(rxd_ddr[4]), .R(1'b0), .S(1'b0) ) ;
    
  FDCPE u_msw_a_0 ( .D(rxd_msw[0]), .Q(rxd_msw_a[0]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_a_1 ( .D(rxd_msw[1]), .Q(rxd_msw_a[1]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_a_2 ( .D(rxd_msw[2]), .Q(rxd_msw_a[2]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_a_3 ( .D(rxd_msw[3]), .Q(rxd_msw_a[3]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_a_4 ( .D(rxd_msw[4]), .Q(rxd_msw_a[4]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;

  FDCPE u_msw_b_0 ( .D(rxd_msw_a[0]), .Q(rxd_msw_b[0]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_b_1 ( .D(rxd_msw_a[1]), .Q(rxd_msw_b[1]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_b_2 ( .D(rxd_msw_a[2]), .Q(rxd_msw_b[2]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_b_3 ( .D(rxd_msw_a[3]), .Q(rxd_msw_b[3]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_msw_b_4 ( .D(rxd_msw_a[4]), .Q(rxd_msw_b[4]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;

  FDCPE u_lsw_a_0 ( .D(rxd_lsw[0]), .Q(rxd_lsw_a[0]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_a_1 ( .D(rxd_lsw[1]), .Q(rxd_lsw_a[1]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_a_2 ( .D(rxd_lsw[2]), .Q(rxd_lsw_a[2]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_a_3 ( .D(rxd_lsw[3]), .Q(rxd_lsw_a[3]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_a_4 ( .D(rxd_lsw[4]), .Q(rxd_lsw_a[4]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;

  FDCPE u_lsw_b_0 ( .D(rxd_lsw_a[0]), .Q(rxd_lsw_b[0]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_b_1 ( .D(rxd_lsw_a[1]), .Q(rxd_lsw_b[1]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_b_2 ( .D(rxd_lsw_a[2]), .Q(rxd_lsw_b[2]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_b_3 ( .D(rxd_lsw_a[3]), .Q(rxd_lsw_b[3]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_lsw_b_4 ( .D(rxd_lsw_a[4]), .Q(rxd_lsw_b[4]), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;

  // Create a 'toggle' signal that is a match with the 1x clock so we don't have to try and sample the 1x clock
  // directly. This signal is generated in the 2x clock domain
  // This is required so that we can output the data as ABCD rather BADC (where A-D are 5 bit chunks)
  // 
  // Signals:
  // 1x Clock    ....----....----....----....----....----....----
  // Toggle_1x   ....--------........--------........--------........
  // 2x Clock    --..--..--..--..--..--..--..--..--..--..--..--..--..--
  // Toggle_smp  ........--------........--------........--------.......
  // SMP XOR     ....----....----....----....----....----....----....
  // Toggle      ----....----....----....----....----....----....----  

  assign toggle_1x_n = ~toggle_1x;

  FDCPE u_toggle_1x   ( .D(toggle_1x_n), .Q(toggle_1x),      .C(rx_clk1x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_toggle_smp  ( .D(toggle_1x),   .Q(toggle_smp),     .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_tog_smp_dly ( .D(toggle_smp),  .Q(toggle_smp_dly), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(1'b0) ) ;
  assign sdfreq = ( rx_freq == 3'b000 ) ? 1'b1 : 1'b0 ;
  assign toggle_smp_xor = toggle_smp ^~ toggle_smp_dly ;
  FDCPE u_toggle ( .D(toggle_smp_xor), .Q(toggle), .C(rx_clk2x000), .CE(1'b1), .CLR(1'b0), .PRE(sdfreq) ) ;
  
  // Demux the signals.  Use the toggle as a clock enable.
  // We receive data as: Which are aligned as:
  // MSW   C A C A       C A C A
  // LSW    D B D B      D B D B
  // These are stored in the two shift registers as:
  // MSW_A   C A C A                              A    A
  // MSW_B     C   C                              B    B
  // LSW_A   D B D B -->Demux + reorder -->       C    C
  // LSW_B     D   D                              D    D
  // Toggle  0 1 0 1  

  FDCPE u_demux_1_0 ( .D(rxd_msw_a[0]), .Q(rxd_demux[15]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_1_1 ( .D(rxd_msw_a[1]), .Q(rxd_demux[16]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_1_2 ( .D(rxd_msw_a[2]), .Q(rxd_demux[17]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_1_3 ( .D(rxd_msw_a[3]), .Q(rxd_demux[18]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_1_4 ( .D(rxd_msw_a[4]), .Q(rxd_demux[19]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  
  FDCPE u_demux_2_0 ( .D(rxd_lsw_a[0]), .Q(rxd_demux[10]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_2_1 ( .D(rxd_lsw_a[1]), .Q(rxd_demux[11]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_2_2 ( .D(rxd_lsw_a[2]), .Q(rxd_demux[12]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_2_3 ( .D(rxd_lsw_a[3]), .Q(rxd_demux[13]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_2_4 ( .D(rxd_lsw_a[4]), .Q(rxd_demux[14]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;

  FDCPE u_demux_3_0 ( .D(rxd_msw_b[0]), .Q(rxd_demux[5]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_3_1 ( .D(rxd_msw_b[1]), .Q(rxd_demux[6]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_3_2 ( .D(rxd_msw_b[2]), .Q(rxd_demux[7]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_3_3 ( .D(rxd_msw_b[3]), .Q(rxd_demux[8]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_3_4 ( .D(rxd_msw_b[4]), .Q(rxd_demux[9]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;

  FDCPE u_demux_4_0 ( .D(rxd_lsw_b[0]), .Q(rxd_demux[0]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_4_1 ( .D(rxd_lsw_b[1]), .Q(rxd_demux[1]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_4_2 ( .D(rxd_lsw_b[2]), .Q(rxd_demux[2]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_4_3 ( .D(rxd_lsw_b[3]), .Q(rxd_demux[3]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;
  FDCPE u_demux_4_4 ( .D(rxd_lsw_b[4]), .Q(rxd_demux[4]), .C(rx_clk2x000), .CE(toggle), .CLR(1'b0), .PRE(1'b0) ) ;

  
  always @ ( posedge rx_clk1x000 )
  begin
    if ( sdfreq )
    begin
      if ( ~toggle_1x )
        rx_clk_en <= 1'b1 ;
      else
        rx_clk_en <= 1'b0 ;
    end
    else
      rx_clk_en <= 1'b1 ;

    rx_data <= rxd_demux ;
  end

endmodule
