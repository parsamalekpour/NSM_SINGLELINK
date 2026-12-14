-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: AudioOut.vhd,v $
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
-- This file is the top-level module for controlling the embedded audio generator.
--
-- ------------------------------------------------------------------------------
-- $Id: AudioOut.vhd,v 1.0 2008/11/20 18:00:35 justin.sibley Exp $
-- $Name: $
-- $Log: AudioOut.vhd,v $
-- Revision 1.0  2008/11/20 18:00:35  justin.sibley
-- *** empty log message ***
--
-----------------------------------------------

LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

LIBRARY work ;
USE work.ipt_include.ALL;


ENTITY AudioOut IS
PORT
(                                           
  rstN            : IN STD_LOGIC ;                         -- Master reset input
  vclk            : IN STD_LOGIC ;                         -- Internal pixel clock
  vclken          : IN STD_LOGIC ;                         -- Video clock enable
  pclk            : IN STD_LOGIC ;                         -- Cpu clock 48MHz
  aclk            : IN STD_LOGIC ;                         -- Audio clock at 1000 x 48kHz = 48MHz
  audclk          : OUT STD_LOGIC;                         -- 48 K Audio clock out for test
  sck             : IN STD_LOGIC ;                         -- I2S bit clock input (at 50x audio sample rate = 2.4MHz)
  ws              : IN STD_LOGIC ;                         -- I2S word select input
  sdi             : IN STD_LOGIC ;                         -- I2S serial audio data input
  csN             : IN STD_LOGIC ;                         -- CPU chip select
  weN             : IN STD_LOGIC ;                         -- CPU write enable
  addr            : IN STD_LOGIC_VECTOR(8 DOWNTO 0) ;      -- CPU address bus
  data            : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;     -- CPU data bus
  format          : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Selected video format
  freq            : IN STD_LOGIC_VECTOR(2 DOWNTO 0);       -- Input video freq
  insert          : IN STD_LOGIC ;                         -- Insert audio enable
  atrig           : IN STD_LOGIC ;                         -- Trigger to start audio embed on video
  vctrl           : IN STD_LOGIC ;                         -- Line select for audio control packet
  vswitch         : IN STD_LOGIC ;                         -- Video switching line
  grpsel          : IN STD_LOGIC_VECTOR(1 DOWNTO 0) ;      -- Selected group number
  extsel          : IN STD_LOGIC ;                         -- External I2S audio input select
  acprate         : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;      -- Sampling frequency & sync/async
  incr1           : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 1
  incr2           : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 2
  incr3           : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 3
  incr4           : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Frequency increment, channel 4
  csb             : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;     -- Channel status block
  audfrm          : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;      -- Audio frame number
  smpte352_in     : IN STD_LOGIC ;                         -- SMPTE 352 enable pulse in
  smpte352_out    : OUT STD_LOGIC ;                        -- SMPTE 352 enable pulse out - delayed
  vin             : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;     -- Channel A video ready for audio insertion
  vout            : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)      -- Video A with embedded audio
) ;
END ENTITY AudioOut ;
                                                  

ARCHITECTURE RTL OF AudioOut IS                    

  COMPONENT i2s_input
  PORT
  (
    rstN           : IN STD_LOGIC ;                        -- Master reset input
    sck            : IN STD_LOGIC ;                        -- I2S bit clock input (at 50x audio sample rate)
    ws             : IN STD_LOGIC ;                        -- I2S word select input
    sdi            : IN STD_LOGIC ;                        -- I2S serial audio data input
    vclk           : IN STD_LOGIC ;                        -- Reference video clock
    vclken         : IN STD_LOGIC ;                        -- Video clock enable
    rtrig          : IN STD_LOGIC ;                        -- Read trigger for audio FIFO
    hdN            : IN STD_LOGIC ;                        -- 0=HD, 1=SD
    csb            : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;    -- Channel status block
    hdpckt         : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;    -- HD data packets formatted for insertion
    sdpckt         : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     -- SD data packets formatted for insertion
  ) ;
  END COMPONENT ;

  COMPONENT ACPcreate
  PORT
  (
    rstN           : IN STD_LOGIC ;                        -- global reset input
    vclk           : IN STD_LOGIC ;                        -- Output video clock
    sd_hdN         : IN STD_LOGIC ;                        -- 0=HD, 1=SD
    atrig          : IN STD_LOGIC ;                        -- H-start pulse to initiate packet creation
    vctrl          : IN STD_LOGIC ;                        -- V-line for insertion
    audfrm         : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Audio frame count value
    acpgrp         : IN STD_LOGIC_VECTOR(1 DOWNTO 0) ;     -- Selected group number
    acprate        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     -- Rate value for group
    acpok          : OUT STD_LOGIC ;                       -- ACP packet enable
    output         : OUT  STD_LOGIC_VECTOR(9 DOWNTO 0)     -- ACP packet data
  ) ;
  END COMPONENT ;

  COMPONENT ADPcreate
  PORT
  (
    rstN           : IN STD_LOGIC ;                        -- Master reset input
    pclk           : IN STD_LOGIC ;                        -- cpu clock at 64M
    csN            : IN STD_LOGIC ;                        -- CPU chip select
    weN            : IN STD_LOGIC ;                        -- CPU write enable
    addr           : IN STD_LOGIC_VECTOR(8 DOWNTO 0) ;     -- CPU address bus
    data           : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;    -- CPU data bus
    vclk           : IN STD_LOGIC ;                        -- Reference video clock at 74.25MHz
    vclken         : IN STD_LOGIC ;                        -- Video clock enable
    rtrig          : IN STD_LOGIC ;                        -- Read trigger for audio FIFO
    hdN            : IN STD_LOGIC ;                        -- 0=HD, 1=SD
    csb            : IN STD_LOGIC_VECTOR(31 DOWNTO 0) ;    -- Channel status block
    incr1          : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 1
    incr2          : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 2
    incr3          : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 3
    incr4          : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- Frequency increment, channel 4
    hdpckt         : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) ;    -- HD audio packets to inserter
    sdpckt         : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     -- SD audio packets to inserter
  ) ;
  END COMPONENT ;

  COMPONENT AudioPkt
  PORT
  (
    rstN           : IN STD_LOGIC ;                        -- Master reset input
    vclk           : IN STD_LOGIC ;                        -- Output video clock
    vclken         : IN STD_LOGIC ;                        -- Video clock enable
    format         : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     -- Selected video format
    aclk           : IN STD_LOGIC ;                        -- Audio sample word clock at 48kHz
    grpsel         : IN STD_LOGIC_VECTOR(1 DOWNTO 0) ;     -- Selected group number
    extsel         : IN STD_LOGIC ;                        -- External I2S audio input select
    atrig          : IN STD_LOGIC ;                        -- Trigger pulse to start embedded sequence
    rtrig          : OUT STD_LOGIC ;                       -- Read trigger for audio FIFO
    vswitch        : IN STD_LOGIC ;                        -- Vertical line where audio is prohibited
    hdpckt         : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- HD audio packets from tone gen.
    sdpckt         : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    -- SD audio packets from tone gen.
    ehdpckt        : IN STD_LOGIC_VECTOR(7 DOWNTO 0) ;     -- HD audio packets from I2S input
    esdpckt        : IN STD_LOGIC_VECTOR(19 DOWNTO 0) ;    -- SD audio packets from I2S input
    adpok          : OUT STD_LOGIC ;                       -- ADP packet valid
    output         : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     -- ADP packet output
  ) ;
  END COMPONENT ;
  
  COMPONENT AudioClk IS
  PORT
  (
    rstb		       : IN STD_LOGIC ;											  -- Master reset input
    clk			       : IN STD_LOGIC ;											  -- Reference video clock at 74.25MHz
    freq           : IN STD_LOGIC_VECTOR(2 DOWNTO 0);     -- Input video freq
    clk48		       : OUT STD_LOGIC												-- 48kHz output clock derived from video
  ) ;
  END COMPONENT;

  SIGNAL acpok, adpok, rtrig, clk48   : STD_LOGIC ;
  SIGNAL adel, smpte_en, hdN          : STD_LOGIC ;
  SIGNAL hdpckt, ehdpckt              : STD_LOGIC_VECTOR(7 DOWNTO 0) ;
  SIGNAL acnt                         : STD_LOGIC_VECTOR(10 DOWNTO 0) ;
  SIGNAL a2cnt                        : STD_LOGIC_VECTOR(7 DOWNTO 0);
  SIGNAL acpdat                       : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
  SIGNAL sdpckt, esdpckt, adpdat      : STD_LOGIC_VECTOR(19 DOWNTO 0) ;
  
      
BEGIN                                              

  -- Format select
  hdN <= '1' WHEN ( format = I576_50 OR format = I486_60 ) ELSE '0' ;


  -- Read I2S input & convert to embedded packets
  i2s_input1 : i2s_input
  PORT MAP
  (
    rstN     => rstN,
    sck      => sck,
    ws       => ws,
    sdi      => sdi,
    vclk     => vclk,
    vclken   => vclken,
    rtrig    => rtrig,
    hdN      => hdN,
    csb      => csb,
    hdpckt   => ehdpckt,
    sdpckt   => esdpckt
  ) ;


  -- Create audio control packet
  ACPcreate1 : ACPcreate
  PORT MAP
  (
    rstN     => rstN,
    vclk     => vclk,
    sd_hdN   => hdN,
    atrig    => atrig,
    vctrl    => vctrl,
    audfrm   => audfrm,
    acpgrp   => grpsel,
    acprate  => acprate,
    acpok    => acpok,
    output   => acpdat
  ) ;


  -- Create audio data stream
  ADPcreate1 : ADPcreate
  PORT MAP
  (
    rstN     => rstN,
    pclk     => pclk,
    csN      => csN,
    weN      => weN,
    addr     => addr,
    data     => data,
    vclk     => vclk,
    vclken   => vclken,
    rtrig    => rtrig,
    hdN      => hdN,
    csb      => csb,
    incr1    => incr1,
    incr2    => incr2,
    incr3    => incr3,
    incr4    => incr4,
    hdpckt   => hdpckt,
    sdpckt   => sdpckt
  ) ;


  -- Create audio data packets from stream
  AudioPkt1 : AudioPkt
  PORT MAP
  (
    rstN     => rstN,    
    vclk     => vclk,
    vclken   => vclken,
    format   => format,
    aclk     => clk48,
    grpsel   => grpsel,
    extsel   => extsel,
    atrig    => atrig,
    rtrig    => rtrig,
    vswitch  => vswitch,
    hdpckt   => hdpckt,
    sdpckt   => sdpckt,
    ehdpckt  => ehdpckt,
    esdpckt  => esdpckt,
    adpok    => adpok,
    output   => adpdat
  ) ;


  -- Create 48kHz clock from video clock
  u_AudioClk : AudioClk
  PORT MAP
  (
    rstb		=> rstN,
    clk			=> vclk,
    freq    => freq,
    clk48		=> clk48		
  ) ;

  audclk <= clk48;


  -- Embedded audio insertion
  PROCESS (rstN,vclk)
  BEGIN
    IF ( rstN = '0' ) THEN
      vout <= (OTHERS => '0') ;
    ELSIF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( insert = '1' AND acpok = '1' AND hdN = '0' ) THEN
          vout(19 DOWNTO 10) <= acpdat ;
        ELSIF ( insert = '1' AND adpok = '1' AND hdN = '1' ) THEN
          vout(19 DOWNTO 10) <= adpdat(19 DOWNTO 10) ;
        ELSE
          vout(19 DOWNTO 10) <= vin(19 DOWNTO 10) ;
        END IF ;
        IF ( insert = '1' AND adpok = '1' ) THEN
          vout(9 DOWNTO 0) <= adpdat(9 DOWNTO 0) ;
        ELSE
          vout(9 DOWNTO 0) <= vin(9 DOWNTO 0) ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


  -- Delay the SMPTE 352 insert pulse until after the audio packet in SD
  PROCESS (vclk)
  BEGIN
    IF RISING_EDGE(vclk) THEN
      IF ( vclken = '1' ) THEN
        IF ( smpte352_in = '1' ) THEN
          smpte_en <= '1' ;
        ELSIF ( atrig = '1' ) THEN
          smpte_en <= '0' ;
        END IF ;
        
        adel <= adpok ;
        
        IF ( hdN = '0' OR insert = '0' ) THEN
          smpte352_out <= smpte352_in ;
        ELSIF ( adpok = '0' AND adel = '1' ) THEN
          smpte352_out <= smpte_en ;
        ELSE
          smpte352_out <= '0' ;
        END IF ;
      END IF ;
    END IF ;
  END PROCESS ;


-- Finished
END RTL ;

