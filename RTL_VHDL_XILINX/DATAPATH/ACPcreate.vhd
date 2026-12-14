-------------------------------------------------------------------------------
--
-- Filename: ACPcreate.vhd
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
-- Description:
-- This module creates Audio Control Packets for use in HD and 3G type A formats.
--
-------------------------------------------------------------------------------
-- $Id: ACPcreate.vhd,v 1.2 2008/11/20 18:00:34 justin.sibley Exp $
-- $Name: $
-- $Log: ACPcreate.vhd,v $
-- $Revision: 1.2 $ $Date: 2008/11/20 18:00:34 $
-- *** empty log message ***
--
-------------------------------------------------------------------------------

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

ENTITY ACPcreate IS
PORT
(
  rstN           :  IN STD_LOGIC ;                        -- global reset input
  vclk           :  IN STD_LOGIC ;                        -- Output video clock
  sd_hdN        : IN STD_LOGIC ;                        -- 0=HD, 1=SD
  atrig         :  IN STD_LOGIC ;                        -- H-start pulse to initiate packet creation
  vctrl         :  IN STD_LOGIC ;                        -- V-line for insertion
  audfrm         :  IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Audio frame count value
  acpgrp        :  IN STD_LOGIC_VECTOR(1 DOWNTO 0) ;      -- Number of audio group
  acprate        :  IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Rate value for group
  acpok          :  OUT STD_LOGIC ;                         -- ACP packet enable
  output        :  OUT  STD_LOGIC_VECTOR(9 DOWNTO 0)       -- ACP packet data
) ;  
END ENTITY ACPcreate ;


ARCHITECTURE RTL OF ACPcreate IS
  
  TYPE STATE_TYPE IS (IDLE,ADF1,ADF2,ADF3,DID,DBN,DC,AF,RATE,ACT,DELY,CSS,PAD1,PAD2) ;
  SIGNAL state  : STATE_TYPE ;

  SIGNAL parena, invena, csena, csdel  : STD_LOGIC ;
  SIGNAL p                            : STD_LOGIC ;
  SIGNAL ucnt                          : STD_LOGIC_VECTOR(2 DOWNTO 0) ;
  SIGNAL acp, par                      : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
  SIGNAL cs                            : STD_LOGIC_VECTOR(12 DOWNTO 0) ;

BEGIN

  -- Audio control packet state machine
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      acp    <= (OTHERS => '0');
      state <= IDLE ;
    ELSIF RISING_EDGE(vclk) THEN
      CASE state IS
        WHEN IDLE =>
          acp <= "0000000000" ;
          IF ( atrig = '1' AND vctrl = '1' AND sd_hdN = '0' ) THEN
            state <= ADF1 ;
          END IF ;
        WHEN ADF1 =>
          acp <= "0000000000" ;
          state <= ADF2 ;
        WHEN ADF2 =>
          acp <= "1111111111" ;
          state <= ADF3 ;
        WHEN ADF3 =>
          acp <= "1111111111" ;
          state <= DID ;
        WHEN DID =>
          acp <= ( "00111000" & NOT acpgrp ) ;
          state <= DBN ;
        WHEN DBN =>
          acp <= "1000000000" ;
          state <= DC ;
        WHEN DC =>
          acp <= "0100001011" ;
          state <= AF ;
        WHEN AF =>
          acp <= ( "10" & audfrm ) ;
          state <= RATE ;
        WHEN RATE =>
          acp <= ( "100000" & acprate ) ;
          state <= ACT ;
        WHEN ACT  =>
          acp <= "0000001111" ;
          state <= DELY ;
        WHEN DELY =>
          acp <= "0000000000" ;
          IF ( ucnt = "111" ) THEN
            state <= CSS ;
          END IF ;
        WHEN CSS =>
          acp <= "0000000000" ;
          state <= PAD1 ;
        WHEN PAD1 =>
          acp <= "0000000000" ;
          state  <= PAD2 ;
        WHEN PAD2 =>
          acp <= "0000000000" ;
          state  <= IDLE ;
        WHEN OTHERS =>
          acp <= "0000000000" ;
          state  <= IDLE ;
      END CASE ;
    END IF ;
  END PROCESS ;


  -- User Data Word counter
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( state = DELY ) THEN
        ucnt <= ucnt + '1' ;
      ELSE
        ucnt <= "000" ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Parity & invert bit control
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      parena <= '0' ;
      invena <= '0' ;
      csena  <= '0' ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( state = DID OR state = ACT ) THEN
        parena <= '1' ;
      ELSE
        parena <= '0' ;
      END IF;
      IF ( state = DELY OR state = CSS ) THEN
        invena <= '1' ;
      ELSE
        invena <= '0';
      END IF;
      IF ( state = DBN ) THEN
        csena <= '1' ;
      ELSIF ( state = CSS ) THEN
        csena <= '0' ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Parity generator
  p <= acp(7) XOR acp(6) XOR acp(5) XOR acp(4) XOR acp(3) XOR acp(2) XOR acp(1) XOR acp(0) ;

  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      par(7 DOWNTO 0) <= acp(7 DOWNTO 0) ;
      IF ( invena = '1' ) THEN
        par(9) <= NOT acp(8) ;
        par(8) <= acp(8) ;
      ELSIF ( parena = '1' ) THEN
        par(9) <= NOT p ;
        par(8) <= p ;
      ELSE
        par(9 DOWNTO 8) <= acp(9 DOWNTO 8) ;
      END IF;
    END IF;
  END PROCESS ;


  -- Checksum generator
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      cs <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( csena = '1' OR invena = '1' ) THEN
        cs <= cs + ( "0000" & par(8 DOWNTO 0) ) ;
      ELSE
        cs <= (OTHERS => '0') ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Output
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      csdel <= invena ;
      IF ( csdel = '1' AND invena = '0' ) THEN
        output <= ( NOT cs(8) & cs(8 DOWNTO 0) ) ;
      ELSE
        output <= par ;
      END IF;
    END IF ;
  END PROCESS ;


  -- ACP packet enable
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      acpok <= '0' ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( state = ADF3 ) THEN
        acpok <= '1' ;
      ELSIF ( state = IDLE ) THEN
        acpok <= '0' ;
      END IF ;
    END IF ;
  END PROCESS ;


-- Finshed
END RTL ;

