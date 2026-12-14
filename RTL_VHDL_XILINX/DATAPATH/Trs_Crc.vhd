-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: Trs_Crc.vhd,v $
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
-- $Revision: 1.3 $ $Date: 2009/10/09 16:09:20 $
--
-- Description:
-- TRS and HD CRC inserter
--
-- ------------------------------------------------------------------------------
-- $Id: Trs_Crc.vhd,v 1.3 2009/10/09 16:09:20 justin.sibley Exp $
-- $Name: $
-- $Log: Trs_Crc.vhd,v $
-- Revision 1.3  2009/10/09 16:09:20  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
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
USE ieee.std_logic_arith.ALL;

--! Use project defines
LIBRARY work;
USE work.ipt_include.ALL;

--! Timing and CRC insertion module
ENTITY Trs_Crc IS
PORT
(
  rstN          : IN STD_LOGIC ;                        --! System reset
  vclk          : IN STD_LOGIC ;                        --! Video clock
  vclken        : IN STD_LOGIC ;                        --! Video Clock Enable
  format        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     --! Format number
  crc_err_ins   : IN STD_LOGIC ;                        --! Deliberately insert CRC error
  trs           : IN STD_LOGIC;                         --! Flag to mark start of TRS/CRC Sequence
  fvh           : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Video timing signals
  ntsc_line20   : IN STD_LOGIC;                         --! Blank line 20 in NTSC only
  line          : IN STD_LOGIC_VECTOR(10 DOWNTO 0) ;    --! Video output line number
  vin           : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    --! Video input
  vout          : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Video output with TRS, LIN, and CRC
) ;
END ENTITY Trs_Crc ;

--! Architecture of Trs_Crc
ARCHITECTURE RTL OF Trs_Crc IS

  --! 18-bit CRC polynomial calculator
  FUNCTION crc18gen(i, c : STD_LOGIC_VECTOR) RETURN STD_LOGIC_VECTOR IS
    VARIABLE result  : STD_LOGIC_VECTOR(c'LENGTH-1 DOWNTO 0) ;
  BEGIN
    result(0)  := c(10) ;                                 
    result(1)  := c(11) ;                                 
    result(2)  := c(12) ;                                 
    result(3)  := i(0) XOR c(0) XOR c(13) ;                   
    result(4)  := i(0) XOR i(1) XOR c(0) XOR c(1) XOR c(14) ;      
    result(5)  := i(1) XOR i(2) XOR c(1) XOR c(2) XOR c(15) ;      
    result(6)  := i(2) XOR i(3) XOR c(2) XOR c(3) XOR c(16) ;      
    result(7)  := i(3) XOR i(4) XOR c(3) XOR c(4) XOR c(17) ;      
    result(8)  := i(0) XOR i(4) XOR i(5) XOR c(0) XOR c(4) XOR c(5) ;
    result(9)  := i(1) XOR i(5) XOR i(6) XOR c(1) XOR c(5) XOR c(6) ;
    result(10) := i(2) XOR i(6) XOR i(7) XOR c(2) XOR c(6) XOR c(7) ;
    result(11) := i(3) XOR i(7) XOR i(8) XOR c(3) XOR c(7) XOR c(8) ;
    result(12) := i(4) XOR i(8) XOR i(9) XOR c(4) XOR c(8) XOR c(9) ;
    result(13) := i(5) XOR i(9) XOR c(5) XOR c(9) ;              
    result(14) := i(6) XOR c(6) ;                           
    result(15) := i(7) XOR c(7) ;                           
    result(16) := i(8) XOR c(8) ;                           
    result(17) := i(9) XOR c(9) ;                           
    RETURN result ;
  END crc18gen ;

  TYPE TRS_TYPE IS (TRS_IDLE,TRS_SDA,TRS_SDB,TRS_HDA,TRS_HDB,TRS_HDC,TRS_HAMM,TRS_LINA,TRS_LINB,TRS_CRCA,TRS_CRCB,TRS_BLNK) ;
  SIGNAL trs_state  : TRS_TYPE ;

  TYPE CRC_TYPE IS (CRC_IDLE,CRC_CALC,CRC_OUTA,CRC_OUTB) ;
  SIGNAL crc_state  : CRC_TYPE ;

  SIGNAL sd_hdN                : STD_LOGIC ;
  SIGNAL hamming              : STD_LOGIC_VECTOR(3 DOWNTO 0) ;
  SIGNAL vclip, vwtrs          : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  SIGNAL yt, ct                : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
  SIGNAL ycrc, ccrc            : STD_LOGIC_VECTOR(17 DOWNTO 0) ;
  
  SIGNAL vid_dly1             : STD_LOGIC_VECTOR(19 downto 0);
  SIGNAL vid_dly2             : STD_LOGIC_VECTOR(19 downto 0);
  
  SIGNAL eav                  : STD_LOGIC_VECTOR(4 downto 0);
  SIGNAL hammfvh                : STD_LOGIC_vector(2 downto 0);
  
BEGIN

  -- HD or SD format
  sd_hdN <= '1' WHEN ( format = I486_60 OR format = I576_50 ) ELSE '0' ;


  -- Output max/min value clip
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
    
        IF ( vin(19 DOWNTO 12) = "00000000" ) THEN
          vclip(19 DOWNTO 10) <= "0000000100" ;
        ELSIF ( vin(19 DOWNTO 12) = "11111111" ) THEN
          vclip(19 DOWNTO 10) <= "1111111011" ;
        ELSE
          vclip(19 DOWNTO 10) <= vin(19 DOWNTO 10) ;
        END IF ;
        IF ( vin(9 DOWNTO 2) = "00000000" ) THEN
          vclip(9 DOWNTO 0) <= "0000000100" ;
        ELSIF ( vin(9 DOWNTO 2) = "11111111" ) THEN
          vclip(9 DOWNTO 0) <= "1111111011" ;
        ELSE
          vclip(9 DOWNTO 0) <= vin(9 DOWNTO 0) ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Look up the current TRS Hamming code word
  hammfvh(0) <= (sd_hdN and eav(2)) or ((not sd_hdN) and eav(4));
  hammfvh(2 downto 1) <= fvh(2 downto 1);
  PROCESS (hammfvh)
  BEGIN
    CASE hammfvh IS
      WHEN "000" => hamming <= "0000" ;
      WHEN "001" => hamming <= "1101" ;
      WHEN "010" => hamming <= "1011" ;
      WHEN "011" => hamming <= "0110" ;
      WHEN "100" => hamming <= "0111" ;
      WHEN "101" => hamming <= "1010" ;
      WHEN "110" => hamming <= "1100" ;
      WHEN "111" => hamming <= "0001" ;
      WHEN OTHERS => NULL ;
    END CASE ;
  END PROCESS ;

  process (vclk) begin
    if (rising_edge(vclk)) then
      IF (vclken = '1') THEN
        eav <= eav(3 downto 0) &  (not fvh(0));
      end if;
    end if;
  end process;

  
  
  -- TRS, line number, CRC insertion
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      trs_state <= TRS_IDLE ;
      vwtrs <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE trs_state IS
          WHEN TRS_IDLE =>
            IF ( fvh(1) = '1' OR ntsc_line20 = '1' ) THEN
              vwtrs <= ( "0001000000" & "1000000000" ) ;      -- Vertical blanking: output black
            ELSE
              vwtrs <= vclip ;                                -- Active video
            END IF ;
            IF ( sd_hdN = '1' and trs = '1') then
              trs_state <= TRS_SDA ;
            ELSIF ( sd_hdN = '0' and trs = '1') then
              trs_state <= TRS_HDA ;
            END IF ;
          WHEN TRS_SDA =>
            vwtrs <= ( "0000000000" & "1111111111" ) ;
            trs_state <= TRS_SDB ;
          WHEN TRS_SDB =>
            vwtrs <= ( '1' & hammfvh & hamming & "00" & "0000000000" ) ;
            IF ( eav(2) = '1' ) THEN
              trs_state <= TRS_BLNK ;
            ELSE
              trs_state <= TRS_IDLE ;
            END IF ;
          WHEN TRS_HDA =>
            vwtrs <= ( "1111111111" & "1111111111" ) ;
            trs_state <= TRS_HDB ;
          WHEN TRS_HDB =>
            vwtrs <= ( "0000000000" & "0000000000" ) ;
            trs_state <= TRS_HDC ;
          WHEN TRS_HDC =>
            vwtrs <= ( "0000000000" & "0000000000" ) ;
            trs_state <= TRS_HAMM ;
          WHEN TRS_HAMM =>
            vwtrs <= ( '1' & hammfvh & hamming & "001" & hammfvh & hamming & "00" ) ;
            IF (sd_hdN = '0') and (eav(4) = '1') THEN
              trs_state <= TRS_LINA ;
            ELSE
              trs_state <= TRS_IDLE ;
            END IF ;
          WHEN TRS_LINA =>
            vwtrs <= ( ( NOT line(6) ) & line(6 DOWNTO 0) & "00" & ( NOT line(6) ) & line(6 DOWNTO 0) & "00" ) ;
            trs_state <= TRS_LINB ;
          WHEN TRS_LINB =>
            vwtrs <= ( "1000" & line(10 DOWNTO 7) & "00" & "1000" & line(10 DOWNTO 7) & "00" ) ;
            trs_state <= TRS_CRCA ;
          WHEN TRS_CRCA =>
            vwtrs <= ( "0001000000" & "1000000000" ) ;
            trs_state <= TRS_CRCB ;
          WHEN TRS_CRCB =>
            vwtrs <= ( "0001000000" & "1000000000" ) ;
            trs_state <= TRS_BLNK ;
          WHEN TRS_BLNK =>
            vwtrs <= ( "0001000000" & "1000000000" ) ;        -- Horiz blanking: output black
            IF ( sd_hdN = '1' and trs = '1') then
              trs_state <= TRS_SDA ;
            ELSIF ( sd_hdN = '0' and trs = '1') then
              trs_state <= TRS_HDA ;
            END IF ;
          WHEN OTHERS =>
            vwtrs <= vclip ;
            trs_state <= TRS_IDLE ;
        END CASE ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Line CRC calculations
  yt <= vwtrs(19 DOWNTO 10) ;
  ct <= vwtrs(9 DOWNTO 0) ;

  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      crc_state <= CRC_IDLE ;
      ycrc <= (OTHERS => '0') ;
      ccrc <= (OTHERS => '0') ;
      vout <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE crc_state IS
          WHEN CRC_IDLE =>
            ycrc <= (OTHERS => '0') ;
            ccrc <= (OTHERS => '0') ;
            vout <= vwtrs ;
            IF ( trs_state = TRS_IDLE AND sd_hdN = '0' ) THEN
              crc_state <= CRC_CALC ;
            END IF ;
          WHEN CRC_CALC =>
            ycrc <= crc18gen(yt,ycrc) ;
             ccrc <= crc18gen(ct,ccrc) ;
            IF ( trs_state = TRS_CRCA ) THEN
              crc_state <= CRC_OUTA ;
            END IF ;
            vout <= vwtrs ;
          WHEN CRC_OUTA =>
            vout <= ( ( NOT ycrc(8) ) & ycrc(8 DOWNTO 0) & ( NOT ccrc(8) ) & ccrc(8 DOWNTO 0) ) ;
            crc_state <= CRC_OUTB ;
          WHEN CRC_OUTB =>
            IF ( line = "00000000001" AND crc_err_ins = '1' ) THEN
              vout <= ( "1000000000" & "1000000000" ) ;
            ELSE
              vout <= ( ( NOT ycrc(17) ) & ycrc(17 DOWNTO 9) & ( NOT ccrc(17) ) & ccrc(17 DOWNTO 9) ) ;
            END IF ;
            crc_state <= CRC_IDLE ;
          WHEN OTHERS =>
            crc_state <= CRC_IDLE ;
        END CASE ;
      END IF ;
    END IF ;
  END PROCESS ;


-- Done
END RTL ;
