// ******************************************************************************
//
// Filename: $RCSfile: config_genlock.c,v $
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
// LMH1982 Genlock Configuration Routine
// ******************************************************************************
// $Id: config_genlock.c,v 1.1 2009/09/16 10:42:00 justin.sibley Exp $
// $Name: $
// $Log: config_genlock.c,v $
// Revision 1.1  2009/09/16 10:42:00  justin.sibley
// Checkin for audio software
//
// Revision 1.7  2009/01/07 11:38:07  justin.sibley
// *** empty log message ***
//
// ******************************************************************************

#include "config_genlock.h"
#include "i2c.h"
#include "miniuart.h"
#include "defs.h"
#include "debug.h"
#include "format_utils.h"
#include "reg.h"
#include "platform.h"

//Static lookup table for the LMH1982 Values:
//Structure:  All bits right aligned 
// Word 0:
// 31:16    --  FB DIV (13 bits)
// 15:0     --  PPL (13 bits)
//Word 1:
//31:28 -- REF DIV (2 bits)
//27:16  -- TOF LPFM (12 bits)
//15:4   -- TOF OFFSET (12 Bits)
//3:0  -- TOF CLK (1 bit) and HD Freq (2 bits)

#define GEN_FB_DIV(number)      (((*number) >> 16) & 0x1FFF)
#define GEN_PPL(number)         ((*number) & 0xFFFF)
#define GEN_REF_DIV(number)     (((*(number+1)) >> 28) & 0x03)
#define GEN_TOF_LPFM(number)    (((*(number+1))>>16) & 0xFFF)
#define GEN_TOF_OFFSET(number)  (((*(number+1))>>4)&0xFFF)
#define GEN_TOF_CLK(number)     (((*(number+1))>>2)&0x01)
#define GEN_HD_FREQ(number)     ((*(number+1))&0x03)

static const unsigned int genlock_tbl_orig[46] = {
  0x06C006C0	,  0x12711380	, //PAL I 50
  0x06B406B4	,  0x120D1060	, //NTSC I 60
  0x02D007BC	,  0x12EE0014	, //720 P 50
  0x0BBB0672	,  0x22EE0015	, //720 P 59
  0x02580672	,  0x12EE0014	, //720 P 60
  0x03E90ABE	,  0x14652325	, //1080 S 23
  0x03E80ABE	,  0x14652324	, //1080 S 24
  0x03C00A50	,  0x14652324	, //1080 I 50
  0x0FA40898	,  0x24652325	, //1080 I 59
  0x03200898	,  0x14652324	, //1080 I 60
  0x03E90ABE	,  0x14654645	, //1080 P 23
  0x03E80ABE	,  0x14654644	, //1080 P 24
  0x03C00A50	,  0x14654644	, //1080 P 25
  0x0FA40898	,  0x24654645	, //1080 P 29
  0x03200898	,  0x14654644	, //1080 P 30
  0x01E00A50	,  0x14654646	, //1080 P 50
  0x07D20898	,  0x24654647	, //1080 P 59
  0x01900898	,  0x14654646	, //1080 P 60
  0x0BBB101D	,  0x22EE0015	, //720 P 23
  0x05DC101D	,  0x12EE0014	, //720 P 24
  0x05A00F78	,  0x12EE0014	, //720 P 25
  0x17760CE4	,  0x52EE0015	, //720 P 29
  0x04B00CE4	,  0x12EE0014	  //720 P 30
};

static const unsigned int genlock_tbl_alan[46] = {
  //Revised Values from Alan Ocampo
  0x06C006C0	,  0x12711380	, //PAL I 50
  0x06B406B4	,  0x120D1060	, //NTSC I 60
  0x02D002D0	,  0x12EE2ED0	, //720 P 50
  0x0BBB0BBB	,  0x20960951	, //720 P 59
  0x02580258	,  0x12EE2ED0	, //720 P 60
  0x03E903E9	,  0x14652321	, //1080 S 23
  0x03E803E8	,  0x14652320	, //1080 S 24
  0x03C003C0	,  0x14652320	, //1080 I 50
  0x0FA40FA4	,  0x20E10701	, //1080 I 59
  0x03200320	,  0x14652320	, //1080 I 60
  0x03E903E9	,  0x14654641	, //1080 P 23
  0x03E803E8	,  0x14654640	, //1080 P 24
  0x03C003C0	,  0x14654640	, //1080 P 25
  0x0FA40FA4	,  0x20E10701	, //1080 P 29
  0x03200320	,  0x14654640	, //1080 P 30
  0x01E001E0	,  0x14654642	, //1080 P 50
  0x07D207D2	,  0x20E10703	, //1080 P 59
  0x01900190	,  0x14654642	, //1080 P 60
  0x0BBB0BBB	,  0x21771761	, //720 P 23
  0x05DC05DC	,  0x12EE2ED0	, //720 P 24
  0x05A005A0	,  0x12EE2ED0	, //720 P 25
  0x17761776	,  0x50960951	, //720 P 29
  0x04B004B0	,  0x10960950	  //720 P 30
};



static const char icp1_lut[23] = {8,8,3,14,3,5,5,4,19,4,5,5,4,19,4,2,9,3,15,8,8,29,7};


int icp1_open[2]  = {0,0};

int genlock_config(int format, int dev) {
 return genlock_config_dualformat(format,format,dev,0);
}
int genlock_config_tof(int format, int dev) {
  return genlock_config_dualformat(format,format,dev,1);
}

int tof_div_lut[8][8] = {
//    23       24        25        29       30        50       59        60   OUT
  {1   ,1000,960 ,4   ,800 ,480 ,2   ,400} ,    //23
  {1001,1   ,24  ,1001,4   ,12  ,1001,2}   ,    //24
  {1001,25  ,1   ,1001,5   ,1   ,1001,5}   ,    //25
  {5   ,1250,1200,1   ,1000,600 ,1   ,500} ,    //29    IN
  {1001,5   ,6   ,1001,1   ,3   ,1001,1}   ,    //30
  {1001,25  ,2   ,1001,5   ,1   ,1001,5}   ,    //50
  {5   ,2500,2400,2   ,2000,1200,1   ,1000},    //59 NB input 24/25 to output 59 invalid - numbers too large
  {1001,5   ,12  ,1001,2   ,6   ,1001,1}        //60
};

static int timer = 0;

int genlock_config_dualformat(int informat, int outformat, int dev, int quick) {
  *dbg_addr = 0;
  write_uart_string("\r\nConfiguring Genlock for PLL: ");
  write_uart_string(int_to_string(dev + 1));  
  write_uart_string("\r\n");

  //Configure PLLs
  const unsigned int * intable_ptr; // = genlock_tbl;  
  const unsigned int * outtable_ptr; // = genlock_tbl;  
  intable_ptr = genlock_tbl_alan;
  outtable_ptr = genlock_tbl_alan;

  unsigned int informat_number = printformat(informat);
  unsigned int outformat_number = printformat(outformat);

  intable_ptr += informat_number;  
  outtable_ptr += outformat_number;  

  //Set Default Charge Pump Values
  i2c_write(0x6E,0x06,0x0C,dev);  
  i2c_write(0x6E,0x13,0x9F,dev);  
  i2c_write(0x6E,0x14,0x22,dev);  
  
  /***********************************************
    | Select Output Clock:
    ***********************************************/
  //Set HD Freq - If in HD disable SD Clock
  #ifndef PLAT_ML571
  i2c_write(0x6E,0x08,(GEN_HD_FREQ(outtable_ptr) << 2) & 0x0C,dev);
  if ((outformat & 0x30) == 0x30) genlock_config_pll3(0);
  #else
    // i2c_write(0x6E,0x08,((((*table_ptr) << 2) & 0x0C) | 0x01 ),dev);    
  //If SD, set SD Freq, and HD HiZ
  //Note SD Clock only disabled for _both_ formats being HD to allow reclock to function.   
  
  int clk_bits = 0; 
  if ((informat & 0x70) == 0x00) clk_bits |= 1;    //If either input or output clock is SD then set SD Clock enable
  if ((outformat & 0x70) == 0x00) clk_bits |= 1;  
  //If the outformat requires a 74.17 clock then enable it
  if (outformat & 0x10) clk_bits |= 0x04;
  //otherwise if the outformat is SD then set a 74.17 clock if the input (reclock) format requires it.
  else if (((outformat  & 0x60) == 0x00) && (informat & 0x10)) clk_bits |= 0x04;
  
  
  
  i2c_write(0x6E,0x08,clk_bits,dev);
  #endif

  /***********************************************
    | Set TOF Output Format and REF input format
    ***********************************************/
  
  //SET PPL (and tof_clk)
  // i2c_write(0x6E,0x0B,GEN_PPL(outtable_ptr) & 0xFF,dev);
  // i2c_write(0x6E,0x0C,((GEN_PPL(outtable_ptr) >> 8) & 0xFF) | 0x00,dev);
  i2c_write(0x6E,0x0B,GEN_PPL(intable_ptr) & 0xFF,dev);
  i2c_write(0x6E,0x0C,((GEN_PPL(intable_ptr) >> 8) & 0xFF) | 0x00,dev);
    
  //Set TOF OFFSET 
  // i2c_write(0x6E,0x11,GEN_TOF_OFFSET(intable_ptr) & 0xFF, dev);
  // i2c_write(0x6E,0x12,(GEN_TOF_OFFSET(intable_ptr) >> 8) & 0x0F,dev);  
  i2c_write(0x6E,0x11,GEN_TOF_OFFSET(intable_ptr) & 0xFF, dev);
  i2c_write(0x6E,0x12,(GEN_TOF_OFFSET(intable_ptr) >> 8) & 0x0F,dev);  

  //Set TOF LPFM
  // i2c_write(0x6E,0x0D,GEN_TOF_LPFM(intable_ptr) & 0xFF, dev);
  // i2c_write(0x6E,0x0E,(GEN_TOF_LPFM(intable_ptr) >> 8) & 0x0F,dev);   
  i2c_write(0x6E,0x0D,GEN_TOF_LPFM(intable_ptr) & 0xFF, dev);
  i2c_write(0x6E,0x0E,(GEN_TOF_LPFM(intable_ptr) >> 8) & 0x0F,dev);   
  
  //Configure reference input:
  //SET FB_DIV
  i2c_write(0x6E,0x04,GEN_FB_DIV(intable_ptr) & 0xFF,dev);
  i2c_write(0x6E,0x05,(GEN_FB_DIV(intable_ptr) >> 8) & 0x1F,dev);
  
  //Set Ref DIV:
  i2c_write(0x6E,0x03,GEN_REF_DIV(intable_ptr),dev);
  
  //Set REF LPFM to value from original table
  i2c_write(0x6E,0x0F,((genlock_tbl_orig[informat_number+1])>>16),dev);
  i2c_write(0x6E,0x10,((genlock_tbl_orig[informat_number+1])>>24),dev);  
  
  //Set tof divider
  int div = 1;
  // if (informat != outformat) {
    // int informatrate = getrate(informat);
    // int outformatrate = getrate(outformat);
    // div = tof_div_lut[informatrate][outformatrate];
  // }
  i2c_write(0x6E,0x09,div & 0xFF,dev);
  i2c_write(0x6E,0x0A,(div >> 8) & 0x0F,dev);

  /***********************************************
    | Wait for Reference and clock Lock
    ***********************************************/
  
  //Wait for ref_lock, and clock ok bits to go high
  int status = 0;
  // while (debug_switch());
  // while (uart_avail()) {read_uart_nonblock();}

  int times = 3;
  int timestimer = 0;
  timer = 0;
  if (quick == 0) {
    write_uart_string("\r\nWaiting for Ref Valid/Clock Valid\r\n");
    // while ((status & 0x07) != 0x07) {
      // status = i2c_read(0x6E,0x01,dev);
      // if (platform_timer(&timer,20000)) {write_uart_string("Timeout\r\n"); break; } //Timeout if it doesn't lock
      // if (platform_keypress()) break; 
    // }
    //Look for several ref_valid pulses in a row, after a timeout
    while (times) {
      if (platform_timer(&timestimer,285)) {
        status = i2c_read(0x6E,0x01,dev);
        if ((status & 0x07) != 0x07) {
          if (times < 4) times++;
        } else {
          times--;
        }
      }
      if (platform_timer(&timer,80000)) {write_uart_string("Timeout\r\n"); break; } //Timeout if it doesn't lock
      if (platform_keypress()) break;
    }
  }
    
  //Wait for a TOF Pulse 
  // while (debug_switch());
  // while (uart_avail()) {read_uart_nonblock();}

  /***********************************************
    | Initialise TOF
    ***********************************************/  
  i2c_write(0x6E,0x0A,(0x80|((div >> 8) & 0x0F)),dev);  //Set EN_TOF_RST
  i2c_write(0x6E,0x0A,(0xA0|((div >> 8) & 0x0F)),dev);  //Set EN_TOF_RST  & TOF_INIT
  
  write_uart_string("\r\nWaiting for TOF Pulse...\r\n");
  
  // int tof = read_reg(0x24) ;
  // tof &= 0x0800;
  // int newtof = tof;
  int numtofs = 8;   //Delay for 10 TOF Pulses
  // timer = 0;
  timer = 0;
  while (numtofs) {
    // newtof = read_reg(0x24) & 0x0800;
    // if (tof != newtof) {
      // numtofs--;
      // write_uart_string(".");
    // }
    // tof = newtof;
    
    // if (platform_timer(&timer,90000)) {
      // write_uart_string("Timeout!\r\n");
      // break;
    // }
    if (platform_timer(&timer,3000)) {
      write_uart_string(".");
      timer = 0;
      numtofs--;
    }
    if (platform_keypress()) break;
  }
  
  i2c_write(0x6E,0x0A,((div >> 8) & 0x0F),dev);  //Set EN_TOF_RST
  
    
  /***********************************************
    | Reduce ICP1 Bandwidth 
    ***********************************************/  
  int i = 0;
  if (quick == 0) {
    write_uart_string("\r\nReducing PLL Charge Pumps\r\n");
    //Should be OK to reduce ICP1 value now.
    write_uart_string("Waiting a few seconds to reduce the ICP1 Bandwidth");

    // while (debug_switch());
    // while (uart_avail()) {read_uart_nonblock();}

    timer = 0;
    while (i != 0xFF) {
      if (platform_timer(&timer,3000)) {
        i = (i << 1 )| 0x01;
        write_uart('.');
      }
      if (platform_keypress()) break;
      *dbg_addr = i;
      
    }
    write_uart_string("\r\n");
    char icp1_value = icp1_lut[informat_number >> 1] | 0x80;
    i2c_write(0x6E,0x13,icp1_value,dev);
    icp1_open[dev] = 0;  
  };
  
  print_genlock_status(dev);
  return 1;
} 


void print_genlock_status(int dev) {
  //DEBUG Readback:
  
  // int temp = 0;
  // temp = i2c_read(0x6E,0x04,dev) | ((i2c_read(0x6E,0x05,dev) & 0x1F) << 8);
  // write_uart_string("Readback:\r\nFB_DIV:     ");
  // write_uart_string(int_to_string(temp));

  // temp = i2c_read(0x6E,0x03,dev) & 0x03;
  // write_uart_string("\r\nREF_DIV:             ");
  // write_uart_string(int_to_string(temp));

  // temp = i2c_read(0x6E,0x0B,dev) | ((i2c_read(0x6E,0x0C,dev) & 0x1F,dev) << 8);
  // write_uart_string("\r\nPixels Per Line:     ");
  // write_uart_string(int_to_string(temp));
  
  // temp = i2c_read(0x6E,0x0D,dev) | ((i2c_read(0x6E,0x0E,dev) & 0x0F) << 8);
  // write_uart_string("\r\nTOF Lines Per Frame: ");
  // write_uart_string(int_to_string(temp));
  
  // temp = i2c_read(0x6E,0x0F,dev) | ((i2c_read(0x6E,0x10,dev) & 0x0F) << 8);
  // write_uart_string("\r\nREF Lines Per Frame: ");
  // write_uart_string(int_to_string(temp));
  
  // temp = i2c_read(0x6E,0x11,dev) | ((i2c_read(0x6E,0x12,dev) & 0x0F) << 8);
  // write_uart_string("\r\nTOF Offset:          ");
  // write_uart_string(int_to_string(temp));
  
  
  // write_uart_string("\r\nTOF_clk :  ");
  // if (i2c_read(0x6E,0x0c,dev) & 0x20) {
    // temp = i2c_read(0x6E,0x08,dev) & 0x0C;
    // switch (temp) {
      // case 0x0 : write_uart_string("HD 74.25\r\n"); break;
      // case 0x4 : write_uart_string("HD 74.17\r\n"); break;
      // case 0x8 : write_uart_string("3G 148.5\r\n"); break;
      // case 0xC : write_uart_string("3G 148.35\r\n"); break;
    // };
  // }
  // else      write_uart_string("SD\r\n");
  
}  


void genlock_config_standalone(int format,int dev) {
  //Configure the LMH1982.
  //In this mode all that occurs is the genlock is disabled, and the required frequency selected.
  i2c_write(0x6E,0x00,0xA3,dev);  //Disable genlock etc.
  i2c_write(0x6E,0x02,0x00,dev);  //Override ref selection etc.

  //Initialise 148.35 if necessary
  #ifndef PLAT_ML571
  if ((format & 0x30) == 0x30) genlock_config_pll3(0);
  #endif

  //Set Default values for FB DIV
  i2c_write(0x6E,0x04,0xB4,dev);
  i2c_write(0x6E,0x05,0x06,dev);  
    
  switch (format & 0xF0){
    #ifdef PLAT_ML571    
    case 0x00 : i2c_write(0x6E,0x08,0x01,dev);break;//SD 67.5
    case 0x10 : i2c_write(0x6E,0x08,0x04,dev);break;//74.176
    case 0x20 : i2c_write(0x6E,0x08,0x00,dev);break;//74.25
    case 0x30 : i2c_write(0x6E,0x08,0x04,dev);break;//74.176  - for 3G/1.001
    case 0x40 : i2c_write(0x6E,0x08,0x00,dev);break;//74.25    - for 3G
    #else
    case 0x00 : i2c_write(0x6E,0x08,0x00,dev);break;//SD 27
    case 0x10 : i2c_write(0x6E,0x08,0x04,dev);break;//74.176
    case 0x20 : i2c_write(0x6E,0x08,0x00,dev);break;//74.25
    case 0x30 : i2c_write(0x6E,0x08,0x0C,dev);break;//3G /1.001 
    case 0x40 : i2c_write(0x6E,0x08,0x08,dev);break;//3G 
    #endif
  }
}

void genlock_config_pll3(int dev) {
  i2c_write(0x6E,0x04,0x01,dev);
  i2c_write(0x6E,0x05,0x00,dev);
  i2c_write(0x6E,0x09,0x01,dev);
  i2c_write(0x6E,0x0A,0x80,dev);  //Set TOF_RST
  i2c_write(0x6E,0x0F,0x01,dev);
  i2c_write(0x6E,0x10,0x00,dev);
  int i=0xF; while (--i) {;}   //Wait a few clocks
  i2c_write(0x6E,0x0A,0x00,dev);  //Clear TOF_RST
}


void genlock_open_icp1(int dev) {
  //static int timer;
  static int lost_count[2];
  static int timers[2];
  //Implement some hysteresis here.  If the lock is reported as lost for 10 ms then reset
  if (icp1_open[dev] == 0) {
    if (platform_timer((timers + dev),5)) {  
      #ifdef PLAT_ML571
      if ((i2c_read(0x6E,0x01,dev) & 0x07) != 0x07) {
      #else
      int status = read_reg(0x24) >> dev;   //Read in status, shift down one for second PLL.
      if ((status & 0x05) != 0x00) {
      #endif      
        if (++lost_count[dev] == 100) {                
          write_uart_string("Reference lock lost or not detected, opening ICP1 Bandwidth\r\nPLL: ");
          write_uart_string(int_to_string(dev+1));
          write_uart_string("\r\n");
          i2c_write(0x6E,0x13,0x9F,dev);
          icp1_open[dev] = 1; 
        }    
      } else {
        lost_count[dev] = 0;
      }
    }
  }
  
}

int genlock_icp1_status(int dev) {
  return icp1_open[dev] != 1;
}
 
int getrate (int format) {
  switch (format & 0x0F) {
    case (0x4) :                            //1080S24
    case (0x7) : return (format & 0x10) ?  0 : 1;

    case (0x0) :                            //PAL I50
    case (0x5) :                            //720P50
    case (0x8) : return 2;                 //1080I50

    case (0x1) :                            //NTSCI60
    case (0x6) :                            //1080I60
    case (0x9) : return (format & 0x10) ?  3 : 4;                   //1080P30

    case (0x2) :                             //720P50
    case (0xA) : return 5;                   //1080P50

    case (0x3) :                            //720P60
    case (0xB) : return (format & 0x10) ?  6 :  7;//1080P60
  }
  return 1; //Fail, shouldn't be able to get here!
}
