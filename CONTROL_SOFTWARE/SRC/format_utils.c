// ******************************************************************************
//
// Filename: $RCSfile: format_utils.c,v $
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
// Video format utilities
// ******************************************************************************
// $Id: format_utils.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: format_utils.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.6  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************

#include "miniuart.h"
#include "format_utils.h"

#ifndef PLAT_ML571
char * format_menu = "\
Select Video Format:\r\n\
SD:         00:PAL      01:NTSC\r\n\
HD: P 720   1C:23.98Hz  2C:24 Hz\r\n\
HD: P 720   2D:25Hz     1E:29.97 Hz   2E:30Hz\r\n\
HD: P 720   22:50Hz     13:59 Hz      23:60Hz\r\n\
HD: S 1080  14:23.98Hz  24:24 Hz\r\n\
HD: I 1080  25:50Hz     16:59 Hz      26:60Hz\r\n\
HD: P 1080  17:23.98Hz  27:24Hz\r\n\
HD: P 1080  28:25 Hz    19:29.97Hz    29:30Hz\r\n\
3G: P 1080  4A:50 Hz    3B:59.94Hz    4B:60Hz\r\n";
#else
char * format_menu = "\
Select Video Format:\r\n\
SD:         00:PAL      01:NTSC\r\n\
HD: P 720   22:50Hz     13:59 Hz      23:60Hz\r\n\
HD: S 1080  14:23.98Hz  24:24 Hz\r\n\
HD: I 1080  25:50Hz     16:59 Hz      26:60Hz\r\n\
HD: P 1080  17:23.98Hz  27:24Hz\r\n\
HD: P 1080  28:25 Hz    19:29.97Hz    29:30Hz\r\n\
3G: P 1080  4A:50 Hz    3B:59.94Hz    4B:60Hz\r\n";
#endif


int get_format() {
  write_uart_string(format_menu);

  int i=0,j=0,k=0;
  while (j < 2) { 
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0x0F)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("\r\nError.\r\n");
      return -1;
    }
  }
  if (checkformat(i)) {    
    write_uart_string("Selected Format: ");
    printformat(i);
    write_uart_string("\r\n");
    return i;
  } else {
    write_uart_string("Invalid Format!\r\n");
  }
  return -1;
}
  
int printformat(int format){
  if (checkformat(format)) {
    // write_uart_string("Using format: ");
    switch (format) {  
      case 0x00  :   write_uart_string("PAL  I50\r\n");return 0x00;
      case 0x01  :   write_uart_string("NTSC I59\r\n");return 0x02;
      case 0x22  :   write_uart_string("720  P50\r\n");return 0x04;
      case 0x13  :   write_uart_string("720  P59\r\n");return 0x06;
      case 0x23  :   write_uart_string("720  P60\r\n");return 0x08;      
      case 0x14  :   write_uart_string("1080 S23\r\n");return 0x0A;
      case 0x24  :   write_uart_string("1080 S24\r\n");return 0x0C;
      case 0x25  :   write_uart_string("1080 I50\r\n");return 0x0E;
      case 0x16  :   write_uart_string("1080 I59\r\n");return 0x10;
      case 0x26  :   write_uart_string("1080 I60\r\n");return 0x12;
      case 0x17  :   write_uart_string("1080 P23\r\n");return 0x14;
      case 0x27  :   write_uart_string("1080 P24\r\n");return 0x16;
      case 0x28  :   write_uart_string("1080 P25\r\n");return 0x18;
      case 0x19  :   write_uart_string("1080 P29\r\n");return 0x1A;
      case 0x29  :   write_uart_string("1080 P30\r\n");return 0x1C;
      case 0x4A  :   write_uart_string("1080 P50\r\n");return 0x1E;
      case 0x3B  :   write_uart_string("1080 P59\r\n");return 0x20;
      case 0x4B  :   write_uart_string("1080 P60\r\n");return 0x22;
      #ifndef PLAT_ML571
      case 0x1C  :   write_uart_string("720  P23\r\n");return 0x24;
      case 0x2C  :   write_uart_string("720  P24\r\n");return 0x26;
      case 0x2D  :   write_uart_string("720  P25\r\n");return 0x28;
      case 0x1E  :   write_uart_string("720  P29\r\n");return 0x2A;
      case 0x2E  :   write_uart_string("720  P30\r\n");return 0x2C;      
      #endif
    };
    // default    :   write_uart_string("Unknown format, giving up");
                   // write_uart_string(int_to_hex_string(format,2));
                   // write_uart_string(" \r\n");return;
  } 
  write_uart_string("Unknown format\r\n");
  return -1;
  // write_uart_string(int_to_hex_string(format,2));
  // write_uart_string(" \r\n");return;
}

int checkformat(int format) {
  
  int freq = (format & 0xF0) >> 4;
  if (freq > 4) return 0;
  format = format & 0x0F;
  
  if (freq) { //If not in SD Frequency.
    if ((freq == 1) || (freq == 2)) {
      if ((format == 3) || (format == 4) || (format == 6) || (format == 7) || (format == 9)) return 1;
      #ifndef PLAT_ML571
      if ((format == 0x0C) || (format == 0x0E)) return 1;
      #endif
    } 
    
    if (freq == 2) {
      if ((format == 2) || (format == 5) || (format == 8)) return 1;
      #ifndef PLAT_ML571
      if (format == 0x0D) return 1;
      #endif      
    }
    
    if ((freq == 3) & (format == 0xB)) return 1;
    if ((freq == 4) & ((format == 0x0A) || (format == 0x0B))) return 1;
    
    
    return 0;
  }
  if (format & 0x0E) return 0;    //Anything other than 0 or 1 is incorrect
  return 1;
}
