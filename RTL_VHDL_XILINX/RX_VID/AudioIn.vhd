-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: AudioIn.vhd,v $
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
-- $Revision: 1.5 $ $Date: 2010/11/29 11:48:05 $
--
-- Description:
-- Analyse input audio and output to I2S
-- ------------------------------------------------------------------------------
-- $Id: AudioIn.vhd,v 1.5 2010/11/29 11:48:05 justin.sibley Exp $
-- $Name: 1.4 $
-- $Log: AudioIn.vhd,v $
-- Revision 1.5  2010/11/29 11:48:05  justin.sibley
-- Clock enable RX datapath
--
-- Revision 1.4  2009/10/09 16:09:21  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/08/15 19:28:03  justin.sibley
-- Fix some project build bugs
-- Fix audio timing
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/11 13:42:32  justin.sibley
-- - Fixed timing for all formats
-- - Genlock operation correct
-- - Altera PLLs lock correctly
-- - Xilinx now meets timing
-- - Pulse bar broken
--
-- Revision 1.3  2008/08/07 19:27:15  justin.sibley
-- Fixed lots of stuff:
--  - Genlock now functions correctly
--  - Create RAM modules for audio and missing testpattern, these should now work
--  - Cleaned up lots of video timing issues
--  - Fixed some timing problems with Xilinx Code
--  - Tidied up datapath / cleaned up video timing and delays
--  - Added TRS and Pattern timing flags
--
-- Revision 1.2  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

--! Use IEEE library
LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

--! Use project defines
LIBRARY work ;
USE work.ipt_include.ALL ;

--! Peform input audio group detection and extraction.

--! This module can detect all four input audio groups, and can output the first two channels of a selected group to I2S if
--! a suitable, synchronous input clock is provided.
ENTITY AudioIn IS
PORT
(
  rstN        : IN STD_LOGIC ;                        --! Master reset input
  vclk        : IN STD_LOGIC ;                        --! Video clock input
  vclken      : IN STD_LOGIC ;                        --! Video clock enable
  present     : IN STD_LOGIC ;                        --! Input video present
  format      : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     --! Current video format
  vtrs        : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Input TRS
  vdata       : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    --! Video data input with embedded audio
  aud_grp_det : OUT STD_LOGIC_VECTOR(15 DOWNTO 0) ;   --! Detected audio groups
  i2s_outen   : IN STD_LOGIC ;                        --! I2S output enable
  sck         : IN STD_LOGIC ;                        --! I2S bit clock input (at 64x audio sample rate)
  ws          : IN STD_LOGIC ;                        --! I2S word select input
  sdo         : OUT STD_LOGIC;                        --! I2S serial audio data output
  i2s_test    : IN  STD_LOGIC                         --! Enable i2s alignment/test pattern
) ;
END AudioIn ;

--! Architecture of AudioIn

ARCHITECTURE RTL OF AudioIn IS

  -- HD audio group detector
  FUNCTION hd_grp_det (  i : STD_LOGIC_VECTOR(7 DOWNTO 0) )
  RETURN STD_LOGIC_VECTOR IS
    VARIABLE grp : STD_LOGIC_VECTOR(3 DOWNTO 0) ;
  BEGIN
    CASE i IS
      WHEN X"E4"  => grp := "1000" ;
      WHEN X"E5"  => grp := "0100" ;
      WHEN X"E6"  => grp := "0010" ;
      WHEN X"E7"  => grp := "0001" ;
      WHEN OTHERS => grp := "0000" ;
    END CASE ;
    RETURN grp ;
  END hd_grp_det ;

  -- SD audio group detector
  FUNCTION sd_grp_det (  i : STD_LOGIC_VECTOR(7 DOWNTO 0) )
  RETURN STD_LOGIC_VECTOR IS
    VARIABLE grp : STD_LOGIC_VECTOR(3 DOWNTO 0) ;
  BEGIN
    CASE i IS
      WHEN X"F9"  => grp := "1000" ;
      WHEN X"FB"  => grp := "0100" ;
      WHEN X"FD"  => grp := "0010" ;
      WHEN X"FF"  => grp := "0001" ;
      WHEN OTHERS => grp := "0000" ;
    END CASE ;
    RETURN grp ;
  END sd_grp_det ;

  --! I2S Output component
  COMPONENT i2s_transmit IS
  PORT (
    SCK   :   IN    STD_LOGIC;
    SDA   :   OUT    STD_LOGIC;
    WS    :   IN    STD_LOGIC;
    EN    :   IN   STD_LOGIC;
    TEST  :   IN   STD_LOGIC;
    D     :   IN   STD_LOGIC_VECTOR(23 DOWNTO 0);
    INCR  :   OUT  STD_LOGIC
  );
  END COMPONENT;

	TYPE HD_DECODE_TYPE IS (HD_IDLE,HD_3FFA,HD_3FFB,HD_DID,HD_DBN,HD_DC,HD_UDW,HD_DONE) ;
	SIGNAL hdstate            : HD_DECODE_TYPE ;

  TYPE SD_DECODE_TYPE IS (SD_IDLE,SD_DID_3FF,SD_DC_DBN,SD_UDWA,SD_3FF_3FF,SD_DBN_DID,SD_UDW_DC,SD_UDWB,SD_DONE) ;
  SIGNAL sdstate            : SD_DECODE_TYPE ;

  SIGNAL wena               : STD_LOGIC ;
  SIGNAL wsdel, ramrst      : STD_LOGIC ;
  SIGNAL sd, hd, delv, frst : STD_LOGIC ;
  SIGNAL grp, grpdet        : STD_LOGIC_VECTOR(3 DOWNTO 0) ;
  SIGNAL i_grp_det, udwcnt  : STD_LOGIC_VECTOR(3 DOWNTO 0) ;
  SIGNAL dccnt              : STD_LOGIC_VECTOR(6 DOWNTO 0) ;
  SIGNAL read_addr          : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL radd, wadd         : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
  SIGNAL audio1, audio2     : STD_LOGIC_VECTOR(23 DOWNTO 0) ;
  
  SIGNAL rdat, wdat         : STD_LOGIC_VECTOR(31 DOWNTO 0) ;
  SIGNAL incr               : STD_LOGIC;
  
  SIGNAL vdata_dly          : STD_LOGIC_VECTOR(19 DOWNTO 0);
  SIGNAL vdata_ones         : STD_LOGIC_VECTOR(1 DOWNTO 0);
  SIGNAL vdata_zeroes       : STD_LOGIC_VECTOR(1 DOWNTO 0);
  
BEGIN

  -- SD HD detect
  sd <= '1' WHEN ( format = I576_50 OR format = I486_60 ) ELSE '0' ;
  hd <= NOT sd ;    -- '1' WHEN ( format /= I576_50 AND format /= I486_60 AND format /= P1080_50 AND format /= P1080_60 ) ELSE '0' ;


  process (vclk) begin
    if (rising_edge(vclk)) then
      if (vclken = '1') THEN
        vdata_dly <= vdata;
        if (vdata(19 downto 10) = "1111111111") Then
          vdata_ones(1) <= '1';
        else
          vdata_ones(1) <= '0';
        end if;
        
        if (vdata(9 downto 0) = "1111111111") Then
          vdata_ones(0) <= '1';
        else
          vdata_ones(0) <= '0';
        end if;

        if (vdata(19 downto 10) = "0000000000") Then
          vdata_zeroes(1) <= '1';
        else
          vdata_zeroes(1) <= '0';
        end if;
        
        if (vdata(9 downto 0) = "0000000000") Then
          vdata_zeroes(0) <= '1';
        else
          vdata_zeroes(0) <= '0';
        end if;
      end if;
    end if;
  end process;

      
  -- Audio data packet state machine: HD
	PROCESS (rstN,vclk)
	BEGIN
		IF ( rstN = '0' ) THEN
      hdstate <= HD_IDLE ;
		ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE hdstate IS
          WHEN HD_IDLE =>
            IF ( hd = '1' AND vdata_zeroes(0) = '1') THEN
              hdstate <= HD_3FFA ;
            END IF ;
          WHEN HD_3FFA =>
            IF ( vdata_ones(0) = '1' ) THEN
              hdstate <= HD_3FFB ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_3FFB =>
            IF ( vdata_ones(0) = '1' ) THEN
              hdstate <= HD_DID ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_DID =>
            -- IF ( vdata_dly(9 DOWNTO 0) = "--111001--" ) THEN
            IF (vdata_dly(7 downto 2) = "111001") THEN
              hdstate <= HD_DBN ;
            ELSE
              hdstate <= HD_IDLE ;
            END IF ;
          WHEN HD_DBN =>
            hdstate <= HD_DC ;
          WHEN HD_DC =>
            hdstate <= HD_UDW ;
          WHEN HD_UDW =>
            IF ( udwcnt = "1111" ) THEN
              hdstate <= HD_DONE ;
            END IF ;
          WHEN HD_DONE =>
            hdstate <= HD_IDLE ;
          WHEN OTHERS =>
            hdstate <= HD_IDLE ;
        END CASE ;
      END IF;
		END IF ;
	END PROCESS ;


  -- Audio data packet state machine: SD
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      sdstate <= SD_IDLE ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE sdstate IS
          WHEN SD_IDLE =>
            IF ( sd = '1' AND vdata_ones(1) = '1' AND vdata_zeroes(0) = '1' ) THEN
              sdstate <= SD_DID_3FF ;
            ELSIF ( sd = '1' AND vdata_zeroes(1) = '1' ) THEN
              sdstate <= SD_3FF_3FF ;
            END IF ;
          WHEN SD_DID_3FF =>
            -- IF ( vdata_dly = ( "--11111--1" & "1111111111" ) ) THEN
            IF (vdata_dly(17 downto 13) = "11111") and (vdata_dly(10) = '1') and (vdata_ones(0) = '1') then
              sdstate <= SD_DC_DBN ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_DC_DBN =>
            sdstate <= SD_UDWA ;
          WHEN SD_UDWA =>
            IF ( dccnt = "0000010" ) THEN
              sdstate <= SD_DONE ;
            END IF ;

          WHEN SD_3FF_3FF =>
            IF ( vdata_ones = "11" ) THEN
              sdstate <= SD_DBN_DID ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_DBN_DID =>
            -- IF ( vdata_dly(9 DOWNTO 0) = "--11111--1" ) THEN
            IF (vdata_dly(7 downto 3) = "11111") and (vdata_dly(0) = '1') THEN
              sdstate <= SD_UDW_DC ;
            ELSE
              sdstate <= SD_IDLE ;
            END IF ;
          WHEN SD_UDW_DC =>
            sdstate <= SD_UDWB ;
          WHEN SD_UDWB =>
            IF ( dccnt = "0000010" ) THEN
              sdstate <= SD_DONE ;
            END IF ;

          WHEN SD_DONE =>
            sdstate <= SD_IDLE ;
          WHEN OTHERS =>
            sdstate <= SD_IDLE ;
        END CASE ;
      END IF;
    END IF ;
  END PROCESS ;


	-- Data packet UDW counters
	PROCESS (rstN,vclk)
	BEGIN
		IF ( rstN = '0' ) THEN
      udwcnt <= (OTHERS => '0') ;
		ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hdstate = HD_UDW ) THEN
          udwcnt <= udwcnt + '1' ;
        ELSIF ( sdstate = SD_UDWA OR sdstate = SD_UDWB OR sdstate = SD_UDW_DC ) THEN
          IF ( udwcnt = "0101" ) THEN
            udwcnt <= (OTHERS => '0') ;
          ELSE
            udwcnt <= udwcnt + '1' ;
          END IF ;
        ELSE
          udwcnt <= (OTHERS => '0') ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


	-- SD only: Get DC value & counter
	PROCESS (rstN,vclk)
	BEGIN
		IF ( rstN = '0' ) THEN
      dccnt <= (OTHERS => '0') ;
		ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( sdstate = SD_DC_DBN ) THEN
          dccnt <= vdata_dly(17 DOWNTO 11) ;
        ELSIF ( sdstate = SD_UDW_DC ) THEN
          dccnt <= vdata_dly(7 DOWNTO 1) ;
        ELSIF ( sdstate = SD_UDWA OR sdstate = SD_UDWB ) THEN
          dccnt <= dccnt - '1' ;
        ELSE
          dccnt <= (OTHERS => '0') ;
        END IF ;
      END IF;
		END IF ;
	END PROCESS ;


  -- Delay TRS-V and create frame reset pulse
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        delv <= vtrs(1) ;
      END IF;
    END IF ;
  END PROCESS ;

  frst <= '1' WHEN ( vtrs(2) = '0' AND vtrs(1) = '1' AND delv = '0' ) ELSE '0' ;    -- Rising edge of TRS-V when TRS-F=0


  -- Latch audio groups present
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      grp    <= "0000" ;
      grpdet <= "0000" ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hdstate = HD_DID ) THEN
          grp <= hd_grp_det ( vdata_dly(7 DOWNTO 0) ) ;
        ELSIF ( sdstate = SD_DBN_DID ) THEN
          grp <= sd_grp_det ( vdata_dly(7 DOWNTO 0) ) ;
        ELSIF ( sdstate = SD_DID_3FF ) THEN
          grp <= sd_grp_det ( vdata_dly(17 DOWNTO 10) ) ;
        END IF ;
        IF ( frst = '1' ) THEN
          grpdet <= "0000" ;
        ELSIF ( hdstate = HD_DONE OR sdstate = SD_DONE ) THEN
          grpdet <= grpdet OR grp ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      i_grp_det <= "0000" ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( present = '0' ) THEN
          i_grp_det <= "0000" ;
        ELSIF ( frst = '1' ) THEN
          i_grp_det <= grpdet ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  aud_grp_det <= ( X"000" & i_grp_det ) ;
  ramrst <= ( NOT i_grp_det(0) ) OR ( NOT i2s_outen ) ;
  

	-- Get the sample values
	PROCESS (rstN,vclk)
	BEGIN
		IF ( rstN = '0' ) THEN
      audio1 <= (OTHERS => '0') ;
      audio2 <= (OTHERS => '0') ;
		ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( hdstate = HD_UDW ) THEN
          CASE udwcnt IS
            WHEN "0010" =>
              audio1(3 DOWNTO 0)   <= vdata_dly(7 DOWNTO 4) ;
            WHEN "0011" =>
              audio1(11 DOWNTO 4)  <= vdata_dly(7 DOWNTO 0) ;
            WHEN "0100" =>
              audio1(19 DOWNTO 12) <= vdata_dly(7 DOWNTO 0) ;
            WHEN "0101" =>
              audio1(23 DOWNTO 20) <= vdata_dly(3 DOWNTO 0) ;
            WHEN "0110" =>
              audio2(3 DOWNTO 0)   <= vdata_dly(7 DOWNTO 4) ;
            WHEN "0111" =>
              audio2(11 DOWNTO 4)  <= vdata_dly(7 DOWNTO 0) ;
            WHEN "1000" =>
              audio2(19 DOWNTO 12) <= vdata_dly(7 DOWNTO 0) ;
            WHEN "1001" =>
              audio2(23 DOWNTO 20) <= vdata_dly(3 DOWNTO 0) ;
            WHEN OTHERS => NULL ;
          END CASE ;
        ELSIF ( sdstate = SD_UDWA ) THEN
          audio1(3 DOWNTO 0) <= "0000" ;
          audio2(3 DOWNTO 0) <= "0000" ;
          CASE udwcnt IS
            WHEN "0000" =>
              audio1(9 DOWNTO 4)   <= vdata_dly(8 DOWNTO 3) ;
              audio1(18 DOWNTO 10) <= vdata_dly(18 DOWNTO 10) ;
            WHEN "0001" =>
              audio1(23 DOWNTO 19) <= vdata_dly(4 DOWNTO 0) ;
              audio2(9 DOWNTO 4)   <= vdata_dly(18 DOWNTO 13) ;
            WHEN "0010" =>
              audio2(18 DOWNTO 10) <= vdata_dly(8 DOWNTO 0) ;
              audio2(23 DOWNTO 19) <= vdata_dly(14 DOWNTO 10) ;
            WHEN OTHERS => NULL ;
          END CASE ;
        ELSIF ( sdstate = SD_UDWB OR sdstate = SD_UDW_DC ) THEN
          audio1(3 DOWNTO 0) <= "0000" ;
          audio2(3 DOWNTO 0) <= "0000" ;
          CASE udwcnt IS
            WHEN "0000" =>
              audio1(9 DOWNTO 4)   <= vdata_dly(18 DOWNTO 13) ;
            WHEN "0001" =>
              audio1(18 DOWNTO 10) <= vdata_dly(8 DOWNTO 0) ;
              audio1(23 DOWNTO 19) <= vdata_dly(14 DOWNTO 10) ;
            WHEN "0010" =>
              audio2(9 DOWNTO 4)   <= vdata_dly(8 DOWNTO 3) ;
              audio2(18 DOWNTO 10) <= vdata_dly(18 DOWNTO 10) ;
            WHEN "0011" =>
              audio2(23 DOWNTO 19) <= vdata_dly(4 DOWNTO 0) ;
            WHEN OTHERS => NULL ;
          END CASE ;
        END IF ;
      END IF ;
    END IF;
	END PROCESS ;


	-- Audio FIFO control
	PROCESS (rstN,vclk)
	BEGIN
		IF ( rstN = '0' ) THEN
      wdat <= (OTHERS => '0') ;
      wena <= '0' ;
      --wadd <= (OTHERS => '0') ;
      wadd <= '1' & x"00";
		ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( grp = "0001" ) THEN
          IF ( hdstate = HD_UDW  AND udwcnt = "0110" ) OR
             ( sdstate = SD_UDWA AND udwcnt = "0010" ) OR
             ( sdstate = SD_UDWB AND udwcnt = "0010" ) THEN
            wdat <= ( X"00" & audio1 ) ;
            -- wdat <= X"00905501";
        wena <= '1' ;
          ELSIF ( hdstate = HD_UDW  AND udwcnt = "1010" ) OR
                ( sdstate = SD_UDWA AND udwcnt = "0100" ) OR
                ( sdstate = SD_UDWB AND udwcnt = "0100" ) THEN
            wdat <= ( X"80" & audio2 ) ;          
        -- wdat <= X"0080C301";
        wena <= '1' ;
          ELSE
            wena <= '0' ;
          END IF ;
        ELSE
          wena <= '0' ;
        END IF ;
        IF ( wena = '1' ) THEN
          wadd <= wadd + '1' ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


  -- BlockRAM mapping: Port A = Audio out, Port B = Audio in
  --! Ram for fifo
  i2s_output_fifo : ram_dual_generic_w32
  GENERIC MAP
  (
    INIT_00	=> X"00096A9000096A90000647D9000647D90003242A0003242A0000000000000000",
    INIT_01	=> X"0015E2140015E2140012C8100012C810000FAB27000FAB27000C8BD3000C8BD3",
    INIT_02	=> X"002223A4002223A4001F19F9001F19F9001C0B82001C0B820018F8B80018F8B8",
    INIT_03	=> X"002E110A002E110A002B1F34002B1F34002826B9002826B90025280C0025280C",
    INIT_04	=> X"00398CDC00398CDC0036BA1F0036BA1F0033DEF20033DEF20030FBC50030FBC5",
    INIT_05	=> X"00447ACD00447ACD0041CE1E0041CE1E003F1749003F1749003C56BA003C56BA",
    INIT_06	=> X"004EBFE8004EBFE8004C3FDF004C3FDF0049B4140049B41400471CEC00471CEC",
    INIT_07	=> X"005842DC005842DC0055F5A40055F5A400539B2A00539B2A005133CC005133CC",
    INIT_08	=> X"0060EC370060EC37005ED77C005ED77C005CB420005CB420005A8279005A8279",
    INIT_09	=> X"0068A69E0068A69E0066CF800066CF800064E8880064E8880062F2010062F201",
    INIT_0A	=> X"006F5F02006F5F02006DCA0C006DCA0C006C2428006C2428006A6D98006A6D98",
    INIT_0B	=> X"007504D2007504D20073B5EB0073B5EB0072552C0072552C0070E2CB0070E2CB",
    INIT_0C	=> X"00798A2300798A23007884830078848300776C4E00776C4E007641AE007641AE",
    INIT_0D	=> X"007CE3CE007CE3CE007C29FB007C29FB007B5D03007B5D03007A7D04007A7D04",
    INIT_0E	=> X"007F0991007F0991007E9D55007E9D55007E1D93007E1D93007D8A5E007D8A5E",
    INIT_0F	=> X"007FF621007FF621007FD887007FD887007FA736007FA736007F6236007F6236",
    INIT_10	=> X"007FA736007FA736007FD887007FD887007FF621007FF621007FFFFF007FFFFF",
    INIT_11	=> X"007E1D93007E1D93007E9D55007E9D55007F0991007F0991007F6236007F6236",
    INIT_12	=> X"007B5D03007B5D03007C29FB007C29FB007CE3CE007CE3CE007D8A5E007D8A5E",
    INIT_13	=> X"00776C4E00776C4E007884830078848300798A2300798A23007A7D04007A7D04",
    INIT_14	=> X"0072552C0072552C0073B5EB0073B5EB007504D2007504D2007641AE007641AE",
    INIT_15	=> X"006C2428006C2428006DCA0C006DCA0C006F5F02006F5F020070E2CB0070E2CB",
    INIT_16	=> X"0064E8880064E8880066CF800066CF800068A69E0068A69E006A6D98006A6D98",
    INIT_17	=> X"005CB420005CB420005ED77C005ED77C0060EC370060EC370062F2010062F201",
    INIT_18	=> X"00539B2A00539B2A0055F5A40055F5A4005842DC005842DC005A8279005A8279",
    INIT_19	=> X"0049B4140049B414004C3FDF004C3FDF004EBFE8004EBFE8005133CC005133CC",
    INIT_1A	=> X"003F1749003F17490041CE1E0041CE1E00447ACD00447ACD00471CEC00471CEC",
    INIT_1B	=> X"0033DEF20033DEF20036BA1F0036BA1F00398CDC00398CDC003C56BA003C56BA",
    INIT_1C	=> X"002826B9002826B9002B1F34002B1F34002E110A002E110A0030FBC50030FBC5",
    INIT_1D	=> X"001C0B82001C0B82001F19F9001F19F9002223A4002223A40025280C0025280C",
    INIT_1E	=> X"000FAB27000FAB270012C8100012C8100015E2140015E2140018F8B80018F8B8",
    INIT_1F	=> X"0003242A0003242A000647D9000647D900096A9000096A90000C8BD3000C8BD3",
    INIT_20	=> X"FFF69570FFF69570FFF9B827FFF9B827FFFCDBD6FFFCDBD60000000000000000",
    INIT_21	=> X"FFEA1DECFFEA1DECFFED37F0FFED37F0FFF054D9FFF054D9FFF3742DFFF3742D",
    INIT_22	=> X"FFDDDC5CFFDDDC5CFFE0E607FFE0E607FFE3F47EFFE3F47EFFE70748FFE70748",
    INIT_23	=> X"FFD1EEF6FFD1EEF6FFD4E0CCFFD4E0CCFFD7D947FFD7D947FFDAD7F4FFDAD7F4",
    INIT_24	=> X"FFC67324FFC67324FFC945E1FFC945E1FFCC210EFFCC210EFFCF043BFFCF043B",
    INIT_25	=> X"FFBB8533FFBB8533FFBE31E2FFBE31E2FFC0E8B7FFC0E8B7FFC3A946FFC3A946",
    INIT_26	=> X"FFB14018FFB14018FFB3C021FFB3C021FFB64BECFFB64BECFFB8E314FFB8E314",
    INIT_27	=> X"FFA7BD24FFA7BD24FFAA0A5CFFAA0A5CFFAC64D6FFAC64D6FFAECC34FFAECC34",
    INIT_28	=> X"FF9F13C9FF9F13C9FFA12884FFA12884FFA34BE0FFA34BE0FFA57D87FFA57D87",
    INIT_29	=> X"FF975962FF975962FF993080FF993080FF9B1778FF9B1778FF9D0DFFFF9D0DFF",
    INIT_2A	=> X"FF90A0FEFF90A0FEFF9235F4FF9235F4FF93DBD8FF93DBD8FF959268FF959268",
    INIT_2B	=> X"FF8AFB2EFF8AFB2EFF8C4A15FF8C4A15FF8DAAD4FF8DAAD4FF8F1D35FF8F1D35",
    INIT_2C	=> X"FF8675DDFF8675DDFF877B7DFF877B7DFF8893B2FF8893B2FF89BE52FF89BE52",
    INIT_2D	=> X"FF831C32FF831C32FF83D605FF83D605FF84A2FDFF84A2FDFF8582FCFF8582FC",
    INIT_2E	=> X"FF80F66FFF80F66FFF8162ABFF8162ABFF81E26DFF81E26DFF8275A2FF8275A2",
    INIT_2F	=> X"FF8009DFFF8009DFFF802779FF802779FF8058CAFF8058CAFF809DCAFF809DCA",
    INIT_30	=> X"FF8058CAFF8058CAFF802779FF802779FF8009DFFF8009DFFF800001FF800001",
    INIT_31	=> X"FF81E26DFF81E26DFF8162ABFF8162ABFF80F66FFF80F66FFF809DCAFF809DCA",
    INIT_32	=> X"FF84A2FDFF84A2FDFF83D605FF83D605FF831C32FF831C32FF8275A2FF8275A2",
    INIT_33	=> X"FF8893B2FF8893B2FF877B7DFF877B7DFF8675DDFF8675DDFF8582FCFF8582FC",
    INIT_34	=> X"FF8DAAD4FF8DAAD4FF8C4A15FF8C4A15FF8AFB2EFF8AFB2EFF89BE52FF89BE52",
    INIT_35	=> X"FF93DBD8FF93DBD8FF9235F4FF9235F4FF90A0FEFF90A0FEFF8F1D35FF8F1D35",
    INIT_36	=> X"FF9B1778FF9B1778FF993080FF993080FF975962FF975962FF959268FF959268",
    INIT_37	=> X"FFA34BE0FFA34BE0FFA12884FFA12884FF9F13C9FF9F13C9FF9D0DFFFF9D0DFF",
    INIT_38	=> X"FFAC64D6FFAC64D6FFAA0A5CFFAA0A5CFFA7BD24FFA7BD24FFA57D87FFA57D87",
    INIT_39	=> X"FFB64BECFFB64BECFFB3C021FFB3C021FFB14018FFB14018FFAECC34FFAECC34",
    INIT_3A	=> X"FFC0E8B7FFC0E8B7FFBE31E2FFBE31E2FFBB8533FFBB8533FFB8E314FFB8E314",
    INIT_3B	=> X"FFCC210EFFCC210EFFC945E1FFC945E1FFC67324FFC67324FFC3A946FFC3A946",
    INIT_3C	=> X"FFD7D947FFD7D947FFD4E0CCFFD4E0CCFFD1EEF6FFD1EEF6FFCF043BFFCF043B",
    INIT_3D	=> X"FFE3F47EFFE3F47EFFE0E607FFE0E607FFDDDC5CFFDDDC5CFFDAD7F4FFDAD7F4",
    INIT_3E	=> X"FFF054D9FFF054D9FFED37F0FFED37F0FFEA1DECFFEA1DECFFE70748FFE70748",
    INIT_3F	=> X"FFFCDBD6FFFCDBD6FFF9B827FFF9B827FFF69570FFF69570FFF3742DFFF3742D"

    
  )
  PORT MAP
  (
    CLKB   => sck,
    ENB    => incr,
    ADDRB  => radd,
    DOB    => rdat,

    CLKA   => vclk,
    ENA    => vclken,
    WEA    => wena,
    ADDRA  => wadd,
    DIA    => wdat


  ) ;

  --! I2S Output component
  u_i2s_transmit:i2s_transmit
  PORT MAP(
    SCK   => SCK   ,
    SDA   => SDO,
    WS    => WS    ,
    EN    => i2s_outen,
    TEST  => i2s_test,
    D     => rdat(23 downto 0),
    INCR  => INCR      
  );
  
  process (rstN,sck) begin
    if (rstN = '0') then
        read_addr <= (Others => '0');
    elsif (rising_edge(sck)) then
  	  wsdel <= WS;
        if incr = '1' then 
          if WS = '1' then
            read_addr <= read_addr + 1;
          end if;
          radd <= read_addr & wsdel;
  	  end if;
    end if;
  end process;
  

END RTL ;
