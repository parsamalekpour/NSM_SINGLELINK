//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_rx_clocks.vhd,v $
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
// Top level module for xilinx clocks.  Implements two DCMS, with state machines
// to control automatic reset on change of settigns or input.
//
// ------------------------------------------------------------------------------
// $Id: ipt_rx_clocks.vhd,v 1.0 2012/01/28 18:32:40 justin.sibley Exp $
// $Name: $
// $Log: ipt_rx_clocks.vhd,v $
// Revision 1.0  2012/01/28 18:32:40  justin.sibley
// Update from xilinx3
//
//-------------------------------------------------------------------------------

module ipt_rx_clocks
(
  input wire fix_clk,             // Fixed rate/cpu bus clk
  input wire fix_rst,             // Fixed/cpu reset signal

  input wire rx_lvds_clk_p,       // LVDS RX P clock
  input wire rx_lvds_clk_n,       // LVDS RX N clock
  output wire rx_lvds_clk,        // LVDS RX P clock

  output wire rx_clk1x000,         // 1X RX rate clock
  output wire rx_clk2x000,         // 2X RX Rate Clock
  output wire rx_clk2x180,         // 2X RX Rate Clock

  input wire deser_ic_lock,       // Lock from deserialiser (LMH0341) IC
  input wire sdfreq,              // Rx clock is SD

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
  
  wire i_rx_lvds_clk ;

  reg [16:0] timeout ;
  
  // Input LVDS Buffer for DDR clock from LMH0341 Deserialiser.
  // This input buffer uses the IBUF_DELAY feature to shift the
  // input clock in order that the DDR data can be recovered
  IBUFGDS
  #(
    .IOSTANDARD           ("LVDS_25"),
    .DIFF_TERM            ("TRUE"),
    .IBUF_DELAY_VALUE     ("6")
  )
  u_rx_clk_ibufgds
  (
    .I                    (rx_lvds_clk_p),
    .IB                   (rx_lvds_clk_n),
    .O                    (i_rx_lvds_clk)
  );

  //RX PLL:
  DCM_SP
  #(
    .CLK_FEEDBACK         ("2X"),
    .CLKDV_DIVIDE         (2.0),
    .CLKFX_DIVIDE         (1),
    .CLKFX_MULTIPLY       (4),
    .CLKIN_DIVIDE_BY_2    ("TRUE"),
    .CLKIN_PERIOD         (3.367),
    .CLKOUT_PHASE_SHIFT   ("NONE"),
    .DESKEW_ADJUST        ("SOURCE_SYNCHRONOUS"),
    .PHASE_SHIFT          (0),
    .STARTUP_WAIT         ("FALSE")
  )
  DCM_SP_inst
  (
    .CLKIN                (i_rx_lvds_clk ),
    .CLKFB                (buf_d_clk2x000 ),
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

  // Global Buffer for RX Video Clock
  BUFGMUX u_rx1_clk1x000
  (
    .I0                   (d_clk1x000),
    .I1                   (d_clk2x000),
    .S                    (sdfreq),
    .O                    (buf_d_clk1x000)
  );

  // Global Buffer for RX DDR Clock
  BUFG u_rx1_clk2x000_BUFG
  (
    .I                    (d_clk2x000),
    .O                    (buf_d_clk2x000)
  );

  assign rx_clk1x000 = buf_d_clk1x000 ;
  assign rx_clk2x000 = buf_d_clk2x000 ;
  assign rx_clk2x180 = 0 ;

  always @( posedge fix_clk )
  begin
    if ( ~timeout[16] )
      timeout <= timeout + 1 ;
    else if ( timeout[16] && ~dcm_locked && deser_ic_lock )
      timeout <= timeout + 1 ;
    else if ( ~dcm_locked || ~deser_ic_lock )
      timeout <= 0 ;
  end

  assign dcm_rst = ~timeout[16] ;

  assign locked = dcm_locked ;

endmodule
