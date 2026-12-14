-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: i2s_input.vhd,v $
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
-- $Revision: 1.2 $ $Date: 2008/10/21 17:42:38 $
--
-- Description:
-- Receive audio data over I2S and create audio packets.
--
-- ------------------------------------------------------------------------------
-- $Id: i2s_input.vhd,v 1.2 2008/10/21 17:42:38 justin.sibley Exp $
-- $Name: $
-- $Log: i2s_input.vhd,v $
-- Revision 1.2  2008/10/21 17:42:38  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:16  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

library work;
USE work.ipt_include.all;

ENTITY i2s_input IS
PORT
(
  rstN        : IN STD_LOGIC ;                        -- Master reset input
  sck         : IN STD_LOGIC ;                        -- I2S bit clock input (at 50x audio sample rate)
  ws          : IN STD_LOGIC ;                        -- I2S word select input
  sdi         : IN STD_LOGIC ;                        -- I2S serial audio data input
  vclk        : IN STD_LOGIC ;                        -- Reference video clock
  vclken      : IN STD_LOGIC ;                        -- Video clock enable
  rtrig       : IN STD_LOGIC ;                        -- Read trigger for audio FIFO
  hdN         : IN STD_LOGIC ;                        -- 0=HD, 1=SD
  csb         : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;    -- Channel status block
  hdpckt      : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;    -- HD data packets formatted for insertion
  sdpckt      : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     -- SD data packets formatted for insertion
) ;
END ENTITY i2s_input ;


ARCHITECTURE RTL OF i2s_input IS

  SIGNAL zero, cbit, pbit, xbit   : STD_LOGIC ;
  SIGNAL p20, p24                 : STD_LOGIC ;
  SIGNAL rlsb, wsdel, wlsb, wena  : STD_LOGIC ;
  SIGNAL apar                     : STD_LOGIC_VECTOR(1 DOWNTO 0) ;
  SIGNAL pkcnt                    : STD_LOGIC_VECTOR(4 DOWNTO 0) ;
  SIGNAL bcnt                     : STD_LOGIC_VECTOR(5 DOWNTO 0) ;
  SIGNAL csbcnt, blk              : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL read_addr, write_addr    : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL wadd, radd               : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
  SIGNAL sreg                     : STD_LOGIC_VECTOR(23 DOWNTO 0) ;
  SIGNAL wdat, rdat, rdel         : STD_LOGIC_VECTOR(31 DOWNTO 0) ;
  
  SIGNAL w_aud                    : STD_LOGIC_VECTOR(23 downto 0);

BEGIN

  -- Bit counter
  PROCESS ( rstN, sck )
  BEGIN
    IF ( rstN = '0' ) THEN
      wsdel <= '0' ;
      bcnt  <= "000000" ;
    ELSIF RISING_EDGE ( sck ) THEN
      wsdel <= ws ;
      IF ( wsdel = '1' AND ws = '0' ) THEN
        bcnt <= "000000" ;
      ELSE
        bcnt <= bcnt + 1 ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Write address enable & LSB
  PROCESS ( sck )
  BEGIN
    IF RISING_EDGE ( sck ) THEN
      IF ( bcnt = "010111" ) THEN   
        wlsb <= '0' ;
        wena <= '1' ;
      ELSIF ( bcnt = "110111" ) THEN  
        wlsb <= '1' ;
        wena <= '1' ;
      ELSE
        wlsb <= '0' ;
        wena <= '0' ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Main address counter
  PROCESS ( rstN, sck )
  BEGIN
    IF ( rstN = '0' ) THEN
      write_addr <= (OTHERS => '0') ;
    ELSIF RISING_EDGE ( sck ) THEN
      IF ( bcnt = "110110" ) THEN
        write_addr <= write_addr + 1 ;
      END IF ;
    END IF ;
  END PROCESS ;

  wadd <= ( write_addr & wlsb ) ;


  -- Parity bit calculations
  p20 <= sreg(22) XOR sreg(21) XOR sreg(20) XOR sreg(19) XOR 
         sreg(18) XOR sreg(17) XOR sreg(16) XOR sreg(15) XOR 
         sreg(14) XOR sreg(13) XOR sreg(12) XOR sreg(11) XOR 
         sreg(10) XOR sreg(9)  XOR sreg(8)  XOR sreg(7)  XOR 
         sreg(6)  XOR sreg(5)  XOR sreg(4)  XOR sreg(3) ;
  p24 <= p20      XOR sreg(2)  XOR sreg(1)  XOR sreg(0)  XOR sdi ;


  -- Input data shift register
  PROCESS ( sck )
  BEGIN
    IF RISING_EDGE ( sck ) THEN
      sreg <= ( sreg(22 DOWNTO 0) & sdi) ;
      apar <= ( p24 & p20 ) ;
    END IF ;
  END PROCESS ;

  wdat <= ( "000000" & apar & sreg(23 DOWNTO 0) ) ;

  process (wena,wdat) begin
    if wena = '1' then
      w_aud <= wdat(23 downto 0);
    end if;
  end process;


  -- BlockRAM mapping: Port A = audio out, Port B = i2s audio in
  i2s_input_fifo_ram : ram_dual_generic_w32
  PORT MAP
  (
    CLKA  => sck,
    ADDRA => wadd,
    ENA   => '1',
    WEA   => wena,
    DIA   => wdat,
    
    CLKB  => vclk,
    ADDRB => radd,
    ENB   => vclken,
    DOB   => rdat
  );
  
  
  -- Prolong 'rdat' by one clock
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        rdel <= rdat ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Create Channel Status Block
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      zero   <= '0' ;
      csbcnt <= (OTHERS => '0') ;
      blk    <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( rtrig = '1' ) THEN
          IF ( csbcnt(2 DOWNTO 0) = "000" ) THEN
            CASE csbcnt(7 DOWNTO 3) IS
              WHEN "00000" => blk <= csb(7 DOWNTO 0) ;
              WHEN "00001" => blk <= csb(15 DOWNTO 8) ;
              WHEN "00010" => blk <= csb(23 DOWNTO 16) ;
              WHEN "10111" => blk <= csb(31 DOWNTO 24) ;
              WHEN OTHERS  => blk <= X"00" ;
            END CASE ;
          ELSE
            blk <= ( '0' & blk(7 DOWNTO 1) ) ;
          END IF ;
          IF ( csbcnt = X"BF" ) THEN
            csbcnt <= X"00" ;
          ELSE
            csbcnt <= csbcnt + '1' ;
          END IF ;
          IF ( csbcnt = X"00" ) THEN
            zero <= '1' ;
          ELSE
            zero <= '0' ;
          END IF ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  cbit <= blk(0) ;
  xbit <= zero XOR cbit ;
  pbit <= rdel(24) XOR xbit ;


  -- Create audio data packets by reading data from block RAM and mixing with CSB
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      pkcnt     <= (OTHERS => '0') ;
      hdpckt    <= (OTHERS => '0') ;
      sdpckt    <= (OTHERS => '0') ;
      read_addr <= (OTHERS => '0') ;
      rlsb      <= '0' ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( rtrig = '1' ) THEN
          pkcnt <= "00001" ;
        ELSIF ( pkcnt = "10001" ) THEN
          pkcnt <= "00000" ;
        ELSIF ( pkcnt /= "00000" ) THEN
          pkcnt <= pkcnt + '1' ;
        END IF ;
        
        CASE pkcnt IS
          WHEN "00010" => hdpckt <= rdat(3 DOWNTO 0) & zero & "000" ;
          WHEN "00011" => hdpckt <= rdat(11 DOWNTO 4) ;
          WHEN "00100" => hdpckt <= rdat(19 DOWNTO 12) ;
          WHEN "00101" => hdpckt <= ( rdat(25) XOR cbit ) & cbit & "00" & rdat(23 DOWNTO 20) ;
          WHEN "00110" => hdpckt <= rdat(3 DOWNTO 0) & "0000" ;
          WHEN "00111" => hdpckt <= rdat(11 DOWNTO 4) ;
          WHEN "01000" => hdpckt <= rdat(19 DOWNTO 12) ;
          WHEN "01001" => hdpckt <= ( rdat(25) XOR cbit ) & cbit & "00" & rdat(23 DOWNTO 20) ;
          WHEN "01010" => hdpckt <= "0000" & zero & "000" ;
          WHEN "01011" => hdpckt <= "00000000" ;
          WHEN "01100" => hdpckt <= "00000000" ;
          WHEN "01101" => hdpckt <= '0' & cbit & "000000" ;
          WHEN "01110" => hdpckt <= "00000000" ;
          WHEN "01111" => hdpckt <= "00000000" ;
          WHEN "10000" => hdpckt <= "00000000" ;
          WHEN "10001" => hdpckt <= '0' & cbit & "000000" ;
          WHEN OTHERS  => NULL ;
         END CASE ;
        
        CASE pkcnt IS
          WHEN "00001" => sdpckt <= ( NOT rdat(18) & rdat(18 DOWNTO 10)                  ) & ( NOT rdat(9) & rdat(9 DOWNTO 4) & "00" & zero       ) ;
          WHEN "00010" => sdpckt <= ( NOT rdat(9) & rdat(9 DOWNTO 4) & "01" & zero       ) & ( NOT pbit & pbit & cbit & "00" & rdel(23 DOWNTO 19) ) ;
          WHEN "00011" => sdpckt <= ( pbit & NOT pbit & cbit & "00" & rdel(23 DOWNTO 19) ) & ( NOT rdel(18) & rdel(18 DOWNTO 10)                  ) ;
          WHEN "00100" => sdpckt <= ( "1000000000"                       ) & ( "100000010" & zero                 ) ;
          WHEN "00101" => sdpckt <= ( "100000011" & zero                 ) & ( xbit & NOT xbit & cbit & "0000000" ) ;
          WHEN "00110" => sdpckt <= ( NOT xbit & xbit & cbit & "0000000" ) & ( "1000000000"                       ) ;
          WHEN OTHERS  => NULL ;
        END CASE ;
        
        -- Block RAM read address
        IF ( hdN = '0' AND pkcnt = "01000" ) OR ( hdN = '1' AND rtrig = '1' ) THEN
          read_addr <= read_addr + '1' ;
          rlsb <= '0' ;
        ELSIF ( hdN = '0' AND pkcnt = "00100" ) OR ( hdN = '1' AND pkcnt = "00010" ) THEN
          rlsb <= '1' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  radd <= ( read_addr & rlsb ) ;


-- Finished
END RTL ;
