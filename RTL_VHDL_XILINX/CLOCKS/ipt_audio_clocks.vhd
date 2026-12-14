-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_audio_clocks.vhd,v $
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
-- $Revision: 1.1 $ $Date: 2009/10/09 16:08:07 $
--
-- Description:
-- Top level module for xilinx clocks.  Implements two DCMS, with state machines
-- to control automatic reset on change of settigns or input.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_audio_clocks.vhd,v 1.1 2009/10/09 16:08:07 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_audio_clocks.vhd,v $
-- Revision 1.1  2009/10/09 16:08:07  justin.sibley
-- Updated clocking for audio firmware
--
-- ------------------------------------------------------------------------------

--! Use IEEE Library
library ieee;
--! Use Logic Elements
use ieee.std_logic_1164.all;
--! Use Arith Elements
use ieee.std_logic_arith.all;
--! Use Unsigned Elements
use ieee.std_logic_unsigned.all;

--! Use Unisim Library
library unisim;
use unisim.vcomponents.all;

--  ********************************************
--! @brief Audio clock generation
--  ********************************************
--! Generates various clocks for audio.
--! 
ENTITY ipt_audio_clocks IS
  GENERIC
  (
    G_RTL_SIM             :   boolean := FALSE;
    G_INCLUDE_AUDIO_HW    :   boolean := TRUE
  );
  PORT
  (
    fix_clk       :   in    std_logic;    --! Fixed rate/cpu bus clk
    fix_rst       :   in    std_logic;    --! Fixed/cpu reset signal
    
    pll_clk_p     :   in    std_logic;    --! 27MHz LVDS clock from LMH1982
    pll_clk_n     :   in    std_logic;    --! 27MHz LVDS clock from LMH1982
    pll_clk_out   :   out   std_logic;    --! 27MHz PLL Clock output
            
    pll_48KHz_clk :   out   std_logic;    --! 48KHz Clock derived from 27MHz PLL
    
    clk_24M576_p  :   in    std_logic;    --! Audio Clock in
    clk_24M576_n  :   in    std_logic;    --! Audio Clock in    
    clk_24M576_out:   out   std_logic;    --! Audio Clock out   
    
    i2s_bit_clk   :   out   std_logic;    --! 3.072MHz bit clock for i2s output (64*48KHz)
    i2s_bit_en    :   out   std_logic;    --! 3.072MHz pulse on 24.576MHz clock (high for one cycle, once per bit)
    i2s_ws_clk    :   out   std_logic     --! 48KHz clock for i2s l/r
    
  );
END ENTITY;

--! @brief RTL
ARCHITECTURE rtl OF ipt_audio_clocks IS

  SIGNAL pll_27M_clk      : std_logic;
  SIGNAL pclk_cnt         : STD_LOGIC_VECTOR(11 DOWNTO 0) := X"000";
  SIGNAL i_aud_clk        : STD_LOGIC := '0';


BEGIN

  -- ! 27MHz PLL Input
  u_lvds_pll_ibufgds:IBUFGDS
  GENERIC MAP
  (
    IOSTANDARD => "LVDS_25",
    DIFF_TERM => TRUE,
    IBUF_DELAY_VALUE => "6"
  )
  PORT MAP
  (
    I  => pll_clk_p,
    IB => pll_clk_n,
    O  => pll_27M_clk
  );
  
  pll_clk_out <= pll_27M_clk;
  
  --! @brief    Generate 48KHz sample clock from 27MHz PLL Clock
  --! @details  We need a signal that toggles at 96KHz (e.g. a 48KHz square wave), which is 27MHz/281.25.
  --!           To get this we count 281+281+281+282, which gives us a synchronous 48KHz clock
  PROCESS (pll_27M_clk) BEGIN
    IF (rising_edge(pll_27M_clk)) THEN
      IF pclk_cnt(11 DOWNTO 10) = "00" THEN
        IF (pclk_cnt(9 DOWNTO 0) = 281) THEN
          pclk_cnt(9 DOWNTO 0) <= (Others => '0');
          pclk_cnt(11 DOWNTO 10) <= "01";
        ELSE
          pclk_cnt(9 DOWNTO 0) <= pclk_cnt(9 DOWNTO 0) + 1;
        END IF;
      ELSE
        IF (pclk_cnt(9 DOWNTO 0) = 280) THEN
          pclk_cnt(9 DOWNTO 0) <= (Others => '0');
          pclk_cnt(11 DOWNTO 10) <= pclk_cnt(11 DOWNTO 10) + 1;
        ELSE
          pclk_cnt(9 DOWNTO 0) <= pclk_cnt(9 DOWNTO 0) + 1;
        END IF;
      END IF;
    END IF;
  END PROCESS;
  
  pll_48KHz_clk  <= pclk_cnt(10);
  
  --! Generate additional logic for audio expansion boards
  G_AUDIO_HW_IF : IF G_INCLUDE_AUDIO_HW = TRUE
  GENERATE
  
    SIGNAL aclk_cnt   :   STD_LOGIC_VECTOR(8 DOWNTO 0) := '0' & X"00";    
    SIGNAL clk_24M576 :   STD_LOGIC;
    
  BEGIN

    u_audio_clock_ibufds : ibufds 
    GENERIC MAP
    (
      IOSTANDARD => "LVDS_25",
      DIFF_TERM => TRUE
    )    
    PORT MAP
    (
      I  => clk_24M576_p,
      IB => clk_24M576_n,
      O  => clk_24M576
    );

    --! @brief    Counter for audio clock generation
    PROCESS (clk_24M576)
    BEGIN
      IF (rising_edge(clk_24M576)) THEN
        aclk_cnt <= aclk_cnt + 1;
      END IF;
    END PROCESS;
    
    
    --! @brief    Generate i2s clocks from counter
    PROCESS (clk_24M576)
    BEGIN
      IF (rising_edge(clk_24M576)) THEN
        i2s_bit_clk <= not aclk_cnt(2);                                     --Divide by 8   = 3.072MHz          
        i2s_ws_clk  <= aclk_cnt(8);                                     --Divide by 512 = 48KHz
        i2s_bit_en  <= (not aclk_cnt(2)) and (aclk_cnt(0) nor aclk_cnt(1));   --Single pulse on i2s_bit_clk
      END IF;
    END PROCESS;
    
    clk_24M576_out <= clk_24M576;
    
  END GENERATE;
      
        
END ARCHITECTURE;
    

