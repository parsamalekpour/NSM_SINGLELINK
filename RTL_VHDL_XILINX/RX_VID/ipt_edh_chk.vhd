-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_edh_chk.vhd,v $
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
-- $Revision: 1.6 $ $Date: 2010/11/29 11:48:05 $
--
-- Description:
-- Check EDH on input video.  Counts errors and has holdover mode option.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_edh_chk.vhd,v 1.6 2010/11/29 11:48:05 justin.sibley Exp $
-- $Name: 1.5 $
-- $Log: ipt_edh_chk.vhd,v $
-- Revision 1.6  2010/11/29 11:48:05  justin.sibley
-- Clock enable RX datapath
--
-- Revision 1.5  2009/10/09 16:09:21  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.4  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.3  2008/09/02 09:09:47  justin.sibley
-- Fix EDH Check
--
-- Revision 1.2  2008/08/19 20:43:37  justin.sibley
-- Fixed a few bugs
-- Removed debug from switches IF
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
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

--! Use project defines
LIBRARY work;
USE work.ipt_include.ALL;

--! This module performs EDH error checking for input SD video

ENTITY ipt_edh_chk IS
PORT
(
  rstN            : IN STD_LOGIC ;                         --! System reset
  vclk            : IN STD_LOGIC ;                         --! Video clock
  vclken          : IN STD_LOGIC ;                         --! Video clock enable
  present          : IN STD_LOGIC ;                        --! Input video present
  format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      --! Input video format bus
  trs              : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Input TRS
  vdata            : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    --! Input video bus
  rst_cnt         : IN STD_LOGIC;                          --! EDH Error Counter Reset
  edh_cnt_inhibit : IN STD_LOGIC;                          --! Inhibit error counting
  edh_data        : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);     --! EDH input status
  status_apcrc_err: OUT std_logic_vector(15 downto 0);     --! 16 bit active picture CRC error count
  status_ffcrc_err: OUT std_logic_vector(15 downto 0)      --! 16 bit full-frame CRC error count
) ;
END ipt_edh_chk ;

--! Architecture of ipt_edh_chk

ARCHITECTURE RTL OF ipt_edh_chk IS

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

  TYPE EDH_DECODE_TYPE IS (IDLE,EDH_HDR,DBN_DID,UDW1,UDW2,UDW3,UDW4,UDW5,UDW6,UDW7,DONE) ;

  SIGNAL state                    : EDH_DECODE_TYPE ;
  SIGNAL pdet, edh_det            : STD_LOGIC ;
  SIGNAL vpic, vfll, aperr, fferr  : STD_LOGIC ;
  SIGNAL edh_ap_tim, edh_ff_tim    : STD_LOGIC ;
  SIGNAL ap_v, delv                : STD_LOGIC ;
  SIGNAL ancflg, picflg, fllflg    : STD_LOGIC_VECTOR(4 DOWNTO 0) ;
  SIGNAL hcnt, vcnt                : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL hmax, vmax                : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL hload, vload              : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_h1, edh_h2            : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_h3, edh_h4            : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v2, edh_v3            : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v4, edh_v5            : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v6, edh_v7            : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL edh_v8, edh_v9            : STD_LOGIC_VECTOR(11 DOWNTO 0) ;
  SIGNAL picture, fullfld          : STD_LOGIC_VECTOR(15 DOWNTO 0) ;
  SIGNAL apcrc, ffcrc              : STD_LOGIC_VECTOR(15 DOWNTO 0) ;
  SIGNAL vbuf                      : STD_LOGIC_VECTOR(19 DOWNTO 0) ;

  SIGNAL apcrc_cnt_inc            : STD_LOGIC;
  SIGNAL ffcrc_cnt_inc            : STD_LOGIC;
  
  SIGNAL apcrc_err_cnt            : STD_LOGIC_VECTOR(15 downto 0);
  SIGNAL ffcrc_err_cnt            : STD_LOGIC_VECTOR(15 downto 0);
  
  SIGNAL edh_pres_cnt             : STD_LOGIC_VECTOR(2 downto 0);
  SIGNAL edh_pres_dly             : STD_LOGIC;
  
  SIGNAL err_cnt_rst              : STD_LOGIC;
  SIGNAL rst_trapped              : STD_LOGIC_VECTOR(1 DOWNTO 0);
  SIGNAL i_edh_cnt_inhibit_meta   : STD_LOGIC;
  SIGNAL i_edh_cnt_inhibit        : STD_LOGIC;
  
BEGIN

  --Clock domain cross inhibit signals
  PROCESS (vclk) BEGIN
    IF (rising_edge(vclk)) then
      IF (vclken = '1') THEN
        i_edh_cnt_inhibit_meta <= edh_cnt_inhibit;
        i_edh_cnt_inhibit <= i_edh_cnt_inhibit_meta;
      END IF;
    END IF;
  END PROCESS;

  -- EDH Data Packet state machine
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      state <= IDLE ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        CASE state IS
          WHEN IDLE =>
            IF ( ( format = I576_50 OR format = I486_60 ) AND vdata(19 DOWNTO 10) = "0000000000" ) THEN
              state <= EDH_HDR ;
            END IF ;
          WHEN EDH_HDR =>
            IF ( vdata = "11111111111111111111" ) THEN
              state <= DBN_DID ;
            ELSE
              state <= IDLE ;
            END IF ;
          WHEN DBN_DID =>                -- DBN & DID
            IF ( vdata = ( "1000000000" & "0111110100" ) ) THEN
              state <= UDW1 ;
            ELSE
              state <= IDLE ;
            END IF ;
          WHEN UDW1 =>                  -- Picture word 0 & DC
            IF ( vdata(9 DOWNTO 0) = "0100010000" ) THEN
              state <= UDW2 ;
            ELSE
              state <= IDLE ;
            END IF ;
          WHEN UDW2 =>                  -- Picture word 2 & Picture word 1
            state <= UDW3 ;
          WHEN UDW3 =>                  -- Full-field 1 & Full-field 0
            state <= UDW4 ;
          WHEN UDW4 =>                  -- ANC errors & Full-field 2
            state <= UDW5 ;
          WHEN UDW5 =>                  -- Full-field errors & Picture errors
            state <= UDW6 ;
          WHEN UDW6 =>                  -- Reserved words
            state <= UDW7 ;
          WHEN UDW7 =>                  -- Reserved words
            state <= DONE ;
          WHEN DONE =>                  -- Finished
            state <= IDLE ;
          WHEN OTHERS =>
            state <= IDLE ;
        END CASE ;
      END IF;
    END IF ;
  END PROCESS ;


  -- Latch the data bytes
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      picture <= (OTHERS => '0') ;
      vpic <= '0' ;
      fullfld <= (OTHERS => '0') ;
      vfll <= '0' ;
      ancflg <= (OTHERS => '0') ;
      picflg <= (OTHERS => '0') ;
      fllflg <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( state = UDW1 ) THEN
          picture(5 DOWNTO 0) <= vdata(17 DOWNTO 12) ;
        END IF ;
        IF ( state = UDW2 ) THEN
          picture(11 DOWNTO 6) <= vdata(7 DOWNTO 2) ;
          picture(15 DOWNTO 12) <= vdata(15 DOWNTO 12) ;
          vpic <= vdata(17) ;
        END IF ;
        IF ( state = UDW3 ) THEN
          fullfld(5 DOWNTO 0) <= vdata(7 DOWNTO 2) ;
          fullfld(11 DOWNTO 6) <= vdata(17 DOWNTO 12) ;
        END IF ;
        IF ( state = UDW4 ) THEN
          fullfld(15 DOWNTO 12) <= vdata(5 DOWNTO 2) ;
          vfll <= vdata(7) ;
          ancflg <= vdata(16 DOWNTO 12) ;
        END IF ;
        IF ( state = UDW5 ) THEN
          picflg <= vdata(6 DOWNTO 2) ;
          fllflg <= vdata(16 DOWNTO 12) ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  edh_data <= ( '1' & edh_pres_cnt & ffcrc_err_cnt(3 downto 0) & apcrc_err_cnt(3 downto 0) & fferr & aperr & vfll & vpic & '0' & fllflg & picflg & ancflg ) WHEN edh_det = '1' ELSE X"00000000" ;
  
  

  -- Packet present indication
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        delv <= trs(1) ;
        vbuf <= vdata ;

        IF ( trs = "011" AND delv = '0' ) THEN    -- Rising edge of TRS-V when TRS-H = 1 and TRS-F = 0
          pdet <= '0' ;
        ELSIF ( state = DONE ) THEN
          pdet <= '1' ;
        END IF ;

        IF ( present = '0' ) THEN
          edh_det <= '0' ;
        ELSIF ( trs = "011" AND delv = '0' ) THEN
          edh_det <= pdet ;
        END IF ;
      
        edh_pres_dly <= edh_det;
        if (edh_pres_dly = '0' and edh_det = '1') then
          edh_pres_cnt <= edh_pres_cnt + 1;   --Count number of times edh is detected
        end if;
      END IF;
    END IF ;
  END PROCESS ;


  -- Calculate the FF and AP CRCs
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      apcrc <= (OTHERS => '0') ;
      ffcrc <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( state = DONE ) THEN
          apcrc <= (OTHERS => '0') ;
        ELSIF ( edh_ap_tim = '1' ) THEN
          apcrc <= edh_crc( vbuf, apcrc ) ;
        END IF ;

        IF ( state = DONE ) THEN
          ffcrc <= (OTHERS => '0') ;
        ELSIF ( edh_ff_tim = '1' ) THEN
          ffcrc <= edh_crc( vbuf, ffcrc ) ;
        END IF ;
      END IF ;
    END IF;
  END PROCESS ;


  --bring the counter reset onto the vclk
  -- PROCESS(vclk) BEGIN
    -- IF (rising_edge(vclk)) THEN
      -- IF (rst_cnt = '1') THEN
        -- err_cnt_rst <= '1';
      -- ELSIF (rst_cnt = '0' and rst_trapped = "11") THEN
        -- err_cnt_rst <= '0';
      -- END IF;
    -- END IF;
  -- END PROCESS;
  
  -- Check the CRC results
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      aperr <= '0' ;
      fferr <= '0' ;
     
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( state = DONE ) THEN
          IF ( apcrc /= picture ) THEN
            aperr <= vpic ;
            apcrc_cnt_inc <= vpic;
          ELSE
            aperr <= '0' ;
            apcrc_cnt_inc <= '0';
          END IF ;

          IF ( ffcrc /= fullfld ) THEN
            fferr <= vfll ;
            ffcrc_cnt_inc <= vfll;
          ELSE
            fferr <= '0' ;
            ffcrc_cnt_inc <= '0';
          END IF ;
        ELSE
          apcrc_cnt_inc <= '0';
          ffcrc_cnt_inc <= '0';        
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

  PROCESS (vclk) BEGIN
    IF (RISING_EDGE(vclk)) THEN
      IF (vclken = '1') THEN
        IF (rst_cnt = '1') THEN
          apcrc_err_cnt <= (Others => '0');
          ffcrc_err_cnt <= (Others => '0');
        ELSE
          IF (apcrc_cnt_inc = '1') AND (i_edh_cnt_inhibit = '0') THEN
            apcrc_err_cnt <= apcrc_err_cnt + 1;
          END IF;
          
          IF (ffcrc_cnt_inc = '1') AND (i_edh_cnt_inhibit = '0') THEN
            ffcrc_err_cnt <= ffcrc_err_cnt + 1;
          END IF;
          
        END IF;
      END IF;
    END IF;
  END PROCESS;
  status_apcrc_err <= apcrc_err_cnt;
  status_ffcrc_err <= ffcrc_err_cnt;
  
  
  -- Timing vlaues for EDH (Use same values as edh inserter module, for consistency)
  PROCESS (format)
  BEGIN
    IF ( format = I486_60 ) THEN
      hload  <= X"2D4" ;
      vload  <= X"107" ;
      hmax   <= X"359" ;
      vmax   <= X"20C" ;
      edh_h1 <= X"003" ;    -- AP CRC H start
      edh_h2 <= X"2D3" ;    -- AP CRC H end
      edh_h3 <= X"2D5" ;    -- FF CRC H start
      edh_h4 <= X"2D3" ;    -- FF CRC H end
      edh_v2 <= X"015" ;    -- AP CRC start field 1
      edh_v3 <= X"11C" ;    -- AP CRC start field 2
      edh_v4 <= X"107" ;    -- AP CRC end field 1
      edh_v5 <= X"001" ;    -- AP CRC end field 2
      edh_v6 <= X"00B" ;    -- FF CRC V start field 1
      edh_v7 <= X"112" ;    -- FF CRC V start field 2
      edh_v8 <= X"008" ;    -- FF CRC V end field 1
      edh_v9 <= X"10F" ;    -- FF CRC V end field 2
    ELSE
      hload  <= X"2D3" ;    
      vload  <= X"136" ;
      hmax   <= X"35F" ;
      vmax   <= X"270" ;
      edh_h1 <= X"002" ;    -- AP CRC H start
      edh_h2 <= X"2D2" ;    -- AP CRC H end
      edh_h3 <= X"2D4" ;    -- FF CRC H start
      edh_h4 <= X"2D2" ;    -- FF CRC H end
      edh_v2 <= X"018" ;          -- AP CRC start field 1
      edh_v4 <= X"137" ;          -- AP CRC end field 1
      edh_v3 <= X"150" ;          -- AP CRC start field 2
      edh_v5 <= X"26F" ;          -- AP CRC end field 2
      edh_v6 <= X"007" ;          -- FF CRC V start field 1
      edh_v7 <= X"140" ;          -- FF CRC V start field 2
      edh_v8 <= X"004" ;          -- FF CRC V end field 1
      edh_v9 <= X"13D" ;          -- FF CRC V end field 2
    END IF ;
  END PROCESS ;


  -- Horiz & vert counters
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      hcnt <= (OTHERS => '0') ;
      vcnt <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( trs = "011" AND delv = '0' ) THEN    -- Rising edge of TRS-V when TRS-F=0
          hcnt <= hload ;
          vcnt <= vload ;
        ELSE
          IF ( hcnt = hmax ) THEN
            IF ( vcnt = vmax ) THEN
              vcnt <= X"000" ;
            ELSE
              vcnt <= vcnt + '1' ;
            END IF ;
            hcnt <= X"000" ;
          ELSE
            hcnt <= hcnt + '1' ;
          END IF ;
        END IF ;
      END IF ;      
    END IF;
  END PROCESS ;


  -- EDH CRC calculation timing
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      ap_v <= '0' ;
      edh_ap_tim <= '0' ;
      edh_ff_tim <= '0' ;
    ELSIF RISING_EDGE(vclk) THEN
      IF (vclken = '1') THEN
        IF ( vcnt = edh_v2 OR vcnt = edh_v3 ) THEN
          ap_v <= '1' ;
        ELSIF ( vcnt = edh_v4 OR vcnt = edh_v5 ) THEN
          ap_v <= '0' ;
        END IF ;

        IF ( hcnt = edh_h1 ) THEN
          edh_ap_tim <= ap_v ;
        ELSIF ( hcnt = edh_h2 ) THEN
          edh_ap_tim <= '0' ;
        END IF ;

        IF ( hcnt = edh_h3 AND ( vcnt = edh_v6 OR vcnt = edh_v7 ) ) THEN
          edh_ff_tim <= '1' ;
        ELSIF ( hcnt = edh_h4 AND ( vcnt = edh_v8 OR vcnt = edh_v9 ) ) THEN
          edh_ff_tim <= '0' ;
        END IF ;
      END IF;
    END IF ;
  END PROCESS ;

      
-- Done
END RTL ;

