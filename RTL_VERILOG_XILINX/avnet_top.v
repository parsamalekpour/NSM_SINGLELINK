//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: avnet_top.vhd,v $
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
// $Revision: 1.3 $ $Date: 2008/11/20 18:00:34 $
//
// Description:
// Top Level Entity for Avnet Board
// ------------------------------------------------------------------------------
// $Id: avnet_top.vhd,v 1.3 2008/11/20 18:00:34 justin.sibley Exp $
// $Name: $
// $Log: avnet_top.vhd,v $
// Revision 1.3  2008/11/20 18:00:34  justin.sibley
// *** empty log message ***
//
// Revision 1.2  2008/11/14 17:32:17  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.4  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
// Revision 1.3  2008/09/12 16:15:46  justin.sibley
// *** empty log message ***
//
// Revision 1.2  2008/08/19 20:43:37  justin.sibley
// Fixed a few bugs
// Removed debug from switches IF
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
// Initial Checkin post divide
//
// Revision 1.3  2008/08/14 08:25:04  justin.sibley
// - Updated software to provide buttons and switches interface
// - Fixed 3G Standard detection
//
// Revision 1.2  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------

//-- Uncomment the following library declaration if instantiating

//-- any Xilinx primitives in this code.

module avnet_top_verilog
(
  //bank 0
  input wire [3:0] switch_pb,           //j17,15,13,10
  inout wire sma,                       //k14
  input wire exp1_se_clk_in,            //j14
  input wire exp1_diff_clk_in_p,        //b14
  input wire exp1_diff_clk_in_n,        //a14
  input wire clk_125mhz,                //f13
  inout wire [21:0] exp1_diff_p,
  inout wire [21:0] exp1_diff_n,
  inout wire [33:0] exp1_se_io,
  output wire exp1_diff_clk_out_p,      //a4
  output wire exp1_diff_clk_out_n,      //b4
  output wire exp1_se_clk_out,
  input wire fpga_pudc,                 //g8
  input wire [7:0] dip,                 //a7,g16,f20,d15,d19,f10,a5,a23

  //bank 1
  input wire sam_irq,                   //l23
  output wire flash_we,                 //y20
  output wire flash_oe,                 //ae26
  output wire flash_ce,                 //ad25
  output wire [23:0] flash_a,
  output wire [3:0] sispel,             //ac25,ad26,w21,w20
  output wire [6:0] sam_a,
  input wire [15:0] sam_d,
  output wire sam_oe_n,
  output wire sam_we_n,
  output wire sam_ce_n,
  output wire sam_reset_n,
  input wire sam_brdy,
  output wire suspend,
  input wire clk_25_175m,
  output wire [7:0] led,
  output wire flash_reset,
  output wire fpga_rs232_tx,
  input wire fpga_rs232_rx,
  output wire dac_vsync,
  output wire dac_hsync,
  output wire [3:0] dac_g,
  output wire [3:0] dac_b,
  output wire [3:0] dac_r,
  output wire [3:0] digi1,
  output wire [3:0] digi2,
  inout wire [33:0] exp2_se_io,
  input wire dbg_rx_p,
  input wire dbg_rx_n,
  output wire dbg_tx_p,
  output wire dbg_tx_n,

  //bank 2
  input wire po_reset_n,
  inout wire [2:0] fpga_m,
  output wire spi_sel,
  inout wire [21:0] exp2_diff_p,
  inout wire [21:0] exp2_diff_n,
  input wire exp2_se_clk_in,
  input wire exp2_diff_clk_in_p,
  input wire exp2_diff_clk_in_n,
  output wire exp2_se_clk_out,
  output wire exp2_diff_clk_out_p,
  output wire exp2_diff_clk_out_n,
  output wire spi_mosi,
  output wire led_green,
  output wire fpga_init,
  input wire [7:0] flash_d,
  output wire spi_clk,
  input wire clk_socket,

  //bank 3
  inout wire eth_crs,
  inout wire eth_col,
  inout wire eth_rx_dv,
  inout wire eth_rx_er,
  inout wire [7:0] eth_rx,
  inout wire eth_int,
  inout wire [7:0] eth_tx,
  inout wire eth_tx_en,
  inout wire eth_tx_er,
  inout wire eth_gtx_clk,
  inout wire eth_mdc,
  inout wire eth_mdio,
  inout wire eth_rst,
  inout wire eth_mclk,
  inout wire mb_fb_clk,
  inout wire clk_fb_mb,
  inout wire eth_rx_clk,
  inout wire eth_tx_clk,

  inout wire ddr2_odt,
  inout wire ddr2_casn,
  inout wire ddr2_wen,
  inout wire ddr2_csn,
  inout wire ddr2_rasn,
  inout wire ddr2_bs0,
  inout wire ddr2_bs1,
  inout wire ddr2_cke,
  output wire [12:0] ddr2_a,
  input wire [31:0] ddr2_d,
  inout wire ddr2_ldm_1,
  inout wire ddr2_udm_1,

  inout wire ddr2_udqs_1,
  inout wire ddr2_udqsn_1,
  inout wire ddr2_udqs_0,
  inout wire ddr2_udqsn_0,
  inout wire ddr2_ldqs_1,
  inout wire ddr2_ldqsn_1,
  inout wire ddr2_ldqs_0,
  inout wire ddr2_ldqsn_0,
  inout wire ddr2_udm_0,
  inout wire ddr2_ldm_0,

  inout wire rst_dqs_div,

  inout wire fpga_ddr_clk1_p,
  inout wire fpga_ddr_clk1_n,
  inout wire fpga_ddr_clk0_p,
  inout wire fpga_ddr_clk0_n
);

  parameter G_RTL_SIM = 0;              //! set to true for rtl simulation
  parameter G_UART_RATE = 55;

  wire [1:0] test_i2s_sdo;

  wire pca_scl1_r;
  wire pca_sda1_r;
  wire pca_scl1_t;
  wire pca_sda1_t;

  wire pca_sda_oe;
  wire pca_scl_oe;

  wire txlock;
  wire rxlock;
  wire no_ref;
  wire no_lock;
  wire clk_ref_sel;
  wire genlock;
  wire hsync;
  wire vsync;

  wire ref_hsync;
  wire ref_vsync;

  wire format;
  wire tof;
  wire odd_even_field;
  wire seclk;
  wire reset_control;

  wire [4:0] rxout_p;
  wire [4:0] rxout_n;
  wire [4:0] txin_p;
  wire [4:0] txin_n;

  wire diff_clk_p;
  wire diff_clk_n;
  wire diff_clk;
  wire pll_clk;

  wire tx_clkin_p;
  wire tx_clkin_n;
  wire rx_clkout_p;
  wire rx_clkout_n;

  wire [7:0] i_addr;
  wire [15:0] i_wdata;
  wire i_rnw;
  wire [15:0] o_rdata;

  wire [31:0] led_cntr;

  wire po_reset;

  wire rs232_tx;

  wire [15:0] debug_led;
  wire [7:0] debug_sw;

  wire [3:0] testclk;

  wire recv_clk;

  wire gen_clk_p;                    // Generated Clock P
  wire gen_clk_n;                    // Generated Clock N

  wire xmit_clk;                     // Transmit Clock

  wire clk_aud_24m576;               // 24M576 Audio Clock

  wire i2s_ws;                       // I2S Word select clock
  wire i2s_sck;                      // I2S Serial clock
  wire [7:0] i2s_sdi;                // I2S Serial data in
  wire [7:0] i2s_sdo;                // I2S Serial data out

  wire a_scl;
  wire a_scl_oe;
  wire a_sda;
  wire a_sda_oe;


  // Instantiate iomodule interface
  iomodule_top u_iomodule_top
  (
    //--------------------------------------------------------------------------------------------------
    // fpga connections                                                                               --
    //--------------------------------------------------------------------------------------------------
    //bank 0    
    .exp_se_clk_in           (exp1_se_clk_in),
    .exp_diff_clk_in_p       (exp1_diff_clk_in_p),
    .exp_diff_clk_in_n       (exp1_diff_clk_in_n),
    .exp_diff_p              (exp1_diff_p),
    .exp_diff_n              (exp1_diff_n),
    .exp_se_io               (exp1_se_io),
    .exp_diff_clk_out_p      (exp1_diff_clk_out_p),
    .exp_diff_clk_out_n      (exp1_diff_clk_out_n),
    .exp_se_clk_out          (exp1_se_clk_out),

    //--------------------------------------------------------------------------------------------------
    // io module connections                                                                          --
    //--------------------------------------------------------------------------------------------------

    .pca_scl1_t              (pca_scl1_t),
    .pca_sda1_t              (pca_sda1_t),
    .pca_scl1_r              (pca_scl1_r),
    .pca_sda1_r              (pca_sda1_r),
    .pca_sda_oe              (pca_sda_oe),
    .pca_scl_oe              (pca_scl_oe),

    .txlock                  (txlock),
    .rxlock                  (rxlock),
    .no_ref                  (no_ref),
    .no_lock                 (no_lock),
    .clk_ref_sel             (clk_ref_sel),
    .genlock                 (genlock),
    .hsync                   (hsync),
    .vsync                   (vsync),
    .ref_hsync               (ref_hsync),
    .ref_vsync               (ref_vsync),
    .format                  (format),
    .tof                     (tof),
    .odd_even_field          (odd_even_field),
    .seclk                   (seclk),
    .reset_control           (reset_control),

    .rxout_p                 (rxout_p),
    .rxout_n                 (rxout_n),
    .txin_p                  (txin_p),
    .txin_n                  (txin_n),

    .diff_clk_p              (diff_clk_p),
    .diff_clk_n              (diff_clk_n),

    .tx_clkin_p              (tx_clkin_p),
    .tx_clkin_n              (tx_clkin_n),
    .rx_clkout_p             (rx_clkout_p),
    .rx_clkout_n             (rx_clkout_n)
  );

  assign xmit_clk   = clk_aud_24m576;
  assign po_reset = ~po_reset_n;
  
  control_top
  #(
    .G_UART_RATE             (G_UART_RATE)
  )
  u_control_top
  (
    .clk                     (clk_25_175m),
    .rst                     (po_reset),

    //i2c io
    .scl_pad_i               (pca_scl1_r),
    .scl_pad_o               (pca_scl1_t),
    .scl_padoen_o            (pca_scl_oe),
    .sda_pad_i               (pca_sda1_r),
    .sda_pad_o               (pca_sda1_t),
    .sda_padoen_o            (pca_sda_oe),

    //uart io   - can probably be simplified to use fewer signals
    .srx_pad_i               (fpga_rs232_rx),
    .stx_pad_o               (rs232_tx),
    .rts_pad_o               (),
    .cts_pad_i               (1'b1),
    .dtr_pad_o               (),
    .dsr_pad_i               (1'b1),
    .ri_pad_i                (1'b1),
    .dcd_pad_i               (1'b1),

    //reg io  - roughly compatible with existing interface
    .i_addr                  (i_addr),
    .i_wdata                 (i_wdata),
    .i_rnw                   (i_rnw),
    .o_rdata                 (o_rdata),
    .debug_led               (debug_led),
    .i2c_sel                 (),
    .debug_pb                (switch_pb),
    .debug_sw                (debug_sw)
  );

  assign led = debug_led[7:0];
  assign debug_sw = dip;
  assign fpga_rs232_tx = rs232_tx;

  ipt_top
  #(
    .G_RTL_SIM               (G_RTL_SIM),
    .G_SIM_FREQ              (3'b000),
    .G_FIX_FREQ              (25175.0)
  )
  u_ipt_top
  (
    .cpu_clk                 (clk_25_175m),
    .cpu_rst                 (po_reset),

    .rx_lvds_p               (rxout_p),
    .rx_lvds_n               (rxout_n),
    .rx_lvds_clk_p           (rx_clkout_p),
    .rx_lvds_clk_n           (rx_clkout_n),

    .tx_lvds_p               (txin_p),
    .tx_lvds_n               (txin_n),
    .tx_lvds_clk_p           (tx_clkin_p),
    .tx_lvds_clk_n           (tx_clkin_n),

    .pll_clk_p               (diff_clk_p),
    .pll_clk_n               (diff_clk_n),
    .pll_clk_out             (pll_clk),

    .clk_24m576_p            (gen_clk_p),
    .clk_24m576_n            (gen_clk_n),
    .clk_24m576_out          (clk_aud_24m576),

    .se_clk                  (seclk),

    .deser_ic_lock           (rxlock),
    .ser_ic_lock             (txlock),
    .rst_deser_ic            (),
    .rst_ser_ic              (),

    .sdi_ck_sel0             (),    //not used in this case
    .sdi_ck_sel1             (),
    .sdi_ck_en1              (),

    //from lmh1982
    .tof_p                   (tof),    //singled ended io for xilinx
    .tof_n                   (1'b0),

    .genlock_no_lock         (no_lock),
    .genlock_no_ref          (no_ref),

    .freerun                 (genlock),    //this could be wrong, probably best to control with i2c

    //from lmh1981
    .hsync_p                 (hsync),
    .hsync_n                 (1'b0),

    .vsync_p                 (vsync),
    .vsync_n                 (1'b0),

    .oddeven_p               (odd_even_field),
    .oddeven_n               (1'b0),

    .vformat_p               (format),
    .vformat_n               (1'b0),

    .ref_hsync               (ref_hsync),
    .ref_vsync               (ref_vsync),

    .i_addr                  (i_addr),
    .i_wdata                 (i_wdata),
    .i_rnw                   (i_rnw),
    .o_rdata                 (o_rdata),

    .testclk                 (testclk),

    .i2s_ws                  (i2s_ws),
    .i2s_sck                 (i2s_sck),
    .i2s_sdi                 (i2s_sdi),
    .i2s_sdo                 (i2s_sdo)          
  );

  //tieoffs for unused stuff:
  assign sam_reset_n = 1'b1;
  assign sam_we_n = 1'b1;
  assign spi_clk = 1'b0;
  assign spi_sel = 1'b0;
  assign suspend = 1'b0;
  assign sispel = {4{1'b0}};
  assign spi_mosi = 1'b0;
  assign ddr2_a = {13{1'b0}};
  assign flash_a = {24{1'b0}};

  assign dac_hsync = 1'b0;
  assign dac_vsync = 1'b0;
  assign fpga_init = 1'b0;
  assign dac_b = {4{1'b0}};
  assign dac_g = {4{1'b0}};
  assign dac_r = {4{1'b0}};
  // digi1 <= (others => 1'b0);
  assign digi2 = {4{1'b0}};
  assign led_green = 1'b0;
  assign dbg_tx_p = 1'b0;
  assign dbg_tx_n = 1'b0;
  assign flash_ce = 1'b0;
  assign flash_we = 1'b0;
  assign flash_oe = 1'b0;
  assign exp2_se_clk_out = 1'b0;
  assign flash_reset = 1'b0;
  assign exp2_diff_clk_out_p = 1'bZ;
  assign exp2_diff_clk_out_n = 1'bZ;

  assign sam_ce_n = 1'b1;
  assign sam_oe_n = 1'b1;
  assign sam_we_n = 1'b1;
  assign sam_a = {7{1'b0}};

  assign digi1[0] = testclk[0];   
  assign digi1[1] = testclk[1];   
  assign digi1[2] = testclk[2];
  assign digi1[3] = testclk[3];

  assign reset_control = po_reset_n;


endmodule
