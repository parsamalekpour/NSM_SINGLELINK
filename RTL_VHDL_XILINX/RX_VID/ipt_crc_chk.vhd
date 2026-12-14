-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_crc_chk.vhd,v $
-- Project: National Semiconductor Corp. SDI Development Platform
--
-- Copyright (c) 2007 Image Processing Techniques Ltd. www.imageproc.com.
--
-- This file is owned and controlled by Image Processing Techniques Ltd. and
-- must be used solely for design, simulation, implementation and creation of
-- design files used in conjunction with National Semiconductor Corp. devices
-- or technologies. Use in other designs is expressly prohibited and immediately
-- terminates the license to use this file.
--
-- This file is provided without any express or implied warranties, including,
-- but not limited to, the implied warranties of merchantability and fitness
-- for a particular purpose. It is not intended for use in life support
-- appliances, devices, or systems. Use in such applications is expressly
-- prohibited.
--
-- Image Processing Techniques Ltd. and National Semiconductor Corp. make no
-- guarantee or representation regarding the use of, or the results of the use
-- of, the software and documentation in terms of correctness, accuracy,
-- reliability, currentness, or otherwise; Reliance upon the results, software,
-- or documentation is solely at the users own risk.
--
-- $Revision: 1.2 $ $Date: 2008/11/28 18:32:41 $
--
-- Description:
-- Checks input video CRC.  Maintains a count of detected errors. 
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_crc_chk.vhd,v 1.2 2008/11/28 18:32:41 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_crc_chk.vhd,v $
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/11 13:42:32  justin.sibley
-- - Fixed timing for all formats
-- - Genlock operation correct
-- - Altera PLLs lock correctly
-- - Xilinx now meets timing
-- - Pulse bar broken
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

--! Use IEEE Library
LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

--! Input CRC Check Component

--! This module performs CRC checking on input HD/3G Video
ENTITY ipt_crc_chk IS
PORT
(
  vid_rst                    : IN  STD_LOGIC ;                      --! System master reset
  vid_clk                    : IN  STD_LOGIC ;                      --! SDI video input clock 74.25MHz
  vid_clk_en                 : IN  STD_LOGIC ;                      --! clock enable
  format                     : IN  STD_LOGIC_VECTOR(3 DOWNTO 0) ;   --! Format number
  vin                        : IN  STD_LOGIC_VECTOR(19 DOWNTO 0) ;  --! SDI video input
  present                    : IN  STD_LOGIC ;                      --! Valid signal present
  crcvid_rst                 : IN  STD_LOGIC ;                      --! Reset CRC error counter
  crc_cnt_inhibit            : IN  STD_LOGIC ;                      --! Prevent CRC error counter from incrementing  
  crc_good                   : OUT STD_LOGIC ;                      --! Flag to mark CRC good (e.g. checking is running);
  crccnt                     : OUT STD_LOGIC_VECTOR(14 DOWNTO 0)    --! CRC error counter output
) ;
END ipt_crc_chk ;

--! Architecture of ipt_crc_chk
ARCHITECTURE RTL OF ipt_crc_chk IS

  FUNCTION crc18gen(i, c     : STD_LOGIC_VECTOR) RETURN STD_LOGIC_VECTOR IS
    VARIABLE result          : STD_LOGIC_VECTOR(c'LENGTH-1 DOWNTO 0) ;  
  BEGIN
    result(0)                := c(10) ;                                 
    result(1)                := c(11) ;                                 
    result(2)                := c(12) ;                                 
    result(3)                := i(0) XOR c(0) XOR c(13) ;                   
    result(4)                := i(0) XOR i(1) XOR c(0) XOR c(1) XOR c(14) ;      
    result(5)                := i(1) XOR i(2) XOR c(1) XOR c(2) XOR c(15) ;      
    result(6)                := i(2) XOR i(3) XOR c(2) XOR c(3) XOR c(16) ;      
    result(7)                := i(3) XOR i(4) XOR c(3) XOR c(4) XOR c(17) ;      
    result(8)                := i(0) XOR i(4) XOR i(5) XOR c(0) XOR c(4) XOR c(5) ;
    result(9)                := i(1) XOR i(5) XOR i(6) XOR c(1) XOR c(5) XOR c(6) ;
    result(10)               := i(2) XOR i(6) XOR i(7) XOR c(2) XOR c(6) XOR c(7) ;
    result(11)               := i(3) XOR i(7) XOR i(8) XOR c(3) XOR c(7) XOR c(8) ;
    result(12)               := i(4) XOR i(8) XOR i(9) XOR c(4) XOR c(8) XOR c(9) ;
    result(13)               := i(5) XOR i(9) XOR c(5) XOR c(9) ;              
    result(14)               := i(6) XOR c(6) ;                           
    result(15)               := i(7) XOR c(7) ;                           
    result(16)               := i(8) XOR c(8) ;                           
    result(17)               := i(9) XOR c(9) ;                           
    RETURN result ;
  END crc18gen ;

  TYPE TRS_STATE_TYPE IS (TRS_IDLE,TRS_ZERO_1,TRS_ZERO_2,TRS_CODE,TRS_LINE_1,TRS_LINE_2,TRS_CRC_1,TRS_CRC_2) ;
  SIGNAL trsstate            : TRS_STATE_TYPE ;

  TYPE CRC_STATE_TYPE IS (IDLE,CALC,COMP1A,COMP2A,COMP1,COMP2) ;
  SIGNAL crcstate            : CRC_STATE_TYPE	;

  SIGNAL hcrc, crclsb, crcerr: STD_LOGIC ;
  SIGNAL yin, yd, cin, cd    : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
  SIGNAL ycrc, ccrc          : STD_LOGIC_VECTOR(17 DOWNTO 0) ;
  SIGNAL ccnt                : STD_LOGIC_VECTOR(14 DOWNTO 0) ;
  
  SIGNAL i_format            : STD_LOGIC_VECTOR(3 downto 0);
  SIGNAL i_present           : STD_LOGIC;

  SIGNAL i_crc_cnt_inhibit_meta : std_logic;
  SIGNAL i_crc_cnt_inhibit      : std_logic;
  

BEGIN
  --Register inhibit for clock cross
  PROCESS (vid_clk)
  BEGIN
    IF RISING_EDGE(vid_clk) THEN
      i_crc_cnt_inhibit_meta <= crc_cnt_inhibit;
      i_crc_cnt_inhibit <= i_crc_cnt_inhibit_meta;
    END IF;
  END PROCESS;

  --Register format and present for speed
  PROCESS (vid_clk)
  BEGIN
    IF RISING_EDGE(vid_clk) THEN
      i_format <= format;
      i_present <= present;
    END IF;
  END PROCESS;

  -- Video input 
  yin <= vin(19 DOWNTO 10) ;
  cin <= vin(9 DOWNTO 0) ;

  PROCESS (vid_clk)
  BEGIN
    IF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        yd <= yin ;
        cd <= cin ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Chroma TRS packet state machine
  PROCESS (vid_rst,vid_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      trsstate <= TRS_IDLE ;
    ELSIF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        CASE trsstate IS
          WHEN TRS_IDLE =>
            IF ( cin = "1111111111" ) THEN
              trsstate <= TRS_ZERO_1 ;
            ELSE
              trsstate <= TRS_IDLE ;
            END IF ;
          WHEN TRS_ZERO_1 =>
            IF ( cin = "0000000000" ) THEN
              trsstate <= TRS_ZERO_2 ;
            ELSE
              trsstate <= TRS_IDLE ;
            END IF ;
          WHEN TRS_ZERO_2 =>
            IF ( cin = "0000000000" ) THEN
              trsstate <= TRS_CODE ;
            ELSE
              trsstate <= TRS_IDLE ;
            END IF ;
          WHEN TRS_CODE =>
            IF ( cin(9) = '0' ) THEN
              trsstate <= TRS_IDLE ;
            ELSIF ( cin(6) = '1' ) THEN
              trsstate <= TRS_LINE_1 ;
            ELSE
              trsstate <= TRS_IDLE ;
            END IF ;
          WHEN TRS_LINE_1 =>
            trsstate <= TRS_LINE_2 ;
          WHEN TRS_LINE_2 =>
            trsstate <= TRS_CRC_1 ;
          WHEN TRS_CRC_1 =>
            trsstate <= TRS_CRC_2 ;
          WHEN TRS_CRC_2 =>
            trsstate <= TRS_IDLE ;
          WHEN OTHERS =>
            trsstate <= TRS_IDLE ;
        END CASE ;
      END IF;
    END IF ;
  END PROCESS ;


  -- CRC H-enable pulse & U/V select
  PROCESS (vid_rst,vid_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      hcrc <= '0' ;
    ELSIF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        IF ( trsstate = TRS_LINE_2 ) THEN
          hcrc <= '0' ;
        ELSIF ( trsstate = TRS_CODE ) AND ( cin(6) = '0' ) THEN 
          hcrc <= '1' ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Line-based CRC check state machine
  PROCESS (vid_rst,vid_clk)
  BEGIN
    IF ( vid_rst = '1' ) THEN
      crcstate <= IDLE ;
      ccrc <= (OTHERS => '0') ;
      ycrc <= (OTHERS => '0') ;
      crclsb <= '0' ;
      crcerr <= '0' ;
    ELSIF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        CASE crcstate IS
          WHEN IDLE =>
            ccrc <= (OTHERS => '0') ;
            ycrc <= (OTHERS => '0') ;
            crcerr <= '0' ;
            IF ( hcrc = '1' ) THEN
              crcstate <= CALC ;
            END IF ;
          WHEN CALC =>
            ccrc <= crc18gen(cd,ccrc) ;
            ycrc <= crc18gen(yd,ycrc) ;
            crcerr <= '0' ;
            IF ( hcrc = '0' ) THEN
              crcstate <= COMP1 ;
            END IF ;
          WHEN COMP1 =>
            IF ( cd /= ( NOT ccrc(8) & ccrc(8 DOWNTO 0) ) ) OR ( yd /= (NOT ycrc(8) & ycrc(8 DOWNTO 0) ) ) THEN
              crclsb <= '1' ;
            ELSE
              crclsb <= '0' ;
            END IF ;
            crcstate <= COMP2 ;
          WHEN COMP2 => 
            IF ( cd /= ( NOT ccrc(17) & ccrc(17 DOWNTO 9) ) ) OR ( yd /= ( NOT ycrc(17) & ycrc(17 DOWNTO 9) ) ) OR ( crclsb = '1' ) THEN
              crcerr <= '1';
              crc_good <= '0';
            ELSE
              crc_good <= '1';
              crcerr <= '0' ;
            END IF ;
            crcstate <= IDLE ;
          WHEN OTHERS =>
            crcstate <= IDLE ;
        END CASE ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Error counter
  -- PROCESS (vid_rst,vid_clk)
  PROCESS (vid_clk)
  BEGIN
    -- IF ( vid_rst = '1' ) THEN
      -- ccnt <= (OTHERS => '0') ;
    -- ELSIF RISING_EDGE(vid_clk) THEN
    IF (rising_edge(vid_clk)) THEN
      IF (vid_clk_en = '1') THEN
        IF ( crcvid_rst = '1' ) THEN
          ccnt <= (OTHERS => '0') ;
        ELSIF ( crcerr = '1' ) AND (i_crc_cnt_inhibit = '0') THEN
          ccnt <= ccnt + 1 ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  crccnt <= ccnt ;


-- All done
END RTL ;




