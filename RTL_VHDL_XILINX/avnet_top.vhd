-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: avnet_top.vhd,v $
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
-- $Revision: 1.8 $ $Date: 2009/10/09 16:09:23 $
--
-- Description:
-- Top Level Entity for Avnet Board
-- ------------------------------------------------------------------------------
-- $Id: avnet_top.vhd,v 1.8 2009/10/09 16:09:23 justin.sibley Exp $
-- $Name: $
-- $Log: avnet_top.vhd,v $
-- Revision 1.8  2009/10/09 16:09:23  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.7  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.6  2008/11/14 17:32:17  justin.sibley
-- *** empty log message ***
--
-- Revision 1.5  2008/10/29 17:38:04  justin.sibley
-- Update for Testing Release
--
-- Revision 1.4  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.3  2008/09/12 16:15:46  justin.sibley
-- *** empty log message ***
--
-- Revision 1.2  2008/08/19 20:43:37  justin.sibley
-- Fixed a few bugs
-- Removed debug from switches IF
--
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.3  2008/08/14 08:25:04  justin.sibley
-- - Updated software to provide buttons and switches interface
-- - Fixed 3G Standard detection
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


--! Top level entity for AVNET board
ENTITY avnet_top_vhdl IS
  GENERIC
  (
    G_RTL_SIM                 :   boolean :=  FALSE;             --! Set to true for RTL Simulation
    G_UART_RATE               :   integer := 55
  );
  PORT
  (
    --Bank 0
    SWITCH_PB                 :   in    std_logic_vector(3 downto 0);   --j17,15,13,10
    SMA                       :   inout std_logic;                      --k14
    EXP1_SE_CLK_IN            :   IN    std_logic;                      --j14
    EXP1_DIFF_CLK_IN_P        :   IN    std_logic;                      --b14
    EXP1_DIFF_CLK_IN_N        :   IN    std_logic;                      --a14
    CLK_125MHZ                :   IN    std_logic;                      --F13
    EXP1_DIFF_P               :   INOUT std_logic_vector(21 downto 0);
    EXP1_DIFF_N               :   INOUT std_logic_vector(21 downto 0);
    EXP1_SE_IO                :   INOUT std_logic_vector(33 downto 0);
    EXP1_DIFF_CLK_OUT_P       :   OUT   std_logic;                      --A4
    EXP1_DIFF_CLK_OUT_N       :   OUT   std_logic;                      --B4
    EXP1_SE_CLK_OUT           :   OUT   std_logic;
    FPGA_PUDC                 :   IN    std_logic;                      --G8
    DIP                       :   IN    std_logic_vector(7 downto 0);   --A7,G16,F20,D15,D19,F10,A5,A23

    --Bank 1
    SAM_IRQ                   :   IN    std_logic;                      --L23
    FLASH_WE                  :   OUT   std_logic;                      --Y20
    FLASH_OE                  :   OUT   std_logic;                      --AE26
    FLASH_CE                  :   OUT   std_logic;                      --AD25
    FLASH_A                   :   OUT   std_logic_Vector(23 downto 0);
    SISPEL                    :   OUT   std_logic_vector(3 downto 0);   --AC25,AD26,W21,W20
    SAM_A                     :   OUT   std_logic_Vector(6 downto 0);
    SAM_D                     :   IN    std_logic_Vector(15 downto 0);
    SAM_OE_n                  :   OUT   std_logic;
    SAM_WE_n                  :   OUT   std_logic;
    SAM_CE_n                  :   OUT   std_logic;
    SAM_RESET_n               :   OUT   std_logic;
    SAM_BRDY                  :   IN    std_logic;
    SUSPEND                   :   OUT   std_logic;
    CLK_25_175M               :   IN    std_logic;
    LED                       :   OUT   std_logic_vector(7 downto 0);
    FLASH_reset               :   OUT   std_logic;
    FPGA_RS232_TX             :   OUT   std_logic;
    FPGA_RS232_RX             :   IN    std_logic;
    DAC_VSYNC                 :   OUT   std_logic;
    DAC_HSYNC                 :   OUT   std_logic;
    DAC_G                     :   OUT   std_logic_vector(3 downto 0);
    DAC_B                     :   OUT   std_logic_vector(3 downto 0);
    DAC_R                     :   OUT   std_logic_vector(3 downto 0);
    DIGI1                     :   OUT   std_logic_Vector(3 downto 0);
    DIGI2                     :   OUT   std_logic_Vector(3 downto 0);
    EXP2_SE_IO                :   INOUT std_logic_vector(33 downto 0);
    DBG_RX_P                  :   IN    std_logic;
    DBG_RX_N                  :   IN    std_logic;
    DBG_TX_P                  :   OUT   std_logic;
    DBG_TX_N                  :   OUT   std_logic;

    --Bank 2
    PO_RESET_N                :   IN    std_logic;
    FPGA_M                    :   INOUT std_logic_vector(2 downto 0);
    SPI_SEL                   :   OUT   std_logic;
    EXP2_DIFF_P               :   INOUT std_logic_vector(21 downto 0);
    EXP2_DIFF_N               :   INOUT std_logic_vector(21 downto 0);
    EXP2_SE_CLK_IN            :   in    std_logic;
    EXP2_DIFF_CLK_IN_P        :   IN    std_logic;
    EXP2_DIFF_CLK_IN_N        :   IN    std_logic;
    EXP2_SE_CLK_OUT           :   OUT   STD_LOGIC;
    EXP2_DIFF_CLK_OUT_P       :   OUT   std_logic;
    EXP2_DIFF_CLK_OUT_N       :   OUT   std_logic;
    SPI_MOSI                  :   OUT   std_logic;
    LED_GREEN                 :   OUT   std_logic;
    FPGA_INIT                 :   OUT   std_logic;
    FLASH_D                   :   IN    std_logic_vector(7 downto 0);
    SPI_CLK                   :   OUT   std_logic;
    CLK_Socket                :   IN    std_logic;

    --Bank 3
    ETH_CRS                   :   INOUT std_logic;
    ETH_COL                   :   INOUT std_logic;
    ETH_RX_DV                 :   INOUT std_logic;
    ETH_RX_ER                 :   INOUT std_logic;
    ETH_RX                    :   INOUT std_logic_Vector(7 downto 0);
    ETH_INT                   :   INOUT std_logic;
    ETH_TX                    :   INOUT std_logic_Vector(7 downto 0);
    ETH_TX_EN                 :   INOUT std_logic;
    ETH_TX_ER                 :   INOUT std_logic;
    ETH_GTX_CLK               :   INOUT std_logic;
    ETH_MDC                   :   INOUT std_logic;
    ETH_MDIO                  :   INOUT std_logic;
    ETH_RST                   :   INOUT std_logic;
    ETH_MCLK                  :   INOUT std_logic;
    MB_FB_CLK                 :   INOUT std_logic;
    CLK_FB_MB                 :   INOUT std_logic;
    ETH_RX_CLK                :   INOUT std_logic;
    ETH_TX_CLK                :   INOUT std_logic;

    DDR2_ODT                  :   INOUT std_logic;
    DDR2_CASn                 :   INOUT std_logic;
    DDR2_WEn                  :   INOUT std_logic;
    DDR2_CSn                  :   INOUT std_logic;
    DDR2_RASn                 :   INOUT std_logic;
    DDR2_BS0                  :   INOUT std_logic;
    DDR2_BS1                  :   INOUT std_logic;
    DDR2_CKE                  :   INOUT std_logic;
    DDR2_A                    :   OUT   std_logic_vector(12 downto 0);
    DDR2_D                    :   IN    std_logic_vector(31 downto 0);
    DDR2_LDM_1                :   INOUT std_logic;
    DDR2_UDM_1                :   INOUT std_logic;

    DDR2_UDQS_1               :   INOUT std_logic;
    DDR2_UDQSn_1              :   INOUT std_logic;
    DDR2_UDQS_0               :   INOUT std_logic;
    DDR2_UDQSn_0              :   INOUT std_logic;
    DDR2_LDQS_1               :   INOUT std_logic;
    DDR2_LDQSn_1              :   INOUT std_logic;
    DDR2_LDQS_0               :   INOUT std_logic;
    DDR2_LDQSn_0              :   INOUT std_logic;

    DDR2_UDM_0                :   INOUT std_logic;
    DDR2_LDM_0                :   INOUT std_logic;

    RST_DQS_DIV               :   INOUT std_logic;

    FPGA_DDR_CLK1_P           :   INOUT std_logic;
    FPGA_DDR_CLK1_N           :   INOUT std_logic;
    FPGA_DDR_CLK0_P           :   INOUT std_logic;
    FPGA_DDR_CLK0_N           :   INOUT std_logic
  );
END avnet_top_vhdl;

--! Architecture of avnet_top
ARCHITECTURE Behavioral OF avnet_top_vhdl IS

  --! Provide mapping between FPGA IO and IO Module
  COMPONENT iomodule_top
  PORT
  (
    ----------------------------------------------------------------------------------------------------
    -- FPGA CONNECTIONS                                                                               --
    ----------------------------------------------------------------------------------------------------
    --Bank 0    
    EXP_SE_CLK_IN       : IN    std_logic;                      --j14
    EXP_DIFF_CLK_IN_P   : IN    std_logic;                      --b14
    EXP_DIFF_CLK_IN_N   : IN    std_logic;                      --a14
    EXP_DIFF_P          : INOUT std_logic_vector(21 downto 0);
    EXP_DIFF_N          : INOUT std_logic_vector(21 downto 0);
    EXP_SE_IO           : INOUT std_logic_vector(33 downto 0);
    EXP_DIFF_CLK_OUT_P  : OUT   std_logic;                      --A4
    EXP_DIFF_CLK_OUT_N  : OUT   std_logic;                      --B4
    EXP_SE_CLK_OUT      : OUT   std_logic;
    
    ----------------------------------------------------------------------------------------------------
    -- IO MODULE CONNECTIONS                                                                          --
    ----------------------------------------------------------------------------------------------------
      
    PCA_SCL1_T          : IN    std_logic;    -- SMBUS Level translator IO
    PCA_SDA1_T          : IN    std_logic;
    PCA_SCL1_R          : OUT   std_logic;    -- SMBUS Level translator IO
    PCA_SDA1_R          : OUT   std_logic;
    PCA_SDA_OE          : IN    std_logic;
    PCA_SCL_OE          : IN    std_logic;

    TXLOCK              : OUT   std_logic;    -- LMH0340 Serialiser Lock Signal
    RXLOCK              : OUT   std_logic;    -- LMH0342 Deserialiser Lock Signal
    No_REF              : OUT   std_logic;    -- From LMH1982 NO_REF   
    No_LOCK             : OUT   std_logic;    -- From LMH1982 NO_LOCK   
    CLK_REF_SEL         : IN    STD_LOGIC;    -- Goes to LMH1982 REF_SEL
    GENLOCK             : IN    STD_LOGIC;    -- Goes to LMH1982 GENLOCK  
    HSync               : OUT   STD_LOGIC;    -- From LMH1981 HSOut
    VSync               : OUT   STD_LOGIC;    -- From LMH1981 HSOut
    Format              : OUT   STD_LOGIC;    -- From LMH1981 VFOut
    TOF                 : OUT   STD_LOGIC;    -- From LMH1982 TOFOut
    Odd_Even_Field      : OUT   STD_LOGIC;    -- From LMH1981 OEOut
    SECLK               : OUT   STD_LOGIC;    -- To SE clk on connector
    RESET_CONTROL       : IN    STD_LOGIC;    -- From Reset switch on board
    
    RXOUT_P             : OUT   STD_LOGIC_VECTOR(4 downto 0);       --5 Bit LVDS RX (19, 17,15,13,11)
    RXOUT_N             : OUT   STD_LOGIC_VECTOR(4 downto 0);       --5 Bit LVDS RX
    TXIN_P              : IN    STD_LOGIC_VECTOR(4 downto 0);       --5 Bit LVDS RX (8,6,4,2,0)
    TXIN_N              : IN    STD_LOGIC_VECTOR(4 downto 0);       --5 Bit LVDS RX
    
    ref_hsync           : IN    STD_LOGIC;
    ref_vsync           : IN    STD_LOGIC;
    
    diff_clk_p          : OUT   std_logic;    -- From Clock Switcher
    diff_clk_n          : OUT   std_logic;
    
    TX_CLKIN_P          : IN    std_logic;    -- To Serialiser
    TX_CLKIN_N          : IN    std_logic;
    RX_CLKOUT_P         : OUT   std_logic;    -- From Deserialiser
    RX_CLKOUT_N         : OUT   std_logic     -- From Deserialiser
  );
  END COMPONENT;
  
  --! Microcontroller module top level
  COMPONENT control_top
  GENERIC
  (
    G_UART_RATE   : integer := 55
  );  
  PORT
  (
    clk           : in  std_logic;
    rst           : in  std_logic;    
  
    -- I2C IO
		scl_pad_i     : in  std_logic;                -- i2c clock line input
		scl_pad_o     : out std_logic;                -- i2c clock line output
		scl_padoen_o  : out std_logic;                -- i2c clock line output enable, active low
		sda_pad_i     : in  std_logic;                -- i2c data line input
		sda_pad_o     : out std_logic;                -- i2c data line output
		sda_padoen_o  : out std_logic;                -- i2c data line output enable, active low
    
    -- UART IO   - can probably be simplified to use fewer signals
    srx_pad_i     : in  std_logic;
    stx_pad_o     : out std_logic;
    rts_pad_o     : out std_logic;
    cts_pad_i     : in  std_logic;
    dtr_pad_o     : out std_logic;
    dsr_pad_i     : in  std_logic;
    ri_pad_i      : in  std_logic;
    dcd_pad_i     : in  std_logic;
    
    -- REG IO  - roughly compatible with existing interface
    i_addr        : out std_logic_vector(7 downto 0);
    i_wdata       : out std_logic_vector(15 downto 0);
    i_rnw         : out std_logic;
    o_rdata       : in  std_logic_vector(15 downto 0);
    
    -- Debug IO
    debug_led     : out std_logic_Vector(15 downto 0);
    i2c_sel       : out std_logic;
    debug_pb      : in  std_logic_vector(3 downto 0);
    debug_sw      : in  std_logic_Vector(7 downto 0)
  );
  END COMPONENT;

  --! Video firmware top level
  COMPONENT ipt_top
	GENERIC
	(
    G_RTL_SIM        : boolean :=  FALSE;                         --! Set to true for RTL Simulation
    G_SIM_FREQ       : STD_LOGIC_VECTOR(2 downto 0);              --! Force Frequency for simulation
    G_FIX_FREQ       : REAL RANGE 25000.0 to 100000.0 := 25175.0  --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );
  PORT
  (
    cpu_clk          : in  std_logic;                       --! Fixed Rate CPU/System Clock
    cpu_rst          : in  std_logic;                       --! System Wide Reset
    
    rx_lvds_p        : in  std_logic_vector(4 downto 0);    --! RX Video LVDS Data P
    rx_lvds_n        : in  std_logic_vector(4 downto 0);    --! RX Video LVDS Data N
    rx_lvds_clk_p    : in  std_logic;                       --! RX Clock LVDS P
    rx_lvds_clk_n    : in  std_logic;                       --! RX Clock LVDS N
    
    tx_lvds_p        : out std_logic_vector(4 downto 0);    --! TX Video LVDS Data P
    tx_lvds_n        : out std_logic_vector(4 downto 0);    --! TX Video LVDS Data N
    tx_lvds_clk_p    : out std_logic;                       --! TX Clock LVDS P
    tx_lvds_clk_n    : out std_logic;                       --! TX Clock LVDS N
    
    pll_clk_p        : in  std_logic;                       --! PLL LVDS Clock P
    pll_clk_n        : in  std_logic;                       --! PLL LVDS Clock N
    pll_clk_out      : out std_logic;                       --! 27MHz PLL Clock output
    
    clk_24M576_p     : in  std_logic;                       --! Audio Clock in
    clk_24M576_n     : in  std_logic;                       --! Audio Clock in
    clk_24M576_out   : out std_logic;                       --! Audio Clock out

    se_clk           : in  std_logic;                       --! Single Ended Clock Input
    
    deser_ic_lock    : in  std_logic;                       --! Input Lock Signal from Deserialiser
    ser_ic_lock      : in  std_logic;                       --! Input Lock Signal from Serialiser
    rst_deser_ic     : out std_logic := '0';                --! Reset to Deser IC
    rst_ser_ic       : out std_logic := '0';                --! Reset to Ser IC

    sdi_ck_sel0      : out std_logic;                       --! Selection for pll clk in (HD 0, SD 1)
    sdi_ck_sel1      : out std_logic;                       --! selection for external clock
    sdi_ck_en1       : out std_logic;                       --! enable external clock
    
        --From LMH1982
    tof_p            : in  std_logic;                       --! Top of Frame LVDS P
    tof_n            : in  std_logic;                       --! Top of Frame LVDS N

    genlock_no_lock  : in  std_logic;                       --! Genlock No Lock signal
    genlock_no_ref   : in  std_logic;                       --! Genlock no Ref signal
    
    freerun          : out std_logic;                       --! Freerun signal
        
    --From LMH1981
    hsync_p          : in  std_logic;                       --! Genlock Hsync LVDS P
    hsync_n          : in  std_logic;                       --! Genlock Hsync LVDS N0
    
    vsync_p          : in  std_logic;                       --! Genlock Vsync LVDS P
    vsync_n          : in  std_logic;                       --! Genlock Vsync LVDS N
    
    oddeven_p        : in  std_logic;                       --! Genlock odd/even frame LVDS P
    oddeven_n        : in  std_logic;                       --! Genlock odd/even frame LVDS N
    
    vformat_p        : in  std_logic;                       --! Genlock Vformat data P
    vformat_n        : in  std_logic;                       --! Genlock VFormat data N

    ref_hsync        : OUT STD_LOGIC;
    ref_vsync        : OUT STD_LOGIC;
    
    i_addr           : in  std_logic_vector(5 downto 0);    --! Register Address input
    i_wdata          : in  std_logic_vector(15 downto 0);   --! Register Write Data
    i_rnw            : in  std_logic;                       --! Register read not write
    o_rdata          : out std_logic_vector(15 downto 0);   --! Register Read Data
        
    TESTCLK          : inout std_logic_vector(3 downto 0);

    i2s_ws           : out std_logic;                       --! I2S Word select clock
    i2s_sck          : out   std_logic;                     --! I2S Serial clock
    i2s_sdi          : in    std_logic_vector(7 DOWNTO 0);  --! I2S Serial data in
    i2s_sdo          : out   std_logic_vector(7 DOWNTO 0)   --! I2S Serial data out
  );
  END COMPONENT;

  SIGNAL test_i2s_sdo     : STD_LOGIC_VECTOR(1 DOWNTO 0);

  SIGNAL PCA_SCL1_R       : std_logic;
  SIGNAL PCA_SDA1_R       : std_logic;
  SIGNAL PCA_SCL1_T       : std_logic;
  SIGNAL PCA_SDA1_T       : std_logic;

  SIGNAL PCA_SDA_OE       : std_logic;
  SIGNAL PCA_SCL_OE       : std_logic;

  SIGNAL TXLOCK           : std_logic;
  SIGNAL RXLOCK           : std_logic;
  SIGNAL No_REF           : std_logic;
  SIGNAL No_LOCK          : std_logic;
  SIGNAL CLK_REF_SEL      : STD_LOGIC := '0';
  SIGNAL GENLOCK          : STD_LOGIC := '0';
  SIGNAL HSync            : STD_LOGIC;
  SIGNAL VSync            : STD_LOGIC;

  SIGNAL ref_hsync        : STD_LOGIC;
  SIGNAL ref_vsync        : STD_LOGIC;

  SIGNAL Format           : STD_LOGIC;
  SIGNAL TOF              : STD_LOGIC;
  SIGNAL Odd_Even_Field   : STD_LOGIC;
  SIGNAL SECLK            : STD_LOGIC;
  SIGNAL RESET_CONTROL    : STD_LOGIC;

  SIGNAL RXOUT_P          : STD_LOGIC_VECTOR(4 downto 0);
  SIGNAL RXOUT_N          : STD_LOGIC_VECTOR(4 downto 0);
  SIGNAL TXIN_P           : STD_LOGIC_VECTOR(4 downto 0);
  SIGNAL TXIN_N           : STD_LOGIC_VECTOR(4 downto 0);

  SIGNAL diff_clk_p       : std_logic;
  SIGNAL diff_clk_n       : std_logic;
  SIGNAL diff_clk         : std_logic;
  SIGNAL pll_clk          : std_logic;

  SIGNAL TX_CLKIN_P       : std_logic;
  SIGNAL TX_CLKIN_N       : std_logic;
  SIGNAL RX_CLKOUT_P      : std_logic;
  SIGNAL RX_CLKOUT_N      : std_logic;
  
  SIGNAL i_addr           : std_logic_vector(7 downto 0);
  SIGNAL i_wdata          : std_logic_vector(15 downto 0);
  SIGNAL i_rnw            : std_logic;
  SIGNAL o_rdata          : std_logic_vector(15 downto 0);

  SIGNAL led_cntr         : std_logic_vector(31 downto 0);

  SIGNAL PO_RESET         : STD_LOGIC;

  SIGNAL rs232_tx         : STD_LOGIC;
  
  SIGNAL debug_led        : STD_LOGIC_VECTOR(15 DOWNTO 0);
  SIGNAL debug_sw         : STD_LOGIC_VECTOR(7 DOWNTO 0);
  
  SIGNAL TESTCLK          : STD_LOGIC_VECTOR(3 DOWNTO 0);
  
  SIGNAL RECV_CLK         : std_logic;                      --! Received clock
                          
  SIGNAL GEN_CLK_P        : std_logic;                      --! Generated Clock P
  SIGNAL GEN_CLK_N        : std_logic;                      --! Generated Clock N
                          
  SIGNAL XMIT_CLK         : std_logic;                      --! Transmit Clock
                          
  SIGNAL clk_aud_24M576   : std_logic;                      --! 24M576 Audio Clock

  SIGNAL i2s_ws           : std_logic;                      --! I2S Word select clock
  SIGNAL i2s_sck          : std_logic;                      --! I2S Serial clock
  SIGNAL i2s_sdi          : std_logic_vector(7 DOWNTO 0);   --! I2S Serial data in
  SIGNAL i2s_sdo          : std_logic_vector(7 DOWNTO 0);   --! I2S Serial data out

  SIGNAL a_scl            : std_logic;
  SIGNAL a_scl_oe         : std_logic;
  SIGNAL a_sda            : std_logic;
  SIGNAL a_sda_oe         : std_logic;
  
  
BEGIN

  --! Instantiate iomodule interface
  u_iomodule_top : iomodule_top
  PORT MAP
  (
    ----------------------------------------------------------------------------------------------------
    -- FPGA CONNECTIONS                                                                               --
    ----------------------------------------------------------------------------------------------------
    --Bank 0    
    EXP_SE_CLK_IN       => EXP1_SE_CLK_IN,
    EXP_DIFF_CLK_IN_P   => EXP1_DIFF_CLK_IN_P,
    EXP_DIFF_CLK_IN_N   => EXP1_DIFF_CLK_IN_N,
    EXP_DIFF_P          => EXP1_DIFF_P,
    EXP_DIFF_N          => EXP1_DIFF_N,
    EXP_SE_IO           => EXP1_SE_IO,
    EXP_DIFF_CLK_OUT_P  => EXP1_DIFF_CLK_OUT_P,
    EXP_DIFF_CLK_OUT_N  => EXP1_DIFF_CLK_OUT_N,
    EXP_SE_CLK_OUT      => EXP1_SE_CLK_OUT,
    
    ----------------------------------------------------------------------------------------------------
    -- IO MODULE CONNECTIONS                                                                          --
    ----------------------------------------------------------------------------------------------------
      
    PCA_SCL1_T      => PCA_SCL1_T,
    PCA_SDA1_T      => PCA_SDA1_T,
    PCA_SCL1_R      => PCA_SCL1_R,
    PCA_SDA1_R      => PCA_SDA1_R,
    PCA_SDA_OE      => PCA_SDA_OE,
    PCA_SCL_OE      => PCA_SCL_OE,
    
    TXLOCK          => TXLOCK,
    RXLOCK          => RXLOCK,
    No_REF          => No_REF,
    No_LOCK         => No_LOCK,
    CLK_REF_SEL     => CLK_REF_SEL ,
    GENLOCK         => GENLOCK,
    HSync           => HSync,
    VSync           => VSync,
    ref_hsync       => ref_hsync,
    ref_vsync       => ref_vsync,
    Format          => Format,
    TOF             => TOF,
    Odd_Even_Field  => Odd_Even_Field,
    SECLK           => SECLK,
    RESET_CONTROL   => RESET_CONTROL,
    
    RXOUT_P         => RXOUT_P,
    RXOUT_N         => RXOUT_N,
    TXIN_P          => TXIN_P,
    TXIN_N          => TXIN_N,

    diff_clk_p      => diff_clk_p,
    diff_clk_n      => diff_clk_n,

    TX_CLKIN_P      => TX_CLKIN_P,
    TX_CLKIN_N      => TX_CLKIN_N,
    RX_CLKOUT_P     => RX_CLKOUT_P,
    RX_CLKOUT_N     => RX_CLKOUT_N  
  );


  XMIT_CLK <= clk_aud_24M576;
  PO_RESET <= NOT PO_RESET_N;
  
  --! Instantiate microcontroller
  u_control_top : control_top
  GENERIC MAP
  (
    G_UART_RATE => G_UART_RATE
  )
  PORT MAP
  (
    clk           => clk_25_175m,
    rst           => PO_RESET,
   
   --I2C IO
		scl_pad_i     => PCA_SCL1_R,
		scl_pad_o     => PCA_SCL1_T,
		scl_padoen_o  => PCA_SCL_OE,
		sda_pad_i     => PCA_SDA1_R,
		sda_pad_o     => PCA_SDA1_T,
		sda_padoen_o  => PCA_SDA_OE,

    --UART IO   - can probably be simplified to use fewer signals
    srx_pad_i     => FPGA_RS232_RX,
    stx_pad_o     => rs232_tx,
    rts_pad_o     => open,
    cts_pad_i     => '1',
    dtr_pad_o     => open,
    dsr_pad_i     => '1',
    ri_pad_i      => '1',
    dcd_pad_i     => '1',

    --REG IO  - roughly compatible with existing interface
    i_addr        => i_addr,
    i_wdata       => i_wdata,
    i_rnw         => i_rnw,
    o_rdata       => o_rdata,
    debug_led     => debug_led,
    i2c_sel       => open,
    debug_pb      => SWITCH_PB,
    debug_sw      => debug_sw
  );
  
  led           <= debug_led(7 DOWNTO 0);
  debug_sw      <= DIP;
  FPGA_RS232_TX <= rs232_tx;
  
  --! Instantiate video firmware
  u_ipt_top : ipt_top
	GENERIC MAP
	(
    G_RTL_SIM        => G_RTL_SIM        ,
    G_SIM_FREQ       => "000",
    G_FIX_FREQ       => 25175.0
  )    
  PORT MAP
  (
    cpu_clk          => clk_25_175m,
    cpu_rst          => PO_RESET,
    
    rx_lvds_p        => RXOUT_P,
    rx_lvds_n        => RXOUT_N,
    rx_lvds_clk_p    => RX_CLKOUT_P,
    rx_lvds_clk_n    => RX_CLKOUT_N,
    
    tx_lvds_p        => TXIN_P,
    tx_lvds_n        => TXIN_N,
    tx_lvds_clk_p    => TX_CLKIN_P,
    tx_lvds_clk_n    => TX_CLKIN_N,
    
    pll_clk_p        => diff_clk_p,
    pll_clk_n        => diff_clk_n,
    pll_clk_out      => pll_clk,
    
    clk_24M576_p     => GEN_CLK_P,
    clk_24M576_n     => GEN_CLK_N,
    clk_24M576_out   => clk_aud_24M576,
    
    se_clk           => SECLK,
    
    deser_ic_lock    => RXLOCK,
    ser_ic_lock      => TXLOCK,
    rst_deser_ic     => open,
    rst_ser_ic       => open,

    sdi_ck_sel0      => open,   --Not used in this case
    sdi_ck_sel1      => open,
    sdi_ck_en1       => open,
    
    --From LMH1982
    tof_p            => TOF,    --Singled Ended IO for Xilinx
    tof_n            => '0',

    genlock_no_lock  => No_lock,
    genlock_no_ref   => No_ref,
    
    freerun          => GENLOCK,  --This could be wrong, probably best to control with I2C
        
    --From LMH1981
    hsync_p          => HSYNC,
    hsync_n          => '0',
    
    vsync_p          => VSYNC,
    vsync_n          => '0',
    
    oddeven_p        => Odd_Even_Field,
    oddeven_n        => '0',
    
    vformat_p        => Format,
    vformat_n        => '0',
    
    ref_hsync        => ref_hsync,
    ref_vsync        => ref_vsync,
    
    i_addr           => i_addr(5 DOWNTO 0),
    i_wdata          => i_wdata,
    i_rnw            => i_rnw,
    o_rdata          => o_rdata,
    
    TESTCLK          => TESTCLK,

    i2s_ws           => i2s_ws,
    i2s_sck          => i2s_sck,
    i2s_sdi          => i2s_sdi,
    i2s_sdo          => i2s_sdo          
  );
   
  --I2S Interface through serdes
  -- DATA_IN(9) <= i2s_sck;
  -- DATA_IN(10)<= i2s_ws;
  -- DATA_IN(7 DOWNTO 0) <= i2s_sdo;
  -- i2s_sdi  <= DATA_OUT(7 DOWNTO 0);
   
  --Tieoffs for unused stuff:
  SAM_RESET_n <= '1';
  SAM_WE_n <= '1';
  SPI_CLK <= '0';
  SPI_SEL <= '0';
  SUSPEND <= '0';
  SISPEL <= (Others => '0');
  SPI_MOSI <= '0';
  DDR2_A <= (Others => '0');
  FLASH_A <= (Others => '0');
  
  DAC_HSYNC <= '0';
  DAC_VSYNC <= '0';
  FPGA_INIT <= '0';
  DAC_B <= (Others => '0');
  DAC_G <= (Others => '0');
  DAC_R <= (Others => '0');
--DIGI1 <= (Others => '0');
  DIGI2 <= (Others => '0');
  LED_GREEN <= '0';
  DBG_TX_P <= '0';
  DBG_TX_N <= '0';
  FLASH_CE <= '0';
  FLASH_WE <= '0';
  FLASH_OE <= '0';
  EXP2_SE_CLK_OUT <= '0';
  FLASH_reset <= '0';
  EXP2_DIFF_CLK_OUT_P <= 'Z';
  EXP2_DIFF_CLK_OUT_N <= 'Z';
  
  SAM_CE_n <= '1';
  SAM_OE_n <= '1';
  SAM_WE_n <= '1';
  SAM_A    <= (Others => '0');  
  
  DIGI1(0) <= i2s_sck;
  DIGI1(1) <= i2s_ws;
  DIGI1(2) <= TESTCLK(0);
  DIGI1(3) <= TESTCLK(1);
  
  RESET_CONTROL <= PO_RESET_N;
  
  
end Behavioral;

