-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: iomodule_top.vhd,v $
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
-- $Revision: 1.5 $ $Date: 2008/11/28 18:32:41 $
--
-- Description:
-- This module maps the IO Ports to the EXP connectors
-- ------------------------------------------------------------------------------
-- $Id: iomodule_top.vhd,v 1.5 2008/11/28 18:32:41 justin.sibley Exp $
-- $Name: $
-- $Log: iomodule_top.vhd,v $
-- Revision 1.5  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.4  2008/11/07 17:46:29  justin.sibley
-- Fixed some clock/jitter issues
--
-- Revision 1.3  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.2  2008/08/15 19:28:03  justin.sibley
-- Fix some project build bugs
-- Fix audio timing
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.2  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
--------------------------------------------------------------------------------- 

--! Use IEEE Library
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

---- Uncomment the following library declaration if instantiating
---- any Xilinx primitives in this code.
--! Use Unisim Library
library UNISIM;
use UNISIM.VComponents.all;

--! This module provides a mapping between the EXP Connector and the SDI Daughter card
ENTITY iomodule_top IS
  PORT
  (
    ----------------------------------------------------------------------------------------------------
    -- FPGA CONNECTIONS                                                                               --
    ----------------------------------------------------------------------------------------------------
    --Bank 0    
    EXP_SE_CLK_IN            :   IN    std_logic;                      --! EXP Connector SE Clock
    EXP_DIFF_CLK_IN_P        :   IN    std_logic;                      --! EXP Connector Differential Clock in P
    EXP_DIFF_CLK_IN_N        :   IN    std_logic;                      --! EXP Connector Differential Clock in N
    EXP_DIFF_P               :   INOUT std_logic_vector(21 downto 0);  --! EXP Connector Differential P
    EXP_DIFF_N               :   INOUT std_logic_vector(21 downto 0);  --! EXP Connector Differential N
    EXP_SE_IO                :   INOUT std_logic_vector(33 downto 0);  --! EXP Connector Single ended IO
    EXP_DIFF_CLK_OUT_P       :   OUT   std_logic;                      --! EXP Connector Differential Clock out P
    EXP_DIFF_CLK_OUT_N       :   OUT   std_logic;                      --! EXP Connector Differential Clock out P
    EXP_SE_CLK_OUT           :   OUT   std_logic;                      --! EXP Connector Single Ended Clock out P
    
    ----------------------------------------------------------------------------------------------------
    -- IO MODULE CONNECTIONS                                                                          --
    ----------------------------------------------------------------------------------------------------
      
    PCA_SCL1_T      : IN  STD_LOGIC;  --! SMBUS SCL IN
    PCA_SDA1_T      : IN  STD_LOGIC;  --! SMBUS SDA IN  
    PCA_SCL1_R      : OUT STD_LOGIC;  --! SMBUS SCL OUT
    PCA_SDA1_R      : OUT STD_LOGIC;  --! SMBUS SDA OUT
    PCA_SCL_OE      : IN  STD_LOGIC;  --! SMBUS SCL OE
    PCA_SDA_OE      : IN  STD_LOGIC;  --! SMBUS SDA OE
    RESET_CONTROL   : IN  STD_LOGIC;   --! IO Board Reset

    TXLOCK          : OUT STD_LOGIC;     --! LMH0340 Serialiser Lock Signal
    RXLOCK          : OUT STD_LOGIC;     --! LMH0342 Deserialiser Lock Signal
    No_REF          : OUT STD_LOGIC;   --! From LMH1982 NO_REF   
    No_LOCK         : OUT STD_LOGIC;   --! From LMH1982 NO_LOCK   
    CLK_REF_SEL     : IN  STD_LOGIC;   --! Goes to LMH1982 REF_SEL
    GENLOCK         : IN  STD_LOGIC;   --! Goes to LMH1982 GENLOCK
    HSync           : OUT STD_LOGIC;   --! From LMH1981 HSOut
    VSync           : OUT STD_LOGIC;   --! From LMH1981 VSOut    
    Format          : OUT STD_LOGIC;   --! From LMH1981 VFOut
    TOF             : OUT STD_LOGIC;   --! From LMH1982 TOFOut
    Odd_Even_Field  : OUT STD_LOGIC;   --! From LMH1981 OEOut
    SECLK           : OUT STD_LOGIC;   --! To SE clk on connector
    
    RXOUT_P         : OUT STD_LOGIC_VECTOR(4 downto 0); --! 5 Bit LVDS RX (19, 17,15,13,11)
    RXOUT_N         : OUT STD_LOGIC_VECTOR(4 downto 0); --! 5 Bit LVDS RX
    TXIN_P          : IN  STD_LOGIC_VECTOR(4 downto 0); --! 5 Bit LVDS TX (8,6,4,2,0)
    TXIN_N          : IN  STD_LOGIC_VECTOR(4 downto 0); --! 5 Bit LVDS TX
    
    diff_clk_p      : OUT STD_LOGIC;    --! From Clock Switcher
    diff_clk_n      : OUT STD_LOGIC;    --! From Clock Switcher
    
    ref_hsync       : IN  STD_LOGIC; --! Output timing for LMH1982
    ref_vsync       : IN  STD_LOGIC; --! Output timing for LMH1982

    TX_CLKIN_P      : IN  STD_LOGIC;    --! Clock to Serialiser
    TX_CLKIN_N      : IN  STD_LOGIC;    --! Clock to Serialiser 
    RX_CLKOUT_P     : OUT STD_LOGIC;   --! Clock from Deserialiser
    RX_CLKOUT_N     : OUT STD_LOGIC    --! Clock from Deserialiser
  );
END ENTITY;    

--! Architecture of iomodule_top
ARCHITECTURE RTL OF iomodule_top is 

begin

    PCA_SCL1_R <= EXP_SE_IO(9); 
    PCA_SDA1_R <= EXP_SE_IO(11);    

    --I2C Pullup Components
    -- u_pullup_scl:pullup port map (o => PCA_SCL1_R);
    -- u_pullup_sda:pullup port map (o => PCA_SDA1_R);
  
    EXP_SE_IO(9)  <= PCA_SCL1_T when (PCA_SCL_OE = '0') else 'Z';
    EXP_SE_IO(11) <= PCA_SDA1_T when (PCA_SDA_OE = '0') else 'Z';
    
    TXLOCK    <= not EXP_SE_IO(13);
    RXLOCK    <= not EXP_SE_IO(26);
    No_REF    <= EXP_SE_IO(15);
    No_LOCK   <= EXP_SE_IO(25);
    EXP_SE_IO(17) <= CLK_REF_SEL;
    EXP_SE_IO(19) <= GENLOCK;
    HSync     <= EXP_SE_IO(21);
    VSync     <= EXP_SE_IO(7);
    Format    <= EXP_SE_IO(23);
    TOF       <= EXP_SE_IO(27);
    Odd_Even_Field <= EXP_SE_IO(28);
    SECLK <= EXP_SE_CLK_IN ;
    -- EXP_SE_CLK_IN <= 'Z';
    EXP_SE_IO(29) <= RESET_CONTROL;
        
    RXOUT_P(4)    <= EXP_DIFF_P(19); 
    RXOUT_P(3)    <= EXP_DIFF_P(17); 
    RXOUT_P(2)    <= EXP_DIFF_P(15); 
    RXOUT_P(1)    <= EXP_DIFF_P(13); 
    RXOUT_P(0)    <= EXP_DIFF_P(11);

    RXOUT_N(4)    <= EXP_DIFF_N(19); 
    RXOUT_N(3)    <= EXP_DIFF_N(17); 
    RXOUT_N(2)    <= EXP_DIFF_N(15); 
    RXOUT_N(1)    <= EXP_DIFF_N(13); 
    RXOUT_N(0)    <= EXP_DIFF_N(11);
    
    EXP_DIFF_P(8) <= TXIN_P(4)     ;  
    EXP_DIFF_P(6) <= TXIN_P(3)     ;
    EXP_DIFF_P(4) <= TXIN_P(2)     ;
    EXP_DIFF_P(2) <= TXIN_P(1)     ;
    EXP_DIFF_P(0) <= TXIN_P(0)     ;

    EXP_DIFF_N(8) <= TXIN_N(4)     ;
    EXP_DIFF_N(6) <= TXIN_N(3)     ;
    EXP_DIFF_N(4) <= TXIN_N(2)     ;
    EXP_DIFF_N(2) <= TXIN_N(1)     ;
    EXP_DIFF_N(0) <= TXIN_N(0)     ;

    EXP_SE_IO(8 DOWNTO 0) <= (Others => 'Z');
    EXP_SE_IO(10)  <= 'Z';
    EXP_SE_IO(12)  <= 'Z';
    EXP_SE_IO(14)  <= 'Z';
    -- EXP_SE_IO(16)  <= 'Z';
    -- EXP_SE_IO(18)  <= 'Z';
    EXP_SE_IO(20)  <= 'Z';
    EXP_SE_IO(22)  <= 'Z';
    EXP_SE_IO(33 DOWNTO 27)  <= (others => 'Z');
    EXP_SE_IO(25 DOWNTO 24)  <= (others => 'Z');

    EXP_DIFF_P(1) <= 'Z';
    EXP_DIFF_P(3) <= 'Z';
    EXP_DIFF_P(5) <= 'Z';
    EXP_DIFF_P(7) <= 'Z';
    EXP_DIFF_P(9) <= 'Z';
    EXP_DIFF_P(12) <= 'Z';
    EXP_DIFF_P(14) <= 'Z';
    EXP_DIFF_P(16) <= 'Z';
    EXP_DIFF_P(18) <= 'Z';
    EXP_DIFF_P(20) <= 'Z';
    EXP_DIFF_P(21) <= 'Z';
    
    EXP_DIFF_N(1) <= 'Z';
    EXP_DIFF_N(3) <= 'Z';
    EXP_DIFF_N(5) <= 'Z';
    EXP_DIFF_N(7) <= 'Z';
    EXP_DIFF_N(9) <= 'Z';
    EXP_DIFF_N(12) <= 'Z';
    EXP_DIFF_N(14) <= 'Z';
    EXP_DIFF_N(16) <= 'Z';
    EXP_DIFF_N(18) <= 'Z';
    EXP_DIFF_N(20) <= 'Z';
    EXP_DIFF_N(21) <= 'Z';

    diff_clk_p  <= EXP_DIFF_CLK_IN_P;
    diff_clk_n  <= EXP_DIFF_CLK_IN_N;
    
    EXP_DIFF_CLK_OUT_P <= TX_CLKIN_P  ;
    EXP_DIFF_CLK_OUT_N <= TX_CLKIN_N  ;
    EXP_SE_CLK_OUT <= '0' ;
    
    RX_CLKOUT_P  <= EXP_DIFF_P(10);
    RX_CLKOUT_N  <= EXP_DIFF_N(10);

    EXP_SE_IO(16) <= ref_hsync        ;
    EXP_SE_IO(18) <= ref_vsync        ;

    EXP_DIFF_P(19) <= 'Z';
    EXP_DIFF_P(17) <= 'Z';
    EXP_DIFF_P(15) <= 'Z';
    EXP_DIFF_P(13) <= 'Z';
    EXP_DIFF_P(11) <= 'Z';
    EXP_DIFF_P(10) <= 'Z';

    EXP_DIFF_N(19) <= 'Z';
    EXP_DIFF_N(17) <= 'Z';
    EXP_DIFF_N(15) <= 'Z';
    EXP_DIFF_N(13) <= 'Z';
    EXP_DIFF_N(11) <= 'Z';
    EXP_DIFF_N(10) <= 'Z';
    
    -- EXP_DIFF_P(10) <= 'Z';
    -- EXP_DIFF_N(10) <= 'Z';

    EXP_DIFF_P(19) <= 'Z';
    EXP_DIFF_P(17) <= 'Z';
    EXP_DIFF_P(15) <= 'Z';
    EXP_DIFF_P(13) <= 'Z';
    EXP_DIFF_P(11) <= 'Z';

    EXP_DIFF_N(19) <= 'Z';
    EXP_DIFF_N(17) <= 'Z';
    EXP_DIFF_N(15) <= 'Z';
    EXP_DIFF_N(13) <= 'Z';
    EXP_DIFF_N(11) <= 'Z';
   
 
end architecture;