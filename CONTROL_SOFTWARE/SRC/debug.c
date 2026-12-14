// ******************************************************************************
//
// Filename: $RCSfile: debug.c,v $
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
// Debug functions
// ******************************************************************************
// $Id: debug.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: debug.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.2  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************


#include "debug.h"

int debug_switch() {
  return (lastswitch = (((*dbg_addr) >> 8) & 0x0F));
}

int debug_getswitch() {
  if ((lastswitch & 0x0001) == 0x0001) {lastswitch = 0; return 1; }
  if ((lastswitch & 0x0002) == 0x0002) {lastswitch = 0; return 2; }
  if ((lastswitch & 0x0004) == 0x0004) {lastswitch = 0; return 4; }
  if ((lastswitch & 0x0008) == 0x0008) {lastswitch = 0; return 8; }
  return 0;
}
