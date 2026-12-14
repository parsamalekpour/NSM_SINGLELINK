-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: control_top_xilinx.vhd,v $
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
-- $Revision: 1.2 $ $Date: 2008/09/12 16:15:45 $
--
-- Description:
-- Instantiates the control portion of the design: ZPU Microcontroller, I2C
-- Controller, Register interface and debug interface. 
--
-- ------------------------------------------------------------------------------
-- $Id: control_top_xilinx.vhd,v 1.2 2008/09/12 16:15:45 justin.sibley Exp $
-- $Name: $
-- $Log: control_top_xilinx.vhd,v $
-- Revision 1.2  2008/09/12 16:15:45  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/09/09 13:50:25  justin.sibley
-- Initial Checkin For ML571 Project
-- This is the IBC Version of the code
--
-- Revision 1.1  2008/08/15 14:41:15  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/14 08:25:03  justin.sibley
-- - Updated software to provide buttons and switches interface
-- - Fixed 3G Standard detection
--
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
-- use work.wishbone_pkg.all;
use work.zpupkg.all;
use work.zpu_config.all;

entity control_top is
  generic (
    G_UART_RATE               :   integer := 55;
    G_FIX_FREQ                :   REAL RANGE 25000.0 to 133000.0 := 33000.0; --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
    G_RTL_SIM                 :   boolean := FALSE
  );  
  port (
    clk     :   in    std_logic;
    rst     :   in    std_logic;
    
    --I2C IO
		scl_pad_i     : in  std_logic;                -- i2c clock line input
		scl_pad_o     : out std_logic;                -- i2c clock line output
		scl_padoen_o  : out std_logic;                -- i2c clock line output enable, active low
		sda_pad_i     : in  std_logic;                -- i2c data line input
		sda_pad_o     : out std_logic;                -- i2c data line output
		sda_padoen_o  : out std_logic;                -- i2c data line output enable, active low
    
    --UART IO   - can probably be simplified to use fewer signals
    srx_pad_i : in std_logic;
    stx_pad_o : out std_logic;
    rts_pad_o : out std_logic;
    cts_pad_i : in std_logic;
    dtr_pad_o : out std_logic;
    dsr_pad_i : in std_logic;
    ri_pad_i  : in std_logic;
    dcd_pad_i : in std_logic;
    
    --REG IO  - roughly compatible with existing interface
    i_addr    :   out    std_logic_vector(7 downto 0);
    i_wdata   :   out    std_logic_vector(15 downto 0);
    i_rnw     :   out    std_logic;
    o_rdata   :   in     std_logic_vector(15 downto 0);
    
    --Debug IO
    debug_led :   out    std_logic_Vector(15 downto 0);
    i2c_sel   :   out std_logic;    
    debug_pb  :   in     std_logic_vector(3 downto 0);
    debug_sw  :   in     std_logic_Vector(7 downto 0)
    
  );
end entity;

architecture rtl of control_top is

  component zpu_wb_if is
  generic (
    G_RTL_SIM         : boolean := FALSE
  );
  
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    
    zpu_dat_i : in  std_logic_vector(31 downto 0);
    zpu_ack_i : in  std_logic;
    zpu_dat_o : out  std_logic_vector(31 downto 0);
    zpu_we_o  : out  std_logic;
    zpu_sel_o : out  std_logic_vector(3 downto 0);
    zpu_adr_o : out  std_logic_vector(MaxAddrBitIncIO downto 0);
    zpu_cyc_o : out  std_logic;
    zpu_stb_o : out  std_logic
  );
  end component;

  --I2C Controller
  component i2c_master_top is
	generic(
		ARST_LVL : std_logic := '0'                   -- asynchronous reset level
	);
	port (
		-- wishbone signals
		wb_clk_i  : in  std_logic;                    -- master clock input
		wb_rst_i  : in  std_logic := '0';             -- synchronous active high reset
		arst_i    : in  std_logic := not ARST_LVL;    -- asynchronous reset
		wb_adr_i  : in  std_logic_vector(2 downto 0); -- lower address bits
    wb_dat_i  : in  std_logic_vector(7 downto 0); -- Databus input
		wb_dat_o  : out std_logic_vector(7 downto 0); -- Databus output
		wb_we_i   : in  std_logic;	                  -- Write enable input
		wb_stb_i  : in  std_logic;                    -- Strobe signals / core select signal
		wb_cyc_i  : in  std_logic;	                  -- Valid bus cycle input
		wb_ack_o  : out std_logic;                    -- Bus cycle acknowledge output
		wb_inta_o : out std_logic;                    -- interrupt request output signal

		-- i2c lines
		scl_pad_i     : in  std_logic;                -- i2c clock line input
		scl_pad_o     : out std_logic;                -- i2c clock line output
		scl_padoen_o  : out std_logic;                -- i2c clock line output enable, active low
		sda_pad_i     : in  std_logic;                -- i2c data line input
		sda_pad_o     : out std_logic;                -- i2c data line output
		sda_padoen_o  : out std_logic                 -- i2c data line output enable, active low
	);
  end component;

  --jtag uart component
  component jtag_uart_wb
    port (
     -- Wishbone signals
      WB_CLK_I : in  std_logic;  -- clock
      WB_RST_I : in  std_logic;  -- Reset input
      WB_ADR_I : in  std_logic_vector(1 downto 0); -- Adress bus          
      WB_DAT_I : in  std_logic_vector(7 downto 0); -- DataIn Bus
      WB_DAT_O : out std_logic_vector(7 downto 0); -- DataOut Bus
      WB_WE_I  : in  std_logic;  -- Write Enable
      WB_STB_I : in  std_logic;  -- Strobe
      WB_ACK_O : out std_logic;	-- Acknowledge
      WB_CYC_I : in  std_logic
    );
  end component;
  
  --MiniUART Component
  COmponent UART is
	generic(BRDIVISOR: INTEGER range 0 to 65535 := 130); -- Baud rate divisor
	port (
	-- Wishbone signals
	 WB_CLK_I : in  std_logic;  -- clock
	 WB_RST_I : in  std_logic;  -- Reset input
	 WB_ADR_I : in  std_logic_vector(1 downto 0); -- Adress bus          
	 WB_DAT_I : in  std_logic_vector(7 downto 0); -- DataIn Bus
	 WB_DAT_O : out std_logic_vector(7 downto 0); -- DataOut Bus
	 WB_WE_I  : in  std_logic;  -- Write Enable
	 WB_STB_I : in  std_logic;  -- Strobe
	 WB_ACK_O : out std_logic;	-- Acknowledge
	 WB_CYC_I : in  std_logic;
	-- process signals     
	 IntTx_O  : out std_logic;  -- Transmit interrupt: indicate waiting for Byte
	 IntRx_O  : out std_logic;  -- Receive interrupt: indicate Byte received
	 BR_Clk_I : in  std_logic;  -- Clock used for Transmit/Receive
	 TxD_PAD_O: out std_logic;  -- Tx RS232 Line
	 RxD_PAD_I: in  std_logic);  -- Rx RS232 Line     
	end COMPONENT;  
  
  --Register Interface Component
  component control_wb_reg_bridge 
  port (
    clk       :   in     std_logic;
    rst       :   in     std_logic;
    
    i_addr    :   out    std_logic_vector(7 downto 0);
    i_wdata   :   out    std_logic_vector(15 downto 0);
    i_rnw     :   out    std_logic;
    o_rdata   :   in     std_logic_vector(15 downto 0);

    wb_dat_o  :   out    std_logic_vector(15 downto 0);
    wb_ack_o  :   out    std_logic;
    wb_dat_i  :   in     std_logic_vector(15 downto 0);
    wb_we_i   :   in     std_logic;
    wb_sel_i  :   in     std_logic_vector(3 downto 0);
    wb_adr_i  :   in     std_logic_vector(7 downto 0);
    wb_cyc_i  :   in     std_logic;
    wb_stb_i  :   in     std_logic
  );
  end component;
  
  --Debug LED/Switches
  component debug_top is
  generic (
    G_FIX_FREQ                :   REAL RANGE 25000.0 to 133000.0 := 33000.0 --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );
  port (
    clk       :   in    std_logic;
    rst       :   in    std_logic;
    wb_dat_o  : out std_logic_vector(31 downto 0);
    wb_ack_o  : out std_logic;
    wb_dat_i  : in  std_logic_vector(31 downto 0);
    wb_we_i   : in  std_logic;
    wb_sel_i  : in  std_logic_vector(3 downto 0);
    wb_adr_i  : in  std_logic_vector(3 downto 0);
    wb_cyc_i  : in  std_logic;    
    wb_stb_i  : in  std_logic;    
    led       : out std_logic_Vector(15 downto 0);
    i2c_sel   : out std_logic;
    pb        : in  std_logic_vector(3 downto 0);
    sw        : in  std_logic_Vector(7 downto 0)
  );
  end component;

  --Wishbone interconnect bus
  component intercon is
  port (
    -- wishbone master port(s)
    -- zpu
    zpu_dat_i : out std_logic_vector(31 downto 0);
    zpu_ack_i : out std_logic;
    zpu_dat_o : in  std_logic_vector(31 downto 0);
    zpu_we_o  : in  std_logic;
    zpu_sel_o : in  std_logic_vector(3 downto 0);
    zpu_adr_o : in  std_logic_vector(MaxAddrBitIncIO downto 0);
    zpu_cyc_o : in  std_logic;
    zpu_stb_o : in  std_logic;
    -- wishbone slave port(s)
    -- uart
    uart_dat_o : in  std_logic_vector(31 downto 0);
    uart_ack_o : in  std_logic;
    uart_dat_i : out std_logic_vector(31 downto 0);
    uart_we_i  : out std_logic;
    uart_sel_i : out std_logic_vector(3 downto 0);
    uart_adr_i : out std_logic_vector(4 downto 0);
    uart_cyc_i : out std_logic;
    uart_stb_i : out std_logic;
    -- i2c
    i2c_dat_o : in  std_logic_vector(31 downto 0);
    i2c_ack_o : in  std_logic;
    i2c_dat_i : out std_logic_vector(31 downto 0);
    i2c_we_i  : out std_logic;
    i2c_sel_i : out std_logic_vector(3 downto 0);
    i2c_adr_i : out std_logic_vector(2 downto 0);
    i2c_cyc_i : out std_logic;
    i2c_stb_i : out std_logic;
    -- reg
    reg_dat_o : in  std_logic_vector(31 downto 0);
    reg_ack_o : in  std_logic;
    reg_dat_i : out std_logic_vector(31 downto 0);
    reg_we_i  : out std_logic;
    reg_sel_i : out std_logic_vector(3 downto 0);
    reg_adr_i : out std_logic_vector(7 downto 0);
    reg_cyc_i : out std_logic;
    reg_stb_i : out std_logic;
    -- mem
    mem_dat_o : in  std_logic_vector(31 downto 0);
    mem_ack_o : in  std_logic;
    mem_dat_i : out std_logic_vector(31 downto 0);
    mem_we_i  : out std_logic;
    mem_sel_i : out std_logic_vector(3 downto 0);
    mem_adr_i : out std_logic_vector(MaxAddrBitBRAM downto 0);
    mem_cyc_i : out std_logic;
    mem_stb_i : out std_logic;
    --Debug
    dbg_dat_o : in  std_logic_vector(31 downto 0);
    dbg_ack_o : in  std_logic;
    dbg_dat_i : out std_logic_vector(31 downto 0);
    dbg_we_i  : out std_logic;
    dbg_sel_i : out std_logic_vector(3 downto 0);
    dbg_adr_i : out std_logic_vector(3 downto 0);
    dbg_cyc_i : out std_logic;
    dbg_stb_i : out std_logic;
    
    -- clock and reset
    clk   : in std_logic;
    reset : in std_logic);
  end component;
  
  
    -- zpu
  SIGNAL    zpu_dat_i : std_logic_vector(31 downto 0);
  SIGNAL    zpu_ack_i : std_logic;
  SIGNAL    zpu_dat_o : std_logic_vector(31 downto 0);
  SIGNAL    zpu_we_o  : std_logic;
  SIGNAL    zpu_sel_o : std_logic_vector(3 downto 0);
  SIGNAL    zpu_adr_o : std_logic_vector(MaxAddrBitIncIO downto 0);
  SIGNAL    zpu_cyc_o : std_logic;
  SIGNAL    zpu_stb_o : std_logic;
-- wishbone slave port(s)
-- uart
  SIGNAL    uart_dat_o : std_logic_vector(31 downto 0);
  SIGNAL    uart_ack_o : std_logic;
  SIGNAL    uart_dat_i : std_logic_vector(31 downto 0);
  SIGNAL    uart_we_i  : std_logic;
  SIGNAL    uart_sel_i : std_logic_vector(3 downto 0);
  SIGNAL    uart_adr_i : std_logic_vector(4 downto 0);
  SIGNAL    uart_cyc_i : std_logic;
  SIGNAL    uart_stb_i : std_logic;
-- i2c
  SIGNAL    i2c_dat_o : std_logic_vector(31 downto 0);
  SIGNAL    i2c_ack_o : std_logic;
  SIGNAL    i2c_dat_i : std_logic_vector(31 downto 0);
  SIGNAL    i2c_we_i  : std_logic;
  SIGNAL    i2c_sel_i : std_logic_vector(3 downto 0);
  SIGNAL    i2c_adr_i : std_logic_vector(2 downto 0);
  SIGNAL    i2c_cyc_i : std_logic;
  SIGNAL    i2c_stb_i : std_logic;
-- reg
  SIGNAL    reg_dat_o : std_logic_vector(31 downto 0);
  SIGNAL    reg_ack_o : std_logic := '0';
  SIGNAL    reg_dat_i : std_logic_vector(31 downto 0);
  SIGNAL    reg_we_i  : std_logic;
  SIGNAL    reg_sel_i : std_logic_vector(3 downto 0);
  SIGNAL    reg_adr_i : std_logic_vector(7 downto 0);
  SIGNAL    reg_cyc_i : std_logic;
  SIGNAL    reg_stb_i : std_logic;
  -- mem

  --Debug
  SIGNAL    dbg_dat_o : std_logic_vector(31 downto 0);
  SIGNAL    dbg_ack_o : std_logic;
  SIGNAL    dbg_dat_i : std_logic_vector(31 downto 0);
  SIGNAL    dbg_we_i  : std_logic;
  SIGNAL    dbg_sel_i : std_logic_vector(3 downto 0);
  SIGNAL    dbg_adr_i : std_logic_vector(3 downto 0);
  SIGNAL    dbg_cyc_i : std_logic;
  SIGNAL    dbg_stb_i : std_logic;
  

  SIGNAL  mem_busy  : std_logic;
  SIGNAL  zpu_rden  : std_logic;
  SIGNAL  zpu_wren  : std_logic;
  SIGNAL  out_mem_addr : std_logic_vector(MaxAddrBitIncIO downto 0);
  SIGNAL  out_data  : std_logic_Vector(31 downto 0);
  SIGNAL  uart_int  : std_logic;
    
  SIGNAL iobusy_latch: std_logic;
    
begin
  
  uart_dat_o(31 downto 8) <=  (others => '0');
  i2c_dat_o(31 downto 8) <=  (others => '0');
  reg_dat_o(31 downto 16) <= (Others => '0');

  u_intercon:intercon
  port map(
    -- wishbone master port(s)
    -- zpu
    zpu_dat_i => zpu_dat_i ,
    zpu_ack_i => zpu_ack_i ,
    zpu_dat_o => zpu_dat_o ,
    zpu_we_o  => zpu_we_o  ,
    zpu_sel_o => zpu_sel_o ,
    zpu_adr_o => zpu_adr_o ,
    zpu_cyc_o => zpu_cyc_o ,
    zpu_stb_o => zpu_stb_o ,
    -- wishbone slave port(s)
    -- uart
    uart_dat_o => uart_dat_o ,
    uart_ack_o => uart_ack_o ,
    uart_dat_i => uart_dat_i ,
    uart_we_i  => uart_we_i  ,
    uart_sel_i => uart_sel_i ,
    uart_adr_i => uart_adr_i ,
    uart_cyc_i => uart_cyc_i ,
    uart_stb_i => uart_stb_i ,
    -- i2c
    i2c_dat_o => i2c_dat_o ,
    i2c_ack_o => i2c_ack_o ,
    i2c_dat_i => i2c_dat_i ,
    i2c_we_i  => i2c_we_i  ,
    i2c_sel_i => i2c_sel_i ,
    i2c_adr_i => i2c_adr_i ,
    i2c_cyc_i => i2c_cyc_i ,
    i2c_stb_i => i2c_stb_i ,
    -- reg
    reg_dat_o => reg_dat_o ,
    reg_ack_o => reg_ack_o ,
    reg_dat_i => reg_dat_i ,
    reg_we_i  => reg_we_i  ,
    reg_sel_i => reg_sel_i ,
    reg_adr_i => reg_adr_i ,
    reg_cyc_i => reg_cyc_i ,
    reg_stb_i => reg_stb_i ,
    -- mem - instantiated within ZPU core, so this is unused.
    mem_dat_o => (Others => '0'),
    mem_ack_o => '0',
    mem_dat_i => open,
    mem_we_i  => open,
    mem_sel_i => open,
    mem_adr_i => open,
    mem_cyc_i => open,
    mem_stb_i => open,
    -- debug
    dbg_dat_o => dbg_dat_o ,
    dbg_ack_o => dbg_ack_o ,
    dbg_dat_i => dbg_dat_i ,
    dbg_we_i  => dbg_we_i  ,
    dbg_sel_i => dbg_sel_i ,
    dbg_adr_i => dbg_adr_i ,
    dbg_cyc_i => dbg_cyc_i ,
    dbg_stb_i => dbg_stb_i ,

    -- clock and reset
    clk   => clk   ,
    reset => rst 
  );
  
  u_zpu_wb_if: zpu_wb_if
  generic map (
    G_RTL_SIM => G_RTL_SIM
  )
  port map(
    clk       => clk       ,
    rst       => rst       ,
    
    zpu_dat_i => zpu_dat_i ,
    zpu_ack_i => zpu_ack_i ,
    zpu_dat_o => zpu_dat_o ,
    zpu_we_o  => zpu_we_o  ,
    zpu_sel_o => zpu_sel_o ,
    zpu_adr_o => zpu_adr_o ,
    zpu_cyc_o => zpu_cyc_o ,
    zpu_stb_o => zpu_stb_o 

  );  
  
  u_i2c_master_top :i2c_master_top 
	generic map(
		ARST_LVL => '1'
	)
	port map(
		wb_clk_i  => clk,
		wb_rst_i  => rst,
		arst_i    => '0',
		wb_adr_i  => i2c_adr_i  ,
		wb_dat_i  => i2c_dat_i(7 downto 0)  ,
		wb_dat_o  => i2c_dat_o(7 downto 0)  ,
		wb_we_i   => i2c_we_i   ,
		wb_stb_i  => i2c_stb_i  ,
		wb_cyc_i  => i2c_cyc_i  ,
		wb_ack_o  => i2c_ack_o  ,
		wb_inta_o => open,

		-- i2c lines
		scl_pad_i     => scl_pad_i     ,
		scl_pad_o     => scl_pad_o     ,
		scl_padoen_o  => scl_padoen_o  ,
		sda_pad_i     => sda_pad_i     ,
		sda_pad_o     => sda_pad_o     ,
		sda_padoen_o  => sda_padoen_o  
	);  

  u_uart_top:UART     
  generic MAP (BRDIVISOR => G_UART_RATE)
  port MAP(
     WB_CLK_I => clk,
     WB_RST_I => rst,
     WB_ADR_I => uart_adr_i(1 downto 0),
     WB_DAT_I => uart_dat_i(7 downto 0),
     WB_DAT_O => uart_dat_o(7 downto 0),
     WB_WE_I  => uart_we_i,
     WB_STB_I => uart_stb_i,
     WB_ACK_O => uart_ack_o,
     WB_CYC_I => uart_cyc_i,

     IntTx_O  => open,
     IntRx_O  => open,
     BR_Clk_I => clk,
     TxD_PAD_O=> stx_pad_o,
     RxD_PAD_I=> srx_pad_i
  );
  
  
  u_control_wb_reg_bridge:control_wb_reg_bridge 
  port map(
    clk       => clk       ,
    rst       => rst       ,
    
    i_addr    => i_addr    ,
    i_wdata   => i_wdata   ,
    i_rnw     => i_rnw     ,
    o_rdata   => o_rdata   ,

    wb_dat_o  => reg_dat_o(15 downto 0)  ,
    wb_ack_o  => reg_ack_o  ,
    wb_dat_i  => reg_dat_i(15 downto 0)  ,
    wb_we_i   => reg_we_i   ,
    wb_sel_i  => reg_sel_i  ,
    wb_adr_i  => reg_adr_i  ,
    wb_cyc_i  => reg_cyc_i  ,
    wb_stb_i  => reg_stb_i  
  );  
  
  u_debug_top:debug_top 
  generic map (
    G_FIX_FREQ                => G_FIX_FREQ                
  ) port map(
    clk       => clk       ,
    rst       => rst       ,
    wb_dat_o  => dbg_dat_o  ,
    wb_ack_o  => dbg_ack_o  ,
    wb_dat_i  => dbg_dat_i  ,
    wb_we_i   => dbg_we_i   ,
    wb_sel_i  => dbg_sel_i  ,
    wb_adr_i  => dbg_adr_i  ,
    wb_cyc_i  => dbg_cyc_i  ,
    wb_stb_i  => dbg_stb_i  ,
    led       => debug_led,
    i2c_sel   => i2c_sel   ,
    pb        => debug_pb,
    sw        => debug_sw        
  );
  
  

  
end architecture;  
  