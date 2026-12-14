-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_smpte352_extract.vhd,v $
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
-- $Revision: 1.4 $ $Date: 2010/11/29 11:48:05 $
--
-- Description:
-- Extracts data from SMPTE352 VPID packets in incoming video.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_smpte352_extract.vhd,v 1.4 2010/11/29 11:48:05 justin.sibley Exp $
-- $Name: 1.3 $
-- $Log: ipt_smpte352_extract.vhd,v $
-- Revision 1.4  2010/11/29 11:48:05  justin.sibley
-- Clock enable RX datapath
--
-- Revision 1.3  2009/10/09 16:09:22  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/07 19:27:15  justin.sibley
-- Fixed lots of stuff:
--  - Genlock now functions correctly
--  - Create RAM modules for audio and missing testpattern, these should now work
--  - Cleaned up lots of video timing issues
--  - Fixed some timing problems with Xilinx Code
--  - Tidied up datapath / cleaned up video timing and delays
--  - Added TRS and Pattern timing flags
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

--! Use IEEE Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

--! This module extracts data from the SMPTE352 packet if present.

ENTITY ipt_smpte352_extract IS
PORT
(
  rstN            : IN STD_LOGIC ;                         --! System reset
  vclk            : IN STD_LOGIC ;                         --! Video clock
  vclken          : IN STD_LOGIC ;                         --! Video clock enable
  present          : IN STD_LOGIC ;                        --! Input video present
  format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      --! Input video format bus
  vtrs            : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;      --! Input TRS
  vdata            : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    --! Input video bus
  smpte352_ext    : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) ;    --! SMPTE 352 bytes 1,2,3,4
  smpte352_det    : OUT STD_LOGIC                          --! SMPTE 352 packet detected
) ;
END ipt_smpte352_extract ;

--! Architecture of ipt_smpte352_extract

ARCHITECTURE RTL OF ipt_smpte352_extract IS

  TYPE SMPTE352_HD_DECODE_TYPE IS (HD_IDLE,HD_HDR_1,HD_HDR_2,HD_DID,HD_SDID,HD_DCNT,HD_BYTE_1,HD_BYTE_2,HD_BYTE_3,HD_BYTE_4,HD_DONE);
  TYPE SMPTE352_SD_DECODE_TYPE IS (SD_IDLE,SD_HDR_A1,SD_HDR_A2,SD_BYTE_A1,SD_BYTE_A2,SD_HDR_B1,SD_HDR_B2,SD_HDR_B3,SD_BYTE_B1,SD_BYTE_B2,SD_DONE) ;

  SIGNAL hdstate : SMPTE352_HD_DECODE_TYPE ;
  SIGNAL sdstate : SMPTE352_SD_DECODE_TYPE ;

  SIGNAL delv, pdet                  : STD_LOGIC ;
  SIGNAL hdbyte1, hdbyte2, hdbyte3, hdbyte4  : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL sdbyte1, sdbyte2, sdbyte3, sdbyte4  : STD_LOGIC_VECTOR(7 DOWNTO 0) ;

  SIGNAL vdata_ones : std_logic_vector(1 downto 0);
  SIGNAL vdata_zero : std_logic_vector(1 downto 0);
  
  SIGNAL vdata_did : std_logic_vector(1 downto 0);
  SIGNAL vdata_sdid : std_logic_vector(1 downto 0);
  SIGNAL vdata_dcnt : std_logic_vector(1 downto 0);
  
  SIGNAL vdata_Dly : std_logic_vector(19 downto 0);
  

BEGIN

  process (vclk) begin
    if (rising_edge(vclk)) Then

      if (vclken = '1' ) then
        vdata_dly <= vdata;

        if (vdata(19 downto 10) = "0000000000") then
          vdata_zero(1) <= '1';
        else 
          vdata_zero(1) <= '0';
        end if;
        if (vdata(9 downto 0) = "0000000000") then
          vdata_zero(0) <= '1';
        else 
          vdata_zero(0) <= '0';
        end if;
        
        if (vdata(19 downto 10) = "1111111111") then
          vdata_ones(1) <= '1';
        else 
          vdata_ones(1) <= '0';
        end if;
        if (vdata(9 downto 0) = "1111111111") then
          vdata_ones(0) <= '1';
        else 
          vdata_ones(0) <= '0';
        end if;
        
        if (vdata(19 downto 10) = "1001000001") then
          vdata_did(1) <= '1';
        else 
          vdata_did(1) <= '0';
        end if;
        if (vdata(9 downto 0) = "1001000001") then
          vdata_did(0) <= '1';
        else 
          vdata_did(0) <= '0';
        end if;

        if (vdata(19 downto 10) = "0100000001") then
          vdata_sdid(1) <= '1';
        else 
          vdata_sdid(1) <= '0';
        end if;
        if (vdata(9 downto 0) = "0100000001") then
          vdata_sdid(0) <= '1';
        else 
          vdata_sdid(0) <= '0';
        end if;

        if (vdata(19 downto 10) = "0100000100") then
          vdata_dcnt(1) <= '1';
        else 
          vdata_dcnt(1) <= '0';
        end if;
        if (vdata(9 downto 0) = "0100000100") then
          vdata_dcnt(0) <= '1';
        else 
          vdata_dcnt(0) <= '0';
        end if;
      end if;
    end if;
  end process;

  -- Audio Data Packet state machine
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      hdstate <= HD_IDLE ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1' )THEN
        CASE hdstate IS
          WHEN HD_IDLE =>
            IF ( vdata_zero(1) = '1' ) THEN    -- HD ANC packet decode
              hdstate <= HD_HDR_1 ;
            END IF ;

          -- HD hdstate machine
          WHEN HD_HDR_1 =>
            -- IF ( vdata_dly(19 DOWNTO 10) = "1111111111" ) THEN
            IF ( vdata_ones(1) = '1') then
              hdstate <= HD_HDR_2 ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_HDR_2 =>
            -- IF ( vdata_dly(19 DOWNTO 10) = "1111111111" ) THEN
            IF ( vdata_ones(1) = '1') then
              hdstate <= HD_DID ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_DID =>
            -- IF ( vdata_dly(19 DOWNTO 10) = "1001000001" ) THEN
            IF ( vdata_did(1) = '1') THEN
              hdstate <= HD_SDID ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_SDID =>
            -- IF ( vdata_dly(19 DOWNTO 10) = "0100000001" ) THEN
            IF (vdata_sdid(1) = '1') THEN
              hdstate <= HD_DCNT ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_DCNT =>
            -- IF ( vdata_dly(19 DOWNTO 10) = "0100000100" ) THEN
            IF (vdata_dcnt(1) = '1') THEN
              hdstate <= HD_BYTE_1 ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_BYTE_1 =>
            hdstate <= HD_BYTE_2 ;
          WHEN HD_BYTE_2 =>
            hdstate <= HD_BYTE_3 ;
          WHEN HD_BYTE_3 =>
            hdstate <= HD_BYTE_4 ;
          WHEN HD_BYTE_4 =>
            hdstate <= HD_DONE ;

          WHEN OTHERS =>
            hdstate <= HD_IDLE;
        END CASE;
      END IF;
    END IF;
  END PROCESS;

  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      sdstate <= SD_IDLE ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE sdstate IS
          WHEN SD_IDLE =>
            IF (vdata_ones(1) = '1') and (vdata_zero(0) = '1') THEN
              sdstate <= SD_HDR_A1 ;
            -- ELSIF ( vdata_dly(19 DOWNTO 10) = "0000000000" ) THEN
            ELSIF (vdata_zero(1) = '1') THEN
              sdstate <= SD_HDR_B1 ;
            END IF ;
            
          -- SD sdstate machine (type A)
          WHEN SD_HDR_A1 =>
            -- IF ( vdata_dly = "10010000011111111111" ) THEN
            IF (vdata_did(1) = '1') and (vdata_ones(0) = '1') THEN
              sdstate <= SD_HDR_A2 ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_HDR_A2 =>
            -- IF ( vdata_dly = "01000001000100000001" ) THEN
            IF (vdata_dcnt(1) = '1') and (vdata_sdid(0) = '1') THEN
              sdstate <= SD_BYTE_A1 ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_BYTE_A1 =>
            sdstate <= SD_BYTE_A2 ;
          WHEN SD_BYTE_A2 =>
            sdstate <= SD_DONE ;

          -- SD sdstate machine (type B)
          WHEN SD_HDR_B1 =>
            -- IF ( vdata_dly = "11111111111111111111" ) THEN
            IF (vdata_ones = "11") THEN
              sdstate <= SD_HDR_B2 ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_HDR_B2 =>
            -- IF ( vdata_dly = "0100000001 1001000001" ) THEN
            IF (vdata_sdid(1) = '1') and (vdata_did(0) = '1') THEN
              sdstate <= SD_HDR_B3 ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_HDR_B3 =>       
            -- IF ( vdata_dly(9 DOWNTO 0) = "0100000100" ) THEN
            IF (vdata_dcnt(0) = '1') THEN
              sdstate <= SD_BYTE_B1 ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_BYTE_B1 =>
            sdstate <= SD_BYTE_B2 ;
          WHEN SD_BYTE_B2 =>
            sdstate <= SD_DONE ;

          WHEN SD_DONE =>
            sdstate <= SD_IDLE ;

          WHEN OTHERS =>
            sdstate <= SD_IDLE ;
        END CASE ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Latch the data bytes
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      hdbyte1 <= (OTHERS => '0') ;
      hdbyte2 <= (OTHERS => '0') ;
      hdbyte3 <= (OTHERS => '0') ;
      hdbyte4 <= (OTHERS => '0') ;
      sdbyte1 <= (OTHERS => '0') ;
      sdbyte2 <= (OTHERS => '0') ;
      sdbyte3 <= (OTHERS => '0') ;
      sdbyte4 <= (OTHERS => '0') ;

    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hdstate = HD_BYTE_1 ) THEN
          hdbyte1 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( hdstate = HD_byte_2 ) THEN
          hdbyte2 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( hdstate = HD_byte_3 ) THEN
          hdbyte3 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( hdstate = HD_byte_4 ) THEN
          hdbyte4 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( sdstate = SD_byte_A1 ) THEN
          sdbyte1 <= vdata_dly(7 DOWNTO 0) ;
          sdbyte2 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( sdstate = SD_byte_A2 ) THEN
          sdbyte3 <= vdata_dly(7 DOWNTO 0) ;
          sdbyte4 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( sdstate = SD_HDR_B3 ) THEN
          sdbyte1 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( sdstate = SD_byte_B1 ) THEN
          sdbyte2 <= vdata_dly(7 DOWNTO 0) ;
          sdbyte3 <= vdata_dly(17 DOWNTO 10) ;
        END IF ;
        IF ( sdstate = SD_byte_B2 ) THEN
          sdbyte4 <= vdata_dly(7 DOWNTO 0) ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  smpte352_ext <= ( hdbyte4 & hdbyte3 & hdbyte2 & hdbyte1 ) when (format(3 downto 1) /= "000") else
                  ( sdbyte4 & sdbyte3 & sdbyte2 & sdbyte1 ) ;

  -- Packet present indication
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        delv <= vtrs(1) ;

        IF ( vtrs(2) = '0' AND vtrs(1) = '1' AND delv = '0' ) THEN    -- Rising edge of TRS-V when TRS-F=0
          pdet <= '0' ;
        ELSIF ( sdstate = SD_DONE ) or (hdstate = HD_DONE) THEN
          pdet <= '1' ;
        END IF ;

        IF ( present = '0' ) THEN
          smpte352_det <= '0' ;
        ELSIF ( vtrs(2) = '0' AND vtrs(1) = '1' AND delv = '0' ) THEN
          smpte352_det <= pdet ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

      
-- Done
END RTL ;

