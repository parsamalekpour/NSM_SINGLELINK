// ******************************************************************************
//
// Filename: $RCSfile: i2c.h,v $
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
// I2C Interface functions - header
// ******************************************************************************
// $Id: i2c.h,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: i2c.h,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.3  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************

#include "miniuart.h"

#ifndef I2C_H

#define I2C_H

struct i2c_struct {
  unsigned int volatile prer_l;   //clock prescale low byte       0
  unsigned int volatile prer_h;   //clock prescale high byte     1
  unsigned int volatile ctr   ;   //control register                 2
  unsigned int volatile iobuff;   //transmit register                3
  unsigned int volatile csr    ;  //command/status register     4
};

volatile struct i2c_struct * volatile const i2c;

int i2c_waitAck(int * status, int acknack);
int i2c_write    (int addr, int dev_loc, int data, int dev ) ;
int i2c_read(int dev_addr, int dev_loc, int dev ) ;
void i2c_config();
void i2c_scan();

int i2c_io(int dev_addr, int dev_loc, int * data, int len, int rnw);
int waitAck(int * status, int acknack);

void cmd_i2c_read();
void cmd_i2c_write();


#define I2C_CMD_STA   0x80
#define I2C_CMD_STO   0x40
#define I2C_CMD_RD    0x20
#define I2C_CMD_WR    0x10
#define I2C_CMD_ACK   0x00
#define I2C_CMD_NACK  0x08

#define I2C_SUCCESS   0x00
#define I2C_FAIL_ACK  0x01
//#define I2C_FAIL_DATA 0x02
#define I2C_FAIL_TIME 0x02

#define I2C_ACK       0x00
#define I2C_NACK      0x01



#endif
