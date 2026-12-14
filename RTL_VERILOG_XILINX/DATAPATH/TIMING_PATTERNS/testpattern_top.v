//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: testpattern_top.v,v $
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
// Top Level entity for test pattern generators.  This module instantiates the 
// various test pattern modules.
//
// ------------------------------------------------------------------------------
// $Id: testpattern_top.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: testpattern_top.v,v $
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
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module testpattern_top
(
  input wire vid_rst,                             // System reset
  input wire vid_clk,                             // Video clock
  input wire vid_clk_en,                          // Clock enable for standard def
  input wire fix_clk,                             // Fixed clock for mem updates etc.
  input wire [3:0] format,                        // Video format number
  input wire [10:0] line,
  input wire trs,
  input wire [2:0] fvh,                           // Video timing signals
  input wire pat_tim,

  output reg [19:0] pattrn,                       // Test pattern 20-bit video out

  input wire [15:0] control_pattern,              //Control Bbus to select signals
  input wire [15:0] control_pattern_update_1,     //Y Sample for pattern update
  input wire [15:0] control_pattern_update_2,     //U sample for pattern update
  input wire [15:0] control_pattern_update_addr   //Address and write enable for pattern update
);

  wire [19:0] line_data;
  wire [19:0] rle_data;
  wire [19:0] pat_data;
  wire [19:0] pb_data;
  wire [19:0] rp219_data;
  wire [19:0] smpte75_data;
  wire vid_rst_n;
  wire tp_weN;
  wire [23:0] cpu_pat_data;

  assign vid_rst_n = ~vid_rst;

  assign cpu_pat_data = {4'b0000, control_pattern_update_1[9:0], control_pattern_update_2[9:0]};

  assign tp_weN = ~control_pattern_update_addr[15];

  //Static/line based pattern gen
  TestPattern u_testPattern
  (
    .rstN                    (vid_rst_n),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .pclk                    (fix_clk),
    .csN                     (1'b0),
    .weN                     (tp_weN),
    .addr                    (control_pattern_update_addr[10:0]),
    .data                    (cpu_pat_data),
    .trs                     (fvh),
    .pattrn                  (line_data)
  );

  //Run Length Encoded Pattern gen
  timing_pattern u_rle_pattern
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .format                  (format),
    .pat_tim                 (pat_tim),
    .fvh                     (fvh),
    .vid_tim_data            (20'h00000),
    .vid_data                (rle_data)
  );

  //Fixed/Calculated Pattern Gen
  patterns u_fixed_pattern
  (
    .rstN                    (vid_rst_n),
    .vclk                    (vid_clk),
    .vclken                  (vid_clk_en),
    .format                  (format),
    .patsel                  (control_pattern[5:4]),
    .trs                     (fvh),
    .pat_tim                 (pat_tim),
    .pattrn                  (pat_data)
  );

  // Pulse & bar
  pulse_bar u_pulse_bar
  (
    .vid_rst                 (vid_rst),
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .format                  (format),
    .trs                     (fvh),
    .pat_tim                 (pat_tim),
    .pattrn                  (pb_data)
  );

  // SMPTE RP219 Pattern Gen
  ipt_rp219 u_ipt_rp219
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),
    .line                    (line),
    .format                  (format),
    .sub_patsel              (control_pattern[14:12]),
    .pat_tim                 (pat_tim),
    .fvh                     (fvh),
    .vid_tim_data            (20'h00000),
    .vid_data                (rp219_data)
  );

  // SMPTE Bars Gen
  ipt_smpte75 u_ipt_smpte75
  (
    .vid_clk                 (vid_clk),
    .vid_clk_en              (vid_clk_en),
    .vid_rst                 (vid_rst),

    .format                  (format),
    .patsel                  (control_pattern[11:10]),
    .fvh                     (fvh),
    .pat_tim                 (pat_tim),
    .vid_tim_data            (20'h00000),
    .line                    (line),

    .vid_data                (smpte75_data)
  );


  always @ ( posedge vid_clk )
  begin
    if ( vid_clk_en == 1'b1 )
    begin
      case (control_pattern[2:0])
        3'b000 : begin
          pattrn <= rle_data;
        end
        3'b001 : begin
          pattrn <= line_data;
        end
        3'b010 : begin
          pattrn <= pat_data;
        end
        3'b011 : begin
          pattrn <= pb_data;
        end
        3'b100 : begin
          pattrn <= rp219_data;
        end
        3'b101 : begin
          pattrn <= smpte75_data;
        end
        default : begin
          pattrn <= rle_data;
        end
      endcase
    end
  end


endmodule
