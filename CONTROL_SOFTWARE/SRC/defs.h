// ******************************************************************************
//
// Filename: $RCSfile: defs.h,v $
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
// Defines
// ******************************************************************************
// $Id: defs.h,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: defs.h,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.3  2008/12/03 10:55:44  justin.sibley
// Fixed genlock and 720 P bugs
//
// Revision 1.2  2008/10/03 16:51:51  justin.sibley
// Update to support additional features
//
// Revision 1.1  2008/09/12 13:49:09  justin.sibley
// Initial Checkin of unified control software
//
// ******************************************************************************

#ifndef DEFS_H
#define DEFS_H


#ifdef PLAT_ML571
#define SYS_MODE_STANDALONE           0x0001
#define SYS_MODE_ANALOGUE_SYNC        0x0002
#define SYS_MODE_SDI_SYNC             0x0003
#define SYS_MODE_ANA_FREE             0x0004
#define SYS_MODE_ANALOGUE_DUALFORMAT  0x0100
#define SYS_MODE_SDI_DUALFORMAT       0x0200
#endif

#ifdef PLAT_ALTERA
#define SYS_MODE_STANDALONE           0x0001
#define SYS_MODE_ANALOGUE_SYNC        0x0002
#define SYS_MODE_ANALOGUE_REC         0x0003
#define SYS_MODE_ANALOGUE_DUALFORMAT  0x0004
#define SYS_MODE_PASSTHRU             0x0000
#endif

#ifdef PLAT_AVNET
#define SYS_MODE_STANDALONE           0x0001
#define SYS_MODE_ANALOGUE_SYNC        0x0002
#define SYS_MODE_ANALOGUE_REC         0x0003
#define SYS_MODE_SDI_SYNC             0x0004
#define SYS_MODE_SDI_REC              0x0005
#define SYS_MODE_ANALOGUE_DUALFORMAT  0x0006
#define SYS_MODE_SDI_DUALFORMAT       0x0007
#define SYS_MODE_PASSTHRU             0x0000

#endif

#endif
