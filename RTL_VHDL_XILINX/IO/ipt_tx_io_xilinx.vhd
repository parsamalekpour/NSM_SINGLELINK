-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_tx_io_xilinx.vhd,v $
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
-- $Revision: 1.6 $ $Date: 2009/10/09 16:09:21 $
--
-- Description:
-- High speed serialisation of video data.  Input is 20 bit at up to 150MHz,
-- output is 5 bit LVDS DDR at 300 MHz (600Mbps x 5 -> 3Gb/s)
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_tx_io_xilinx.vhd,v 1.6 2009/10/09 16:09:21 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_tx_io_xilinx.vhd,v $
-- Revision 1.6  2009/10/09 16:09:21  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.5  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.4  2008/11/07 17:46:29  justin.sibley
-- Fixed some clock/jitter issues
--
-- Revision 1.3  2008/11/04 20:54:42  justin.sibley
-- *** empty log message ***
--
-- Revision 1.2  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


--! Use IEEE Library
library ieee;
use ieee.std_logic_1164.all;

--! Use Unisim Library
library UNISIM;
use UNISIM.VComponents.all;

--! Transmit 4->1 multiplex and DDR.

--! This module takes the 20 bit input video and outputs 5 bit DDR for the serialiser.
entity ipt_tx_io is
GENERIC
(
  G_RTL_SIM     : BOOLEAN := FALSE                    --! Set to true to enable simulation speedups
);
PORT
(
  cpu_clk       : IN  STD_LOGIC;                      --! Fixed rate clock
  cpu_rst       : IN  STD_LOGIC;                      --! Reset

  tx_clk1x000   : IN  STD_LOGIC;                      --! Video rate clock
  tx_clk2x000   : IN  STD_LOGIC;                      --! DDR rate clock
  tx_clk2x180   : IN  STD_LOGIC;                      --! (Unused) 180 degree shifted DDR Clock

  sdclken       : IN  STD_LOGIC;                      --! Standard definition clock phase
  freqselect    : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);   --! Output frequency - to allow SD transmission

  tx_data       : IN  STD_LOGIC_VECTOR(19 DOWNTo 0);  --! Input 20 bit video data

  tx_lvds_p     : OUT STD_LOGIC_VECTOR(4 DOWNTO 0);   --! Output 5 bit LVDS P bus
  tx_lvds_n     : OUT STD_LOGIC_VECTOR(4 DOWNTO 0);   --! Output 5 bit LVDS N bus

  test          : OUT STD_LOGIC
);
END ENTITY;

--! Architecture of ipt_tx_io
architecture RTL of ipt_tx_io is
  
    signal tx_data_a      : std_logic_vector(4 downto 0);
    signal tx_data_b      : std_logic_vector(4 downto 0);
    signal tx_data_c      : std_logic_vector(4 downto 0);
    signal tx_data_d      : std_logic_vector(4 downto 0);
   
    signal tx_data_dly    : std_logic_vector(19 downto 0);
    signal tx_ddr         : std_logic_vector(4 downto 0);
    
    signal tx_clk2x000_n  : std_logic;
    
    SIGNAL toggle_1x      : std_logic;
    SIGNAL toggle_1x_n    : std_logic;
    SIGNAL toggle_smp     : std_logic;
    SIGNAL toggle_smp_dly : std_logic;
    SIGNAL toggle_smp_xor : std_logic;
    
    SIGNAL sdfreq         : std_logic;
    
   ATTRIBUTE rloc : string;
   ATTRIBUTE keep : string;
   ATTRIBUTE s : string;

begin

  sdfreq <= '1' when freqselect = "000" else '0';

  tx_clk2x000_n <= not tx_clk2x000;
  tx_data_dly   <= tx_data;
  
  PROCESS (tx_clk2x000)
  BEGIN
    IF rising_edge(tx_clk2x000) THEN
      IF ( sdclken = '1' ) THEN
        tx_data_a <= tx_data_dly(19 downto 15);
        tx_data_b <= tx_data_dly(14 downto 10);
        tx_data_c <= tx_data_dly(9  downto 5);
        tx_data_d <= tx_data_dly(4  downto 0);
      END IF ;
    END IF;
  END PROCESS;
  
  toggle_1x_n <= not toggle_1x;

  u_toggle_1x : FDCPE
  PORT MAP
  (
    D => toggle_1x_n,
    Q => toggle_1x,
    C => tx_clk1x000,
    CE => '1',
    CLR => '0',
    PRE => '0'
  );

  u_toggle_smp : FDCPE
  PORT MAP
  (
    D => toggle_1x,
    Q => toggle_smp,
    C => tx_clk2x000,
    CE => '1',
    CLR => '0',
    PRE => '0'
  );

  u_tog_smp_dly : FDCPE
  PORT MAP
  (
    D => toggle_smp,
    Q => toggle_smp_dly,
    C => tx_clk2x000,
    CE => '1',
    CLR => '0',
    PRE => '0'
  );

  toggle_smp_xor <= (toggle_smp xor toggle_smp_dly) and not sdfreq;

  -----------------------------------------
  -- Output DDR registers
  -----------------------------------------

  g_lvds_obuf : for I in 0 to 4 generate

  signal tx_data_msw_a_early : std_logic;
  signal tx_data_lsw_early   : std_logic;

  signal tx_data_msw_a       : std_logic;
  signal tx_data_lsw         : std_logic;
  signal tx_data_msw         : std_logic;
  signal toggle              : std_logic;
  
  ATTRIBUTE rloc of u_fd_msw_a : label is "X0Y" & integer'image(I/2);
  ATTRIBUTE rloc of u_fd_msw   : label is "X1Y" & integer'image(I/2);
  ATTRIBUTE keep of toggle : signal is "true";
  ATTRIBUTE s of toggle : signal is "true";
  
  begin
  
  process (toggle,sdfreq,sdclken,tx_data_a,tx_data_b,tx_data_c,tx_data_d)
  begin
     if toggle = '1' or ( sdclken = '1' and sdfreq = '1' ) then
       tx_data_msw_a_early <= tx_data_a(i);
       tx_data_lsw_early   <= tx_data_b(i);
    else
       tx_data_msw_a_early <= tx_data_c(i);
       tx_data_lsw_early   <= tx_data_d(i);
    end if;
  end process;

  u_toggle : FD
  PORT MAP
  (
    D => toggle_smp_xor,
    Q => toggle,
    C => tx_clk2x000
  );

    u_fd_lsw : FD
    Port Map
    (
      C => tx_clk2x000,
      D => tx_data_lsw_early,
      Q => tx_data_lsw
    );

    u_fd_msw_a : FD
    Port Map
    (
      C => tx_clk2x000,
      D => tx_data_msw_a_early,
      Q => tx_data_msw_a
    );
    
    u_fd_msw : FD
    Port Map
    (
      C => tx_clk2x000_n,
      D => tx_data_msw_a,
      Q => tx_data_msw
    );

    u_lvds_oddr2 : ODDR2
    Generic Map
    (
      DDR_ALIGNMENT => "NONE"
    )
    Port Map
    (
      D0 => tx_data_lsw,
      D1 => tx_data_msw,
      C0 => tx_clk2x000,
      C1 => tx_clk2x000_n,
      CE => '1',
      R  => '0',
      S  => '0',
      Q  => tx_ddr(I)
    );
    
    u_lvds_obufds : OBUFDS
    generic map
    (
      IOSTANDARD => "LVDS_25"
    )
    PORT MAP
    (
      I  => tx_DDR(I),
      O  => tx_lvds_p(I),
      OB => tx_lvds_n(I)
    ) ;

  end generate ;

  test <= toggle_1x ;
  
end architecture;
