// ******************************************************************************
//
// Filename: $RCSfile: i2c.c,v $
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
// I2C Interface Functions
// ******************************************************************************
// $Id: i2c.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: i2c.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.4  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************


#include "i2c.h"
#include "miniuart.h"

volatile int    * volatile const dbg_addr;

int status_ack;
int * ackStatus = &status_ack;

int i2c_io(int dev_addr, int dev_loc, int * data, int len, int rnw) {
  //Universal I2C IO Process.  Handle all modes of read and write
  
  //Set device address:
  i2c->iobuff = (dev_addr & 0x7F) << 1; //Write bit 0
  i2c->csr    = (I2C_CMD_STA | I2C_CMD_WR);
  //Wait for TIP to drop
  if (waitAck(ackStatus,I2C_ACK)) return *ackStatus;  //If we get nonzero e.g. error then return the error code
  
  //Write slave address:
  i2c->iobuff = dev_loc;
  i2c->csr     = (I2C_CMD_WR);
 
  if (waitAck(ackStatus,I2C_ACK)) return *ackStatus;  //If we get nonzero e.g. error then return the error code

  //Set device address again for read / repeated start
  if (rnw) {
    i2c->iobuff = ((dev_addr & 0x7F) << 1) | (rnw & 0x01); //Write bit = rnw
    i2c->csr    = (I2C_CMD_STA | I2C_CMD_WR);
    
    // Wait for TIP to drop
    if (waitAck(ackStatus,I2C_ACK)) return *ackStatus;  //If we get nonzero e.g. error then return the error code
  }
   
  //If we are reading from the device:
  int pos=0;
  while (pos < len) {
    if (rnw) {

      if (++pos == len ) {
        i2c->csr = (I2C_CMD_RD | I2C_CMD_NACK | I2C_CMD_STO);//Send NACK on last transfer
      } else {
        i2c->csr = (I2C_CMD_RD | I2C_CMD_ACK);   
      }
      
    } else {
     
      i2c->iobuff = data[pos];
      
      if ((++pos) == len) {
        i2c->csr    = (I2C_CMD_WR | I2C_CMD_STO | I2C_ACK);//At end of transfer write sto as well
      } else {
        i2c->csr    = (I2C_CMD_WR | I2C_CMD_ACK);               
      }
    }     
    //Wait for tip.  If we are at the end of the read cycle then do a nack?
    if (waitAck(ackStatus,((len == pos) & rnw))) return *ackStatus;  
    
    if (rnw) data[pos - 1] = i2c->iobuff;      
  }
  return 0; //In theory it all went fine?
}

int waitAck(int * status, int acknack) {
  // while (!(i2c->csr & 0x02)) {;}    //Wait for tip to rise
  
  int time = 0xFFF;                 //Timeout Loop
  while ( --time > 0) {

    if (!(i2c->csr & 0x02)) {       //Look for tip to drop
      if (((i2c->csr & 0x80) >> 7) == acknack)  {   //If it does look for the ack/nack status
        *status = I2C_SUCCESS;                      //If it's what we get return success
        return 0;    
      } else {      
        *status = I2C_FAIL_ACK;                     //Otherwise return fail
        i2c->csr = (I2C_CMD_STO);                   //On failure write a stop bit
        return 1;
      }
    }

  };
  i2c->csr = (I2C_CMD_STO);                   //On failure write a stop bit
  *status = I2C_FAIL_TIME;                          //Or return timeout
  return 1;
}

int i2c_read(int dev_addr, int dev_loc, int dev) {
  //Return a single result
  int result;
  if (dev != 0) *(dbg_addr + 1) = 0x01;   //If we are using the alternate device, switch here
  if (i2c_io(dev_addr,dev_loc,&result,1,1)) result = -1;
  if (dev != 0) *(dbg_addr + 1) = 0x00;   //Switch back if necessary
  return result;
  
} 

int i2c_write(int dev_addr,int dev_loc, int data, int dev) {
  if (dev != 0) *(dbg_addr + 1) = 0x01;   //If we are using the alternate device, switch here  
  if (i2c_io(dev_addr,dev_loc,&data,1,0)) data = -1;
  if (dev != 0) *(dbg_addr + 1) = 0x00;   //Switch back if necessary  
  return data;
}

void i2c_config() {
  // i2c->prer_h = 0x01;         //Set divisor MSB
  i2c->ctr    = 0x00;         //Disable to clear
  i2c->prer_l = 0x0A;         //Set divisor LSB
  i2c->prer_h = 0x01;
  i2c->ctr    = 0x80;         //Set enable, no interrupts
}

void i2c_scan() {
  int i;
  write_uart_string("Scanning: \r\n");
  for (i=0; i < 256; i++ ) {
    //write_uart_string("\r\n");
    // write_uart_string("\b\b");    
    if (i2c_read(i >> 1,0, i&0x01) != -1) {
      write_uart_string(int_to_hex_string(i >> 1,2));
      write_uart_string(":");
      write_uart_string(int_to_hex_string(i & 0x01,1));
      write_uart_string(": I2C Device found! \r\n");        
    }
  }
  write_uart_string("\r\nScan Complete!\r\n");
  // write_uart_string("\b\bScan Complete!\r\n");
}

void cmd_i2c_read() {
  write_uart_string("I2C Read\r\nEnter I2C Device Address: ");
  int i=0;
  int j=0;
  int k=0;
  while (j < 2) {
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0x0F)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("\r\nError in address.\r\n");
      return;
    }
  }
  int addr = i;
  write_uart_string("\r\nEnter I2C Reg Address: ");
  i=0;j=0;k=0;
  while (j < 2) {
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0x0F)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("\r\nError in address.\r\n");
      return;
    }
  }

  int dev = 0;
  #ifdef PLAT_ML571
  if (addr == 0x6F) {
    dev = 1;
    addr = 0x6E;
  }
  
  #endif
  
  volatile int readback = i2c_read(addr,i,dev);
  write_uart_string("\r\nAddress: ");
  write_uart_string(int_to_hex_string(i,2));
  write_uart_string(" Result: ");
  write_uart_string(int_to_hex_string(readback=i2c_read(addr,i,dev),2));
  
  write_uart_string(" \r\n");   //Note the extra space, for some reason without it the previous write doesn't work.
}   
 
void cmd_i2c_write() {
  write_uart_string("I2C Write\r\nEnter I2C Device Address: ");
  int i=0,j=0,k=0;
  while (j < 2) {
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0x0F)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("\r\nError in address.\r\n");
      return;
    }
  }
  int addr = i;
  write_uart_string("\r\nEnter I2C Reg Address: ");
  i=0;j=0;k=0;
  while (j < 2) {
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0x0F)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("\r\nError in address.\r\n");
      return;
    }
  }
  int loc = i;
  write_uart_string("\r\nEnter I2C Data: ");
  i=0;j=0;k=0;
  while (j < 2) {
    k = get_cmd();
    if (k != -1) {
      i = ((i << 4 ) | (k & 0x0F)) & 0xFF;
      write_uart_string("\b"); //Delete the prompt character
      write_uart_string(int_to_hex_string(k,1));
      j++;
    } else {
      write_uart_string("\r\nError in data.\r\n");
      return;
    }
    
  }
  
  int dev = 0;
  #ifdef PLAT_ML571
  if (addr == 0x6F) {
    dev = 1;
    addr = 0x6E;
  }
  
  #endif

  
  i2c_write(addr,loc,i,dev);
  if ((i2c_read(addr,loc,dev) & 0xFF) == (i & 0xFF)) {  
    write_uart_string("\r\n Write Succeeded!\r\n");
  } else {
    write_uart_string("\r\n Write Failed!\r\n");
  }
}
