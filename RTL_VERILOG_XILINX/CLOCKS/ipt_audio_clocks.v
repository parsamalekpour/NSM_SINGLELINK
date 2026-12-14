//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_audio_clocks.vhd,v $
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
// $Revision: 1.1 $ $Date: 2009/10/09 16:08:07 $
//
// Description:
// Generates various clocks for audio.
//
// ------------------------------------------------------------------------------
// $Id: ipt_audio_clocks.vhd,v 1.1 2009/10/09 16:08:07 justin.sibley Exp $
// $Name: $
// $Log: ipt_audio_clocks.vhd,v $
// Revision 1.1  2009/10/09 16:08:07  justin.sibley
// Updated clocking for audio firmware
//
// ------------------------------------------------------------------------------

module ipt_audio_clocks
(
  input wire fix_clk,          // Fixed rate/cpu bus clk
  input wire fix_rst,          // Fixed/cpu reset signal

  input wire pll_clk_p,        // 27MHz LVDS clock from LMH1982
  input wire pll_clk_n,        // 27MHz LVDS clock from LMH1982
  output wire pll_clk_out,     // 27MHz PLL Clock output

  output wire pll_48KHz_clk,   // 48KHz Clock derived from 27MHz PLL

  input wire clk_24M576_p,     // Audio Clock in
  input wire clk_24M576_n,     // Audio Clock in    
  output wire clk_24M576_out,  // Audio Clock out   

  output reg i2s_bit_clk,      // 3.072MHz bit clock for i2s output (64*48KHz)
  output reg i2s_bit_en,       // 3.072MHz pulse on 24.576MHz clock (high for one cycle, once per bit)
  output reg i2s_ws_clk        // 48KHz clock for i2s l/r
);

  parameter G_RTL_SIM = "FALSE";
  parameter G_INCLUDE_AUDIO_HW = "FALSE";

  wire pll_27M_clk ;
  wire clk_24M576 ;
  reg [8:0] aclk_cnt ;
  reg [11:0] pclk_cnt ;
  reg i_aud_clk ;


  // 27MHz PLL Input
  IBUFGDS
  #(
    .IOSTANDARD         ("LVDS_25"),
    .DIFF_TERM          ("TRUE"),
    .IBUF_DELAY_VALUE   ("6")
  )
   u_lvds_pll_ibufgds
  (
    .I      (pll_clk_p),
    .IB     (pll_clk_n),
    .O      (pll_27M_clk)
  );
  
  assign pll_clk_out = pll_27M_clk ;
  
  // @brief    Generate 48KHz sample clock from 27MHz PLL Clock
  // @details  We need a signal that toggles at 96KHz (e.g. a 48KHz square wave), which is 27MHz/281.25.
  //           To get this we count 281+281+281+282, which gives us a synchronous 48KHz clock
  always @ ( posedge pll_27M_clk )
  begin
    if ( pclk_cnt[11:10] == "00" )
    begin
      if ( pclk_cnt[9:0] == 281 )
      begin
        pclk_cnt[9:0]   <= 10'b0000000000 ;
        pclk_cnt[11:10] <= 2'b01 ;
      end
      else
        pclk_cnt[9:0] <= pclk_cnt[9:0] + 1;
    end
    else
    begin
      if ( pclk_cnt[9:0] == 280 )
      begin
        pclk_cnt[9:0]   <= 10'b0000000000 ;
        pclk_cnt[11:10] <= pclk_cnt[11:10] + 1 ;
      end
      else
        pclk_cnt[9:0] <= pclk_cnt[9:0] + 1 ;
    end
  end
  
  assign pll_48KHz_clk = pclk_cnt[10] ;

  // Generate additional logic for audio expansion boards

  generate

    if ( G_INCLUDE_AUDIO_HW == "TRUE" )
    begin
  
      IBUFDS 
      #(
        .IOSTANDARD   ("LVDS_25"),
        .DIFF_TERM    ("TRUE")
      )    
      u_audio_clock_ibufds
      (
        .I            (clk_24M576_p),
        .IB           (clk_24M576_n),
        .O            (clk_24M576)
      );

      // @brief    Counter for audio clock generation
      always @ ( posedge clk_24M576 )
      begin
        aclk_cnt <= aclk_cnt + 1 ;
      end
  
      // @brief    Generate i2s clocks from counter
      always @ ( posedge clk_24M576 )
      begin
        i2s_bit_clk <= ~aclk_cnt[2] ;                                   // Divide by 8   = 3.072MHz          
        i2s_ws_clk  <= aclk_cnt[8] ;                                    // Divide by 512 = 48KHz
        i2s_bit_en  <= ~aclk_cnt[2] && ~( aclk_cnt[0] | aclk_cnt[1] );  // Single pulse on i2s_bit_clk
      end

      assign clk_24M576_out = clk_24M576 ;
    end

  endgenerate

endmodule
