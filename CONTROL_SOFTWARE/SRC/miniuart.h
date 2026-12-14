// ******************************************************************************
//
// Filename: $RCSfile: miniuart.h,v $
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
// UART Functions - header
// ******************************************************************************
// $Id: miniuart.h,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: miniuart.h,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.2  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************
#ifndef MINIUART_H

#define MINIUART_H

struct uart_struct {
  unsigned int volatile iobuff;   //IO Buffer or Divisor LSB                      
  unsigned int volatile sreg;   //status register
};


volatile struct uart_struct * volatile const uart;


void write_uart(int val);   //Write data to uart.  Will stall if tx buffer is full
void write_uart_string( volatile char * string);  //Write a string of data to the uart
int uart_space();           //Check for space in UART
int uart_avail();
int read_uart();
int read_uart_nonblock();	//Read from uart, doesn't wait for availability.
volatile char * int_to_hex_string(int val,int len ); //Utility to turn int into string
volatile char * int_to_string(int val);  //Return number as string
int hextoint(int i);
int get_cmd();
// void do_pb_if();
// void do_leds(); 

volatile char hex_temp[12]; 

#endif
