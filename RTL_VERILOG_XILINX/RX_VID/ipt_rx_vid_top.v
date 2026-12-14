//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_rx_vid_top.v,v $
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
// Performs input video analysis.  This module descrambles the input video.  It 
// is then fed to modules which perform error checking, audio extraction, 
// SMPTE352 ID Extraction and status monitoring.
//
// ------------------------------------------------------------------------------
// $Id: ipt_rx_vid_top.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_rx_vid_top.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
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
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module ipt_rx_vid_top
(
  // Video in:
  input wire vid_clk,
  input wire vid_clk_en,
  input wire vid_2x_toggle,
  input wire vid_rst,
  input wire [19:0] vid_data_in,
  input wire deser_lock,          // For status monitoring

  // Video out
  output wire [19:0] vid_data_out,
  output wire vid_trs_out,
  output wire [2:0] vid_fvh_out,
  output wire [3:0] vid_format_out,
  output wire [2:0] vid_freq_out,
  output wire vid_present_out,

  // I2S audio output from embedded video
  input wire i2s_sck,                 // I2S bit clock input (at 50x audio sample rate)
  input wire i2s_ws,                  // I2S word select input
  output wire i2s_sdo,                // I2S serial audio data output

  // CPU Bus / fixed rate clock for std_detect
  input wire fix_clk,

  // Status and control Registers:
  output reg  [15:0] status_rx_vid,
  output reg  [15:0] status_rx_vid_std,
  output wire [15:0] status_rx_vid_crc,
  output wire [15:0] status_rx_vid_edh1,
  output wire [15:0] status_rx_vid_edh2,
  output wire [15:0] status_rx_vid_edh_ap,
  output wire [15:0] status_rx_vid_edh_ff,
  output wire [15:0] status_audio_in,
  output wire [15:0] status_smpte352_in1,
  output wire [15:0] status_smpte352_in2,
  output wire [15:0] status_clk_cnt,
  input  wire [15:0] control_rx_vid_crc,
  input  wire [15:0] control_audio_in,
  output wire test
);

  parameter G_SIMULATION = "FALSE";
  parameter G_SIM_FREQ = 3'b000;
  parameter G_FIX_FREQ = 25175.0;

  `include "..\ipt_include.v"

  wire [2:0] vid_descram_fvh;
  wire vid_descram_trs;
  wire vid_descram_present;
  wire [19:0] vid_descram_out;
  wire [2:0] vid_std_freq;
  wire [3:0] vid_std_format;
  wire [31:0] edh_data;
  wire vid_rstN;
  wire deser_flag;
  wire descram_flag;
  wire vid_rst_flag;
  wire crc_cnt_rst;
  wire crc_cnt_inhibit;
  wire crc_rst_req;
  wire smpte_352_det;

  assign vid_rstN = ~vid_rst;

  //-----------------------------------------------------------------------------------------------
  // DESCRAMBLER COMPONENT:
  //-----------------------------------------------------------------------------------------------
  Descrambler
  #(
    .G_SIMULATION            (G_SIMULATION)
  )
  u_descrambler
  (
    .rstN                    (vid_rstN),
    .clk                     (vid_clk),
    .clken                   (vid_clk_en),
    .clkfrq                  (vid_std_freq),
    .i                       (vid_data_in),
    .trs                     (vid_descram_fvh),
    .present                 (vid_descram_present),
    .vout                    (vid_descram_out)
  );

  //-----------------------------------------------------------------------------------------------
  // STANDARD DETECT:
  //-----------------------------------------------------------------------------------------------
  ipt_std_detect
  #(
    .G_SIMULATION            (G_SIMULATION),
    .G_SIM_FREQ              (G_SIM_FREQ),
    .G_FIX_FREQ              (G_FIX_FREQ)
  )
  u_ipt_std_detect
  (
    .vid_rst                 (vid_rst),
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_2x_toggle           (vid_2x_toggle),
    .fix_clk                 (fix_clk),
    .present                 (vid_descram_present),
    .fvh                     (vid_descram_fvh),
    .clkfrq                  (vid_std_freq),
    .format                  (vid_std_format),
    .status_clk_cnt          (status_clk_cnt)
  );

  assign crc_rst_req = ((vid_descram_present == 1'b0) || (control_rx_vid_crc[0] == 1'b1)) ? 1'b1 : 1'b0;

  //-----------------------------------------------------------------------------------------------
  // CRC CONTROLLER:
  //-----------------------------------------------------------------------------------------------
  ipt_crc_ctrl u_ipt_crc_ctrl
  (
    .fix_clk                 (fix_clk),
    .vid_rst                 (vid_rst),
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .present                 (vid_descram_present),
    .lock                    (deser_lock),
    .crc_rst_req             (crc_rst_req),
    .holdover_mode_sel       (control_rx_vid_crc[2]),
    .crc_cnt_rst             (crc_cnt_rst),
    .crc_cnt_inhibit         (crc_cnt_inhibit)
  );

  //-----------------------------------------------------------------------------------------------
  // CRC CHECK:
  //-----------------------------------------------------------------------------------------------
  ipt_crc_chk u_ipt_crc_chk
  (
    .vid_rst                 (vid_rst),
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .format                  (vid_std_format),
    .vin                     (vid_descram_out),
    .present                 (vid_descram_present),
    .crcvid_rst              (crc_cnt_rst),
    .crc_cnt_inhibit         (crc_cnt_inhibit),
    .crc_good                (status_rx_vid_crc[15]),
    .crccnt                  (status_rx_vid_crc[14:0])
  );

  //-----------------------------------------------------------------------------------------------
  // EDH CHECK:
  //-----------------------------------------------------------------------------------------------
  ipt_edh_chk u_ipt_edh_chk
  (
    .rstN                    (vid_rstN),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .present                 (vid_descram_present),
    .format                  (vid_std_format),
    .trs                     (vid_descram_fvh),
    .vdata                   (vid_descram_out),
    .rst_cnt                 (crc_cnt_rst),
    .edh_cnt_inhibit         (crc_cnt_inhibit),
    .edh_data                (edh_data),
    .status_apcrc_err        (status_rx_vid_edh_ap),
    .status_ffcrc_err        (status_rx_vid_edh_ff)
  );

  assign status_rx_vid_edh1 = edh_data[15:0];
  assign status_rx_vid_edh2 = edh_data[31:16];

  //---------------------------------------------------------------------------
  // SMPTE 352 "video payload ID" packet detect/extract
  //---------------------------------------------------------------------------
  ipt_smpte352_extract u_smpte352_extract
  (
    .rstN                    (vid_rstN),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .present                 (vid_descram_present),
    .format                  (vid_std_format),
    .vtrs                    (vid_descram_fvh),
    .vdata                   (vid_descram_out),
    .smpte352_ext            ({status_smpte352_in1, status_smpte352_in2}),
    .smpte352_det            (smpte_352_det)
  );
   
  //---------------------------------------------------------------------------
  // Input embedded audio detector
  //---------------------------------------------------------------------------
  AudioIn u_audioin
  (
    .rstN                    (vid_rstN),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .present                 (vid_descram_present),
    .format                  (vid_std_format),
    .vtrs                    (vid_descram_fvh),
    .vdata                   (vid_descram_out),
    .aud_grp_det             (status_audio_in[3:0]),
    .i2s_outen               (control_audio_in[0]),
    .sck                     (i2s_sck),
    .ws                      (i2s_ws),
    .sdo                     (i2s_sdo),
    .i2s_test                ()
  );

  //-----------------------------------------------------------------------------------------------
  // OUTPUT MAPPINGS:
  //-----------------------------------------------------------------------------------------------
  assign vid_data_out    = vid_descram_out;
  assign vid_freq_out    = vid_std_freq;
  assign vid_format_out  = vid_std_format;
  assign vid_trs_out     = vid_descram_trs;
  assign vid_fvh_out     = vid_descram_fvh;
  assign vid_present_out = vid_descram_present;


  //-----------------------------------------------------------------------------------------------
  // STATUS AND CONTROL MAPPING:
  //-----------------------------------------------------------------------------------------------
  always @( posedge fix_clk )
  begin
    status_rx_vid     <= { 12'h000, vid_rst_flag, deser_flag, descram_flag, vid_descram_present };
    status_rx_vid_std <= { 3'b000, smpte_352_det, 1'b0, vid_std_freq, 4'b0000, vid_std_format };
  end

  //Status Monitor
  ipt_rx_vid_mon u_ipt_rx_vid_mon
  (
    .fix_clk                 (fix_clk),

    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),

    .rst_flag                (control_rx_vid_crc[1]),

    .deser_lock              (deser_lock),
    .descram_lock            (vid_descram_present),

    .deser_flag              (deser_flag),
    .descram_flag            (descram_flag),
    .vid_rst_flag            (vid_rst_flag)
  );


endmodule
