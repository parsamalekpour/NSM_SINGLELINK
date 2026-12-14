//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_clock_top_xilinx5.vhd,v $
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
// $Id: ipt_clock_top_xilinx5.vhd,v 1.0 2012/01/28 18:32:40 justin.sibley Exp $
// $Name: $
// $Log: ipt_clock_top_xilinx5.vhd,v $
// Revision 1.0  2012/01/28 18:32:40  justin.sibley
// Update from xilinx3
//
//-------------------------------------------------------------------------------
module ipt_clock_top
(
  input wire fix_clk,             // Fixed rate/cpu bus clk
  input wire fix_rst,             // Fixed/cpu reset signal

  input wire rx_lvds_clk_p,       // LVDS RX P clock
  input wire rx_lvds_clk_n,       // LVDS RX N clock
  output wire rx_lvds_clk,        // LVDS RX P clock

  output wire rx_clk1x000,        // 1X RX rate clock
  output wire rx_clk2x000,        // 2X RX Rate Clock
  output wire rx_clk2x180,        // 2X RX Rate Clock

  input wire sdfreq,              // Rx clock is SD

  input wire deser_ic_lock,       // Lock from deserialiser (LMH0341) IC
  input wire ser_ic_lock,         // Lock from serialiser (LMH0340) IC  

  output wire aud_clk,            // Synchronous 48kHz audio clock

  output wire i2s_bit_clk,        // 3.072MHz bit clock for i2s output (64*48KHz)
  output wire i2s_bit_en,         // 3.072MHz pulse on 24.576MHz clock (high for one cycle, once per bit)
  output wire i2s_ws_clk,         // 48KHz clock for i2s l/r
  
  input wire pll_clk_p,           // PLL LVDS Clock in P
  input wire pll_clk_n,           // PLL LVDS Clock in N
  output wire pll_clk_out,        // 27MHz PLL Clock output

  input wire clk_24M576_p,        // Audio Clock in
  input wire clk_24M576_n,        // Audio Clock in
  output wire clk_24M576_out,     // Audio Clock out

  input wire se_clk,              // Single Ended Clock Input
  
  output wire tx_clk1x000,        // Transmit 1X Rate Clock
  output wire tx_clk2x000,        // Transmit 2X Rate Clock
  output wire tx_clk2x180,        // Transmit 2X 180 Phase clock (Xilinx Only)
  
  output wire tx_clk1x000_en,     // Clock enable for Tx data path

  output wire tx_lvds_clk_p,      // LVDS TX P Clock
  output wire tx_lvds_clk_n,      // LVDS TX N Clock
  
  input wire [2:0] freqselect,    // Selected frequency

  output wire [15:0] status_clk,  // Clock lock and reset status  
  input wire [15:0] control_clk   // Clock control register       
);

  parameter G_RTL_SIM = "FALSE";
  parameter G_INCLUDE_AUDIO_HW = "TRUE";

  wire [1:0] dcm_locked ;
  wire tx_clkin ;
  wire i_rx_clk1x000 ;

  ipt_rx_clocks
  #(
    .G_RTL_SIM     (G_RTL_SIM)     
  )
  u_ipt_rx_clocks
  (
    .fix_clk       (fix_clk),
    .fix_rst       (fix_rst),

    .rx_lvds_clk_p (rx_lvds_clk_p),
    .rx_lvds_clk_n (rx_lvds_clk_n),
    .rx_lvds_clk   (rx_lvds_clk),

    .rx_clk1x000   (i_rx_clk1x000),
    .rx_clk2x000   (rx_clk2x000),
    .rx_clk2x180   (rx_clk2x180),

    .deser_ic_lock (deser_ic_lock),
    .sdfreq        (sdfreq),
    
    .locked        (dcm_locked[0])
  );

  BUFGMUX u_txclkin_bufgmux
  (
    .I0 (se_clk),
    .I1 (i_rx_clk1x000),
    .S  (control_clk[0]),
    .O  (tx_clkin)
  );

  assign rx_clk1x000 = i_rx_clk1x000;
    
  ipt_tx_clocks
  #(
    .G_RTL_SIM      (G_RTL_SIM)     
  )
  u_ipt_tx_clocks
  (
    .fix_clk        (fix_clk),
    .fix_rst        (fix_rst),

    .se_clk         (tx_clkin),

    .tx_clk1x000    (tx_clk1x000),
    .tx_clk2x000    (tx_clk2x000),
    .tx_clk2x180    (tx_clk2x180),

    .tx_clk1x000_en (tx_clk1x000_en),

    .tx_lvds_clk_p  (tx_lvds_clk_p),
    .tx_lvds_clk_n  (tx_lvds_clk_n),

    .freqselect     (freqselect),

    .ser_ic_lock    (ser_ic_lock),
    .locked         (dcm_locked[1])
  );
  
  ipt_audio_clocks
  #(
    .G_RTL_SIM          (G_RTL_SIM),
    .G_INCLUDE_AUDIO_HW (G_INCLUDE_AUDIO_HW)
  )
  u_ipt_audio_clocks 
  (
    .fix_clk        (fix_clk),
    .fix_rst        (fix_rst),

    .pll_clk_p      (pll_clk_p),
    .pll_clk_n      (pll_clk_n),
    .pll_clk_out    (pll_clk_out), 

    .pll_48KHz_clk  (aud_clk),

    .clk_24M576_p   (clk_24M576_p),
    .clk_24M576_n   (clk_24M576_n),
    .clk_24M576_out (clk_24M576_out),

    .i2s_bit_clk    (i2s_bit_clk),
    .i2s_bit_en     (i2s_bit_en),
    .i2s_ws_clk     (i2s_ws_clk)
  );
  
  assign status_clk[1:0] = dcm_locked;


endmodule
