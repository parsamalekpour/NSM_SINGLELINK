// ******************************************************************************
//
// Filename: $RCSfile: reg.h,v $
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
// Video firmware register interface routines - header
// ******************************************************************************
// $Id: reg.h,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: reg.h,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.2  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************

#ifndef REG_H
#define REG_H

// volatile struct reg_struct *const reg;
// volatile int    *const reg_arr;

int write_reg(int * addr, int val);
int write_reg_arr(int addr, int val);
void cmd_reg_read();
void cmd_reg_write();

//volatile struct reg_struct  * volatile const reg ;
volatile int                * volatile const reg_arr;

int read_reg(int addr);
#endif
