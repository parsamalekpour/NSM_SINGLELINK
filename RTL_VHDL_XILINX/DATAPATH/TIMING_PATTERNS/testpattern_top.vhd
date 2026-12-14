-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: testpattern_top.vhd,v $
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
-- $Revision: 1.3 $ $Date: 2009/10/09 16:09:20 $
--
-- Description:
-- Top Level entity for test pattern generators.  This module instantiates the 
-- various test pattern modules.
--
-- ------------------------------------------------------------------------------
-- $Id: testpattern_top.vhd,v 1.3 2009/10/09 16:09:20 justin.sibley Exp $
-- $Name: $
-- $Log: testpattern_top.vhd,v $
-- Revision 1.3  2009/10/09 16:09:20  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/07 19:27:15  justin.sibley
-- Fixed lots of stuff:
--  - Genlock now functions correctly
--  - Create RAM modules for audio and missing testpattern, these should now work
--  - Cleaned up lots of video timing issues
--  - Fixed some timing problems with Xilinx Code
--  - Tidied up datapath / cleaned up video timing and delays
--  - Added TRS and Pattern timing flags
--
-- Revision 1.3  2008/07/30 19:56:43  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


--! Use IEEE Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

--! Generates test pattern signals
ENTITY testpattern_top IS
PORT
(
  vid_rst                     : IN  STD_LOGIC ;                       --! System reset
  vid_clk                     : IN  STD_LOGIC ;                       --! Video clock
  vid_clk_en                  : IN  STD_LOGIC ;                       --! Video clock enable
  fix_clk                     : IN  STD_LOGIC;                        --! Fixed clock for mem updates etc.
  format                      : IN  STD_LOGIC_VECTOR(3 DOWNTO 0) ;    --! Video format number
  line                        : IN  STD_LOGIC_VECTOR(10 DOWNTO 0);    --! Video line number
  trs                         : IN  STD_LOGIC;                        --! Video timing signal
  fvh                         : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Video timing signals
  pat_tim                     : IN  STD_LOGIC;                        --! Signal to indicate start of pattern generation
  pattrn                      : OUT STD_LOGIC_VECTOR(19 DOWNTO 0);    --! Test pattern 20-bit video out
  
  control_pattern             : IN  STD_LOGIC_VECTOR(15 downto 0);    --! Control Bbus to select signals
  control_pattern_update_1    : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);    --! Y Sample for pattern update
  control_pattern_update_2    : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);    --! U sample for pattern update
  control_pattern_update_addr : IN  STD_LOGIC_VECTOR(15 DOWNTO 0)     --! Address and write enable for pattern update
) ;
END testpattern_top;

--! Architecture of testpattern_top
ARCHITECTURE RTL OF testpattern_top IS
  
  --! 100% Colour Bars
  COMPONENT timing_pattern is
  port
  (
    vid_clk   :   IN  std_logic;
    vid_clk_en:   IN  std_logic;
    vid_rst   :   IN  std_logic;
    format    :   IN  std_logic_vector(3 downto 0);
    pat_tim   :   IN  STD_LOGIC;
    fvh       :   IN  std_logic_vector(2 downto 0);
    vid_tim_data: IN  std_logic_vector(19 downto 0);
    vid_data  :   OUT std_logic_vector(19 downto 0)
  );
  end COMPONENT;  

  --! Static/Line based pattern (Sweep)
  COMPONENT TestPattern
  port
  (
    rstN          : IN  STD_LOGIC ;                       --! System reset
    vclk          : IN  STD_LOGIC ;                       --! Video clock
    vclken        : IN  STD_LOGIC ;                       --! Video clock enable
    pclk          : IN  STD_LOGIC ;                       --! CPU bus clock
    csN           : IN  STD_LOGIC ;                       --! CPU chip select
    weN           : IN  STD_LOGIC ;                       --! CPU write enable
    addr          : IN  STD_LOGIC_VECTOR(10 DOWNTO 0) ;   --! CPU address bus
    data          : IN  STD_LOGIC_VECTOR(23 DOWNTO 0) ;   --! CPU data bus
    trs           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Video timing signals
    pattrn        : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Test pattern 20-bit video out
  ) ;
  END COMPONENT;

  --! Calculated patterns
  COMPONENT patterns IS
  PORT
  (
    rstN          : IN  STD_LOGIC ;                       --! System reset
    vclk          : IN  STD_LOGIC ;                       --! Video clock
    vclken        : IN  STD_LOGIC ;                       --! Video clock enable
    format        : IN  STD_LOGIC_VECTOR(3 DOWNTO 0) ;    --! Vide format number
    patsel        : IN  STD_LOGIC_VECTOR(1 DOWNTO 0) ;    --! Selected pattern number
    trs           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Video timing signals
    pat_tim       : IN  STD_LOGIC;                        --! Timing signal
    pattrn        : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Test pattern 20-bit video out
  ) ;
  END COMPONENT;
  
  --! Pulse Bar Pattern
  COMPONENT pulse_bar IS
  PORT
  (
    vid_rst       : IN  STD_LOGIC ;                       --! System reset
    vid_clk       : IN  STD_LOGIC ;                       --! Video clock
    vid_clk_en    : IN  std_logic;                        --! Video clock enable
    format        : IN  STD_LOGIC_VECTOR(3 DOWNTO 0) ;    --! Video format number
    trs           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;    --! Video timing signals
    pat_tim       : IN  STD_LOGIC;                        --! Timing pulse
    pattrn        : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Test pattern 20-bit video out
  ) ;
  END COMPONENT;

  --! RP219 Pattern Gen
  COMPONENT ipt_rp219 IS
  port
  (
    vid_clk       : IN  std_logic;
    vid_clk_en    : IN  std_logic;    
    vid_rst       : IN  std_logic;
    format        : IN  std_logic_vector(3 downto 0);
    sub_patsel    : IN  std_logic_vector(2 downto 0);
    fvh           : IN  std_logic_vector(2 downto 0);
    pat_tim       : IN  STD_LOGIC;
    line          : IN  std_logic_vector(10 downto 0);
    vid_tim_data  : IN  std_logic_Vector(19 downto 0);
    vid_data      : OUT std_logic_vector(19 downto 0)
  );
  END COMPONENT;

  --! SMPTE Bars Gen
  COMPONENT ipt_smpte75 is
  port
  (
    vid_clk       : IN  std_logic;
    vid_clk_en    : IN  std_logic;
    vid_rst       : IN  std_logic;
    format        : IN  std_logic_vector(3 downto 0);
    patsel        : IN  std_logic_Vector(1 downto 0);
    fvh           : IN  std_logic_vector(2 downto 0);
    pat_tim       : IN  STD_LOGIC;
    vid_tim_data  : IN  std_logic_Vector(19 downto 0);
    line          : IN  std_logic_vector(10 downto 0);
    vid_data      : OUT std_logic_vector(19 downto 0)
  );
  end component;

  
  SIGNAL line_data    : std_logic_vector(19 downto 0);
  SIGNAL rle_data     : std_logic_vector(19 downto 0);
  SIGNAL pat_data     : std_logic_vector(19 downto 0);
  SIGNAL pb_data      : std_logic_vector(19 downto 0);
  SIGNAL rp219_data   : std_logic_vector(19 downto 0);
  SIGNAL smpte75_data : std_logic_vector(19 downto 0);
  SIGNAL vid_rst_n    : std_logic;
  SIGNAL tp_weN       : std_logic;
  SIGNAL cpu_pat_data : std_logic_Vector(23 downto 0);
  
  
BEGIN

  vid_rst_n <= not vid_rst;

  cpu_pat_data <= "0000" & control_pattern_update_1(9 downto 0) & control_pattern_update_2(9 downto 0);
  
  tp_weN <= not control_pattern_update_addr(15);
  
  --! Static/line based pattern gen
  u_testPattern : TestPattern
  PORT MAP
  (
    rstN          => vid_rst_n,
    vclk          => vid_clk,
    vclken        => vid_clk_en,
    pclk          => fix_clk,
    csN           => '0',
    weN           => tp_weN,
    addr          => control_pattern_update_addr(10 downto 0),
    data          => cpu_pat_data,
    trs           => fvh,
    pattrn        => line_data
  ) ;

  --! Run Length Encoded Pattern gen
  u_rle_pattern : timing_pattern
  port map
  (
    vid_clk       => vid_clk,
    vid_clk_en    => vid_clk_en,
    vid_rst       => vid_rst,
    format        => format,
    pat_tim       => pat_tim,
    fvh           => fvh,
    vid_tim_data  => (Others => '0'),
    vid_data      => rle_data
  );

  --! Fixed/Calculated Pattern Gen
  u_fixed_pattern : patterns
  PORT MAP
  (
    rstN          => vid_rst_n,
    vclk          => vid_clk,
    vclken        => vid_clk_en,
    format        => format,
    patsel        => control_pattern(5 downto 4),
    trs           => fvh,
    pat_tim       => pat_tim,
    pattrn        => pat_data
  ) ;
  
  --! Pulse bar
  u_pulse_bar : pulse_bar
  PORT MAP
  (
    vid_rst       => vid_rst,
    vid_clk       => vid_clk,
    vid_clk_en    => vid_clk_en,
    format        => format,
    trs           => fvh,
    pat_tim       => pat_tim,
    pattrn        => pb_data
  ) ;
  
  --! SMPTE RP219 Pattern Gen
  u_ipt_rp219 : ipt_rp219
  port map
  (
    vid_clk       => vid_clk,
    vid_clk_en    => vid_clk_en,
    vid_rst       => vid_rst,
    line          => line,
    format        => format,
    sub_patsel    => control_pattern(14 DOWNTO 12),
    pat_tim       => pat_tim, 
    fvh           => fvh,
    vid_tim_data  => (Others => '0'),
    vid_data      => rp219_data
  );

  --! SMPTE Bars Gen
  u_ipt_smpte75 : ipt_smpte75
  port map
  (
    vid_clk       => vid_clk,
    vid_clk_en    => vid_clk_en,
    vid_rst       => vid_rst,
    format        => format,
    patsel        => control_pattern(11 downto 10),
    fvh           => fvh,
    pat_tim       => pat_tim, 
    vid_tim_data  => (Others => '0'),
    line          => line,
    vid_data  => smpte75_data
  );
  
  
  process (vid_clk)
  begin
    if (rising_edge(vid_clk)) then
      if (vid_clk_en = '1') THEN
        case control_pattern(2 downto 0) is
          when "000" =>
            pattrn <= rle_data;
          when "001" =>
            pattrn <= line_data;
          when "010" =>
            pattrn <= pat_data;
          when "011" =>
            pattrn <= pb_data;
          when "100" =>
            pattrn <= rp219_data;
          when "101" =>
            pattrn <= smpte75_data;
          when others =>
            pattrn <= rle_data;
        end case;
      end if;
    end if;
  end process;
    
  
END ARCHITECTURE;

