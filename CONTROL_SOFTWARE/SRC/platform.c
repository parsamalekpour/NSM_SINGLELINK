// ******************************************************************************
//
// Filename: $RCSfile: platform.c,v $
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
// Platform configuration routines
// ******************************************************************************
// $Id: platform.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: platform.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.8  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// Revision 1.7  2008/12/03 10:55:44  justin.sibley
// Fixed genlock and 720 P bugs
//
// Revision 1.6  2008/11/14 17:32:32  justin.sibley
// *** empty log message ***
//
// Revision 1.5  2008/11/06 13:04:43  justin.sibley
// Fixed genlock configuration bugs
//
// Revision 1.4  2008/10/03 16:51:51  justin.sibley
// Update to support additional features
//
// Revision 1.3  2008/10/01 22:52:59  justin.sibley
// Updated for October 1st ML571 Release
//
// Revision 1.2  2008/09/12 16:12:28  justin.sibley
// *** empty log message ***
//
// Revision 1.1  2008/09/12 13:49:09  justin.sibley
// Initial Checkin of unified control software
//
// ******************************************************************************

#include "miniuart.h"
#include "reg.h"
#include "i2c.h"
#include "debug.h"
#include "platform.h"
#include "defs.h"
#include "format_utils.h"
#include "config_genlock.h"



const int patterns[16] = {
    0x0000, //Default, 100% Bars    
    0x0001, //Sweep                          
    0x0002, //Black                            
    0x0012, //Pathological
    0x0022, //Y Valid Ramp
    0x0032, //YUV Full Range Ramp
    0x0003, //Pulse/Bar
    0x0004, //RP219 - 2A
    0x1004, //RP219 - 2B
    0x2004, //RP219 - 2C
    0x3004, //RP219 - 2D
    0x4004, //RP219 - 3B + 2A
    0x5004, //RP219 - 3B + 2B
    0x6004, //RP219 - 3B + 2C
    0x7004, //RP219 - 3B + 2D
    0x0005  //SMPTE Bars
  };

  //Menu text and jump tables.
  #ifdef PLAT_ML571
  const struct menu_struct menu[PLAT_MENU_SIZE] = {
    {"Main Menu:                   Clock/Sync Source: TPG(2) REC(1) SYNC:(1)  (2)\r\n"                                                   ,(void *)(0)}                      ,
    {" 1 - I2C Read\r\n"                                                                                   ,cmd_i2c_read}                     ,
    {" 2 - I2C Write\r\n"                                                                                  ,cmd_i2c_write}                    ,
    {" 3 - Register Read\r\n"                                                                              ,cmd_reg_read}                     ,
    {" 4 - Register Write\r\n"                                                                             ,cmd_reg_write}                    ,
    {" 5 - I2C Bus Scan\r\n"                                                                               ,i2c_scan}                         ,
    {" 6 - Standalone Mode                            PLL1   N/A         none N/A\r\n",platform_serial_config_standalone},
    {" 7 - SDI Sync. TPG/Reclock Mode                 PLL1   PLL1        SDI  N/A\r\n",platform_serial_config_sdi_sync}  ,
    {" 8 - Analogue Sync. TPG/Reclock Mode            PLL1   PLL1        ANA  N/A\r\n",platform_serial_config_ana_sync}  ,
    {" 9 - SDI Sync. Reclock, Analogue TPG Mode       PLL1   PLL2        ANA  SDI\r\n",platform_serial_config_ana_free}  ,
    {" A - SDI Sync. Reclock, crosslock TPG Mode      PLL1   PLL2        SDI  SDI\r\n",platform_serial_config_sdi_dual}  ,
    {" B - Analogue Sync. crosslock TPG, SDI reclock  PLL1   PLL2        ANA  SDI\r\n",platform_serial_config_ana_dual}  ,
    {" C - Re-run Startup Tests\r\n"                                    ,platform_startup_test},
    {" D - Quiet Mode - Inhibit I2C Polling\r\n",platform_pause_message}
  };
  
  #endif
  #ifdef PLAT_ALTERA
  const struct  menu_struct menu[PLAT_MENU_SIZE] = {
    {"Main Menu:\r\n"                                                   , (void *)(0)}                       ,
    {" 1 - I2C Read\r\n"                                                ,cmd_i2c_read}                     ,
    {" 2 - I2C Write\r\n"                                               ,cmd_i2c_write}                    ,
    {" 3 - Register Read\r\n"                                           ,cmd_reg_read}                     ,
    {" 4 - Register Write\r\n"                                          ,cmd_reg_write}                    ,
    {" 5 - I2C Bus Scan\r\n"                                            ,i2c_scan}                         ,
    {" 6 - Put System in Standalone Mode\r\n"                           ,platform_serial_config_standalone},
    {" 7 - Put System in Analogue Sync. TPG Mode\r\n"                   ,platform_serial_config_ana_sync}  ,
    {" 8 - Put System in Analogue Sync. Reclock Mode\r\n"               ,platform_serial_config_ana_rec}  ,
    {" 9 - Put System in Analogue Sync. alternate TPG Mode\r\n"         ,platform_serial_config_ana_dual}  ,
    {" A - Put System in SDI Passthrough Mode\r\n"                      ,platform_serial_config_passthru}
  };
  #endif
  #ifdef PLAT_AVNET
  const struct  menu_struct menu[PLAT_MENU_SIZE] = {
    {"Main Menu:\r\n"                                                   , (void *)(0)}                       ,
    {" 1 - I2C Read\r\n"                                                ,cmd_i2c_read}                     ,
    {" 2 - I2C Write\r\n"                                               ,cmd_i2c_write}                    ,
    {" 3 - Register Read\r\n"                                           ,cmd_reg_read}                     ,
    {" 4 - Register Write\r\n"                                          ,cmd_reg_write}                    ,
    {" 5 - I2C Bus Scan\r\n"                                            ,i2c_scan}                         ,
    {" 6 - Put System in Standalone Mode\r\n"                           ,platform_serial_config_standalone},
    {" 7 - Put System in SDI Sync. TPG Mode\r\n"                        ,platform_serial_config_sdi_sync}  ,
    {" 8 - Put System in Analogue Sync. TPG Mode\r\n"                   ,platform_serial_config_ana_sync}  ,
    {" 9 - Put System in SDI Sync. Reclock Mode\r\n"                    ,platform_serial_config_sdi_rec}  ,
    {" A - Put System in Analogue Sync. Reclock Mode\r\n"               ,platform_serial_config_ana_rec}  ,
    {" B - Put System in Analogue Sync. alternate TPG Mode\r\n"         ,platform_serial_config_ana_dual}  , 
    {" C - Put System in SDI Sync alternate TPG Mode\r\n"               ,platform_serial_config_sdi_dual} ,
    {" D - Put System in SDI Passthrough Mode\r\n"                      ,platform_serial_config_passthru}
  };
  #endif

  
const char test_lut[20] = {
//           HD_FREQ                      CLKMUX                                            PLL_SEL/PLL3_INIT                         EXP_FREQ
  ((0x00 & 0x0F) | ((0x02 & 0x03) << 4) | ((0x00 & 0x03) << 6)) , (0x01 & 0x07),    //PLL 1 27MHz
  ((0x01 & 0x0F) | ((0x02 & 0x03) << 4) | ((0x00 & 0x03) << 6)) , (0x02 & 0x07),    //PLL 1 67.5
  ((0x00 & 0x0F) | ((0x00 & 0x03) << 4) | ((0x00 & 0x03) << 6)) , (0x03 & 0x07),    //PLL 1 74.25
  ((0x04 & 0x0F) | ((0x00 & 0x03) << 4) | ((0x00 & 0x03) << 6)) , (0x04 & 0x07),    //PLL 1 74.17
  ((0x08 & 0x0F) | ((0x00 & 0x03) << 4) | ((0x00 & 0x03) << 6)) , (0x05 & 0x07),    //PLL_1 148.5
  ((0x0C & 0x0F) | ((0x00 & 0x03) << 4) | ((0x02 & 0x03) << 6)) , (0x06 & 0x07),    //PLL_1 148.35
  ((0x00 & 0x0F) | ((0x01 & 0x03) << 4) | ((0x01 & 0x03) << 6)) , (0x03 & 0x07),    //PLL 2 74.25
  ((0x04 & 0x0F) | ((0x01 & 0x03) << 4) | ((0x01 & 0x03) << 6)) , (0x04 & 0x07),    //PLL 2 74.17
  ((0x08 & 0x0F) | ((0x01 & 0x03) << 4) | ((0x01 & 0x03) << 6)) , (0x05 & 0x07),    //PLL_2 148.5
  ((0x0C & 0x0F) | ((0x01 & 0x03) << 4) | ((0x03 & 0x03) << 6)) , (0x06 & 0x07),    //PLL_2 148.35
};

void platform_pause_message(int mess) {
  switch (mess) {
    case 1  : write_uart_string("Passed! "); break;
    case 2  : write_uart_string("Failed! "); break;
  }
    
  write_uart_string("Press a key to continue...\r\n");
  platform_pause();
}

void platform_pause() {
  while (1) {
    if (debug_switch()) break;
    if (uart_avail()) {
      read_uart_nonblock();
      break;
    }
  }
}
int platform_keypress() {
  if (uart_avail() | debug_switch()) {
    read_uart_nonblock(); 
    return 1;
  }
  return 0;
}

void platform_startup_test() {
  
  #ifdef PLAT_ML571  
  platform_pause();
    
  write_uart_string("CLOCK MODULE TESTS:\r\nI2C: ");  
  //Lots of testing to be done here!
  //First check the I2C Interfaces to both LMH1982 devices
  
  int fail =0;
  if (i2c_read(0x6E,0x00,0) == -1) {
    fail = 0x100; 
  }    
    
  if (i2c_read(0x6E,0x00,1) == -1) {
    fail +=0x200;
  }

  
  //Wait
  *dbg_addr = fail;
  
  //I2C Tests Passed.
  if (fail) {
    platform_pause_message(2);
  } else {
    platform_pause_message(1);
  };
 
  fail = 1;
  write_uart_string("CLOCKS: ");
  //Clock test:  Test all the different clocks that are available from the board.
  //Procedure is to configure a clock, wait for a signal from the clock check module and check the output values are correct.
  //Set Both LMH1982s to freerun
  i2c_write(0x6E,0x00,0xA3,0);
  i2c_write(0x6E,0x00,0xA3,1);
  //There are 6 clocks from the first and 4 from the second PLL to test.
  //SD - 27MHz
  //10 modes:

  
  int i = 0;
  int j = 0;
  
  const char * test_ptr = test_lut;
  
  for (i = 0; i < 10; i++) {
    // Do the test:
    #define HD_FREQ ((*test_ptr) & 0x0F)
    #define CLK_MUX (((*test_ptr)  >> 4) & 0x03)
    #define PLL_SEL (((*test_ptr) >> 6) & 0x01)
    #define PLL3_INIT (((*test_ptr) >> 7) & 0x01)
    #define EXP_FREQ ((*test_ptr) & 0x07)    
    
    i2c_write(0x6E,0x08,HD_FREQ,PLL_SEL);
    write_reg_arr(0x22,0x8000 | CLK_MUX);
    if (PLL3_INIT) genlock_config_pll3(PLL_SEL);
    // Do the clock test
    int k = read_reg(0x1F) & 0x8000;
    // Wait a couple of delay cycles
    for (j = 0; j< 4; j++){
      while (k == (read_reg(0x1F) & 0x8000)) {;}
      k = read_reg(0x1F) & 0x8000;
    }
    test_ptr++ ;
    if ((read_reg(0x1F) & 0x0007) != EXP_FREQ) {
      write_uart_string("\r\nFAILED at number: ");
      write_uart_string(int_to_string(i));
      fail = 2;
      (*dbg_addr) = i << 8 | 0x00FF;
      platform_pause_message(0);
    }
    test_ptr++;
  };

  //Wait
  //*dbg_addr = 0;
  platform_pause_message(fail);
  
  write_uart_string("TOF RATES:\r\n");  
  //Next thing to check is for TOF Rates.  Do a config_genlock sequence in freerun mode and check the TOF rate?
  fail = 1;
  i2c_write(0x6E,0x00,0xA3,0);
  i2c_write(0x6E,0x00,0xA3,1);  
  
  //Test TOF Rates : check 25, 29, 30
  //Set Both LMH1982s to provide PAL

  //Test lookup table:
  //char for format, char for freq, char for expected output
  const char frame_test_lut[3][3] = {
    //format,rate,failcode
    {0x00,0x0A,0x04}, //Test PAL
    {0x16,0x0B,0x06}, //Test 1080i60
    {0x4B,0x0F,0x08} //Test 1080P60
  };
  int result = 0;
  for (i=0;i<3;i++) {
    genlock_config_dualformat(frame_test_lut[i][0],frame_test_lut[i][0],0,1);
    while (result != frame_test_lut[i][1]) {
      result = read_reg(0x29) & 0x000F;
      *dbg_addr = frame_test_lut[i][2] << 8;
      if (platform_keypress()) {
        fail = 2;
        break;
      }
    }

    genlock_config_dualformat(frame_test_lut[i][0],frame_test_lut[i][0],1,1);
    while (result != frame_test_lut[i][1]) {
      result = read_reg(0x2A) & 0x000F;
      *dbg_addr = (frame_test_lut[i][2] + 1)<<8;
      if (platform_keypress()) {
        fail = 2;
        break;
      }
    }
  };

  //Wait
  platform_pause_message(fail);
  
  //Check Analogue sync:
  fail = 1;
  write_uart_string("Checking for Analogue Reference\r\n");
  while ((i2c_read(0x6E,0x01,0) & 0x01) == 0) { 
    *dbg_addr = 0x0A00; 
    if (platform_keypress()) {
      fail = 2; 
      break; 
    }
  }
  platform_pause_message(fail);
  
  //Check SDI sync:
  //Set Datapath up:
  write_reg_arr(0x12,0x0006);
  write_reg_arr(0x13,0x0001);
  write_reg_arr(0x23,0x0100);
  fail = 1;
  //Wait
  *dbg_addr = 0;
  
  //Set LMH1982 (2) to sync to SDI:
  write_uart_string("Checking LMH1982:2 SDI SYNC\r\n");
  i2c_write(0x6E,0x00,0xB3,1);
  result = 0;
  while ((result & 0x01) == 0) { 
    result = i2c_read(0x6E,0x01,1);        
    *dbg_addr = 0x0B00; 
    if ((platform_keypress()) || (result == -1)) {
      fail = 2;
      break; 
    }
  }
  platform_pause_message(fail);
  fail = 1;
  
  //Switch over
  write_uart_string("Checking LMH1982:1 SDI SYNC\r\n");
  write_reg_arr(0x13,0x0011);
  i2c_write(0x6E,0x00,0xB3,0);
  i2c_write(0x6E,0x00,0xA3,1);  
  result = 0;
  while ((result & 0x01) == 0) { 
    result = i2c_read(0x6E,0x01,0);        
    *dbg_addr = 0x0C00; 
    if ((platform_keypress()) || (result == -1)) {
      fail = 2;
      break;
    }
  }
  
  i2c_write(0x6E,0x00,0xA3,0);
  write_reg_arr(0x22,0x0000);
  platform_pause_message(fail);
  
  
  #undef HD_FREQ
  #undef CLK_MUX
  #undef PLL_SEL
  #undef PLL3_INIT
  #undef EXP_FREQ
  #endif
  
}

void platform_startup_message() {
  write_uart_string("STARTUP!!!!\r\n");
  
  //Flash all the LEDs:    
  int timer = 0;
  int led = 0x01;
  while (led < 0x100) {
    // if ((timer & 0x8000) != ((*(dbg_addr + 1) << 15) & 0x8000)) {
      // timer = ((timer + 1) & 0x7FFF) | ((*(dbg_addr + 1) << 15) & 0x8000);
      // if ((timer & 0x7FFF) == 1000) {  
      // } else if ((timer & 0x7FFF) == 2000) {
        // timer = 0;
        // led = led << 1;
      // };    
    // }
    if (platform_timer(&timer,5)) led = led << 1;
    *dbg_addr = led;
  }
    
  write_uart_string( PLAT_HEADER);  
  write_uart_string( "Software build date:");
  write_uart_string( __DATE__);
  write_uart_string( " ");
  write_uart_string( __TIME__);
  write_uart_string("\r\n\r\n");
  
  //Look for I2C Devices:
  if (i2c_read(0x6E,0x00,0) != -1) {
    write_uart_string("FOUND LMH1982 (1)!\r\n");   
  }  

  #ifdef PLAT_ML571
  if (i2c_read(0x6E,0x00,1) != -1) {
    write_uart_string("FOUND LMH1982 (2)!\r\n");
  }
  #endif
  #ifndef PLAT_ML571
  if (i2c_read(0x57,0x00,0) != -1) {
    write_uart_string("FOUND LMH0340!\r\n");   
  }  

  if (i2c_read(0x58,0x00,0) != -1) {
    write_uart_string("FOUND LMH0341!\r\n");   
  }  
  #endif
  
  #ifdef PLAT_AVNET
  if (i2c_read(0x54,0x00,0) != -1) {
    write_uart_string("FOUND DS25CP104!\r\n");   
  }
  #endif
}
  
  
void platform_display_menu() {
  int line = 0;
  while (line < PLAT_MENU_SIZE) write_uart_string(menu[line++].menu_text);  
  write_uart_string("Last Selected Mode:\r\n");
  write_uart_string(platform_mode_string);
}
  
void platform_process_serial() {
  int uart_val = read_uart_nonblock();   //Fairly certain there's some data here
  // switch (hextoint(uart_val)) {
    // case 0x1  :   cmd_i2c_read(); break;
    // case 0x2  :   cmd_i2c_write();break;
    // case 0x3  :   cmd_reg_read(); break;
    // case 0x4  :   cmd_reg_write();break;
    // case 0x5  :   i2c_scan(); break;
    // case 0x6  :   platform_serial_config_standalone();  break;
    
    // #ifndef PLAT_ML571
    // case 0x7  :   platform_serial_config_analogue_tpg();break;
    // case 0x8  :   platform_serial_config_analogue_rec();break;
    // #ifdef PLAT_INCLUDE_SDI_PASSTHROUGH
      // case 0x9  : platform_serial_config_sdi_passthrough(); break;
    // #endif
    // #ifdef PLAT_INCLUDE_SDI_SYNC
    // case 0x9  : platform_serial_config_sdi_tpg(); break;
    // case 0xA  : platform_serial_config_sdi_rec(); break;
    // #endif
    // #endif
    
    
    // #ifdef PLAT_INCLUDE_DUALFORMAT
      // case 0xB  : platform_serial_config_analogue_dualformat(); break;
    // #endif
    // default : write_uart_string("Unexpected Command!\r\n");
  // }
  int menuval = hextoint(uart_val);
  if ((menuval < PLAT_MENU_SIZE) & (menuval != 0) & (menuval != -1)) {
    #ifdef PLAT_ML571
    if ((menuval > 5) && (menuval < 0x0D)) platform_mode_string = menu[menuval].menu_text;
    #else
    if (menuval > 5) platform_mode_string = menu[menuval].menu_text;
    #endif
    void  (*item)() = menu[menuval].menu_item;
    item();
  } else {
    write_uart_string("Unexpected Command!\r\n");
  }
  
}

int mode = SYS_MODE_STANDALONE;
void platform_process_switches() {
  //Assuming we've hit the pushbutton condition
  int x = debug_getswitch();
  switch (x) {
    case (0x1)  :   //mode = SYS_MODE_STANDALONE;
                    platform_switch_config_standalone(); 
                    write_uart_string("Switch 0: configure Standalone\r\n");
                    break;
    #ifdef PLAT_ML571
    //Four modes for switch 1
    case (0x2)  :   write_uart_string("Switch 1: Configure ");                    
                    if ((*dbg_addr) & 0x80) {
                      write_uart_string("Analogue ");
                      if (mode == SYS_MODE_ANALOGUE_SYNC) {
                        write_uart_string("TPG & Reclock\r\n");
                        platform_switch_config_ana_free();
                      } else {
                        write_uart_string("Sync\r\n");
                        platform_switch_config_ana_sync();
                      }                      
                    } else {
                      write_uart_string("SDI sync TPG\r\n");
                      platform_switch_config_sdi_sync();
                    }                    
                    break;
    case (0x4)  :   write_uart_string("Switch 2: Configure ");
                    if ((*dbg_addr) & 0x80) {
                      write_uart_string("Analogue Dualformat\r\n");
                      platform_switch_config_ana_dual();
                    } else {
                      write_uart_string("SDI Dualformat\r\n");
                      platform_switch_config_sdi_dual();
                    }
                    break;

    #endif
    #ifdef PLAT_ALTERA
    
    case (0x2)  :   write_uart_string("Switch 1: Configure Analogue sync ");
                    if (mode == SYS_MODE_ANALOGUE_SYNC) {
                      write_uart_string("reclock\r\n");
                      platform_switch_config_ana_rec();
                    } else {
                      write_uart_string("TPG\r\n");
                      platform_switch_config_ana_sync();
                    }
                    break;
    
    case (0x4)  :   if (mode == SYS_MODE_PASSTHRU) {
                      write_uart_string("Switch 2: Configure Analogue sync dualformat");
                      platform_switch_config_ana_dual();
                    } else {
                      write_uart_string("Switch 2: Configure SDI Passthrough\r\n");
                      platform_switch_config_passthru();
                    }
                    break;
    #endif
    
    #ifdef PLAT_AVNET
    
    case (0x2)  :   write_uart_string("Switch 1: Configure ");                    
                    if ((*dbg_addr) & 0x80) {
                      write_uart_string("Analogue sync ");
                      if (mode == SYS_MODE_ANALOGUE_SYNC) {
                        write_uart_string("Reclock\r\n");
                        platform_switch_config_ana_rec();                      
                      } else {
                        write_uart_string("TPG\r\n");
                        platform_switch_config_ana_sync();
                      }
                    } else {
                      write_uart_string("SDI Sync ");
                      if (mode == SYS_MODE_SDI_SYNC) {
                        write_uart_string("Reclock\r\n");
                        platform_switch_config_sdi_rec();
                      } else {
                        write_uart_string("TPG\r\n");
                        platform_switch_config_sdi_sync();
                      }
                    }                    
                    break;
    case (0x4)  :   write_uart_string("Switch 2: Configure ");
                    if (mode == SYS_MODE_PASSTHRU) {                     
                      if ((*dbg_addr) & 0x80) {
                        write_uart_string("Analogue Dualformat\r\n");
                        platform_switch_config_ana_dual();
                      } else {
                        write_uart_string("SDI Dualformat\r\n");
                        platform_switch_config_sdi_dual();
                      }
                    } else {
                      write_uart_string("SDI Passthrough\r\n");
                      platform_switch_config_passthru();
                    }
                    
                    break;

    #endif
    case (0x8)  :   platform_increment_pattern();
    default     :   break;    

  }
  write_uart_string("Done\r\n");

}
  

void platform_initialize() {
  #ifdef PLAT_ML571
  #endif

  #ifdef PLAT_ALTERA
  #endif

  #ifdef PLAT_AVNET
    //Configure the DS25CP to provide the correct clocks
//    i2c_write(0x54,0x00,0x01,0);
    i2c_write(0x54,0x00,0x12,0);
    
    //FOR TEST ONLY:
    //configure DS25CP104 to disable some clock outputs:
    i2c_write(0x54,0x03,0x07,0);  //Set this to enable the RX and TX 
    i2c_write(0x57,0x30,0xC2,0);  //Shift LVDS sample point
    i2c_write(0x58,0x28,0x20,0);
  #endif
}

/*******************************************************/
/*Status & timer stuff                                                                             */
/*******************************************************/


void platform_update_status() {}

#ifdef PLAT_ML571
int debug_test_timer = 0;
#endif
static int toggle = 1;
static int toggle_timer = 0;
void platform_update_leds() {
  int leds = 0;
  // #if defined PLAT_ALTERA | defined PLAT_AVNET
  if (platform_timer(&toggle_timer,10)) toggle = (toggle + 1);
  
  // #endif
  
  //LED H : Reduced ICP1 Bandwidth
  if (genlock_icp1_status(0)) leds |= 0x80;        //LED H
  //LED G,F: Genlock No Lock, No Ref
  int genstatus = i2c_read(0x6E,0x01,0) & 0x07;
  if (genstatus & 0x01) leds |= 0x40;             //LED G
  if ((genstatus & 0x06) == 0x06) leds |= 0x20;   //LED F
  
  //LED E:  Descrambler Lock
  if (read_reg(0x03) & 0x01) leds |= 0x10;        //LED E
  
  //LED D: Clock sync on ML571
  #ifdef PLAT_ML571
  if (read_reg(0x20) & 0x8000) leds |= 0x08;    //LED D
  else leds |= 0x0800;
  #endif
  
  //LED C-A: Mode indication
  // switch (mode) {
    // case SYS_MODE_STANDALONE    : leds |= 0x01; break; //LED A
    // case SYS_MODE_ANALOGUE_TPG  : leds |= 0x02; break; //LED B
    // case SYS_MODE_SDI_TPG       : leds |= 0x04; break; //LED C
    
    // #ifdef PLAT_ML571
    // case SYS_MODE_ANALOGUE_REC  : leds |= 0x02;break;
    // case SYS_MODE_SDI_REC       : leds |= 0x04;break;
    // #else
    // case SYS_MODE_ANALOGUE_REC  : if (toggle) {leds |= 0x200;}break;
    // case SYS_MODE_SDI_REC       : if (toggle) {leds |= 0x400;}break;
    // #endif
  // }
  leds |= mode;
  *dbg_addr = leds;
  
  #ifdef PLAT_ML571
  //TX and RX LEDs Depending on mode and RX status.
  leds = 0;
  if (toggle & 0x1) leds |= 0x800000;
  else        leds |= 0x000800;
  //TX2 should be always available.
  //TX2 LED is on whenever the system is configured:
  if (mode) leds |= 0x000004;
  //If the descrambler is locked then illuminate the Green rx1 led, else the red
  if (read_reg(0x03) & 0x01) {
    leds |= 0x000002;
    //If the clocks are sync'd the TX2 output is valid
    if (read_reg(0x20) & 0x8000) leds |= 0x000001;
    else leds |= 0x001000;
  } else {
    leds |= 0x003000;
  }
  *(dbg_addr + 2) = leds;
  #endif
  
}

int platform_timer(int * timer, int timeout) {
  int tog = ((*timer) >> 31) & 0x01;
  int dbg_tog = ((*(dbg_addr + 1) ) & 0x01);
  if (tog != dbg_tog) {
    (*timer) = (dbg_tog << 31) | (((*timer) & 0x7FFFFFFF) + 1);
    if (((*timer) & 0x7FFFFFFF) == timeout) {
      (*timer) = (dbg_tog << 31) & 0x8000000;
      return 1;
    }  
  }
  return 0;
}

void platform_increment_pattern() {  
  static int pat_sel;
  write_reg_arr(0x1A,patterns[((++pat_sel)&0x000F)]);
}

/*******************************************************/
/*Serial based configurations                                                           */
/*******************************************************/

//Configure Standalone Mode.  Need to request format from user
void platform_serial_config_standalone() {
  int format;
  if ((format = get_format()) != -1) platform_config_standalone(format);
}

void platform_serial_config_ana_sync() {
  //Config with analogue sync - TPG Mode
  //For analogue sync'd testpattern generation.
  int format;
  #ifdef PLAT_ML571
    format = get_format();
  #else
    //Read format data from genlock
    format = read_reg(0x24) & 0x007F;
  #endif
  //If the format value is good then configure the system.
  if (checkformat(format)) {
    platform_config_ana_sync(format);
  } else {
    write_uart_string("Reference format invalid!\r\n");
  }  
}

void platform_serial_config_ana_dual() {
  //Need an input format and output format
  #ifdef PLAT_ML571
  write_uart_string("Enter analogue reference format:\r\n");
  int informat = get_format();
  #else
  //Read format data from genlock
  int informat = read_reg(0x24) & 0x007F;
  #endif
    
  write_uart_string("Enter output format:\r\n");
  int outformat = get_format();
  platform_config_ana_dual(informat,outformat);

}

#ifndef PLAT_ALTERA
void platform_serial_config_sdi_sync() {
  //Get format from SDI
  int format = read_reg(0x04);
  format = (format & 0x000F) | ((format >> 4) & 0x0070);  
  platform_config_sdi_sync(format);

}
void platform_serial_config_sdi_dual() {
  //Need an output format
  int informat = read_reg(0x04);
  informat = (informat & 0x000F) | ((informat >> 4) & 0x0070);  
  write_uart_string("Enter output format:\r\n");    
  int outformat = get_format();
  platform_config_sdi_dual(informat,outformat);

}
#endif
#ifdef PLAT_ML571
void platform_serial_config_ana_free() {  
  write_uart_string("Enter analogue reference format:\r\n");
  int format = get_format();
  platform_config_ana_free(format);
}
#endif


#ifndef PLAT_ML571
void platform_serial_config_ana_rec() {
  //For analogue sync'd SDI Reclock
  int format;
  //Read format data from genlock
  format = read_reg(0x24) & 0x007F;
  //If the format value is good then configure the system.
  if (checkformat(format)) {
    platform_config_ana_rec(format);
  } else {
    write_uart_string("Reference format invalid!\r\n");
  }

}
#ifdef PLAT_AVNET
void platform_serial_config_sdi_rec() {
  int format = read_reg(0x04);
  format = (format & 0x000F) | ((format >> 4) & 0x0070);    
  platform_config_sdi_rec(format);
}
#endif
void platform_serial_config_passthru() {
  platform_config_passthru();
}
#endif







/*******************************************************/
/*Switch based configurations                                                         */
/*******************************************************/

void platform_switch_config_standalone() {
  int format = (*dbg_addr) & 0x7F;
  write_uart_string(int_to_hex_string(format,2));
  if (checkformat(format)) platform_config_standalone(format);  
}

void platform_switch_config_ana_sync() {
  int format = -1;
  #ifdef PLAT_ML571
    format = (*dbg_addr) & 0x7F;
  #else
    format = read_reg(0x24) & 0x7F;  //Use the sync format
    // format = (format & 0x000F) | ((format >> 4) & 0x0070);    
  #endif
  if (checkformat(format)) platform_config_ana_sync(format);
}

void platform_switch_config_ana_dual() {
  #ifdef PLAT_ML571
  int informat = (*dbg_addr) & 0x7F;  
  #else
  int informat = read_reg(0x24) & 0x7F;
  #endif
  while (1) {
    volatile int status = *dbg_addr;
    *dbg_addr = status & 0xFF;
    if (debug_switch()) break;
  }
  int outformat = (*dbg_addr) & 0x7F;
  platform_config_ana_dual(informat, outformat);
}
#ifndef PLAT_ALTERA
void platform_switch_config_sdi_sync() {
  //Get Format from SDI
  int format = read_reg(0x04);
  format = (format & 0x000F) | ((format >> 4) & 0x0070);    
  if (checkformat(format)) platform_config_sdi_sync(format);
}
  
void platform_switch_config_sdi_dual() {  
  int informat = read_reg(0x04);
  informat = (informat & 0x000F) | ((informat >> 4) & 0x0070);    
  //Second format from switches
  int outformat = (*dbg_addr) & 0x7F;
  if (checkformat(outformat)) platform_config_sdi_dual(informat,outformat);
}
#endif
#ifdef PLAT_ML571
void platform_switch_config_ana_free() {
  int format = (*dbg_addr) & 0x7F;
  platform_config_ana_free(format);  
}
#endif
#ifndef PLAT_ML571
void platform_switch_config_ana_rec() {
  int format = -1;
  #ifdef PLAT_ML571
    format = (*dbg_addr) & 0x7F;
  #else
    format = read_reg(0x24) & 0x7F; //use the sync format
    // format = (format & 0x000F) | ((format >> 4) & 0x0070);    
  #endif
  if (checkformat(format)) platform_config_ana_rec(format);
}
#ifdef PLAT_AVNET
void platform_switch_config_sdi_rec() {
  //Get Format from SDI
  int format = read_reg(0x04);
  format = (format & 0x000F) | ((format >> 4) & 0x0070);    
  if (checkformat(format)) platform_config_sdi_rec(format);
}
#endif
void platform_switch_config_passthru() {
  platform_config_passthru();
}
#endif

/*******************************************************/
/*Shared configuration settings                                                       */
/*******************************************************/
void platform_config_standalone(int format) {
  mode = SYS_MODE_STANDALONE;
  //Enable the TPG
  write_reg_arr(0x11,0x0000 | PLAT_DP_BITS); 
  write_reg_arr(0x12,format & 0x000F);
  write_reg_arr(0x13,(format >> 4) & 0x0007);
  #ifdef PLAT_ML571
  write_reg_arr(0x23,0x0000);
  #else
  write_reg_arr(0x23,0x0002);
  #endif
  
  #ifdef PLAT_AVNET
  if (format & 0xF0) {
    write_reg_arr(0x21,0x0000);
//    i2c_write(0x54,0x00,0x01,0); //Select HD clock
    i2c_write(0x54,0x00,0x12,0); //Select HD clock
  } else {
    write_reg_arr(0x21,0x4000);    //Enable clock halving for SD
//    i2c_write(0x54,0x00,0x02,0);   //Select SD Clock
    i2c_write(0x54,0x00,0x22,0);   //Select SD Clock
  }
  #endif  

  #ifdef PLAT_ALTERA
  write_reg_arr(0x21,0x0000);  //Force clock select to toggle: fixes bug in Altera 
  #endif
  #ifndef PLAT_ML571
  write_reg_arr(0x21,0x8000);  //Select PLL clock in firmware.  
  #endif

  //Configure LMH1982
  genlock_config_standalone(format,0);  
}
void platform_config_ana_sync(int format) {
  mode = SYS_MODE_ANALOGUE_SYNC;
  //Enable the TPG
  #ifdef PLAT_ALTERA
  write_reg_arr(0x21,0x0000);  //Force clock select to toggle: fixes bug in Altera 
  #endif  
  #ifndef PLAT_ML571
  write_reg_arr(0x21,0x8000);  //Select PLL clock in firmware.  
  write_reg_arr(0x11,0x0000 | PLAT_DP_BITS); //use tpg
  write_reg_arr(0x23,0x01);   //genlock output timing
  #endif
  #ifdef PLAT_ML571  
  write_reg_arr(0x12,format & 0x0F);
  write_reg_arr(0x13,(format >> 4) & 0x0007);
  write_reg_arr(0x23,0x0001);
  #endif
  #ifdef PLAT_AVNET
  if (format & 0xF0) {
    write_reg_arr(0x21,0x0000);
    // i2c_write(0x54,0x00,0x01,0); //Select HD clock
    i2c_write(0x54,0x00,0x12,0); //Select HD clock    
  } else {
    write_reg_arr(0x21,0x4000);    //Enable clock halving for SD
//    i2c_write(0x54,0x00,0x02,0);   //Select SD Clock
    i2c_write(0x54,0x00,0x22,0);   //Select SD Clock
  }
  #endif  
  write_reg_arr(0x11,0x0000 | PLAT_DP_BITS); 
  i2c_write(0x6E,0x00, 0x20 | 0x40 | 0x80 | 0x03,0);    //Select REF A 
  i2c_write(0x6E,0x02,0x00,0);  //Override ref selection etc.
  genlock_config(format,0);
}
void platform_config_ana_dual(int informat, int outformat) {
  mode = SYS_MODE_ANALOGUE_DUALFORMAT;
    //Enable the TPG
  #ifdef PLAT_AVNET
  if (outformat & 0xF0) {
    write_reg_arr(0x21,0x0000);
    // i2c_write(0x54,0x00,0x01,0); //Select HD clock
    i2c_write(0x54,0x00,0x12,0); //Select HD clock    
  } else {
    write_reg_arr(0x21,0x4000);    //Enable clock halving for SD
//    i2c_write(0x54,0x00,0x02,0);   //Select SD Clock
    i2c_write(0x54,0x00,0x22,0);   //Select SD Clock
  }  
  #endif  

  write_reg_arr(0x13,(outformat >> 4) & 0x07);

  write_reg_arr(0x23,0x03);   //Use specified format
  write_reg_arr(0x11,0x0000 | PLAT_DP_BITS); 
  write_reg_arr(0x12,outformat & 0x0F);
  i2c_write(0x6E,0x00, 0x20 | 0x40 | 0x80 | 0x03,0);    //Select REF A 
  i2c_write(0x6E,0x02,0x00,0);  //Override ref selection etc.
  genlock_config_dualformat(informat,outformat,0,0);
  write_reg_arr(0x23,0x0002); //Allow timing to freerun once TOF is configured.
  
  #ifdef PLAT_ML571
  //Give the second PLL a chance to sync to the RX SDI, if it exists:
  platform_keypress();
  write_uart_string("Pausing for SDI input to stabilise...\r\n");
  int timeout = 0;
  while (1) {
    if (platform_timer(&timeout,80000)) break;
    if (platform_keypress()) break  ;
  }

  if ((informat & 0x0070 ) == 0x00)  write_reg_arr(0x13,(outformat >> 4) | 0x0300);    //Note set the reclock MGT to use PLL2, SD oversample mode 
  else write_reg_arr(0x13,(outformat >> 4) | 0x0100);    //Note set the reclock MGT to use PLL 2  
  int sdformat = read_reg(0x04);
  sdformat = (sdformat & 0x000F) | ((sdformat >> 4) & 0x00F0);
  genlock_config(sdformat,1);
  write_reg_arr(0x23,0x0002); 
  
  #endif
  
}
#ifndef PLAT_ALTERA
void platform_config_sdi_sync(int format) {
  mode = SYS_MODE_SDI_SYNC;
  //Enable the TPG
  #ifndef PLAT_ML571
  write_reg_arr(0x21,0x8000);
  #endif
  #ifdef PLAT_ML571  
  write_reg_arr(0x12,format & 0x0F);
  write_reg_arr(0x13,(format >> 4) & 0x0007);
  write_reg_arr(0x23,0x01);
  #endif
  #ifdef PLAT_AVNET
  if (format & 0xF0) {
    write_reg_arr(0x21,0x0000);
    // i2c_write(0x54,0x00,0x01,0); //Select HD clock
    i2c_write(0x54,0x00,0x12,0); //Select HD clock    
  } else {
    write_reg_arr(0x21,0x4000);    //Enable clock halving for SD
//    i2c_write(0x54,0x00,0x02,0);   //Select SD Clock
    i2c_write(0x54,0x00,0x22,0);   //Select SD Clock
  }
  write_reg_arr(0x23,0x03);
  write_reg_arr(0x12,format & 0x000F);
  write_reg_arr(0x13,(format & 0x00F0) >> 4);  
  #endif  
  write_reg_arr(0x11,0x0000 | PLAT_DP_BITS); 
  i2c_write(0x6E,0x00, 0x10 | 0x20 | 0x40 | 0x80 | 0x03,0);    //Select REF B
  i2c_write(0x6E,0x02,0x00,0);  //Override ref selection etc.
  genlock_config(format,0);
}
void platform_config_sdi_dual(int informat, int outformat) {
  mode = SYS_MODE_SDI_DUALFORMAT;
  write_reg_arr(0x12,outformat & 0x0F);
  #ifdef PLAT_AVNET
  if (outformat & 0xF0) {
    write_reg_arr(0x21,0x0000);
    // i2c_write(0x54,0x00,0x01,0); //Select HD clock
    i2c_write(0x54,0x00,0x12,0); //Select HD clock    
  } else {
    write_reg_arr(0x21,0x4000);    //Enable clock halving for SD
//    i2c_write(0x54,0x00,0x02,0);   //Select SD Clock
    i2c_write(0x54,0x00,0x22,0);   //Select SD Clock
  }
  write_reg_arr(0x23,0x0002);
  write_reg_arr(0x12,outformat & 0x000F);
  write_reg_arr(0x13,(outformat & 0x0070) >> 4);  
  #else
  write_reg_arr(0x21,0x8000); //Use PLL clock
  write_reg_arr(0x23,0x0001); //genlock output timing

  if ((informat & 0x0070 ) == 0x00)  write_reg_arr(0x13,(outformat >> 4) | 0x0300);    //Note set the reclock MGT to use PLL2, SD oversample mode 
  else write_reg_arr(0x13,(outformat >> 4) | 0x0100);    //Note set the reclock MGT to use PLL 2  
  
  #endif  
 
  write_reg_arr(0x11,0x0000 | PLAT_DP_BITS); //use tpg
  i2c_write(0x6E,0x00, 0x20 | 0x40 | 0x80 | 0x10 | 0x03,0);    //Select REF B
  i2c_write(0x6E,0x02,0x00,0);  //Override ref selection etc.
  genlock_config_dualformat(informat,outformat,0,0);
  #ifdef PLAT_ML571
  //Configure second PLL for reclock
  i2c_write(0x6E,0x00, 0x20 | 0x40 | 0x80 | 0x10 | 0x03,1);    //Select REF B
  i2c_write(0x6E,0x02,0x00,1);  //Override ref selection etc.
  genlock_config(informat,1);
  write_reg_arr(0x23,0x0000); //Allow timing to freerun once TOF is configured.
  #endif
  
  
}
#endif

#ifdef PLAT_ML571
void platform_config_ana_free(int format) {
  mode = SYS_MODE_ANA_FREE;
  //Configure Datapath
  write_reg_arr(0x12,format&0xF);
  if ((format & 0x0070 ) == 0x00)  write_reg_arr(0x13,(format >> 4) | 0x0300);    //Note set the reclock MGT to use PLL2, SD oversample mode 
  else write_reg_arr(0x13,(format >> 4) | 0x0100);    //Note set the reclock MGT to use PLL 2  
  write_reg_arr(0x23,0x0001); //Sync TPG to primary TOF pulse
  //Configure PLL1 based on analogue sync:
  i2c_write(0x6E,0x00, 0x20 | 0x40 | 0x80 | 0x03,0);      //Ref A
  genlock_config(format,0);   
  
  
  //Give the second PLL a chance to sync to the RX SDI, if it exists:
  platform_keypress();
  write_uart_string("Pausing for SDI input to stabilise...\r\n");
  int timeout = 0;
  while (1) {
    if (platform_timer(&timeout,80000)) break;
    if (platform_keypress()) break  ;
  }
  
  // i2c_write(0x6E,0x00,0x20 | 0x80 | 0x10 | 0x40 | 0x03,1); //Select REF B, no Genlock
  int informat = read_reg(0x04);
  informat = ((informat >> 4) & 0xF0) | (informat & 0x0F);
  if (checkformat(informat)) {
    i2c_write(0x6E,0x00, 0x20 | 0x40 | 0x80 | 0x10 | 0x03,1);    
//    informat = (informat & 0x0F) | ((informat >> 4) & 0x70);
    genlock_config(informat,1); 


  }
}
#endif

#ifndef PLAT_ML571
void platform_config_ana_rec(int format) {
  mode = SYS_MODE_ANALOGUE_REC;
  //Disable TPG
  #ifdef PLAT_ALTERA
  write_reg_arr(0x21,0x0000);  //Force clock select to toggle: fixes bug in Altera 
  #endif
  #ifndef PLAT_ML571
  write_reg_arr(0x21,0x8000);  //Select PLL clock in firmware.  
  write_reg_arr(0x11,0x0001);
  write_reg_arr(0x23,0x01);
  #endif
  #ifdef PLAT_AVNET
  if (format & 0xF0) {
    write_reg_arr(0x21,0x0000);
    // i2c_write(0x54,0x00,0x01,0); //Select HD clock
    i2c_write(0x54,0x00,0x12,0); //Select HD clock    
  } else {
    write_reg_arr(0x21,0x4000);    //Enable clock halving for SD
//    i2c_write(0x54,0x00,0x02,0);   //Select SD Clock
    i2c_write(0x54,0x00,0x22,0);   //Select SD Clock
  }
  #endif  
  i2c_write(0x6E,0x00, 0x20 | 0x40 | 0x80 | 0x03,0);    //Select REF A 
  i2c_write(0x6E,0x02,0x00,0);  //Override ref selection etc.
  genlock_config(format,0);
}

#ifdef PLAT_AVNET
void platform_config_sdi_rec(int format) {
  mode = SYS_MODE_SDI_REC;
  //Passthrough recovered SDI Video
  write_reg_arr(0x21,0x8000); //Use pll clock
  write_reg_arr(0x23,0x03);   //Use forced format, sync to genlock
  write_reg_arr(0x12,format & 0x000F);
  write_reg_arr(0x13,(format & 0x00F0) >> 4);
  if (format & 0xF0) {
    write_reg_arr(0x21,0x0000);
    // i2c_write(0x54,0x00,0x01,0); //Select HD clock
    i2c_write(0x54,0x00,0x12,0); //Select HD clock    
  } else {
    write_reg_arr(0x21,0x4000);    //Enable clock halving for SD
//    i2c_write(0x54,0x00,0x02,0);   //Select SD Clock
    i2c_write(0x54,0x00,0x22,0);   //Select SD Clock
  }
  i2c_write(0x6E,0x00, 0x10 | 0x20 | 0x40 | 0x80 | 0x03,0);    //Select REF B 
  i2c_write(0x6E,0x02,0x00,0);  //Override ref selection etc.
  genlock_config(format,0);
  write_reg_arr(0x11,0x0001); //passthrough
}
#endif
void platform_config_passthru() {
  mode = SYS_MODE_PASSTHRU;
  #ifndef PLAT_ML571
  write_reg_arr(0x21,0x0000); //Use recovered clock
  write_reg_arr(0x11,0x0001); //passthrough
  write_reg_arr(0x23,0x00);   //use rx timing etc.
  #endif  
  write_reg_arr(0x11,0x0002 | PLAT_DP_BITS); //Enable resynchronised output
  write_reg_arr(0x23,0x0000); //Use recovered timing etc.
  #ifdef PLAT_ALTERA
  write_reg_arr(0x21,0x0000); //Use SDI Clock
  #endif
  #ifdef PLAT_AVNET
  i2c_write(0x54,0x00,0x02,0);  //Configure Clock Mux
  write_reg_arr(0x21,0x4000); //Halve tx clock (since deserialiser clock is 2x)
  #endif
}
#endif

