// ******************************************************************************
//
// Filename: $RCSfile: platform.h,v $
// Project: National Semiconductor Corp. SDI Development Platforms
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
// $Revision: 1.1 $ $Date: 2009/09/16 10:42:00 $
//
// Description:
// Platform configuration routines, header file
// ******************************************************************************
// $Id: platform.h,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: platform.h,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.6  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// Revision 1.5  2008/12/03 10:55:44  justin.sibley
// Fixed genlock and 720 P bugs
//
// Revision 1.4  2008/11/06 13:04:43  justin.sibley
// Fixed genlock configuration bugs
//
// Revision 1.3  2008/10/03 16:51:51  justin.sibley
// Update to support additional features
//
// Revision 1.2  2008/10/01 22:52:59  justin.sibley
// Updated for October 1st ML571 Release
//
// Revision 1.1  2008/09/12 13:49:09  justin.sibley
// Initial Checkin of unified control software
//
// ******************************************************************************

#ifndef PLATFORM_H
  #define PLATFORM_H

  void platform_startup_test();
  void platform_startup_message();
  void platform_display_menu();
  void platform_process_serial();
  void platform_process_switches();
  void platform_initialize();


  void platform_increment_pattern();
  void platform_update_status();
  void platform_update_leds();
  int  platform_timer();
  
  void platform_pause();  
  int  platform_keypress();
  void platform_pause_message(int mess);
     
  const int patterns[16];
 
  char * platform_mode_string;

  #ifdef PLAT_ML571
    #define PLAT_HEADER "\r\nNATIONAL SEMICONDUCTOR CORP.\r\nML571/LMH1982 Demonstration Platform\r\nCopyright (c) 2007 Image Processing Techniques Ltd. www.imageproc.com.\r\n"
    #define PLAT_MENU_SIZE 14
    #define PLAT_DP_BITS 0x0000
  #endif

  #ifdef PLAT_ALTERA
    #define PLAT_HEADER "\r\nNATIONAL SEMICONDUCTOR CORP.\r\nALTERA CYCLONE III LMH0340/LMH0341 FPGA-Link Demonstration Platform\r\nCopyright (c) 2007 Image Processing Techniques Ltd. www.imageproc.com.\r\n"
    #define PLAT_MENU_SIZE 11
    #define PLAT_DP_BITS 0x0038
  #endif

  #ifdef PLAT_AVNET
    #define PLAT_HEADER "\r\nNATIONAL SEMICONDUCTOR CORP.\r\nXilinx Spartan 3A DSP LMH0340/LMH0341 FPGA-Link Demonstration Platform\r\nCopyright (c) 2007 Image Processing Techniques Ltd. www.imageproc.com.\r\n"
    #define PLAT_MENU_SIZE 14
    #define PLAT_DP_BITS 0x0038    
  #endif
  
  struct menu_struct {
    char *menu_text;
    void (*menu_item)();
  } ;

  const struct menu_struct menu[PLAT_MENU_SIZE];
  
  void platform_serial_config_standalone();
  void platform_serial_config_ana_sync();
  void platform_serial_config_ana_dual();
  void platform_switch_config_standalone();
  void platform_switch_config_ana_sync();
  void platform_switch_config_ana_dual();
  void platform_config_standalone(int format);
  void platform_config_ana_sync(int format);
  void platform_config_ana_dual(int informat, int outformat);
  #ifndef PLAT_ALTERA
  void platform_serial_config_sdi_sync();
  void platform_serial_config_sdi_dual();
  void platform_switch_config_sdi_sync();
  void platform_switch_config_sdi_dual();
  void platform_config_sdi_sync(int informat);
  void platform_config_sdi_dual(int informat,int outformat);
  #endif
  #ifdef PLAT_ML571
  void platform_serial_config_ana_free();
  void platform_switch_config_ana_free();
  void platform_config_ana_free(int format);
  #endif
  #ifndef PLAT_ML571
  void platform_serial_config_ana_rec();
  void platform_switch_config_ana_rec();
  void platform_config_ana_rec(int format);
  #ifdef PLAT_AVNET
  void platform_serial_config_sdi_rec();
  void platform_switch_config_sdi_rec();
  void platform_config_sdi_rec(int format);
  #endif
  void platform_serial_config_passthru();
  void platform_switch_config_passthru();
  void platform_config_passthru();
  #endif

  
#endif
