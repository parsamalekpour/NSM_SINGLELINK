//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_tx_clocks.vhd,v $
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
// $Revision: 1.0 $ $Date: 2012/01/28 18:32:40 $
//
// Description:
// Instantiate DCM and clock muxes for TX clock
//
// ------------------------------------------------------------------------------
// $Id: ipt_tx_clocks.vhd,v 1.0 2012/01/28 18:32:40 justin.sibley Exp $
// $Name: $
// $Log: ipt_tx_clocks.vhd,v $
// Revision 1.0  2012/01/28 18:32:40  justin.sibley
// Update from xilinx3
//
//-------------------------------------------------------------------------------

module ipt_tx_clocks
(
  input wire fix_clk,             // Fixed rate/cpu bus clk
  input wire fix_rst,             // Fixed/cpu reset signal

  input wire se_clk,              // Single Ended Clock Input

  output wire tx_clk1x000,         // Transmit 1X Rate Clock
  output wire tx_clk2x000,         // Transmit 2X Rate Clock
  output wire tx_clk2x180,         // Transmit 2X 180 Phase clock (Xilinx Only)
  
  output wire tx_clk1x000_en,     // Clock enable for Tx data path

  output wire tx_lvds_clk_p,      // LVDS TX P Clock
  output wire tx_lvds_clk_n,      // LVDS TX N Clock
  
  input wire [2:0] freqselect,    // Selected frequency

  input wire ser_ic_lock,         // Lock from serialiser (LMH0340) IC  
  output wire locked              // DCM locked       
);

  parameter G_RTL_SIM = "FALSE";
  
  wire dcm_rst ;
  wire dcm_locked ;

  wire d_clk1x000 ;
  wire d_clk2x000 ;
  wire d_clk2x180 ;

  wire buf_d_clk1x000 ;
  wire buf_d_clk2x000 ;
  wire buf_d_clk2x180 ;
  
  wire i_tx_lvds_clk ;

  reg [16:0] timeout ;

  reg [2:0] freqselect_dly ;

  wire tx_clk_ddr ;

  reg en_toggle ;
  reg clkout_toggle ;

  wire sdfreq ;

  assign sdfreq = ( freqselect == 3'b000 ) ? 1'b1 : 1'b0 ;

  //Tx PLL:
  DCM_SP
  #(
    .CLK_FEEDBACK           ("1X"),
    .CLKDV_DIVIDE           (2.0),
    .CLKFX_DIVIDE           (1),
    .CLKFX_MULTIPLY         (4),
    .CLKIN_DIVIDE_BY_2      ("FALSE"),
    .CLKIN_PERIOD           (6.734),
    .CLKOUT_PHASE_SHIFT     ("NONE"),
    .DESKEW_ADJUST          ("SOURCE_SYNCHRONOUS"),
    .PHASE_SHIFT            (0),
    .STARTUP_WAIT           ("FALSE"),
    .DUTY_CYCLE_CORRECTION  ("TRUE")
  )
  DCM_SP_inst
  (
    .CLKIN                (se_clk),
    .CLKFB                (buf_d_clk1x000 ),
    .DSSEN                (1'b0),
    .PSINCDEC             (1'b0),
    .PSEN                 (1'b0),
    .PSCLK                (1'b0),
    .RST                  (dcm_rst),
    .CLK0                 (d_clk1x000),
    .CLK90                (),
    .CLK180               (),
    .CLK270               (),
    .CLK2X                (d_clk2x000),
    .CLK2X180             (d_clk2x180),
    .CLKDV                (),
    .CLKFX                (),
    .CLKFX180             (),
    .LOCKED               (dcm_locked),
    .PSDONE               (),
    .STATUS               ()
  );

  // Global Buffer for Tx Video Clock
  BUFG u_tx1_clk1x000_BUFG
  (
    .I                    (d_clk1x000),
    .O                    (buf_d_clk1x000)
  );

  // Global Buffer for Tx DDR Clock
  BUFGMUX u_tx1_clk2x000_BUFG
  (
    .I0                   (d_clk2x000),
    .I1                   (d_clk1x000),
    .S                    (sdfreq),
    .O                    (buf_d_clk2x000)
  );

  assign buf_d_clk2x180 = ~buf_d_clk2x000;

  assign tx_clk1x000 = buf_d_clk1x000 ;
  assign tx_clk2x000 = buf_d_clk2x000 ;
  assign tx_clk2x180 = 0 ;

  always @( posedge fix_clk )
  begin
    freqselect_dly <= freqselect ;
    if ( ~timeout[16] )
      timeout <= timeout + 1 ;
    else if ( timeout[16] && ~dcm_locked )   // || ~deser_ic_locked )
      timeout <= timeout + 1 ;
    else if ( ~dcm_locked || freqselect_dly != freqselect )
      timeout <= 0 ;
  end

  assign dcm_rst = ~timeout[16] ;

  assign locked = dcm_locked ;

  always @( posedge buf_d_clk2x000 )
  begin
    clkout_toggle <= ~clkout_toggle ;
  end
  
  // Generate output DDR Clock for Serialiser (LMH0340)
  ODDR2 u_lvds_oddr2_0
  (
    .D0  (1'b1),
    .D1  (1'b0),
    .C0  (buf_d_clk2x000),
    .C1  (buf_d_clk2x180),
    .CE  (1'b1),
    .R   (1'b0),
    .S   (1'b0),
    .Q   (tx_clk_ddr)
  );

  // LVDS Output buffer for TX DDR Clock
  OBUFDS
  #(
    .IOSTANDARD ("LVDS_25")
  )
  u_tx_clk_obufds
  (
    .I  (tx_clk_ddr),
    .O  (tx_lvds_clk_p),
    .OB (tx_lvds_clk_n)
  );
  
  
  always @( posedge buf_d_clk1x000 )
  begin
    if ( sdfreq )
      en_toggle <= ~en_toggle ;
    else
      en_toggle <= 1'b1 ;
  end
  
  assign tx_clk1x000_en = en_toggle ;


endmodule
