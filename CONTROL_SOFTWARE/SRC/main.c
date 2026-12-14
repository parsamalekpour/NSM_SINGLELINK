// ******************************************************************************
//
// Filename: $RCSfile: main.c,v $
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
// Unified Control Software
// ******************************************************************************
// $Id: main.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: main.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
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

//Check Defines.  If neither ML571, Altera or Avnet is defined then we need to give up:

#if !defined PLAT_ALTERA && !defined PLAT_AVNET && !defined PLAT_ML571
#error The build platform must be defined: either PLAT_ALTERA, PLAT_AVNET or PLAT_ML571
#endif

#if (defined PLAT_ALTERA && defined PLAT_AVNET ) || (defined PLAT_ALTERA && defined PLAT_ML571 ) || (defined PLAT_AVNET  && defined PLAT_ML571 )
#error Multiple Platforms defined! This will not work!!!
#endif

#include "miniuart.h"
#include "reg.h"
#include "i2c.h"
#include "debug.h"
#include "platform.h"
#include "defs.h"
#include "config_genlock.h"


volatile struct uart_struct * volatile const uart =    ( volatile struct uart_struct * volatile const)0x4000; 
volatile struct i2c_struct  * volatile const i2c  =    ( volatile struct i2c_struct  *          const)0x5000;
volatile struct reg_struct  * volatile const reg  =    ( volatile struct reg_struct  * volatile const)0x6000;
volatile int                * volatile const reg_arr = (volatile int * volatile const)0x6000;    //Not sure this is correct
volatile int    * volatile const dbg_addr = (volatile int * volatile const )0x7000;

volatile char hex_temp[12] = {0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00};

int main() {
  //Initialise system:
  *dbg_addr = 0x0000;
  i2c_config();
  
  // volatile int temp = 0;
  // while (1) {
    // *dbg_addr = (++temp);
    // write_uart('U');
  // };
  
  //Welcome Message
  platform_startup_message();
  
  //Platform Specific Initialisation
  platform_initialize();
  
  //Do startup tests here.  
  platform_startup_test();
  
  //Set initial output to 1080I59
  platform_config_standalone(0x16);  
  
  //Main Loop:
  int dly_timer = 0;
  while (debug_switch()) ;  //Clear switches 
  platform_display_menu();
  while (1) {
    //Check for IO or Debug    
    if (debug_switch()) {
      platform_process_switches();
    }
    if (uart_avail())   {
      platform_process_serial();
      platform_display_menu();
    }
    platform_update_leds();
    platform_update_status();
    genlock_open_icp1(0);
    #ifdef PLAT_ML571
    genlock_open_icp1(1);
    #endif
    while (1) {
      if (platform_timer(&dly_timer,10)) break;
    }
  }
}
 
  
