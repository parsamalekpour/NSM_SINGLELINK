//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_top.v,v $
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
// $Revision: 1.4 $ $Date: 2008/11/20 18:00:34 $
//
// Description:
// Top level module for video IP.
//
// ------------------------------------------------------------------------------
// $Id: ipt_top.v,v 1.4 2008/11/20 18:00:34 justin.sibley Exp $
// $Name: $
// $Log: ipt_top.v,v $
// Revision 1.4  2008/11/20 18:00:34  justin.sibley
// *** empty log message ***
//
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
// Revision 1.4  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
// Revision 1.3  2008/08/19 20:43:37  justin.sibley
// Fixed a few bugs
// Removed debug from switches IF
//
// Revision 1.2  2008/08/15 19:28:03  justin.sibley
// Fix some project build bugs
// Fix audio timing
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
// Initial Checkin post divide
//
// Revision 1.6  2008/08/14 08:25:04  justin.sibley
// - Updated software to provide buttons and switches interface
// - Fixed 3G Standard detection
//
// Revision 1.5  2008/08/07 19:27:16  justin.sibley
// Fixed lots of stuff:
//  - Genlock now functions correctly
//  - Create RAM modules for audio and missing testpattern, these should now work
//  - Cleaned up lots of video timing issues
//  - Fixed some timing problems with Xilinx Code
//  - Tidied up datapath / cleaned up video timing and delays
//  - Added TRS and Pattern timing flags
//
// Revision 1.4  2008/07/30 21:56:15  justin.sibley
// - Fix Quartus Project Build
//
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
//! Use IEEE Library
//! Use Logic Elements
//! Use Arith Elements
//! Use Unsigned Elements
//! Use Work Library
//! Use IPT Include Definitions
//! Top level of IPT Video Processing IP 
//! This module instantiates the top level of the video IP.  This takes the LVDS inputs from
//! The deserialiser and other devices and generates output video.  It also interfaces with
//! a control system via a register interface.
//! @brief Main Architecture
//! @details Implement the main components of the system - video RX, Datapath, Video TX and clock control/reset

module ipt_top
(
  input wire cpu_clk,               //! fixed rate cpu/system clock
  input wire cpu_rst,               //! system wide reset

  input wire [4:0] rx_lvds_p,       //! rx video lvds data p
  input wire [4:0] rx_lvds_n,       //! rx video lvds data n
  input wire rx_lvds_clk_p,         //! rx clock lvds p
  input wire rx_lvds_clk_n,         //! rx clock lvds n

  output wire [4:0] tx_lvds_p,      //! tx video lvds data p
  output wire [4:0] tx_lvds_n,      //! tx video lvds data n
  output wire tx_lvds_clk_p,        //! tx clock lvds p
  output wire tx_lvds_clk_n,        //! tx clock lvds n

  input wire pll_clk_p,             //! pll lvds clock p
  input wire pll_clk_n,             //! pll lvds clock n
  output wire pll_clk_out,          //! pll clock output

  input wire clk_24m576_p,          // Audio clock from I/O
  input wire clk_24m576_n,          // Audio clock from I/O
  output wire clk_24m576_out,       // Audio clock output

  input wire se_clk,                //! single ended clock input

  input wire deser_ic_lock,         //! input lock signal from deserialiser
  input wire ser_ic_lock,           //! input lock signal from serialiser
  output wire rst_deser_ic,         //! reset to deser ic
  output wire rst_ser_ic,           //! reset to ser ic

  output wire sdi_ck_sel0,          //! selection for pll clk in (hd 0, sd 1)
  output wire sdi_ck_sel1,          //! selection for external clock
  output wire sdi_ck_en1,           //! enable external clock

  // from lmh1982
  input wire tof_p,                 //! top of frame lvds p
  input wire tof_n,                 //! top of frame lvds n

  input wire genlock_no_lock,       //! genlock no lock signal
  input wire genlock_no_ref,        //! genlock no ref signal

  output wire freerun,              //! freerun signal

  // from lmh1981
  input wire hsync_p,               //! genlock hsync lvds p
  input wire hsync_n,               //! genlock hsync lvds n

  input wire vsync_p,               //! genlock vsync lvds p
  input wire vsync_n,               //! genlock vsync lvds n

  input wire oddeven_p,             //! genlock odd/even frame lvds p
  input wire oddeven_n,             //! genlock odd/even frame lvds n

  input wire vformat_p,             //! genlock vformat data p
  input wire vformat_n,             //! genlock vformat data n

  output wire ref_hsync,
  output wire ref_vsync,

  input wire [7:0] i_addr,          //! register address input
  input wire [15:0] i_wdata,        //! register write data
  input wire i_rnw,                 //! register read not write
  output wire [15:0] o_rdata,       //! register read data

  output wire [3:0] testclk,        // Test points

  output wire i2s_ws,               // I2S Word select clock  
  output wire i2s_sck,              // I2S Serial clock       
  input wire [7:0] i2s_sdi,         // I2S Serial data in     
  output wire [7:0] i2s_sdo         // I2S Serial data out    
);

  parameter G_RTL_SIM  = "FALSE";   //! set to true for rtl simulation
  parameter G_SIM_FREQ = 3'b000;    //! force frequency for simulation
  parameter G_FIX_FREQ = 25175.0;

  `include "ipt_include.v"

  //local variables
  wire rx_clk1x000;
  wire rx_clk2x000;
  wire rx_clk2x180;
  wire rx_clk1x000_en;
  
  wire [19:0] rx_vid_data_raw;
  wire [19:0] rx_vid_data;
  wire rx_lvds_clk;

  wire [2:0] rx_vid_fvh;
  wire [2:0] rx_vid_freq;
  wire [3:0] rx_vid_format;
  wire rx_vid_trs;
  wire rx_vid_present;

  wire tx_clk1x000;
  wire tx_clk2x000;
  wire tx_clk2x180;
  wire [19:0] tx_vid_data;
  wire [19:0] tx_vid_data_raw;
  wire tx_lvds_clk;
  wire tx_clk1x000_en;

  wire cpu_rst_n;
  wire test_sig;

  wire [3:0] timing_format;
  wire [2:0] timing_fvh;
  wire [10:0] timing_line;
  wire [2:0] timing_freq;
  wire timing_trs;

  wire atrig;                   // trigger to start audio embed on video
  wire vctrl;                   // line select for audio control packet
  wire vswitch;                 // video switching line
  wire smpte352_tim;            // smpte 352 insertion timing
  wire edh_ap_tim;              // edh active picture crc calc enable
  wire edh_ff_tim;              // edh full-field crc calc enable
  wire edh_in_tim;              // edh packet insert timing
  wire [7:0] afncnt;            // audio frame number max count
  wire [7:0] audfrm;            // audio frame number
  wire pat_tim;                 // test pattern generation start flag

  wire [22:0] rx_data_sync_in;
  wire [22:0] rx_data_sync_out;
  wire [2 :0] rx_fvh_sync;
  wire [19:0] rx_data_sync;

  reg vid_2x_toggle;
  wire sdfreq;
  wire ntsc_line20;

  wire [15:0] status_rx_vid;
  wire [15:0] status_rx_vid_std;
  wire [15:0] status_rx_vid_crc;
  wire [15:0] status_rx_vid_edh1;
  wire [15:0] status_rx_vid_edh2;
  wire [15:0] status_rx_vid_edh_ap;
  wire [15:0] status_rx_vid_edh_ff;
  wire [15:0] status_audio_in;
  wire [15:0] status_smpte352_in1;
  wire [15:0] status_smpte352_in2;
  wire [15:0] status_audio_out;
  wire [15:0] status_clk;
  wire [15:0] status_rst;
  wire [15:0] status_genlock;
  wire [15:0] status_vformat_1;
  wire [15:0] status_vformat_2;
  wire [15:0] status_genformat;
  wire [15:0] status_timing;
  wire [15:0] status_clk_cnt;
  
  wire [15:0] control_rx_io;
  wire [15:0] control_reset;
  wire [15:0] control_rx_vid_crc;
  wire [15:0] control_dp;
  wire [15:0] control_dp_format;
  wire [15:0] control_dp_freq;
  wire [15:0] control_clk;
  wire [15:0] control_audio_in;
  wire [15:0] control_audio_out;
  wire [15:0] control_audio_out_incr1;
  wire [15:0] control_audio_out_incr2;
  wire [15:0] control_audio_out_csb1;
  wire [15:0] control_audio_out_csb2;
  wire [15:0] control_pattern;
  wire [15:0] control_smpte352_out;
  wire [15:0] control_pattern_update_1;
  wire [15:0] control_pattern_update_2;
  wire [15:0] control_pattern_update_addr;
  wire [15:0] control_genlock;

  wire clk_24m576;

  wire i_i2s_ws;
  wire i_i2s_sck;
  wire i_i2s_sdo;
  
  assign status_rst = { 12'h000, deser_ic_lock, ser_ic_lock, cpu_rst_n, cpu_rst };

  assign cpu_rst_n = ~cpu_rst;

  // RX IO Component
  // Performs input DDR and 5 bit to 20 bit (1:4) demultiplex
  ipt_rx_io 
  #(
    .G_RTL_SIM            (G_RTL_SIM)
  )
  u_ipt_rx_io
  (  
    .cpu_clk              (cpu_clk),
    .cpu_rst              (cpu_rst),

    .rx_lvds_p            (rx_lvds_p),
    .rx_lvds_n            (rx_lvds_n),

    .rx_clk1x000          (rx_clk1x000),
    .rx_clk2x000          (rx_clk2x000),
    .rx_clk2x180          (1'b0),

    .rx_freq              (rx_vid_freq),

    .rx_data              (rx_vid_data_raw),
    .rx_clk_en            (rx_clk1x000_en)
  );

  // RX Video analysis component
  // Performs input descrambling, standard detection and analysis
  ipt_rx_vid_top
  #(
    .G_SIMULATION            (G_RTL_SIM),
    .G_SIM_FREQ              (G_SIM_FREQ),
    .G_FIX_FREQ              (G_FIX_FREQ)
  )
  u_ipt_rx_vid_top
  (
    // video in:
    .vid_clk                 (rx_clk1x000),
    .vid_clk_en              (rx_clk1x000_en),
    .vid_2x_toggle           (vid_2x_toggle),
    .vid_rst                 (cpu_rst),
    .vid_data_in             (rx_vid_data_raw),

    .deser_lock              (1'b1),

    // video out
    .vid_data_out            (rx_vid_data),
    .vid_trs_out             (rx_vid_trs),
    .vid_fvh_out             (rx_vid_fvh),
    .vid_format_out          (rx_vid_format),
    .vid_freq_out            (rx_vid_freq),
    .vid_present_out         (rx_vid_present),

    // i2s audio output from embedded video
    .i2s_sck                 (i_i2s_sck),
    .i2s_ws                  (i_i2s_ws),
    .i2s_sdo                 (i_i2s_sdo),

    // cpu bus / fixed rate clock for std_detect
    .fix_clk                 (cpu_clk),

    // status and control registers:
    .status_rx_vid           (status_rx_vid),
    .status_rx_vid_std       (status_rx_vid_std),
    .status_rx_vid_crc       (status_rx_vid_crc),
    .status_rx_vid_edh1      (status_rx_vid_edh1),
    .status_rx_vid_edh2      (status_rx_vid_edh2),
    .status_rx_vid_edh_ap    (status_rx_vid_edh_ap),
    .status_rx_vid_edh_ff    (status_rx_vid_edh_ff),
    .status_audio_in         (status_audio_in),
    .status_smpte352_in1     (status_smpte352_in1),
    .status_smpte352_in2     (status_smpte352_in2),
    .status_clk_cnt          (status_clk_cnt),
    .control_rx_vid_crc      (control_rx_vid_crc),
    .control_audio_in        (control_audio_in),
    .test                    ()
  );

  assign i2s_sck = i_i2s_sck ;
  assign i2s_ws  = i_i2s_ws ;
  assign i2s_sdo = { i_i2s_sdo,i_i2s_sdo,i_i2s_sdo,i_i2s_sdo,i_i2s_sdo,i_i2s_sdo,i_i2s_sdo,i_i2s_sdo };
  
  // Output h+v sync generator component.
  // Take extracted timing and generate sync signals for the pll
  ipt_sync_gen u_ipt_sync_gen
  (
    .rx_clk                  (rx_clk1x000),
    .rx_fvh                  (rx_vid_fvh),
    .rx_format               (rx_vid_format),

    .hsync                   (ref_hsync),
    .vsync                   (ref_vsync)
  );

  assign rx_data_sync_in = { rx_vid_fvh, rx_vid_data };

  //small fifo to synch between rx and tx clock domains as necessary
  ipt_sync_fifo
  #(
    .G_FIFO_WIDTH            (23)
  )
  u_ipt_sync_fifo
  (
    .rst                     (cpu_rst),

    .clk_in                  (rx_clk1x000),
    .clk_in_en               (rx_clk1x000_en),
    .data_in                 (rx_data_sync_in),

    .clk_out                 (tx_clk1x000),
    .clk_out_en              (tx_clk1x000_en),
    .data_out                (rx_data_sync_out)
  );

  assign rx_data_sync = rx_data_sync_out[19:0];
  assign rx_fvh_sync  = rx_data_sync_out[22:20];

  // Datapath component.
  // Instantiates test pattern generator and ancillary data insertion modules.
  ipt_datapath u_ipt_datapath
  (
    .vid_rx_clk              (tx_clk1x000),
    .vid_rx_data             (rx_data_sync),

    .vid_clk                 (tx_clk1x000),
    .vid_clk_en              (tx_clk1x000_en),
    .vid_rst                 (cpu_rst),
    .fix_clk                 (cpu_clk),

    .timing_format           (timing_format),
    .timing_fvh              (timing_fvh),
    .timing_line             (timing_line),
    .timing_freq             (timing_freq),
    .timing_trs              (timing_trs),
    .ntsc_line20             (ntsc_line20),

    .vid_data_out            (tx_vid_data),

    .atrig                   (atrig),
    .vctrl                   (vctrl),
    .vswitch                 (vswitch),
    .smpte352_tim            (smpte352_tim),
    .edh_ap_tim              (edh_ap_tim),
    .edh_ff_tim              (edh_ff_tim),
    .edh_in_tim              (edh_in_tim),
    .afncnt                  (afncnt),
    .audfrm                  (audfrm),
    .pat_tim                 (pat_tim),

    .i2s_sck                 (1'b0),
    .i2s_ws                  (1'b0),
    .i2s_sdi                 (1'b0),

    .control_dp                 (control_dp),
    .control_dp_format          (control_dp_format),
    .control_dp_freq            (control_dp_freq),
    .control_audio_out          (control_audio_out),
    .control_audio_out_incr1    (control_audio_out_incr1),
    .control_audio_out_incr2    (control_audio_out_incr2),
    .control_audio_out_csb1     (control_audio_out_csb1),
    .control_audio_out_csb2     (control_audio_out_csb2),
    .control_pattern            (control_pattern),
    .control_smpte352_out       (control_smpte352_out),
    .control_pattern_update_1   (control_pattern_update_1),
    .control_pattern_update_2   (control_pattern_update_2),
    .control_pattern_update_addr(control_pattern_update_addr),
    .status_datapath            (status_datapath),

    .test                       ()
  );

  assign sdfreq = ( rx_vid_freq == 3'b000 ) ? 1'b1 : 1'b0 ;

  // Clock generation and control component.
  // Generate DDR and Video rate clocks and control switching between them.
  ipt_clock_top
  #(
    .G_RTL_SIM              (G_RTL_SIM),
    .G_INCLUDE_AUDIO_HW     ("FALSE")
  )
  u_ipt_clock_top
  (
    .fix_clk                (cpu_clk),
    .fix_rst                (cpu_rst),

    .rx_lvds_clk_p          (rx_lvds_clk_p),
    .rx_lvds_clk_n          (rx_lvds_clk_n),
    .rx_lvds_clk            (),

    .rx_clk1x000            (rx_clk1x000),
    .rx_clk2x000            (rx_clk2x000),
    .rx_clk2x180            (),

    .deser_ic_lock          (deser_ic_lock),
    .ser_ic_lock            (ser_ic_lock),

    .sdfreq                 (sdfreq),

    .i2s_bit_clk            (i_i2s_sck),
    .i2s_bit_en             (),
    .i2s_ws_clk             (i_i2s_ws),

    .pll_clk_p              (pll_clk_p),
    .pll_clk_n              (pll_clk_n),
    .pll_clk_out            (pll_clk_out),

    .clk_24M576_p           (clk_24m576_p),
    .clk_24M576_n           (clk_24m576_n),
    .clk_24M576_out         (clk_24m576),

    .aud_clk                (),

    .se_clk                 (se_clk),

    .tx_clk1x000            (tx_clk1x000),
    .tx_clk2x000            (tx_clk2x000),
    .tx_clk2x180            (),
    .tx_clk1x000_en         (tx_clk1x000_en),

    .tx_lvds_clk_p          (tx_lvds_clk_p),
    .tx_lvds_clk_n          (tx_lvds_clk_n),

    .freqselect             (timing_freq),

    .status_clk             (status_clk),
    .control_clk            (control_clk)
  );

  assign clk_24m576_out = clk_24m576;

  assign sdi_ck_sel0 = (timing_freq == 3'b000) ? 1'b0 : 1'b1;
  assign sdi_ck_sel1 = (timing_freq == 3'b000) ? 1'b0 : 1'b1;
  assign sdi_ck_en1 = 1'b1;

  // Video timing and genlock component
  // Generate all necessary video timing signals, and interface with genlock.
  ipt_timing_top
  #(
    .G_FIX_FREQ              (G_FIX_FREQ)
  )
  u_ipt_timing_top
  (
    .fix_clk                 (cpu_clk),
    .fix_rst                 (cpu_rst),

    .vid_clk                 (tx_clk1x000),
    .vid_clk_en              (tx_clk1x000_en),
    .vid_rst                 (cpu_rst),

    .rx_fvh                  (rx_fvh_sync),
    .rx_present              (rx_vid_present),
    .rx_format               (rx_vid_format),
    .rx_freq                 (rx_vid_freq),

    .dp_format               (control_dp_format[3:0]),
    .dp_freq                 (control_dp_freq[2:0]),

    //from lmh1982
    .tof_p                   (tof_p),
    .tof_n                   (tof_n),
    .genlock_no_lock         (genlock_no_lock),
    .genlock_no_ref          (genlock_no_ref),

    .freerun                 (freerun),

    //from lmh1981
    .hsync_p                 (hsync_p),
    .hsync_n                 (hsync_n),

    .vsync_p                 (vsync_p),
    .vsync_n                 (vsync_n),

    .oddeven_p               (oddeven_p),
    .oddeven_n               (oddeven_n),

    .vformat_p               (vformat_p),
    .vformat_n               (vformat_n),

    .timing_fvh              (timing_fvh),
    .timing_line             (timing_line),
    .timing_format           (timing_format),
    .timing_freq             (timing_freq),
    .timing_trs              (timing_trs),
    .ntsc_line20             (ntsc_line20),

    .status_timing           (status_timing),
    .control_genlock         (control_genlock),
    .status_genlock          (status_genlock),
    .status_vformat_1        (status_vformat_1),
    .status_vformat_2        (status_vformat_2),

    .atrig                   (atrig),
    .vctrl                   (vctrl),
    .vswitch                 (vswitch),
    .smpte352_tim            (smpte352_tim),
    .edh_ap_tim              (edh_ap_tim),
    .edh_ff_tim              (edh_ff_tim),
    .edh_in_tim              (edh_in_tim),
    .afncnt                  (afncnt),
    .audfrm                  (audfrm),
    .pat_tim                 (pat_tim)
  );

  // Output video scrambler component.
  // Perform SMPTE polynomial scrambling for output video
  ipt_scrambler u_ipt_scrambler
  (
    .vid_rst                 (cpu_rst),
    .vid_clk                 (tx_clk1x000),
    .vid_clk_en              (tx_clk1x000_en),
    .i                       (tx_vid_data),
    .o                       (tx_vid_data_raw)
  );

  // Transmit IO component
  // Perform 20 bit to 5 bit (4:1) multiplex and DDR output.
  ipt_tx_io
  #(
    .G_RTL_SIM               (G_RTL_SIM)
  )
  u_ipt_tx_io
  (
    .cpu_clk                 (cpu_clk),
    .cpu_rst                 (cpu_rst),

    .tx_clk1x000             (tx_clk1x000),
    .tx_clk2x000             (tx_clk2x000),
    .tx_clk2x180             (1'b0),

    .sdclken                 (tx_clk1x000_en),
    .freqselect              (timing_freq),

    .tx_data                 (tx_vid_data_raw),

    .tx_lvds_p               (tx_lvds_p),
    .tx_lvds_n               (tx_lvds_n),

    .test                    (test_sig)
  );

  // Video firmware register interface component.
  // Provide access to control and status registers for system microcontroller.
  ipt_reg
  #(
    .G_ID_STRING             (16'H1234)
  )
  u_ipt_reg
  (
    .i_rst                   (cpu_rst),
    .i_clk                   (cpu_clk),
    .i_addr                  (i_addr),
    .i_wdata                 (i_wdata),
    .i_rnw                   (i_rnw),
    .o_rdata                 (o_rdata),

    //status and control bus connections
    //status ports
    .status_rx_vid                (status_rx_vid),
    .status_rx_vid_std            (status_rx_vid_std),
    .status_rx_vid_crc            (status_rx_vid_crc),
    .status_rx_vid_edh1           (status_rx_vid_edh1),
    .status_rx_vid_edh2           (status_rx_vid_edh2),
    .status_rx_vid_edh_ap         (status_rx_vid_edh_ap),
    .status_rx_vid_edh_ff         (status_rx_vid_edh_ff),
    .status_audio_in              (status_audio_in),
    .status_smpte352_in1          (status_smpte352_in1),
    .status_smpte352_in2          (status_smpte352_in2),
    .status_audio_out             (status_audio_out),
    .status_clk                   (status_clk),
    .status_clk_cnt               (status_clk_cnt),
    .status_rst                   (status_rst),
    .status_genlock               (status_genlock),
    .status_vformat_1             (status_vformat_1),
    .status_vformat_2             (status_vformat_2),
    .status_genformat             (status_genformat),
    .status_timing                (status_timing),

    //control ports
    .control_rx_io                (control_rx_io),
    .control_reset                (control_reset) ,
    .control_rx_vid_crc           (control_rx_vid_crc),
    .control_dp                   (control_dp),
    .control_dp_format            (control_dp_format),
    .control_dp_freq              (control_dp_freq),
    .control_clk                  (control_clk),
    .control_audio_in             (control_audio_in),
    .control_audio_in_csr         (),
    .control_audio_out            (control_audio_out),
    .control_audio_out_incr1      (control_audio_out_incr1),
    .control_audio_out_incr2      (control_audio_out_incr2),
    .control_audio_out_csb1       (control_audio_out_csb1),
    .control_audio_out_csb2       (control_audio_out_csb2),
    .control_pattern              (control_pattern),
    .control_smpte352_out         (control_smpte352_out),
    .control_pattern_update_1     (control_pattern_update_1),
    .control_pattern_update_2     (control_pattern_update_2),
    .control_pattern_update_addr  (control_pattern_update_addr),
    .control_genlock              (control_genlock)
  );

  assign testclk[0] = tof_p ;
  assign testclk[1] = test_sig ;
  assign testclk[2] = rx_clk1x000_en ;
  assign testclk[3] = tx_clk1x000_en ;
  
  always @ (posedge rx_clk2x000)
  begin
    vid_2x_toggle <= ~vid_2x_toggle;
  end


endmodule
