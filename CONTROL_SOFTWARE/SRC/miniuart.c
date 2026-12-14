// ******************************************************************************
//
// Filename: $RCSfile: miniuart.c,v $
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
// UART Control functions
// ******************************************************************************
// $Id: miniuart.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: miniuart.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.2  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************

#include "miniuart.h"
#include "debug.h"
#include "reg.h"

#define COND_PB  (PB_VALUE = (((*dbg_addr) >> 8) & 0x0F))
#define PB_0     ((PB_VALUE & 0x0001) == 0x0001)
#define PB_1     ((PB_VALUE & 0x0002) == 0x0002)
#define PB_2     ((PB_VALUE & 0x0004) == 0x0004)
#define PB_3     ((PB_VALUE & 0x0008) == 0x0008)

static volatile int PB_VALUE;

#ifdef PLAT_ALTERA
int altera_uart_en = 0;
#endif

void write_uart_string(volatile char * string) {
  //char * thestring = string;
  while ((*string) != 0x00) {
    write_uart(*(string++));
  }
}

int read_uart() {
  while (uart_avail() == 0) {;}   //Note potential infinite loop - will poll UART for data indefinitely
  return read_uart_nonblock();
}

int read_uart_nonblock() {
  if (uart_avail()) return  uart->iobuff & 0xFF;     //Mask off any stray bits
  return -1;
}

int uart_avail() {                //Check to see if data is available
  #ifdef PLAT_ALTERA
    if ((uart->sreg & 0x02) == 0x02) {
      altera_uart_en = 1;
    } 
  #endif
  return ((uart->sreg & 0x02) == 0x02) ;


}

void write_uart( int val) {
  #ifdef PLAT_ALTERA
    //For the altera platform, only write data if the serial mode has been enabled.  This prevents the system from
    //stalling because the uart buffer has filled up.
    if (!altera_uart_en) return;
  #endif  
  uart_space();       //wait for space
  uart->iobuff = val & 0xFF;
}
  
int uart_space() {
  while ((uart->sreg & 0x01) ==  0x00) {;}
  return 1;
}



volatile char * int_to_hex_string(int val, int len) {
  hex_temp[11] = 0;                    //Put in null terminator at end of string
  
  unsigned int mask = 0x0000000F;              //Create single byte mask
  unsigned int pos;                            //Position counter
  volatile char * current = hex_temp + 10;                   //Pointer to current character
  for (pos = 0; pos < len; pos++ ) {             //Loop down length of string
    *current = (val & mask) >> (4*pos);
     if (*current > 0x09) *current += 0x07;     //Jiggery pokery to set the correct values to print
    *current-- += 0x30;
    mask = mask << 4;                          //Update the mask for the next value
  }
  // write_uart_string("itohs: Returning string: ");
  // write_uart_string(hex_temp+11-len);
  // write_uart_string("\r\n");
  
  return hex_temp+11-len;                 //Return start point of string
}
  

volatile char * int_to_string(int val) {
  //Assume that the compiler is better at optimising than me!
  volatile char * pos = &(hex_temp[10]);
  if (val == 0) {
    *pos = 0x30;
    return pos;
  }
  while (val > 0) {
    *(pos--) = (val % 10) + 0x30;
    val = val / 10;
  }
  // write_uart_string("itos: Returning string: ");
  // write_uart_string(pos+1);
  // write_uart_string("\r\n");
 
  
  return pos+1;
  
}

int hextoint(int i) {
  volatile int result = -1;
  switch(i) {                                         //Return result code.
    case 0x30 : result = 0x0; break;
    case 0x31 : result = 0x1; break;
    case 0x32 : result = 0x2; break;
    case 0x33 : result = 0x3; break;
    case 0x34 : result = 0x4; break;
    case 0x35 : result = 0x5; break;
    case 0x36 : result = 0x6; break;
    case 0x37 : result = 0x7; break;
    case 0x38 : result = 0x8; break;
    case 0x39 : result = 0x9; break;
    case 0x61 :  //result = 0xA;
    case 0x41 : result = 0xA; break;
    case 0x62 :  //result = 0xB;
    case 0x42 : result = 0xB; break;
    case 0x63 :  //result = 0xC;
    case 0x43 : result = 0xC; break;
    case 0x64 :  //result = 0xD;
    case 0x44 : result = 0xD; break;
    case 0x65 :  //result = 0xE;
    case 0x45 : result = 0xE; break;
    case 0x66 :  //result = 0xF;
    case 0x46 : result = 0xF;   break;

  }
  return result;
  
}

int get_cmd() {
  int i=-1,j,k=0;
  write_uart_string(" ");
  while (1) {                                         //Main loop, wait for command
    for (j = 0; j < 0xFFF; j++) {                     //Delay loop
      i = read_uart_nonblock();                       //Check for IO
      if (i != -1) return hextoint(i);                //Exit delay loop if found
    
      //Pushbutton commands:
      // if (COND_PB) do_pb_if();
      // do_leds();
    }

    switch (k++ & 0x03) {                           //Otherwise update display cursor
      // case 0x0 : {write_uart_string("\b|");  *dbg_addr = 0x81;break;}
      // case 0x1 : {write_uart_string("\b/");  *dbg_addr = 0x42;break;}
      // case 0x2 : {write_uart_string("\b-");  *dbg_addr = 0x24;break;}
      // case 0x3 : {write_uart_string("\b\\"); *dbg_addr = 0x18;break;}
      // default  : {write_uart_string("\b*");  *dbg_addr = 0x99;break;}
      case 0x0 : {write_uart_string("\b|");  break;}
      case 0x1 : {write_uart_string("\b/");  break;}
      case 0x2 : {write_uart_string("\b-");  break;}
      case 0x3 : {write_uart_string("\b\\"); break;}
      default  : {write_uart_string("\b*");  break;}
    }


  }
  
}
// int led_toggle = 0;

// int patterns[16] = {
  // 0x0000, //Default, 100% Bars    
  // 0x0001, //Sweep                          
  // 0x0002, //Black                            
  // 0x0012, //Pathological
  // 0x0022, //Y Valid Ramp
  // 0x0032, //YUV Full Range Ramp
  // 0x0003, //Pulse/Bar
  // 0x0004, //RP219 - 2A
  // 0x1004, //RP219 - 2B
  // 0x2004, //RP219 - 2C
  // 0x3004, //RP219 - 2D
  // 0x4004, //RP219 - 3B + 2A
  // 0x5004, //RP219 - 3B + 2B
  // 0x6004, //RP219 - 3B + 2C
  // 0x7004, //RP219 - 3B + 2D
  // 0x0005  //SMPTE Bars
// };

// static int pb_mode;
// void do_pb_if() {
  // int format = (*dbg_addr & 0x00EF);
  // static int pat_sel = 0;
  // // int switches = (*dbg_addr) >> 8;
  // if (PB_0 ) {
    // // Standalone
    // write_uart_string("Button 0:Standalone\r\n");
    // write_reg_arr(0x12,(format & 0x000F));          //Set Format
    // write_reg_arr(0x13,(format & 0x00F0) >> 4);     //Set Frequency
    // write_reg_arr(0x11,0x0000);                     //Enable TPG
    // write_reg_arr(0x23,0x00);                       //Set to standalone pb_mode      
    // genlock_config_standalone(format);
    // pb_mode = 1;
  // } else if (PB_1) {
      // // Analogue Sync TPG
      // write_reg_arr(0x23,0x0003);   //Enable analogue sync
      // write_reg_arr(0x11,0x0000);   //Enable TPG
      // write_reg_arr(0x12,(format & 0x000F));
      // write_reg_arr(0x13,(format >> 4) & 0x0007);
      // genlock_config_analogue_sync(format);
    // if (pb_mode != 2) {
      // write_uart_string("Button 1:Analogue Sync TPG\r\n");
      // pb_mode = 2;
    // } else {
      // write_uart_string("Button 1:Analogue Sync SDI Reclock\r\n");
      // pb_mode = 3;
      // write_reg_arr(0x11,0x0001);
    // }
  // } else if (PB_2) {
    // write_reg_arr(0x23,0x0001);       //Select SDI Timing sync
    // write_reg_arr(0x11,0x0000);
    // write_reg_arr(0x12,(format & 0x000F));
    // write_reg_arr(0x13,(format >> 4) & 0x0007);
    // genlock_config_sdi_sync(format);
    // if (pb_mode != 4) {
      // write_uart_string("Button 2:SDI Sync TPG\r\n");
      // pb_mode = 4;
    // } else {
      // write_uart_string("Button 2:SDI Sync Reclock\r\n");
      // pb_mode =5;
      // write_reg_arr(0x11,0x0001);
    // } 
  // } else if (PB_3) {
    // // Change Test Pattern:
    // // if (++pat_sel == 9) pat_sel = 0;
    // write_reg_arr(0x1A,patterns[((++pat_sel)&0x000F)]);
  // }
  // // Set SD Clock HiZ when dip switch is set  
  // if (*dbg_addr & 0x80) {
    // i2c_write(0x6E,0x08,(i2c_read(0x6E,0x08) | 0x02));
  // } else {
    // i2c_write(0x6E,0x08,(i2c_read(0x6E,0x08) & 0xFD));
  // }
  
// }
 
// void do_leds() { 
  // led_toggle = ~led_toggle;
  
  // int bits = 0;
  // bits = (led_toggle & 0x80);
  // if (i2c_read(0x63,0x01) & 0x01) bits = bits | 0x20;
  // if (read_reg(0x03) & 0x03) bits = bits | 0x10;
  // if (read_reg(0x20) & 0x8000) {
    // bits = bits | 0x08;
  // } else {
    // bits = bits | 0x0800;
  // }
  // switch (pb_mode) {
    // case 1 : bits = bits | 0x0001; break;
    // case 2 : bits = bits | 0x0002; break;
    // case 3 : bits = bits | 0x0200; break;
    // case 4 : bits = bits | 0x0004; break;
    // case 5 : bits = bits | 0x0400; break;
    // default : break;
  // }
  // *dbg_addr = bits;
// }

