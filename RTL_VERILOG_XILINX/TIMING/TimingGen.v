//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: TimingGen.vhd,v $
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
// $Revision: 1.2 $ $Date: 2008/11/28 18:32:40 $
//
// Description:
// TimingGen contains a lookup table of the various supported video formats and
// relevant timing data.  It outputs signals to control the SMPTE352, Audio,EDH
// etc. inserters.  It can be configured to free-run or to lock to an input
// video source.
//
// ------------------------------------------------------------------------------
// $Id: TimingGen.vhd,v 1.2 2008/11/28 18:32:40 justin.sibley Exp $
// $Name: $
// $Log: TimingGen.vhd,v $
// Revision 1.2  2008/11/28 18:32:40  justin.sibley
// Updated documentation
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.7  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
// Revision 1.6  2008/09/12 16:15:46  justin.sibley
// *** empty log message ***
//
// Revision 1.5  2008/09/02 09:09:47  justin.sibley
// Fix EDH Check
//
// Revision 1.4  2008/08/21 20:10:55  justin.sibley
// Fixed EDH
//
// Revision 1.3  2008/08/19 20:43:37  justin.sibley
// Fixed a few bugs
// Removed debug from switches IF
//
// Revision 1.2  2008/08/18 19:32:03  justin.sibley
// Fixed EDH Insertion
// Fixed some 3G Bugs
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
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
// Revision 1.3  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-----------------------------------------------------------------------------
module TimingGen
(
  input wire rstN,                    // System reset
  input wire vclk,                    // Video clock
  input wire vclken,                  // Clock enable for standard-def
  input wire [3:0] format,            // Format number
  input wire present,                 // Input signal detected
  input wire [2:0] itrs,              // Input SDI timing signals
  input wire trs_insert,              // Enables synchronisation with incoming video for trs isnert, otherwise free run
  input wire tof_sync,                // Sync to TOF pulse on FVH(1)
  output reg atrig,                   // Trigger to start audio embed on video
  output reg vctrl,                   // Line select for audio control packet
  output reg vswitch,                 // Video switching line
  output reg smpte352_tim,            // SMPTE 352 packet insertion start
  output reg edh_ap_tim,              // EDH active picture enable
  output reg edh_ff_tim,              // EDH full-field enable
  output reg edh_in_tim,              // EDH packet insert timing
  input  wire [7:0] afncnt,           // Audio frame number maximum count
  output wire [7:0] audfrm,           // Audio frame number
  output reg [2:0] ofvh,              // Output SDI timing signals
  output reg otrs,                    // Flag start of trs
  output reg [10:0] line,             // Video output line number
  output reg pat_tim,                 // Trigger start of pattern generation
  output reg ntsc_line20,             // Active on line 20 of NTSC only
  output wire [15:0] status_timing    // Timing status output
);

  `include "..\ipt_include.v"

  //local parameters
  parameter C_TRS_H_S = {1'b0 , 12'h000};

  reg vtrs;
  reg freset;
  reg [7:0] iaudfrm;

  reg [12:0] hcnt;
  wire [12:0] hcnt_nxt;
  reg [11:0] vdel;
  reg [11:0] vcnt;
  wire [11:0] vcnt_nxt;

  wire [12:0] hcnt_max;
  wire [12:0] hcnt_load;
  wire [11:0] vcnt_max;
  wire [11:0] vcnt_load;
  wire [12:0] trs_h_s;
  wire [12:0] trs_h_e;
  wire [11:0] trs_v0_s;
  wire [11:0] trs_v0_e;
  wire [11:0] trs_v1_s;
  wire [11:0] trs_v1_e;
  wire [11:0] trs_f0_s;
  wire [11:0] trs_f1_s;
  wire [12:0] audio_h;
  wire [11:0] audio_v0;
  wire [11:0] audio_v1;
  wire [11:0] switch_v0;
  wire [11:0] switch_v1;
  wire [12:0] smpte_h;
  wire [11:0] smpte_v0;
  wire [11:0] smpte_v1;
  wire [12:0] patstart;
  
  reg [11:0] edh_h0;
  reg [11:0] edh_h1;
  reg [11:0] edh_h2;
  reg [11:0] edh_h3;
  reg [11:0] edh_h4;
  reg [11:0] edh_v0;
  reg [11:0] edh_v1;
  reg [11:0] edh_v2;
  reg [11:0] edh_v3;
  reg [11:0] edh_v4;
  reg [11:0] edh_v5;
  reg [11:0] edh_v6;
  reg [11:0] edh_v7;
  reg [11:0] edh_v8;
  reg [11:0] edh_v9;

  reg [12:0] m_hcnt_max;
  reg [12:0] m_hcnt_load;
  reg [11:0] m_vcnt_max;
  reg [11:0] m_vcnt_load;
  reg [12:0] m_trs_h_s;
  reg [12:0] m_trs_h_e;
  reg [11:0] m_trs_v0_s;
  reg [11:0] m_trs_v0_e;
  reg [11:0] m_trs_v1_s;
  reg [11:0] m_trs_v1_e;
  reg [11:0] m_trs_f0_s;
  reg [11:0] m_trs_f1_s;
  reg [12:0] m_audio_h;
  reg [11:0] m_audio_v0;
  reg [11:0] m_audio_v1;
  reg [11:0] m_switch_v0;
  reg [11:0] m_switch_v1;
  reg [12:0] m_smpte_h;
  reg [11:0] m_smpte_v0;
  reg [11:0] m_smpte_v1;
  reg [12:0] m_patstart;

  reg [5:0] trs_flags;
  reg hsmpte;
  reg vsmpte;
  reg hedh;
  reg vedh;
  reg ap_v;

  reg [7:0] freset_cnt;
  reg [12:0] hcnt_pre;
  reg hcnt_rst;


  // Look-up table of format timings
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      case (format)
        `I576_50 :
        begin            // 576i50
          m_hcnt_max  <= {1'b0, 12'h35F };
          m_hcnt_load <= {1'b0, 12'h2D3 };
          m_vcnt_max  <= 12'h270 ;
          m_vcnt_load <= 12'h136 ;
          m_trs_h_s   <= {1'b0, 12'h35C };
          m_trs_h_e   <= {1'b0, 12'h2CE };
          m_trs_v0_s  <= 12'h015 ;
          m_trs_v0_e  <= 12'h135 ;
          m_trs_v1_s  <= 12'h14E ;
          m_trs_v1_e  <= 12'h26E ;
          m_trs_f0_s  <= 12'h270 ;
          m_trs_f1_s  <= 12'h137 ;
          m_audio_h   <= {1'b0, 12'h2CF };
          m_audio_v0  <= 12'hFFF ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h006 ;
          m_switch_v1 <= 12'h13F ;
          m_smpte_h   <= {1'b0, 12'h2D1 };
          m_smpte_v0  <= 12'h008 ;
          m_smpte_v1  <= 12'h141 ;
          m_patstart  <= {1'b0, 12'h358 };
        end
        `I486_60 :
        begin            // 486i60
          m_hcnt_max  <= {1'b0, 12'h359 };
          m_hcnt_load <= {1'b0, 12'h2D4 };
          m_vcnt_max  <= 12'h20C ;
          m_vcnt_load <= 12'h107 ;
          m_trs_h_s   <= {1'b0, 12'h357 };
          m_trs_h_e   <= {1'b0, 12'h2CF };
          m_trs_v0_s  <= 12'h012 ;
          m_trs_v0_e  <= 12'h106 ;
          m_trs_v1_s  <= 12'h119 ;
          m_trs_v1_e  <= 12'h20C ;
          m_trs_f0_s  <= 12'h002 ;
          m_trs_f1_s  <= 12'h108 ;
          m_audio_h   <= {1'b0, 12'h2D0 };
          m_audio_v0  <= 12'hFFF ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h00A ;
          m_switch_v1 <= 12'h111 ;
          m_smpte_h   <= {1'b0, 12'h2D2 };
          m_smpte_v0  <= 12'h00C ;
          m_smpte_v1  <= 12'h113 ;
          m_patstart  <= {1'b0, 12'h353 };
        end
        `P720_24 :
        begin
          m_hcnt_max  <= {1'b1, 12'h01C };
          m_hcnt_load <= {1'b0, 12'h503 };
          m_vcnt_max  <= 12'h2ED ;
          m_vcnt_load <= 12'h2E9 ;
          m_trs_h_s   <= {1'b1, 12'h019 };
          m_trs_h_e   <= {1'b0, 12'h500 };
          m_trs_v0_s  <= 12'h018 ;
          m_trs_v0_e  <= 12'h2E8 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'hFFF ;
          m_trs_f0_s  <= 12'h000 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h507 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h509 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b1, 12'h017 };
        end
        `P720_25 :
        begin
          m_hcnt_max  <= {1'b0, 12'hF77 };
          m_hcnt_load <= {1'b0, 12'h503 };
          m_vcnt_max  <= 12'h2ED ;
          m_vcnt_load <= 12'h2E9 ;
          m_trs_h_s   <= {1'b0, 12'hF74 };
          m_trs_h_e   <= {1'b0, 12'h500 };
          m_trs_v0_s  <= 12'h018 ;
          m_trs_v0_e  <= 12'h2E8 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'hFFF ;
          m_trs_f0_s  <= 12'h000 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h507 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h509 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'hF72 };
        end
        `P720_30 :
        begin
          m_hcnt_max  <= {1'b0, 12'hCE3 };
          m_hcnt_load <= {1'b0, 12'h503 };
          m_vcnt_max  <= 12'h2ED ;
          m_vcnt_load <= 12'h2E9 ;
          m_trs_h_s   <= {1'b0, 12'hCE0 };
          m_trs_h_e   <= {1'b0, 12'h500 };
          m_trs_v0_s  <= 12'h018 ;
          m_trs_v0_e  <= 12'h2E8 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'hFFF ;
          m_trs_f0_s  <= 12'h000 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h507 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h509 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'hCDE };
        end
        `P720_50 :
        begin            // 720p50
          m_hcnt_max  <= {1'b0, 12'h7BB };
          m_hcnt_load <= {1'b0, 12'h503 };
          m_vcnt_max  <= 12'h2ED ;
          m_vcnt_load <= 12'h2E9 ;
          m_trs_h_s   <= {1'b0, 12'h7B8 };
          m_trs_h_e   <= {1'b0, 12'h500 };
          m_trs_v0_s  <= 12'h018 ;
          m_trs_v0_e  <= 12'h2E8 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'hFFF ;
          m_trs_f0_s  <= 12'h000 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h507 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h509 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'h7B6 };
        end
        `P720_60 :
        begin            // 720p60
          m_hcnt_max  <= {1'b0, 12'h671 };
          m_hcnt_load <= {1'b0, 12'h503 };
          m_vcnt_max  <= 12'h2ED ;
          m_vcnt_load <= 12'h2E9 ;
          m_trs_h_s   <= {1'b0, 12'h66E };
          m_trs_h_e   <= {1'b0, 12'h500 };
          m_trs_v0_s  <= 12'h018 ;
          m_trs_v0_e  <= 12'h2E8 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'hFFF ;
          m_trs_f0_s  <= 12'h000 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h507 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h509 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'h66C };
        end
        `S1080_24 :
        begin            // 1080sf24
          m_hcnt_max  <= {1'b0, 12'hABD };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h230 ;
          m_trs_h_s   <= {1'b0, 12'hAB9 };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h013 ;
          m_trs_v0_e  <= 12'h22F ;
          m_trs_v1_s  <= 12'h246 ;
          m_trs_v1_e  <= 12'h462 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'h232 ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'h23A ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'h239 ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'h23B ;
          m_patstart  <= {1'b0, 12'hAB7 };
        end
        `I1080_50 :
        begin            // 1080i50
          m_hcnt_max  <= {1'b0, 12'hA4F };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h230 ;
          m_trs_h_s   <= {1'b0, 12'hA4B };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h013 ;
          m_trs_v0_e  <= 12'h22F ;
          m_trs_v1_s  <= 12'h246 ;
          m_trs_v1_e  <= 12'h462 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'h232 ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'h23A ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'h239 ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'h23B ;
          m_patstart  <= {1'b0, 12'hA49 };
        end
        `I1080_60 :
        begin            // 1080i60
          m_hcnt_max  <= {1'b0, 12'h897 };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h230 ;
          m_trs_h_s   <= {1'b0, 12'h893 };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h013 ;
          m_trs_v0_e  <= 12'h22F ;
          m_trs_v1_s  <= 12'h246 ;
          m_trs_v1_e  <= 12'h462 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'h232 ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'h23A ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'h239 ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'h23B ;
          m_patstart  <= {1'b0, 12'h891 };
        end
        `P1080_24 :
        begin            // 1080p24
          m_hcnt_max  <= {1'b0, 12'hABD };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h461 ;
          m_trs_h_s   <= {1'b0, 12'hAB9 };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h028 ;
          m_trs_v0_e  <= 12'h460 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'h000 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'hAB7 };
        end
        `P1080_25 :
        begin            // 1080p25
          m_hcnt_max  <= {1'b0, 12'hA4F };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h461 ;
          m_trs_h_s   <= {1'b0, 12'hA4B };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h028 ;
          m_trs_v0_e  <= 12'h460 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'h000 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'hA49 };
        end
        `P1080_30 :
        begin            // 1080p30
          m_hcnt_max  <= {1'b0, 12'h897 };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h461 ;
          m_trs_h_s   <= {1'b0, 12'h893 };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h028 ;
          m_trs_v0_e  <= 12'h460 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'h000 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'h891 };
        end
        `P1080_50 :
        begin            // 1080p50
          m_hcnt_max  <= {1'b0, 12'hA4F };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h461 ;
          m_trs_h_s   <= {1'b0, 12'hA4B };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h028 ;
          m_trs_v0_e  <= 12'h460 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'h000 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'hA49 };
        end
        `P1080_60 :
        begin            // 1080p60
          m_hcnt_max  <= {1'b0, 12'h897 };
          m_hcnt_load <= {1'b0, 12'h782 };
          m_vcnt_max  <= 12'h464 ;
          m_vcnt_load <= 12'h461 ;
          m_trs_h_s   <= {1'b0, 12'h893 };
          m_trs_h_e   <= {1'b0, 12'h77F };
          m_trs_v0_s  <= 12'h028 ;
          m_trs_v0_e  <= 12'h460 ;
          m_trs_v1_s  <= 12'hFFF ;
          m_trs_v1_e  <= 12'h000 ;
          m_trs_f0_s  <= 12'h464 ;
          m_trs_f1_s  <= 12'hFFF ;
          m_audio_h   <= {1'b0, 12'h786 };
          m_audio_v0  <= 12'h008 ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h007 ;
          m_switch_v1 <= 12'hFFF ;
          m_smpte_h   <= {1'b0, 12'h788 };
          m_smpte_v0  <= 12'h009 ;
          m_smpte_v1  <= 12'hFFF ;
          m_patstart  <= {1'b0, 12'h891 };
        end
        default :
        begin            // Default is 576i50
          m_hcnt_max  <= {1'b0, 12'h35F };
          m_hcnt_load <= {1'b0, 12'h2D3 };
          m_vcnt_max  <= 12'h270 ;
          m_vcnt_load <= 12'h136 ;
          m_trs_h_s   <= {1'b0, 12'h35C };
          m_trs_h_e   <= {1'b0, 12'h2CE };
          m_trs_v0_s  <= 12'h015 ;
          m_trs_v0_e  <= 12'h135 ;
          m_trs_v1_s  <= 12'h14E ;
          m_trs_v1_e  <= 12'h26E ;
          m_trs_f0_s  <= 12'h270 ;
          m_trs_f1_s  <= 12'h137 ;
          m_audio_h   <= {1'b0, 12'h2CF };
          m_audio_v0  <= 12'hFFF ;
          m_audio_v1  <= 12'hFFF ;
          m_switch_v0 <= 12'h006 ;
          m_switch_v1 <= 12'h13F ;
          m_smpte_h   <= {1'b0, 12'h2D1 };
          m_smpte_v0  <= 12'h008 ;
          m_smpte_v1  <= 12'h141 ;
          m_patstart  <= {1'b0, 12'h358 };
        end
      endcase

      // Look-up table of EDH timings (SD only)
      if ( format == `I486_60 )
      begin
        edh_h0 <= 12'h34D ;    // ANC packet insert H start
        edh_h1 <= 12'h003 ;    // AP CRC H start
        edh_h2 <= 12'h2D3 ;    // AP CRC H end
        edh_h3 <= 12'h2D5 ;    // FF CRC H start
        edh_h4 <= 12'h2D3 ;    // FF CRC H end
        edh_v0 <= 12'h008 ;    // ANC packet insert field 1
        edh_v1 <= 12'h10F ;    // ANC packet insert field 2
        edh_v2 <= 12'h015 ;    // AP CRC start field 1
        edh_v4 <= 12'h107 ;    // AP CRC end field 1
        edh_v3 <= 12'h11C ;    // AP CRC start field 2
        edh_v5 <= 12'h001 ;    // AP CRC end field 2
        edh_v6 <= 12'h00B ;    // FF CRC V start field 1
        edh_v7 <= 12'h112 ;    // FF CRC V start field 2
        edh_v8 <= 12'h008 ;    // FF CRC V end field 1
        edh_v9 <= 12'h10F ;    // FF CRC V end field 2
      end
      else
      begin
        edh_h0 <= 12'h352 ;    // ANC packet insert H start
        edh_h1 <= 12'h002 ;    // AP CRC H start
        edh_h2 <= 12'h2D2 ;    // AP CRC H end
        edh_h3 <= 12'h2D4 ;    // FF CRC H start
        edh_h4 <= 12'h2D2 ;    // FF CRC H end
        edh_v0 <= 12'h004 ;    // ANC packet insert field 1
        edh_v1 <= 12'h13D ;    // ANC packet insert field 2
        edh_v2 <= 12'h018 ;    // AP CRC start field 1
        edh_v3 <= 12'h150 ;    // AP CRC start field 2
        edh_v4 <= 12'h137 ;    // AP CRC end field 1
        edh_v5 <= 12'h26F ;    // AP CRC end field 2
        edh_v6 <= 12'h007 ;    // FF CRC V start field 1
        edh_v7 <= 12'h140 ;    // FF CRC V start field 2
        edh_v8 <= 12'h004 ;    // FF CRC V end field 1
        edh_v9 <= 12'h13D ;    // FF CRC V end field 2
      end
    end
  end

  assign hcnt_max  = m_hcnt_max;
  assign hcnt_load = m_hcnt_load;
  assign vcnt_max  = m_vcnt_max;
  assign vcnt_load = m_vcnt_load;
  assign trs_h_s   = m_trs_h_s;
  assign trs_h_e   = m_trs_h_e;
  assign trs_v0_s  = m_trs_v0_s;
  assign trs_v0_e  = m_trs_v0_e;
  assign trs_v1_s  = m_trs_v1_s;
  assign trs_v1_e  = m_trs_v1_e;
  assign trs_f0_s  = m_trs_f0_s;
  assign trs_f1_s  = m_trs_f1_s;
  assign audio_h   = m_audio_h;
  assign audio_v0  = m_audio_v0;
  assign audio_v1  = m_audio_v1;
  assign switch_v0 = m_switch_v0;
  assign switch_v1 = m_switch_v1;
  assign smpte_h   = m_smpte_h;
  assign smpte_v0  = m_smpte_v0;
  assign smpte_v1  = m_smpte_v1;
  assign patstart  = m_patstart;  

  // Generate master frame reset from input TRS: Rising edge of TRS-V when TRS-F is low
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      vtrs <= itrs[1] ;
      if ( ( present && itrs == 3'b011 && ~vtrs && trs_insert ) || ( tof_sync && itrs[1] ) )
        freset <= 1'b1 ;
      else
        freset <= 1'b0 ;
    end
  end


  // Video H, V counter
  assign hcnt_nxt = hcnt + 1 ;
  assign vcnt_nxt = ( vcnt != vcnt_max ) ? vcnt + 1 : 0 ;

  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      hcnt <= 0 ;
      vcnt <= 0 ;
      vdel <= 0 ;
    end
    else if ( vclken )
    begin
      if ( freset )
      begin
        vcnt <= vcnt_load ;
        hcnt <= hcnt_load ;
      end
      else if ( hcnt == hcnt_max )
      begin
        vcnt <= vcnt_nxt ;
        vdel <= vcnt ;
        hcnt <= 0 ;
      end
      else
        hcnt <= hcnt_nxt;

      if ( hcnt == hcnt_max )
      begin
        hcnt_rst <= 1'b1 ;
        hcnt_pre <= 0 ;
      end
      else
      begin
        hcnt_rst <= 1'b0 ;
        hcnt_pre <= hcnt_nxt ;
      end
    end
  end


  //Keep a count of the number of times freset has 'jumped' the timing
  always @(posedge vclk or negedge rstN)  begin
    if ( ~rstN )
      freset_cnt <= 0 ;
    else if ( vclken )
    begin
      if ( freset )             //If the freset pulse has been triggered
      begin
        if ( ( hcnt_pre != hcnt ) || ( vcnt_load != vcnt ) )
          freset_cnt <= freset_cnt + 1 ;
      end
    end
  end

  assign status_timing = { present, 3'b000, trs_insert, 3'b000, freset_cnt } ;

  // Video timing pulses
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      ofvh      <= 3'b010 ;
      trs_flags <= 0 ;
      line      <= 0 ;
    end
    else if ( vclken )
    begin
        // Precalculate these values:
      if ( vdel == trs_v0_e )
        trs_flags[0] <= 1'b1 ;
      else
        trs_flags[0] <= 1'b0;

      if ( vdel == trs_v1_e )
        trs_flags[1] <= 1'b1;
      else
        trs_flags[1] <= 1'b0;

      if ( vdel == trs_v0_s )
        trs_flags[2] <= 1'b1 ;
      else
        trs_flags[2] <= 1'b0;

      if ( vdel == trs_v1_s )
        trs_flags[3] <= 1'b1 ;
      else
        trs_flags[3] <= 1'b0;

      if ( vdel == trs_f1_s )
        trs_flags[4] <= 1'b1 ;
      else
        trs_flags[4] <= 1'b0;

      if ( vdel == trs_f0_s )
        trs_flags[5] <= 1'b1 ;
      else
        trs_flags[5] <= 1'b0;

      //And capture them when required.
      if ( hcnt == trs_h_e )
      begin
        if ( trs_flags[0] || trs_flags[1] )
          ofvh[1] <= 1'b1;
        else if ( trs_flags[2] || trs_flags[3] )
          ofvh[1] <= 1'b0;

        if ( trs_flags[4] )
          ofvh[2] <= 1'b1;
        else if ( trs_flags[5] )
          ofvh[2] <= 1'b0;

        if ( format == `I486_60 )
          ntsc_line20 <= trs_flags[2] ;
        else
          ntsc_line20 <= 1'b0 ;
      end

      if ( hcnt == trs_h_e )
        ofvh[0] <= 1'b1 ;
      else if ( hcnt == hcnt_max )
        ofvh[0] <= 1'b0 ;

      line <= vcnt[10:0] + 1'b1 ;

      if ( ( hcnt == trs_h_s ) || ( hcnt == trs_h_e ) )
        otrs <= 1'b1;
      else
        otrs <= 1'b0;

    end
  end


  // Audio timing signals
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      atrig   <= 1'b0 ;
      vctrl   <= 1'b0 ;
      vswitch <= 1'b0 ;
      iaudfrm <= 8'h00 ;
    end
    else if ( vclken )
    begin
      if ( hcnt == audio_h )
        atrig <= 1'b1 ;
      else
        atrig <= 1'b0 ;

      if ( vcnt == audio_v0 || vcnt == audio_v1 )
        vctrl <= 1'b1 ;
      else
        vctrl <= 1'b0 ;

      if ( vcnt == switch_v0 || vcnt == switch_v1 )
        vswitch <= 1'b1 ;
      else
        vswitch <= 1'b0 ;

      if ( hcnt == audio_h && vcnt == audio_v0 )
      begin
        if ( afncnt == 8'h00 )
          iaudfrm <= 8'h00 ;
        else if ( iaudfrm == afncnt )
          iaudfrm <= 8'h01 ;
        else
          iaudfrm <= iaudfrm + 1'b1 ;
      end
    end
  end

  assign audfrm = iaudfrm ;


  // SMPTE 352 Insertion timing
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      if ( hcnt == smpte_h )
        hsmpte <= 1'b1 ;
      else
        hsmpte <= 1'b0 ;

      if ( vcnt == smpte_v0 || vcnt == smpte_v1 )
        vsmpte <= 1'b1 ;
      else
        vsmpte <= 1'b0 ;

      smpte352_tim <= hsmpte & vsmpte ;
    end
  end


  // EDH packet insertion timing
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      if ( hcnt == edh_h0 )
        hedh <= 1'b1 ;
      else
        hedh <= 1'b0 ;

      if ( vcnt == edh_v0 || vcnt == edh_v1 )
        vedh <= 1'b1 ;
      else
        vedh <= 1'b0 ;

      edh_in_tim <= hedh & vedh ;
    end
  end


  // EDH CRC calculation timing
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      ap_v       <= 1'b0 ;
      edh_ap_tim <= 1'b0 ;
      edh_ff_tim <= 1'b0 ;
    end
    else if ( vclken )
    begin
      if ( vcnt == edh_v2 || vcnt == edh_v3 )
        ap_v <= 1'b1 ;
      else if ( vcnt == edh_v4 || vcnt == edh_v5 )
        ap_v <= 1'b0 ;

      if ( hcnt == edh_h1 )
        edh_ap_tim <= ap_v ;
      else if ( hcnt == edh_h2 )
        edh_ap_tim <= 1'b0 ;

      if ( hcnt == edh_h3 && ( vcnt == edh_v6 || vcnt == edh_v7 ) )
        edh_ff_tim <= 1'b1 ;
      else if ( hcnt == edh_h4 && ( vcnt == edh_v8 || vcnt == edh_v9 ) )
        edh_ff_tim <= 1'b0 ;
    end
  end

  // TEST PATTERN GENERATION START FLAG
  always @(posedge vclk)
  begin
    if ( vclken )
    begin
      if ( hcnt_pre == patstart )
        pat_tim <= 1'b1;
      else
        pat_tim <= 1'b0;
    end
  end

//All done
endmodule
