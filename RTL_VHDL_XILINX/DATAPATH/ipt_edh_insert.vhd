-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_edh_insert.vhd,v $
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
-- EDH Error detection inserter
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_edh_insert.vhd,v 1.4 2009/10/09 16:09:20 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_edh_insert.vhd,v $
-- Revision 1.4  2009/10/09 16:09:20  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/09/02 09:09:46  justin.sibley
-- Fix EDH Check
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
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
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


--! Use IEEE Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

--! Use Project defines
LIBRARY work;
USE work.ipt_include.ALL;

--! EDH CRC Calculation and ancillary packet insertion module
ENTITY ipt_edh_insert IS
PORT
(
  rstN            : IN STD_LOGIC ;                        --! System reset
  vclk            : IN STD_LOGIC ;                        --! Video clock
  vclken          : IN STD_LOGIC ;                        --! Video clock enable
  format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     --! Input video format bus
  insert          : IN STD_LOGIC ;                        --! Enable packet insertion
  fvh             : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Video timing information
  edh_err_ins      : IN STD_LOGIC ;                       --! Deliberately insert EDH error
  edh_ap_tim      : IN STD_LOGIC ;                        --! Timing for packet insertion
  edh_ff_tim      : IN STD_LOGIC ;                        --! Timing for packet insertion
  edh_in_tim      : IN STD_LOGIC ;                        --! Timing for packet insertion
  vin              : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;   --! Video input bus
  vout            : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Video with EDH packets inserted
) ;
END ipt_edh_insert ;

--! Architecture of ipt_edh_insert
ARCHITECTURE RTL OF ipt_edh_insert IS

  FUNCTION edh_crc
  (
    data_in  : std_logic_vector(19 DOWNTO 0);
    crc_in  : std_logic_vector(15 DOWNTO 0)
  )
  RETURN std_logic_vector IS
    VARIABLE crc : std_logic_vector(15 DOWNTO 0);
  BEGIN
    crc(15) := crc_in(8) XOR crc_in(0) XOR data_in(0) XOR data_in(8) XOR crc_in(15) XOR crc_in(11) XOR crc_in(7) XOR data_in(7) XOR data_in(11) XOR data_in(15) XOR data_in(19);
    crc(14) := crc_in(7) XOR data_in(7) XOR crc_in(14) XOR crc_in(10) XOR crc_in(6) XOR data_in(6) XOR data_in(10) XOR data_in(14) XOR data_in(18);
    crc(13) := crc_in(6) XOR data_in(6) XOR crc_in(13) XOR crc_in(9) XOR crc_in(5) XOR data_in(5) XOR data_in(9) XOR data_in(13) XOR data_in(17);
    crc(12) := crc_in(5) XOR data_in(5) XOR crc_in(12) XOR crc_in(8) XOR crc_in(4) XOR data_in(4) XOR data_in(8) XOR data_in(12) XOR data_in(16);
    crc(11) := crc_in(15) XOR crc_in(4) XOR data_in(4) XOR crc_in(11) XOR crc_in(7) XOR crc_in(3) XOR data_in(3) XOR data_in(7) XOR data_in(11) XOR data_in(15);
    crc(10) := crc_in(14) XOR crc_in(3) XOR data_in(3) XOR crc_in(10) XOR crc_in(6) XOR crc_in(2) XOR data_in(2) XOR data_in(6) XOR data_in(10) XOR data_in(14) XOR crc_in(8) XOR crc_in(0) XOR data_in(0) XOR data_in(8) XOR crc_in(15) XOR crc_in(11) XOR crc_in(7) XOR data_in(7) XOR data_in(11) XOR data_in(15) XOR data_in(19);
    crc(9) := crc_in(13) XOR crc_in(2) XOR data_in(2) XOR crc_in(9) XOR crc_in(5) XOR crc_in(1) XOR data_in(1) XOR data_in(5) XOR data_in(9) XOR data_in(13) XOR crc_in(7) XOR data_in(7) XOR crc_in(14) XOR crc_in(10) XOR crc_in(6) XOR data_in(6) XOR data_in(10) XOR data_in(14) XOR data_in(18);
    crc(8) := crc_in(12) XOR crc_in(1) XOR data_in(1) XOR crc_in(8) XOR crc_in(4) XOR crc_in(0) XOR data_in(0) XOR data_in(4) XOR data_in(8) XOR data_in(12) XOR crc_in(6) XOR data_in(6) XOR crc_in(13) XOR crc_in(9) XOR crc_in(5) XOR data_in(5) XOR data_in(9) XOR data_in(13) XOR data_in(17);
    crc(7) := crc_in(11) XOR crc_in(0) XOR data_in(0) XOR crc_in(7) XOR crc_in(3) XOR data_in(3) XOR data_in(7) XOR data_in(11) XOR crc_in(5) XOR data_in(5) XOR crc_in(12) XOR crc_in(8) XOR crc_in(4) XOR data_in(4) XOR data_in(8) XOR data_in(12) XOR data_in(16);
    crc(6) := crc_in(10) XOR crc_in(6) XOR crc_in(2) XOR data_in(2) XOR data_in(6) XOR data_in(10) XOR crc_in(15) XOR crc_in(4) XOR data_in(4) XOR crc_in(11) XOR crc_in(7) XOR crc_in(3) XOR data_in(3) XOR data_in(7) XOR data_in(11) XOR data_in(15);
    crc(5) := crc_in(9) XOR crc_in(5) XOR crc_in(1) XOR data_in(1) XOR data_in(5) XOR data_in(9) XOR crc_in(14) XOR crc_in(3) XOR data_in(3) XOR crc_in(10) XOR crc_in(6) XOR crc_in(2) XOR data_in(2) XOR data_in(6) XOR data_in(10) XOR data_in(14);
    crc(4) := crc_in(8) XOR crc_in(4) XOR crc_in(0) XOR data_in(0) XOR data_in(4) XOR data_in(8) XOR crc_in(13) XOR crc_in(2) XOR data_in(2) XOR crc_in(9) XOR crc_in(5) XOR crc_in(1) XOR data_in(1) XOR data_in(5) XOR data_in(9) XOR data_in(13);
    crc(3) := crc_in(3) XOR data_in(3) XOR crc_in(12) XOR crc_in(1) XOR data_in(1) XOR crc_in(4) XOR data_in(4) XOR data_in(12) XOR crc_in(15) XOR crc_in(11) XOR data_in(11) XOR data_in(15) XOR data_in(19);
    crc(2) := crc_in(2) XOR data_in(2) XOR crc_in(11) XOR crc_in(0) XOR data_in(0) XOR crc_in(3) XOR data_in(3) XOR data_in(11) XOR crc_in(14) XOR crc_in(10) XOR data_in(10) XOR data_in(14) XOR data_in(18);
    crc(1) := crc_in(1) XOR data_in(1) XOR crc_in(10) XOR crc_in(2) XOR data_in(2) XOR data_in(10) XOR crc_in(13) XOR crc_in(9) XOR data_in(9) XOR data_in(13) XOR data_in(17);
    crc(0) := crc_in(0) XOR data_in(0) XOR crc_in(9) XOR crc_in(1) XOR data_in(1) XOR data_in(9) XOR crc_in(12) XOR crc_in(8) XOR data_in(8) XOR data_in(12) XOR data_in(16);
    RETURN crc;
  END edh_crc;

  TYPE EDH_ENCODE_TYPE IS (IDLE,EDH_HDR1,EDH_HDR2,DBN_DID,UDW1,UDW2,UDW3,UDW4,UDW5,UDW6,UDW7,UDW8,CHECK) ;
  SIGNAL state            : EDH_ENCODE_TYPE ;
  SIGNAL edherr, ap, ff    : STD_LOGIC_VECTOR(2 DOWNTO 0) ;
  SIGNAL csum, lsum, msum  : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
  SIGNAL ffcrc, apcrc      : STD_LOGIC_VECTOR(15 DOWNTO 0) ;
  SIGNAL ivout          : STD_LOGIC_VECTOR(19 DOWNTO 0) ;

  SIGNAL hcnt           : STD_LOGIC_VECTOR(9 DOWNTO 0);
  SIGNAL h_dly          : STD_LOGIC;
  
BEGIN

  -- EDH error insertion
  edherr <= "100" WHEN edh_err_ins = '0' ELSE "011" ;

  --DEBUG: EDH Position Counters  
  process (vclk) begin
    if (rising_edge(vclk)) then
      if (vclken = '1') then
        h_dly <= fvh(0);
        if (h_dly = '1') and (fvh(0) = '0') then
          hcnt <= "0000000001";
        else        
          hcnt <= hcnt + 1;
        end if;
      end if;
    end if;
  end process;

  -- EDH Data Packet state machine
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      state <= IDLE ;
      ivout <= (Others => '0');
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE state IS
          WHEN IDLE =>
            ivout <= vin ;
            IF ( ( format = I576_50 OR format = I486_60 ) AND insert = '1' AND edh_in_tim = '1' ) THEN
              state <= EDH_HDR1 ;
            END IF ;
          WHEN EDH_HDR1 =>
            ivout <= ( "0000000000" & vin(9 DOWNTO 0) ) ;
            state <= EDH_HDR2 ;
          WHEN EDH_HDR2 =>
            ivout <= ( "1111111111" & "1111111111" ) ;
            state <= DBN_DID ;
          WHEN DBN_DID =>
            ivout <= ( "1000000000" & "0111110100" ) ;
            state <= UDW1 ;
          WHEN UDW1 =>                  -- Picture word 0 & DC
            ivout <= ( NOT ap(0) & ap(0) & apcrc(5 DOWNTO 0) & "00" & "0100010000" ) ;
            state <= UDW2 ;
          WHEN UDW2 =>                  -- Picture word 2 & Picture word 1
            ivout <= ( NOT ap(2) & ap(2) & "10" & apcrc(15 DOWNTO 12) & "00" & NOT ap(1) & ap(1) & apcrc(11 DOWNTO 6) & "00" ) ;
            state <= UDW3 ;
          WHEN UDW3 =>                  -- Full-field 1 & Full-field 0
            ivout <= ( NOT ff(1) & ff(1) & ffcrc(11 DOWNTO 6) & "00" & NOT ff(0) & ff(0) & ffcrc(5 DOWNTO 0) & "00" ) ;
            state <= UDW4 ;
          WHEN UDW4 =>                  -- ANC flags & Full-field 2
            ivout <= ( "1000000000" & NOT ff(2) & ff(2) & "10" & ffcrc(15 DOWNTO 12) & "00" ) ;
            state <= UDW5 ;
          WHEN UDW5 =>                  -- Full-field flags & Picture flags
            ivout <= ( "1000000000" & "1000000000" ) ;
            state <= UDW6 ;
          WHEN UDW6 =>                  -- Reserved words 1,2
            ivout <= ( "1000000000" & "1000000000" ) ;
            state <= UDW7 ;
          WHEN UDW7 =>                  -- Reserved words 3,4
            ivout <= ( "1000000000" & "1000000000" ) ;
            state <= UDW8 ;
          WHEN UDW8 =>                  -- Reserved words 5,6
            ivout <= ( "1000000000" & "1000000000" ) ;
            state <= CHECK ;
          WHEN CHECK =>                  -- Checksum & Reserved word 7
            ivout <= ( NOT csum(8) & csum & "1000000000" ) ;
            state <= IDLE ;
          WHEN OTHERS =>
            ivout <= vin ;
            state <= IDLE ;
        END CASE ;
      END IF ;
    END IF;
  END PROCESS ;

  vout <= ivout ;
  

  -- Active picture & full-field CRC calculations      
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      apcrc <= (OTHERS => '0') ;
      ffcrc <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( state = CHECK ) THEN
          apcrc <= ( "000000000000000" & edh_err_ins ) ;
        ELSIF ( edh_ap_tim = '1' ) THEN
          apcrc <= edh_crc ( vin, apcrc ) ;
        END IF ;
        IF ( state = CHECK ) THEN
          ffcrc <= (OTHERS => '0') ;
        ELSIF ( edh_ff_tim = '1' ) THEN
          ffcrc <= edh_crc ( vin, ffcrc ) ;
        END IF ;
      END IF ;
    END IF;
  END PROCESS ;


  -- Latch CRC parity bits      
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      ap <= (OTHERS => '0') ;
      ff <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( state = DBN_DID ) THEN
          ap(0) <= apcrc(5)  XOR apcrc(4)  XOR apcrc(3) XOR apcrc(2) XOR apcrc(1) XOR apcrc(0) ;
          ap(1) <= apcrc(11) XOR apcrc(10) XOR apcrc(9) XOR apcrc(8) XOR apcrc(7) XOR apcrc(6) ;
          ap(2) <= NOT ( apcrc(15) XOR apcrc(14) XOR apcrc(13) XOR apcrc(12) ) ;

          ff(0) <= ffcrc(5)  XOR ffcrc(4)  XOR ffcrc(3) XOR ffcrc(2) XOR ffcrc(1) XOR ffcrc(0) ;
          ff(1) <= ffcrc(11) XOR ffcrc(10) XOR ffcrc(9) XOR ffcrc(8) XOR ffcrc(7) XOR ffcrc(6) ;
          ff(2) <= NOT ( ffcrc(15) XOR ffcrc(14) XOR ffcrc(13) XOR ffcrc(12) ) ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;


  -- ANC packet checksum calculation      
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      msum <= (OTHERS => '0') ;
      lsum <= (OTHERS => '0') ;
      csum <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( state = DBN_DID ) THEN
          lsum <= (OTHERS => '0') ;
          msum <= (OTHERS => '0') ;
        ELSE
          lsum <= lsum + ivout(8 DOWNTO 0) ;
          msum <= msum + ivout(18 DOWNTO 10) ;
        END IF ;
        csum <= lsum + msum ;
      END IF ;
    END IF ;
  END PROCESS ;


-- Done
END RTL ;

