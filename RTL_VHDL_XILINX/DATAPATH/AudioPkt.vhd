-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: AudioPkt.vhd,v $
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
-- $Revision: 1.2 $ $Date: 2008/11/20 18:00:35 $
--
-- Description:
-- This module generates the main embedded audio ANC packets for SD, HD, and 3G.
--
-- ------------------------------------------------------------------------------
-- $Id: AudioPkt.vhd,v 1.2 2008/11/20 18:00:35 justin.sibley Exp $
-- $Name: $
-- $Log: AudioPkt.vhd,v $
-- Revision 1.2  2008/11/20 18:00:35  justin.sibley
-- *** empty log message ***
--
-----------------------------------------------

LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;
USE ieee.numeric_std.ALL ;

LIBRARY work ;
USE work.ipt_include.ALL ;


ENTITY AudioPkt IS
PORT
(
  rstN          : IN STD_LOGIC ;                        -- Master reset input
  vclk          : IN STD_LOGIC ;                        -- Reference video clock at 13.5/74.25/148.5MHz
  vclken        : IN STD_LOGIC ;                        -- Video clock enable
  format        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     -- Video format
  aclk          : IN STD_LOGIC ;                        -- Audio sample word clock at 48kHz
  grpsel        : IN STD_LOGIC_VECTOR(1 DOWNTO 0) ;     -- Group embed ID
  extsel        : IN STD_LOGIC ;                        -- Selelct external I2S audio in
  atrig         : IN STD_LOGIC ;                        -- Trigger pulse to start embedded sequence
  rtrig         : OUT STD_LOGIC ;                       -- Read trigger for audio FIFO
  vswitch       : IN STD_LOGIC ;                        -- Vertical line where audio is prohibited
  hdpckt        : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- HD audio packets from tone generator
  sdpckt        : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    -- SD audio packets from tone generator
  ehdpckt       : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- HD audio packets from external I2S input
  esdpckt       : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    -- SD audio packets from external I2S input
  adpok         : OUT STD_LOGIC ;                       -- ADP packet valid
  output        : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     -- ADP packet output
) ;
END AudioPkt ;


ARCHITECTURE RTL OF AudioPkt IS
  
  TYPE HD_AUDIO_STATE IS (IDLE,ADF1,ADF2,ADF3,DID,DBN,DC,CLK1,CLK2,AUD,ECCS,CSS,PAD1,PAD2) ;
  SIGNAL hdstate  : HD_AUDIO_STATE ;

  TYPE SD_AUDIO_STATE IS (IDLE,ADF,DID,DBN,AUD,CSS,PAD1,PAD2) ;
  SIGNAL sdstate  : SD_AUDIO_STATE ;

  TYPE ECC_TYPE IS ARRAY(0 TO 5) OF STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL ecc    : ECC_TYPE ;

  SIGNAL samp, csena, rena, done, sd_hdN  : STD_LOGIC ;
  SIGNAL csdel, parena, eccena, mux, adel : STD_LOGIC ;
  SIGNAL dbpar, dcpar, gppar, hdpar       : STD_LOGIC ;
  SIGNAL qty                              : STD_LOGIC_VECTOR(2 DOWNTO 0) ;
  SIGNAL size, ucnt, scnt, mpfq           : STD_LOGIC_VECTOR(3 DOWNTO 0) ;
  SIGNAL ecci, dbnum, dcnum               : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL cs                               : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
  SIGNAL hdadp                            : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
  SIGNAL ckcnt, phdat                     : STD_LOGIC_VECTOR(12 DOWNTO 0) ;
  SIGNAL sdadp, par                       : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  
  COMPONENT AudClkFifo
  PORT
  (
    rstN          : IN STD_LOGIC ;                        -- Master reset input
    clk           : IN STD_LOGIC ;                        -- Reference video clock at 74.25MHz
    clken         : IN STD_LOGIC ;                        -- Reference video clock at 74.25MHz
    wena          : IN STD_LOGIC ;                        -- Write enable
    rena          : IN STD_LOGIC ;                        -- Read enable
    wdata         : IN STD_LOGIC_VECTOR(12 DOWNTO 0) ;    -- Input clock phase data 
    rdata         : OUT STD_LOGIC_VECTOR(12 DOWNTO 0) ;   -- Output clock phase data
    load          : OUT STD_LOGIC_VECTOR(3 DOWNTO 0)      -- Number of data points in FIFO grp A
  ) ;
  END COMPONENT ;


BEGIN

  -- Synchrononus FIFO for HD clock phase data storage
  AudClkFifo1 : AudClkFifo 
  PORT MAP
  (
    rstN    => rstN,
    clk     => vclk,
    clken   => vclken,
    wena    => samp,
    rena    => rena,
    wdata   => ckcnt,
    rdata   => phdat,
    load    => size
  ) ;

  -- SD or HD format
  sd_hdN <= '1' WHEN ( format = I576_50 OR format = I486_60 ) ELSE '0' ;


  -- Generate clock timing word 
  PROCESS (rstN,vclk) IS 
  BEGIN  
    IF ( rstN = '0' ) THEN
      ckcnt <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( atrig = '1' ) THEN
          ckcnt <= (OTHERS => '0') ;
        ELSE
          ckcnt <= ckcnt + '1' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;



  -- Derive sample pulse on rising edge of 48kHz audio clock (already synchronous with vclk)
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        adel <= aclk ;
        IF ( aclk = '1' AND adel = '0' ) THEN
          samp <= '1' ;
        ELSE
          samp <= '0' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Count number of samples per line
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( atrig = '1' ) THEN
          scnt <= "0000" ;
        ELSIF ( samp = '1' ) THEN
          scnt <= scnt + '1' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Count number of MPF bits to set
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( atrig = '1' ) THEN
          mpfq <= size - scnt ;
        ELSIF ( hdstate = CLK2 AND mpfq /= "0000" ) THEN
          mpfq <= mpfq - '1' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  mux <= '1' WHEN ( mpfq /= "0000" ) ELSE '0' ;


  -- Clock phase FIFO read control
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( hdstate = CLK1 ) OR ( sdstate = AUD AND ucnt = "0000" ) THEN
          rena <= '1' ;
        ELSE
          rena <= '0' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Count the quantity of samples to insert (limit: 4/line in SD, 3/line in 720p24-25-30, 2/line in HD formats, 1/line in 3G type A)
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( atrig = '1' ) THEN
          IF ( format = I576_50 OR format = I486_60 ) AND ( size > 3 ) THEN
            qty <= "100" ;
          ELSIF ( format = P720_24 OR format = P720_25 OR format = P720_30 ) AND ( size > 2 ) THEN
            qty <= "011" ;
          ELSIF ( format = P1080_50 OR format = P1080_60 ) AND ( size > 0 ) THEN
            qty <= "001" ;
          ELSIF ( size > 1 ) THEN
            qty <= "010" ;
          ELSE
            qty <= "00" & size(0) ;
          END IF ;
        ELSIF ( hdstate = AUD OR sdstate = AUD ) AND ( ucnt = "0000" ) THEN
          IF ( qty /= "000" ) THEN
            qty <= qty - 1 ;
          END IF ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  done <= '1' WHEN ( qty = "000" ) ELSE '0' ;


  -- Value of "DC" word
  PROCESS (vclk) IS
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( hdstate = ADF3 ) THEN
          dcnum <= X"18" ;                                               -- HD: Number of words per packet fixed at 0x18
        ELSIF ( sdstate = DID ) THEN
          dcnum <= ( "00" & qty & "000" ) + ( "000" & qty & "00" )  ;    -- SD: Number of words = (Qty*3)*4
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  dcpar <= dcnum(7) XOR dcnum(6) XOR dcnum(5) XOR dcnum(4) XOR dcnum(3) XOR dcnum(2) XOR dcnum(1) XOR dcnum(0) ;


  -- Data Block Number
  PROCESS (rstN,vclk) IS 
  BEGIN  
    IF ( rstN = '0' ) THEN
      dbnum <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( hdstate = DBN OR sdstate = DBN ) THEN
          IF ( dbnum = X"FF" ) THEN
            dbnum <= X"01" ;
          ELSE
            dbnum <= dbnum + '1' ;
          END IF ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  dbpar <= dbnum(7) XOR dbnum(6) XOR dbnum(5) XOR dbnum(4) XOR dbnum(3) XOR dbnum(2) XOR dbnum(1) XOR dbnum(0) ;


  -- Trigger to start audio tone generator read operation
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( sdstate = ADF ) OR ( sdstate = AUD AND ucnt = "0011" AND done = '0' ) OR ( hdstate = DBN ) THEN
          rtrig <= '1' ;
        ELSE
          rtrig <= '0';
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Group parity
  gppar <= grpsel(1) XOR grpsel(0) ;


  -- Audio Data Packet state machine (HD)
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      hdadp <= (OTHERS => '0') ;
      hdstate <= IDLE ;
    ELSIF RISING_EDGE(vclk) THEN
      CASE hdstate IS
        WHEN IDLE =>
          hdadp <= "1000000000" ;
          IF ( sd_hdN = '0' AND atrig = '1' AND vswitch = '0' AND size /= "0000" ) THEN
            hdstate <= ADF1 ;
          END IF ;
        WHEN ADF1 => 
           hdadp <= "0000000000" ;
          hdstate <= ADF2 ;
        WHEN ADF2 => 
           hdadp <= "1111111111" ;
          hdstate <= ADF3 ;
        WHEN ADF3 => 
           hdadp <= "1111111111" ;
          hdstate <= DID ;
        WHEN DID =>
          hdadp <= ( '0' & gppar & "111001" & NOT grpsel ) ;
          hdstate <= DBN ;
        WHEN DBN => 
          hdadp <= ( '0' & dbpar & dbnum ) ;
          hdstate <= DC ;
        WHEN DC => 
          hdadp <= ( "00" & dcnum ) ;
          hdstate <= CLK1 ;
        WHEN CLK1 => 
          hdadp <= ( "00" & phdat(7 DOWNTO 0) ) ;
          hdstate <= CLK2 ;
        WHEN CLK2 => 
          hdadp <= ( "0000" & phdat(12) & mux & phdat(11 DOWNTO 8) ) ;
          hdstate <= AUD ;
        WHEN AUD => 
          IF ( extsel = '1' ) THEN
            hdadp <= "00" & ehdpckt ;
          ELSE
            hdadp <= "00" & hdpckt ;
          END IF ;
          IF ( ucnt = "1111" ) THEN
            hdstate <= ECCS ;
          END IF ;
        WHEN ECCS => 
          IF ( ucnt = "0000" ) THEN
            hdadp <= ("00" & (ecci XOR ecc(1))) ;
          ELSE
            hdadp <= ("00" & ecc(TO_INTEGER(UNSIGNED(ucnt)))) ;
          END IF ;
          IF ( ucnt = "0101" ) THEN
            hdstate <= CSS ;
          END IF ;
        WHEN CSS => 
          hdadp <= "1000000000" ;
          IF ( done = '0' ) THEN
            hdstate <= ADF1 ;
          ELSE
            hdstate <= PAD1 ;
          END IF ;
        WHEN PAD1 =>
          hdadp <= "1000000000" ;
          hdstate <= PAD2 ;
        WHEN PAD2 =>
          hdadp <= "1000000000" ;
          hdstate <= IDLE ;
        WHEN OTHERS =>
          hdadp <= "1000000000" ;
          hdstate <= IDLE ;
      END CASE ;
    END IF ;
  END PROCESS ;


  -- Audio Data Packet state machine (SD)
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      sdadp <= (OTHERS => '0') ;
      sdstate <= IDLE ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        CASE sdstate IS
          WHEN IDLE =>
             sdadp <= ( "0001000000" & "1000000000" ) ;
            IF ( sd_hdN = '1' AND atrig = '1' AND vswitch = '0' ) THEN
              sdstate <= ADF ;
            END IF ;
          WHEN ADF => 
            sdadp <= ( "1111111111" & "0000000000" ) ;
            sdstate <= DID ;
          WHEN DID =>
            sdadp <= ( NOT gppar & gppar & "11111" & NOT grpsel & '1' & "1111111111" ) ;
            sdstate <= DBN ;
          WHEN DBN => 
            sdadp <= ( NOT dcpar & dcpar & dcnum & NOT dbpar & dbpar & dbnum ) ;
            sdstate <= AUD ;
          WHEN AUD => 
            IF ( extsel = '1' ) THEN
              sdadp <= esdpckt ;
            ELSE
              sdadp <= sdpckt ;
            END IF ;
            IF ( ucnt = "101" AND done = '1' ) THEN
              sdstate <= CSS ;
            END IF ;
          WHEN CSS => 
             sdadp <= ( "0001000000" & "1000000000" ) ;
            IF ( done = '0' ) THEN
              sdstate <= ADF ;
            ELSE
              sdstate <= PAD1 ;
            END IF ;
          WHEN PAD1 => 
            sdadp <= ( "0001000000" & "1000000000" ) ;
            sdstate <= PAD2 ;
          WHEN PAD2 => 
            sdadp <= ( "0001000000" & "1000000000" ) ;
            sdstate <= IDLE ;
          WHEN OTHERS =>
             sdadp <= ( "0001000000" & "1000000000" ) ;
            sdstate <= IDLE ;
        END CASE ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- User Data Word counter
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( hdstate = AUD ) OR ( hdstate = ECCS ) OR ( sdstate = AUD AND ucnt /= "0101" ) THEN
          ucnt <= ucnt + 1 ;
        ELSE
          ucnt <= "0000" ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Parity & ECC control signals
  PROCESS (rstN,vclk) IS 
  BEGIN
    IF ( rstN = '0' ) THEN
      eccena <= '0' ;
      parena <= '0' ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( hdstate = ADF1 ) THEN
        eccena <= '1' ;
      ELSIF ( hdstate = ECCS ) THEN  
        eccena <= '0' ;
      END IF ;

      IF ( hdstate = DID ) THEN
        parena <= '1' ;
      ELSIF ( hdstate = CSS ) THEN  
        parena <= '0' ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- ECC calculations
  ecci <= ecc(0) XOR hdadp(7 DOWNTO 0) ;

  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( eccena = '1' ) THEN  
        ecc(0) <= ecci XOR ecc(1) ;
        ecc(1) <= ecc(2) ;
        ecc(2) <= ecci XOR ecc(3) ;
        ecc(3) <= ecci XOR ecc(4) ;
        ecc(4) <= ecci XOR ecc(5) ;
        ecc(5) <= ecci ;
      ELSIF ( hdstate = CSS ) THEN
        ecc(0) <= (OTHERS => '0') ;
        ecc(1) <= (OTHERS => '0') ;
        ecc(2) <= (OTHERS => '0') ;
        ecc(3) <= (OTHERS => '0') ;
        ecc(4) <= (OTHERS => '0') ;
        ecc(5) <= (OTHERS => '0') ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Parity generator (for HD formats)
  hdpar <= hdadp(7) XOR hdadp(6) XOR hdadp(5) XOR hdadp(4) XOR hdadp(3) XOR hdadp(2) XOR hdadp(1) XOR hdadp(0) ;

  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( sd_hdN = '0' ) THEN
          IF ( parena = '1' ) THEN
            par <= "0000000000" & ( NOT hdpar & hdpar & hdadp(7 DOWNTO 0) ) ;
          ELSE
            par <= "0000000000" & hdadp ;
          END IF ;
        ELSE
          par <= sdadp ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Checksum generator
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN

        IF ( sd_hdN = '0' ) THEN
          csena <= parena ;
          IF ( csena = '0' ) THEN
            cs <= (OTHERS => '0') ;
          ELSE
            cs <= cs + par(18 DOWNTO 10) + par(8 DOWNTO 0) ;
          END IF ;
        ELSE
          IF ( sdstate = DBN ) THEN
            csena <= '1' ;
          ELSE
            csena <= '0' ;
          END IF ;
          IF ( csena = '1' ) THEN
            cs <= par(18 DOWNTO 10) ;
          ELSE  
            cs <= cs + par(18 DOWNTO 10) + par(8 DOWNTO 0) ;
          END IF ;
        END IF ;

        csdel <= csena ;

        IF ( sd_hdN = '0' AND csdel = '1' AND csena = '0' ) OR ( sdstate = PAD2 ) THEN 
          output <= "0001000000" & ( NOT cs(8) & cs ) ;
        ELSE
          output <= par ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Packet valid output
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( hdstate = ADF3 ) OR ( sdstate = DBN ) THEN
          adpok <= '1' ;
        ELSIF ( sd_hdN = '0' AND hdstate = IDLE ) OR ( sd_hdN = '1' AND sdstate = IDLE ) THEN
          adpok <= '0' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


-- Finished
END RTL ;

