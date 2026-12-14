//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: pulse_bar.v,v $
// project: National Semiconductor Corp. SDI Development platform
//
// Copyright (c) 2007 Image processing Techniques Ltd. www.imageproc.com.
//
// This file is owned and controlled by Image processing Techniques Ltd. and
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
// Image processing Techniques Ltd. and National Semiconductor Corp. make no
// guarantee or representation regarding the use of, or the results of the use
// of, the software and documentation in terms of correctness, accuracy,
// reliability, currentness, or otherwise; Reliance upon the results, software,
// or documentation is solely at the users own risk.
//
// $Revision: 1.1 $ $Date: 2008/11/03 15:02:45 $
//
// Description:
// Generates the pulse/bar pattern.
//
// ------------------------------------------------------------------------------
// $Id: pulse_bar.v,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: pulse_bar.v,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.2  2008/09/12 16:15:46  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.5  2008/08/11 13:42:32  justin.sibley
// - Fixed timing for all formats
// - Genlock operation correct
// - Altera pLLs lock correctly
// - Xilinx now meets timing
// - pulse bar broken
//
// Revision 1.4  2008/08/07 19:27:15  justin.sibley
// Fixed lots of stuff:
//  - Genlock now functions correctly
//  - Create RAM modules for audio and missing testpattern, these should now work
//  - Cleaned up lots of video timing issues
//  - Fixed some timing problems with Xilinx Code
//  - Tidied up datapath / cleaned up video timing and delays
//  - Added TRS and pattern timing flags
//
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module pulse_bar
(
  input wire vid_rst,        // System reset
  input wire vid_clk,        // Video clock
  input wire vid_clk_en,     // Video clock enable
  input wire [3:0] format,   // Vide format number
  input wire [2:0] trs,      // Video timing signals
  input wire pat_tim,        // Trigger start of pattern gen.
  output reg [19:0] pattrn   // Test pattern 20-bit video out
);
  `include "..\..\ipt_include.v"

  //local parameters
  parameter C_720P1 = 12'h059;
  parameter C_720P2 = 12'h0B4;
  parameter C_720P3 = 12'h10D;
  parameter C_720P4 = 12'h1BF;
  parameter C_720P5 = 12'h21C;
  parameter C_720P6 = 12'h273;

  parameter C_1280P1 = 12'h09F;
  parameter C_1280P2 = 12'h140;
  parameter C_1280P3 = 12'h1DF;
  parameter C_1280P4 = 12'h31D;
  parameter C_1280P5 = 12'h3C0;
  parameter C_1280P6 = 12'h45D;

  parameter C_1920P1 = 12'h0EF;
  parameter C_1920P2 = 12'h1E0;
  parameter C_1920P3 = 12'h2CF;
  parameter C_1920P4 = 12'h4AD;
  parameter C_1920P5 = 12'h5A0;
  parameter C_1920P6 = 12'h68D;

  parameter len_p1 = 4'h5;
  parameter len_p2 = 4'h3;
  parameter len_p3 = 4'h5;
  parameter len_p4 = 4'h9;
  parameter len_p5 = 4'h3;
  parameter len_p6 = 4'h9;
  
  `define Y_VAL_00    10'b0001000000  
  `define Y_VAL_01    10'b0010001101  
  `define Y_VAL_02    10'b0101100110  
  `define Y_VAL_03    10'b1001111000  
  `define Y_VAL_04    10'b1101010111  
  `define Y_VAL_05    10'b1110101100  
  `define Y_VAL_06    10'b1101010111  
  `define Y_VAL_07    10'b1001111000  
  `define Y_VAL_08    10'b0101100110  
  `define Y_VAL_09    10'b0010001101  
  `define Y_VAL_10    10'b0001000000  
  `define Y_VAL_11    10'b0010000000  
  `define Y_VAL_12    10'b1000000000  
  `define Y_VAL_13    10'b1101101100  
  `define Y_VAL_14    10'b1110101100  
  `define Y_VAL_15    10'b1101011111  
  `define Y_VAL_16    10'b1010000110  
  `define Y_VAL_17    10'b0101110100  
  `define Y_VAL_18    10'b0010010101  
  `define Y_VAL_19    10'b0001000000  
  `define Y_VAL_20    10'b0010010101  
  `define Y_VAL_21    10'b0101110100  
  `define Y_VAL_22    10'b1010000110  
  `define Y_VAL_23    10'b1101011111  
  `define Y_VAL_24    10'b1110101100  
  `define Y_VAL_25    10'b1101011111  
  `define Y_VAL_26    10'b0101110100  
  `define Y_VAL_27    10'b0001000000  
  `define Y_VAL_28    10'b0101110100  
  `define Y_VAL_29    10'b1101011111  
  `define Y_VAL_30    10'b1110101100  
  `define Y_VAL_31    10'b1101101100  
  `define Y_VAL_32    10'b1000000000  
  `define Y_VAL_33    10'b0010000000  
  `define Y_VAL_34    10'b0001000000  
  `define Y_VAL_35    10'b0010001101  
  `define Y_VAL_36    10'b1001111000  
  `define Y_VAL_37    10'b1110101100  
  `define Y_VAL_38    10'b1001111000  
  `define Y_VAL_39    10'b0010001101  
  `define Y_VAL_40    10'b0001000000   
      
  reg [11:0] h_cnt;
  reg trs0_dly;
  wire [6:0] c_pat;
  reg [2:0] format_typ;
  reg [3:0] count_a;
  reg [5:0] addr_a;
  reg [6:0] p_720;
  reg [6:0] p_1280;
  reg [6:0] p_1920;
  reg [6:0] p;
  reg [6:0] p_dly;

//------------------------------------------------------------------------------
//MODULE BODY
//------------------------------------------------------------------------------

  always @( posedge vid_clk )
  begin
    if ( vid_clk_en )
    begin
      trs0_dly <= trs[0];
      // if (trs0_dly = '1' and trs[0] = '0') then
        //Falling edge trs, reset counter
      if ( pat_tim )     //Use pat timing
        h_cnt <= 12'h000;
      else
        h_cnt <= h_cnt + 1;
    end
  end

  always @(posedge vid_clk)  
  begin
    if ( vid_clk_en )
    begin
      case (format)
        `I576_50 : format_typ <= 3'b001;
        `I486_60 : format_typ <= 3'b001;
        `P720_24 : format_typ <= 3'b010; 
        `P720_25 : format_typ <= 3'b010; 
        `P720_30 : format_typ <= 3'b010; 
        `P720_50 : format_typ <= 3'b010; 
        `P720_60 : format_typ <= 3'b010;
        default  : format_typ <= 3'b100;
      endcase
    end
  end

  always @(posedge vid_clk)  
  begin
    if ( vid_clk_en )
    begin
      p_720[0] <= (h_cnt == C_720P1) ? 1'b1 : 1'b0 ;
      p_720[1] <= (h_cnt == C_720P2) ? 1'b1 : 1'b0 ;
      p_720[2] <= (h_cnt == C_720P3) ? 1'b1 : 1'b0 ;
      p_720[3] <= (h_cnt == C_720P4) ? 1'b1 : 1'b0 ;
      p_720[4] <= (h_cnt == C_720P5) ? 1'b1 : 1'b0 ;
      p_720[5] <= (h_cnt == C_720P6) ? 1'b1 : 1'b0 ;

      p_1280[0] <= (h_cnt == C_1280P1) ? 1'b1 : 1'b0 ;
      p_1280[1] <= (h_cnt == C_1280P2) ? 1'b1 : 1'b0 ;
      p_1280[2] <= (h_cnt == C_1280P3) ? 1'b1 : 1'b0 ;
      p_1280[3] <= (h_cnt == C_1280P4) ? 1'b1 : 1'b0 ;
      p_1280[4] <= (h_cnt == C_1280P5) ? 1'b1 : 1'b0 ;
      p_1280[5] <= (h_cnt == C_1280P6) ? 1'b1 : 1'b0 ;
      
      p_1920[0] <= (h_cnt == C_1920P1) ? 1'b1 : 1'b0 ;
      p_1920[1] <= (h_cnt == C_1920P2) ? 1'b1 : 1'b0 ;
      p_1920[2] <= (h_cnt == C_1920P3) ? 1'b1 : 1'b0 ;
      p_1920[3] <= (h_cnt == C_1920P4) ? 1'b1 : 1'b0 ;
      p_1920[4] <= (h_cnt == C_1920P5) ? 1'b1 : 1'b0 ;
      p_1920[5] <= (h_cnt == C_1920P6) ? 1'b1 : 1'b0 ;
    end
  end

  always @(posedge vid_clk)  
  begin
    if ( vid_clk_en )
	 begin
      p_720[6]  <= ( p_720[0]  | p_720[1]  | p_720[2]  | p_720[3]  | p_720[4]  | p_720[5] ) ;
      p_1280[6] <= ( p_1280[0] | p_1280[1] | p_1280[2] | p_1280[3] | p_1280[4] | p_1280[5] );
      p_1920[6] <= ( p_1920[0] | p_1920[1] | p_1920[2] | p_1920[3] | p_1920[4] | p_1920[5] );
      case (format_typ)
        3'b001  : p <= p_720;
        3'b010  : p <= p_1280;
        3'b100  : p <= p_1920;
        default : p <= p_720;
      endcase
      p_dly <= p;
    end
  end

  always @(posedge vid_clk)
  begin
    if ( vid_clk_en )
	 begin
      // if (trs0_dly = '1' and trs[0] = '0') then
      if ( pat_tim )
      begin
        addr_a  <= 6'h00;
        count_a <= 4'h0;
      end
      else if ( count_a != 4'h0 )
      begin
        if ( addr_a < 6'h28 )
          addr_a <= addr_a + 1;

        count_a <= count_a - 1;
      end
      else if ( p[6] )
      begin
        if ( addr_a < 6'h28 )
          addr_a <= addr_a + 1;

        case ( p_dly[5:0] )
          6'b000001 : count_a <= len_p1;
          6'b000010 : count_a <= len_p2;
          6'b000100 : count_a <= len_p3;
          6'b001000 : count_a <= len_p4;
          6'b010000 : count_a <= len_p5;
          6'b100000 : count_a <= len_p6;
          default   : count_a <= len_p1;
        endcase
      end
    end
  end

  always @ ( posedge vid_clk )
  begin
    if ( vid_clk_en )
	 begin
      case ( addr_a )
        40 : pattrn <= { `Y_VAL_00, 10'H200 } ;
        39 : pattrn <= { `Y_VAL_01, 10'H200 } ;
        38 : pattrn <= { `Y_VAL_02, 10'H200 } ;
        37 : pattrn <= { `Y_VAL_03, 10'H200 } ;
        36 : pattrn <= { `Y_VAL_04, 10'H200 } ;
        35 : pattrn <= { `Y_VAL_05, 10'H200 } ;
        34 : pattrn <= { `Y_VAL_06, 10'H200 } ;
        33 : pattrn <= { `Y_VAL_07, 10'H200 } ;
        32 : pattrn <= { `Y_VAL_08, 10'H200 } ;
        31 : pattrn <= { `Y_VAL_09, 10'H200 } ;
        30 : pattrn <= { `Y_VAL_10, 10'H200 } ;
        29 : pattrn <= { `Y_VAL_11, 10'H200 } ;
        28 : pattrn <= { `Y_VAL_12, 10'H200 } ;
        27 : pattrn <= { `Y_VAL_13, 10'H200 } ;
        26 : pattrn <= { `Y_VAL_14, 10'H200 } ;
        25 : pattrn <= { `Y_VAL_15, 10'H200 } ;
        24 : pattrn <= { `Y_VAL_16, 10'H200 } ;
        23 : pattrn <= { `Y_VAL_17, 10'H200 } ;
        22 : pattrn <= { `Y_VAL_18, 10'H200 } ;
        21 : pattrn <= { `Y_VAL_19, 10'H200 } ;
        20 : pattrn <= { `Y_VAL_20, 10'H200 } ;
        19 : pattrn <= { `Y_VAL_21, 10'H200 } ;
        18 : pattrn <= { `Y_VAL_22, 10'H200 } ;
        17 : pattrn <= { `Y_VAL_23, 10'H200 } ;
        16 : pattrn <= { `Y_VAL_24, 10'H200 } ;
        15 : pattrn <= { `Y_VAL_25, 10'H200 } ;
        14 : pattrn <= { `Y_VAL_26, 10'H200 } ;
        13 : pattrn <= { `Y_VAL_27, 10'H200 } ;
        12 : pattrn <= { `Y_VAL_28, 10'H200 } ;
        11 : pattrn <= { `Y_VAL_29, 10'H200 } ;
        10 : pattrn <= { `Y_VAL_30, 10'H200 } ;
        9  : pattrn <= { `Y_VAL_31, 10'H200 } ;
        8  : pattrn <= { `Y_VAL_32, 10'H200 } ;
        7  : pattrn <= { `Y_VAL_33, 10'H200 } ;
        6  : pattrn <= { `Y_VAL_34, 10'H200 } ;
        5  : pattrn <= { `Y_VAL_35, 10'H200 } ;
        4  : pattrn <= { `Y_VAL_36, 10'H200 } ;
        3  : pattrn <= { `Y_VAL_37, 10'H200 } ;
        2  : pattrn <= { `Y_VAL_38, 10'H200 } ;
        1  : pattrn <= { `Y_VAL_39, 10'H200 } ;
        0  : pattrn <= { `Y_VAL_40, 10'H200 } ;
        default : pattrn <= { `Y_VAL_00, 10'H200 } ;
      endcase
    end
  end

endmodule


















































































