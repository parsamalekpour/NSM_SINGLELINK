//////////////////////////////////////////////////////////////////////////////-
//
// Filename: $RCSfile: ipt_include.vhd,v $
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
// Include file for entire project.  This file contains:
//  - constants for video format and frequency
//  - Register address constants
//  - Register Record type declarations
//  - Template for RAM_GENERIC MODULE
//
// //////////////////////////////////////////////////////////////////////////////
// $Id: ipt_include.vhd,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: ipt_include.vhd,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.3  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
// Revision 1.2  2008/08/19 20:43:37  justin.sibley
// Fixed a few bugs
// Removed debug from switches IF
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
////////////////////////////////////////////////////////////////////////////////-


// Clock frequencies
`define NO_CLK          3'B111
`define CLK_13_500      3'B000
`define CLK_74_176      3'B001
`define CLK_74_250      3'B010
`define CLK_148_35      3'B011
`define CLK_148_50      3'B100

// Video formats
`define DEFAULT_VIDEO   4'B0000
`define I576_50         4'B0000
`define I486_60         4'B0001
`define P720_50         4'B0010
`define P720_60         4'B0011
`define S1080_24        4'B0100
`define I1080_50        4'B0101
`define I1080_60        4'B0110
`define P1080_24        4'B0111
`define P1080_25        4'B1000
`define P1080_30        4'B1001
`define P1080_50        4'B1010
`define P1080_60        4'B1011
`define P720_24         4'B1100
`define P720_25         4'B1101
`define P720_30         4'B1110
`define UNKNOWN_VIDEO   4'B1111

  //////////////////////////////////////////////////////////////////////////////
  //  REGISTER MAP ADDRESS CONSTANTS
  //////////////////////////////////////////////////////////////////////////////
  // CPU read/write registers
  `define C_ADDR_IPT_ID               8'h00

  //Reset 
  `define C_ADDR_RESET_STATUS         8'h01
  `define C_ADDR_RESET_CONTROL        8'h02

  //RX Vid
  `define C_ADDR_RX_VID_STATUS        8'h03
  `define C_ADDR_RX_VID_STD           8'h04
  `define C_ADDR_RX_VID_CRC_STATUS    8'h05
  `define C_ADDR_RX_VID_CRC_CONTROL   8'h06
  `define C_ADDR_RX_VID_EDH_STATUS1   8'h07
  `define C_ADDR_RX_VID_EDH_STATUS2   8'h08
  `define C_ADDR_RX_VID_EDH_AP        8'h09
  `define C_ADDR_RX_VID_EDH_FF        8'h0A
  `define C_ADDR_AUDIO_IN_STATUS      8'h0B
  `define C_ADDR_STAT_SMPTE352_IN1    8'h0C
  `define C_ADDR_STAT_SMPTE352_IN2    8'h0D
  `define C_ADDR_CLK_CNT              8'h0F

  `define C_ADDR_AUDIO_IN_CTRL        8'h2E
  `define C_ADDR_AUDIO_IN_CSR_CTRL    8'h2F
  `define C_ADDR_AUDIO_IN_STATUS_0    8'h30
  `define C_ADDR_AUDIO_IN_STATUS_1    8'h31
  `define C_ADDR_AUDIO_IN_STATUS_2    8'h32
  `define C_ADDR_AUDIO_IN_STATUS_3    8'h33
  `define C_ADDR_AUDIO_IN_STATUS_4    8'h34
  `define C_ADDR_AUDIO_IN_STATUS_5    8'h35
  `define C_ADDR_AUDIO_IN_STATUS_6    8'h36
  `define C_ADDR_AUDIO_IN_STATUS_7    8'h37
  `define C_ADDR_AUDIO_IN_STATUS_8    8'h38
  `define C_ADDR_AUDIO_IN_STATUS_9    8'h39
  `define C_ADDR_AUDIO_IN_STATUS_A    8'h3A
  `define C_ADDR_AUDIO_IN_STATUS_B    8'h3B
  `define C_ADDR_AUDIO_IN_STATUS_C    8'h3C
  `define C_ADDR_AUDIO_IN_STATUS_D    8'h3D
  `define C_ADDR_AUDIO_IN_STATUS_E    8'h3E
  `define C_ADDR_AUDIO_IN_STATUS_F    8'h3F

  //Datapath
  `define C_ADDR_DP_STATUS            8'h10
  `define C_ADDR_DP_CONTROL           8'h11
  `define C_ADDR_DP_FORMAT_CONTROL    8'h12
  `define C_ADDR_DP_FREQ_CONTROL      8'h13
  `define C_ADDR_AUDIO_OUT_CTRL       8'h14
  `define C_ADDR_STAT_AUDIO_OUT       8'h15
  `define C_ADDR_AUDIO_OUT_INCR1      8'h16
  `define C_ADDR_AUDIO_OUT_INCR2      8'h17
  `define C_ADDR_AUDIO_OUT_CSB1       8'h18
  `define C_ADDR_AUDIO_OUT_CSB2       8'h19
  `define C_ADDR_CTRL_PATTERN         8'h1A
  `define C_ADDR_CTRL_SMPTE352_OUT    8'h1B
  `define C_ADDR_CTRL_PAT_UPDATE_1    8'h1C
  `define C_ADDR_CTRL_PAT_UPDATE_2    8'h1D
  `define C_ADDR_CTRL_PAT_UPDATE_ADDR 8'h1E

  //Clocking
  `define C_ADDR_CLK_STATUS           8'h20
  `define C_ADDR_CLK_CONTROL          8'h21

  
  //Timing/Genlock
  `define C_ADDR_GENLOCK_CONTROL      8'h23
  `define C_ADDR_GENLOCK_STATUS       8'h24
  `define C_ADDR_VFORMAT1_STATUS      8'h25
  `define C_ADDR_VFORMAT2_STATUS      8'h26
  `define C_ADDR_GENFORMAT_STATUS     8'h27
  `define C_ADDR_TIMING_STATUS        8'h28

  