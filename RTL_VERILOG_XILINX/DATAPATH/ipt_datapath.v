//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_datapath.v,v $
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
// $Revision: 1.2 $ $Date: 2008/11/14 17:32:17 $
//
// Description:
// Top level for the datapath.  This module instantiates the test pattern
// generators, audio, edh, trs&crc and smpte352 modules.  It can operate either
// using data from the test pattern generator, or from the received video.
//
// ------------------------------------------------------------------------------
// $Id: ipt_datapath.v,v 1.2 2008/11/14 17:32:17 justin.sibley Exp $
// $Name: $
// $Log: ipt_datapath.v,v $
// Revision 1.2  2008/11/14 17:32:17  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.5  2008/08/11 13:42:32  justin.sibley
// - Fixed timing for all formats
// - Genlock operation correct
// - Altera PLLs lock correctly
// - Xilinx now meets timing
// - Pulse bar broken
//
// Revision 1.4  2008/08/07 19:27:15  justin.sibley
// Fixed lots of stuff:
//  - Genlock now functions correctly
//  - Create RAM modules for audio and missing testpattern, these should now work
//  - Cleaned up lots of video timing issues
//  - Fixed some timing problems with Xilinx Code
//  - Tidied up datapath / cleaned up video timing and delays
//  - Added TRS and Pattern timing flags
//
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_datapath
(
  input wire vid_rx_clk,
  input wire [19:0] vid_rx_data,    //Descrambled data from vid_rx_top

  input wire vid_clk,               //PLL Generated video clock
  input wire vid_clk_en,            //PLL Generated video clock
  input wire vid_rst,               //Reset
  input wire fix_clk,
  
  input wire [3:0] timing_format,
  input wire [2:0] timing_fvh,
  input wire [10:0] timing_line,
  input wire [2:0] timing_freq,
  input wire timing_trs,
  input wire ntsc_line20,

  output reg [19:0] vid_data_out,

  //Timing input control signals
  input wire atrig,                 // Trigger to start audio embed on video
  input wire vctrl,                 // Line select for audio control packet
  input wire vswitch,               // Video switching line
  input wire smpte352_tim,          // SMPTE 352 insertion timing
  input wire edh_ap_tim,            // EDH active picture CRC calc enable
  input wire edh_ff_tim,            // EDH full-field CRC calc enable
  input wire edh_in_tim,            // EDH packet insert timing
  output wire [7:0] afncnt,         // Audio frame number max count
  input wire [7:0] audfrm,          // Audio frame number
  input wire pat_tim,               // Test pattern generation start flag

  // I2S audio input for embedding on video
  input wire i2s_sck,               // I2S bit clock input (at 50x audio sample rate)
  input wire i2s_ws,                // I2S word select input
  input wire i2s_sdi,               // I2S serial audio data input

  // Control and Status
  input wire [15:0] control_dp,
  input wire [15:0] control_dp_format,
  input wire [15:0] control_dp_freq,
  input wire [15:0] control_audio_out,
  input wire [15:0] control_audio_out_incr1,
  input wire [15:0] control_audio_out_incr2,
  input wire [15:0] control_audio_out_csb1,
  input wire [15:0] control_audio_out_csb2,
  input wire [15:0] control_pattern,
  input wire [15:0] control_smpte352_out,
  input wire [15:0] control_pattern_update_1,
  input wire [15:0] control_pattern_update_2,
  input wire [15:0] control_pattern_update_addr,
  output wire [15:0] status_datapath,

  output wire test
);

  `include "..\ipt_include.v"

  wire [19:0] vid_data;
  wire vid_trs;
  wire [2:0] vid_fvh;
  wire [3:0] vid_format;
  wire [2:0] vid_freq;
  reg  [2:0] vid_fvh_d1;
  wire [3:0] vid_out_format;
  wire [2:0] vid_out_freq;
  wire [19:0] vid_pattern;
  reg  [19:0] vid_trs_in;
  wire [19:0] vid_trs_out;
  wire vid_rst_n;
  wire [19:0] vid_aud_out;
  wire smpte352_del;
  wire [19:0] vid_smpte_out;
  wire [2:0] pat_fvh;
  reg  [2:0] edh_tim;
  wire [19:0] vid_edh_out;
  wire [2:0] vid_timing_fvh;
  wire [2:0] vid_timing_fvh_d1;
  wire [10:0] vid_timing_line;
  reg  [10:0] vid_timing_line_d1;
  wire vid_timing_trs;
  reg  vid_timing_trs_d1;
  wire [19:0] vid_data_d1;
  wire [19:0] vid_data_d2;
  wire [19:0] vid_data_d3;
  

  assign vid_rst_n = ~vid_rst;

  assign vid_data         = vid_rx_data;
  assign vid_freq         = timing_freq;
  assign vid_timing_fvh   = timing_fvh;
  assign vid_format       = timing_format;
  assign vid_timing_line  = timing_line;
  assign vid_timing_trs   = timing_trs;

  //---------------------------------------------------------------------------
  // TEST PATTERN GENERATOR
  //---------------------------------------------------------------------------
  testpattern_top u_testpattern_top
  (
    .vid_rst                      (vid_rst),
    .vid_clk                      (vid_clk),
    .vid_clk_en                   (vid_clk_en),
    .fix_clk                      (fix_clk),
    .format                       (vid_format),
    .line                         (vid_timing_line),
    .trs                          (vid_timing_trs),
    .fvh                          (vid_timing_fvh),
    .pat_tim                      (pat_tim),
    .pattrn                       (vid_pattern),
    .control_pattern              (control_pattern),
    .control_pattern_update_1     (control_pattern_update_1),
    .control_pattern_update_2     (control_pattern_update_2),
    .control_pattern_update_addr  (control_pattern_update_addr)
  );


  //---------------------------------------------------------------------------
  // DATA MUX
  //---------------------------------------------------------------------------
  //Select between test pattern and input video data
  //Setting bit 0 causes input trs  to be passed to the TRS and CRC inserter, 
  //otherwise the TRS and CRC are generated by the timing generator
  //Compensate for H timing delays
  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
    begin
      vid_fvh_d1 <= vid_fvh;

      if ( control_dp[1] )
        vid_trs_in  <= vid_data;
      else
        vid_trs_in  <= vid_pattern;

      edh_tim             <= { edh_ap_tim, edh_ff_tim, edh_in_tim } ;
      vid_timing_line_d1  <= vid_timing_line;   //Note line is not used when passing input video through
      vid_timing_trs_d1   <= vid_timing_trs;
    end
  end


  //---------------------------------------------------------------------------
  // TRS AND CRC INSERT
  //---------------------------------------------------------------------------  
  Trs_Crc u_trs_crc
  (
    .rstN                    (vid_rst_n),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .format                  (vid_format),
    .crc_err_ins             (control_dp[6]),
    .fvh                     (vid_timing_fvh),
    .ntsc_line20             (ntsc_line20),
    .trs                     (vid_timing_trs),
    .line                    (vid_timing_line_d1),
    .vin                     (vid_trs_in),
    .vout                    (vid_trs_out)
  );


  //---------------------------------------------------------------------------
  // Insert embedded audio ANC packets
  //---------------------------------------------------------------------------  
  AudioOut u_audio_out
  (
    .rstN                    (vid_rst_n),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .pclk                    (fix_clk),
    .aclk                    (fix_clk),
    .audclk                  (test),
    .sck                     (i2s_sck),
    .ws                      (i2s_ws),
    .sdi                     (i2s_sdi),
    .csN                     (1'b1),
    .weN                     (1'b1),
    .addr                    (9'b000000),
    .data                    (32'h00000000),
    .format                  (vid_format),
    .freq                    (vid_freq),
    .insert                  (control_dp[3]),
    .atrig                   (atrig),
    .vctrl                   (vctrl),
    .vswitch                 (vswitch),
    .grpsel                  (control_audio_out[1:0]),
    .extsel                  (control_audio_out[2]),
    .acprate                 (control_audio_out[7:4]),
    .incr1                   (control_audio_out_incr1[7:0]),
    .incr2                   (control_audio_out_incr1[15:8]),
    .incr3                   (control_audio_out_incr2[7:0]),
    .incr4                   (control_audio_out_incr2[15:8]),
    .csb                     ({control_audio_out_csb1, control_audio_out_csb2}),
    .audfrm                  (audfrm),
    .smpte352_in             (smpte352_tim),
    .smpte352_out            (smpte352_del),
    .vin                     (vid_trs_out),
    .vout                    (vid_aud_out)
  );


  //---------------------------------------------------------------------------
  // SMPTE 352 "video payload ID" packet insertion
  //---------------------------------------------------------------------------
  ipt_smpte352_insert u_smpte352_insert
  (
    .rstN                    (vid_rst_n),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .clkfrq                  (vid_freq),
    .format                  (vid_format),
    .insert                  (control_dp[4]),
    .smpte352_tim            (smpte352_del),
    .smpte352_ins            (control_smpte352_out),
    .vin                     (vid_aud_out),
    .vout                    (vid_smpte_out)
  );


  //---------------------------------------------------------------------------
  // Insert EDH packets (486i and 576i formats only)
  //---------------------------------------------------------------------------
  ipt_edh_insert u_edh_insert
  (
    .rstN                    (vid_rst_n),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .format                  (vid_format),
    .fvh                     (vid_timing_fvh),
    .insert                  (control_dp[5]),
    .edh_err_ins             (control_dp[6]),
    .edh_ap_tim              (edh_tim[2]),
    .edh_ff_tim              (edh_tim[1]),
    .edh_in_tim              (edh_tim[0]),
    .vin                     (vid_smpte_out),
    .vout                    (vid_edh_out)
  );


  //---------------------------------------------------------------------------
  // OUTPUT DATA MUX
  //---------------------------------------------------------------------------  
  //Select between direct descrambler -> scrambler passthrough or trs/crc inserted
  //data/test pattern.  Setting control dp bit 1 to 1 causes descrambled data to be passed through
  always @ ( posedge vid_clk )
  begin
    if ( vid_clk_en )
    begin
      if ( control_dp[0] )
        vid_data_out <= vid_rx_data;
      else if ( control_dp[5] )           // Extra loop around EDH since it only
        vid_data_out <= vid_edh_out;      // Obeys SD timing constraints
      else
        vid_data_out <= vid_smpte_out;
    end
  end


endmodule
