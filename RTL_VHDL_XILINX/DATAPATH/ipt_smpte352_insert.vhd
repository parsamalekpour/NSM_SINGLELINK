-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_smpte352_insert.vhd,v $
--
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
-- $Revision: 1.4 $ $Date: 2009/10/09 16:09:20 $
--
-- Description:
-- This module generates SMPTE 352 'payload ID' ANC packets.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_smpte352_insert.vhd,v 1.4 2009/10/09 16:09:20 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_smpte352_insert.vhd,v $
-- Revision 1.4  2009/10/09 16:09:20  justin.sibley
-- *** empty log message ***
--
-----------------------------------------------

--! Use IEEE Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

--! Use Project Defines
LIBRARY work ;
USE work.ipt_include.ALL ;

--! Inserts SMPTE352 Packet into ancillary data space
ENTITY ipt_smpte352_insert IS
PORT
(
  rstN            : IN STD_LOGIC ;                        --! System reset
  vclk            : IN STD_LOGIC ;                        --! Video clock
  vclken          : IN STD_LOGIC ;                        --! Video clock enable
  clkfrq          : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Input video clock frequency
  format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     --! Input video format bus
  insert          : IN STD_LOGIC ;                        --! Enable packet insertion
  smpte352_tim    : IN STD_LOGIC ;                        --! Pulse to start packet insertion
  smpte352_ins    : IN STD_LOGIC_VECTOR(15 DOWNTO 0) ;    --! SMPTE 352 bytes 3,4 for insertion
  vin             : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    --! Video input bus
  vout            : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Video with SMPTE 352 inserted
) ;
END ipt_smpte352_insert ;

--! Architecture of ipt_smpte352_insert
ARCHITECTURE RTL OF ipt_smpte352_insert IS

  TYPE SMPTE352_INSERT_TYPE_HD IS (IDLE,HD_HDR_1,HD_HDR_2,HD_HDR_3,HD_DID,HD_SDID,HD_DCNT,HD_BYTE_1,HD_BYTE_2,HD_BYTE_3,HD_BYTE_4,HD_CSUM);
  TYPE SMPTE352_INSERT_TYPE_SD IS (IDLE,SD_HDR_1,SD_HDR_2,SD_SDID_DC,SD_BYTE_12,SD_BYTE_34,SD_CSUM) ;
  SIGNAL hdstate           : SMPTE352_INSERT_TYPE_HD ;
  SIGNAL sdstate           : SMPTE352_INSERT_TYPE_SD ;
  
  SIGNAL p1, p2, p3, p4    : STD_LOGIC ;
  SIGNAL dcnt              : STD_LOGIC_VECTOR(2 DOWNTO 0) ;
  SIGNAL byte1, byte2      : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL byte3, byte4      : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL csum              : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
  SIGNAL hdvout            : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL sdvout            : STD_LOGIC_VECTOR(19 DOWNTO 0);
  

BEGIN

  -- Decide the value for bytes 1,2 depending on format & clock rate
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE format IS
          WHEN I576_50 =>
            byte1 <= X"81" ;
            byte2 <= X"05" ;
          WHEN I486_60 =>
            byte1 <= X"81" ;
            byte2 <= X"06" ;
          WHEN P720_24 =>
            byte1 <= X"84" ;
            IF ( clkfrq = CLK_74_176 ) THEN
              byte2 <= X"42" ;
            ELSE
              byte2 <= X"43" ;
            END IF ;
          WHEN P720_25 =>
            byte1 <= X"84" ;
            byte2 <= X"45" ;
          WHEN P720_30 =>
            byte1 <= X"84" ;
            IF ( clkfrq = CLK_74_176 ) THEN
              byte2 <= X"46" ;
            ELSE
              byte2 <= X"47" ;
            END IF ;
          WHEN P720_50 =>
            byte1 <= X"84" ;
            byte2 <= X"49" ;
          WHEN P720_60 =>
            byte1 <= X"84" ;
            IF ( clkfrq = CLK_74_176 ) THEN
              byte2 <= X"4A" ;
            ELSE
              byte2 <= X"4B" ;
            END IF ;
          WHEN S1080_24 =>
            byte1 <= X"85" ;
            IF ( clkfrq = CLK_74_176 ) THEN
              byte2 <= X"42" ;
            ELSE
              byte2 <= X"43" ;
            END IF ;
          WHEN I1080_50 =>
            byte1 <= X"85" ;
            byte2 <= X"05" ;
          WHEN I1080_60 =>
            byte1 <= X"85" ;
            IF ( clkfrq = CLK_74_176 ) THEN
              byte2 <= X"06" ;
            ELSE
              byte2 <= X"07" ;
            END IF ;
          WHEN P1080_24 =>
            byte1 <= X"85" ;
            IF ( clkfrq = CLK_74_176 ) THEN
              byte2 <= X"C2" ;
            ELSE
              byte2 <= X"C3" ;
            END IF ;
          WHEN P1080_25 =>
            byte1 <= X"85" ;
            byte2 <= X"C5" ;
          WHEN P1080_30 =>
            byte1 <= X"85" ;
            IF ( clkfrq = CLK_74_176 ) THEN
              byte2 <= X"C6" ;
            ELSE
              byte2 <= X"C7" ;
            END IF ;
          WHEN P1080_50 =>
            byte1 <= X"89" ;
            byte2 <= X"C9" ;
          WHEN P1080_60 =>
            byte1 <= X"89" ;
            IF ( clkfrq = CLK_148_35 ) THEN
              byte2 <= X"CA" ;
            ELSE
              byte2 <= X"CB" ;
            END IF ;
          WHEN OTHERS =>
            byte1 <= X"81" ;
            byte2 <= X"05" ;
        END CASE ;
      END IF;
    END IF ;
  END PROCESS ;

  byte3 <= smpte352_ins(7 DOWNTO 0) ;
  byte4 <= smpte352_ins(15 DOWNTO 8) ;

 
  -- SMPTE 352 Insert Data Packet state machine
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      hdstate <= IDLE ;
      hdvout <= ( "0001000000" & "1000000000" ) ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE hdstate IS
          WHEN IDLE =>
            hdvout <= vin ;
            IF ( insert = '1' AND smpte352_tim = '1' ) THEN    -- HD ANC packet encode
              hdstate <= HD_HDR_1 ;
            END IF ;
          WHEN HD_HDR_1 =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( "0000000000" & "0000000000" ) ;
            ELSE
              hdvout <= ( "0000000000" & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_HDR_2 ;
          WHEN HD_HDR_2 =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( "1111111111" & "1111111111" ) ;
            ELSE
              hdvout <= ( "1111111111" & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_HDR_3 ;
          WHEN HD_HDR_3 =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( "1111111111" & "1111111111" ) ;
            ELSE
              hdvout <= ( "1111111111" & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_DID ;
          WHEN HD_DID =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( "1001000001" & "1001000001" ) ;
            ELSE
              hdvout <= ( "1001000001" & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_SDID ;
          WHEN HD_SDID =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( "0100000001" & "0100000001" ) ;
            ELSE
              hdvout <= ( "0100000001" & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_DCNT ;
          WHEN HD_DCNT =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( "0100000100" & "0100000100" ) ;
            ELSE
              hdvout <= ( "0100000100" & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_BYTE_1 ;
          WHEN HD_BYTE_1 =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( NOT p1 & p1 & byte1 & NOT p1 & p1 & byte1 ) ;
            ELSE
              hdvout <= ( NOT p1 & p1 & byte1 & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_BYTE_2 ;
          WHEN HD_BYTE_2 =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( NOT p2 & p2 & byte2 & NOT p2 & p2 & byte2 ) ;
            ELSE
              hdvout <= ( NOT p2 & p2 & byte2 & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_BYTE_3 ;
          WHEN HD_BYTE_3 =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( NOT p3 & p3 & byte3 & NOT p3 & p3 & byte3 ) ;
            ELSE
              hdvout <= ( NOT p3 & p3 & byte3 & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_BYTE_4 ;
          WHEN HD_BYTE_4 =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( NOT p4 & p4 & byte4 & NOT p4 & p4 & byte4 ) ;
            ELSE
              hdvout <= ( NOT p4 & p4 & byte4 & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= HD_CSUM ;
          WHEN HD_CSUM =>
            IF ( format = P1080_60 OR format = P1080_50 ) THEN
              hdvout <= ( NOT csum(8) & csum(8 DOWNTO 0) & NOT csum(8) & csum(8 DOWNTO 0) ) ;
            ELSE
              hdvout <= ( NOT csum(8) & csum(8 DOWNTO 0) & vin(9 DOWNTO 0) ) ;
            END IF ;
            hdstate <= IDLE ;
          WHEN OTHERS =>
            hdvout <= ( "0001000000" & "1000000000" ) ;
            hdstate <= IDLE ;
        END CASE;
      END IF;
    END IF;
  END PROCESS;
  
  
  -- SMPTE 352 Insert Data Packet state machine
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      sdstate <= IDLE ;
      sdvout <= ( "0001000000" & "1000000000" ) ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN      
        CASE sdstate IS
          WHEN IDLE =>
            sdvout <= vin ;
            IF ( insert = '1' AND smpte352_tim = '1' ) THEN    -- HD ANC packet encode
              sdstate <= SD_HDR_1 ;
            END IF ;
          -- SD sdstate machine (type A)
          WHEN SD_HDR_1 =>
            sdvout <= "11111111110000000000" ;
            sdstate <= SD_HDR_2 ;
          WHEN SD_HDR_2 =>
            sdvout <= "10010000011111111111" ;
            sdstate <= SD_SDID_DC ;
          WHEN SD_SDID_DC =>
            sdvout <= "01000001000100000001" ;
            sdstate <= SD_BYTE_12 ;
          WHEN SD_BYTE_12 =>
            sdvout <= ( NOT p2 & p2 & byte2 & NOT p1 & p1 & byte1 ) ;
            sdstate <= SD_BYTE_34 ;
          WHEN SD_BYTE_34 =>
            sdvout <= ( NOT p4 & p4 & byte4 & NOT p3 & p3 & byte3 ) ;
            sdstate <= SD_CSUM ;
          WHEN SD_CSUM =>
            sdvout <= ( "0001000000" & NOT csum(8) & csum(8 DOWNTO 0) ) ;
            sdstate <= IDLE ;
          WHEN OTHERS =>
            sdvout <= ( "0001000000" & "1000000000" ) ;
            sdstate <= IDLE ;
        END CASE ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Output data mux
  PROCESS ( format, sdvout, hdvout )
  BEGIN
    IF ( format = I486_60 OR format = I576_50 ) THEN
      vout <= sdvout ;
    ELSE
      vout <= hdvout ;
    END IF ;
  END PROCESS ;

  
  -- Calculate the parity bits
  PROCESS (vclk)
  BEGIN
    IF (rising_edge(vclk)) THEN
      IF (vclken = '1') THEN
        p1 <= byte1(7) XOR byte1(6) XOR byte1(5) XOR byte1(4) XOR byte1(3) XOR byte1(2) XOR byte1(1) XOR byte1(0) ;
        p2 <= byte2(7) XOR byte2(6) XOR byte2(5) XOR byte2(4) XOR byte2(3) XOR byte2(2) XOR byte2(1) XOR byte2(0) ;
        p3 <= byte3(7) XOR byte3(6) XOR byte3(5) XOR byte3(4) XOR byte3(3) XOR byte3(2) XOR byte3(1) XOR byte3(0) ;
        p4 <= byte4(7) XOR byte4(6) XOR byte4(5) XOR byte4(4) XOR byte4(3) XOR byte4(2) XOR byte4(1) XOR byte4(0) ;
      END IF;
    END IF;
  END PROCESS ;


  -- Calculate the checksum
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      dcnt <= "000" ;
      csum <= "000000000" ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( smpte352_tim = '1' AND dcnt = "000" ) THEN
          dcnt <= "001" ;
        ELSIF ( dcnt /= "000" ) THEN
          dcnt <= dcnt + "001" ;
        END IF ;

        IF ( smpte352_tim = '1' AND dcnt = "000" ) THEN
          csum <= "001000110" ;
        ELSIF ( dcnt = "001" ) THEN
          csum <= csum + ( p1 & byte1 ) ;
        ELSIF ( dcnt = "010" ) THEN
          csum <= csum + ( p2 & byte2 ) ;
        ELSIF ( dcnt = "011" ) THEN
          csum <= csum + ( p3 & byte3 ) ;
        ELSIF ( dcnt = "100" ) THEN
          csum <= csum + ( p4 & byte4 ) ;
        END IF ;
      END IF ;
    END IF;
  END PROCESS ;

      
-- Done
END RTL ;

