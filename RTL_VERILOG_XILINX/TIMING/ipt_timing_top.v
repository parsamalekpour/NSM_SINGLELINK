//---------------------------------------------------------------------------------------------------------------
//
// Filename: $RCSfile: ipt_timing_top.vhd,v $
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
// Synchronise video data and timing across rx and tx clock domains.
// ------------------------------------------------------------------------------
// $Id: ipt_timing_top.vhd,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_timing_top.vhd,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.3  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
// Revision 1.2  2008/09/12 16:15:46  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
// Initial Checkin post divide
//
// Revision 1.4  2008/08/07 19:27:16  justin.sibley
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
module ipt_timing_top
(
  input wire fix_clk,                   // Fixed rate CPU clock               
  input wire fix_rst,                   // System reset                       
                                 
  input wire vid_clk,                   // Video clock                        
  input wire vid_clk_en,                // Video clock enable                 
  input wire vid_rst,                   // Video Reset                        
                                
  input wire [2:0] rx_fvh,              // Input video timing                 
  input wire rx_present,                // Input video detected               
  input wire [3:0] rx_format,           // Input video format                 
  input wire [2:0] rx_freq,             // Input video frequency              
                              
  input wire [3:0] dp_format,           // Output video format                
  input wire [2:0] dp_freq,             // Output video frequency             
                                  
  //From LMH1982                               
  input wire tof_p,                     // Top of Frame LVDS P                
  input wire tof_n,                     // Top of Frame LVDS N                
  input wire genlock_no_lock,           // NO_LOCK from LMH1982               
  input wire genlock_no_ref,            // NO_REF from LMH1982                
                                
  output reg freerun,                   // LMH1982 Freerun (unused)           
                                
  //From LMH1981                                 
  input wire hsync_p,                   // HSync LVDS P from LMH1981          
  input wire hsync_n,                   // HSync LVDS N from LMH1981          
                               
  input wire vsync_p,                   // VSync LVDS P from LMH1981          
  input wire vsync_n,                   // VSync LVDS N from LMH1981          
                                    
  input wire oddeven_p,                 // Oddeven LVDS P from LMH1981        
  input wire oddeven_n,                 // Oddeven LVDS N from LMH1981        
                                   
  input wire vformat_p,                 // VFormat LVDS P from LMH1981        
  input wire vformat_n,                 // VFormat LVDS N from LMH1981        

  output wire [2:0] timing_fvh,         // Output video timing signals   
  output wire [10:0] timing_line,       // Output video line number      
  output reg  [3:0] timing_format,      // Output video frequency        
  output reg  [2:0] timing_freq,        // Output video format           
  output wire timing_trs,               // Output start of TRS sequence  
  output wire ntsc_line20,              // Blank line 20 in NTSC only    

  input  wire [15:0] control_genlock,   // Control register
  output wire [15:0] status_timing,     // Status register
  output wire [15:0] status_genformat,  // Status register
  output wire [15:0] status_genlock,    // Status register
  output wire [15:0] status_vformat_1,  // Status register
  output wire [15:0] status_vformat_2,  // Status register
  
  output wire atrig,                    // Trigger to start audio embed on video
  output wire vctrl,                    // Line select for audio control packet
  output wire vswitch,                  // Video switching line
  output wire smpte352_tim,             // SMPTE 352 insertion timing
  output wire edh_ap_tim,               // EDH active picture CRC calc enable
  output wire edh_ff_tim,               // EDH full-field CRC calc enable
  output wire edh_in_tim,               // EDH packet insert timing
  input  wire [7:0] afncnt,             // Audio frame number max count
  output wire [7:0] audfrm,             // Audio frame number
  output wire pat_tim                   // PAT TIM
) ;

  parameter G_FIX_FREQ = 25175.0;

  `include "..\ipt_include.v"

  wire rstN;
  reg [3:0] format_sel;
  reg [2:0] trs_sel;
  reg sync_timing_sel;
  wire [2:0] genlock_fvh;
  wire [3:0] genlock_format;
  wire [2:0] genlock_freq;
  wire genlock_present;
  reg [2:0] freq_sel;
  reg rx_present_meta;
  reg rx_present_sync;
  reg present_sel;
  
  assign rstN = ~vid_rst;

 //Register on fix clk domain since.
  always @(posedge fix_clk)
  begin
    rx_present_meta <= rx_present;
    rx_present_sync <= rx_present_meta;

    case ( control_genlock[1:0] )
      2'b01 :
      begin
        format_sel      <= genlock_format;    // Use genlock detected format
        sync_timing_sel <= 1'b0;              // Freerun timing gen
        freq_sel        <= genlock_freq;      // Use frequency detected from genlock
        freerun         <= 1'b0;              // Lock genlock
        present_sel     <= genlock_present;   // Sync to genlock if present
      end
      2'b10 :
      begin
        format_sel      <= dp_format;         // Use user specified format
        sync_timing_sel <= 1'b0;              // Freerun timing gen
        freq_sel        <= dp_freq;           // User specified frequency
        freerun         <= 1'b1;              // Freerun genlock/PLL
        present_sel     <= 1'b0;              // Not Present/ freerun anyway
      end
      2'b11 :
      begin
        format_sel      <= dp_format;         // Override format mode
        sync_timing_sel <= 1'b0;              // Freerun timing gen
        freq_sel        <= dp_freq;           // Use genlock frequency
        freerun         <= 1'b0;              // Lock genlock
        present_sel     <= 1'b1;              // Sync to genlock if present
      end
      default :
      begin
        format_sel      <= rx_format;         // Use received format
        sync_timing_sel <= 1'b1;              // Sync to recovered timing
        freq_sel        <= rx_freq;           // Use recovered frequency  
        freerun         <= 1'b1;              // Genlock can free-run
        present_sel     <= rx_present_sync;   // Sync if received video present
      end
    endcase

    timing_format <= format_sel;
    timing_freq <= freq_sel;
  end

  // Register on vid_clk domain
  always @ ( posedge vid_clk )
  begin
    if ( vid_clk_en )
    begin
      case ( control_genlock[1:0] )
        2'b01   : trs_sel <= genlock_fvh;     // Use genlock timing to drive timing generator                            
        2'b10   : trs_sel <= 3'b000;          // Don't care about input timing
        2'b11   : trs_sel <= genlock_fvh;     // Use genlock timing
        default : trs_sel <= rx_fvh;          // Use recovered timing
      endcase
    end
  end

  assign status_genformat = { 5'b00000, freq_sel, 4'b0000, format_sel };

  TimingGen u_TimingGen
  (
    .rstN                    (rstN),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .format                  (format_sel),
    .present                 (present_sel),
    .itrs                    (trs_sel),
    .trs_insert              (sync_timing_sel),
    .tof_sync                (control_genlock[0]),
    .atrig                   (atrig),
    .vctrl                   (vctrl),
    .vswitch                 (vswitch),
    .smpte352_tim            (smpte352_tim),
    .edh_ap_tim              (edh_ap_tim),
    .edh_ff_tim              (edh_ff_tim),
    .edh_in_tim              (edh_in_tim),
    .afncnt                  (afncnt),
    .audfrm                  (audfrm),
    .ofvh                    (timing_fvh),
    .otrs                    (timing_trs),
    .line                    (timing_line),
    .pat_tim                 (pat_tim),
    .ntsc_line20             (ntsc_line20),
    .status_timing           (status_timing)
  );

  ipt_genlock_if
  #(
    .G_FIX_FREQ              (G_FIX_FREQ)
  )
  u_ipt_genlock_if
  (
    .fix_clk                 (fix_clk),
    .fix_rst                 (fix_rst),

    .pll_clk                 (vid_clk),
    .pll_clk_en              (vid_clk_en),

    //From LMH1982
    .tof                     (tof_p),
    .genlock_no_lock         (genlock_no_lock),
    .genlock_no_ref          (genlock_no_ref),

    //From LMH1981
    .hsync                   (hsync_p),
    .vsync                   (vsync_p),
    .oddeven                 (oddeven_p),
    .vformat                 (vformat_p),

    .status_genlock          (status_genlock),
    .status_vformat_1        (status_vformat_1),
    .status_vformat_2        (status_vformat_2),


    .genlock_fvh             (genlock_fvh),
    .format_genlock          (genlock_format),
    .freq_genlock            (genlock_freq),
    .genlock_present         (genlock_present)
  );

endmodule
