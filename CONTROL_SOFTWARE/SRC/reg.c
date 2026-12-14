// ******************************************************************************
//
// Filename: $RCSfile: reg.c,v $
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
// Video firmware register interface routines
// ******************************************************************************
// $Id: reg.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: reg.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.2  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************
#include "reg.h"
#include "miniuart.h"

int read_reg(int addr) {
  return reg_arr[addr & 0xFF] & 0xFFFF;
}

int write_reg_arr(int addr,int val) {
  //Do a write + validate to the register array
  reg_arr[addr & 0xFF] = val & 0xFFFF;
  return reg_arr[addr & 0xFF] == (val & 0xFFFF);
}

int write_reg(int * addr, int val) {
  //Do write and validate to specific reg address 
  *addr = val & 0xFFFF;
  return *addr == (val & 0xFFFF);
}

void cmd_reg_read() {
  write_uart_string("Register Read\r\nEnter Register Address: ");
  int i=0;
  int j=0;
  int k;
  while (j < 2) {
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0x0F)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("Error in address.\r\n");
      return;
    }
  }
  volatile int readback = read_reg(i);
  write_uart_string("\r\nAddress: ");
  write_uart_string( int_to_hex_string(i,2));
  write_uart_string(" Result: ");  
  write_uart_string(int_to_hex_string(readback = read_reg(i),4));  
  write_uart_string(" \r\n"); //Note the extra space, for some reason without it the previous write doesn't work.
}   

void cmd_reg_write() {
  write_uart_string("Register Write\r\nEnter Register Address: ");
  int i=0,j=0,k,l=0;
  while (j < 2) {
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0xF)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character      
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("Error in address.\r\n");
      return;
    }
  }
  
  write_uart_string("\r\nEnter Data: ");
  j=0;
  while (j < 4) {
    k = get_cmd();
    if (k != -1) {
      l = (l << 4 ) | k;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("Error in data.\r\n");
      return;
    }
  }

  write_reg_arr(i,l);
  if ((read_reg(i&0xFF) & 0xFFFF) == (l&0xFFFF)) {
    write_uart_string(" Write Succeeded!\r\n");
  } else {
    write_uart_string(" Write Failed!\r\n");
  }
}

