// ******************************************************************************
//
// Filename: $RCSfile: config_genlock.h,v $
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
// LMH1928 Genlock Configuration Functions - header
// ******************************************************************************
// $Id: config_genlock.h,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: config_genlock.h,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.4  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************

#ifndef CONFIG_GENLOCK_H

#define CONFIG_GENLOCK_H

int  genlock_config(int format, int dev);
int  genlock_config_tof(int format, int dev);
int  genlock_config_dualformat(int informat, int outformat, int dev, int quick);
int  getrate(int format);
void genlock_config_standalone(int format, int dev);
void print_genlock_status(int dev);
void genlock_config_pll3(int dev);
void genlock_open_icp1(int dev);
int  genlock_icp1_status();
// const unsigned int * genlock_tbl;

int genlock_table_toggle;

static const char icp1_lut[23];


#endif
