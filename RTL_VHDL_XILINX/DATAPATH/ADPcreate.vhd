-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ADPcreate.vhd,v $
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
-- $Revision: 1.3 $ $Date: 2008/11/20 18:00:34 $
--
-- Description:
-- Audio Data Packet Creation
-- ------------------------------------------------------------------------------
-- $Id: ADPcreate.vhd,v 1.3 2008/11/20 18:00:34 justin.sibley Exp $
-- $Name: $
-- $Log: ADPcreate.vhd,v $
-- Revision 1.3  2008/11/20 18:00:34  justin.sibley
-- *** empty log message ***
--
-- Revision 1.2  2008/08/15 19:28:03  justin.sibley
-- Fix some project build bugs
-- Fix audio timing
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
-- Initial Checkin post divide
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
-- Revision 1.2  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

-- synthesis translate_off 
-- LIBRARY unisim ;
-- USE unisim.ALL ;
-- synthesis translate_on

library work;
use work.ipt_include.all;

ENTITY ADPcreate IS
PORT
(
  rstN          : IN STD_LOGIC ;                        -- Master reset input
  pclk          : IN STD_LOGIC ;                        -- cpu clock at 64M
  csN           : IN STD_LOGIC ;                        -- CPU chip select
  weN           : IN STD_LOGIC ;                        -- CPU write enable
  addr          : IN STD_LOGIC_VECTOR(8 DOWNTO 0) ;     -- CPU address bus
  data          : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;    -- CPU data bus
  vclk          : IN STD_LOGIC ;                        -- Reference video clock at 74.25MHz
  vclken        : IN STD_LOGIC ;                        -- Reference video clock at 74.25MHz
  rtrig         : IN STD_LOGIC ;                        -- Read trigger for audio FIFO
  hdN           : IN STD_LOGIC ;                        -- 0=HD, 1=SD
  csb           : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;    -- Channel status block
  incr1         : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 1
  incr2         : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 2
  incr3         : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 3
  incr4         : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 4
  hdpckt        : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;    -- HD data packets formatted for insertion
  sdpckt        : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     -- SD data packets formatted for insertion
) ;
END ENTITY ADPcreate ;


ARCHITECTURE RTL OF ADPcreate IS

  SIGNAL zero, cpu_we, cbit, pbit : STD_LOGIC ;
  SIGNAL pkcnt                    : STD_LOGIC_VECTOR(4 DOWNTO 0) ;
  SIGNAL bcnt, blk                : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL cpu_ad, add, radd        : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
  SIGNAL add1, add2, add3, add4   : STD_LOGIC_VECTOR(8 DOWNTO 0) ;
  SIGNAL tone, dtone              : STD_LOGIC_VECTOR(31 DOWNTO 0) ;
  SIGNAL tone1,tone2,tone3,tone4  : STD_LOGIC_VECTOR(7 DOWNTO 0);
  

BEGIN

  -- BlockRAM mapping: Port B = Audio out, Port A = CPU in
  Waveform : ram_dual_generic_w32
  GENERIC MAP
  (
    INIT_00 => X"01045F3D0303BFA903031FF0010280180101E028010140240300A01500000000",
    INIT_01 => X"000953C90008B63A0108185403077A1F0006DBA001063CDE02059DDE0004FEA6",
    INIT_02 => X"000E3156000D9750000CFCC3020C61B7010BC631000B2A36020A8DCD0009F0FC",
    INIT_03 => X"0312EBE5011256E40211C12E01112AC8001093BA020FFC07010F63B7000ECAD0",
    INIT_04 => X"021777CE0116E941021659D20215C987021538640314A670021413B10113802B",
    INIT_05 => X"011BC9DB021B4322031ABB5C011A328E0119A8BE03191DF00218922B03180573",
    INIT_06 => X"031FD765031F59CC011EDAFE001E5AFF021DD9D4001D5783021CD411011C4F81",
    INIT_07 => X"0323966F0323232C0222AE8E032238990321C153032148BF0120CEE4012053C4",
    INIT_08 => X"0326FDBC002695EA00262C9C0325C1D5032555990324E7EC012478D403240853",
    INIT_09 => X"012A04E80229A98801294C8D0028EDFA03288DD300282C1C0027C8D90127640D",
    INIT_0A => X"012CA47B012C566E012C06AB032BB536022B6212022B0D41022AB6C8002A5EA9",
    INIT_0B => X"012ED5FE002E9605032E543F022E10B1032DCB5C012D8442012D3B68032CF0CF",
    INIT_0C => X"03309409013062C101302F9B032FFA99022FC3BE032F8B0C022F5084002F142A",
    INIT_0D => X"0031DA500131B8320331942A02316E380031465F00311C9F0030F0FA0130C372",
    INIT_0E => X"0332A5AF0032931002327E7D003267F903324F830032351C033218C60231FA82",
    INIT_0F => X"0332F42F0232F13D0232EC540132E5740232DC9E0232D1D20032C5100032B65A",
    INIT_10 => X"0032C5100232D1D20232DC9E0132E5740232EC540232F13D0332F42F0232F52B",
    INIT_11 => X"033218C60032351C03324F83003267F902327E7D003293100332A5AF0032B65A",
    INIT_12 => X"0030F0FA00311C9F0031465F02316E380331942A0131B8320031DA500231FA82",
    INIT_13 => X"022F5084032F8B0C022FC3BE032FFA9901302F9B013062C1033094090130C372",
    INIT_14 => X"012D3B68012D8442032DCB5C022E10B1032E543F002E9605012ED5FE002F142A",
    INIT_15 => X"022AB6C8022B0D41022B6212032BB536012C06AB012C566E012CA47B032CF0CF",
    INIT_16 => X"0027C8D900282C1C03288DD30028EDFA01294C8D0229A988012A04E8002A5EA9",
    INIT_17 => X"012478D40324E7EC032555990325C1D500262C9C002695EA0326FDBC0127640D",
    INIT_18 => X"0120CEE4032148BF0321C153032238990222AE8E0323232C0323966F03240853",
    INIT_19 => X"021CD411001D5783021DD9D4001E5AFF011EDAFE031F59CC031FD765012053C4",
    INIT_1A => X"0218922B03191DF00119A8BE011A328E031ABB5C021B4322011BC9DB011C4F81",
    INIT_1B => X"021413B10314A670021538640215C987021659D20116E941021777CE03180573",
    INIT_1C => X"010F63B7020FFC07001093BA01112AC80211C12E011256E40312EBE50113802B",
    INIT_1D => X"020A8DCD000B2A36010BC631020C61B7000CFCC3000D9750000E3156000ECAD0",
    INIT_1E => X"02059DDE01063CDE0006DBA003077A1F010818540008B63A000953C90009F0FC",
    INIT_1F => X"0300A015010140240101E0280102801803031FF00303BFA901045F3D0004FEA6",
    INIT_20 => X"03FBA0C301FC405700FCE01001FD7FE801FE1FD803FEBFDC01FF5FEB00000000",
    INIT_21 => X"02F6AC3700F749C603F7E7AC01F885E100F9246001F9C32202FA622200FB015A",
    INIT_22 => X"00F1CEAA03F268B002F3033D00F39E4903F439CF00F4D5CA00F5723302F60F04",
    INIT_23 => X"01ED141B03EDA91C02EE3ED201EED53800EF6C4600F003F903F09C4903F13530",
    INIT_24 => X"02E8883203E916BF02E9A62E00EA367900EAC79C00EB599000EBEC4F03EC7FD5",
    INIT_25 => X"03E4362502E4BCDE01E544A401E5CD7201E6574200E6E21000E76DD501E7FA8D",
    INIT_26 => X"01E0289B01E0A63401E1250202E1A50100E2262C02E2A87D00E32BEF03E3B07F",
    INIT_27 => X"01DC699101DCDCD402DD517201DDC76701DE3EAD01DEB74103DF311C03DFAC3C",
    INIT_28 => X"01D9024400D96A1602D9D36401DA3E2B01DAAA6701DB181403DB872C01DBF7AD",
    INIT_29 => X"01D5FB1802D6567803D6B37300D7120601D7722D02D7D3E402D8372703D89BF3",
    INIT_2A => X"03D35B8501D3A99203D3F95503D44ACA02D49DEE00D4F2BF02D5493802D5A157",
    INIT_2B => X"01D12A0202D169FB01D1ABC100D1EF4F01D234A401D27BBE01D2C49801D30F31",
    INIT_2C => X"01CF6BF703CF9D3F03CFD06501D0056702D03C4201D074F400D0AF7C00D0EBD6",
    INIT_2D => X"03CE25B001CE47CE03CE6BD602CE91C802CEB9A102CEE36100CF0F0601CF3C8E",
    INIT_2E => X"01CD5A5103CD6CF000CD818302CD980701CDB07D02CDCAE403CDE73A02CE057E",
    INIT_2F => X"01CD0BD100CD0EC300CD13AC03CD1A8C02CD236202CD2E2E03CD3AF000CD49A6",
    INIT_30 => X"03CD3AF002CD2E2E02CD236203CD1A8C00CD13AC00CD0EC301CD0BD100CD0AD5",
    INIT_31 => X"03CDE73A02CDCAE401CDB07D02CD980700CD818303CD6CF001CD5A5100CD49A6",
    INIT_32 => X"00CF0F0602CEE36102CEB9A102CE91C803CE6BD601CE47CE03CE25B002CE057E",
    INIT_33 => X"00D0AF7C01D074F402D03C4201D0056703CFD06503CF9D3F01CF6BF701CF3C8E",
    INIT_34 => X"01D2C49801D27BBE01D234A400D1EF4F01D1ABC102D169FB01D12A0200D0EBD6",
    INIT_35 => X"02D5493800D4F2BF02D49DEE03D44ACA03D3F95501D3A99203D35B8501D30F31",
    INIT_36 => X"02D8372702D7D3E401D7722D00D7120603D6B37302D6567801D5FB1802D5A157",
    INIT_37 => X"03DB872C01DB181401DAAA6701DA3E2B02D9D36400D96A1601D9024403D89BF3",
    INIT_38 => X"03DF311C01DEB74101DE3EAD01DDC76702DD517201DCDCD401DC699101DBF7AD",
    INIT_39 => X"00E32BEF02E2A87D00E2262C02E1A50101E1250201E0A63401E0289B03DFAC3C",
    INIT_3A => X"00E76DD500E6E21001E6574201E5CD7201E544A402E4BCDE03E4362503E3B07F",
    INIT_3B => X"00EBEC4F00EB599000EAC79C00EA367902E9A62E03E916BF02E8883201E7FA8D",
    INIT_3C => X"03F09C4900F003F900EF6C4601EED53802EE3ED203EDA91C01ED141B03EC7FD5",
    INIT_3D => X"00F5723300F4D5CA03F439CF00F39E4902F3033D03F268B000F1CEAA03F13530",
    INIT_3E => X"02FA622201F9C32200F9246001F885E103F7E7AC00F749C602F6AC3702F60F04",
    INIT_3F => X"01FF5FEB03FEBFDC01FE1FD801FD7FE800FCE01001FC405703FBA0C300FB015A"
  )
  PORT MAP
  (
    CLKB   => vclk,
    ENB    => vclken,
    ADDRB  => radd,
    DOB    => tone,

    CLKA   => pclk,
    ENA    => '1',
    WEA    => cpu_we,
    ADDRA  => addr,
    DIA    => data
  ) ;


  -- Block RAM CPU write enable
  cpu_we <= '1' WHEN ( csN = '0' AND weN = '0' ) ELSE '0' ;


  -- Prolong 'tone' by one clock
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        dtone <= tone ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Create Channel Status Block
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      zero <= '0' ;
      bcnt <= (OTHERS => '0') ;
      blk <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( rtrig = '1' ) THEN
          IF ( bcnt(2 DOWNTO 0) = "000" ) THEN
            CASE bcnt(7 DOWNTO 3) IS
              WHEN "00000" => blk <= csb(7 DOWNTO 0) ;
              WHEN "00001" => blk <= csb(15 DOWNTO 8) ;
              WHEN "00010" => blk <= csb(23 DOWNTO 16) ;
              WHEN "10111" => blk <= csb(31 DOWNTO 24) ;
              WHEN OTHERS  => blk <= X"00" ;
            END CASE ;
          ELSE
            blk <= ( '0' & blk(7 DOWNTO 1) ) ;
          END IF ;
          IF ( bcnt = X"BF" ) THEN
            bcnt <= X"00" ;
          ELSE
            bcnt <= bcnt + '1' ;
          END IF ;
          IF ( bcnt = X"00" ) THEN
            zero <= '1' ;
          ELSE
            zero <= '0' ;
          END IF ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;

  cbit <= blk(0) ;
  pbit <= dtone(24) XOR zero XOR cbit ;

  tone1 <= tone(3 DOWNTO 0) & zero & "000" ;
  tone2 <= tone(11 DOWNTO 4) ;
  tone3 <= tone(19 DOWNTO 12) ;
  tone4 <= ( tone(25) XOR cbit ) & cbit & "00" & tone(23 DOWNTO 20) ;

  
  -- Create audio data packets by reading data from blockRAM and mixing with CSB
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      pkcnt  <= (OTHERS => '0') ;
      hdpckt <= (OTHERS => '0') ;
      sdpckt <= (OTHERS => '0') ;
      add1   <= (OTHERS => '0') ;
      add2   <= (OTHERS => '0') ;
      add3   <= (OTHERS => '0') ;
      add4   <= (OTHERS => '0') ;
      add    <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN

        IF ( rtrig = '1' ) THEN
          pkcnt <= "00001" ;
        ELSIF ( pkcnt = "10001" ) THEN
          pkcnt <= "00000" ;
        ELSIF ( pkcnt /= "00000" ) THEN
          pkcnt <= pkcnt + '1' ;
        END IF ;

        CASE pkcnt(1 downto 0) IS
          WHEN "10" => hdpckt <= tone1;
          WHEN "11" => hdpckt <= tone2;
          WHEN "00" => hdpckt <= tone3;
          WHEN "01" => hdpckt <= tone4;
          WHEN OTHERS  => NULL ;
        END CASE ;

        CASE pkcnt IS
          WHEN "00001" => sdpckt <= ( NOT tone(18) & tone(18 DOWNTO 10)                   ) & ( NOT tone(9) & tone(9 DOWNTO 4) & "00" & zero        ) ;
          WHEN "00010" => sdpckt <= ( NOT tone(9) & tone(9 DOWNTO 4) & "01" & zero        ) & ( NOT pbit & pbit & cbit & "00" & dtone(23 DOWNTO 19) ) ;
          WHEN "00011" => sdpckt <= ( pbit & NOT pbit & cbit & "00" & dtone(23 DOWNTO 19) ) & ( NOT dtone(18) & dtone(18 DOWNTO 10)                 ) ;
          WHEN "00100" => sdpckt <= ( NOT tone(18) & tone(18 DOWNTO 10)                   ) & ( NOT tone(9) & tone(9 DOWNTO 4) & "10" & zero        ) ;
          WHEN "00101" => sdpckt <= ( NOT tone(9) & tone(9 DOWNTO 4) & "11" & zero        ) & ( pbit & NOT pbit & cbit & "00" & dtone(23 DOWNTO 19) ) ;
          WHEN "00110" => sdpckt <= ( NOT pbit & pbit & cbit & "00" & dtone(23 DOWNTO 19) ) & ( NOT dtone(18) & dtone(18 DOWNTO 10)                 ) ;
          WHEN OTHERS  => NULL ;
        END CASE ;

        -- Tone addresses
        IF ( hdN = '0' AND pkcnt = "00100" ) OR ( hdN = '1' AND rtrig = '1' ) THEN
          radd <= add2 ;
        ELSIF ( hdN = '0' AND pkcnt = "01000" ) OR ( hdN = '1' AND pkcnt = "00010" ) THEN
          radd <= add3 ;
        ELSIF ( hdN = '0' AND pkcnt = "01100" ) OR ( hdN = '1' AND pkcnt = "00011" ) THEN
          radd <= add4 ;
        ELSIF ( hdN = '0' AND pkcnt = "10000" ) OR ( hdN = '1' AND pkcnt = "00101" ) THEN
          radd <= add1 ;
        END IF ;

        -- Increment tone counts
        IF ( incr1 = X"00" ) THEN
          add1 <= (OTHERS => '0') ;
        ELSIF ( hdN = '0' AND pkcnt = "10000" ) OR ( hdN = '1' AND pkcnt = "00101" ) THEN
          add1 <= add1 + ( '0' & incr1 ) ;
        END IF ;
        IF ( incr2 = X"00" ) THEN
          add2 <= (OTHERS => '0') ;
        ELSIF ( hdN = '0' AND pkcnt = "10000" ) OR ( hdN = '1' AND pkcnt = "00101" ) THEN
          add2 <= add2 + ( '0' & incr2 ) ;
        END IF ;
        IF ( incr3 = X"00" ) THEN
          add3 <= (OTHERS => '0') ;
        ELSIF ( hdN = '0' AND pkcnt = "10000" ) OR ( hdN = '1' AND pkcnt = "00101" ) THEN
          add3 <= add3 + ( '0' & incr3 ) ;
        END IF ;
        IF ( incr4 = X"00" ) THEN
          add4 <= (OTHERS => '0') ;
        ELSIF ( hdN = '0' AND pkcnt = "10000" ) OR ( hdN = '1' AND pkcnt = "00101" ) THEN
          add4 <= add4 + ( '0' & incr4 ) ;
        END IF ;

      END IF ;
    END IF ;
  END PROCESS ;


-- Finished
END RTL ;
