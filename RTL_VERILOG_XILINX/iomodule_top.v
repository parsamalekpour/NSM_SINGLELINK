//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: iomodule_top.v,v $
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
// $Revision: 1.2 $ $Date: 2008/11/20 18:00:34 $
//
// Description:
// This module maps the IO Ports to the EXP connectors
// ------------------------------------------------------------------------------
// $Id: iomodule_top.v,v 1.2 2008/11/20 18:00:34 justin.sibley Exp $
// $Name: $
// $Log: iomodule_top.v,v $
// Revision 1.2  2008/11/20 18:00:34  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.3  2008/10/21 17:42:39  justin.sibley
// *** empty log message ***
//
// Revision 1.2  2008/08/15 19:28:03  justin.sibley
// Fix some project build bugs
// Fix audio timing
//
// Revision 1.1  2008/08/15 14:41:18  justin.sibley
// Initial Checkin post divide
//
// Revision 1.2  2008/07/30 19:56:44  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//------------------------------------------------------------------------------- 
//-- Uncomment the following library declaration if instantiating
//-- any Xilinx primitives in this code.
module iomodule_top
(

  //--------------------------------------------------------------------------------------------------
  // fpga connections                                                                               --
  //--------------------------------------------------------------------------------------------------
  //bank 0    
  input wire exp_se_clk_in,                 // EXP Connector SE Clock                  
  input wire exp_diff_clk_in_p,             // EXP Connector Differential Clock in P   
  input wire exp_diff_clk_in_n,             // EXP Connector Differential Clock in N   
  inout wire [21:0] exp_diff_p,             // EXP Connector Differential P            
  inout wire [21:0] exp_diff_n,             // EXP Connector Differential N            
  inout wire [33:0] exp_se_io,              // EXP Connector Single ended IO           
  output wire exp_diff_clk_out_p,           // EXP Connector Differential Clock out P  
  output wire exp_diff_clk_out_n,           // EXP Connector Differential Clock out P  
  output wire exp_se_clk_out,               // EXP Connector Single Ended Clock out P  

  //--------------------------------------------------------------------------------------------------
  // io module connections                                                                          --
  //--------------------------------------------------------------------------------------------------
      
  input wire pca_scl1_t,                    // SMBUS SCL IN              
  input wire pca_sda1_t,                    // SMBUS SDA IN              
  output wire pca_scl1_r,                   // SMBUS SCL OUT             
  output wire pca_sda1_r,                   // SMBUS SDA OUT             
  input wire pca_sda_oe,                    // SMBUS SCL OE              
  input wire pca_scl_oe,                    // SMBUS SDA OE              
  input wire reset_control,                 // IO Board Reset           

  output wire txlock,                       // LMH0340 Serialiser Lock Signal     
  output wire rxlock,                       // LMH0342 Deserialiser Lock Signal   
  output wire no_ref,                       // From LMH1982 NO_REF                  
  output wire no_lock,                      // From LMH1982 NO_LOCK                 
  input wire clk_ref_sel,                   // Goes to LMH1982 REF_SEL              
  input wire genlock,                       // Goes to LMH1982 GENLOCK              
  output wire hsync,                        // From LMH1981 HSOut                   
  output wire vsync,                        // From LMH1981 VSOut                   
  output wire format,                       // From LMH1981 VFOut                   
  output wire tof,                          // From LMH1982 TOFOut                  
  output wire odd_even_field,               // From LMH1981 OEOut                   
  output wire seclk,                        // To SE clk on connector               

  output wire [4:0] rxout_p,                // 5 Bit LVDS RX (19, 17,15,13,11)   
  output wire [4:0] rxout_n,                // 5 Bit LVDS RX                     
  input wire [4:0] txin_p,                  // 5 Bit LVDS TX (8,6,4,2,0)         
  input wire [4:0] txin_n,                  // 5 Bit LVDS TX                     

  output wire diff_clk_p,                   // From Clock Switcher 
  output wire diff_clk_n,                   // From Clock Switcher 

  input wire ref_hsync,                     // Output timing for LMH1982
  input wire ref_vsync,                     // Output timing for LMH1982

  input wire tx_clkin_p,                    // Clock to Serialiser     
  input wire tx_clkin_n,                    // Clock to Serialiser     
  output wire rx_clkout_p,                  // Clock from Deserialiser  
  output wire rx_clkout_n                   // Clock from Deserialiser  
);


  assign pca_scl1_r = exp_se_io[9];
  assign pca_sda1_r = exp_se_io[11];

  //i2c pullup components
  // u_pullup_scl:pullup port map (o => pca_scl1_r);
  // u_pullup_sda:pullup port map (o => pca_sda1_r);

  assign exp_se_io[9]  = (pca_scl_oe == 1'b0) ? pca_scl1_t : 1'bz;
  assign exp_se_io[11] = (pca_sda_oe == 1'b0) ? pca_sda1_t : 1'bz;

  assign txlock         = ~exp_se_io[13];
  assign rxlock         = ~exp_se_io[26];
  assign no_ref         = exp_se_io[15];
  assign no_lock        = exp_se_io[25];
  assign exp_se_io[17]  = clk_ref_sel;
  assign exp_se_io[19]  = genlock;
  assign hsync          = exp_se_io[21];
  assign vsync          = exp_se_io[7];
  assign format         = exp_se_io[23];
  assign tof            = exp_se_io[27];
  assign odd_even_field = exp_se_io[28];
  assign seclk          = exp_se_clk_in ;
  // exp_se_clk_in <= 'z';
  assign exp_se_io[29] = reset_control;

  assign rxout_p[4] = exp_diff_p[19];
  assign rxout_p[3] = exp_diff_p[17];
  assign rxout_p[2] = exp_diff_p[15];
  assign rxout_p[1] = exp_diff_p[13];
  assign rxout_p[0] = exp_diff_p[11];

  assign rxout_n[4] = exp_diff_n[19];
  assign rxout_n[3] = exp_diff_n[17];
  assign rxout_n[2] = exp_diff_n[15];
  assign rxout_n[1] = exp_diff_n[13];
  assign rxout_n[0] = exp_diff_n[11];

  assign exp_diff_p[8] = txin_p[4];
  assign exp_diff_p[6] = txin_p[3];
  assign exp_diff_p[4] = txin_p[2];
  assign exp_diff_p[2] = txin_p[1];
  assign exp_diff_p[0] = txin_p[0];

  assign exp_diff_n[8] = txin_n[4];
  assign exp_diff_n[6] = txin_n[3];
  assign exp_diff_n[4] = txin_n[2];
  assign exp_diff_n[2] = txin_n[1];
  assign exp_diff_n[0] = txin_n[0];

  assign exp_se_io[8:0] = 9'bZZZZZZZZZ;
  assign exp_se_io[10]  = 1'bZ;
  assign exp_se_io[12]  = 1'bZ;
  assign exp_se_io[14]  = 1'bZ;
  // assign EXP_SE_IO[16] = 1'bZ;
  // assign EXP_SE_IO[18] = 1'bZ;
  assign exp_se_io[20]  = 1'bZ;
  assign exp_se_io[22]  = 1'bZ;
  assign exp_se_io[33:27] = 7'bZ;
  assign exp_se_io[25:24] = 2'bZ;

  assign exp_diff_p[1]  = 1'bZ;
  assign exp_diff_p[3]  = 1'bZ;
  assign exp_diff_p[5]  = 1'bZ;
  assign exp_diff_p[7]  = 1'bZ;
  assign exp_diff_p[9]  = 1'bZ;
  assign exp_diff_p[12] = 1'bZ;
  assign exp_diff_p[14] = 1'bZ;
  assign exp_diff_p[16] = 1'bZ;
  assign exp_diff_p[18] = 1'bZ;
  assign exp_diff_p[20] = 1'bZ;
  assign exp_diff_p[21] = 1'bZ;

  assign exp_diff_n[1]  = 1'bZ;
  assign exp_diff_n[3]  = 1'bZ;
  assign exp_diff_n[5]  = 1'bZ;
  assign exp_diff_n[7]  = 1'bZ;
  assign exp_diff_n[9]  = 1'bZ;
  assign exp_diff_n[12] = 1'bZ;
  assign exp_diff_n[14] = 1'bZ;
  assign exp_diff_n[16] = 1'bZ;
  assign exp_diff_n[18] = 1'bZ;
  assign exp_diff_n[20] = 1'bZ;
  assign exp_diff_n[21] = 1'bZ;

  assign diff_clk_p = exp_diff_clk_in_p;
  assign diff_clk_n = exp_diff_clk_in_n;

  assign exp_diff_clk_out_p = tx_clkin_p;
  assign exp_diff_clk_out_n = tx_clkin_n;

  assign exp_se_clk_out = 1'b0;

  assign rx_clkout_p = exp_diff_p[10];
  assign rx_clkout_n = exp_diff_n[10];

  assign exp_se_io[16] = ref_hsync;
  assign exp_se_io[18] = ref_vsync;

  assign exp_diff_p[19] = 1'bZ;
  assign exp_diff_p[17] = 1'bZ;
  assign exp_diff_p[15] = 1'bZ;
  assign exp_diff_p[13] = 1'bZ;
  assign exp_diff_p[11] = 1'bZ;
  assign exp_diff_p[10] = 1'bZ;

  assign exp_diff_n[19] = 1'bZ;
  assign exp_diff_n[17] = 1'bZ;
  assign exp_diff_n[15] = 1'bZ;
  assign exp_diff_n[13] = 1'bZ;
  assign exp_diff_n[11] = 1'bZ;
  assign exp_diff_n[10] = 1'bZ;

  //assign exp_diff_p[10] = 1'bZ;
  //assign exp_diff_n[10] = 1'bZ;

  assign exp_diff_p[19] = 1'bZ;
  assign exp_diff_p[17] = 1'bZ;
  assign exp_diff_p[15] = 1'bZ;
  assign exp_diff_p[13] = 1'bZ;
  assign exp_diff_p[11] = 1'bZ;

  assign exp_diff_n[19] = 1'bZ;
  assign exp_diff_n[17] = 1'bZ;
  assign exp_diff_n[15] = 1'bZ;
  assign exp_diff_n[13] = 1'bZ;
  assign exp_diff_n[11] = 1'bZ;


endmodule
