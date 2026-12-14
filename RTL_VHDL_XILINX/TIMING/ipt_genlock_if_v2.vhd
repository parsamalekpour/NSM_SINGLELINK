-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_genlock_if_v2.vhd,v $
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
-- $Revision: 1.5 $ $Date: 2010/11/29 11:48:16 $
--
-- Description:
-- Genlock Interface - This module interprets the signals from the LMH1981 and 
-- LMH1982 Devices.  It determines the format of an analogue sync input by
-- counting the time taken for several thousand lines of video, as well as
-- other information in order to determine the format of the reference input.
-- It also scans for a VFormat code from the LMH1981 and any matching codes are
-- presented to the register map.  This module outputs format, frequency and
-- timing information that can be used to genlock the video timing generator.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_genlock_if_v2.vhd,v 1.5 2010/11/29 11:48:16 justin.sibley Exp $
-- $Name: 1.4 $-- $Log: ipt_genlock_if_v2.vhd,v $
-- $Name: 1.4 $-- Revision 1.5  2010/11/29 11:48:16  justin.sibley
-- $Name: 1.4 $-- *** empty log message ***
-- $Name: 1.4 $--
-- Revision 1.4  2009/10/09 16:09:22  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/11/07 17:46:29  justin.sibley
-- Fixed some clock/jitter issues
--
-- Revision 1.1  2008/10/29 17:38:05  justin.sibley
-- Update for Testing Release
--
-- Revision 1.2  2008/09/12 16:15:46  justin.sibley
-- *** empty log message ***
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.5  2008/08/11 13:42:32  justin.sibley
-- - Fixed timing for all formats
-- - Genlock operation correct
-- - Altera PLLs lock correctly
-- - Xilinx now meets timing
-- - Pulse bar broken
--
-- Revision 1.4  2008/08/07 19:27:16  justin.sibley
-- Fixed lots of stuff:
--  - Genlock now functions correctly
--  - Create RAM modules for audio and missing testpattern, these should now work
--  - Cleaned up lots of video timing issues
--  - Fixed some timing problems with Xilinx Code
--  - Tidied up datapath / cleaned up video timing and delays
--  - Added TRS and Pattern timing flags
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
-------------------------------------------------------------------------------

--! Use IEEE Library
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;
use std.textio.all;

--! Use project defines
library work;
use work.ipt_include.ALL;

--! Genlock interface module

--! This module analyses the timing information provided by the LMH1981 device and determines the 
--! format of the analogue reference.  It uses both the format type provided by the LMH1981, and 
--! the frame time which is determined by comparison to the fixed clock, in order to deduce the
--! analogue reference format.
entity ipt_genlock_if is
  generic
  (
    G_FIX_FREQ        : REAL RANGE 25000.0 to 100000.0:= 25175.0 --! Set fix clock frequency for standard detect  - Note x1000 e.g. 25175 = 25.175 MHz
  );
  port
  (
    fix_clk           :   in    std_logic;                        --! Fixed rate clock input
    fix_rst           :   in    std_logic;                        --! System Reset
    
    pll_clk           :   in    std_logic;                        --! Pll clock input
    pll_clk_en        :   in    std_logic;                        --! Pll clock enable
    
    --From LMH1982
    tof               :   in    std_logic;                        --! Top of frame pulse
    genlock_no_lock   :   in    std_logic;                        --! No Lock from LMH1982
    genlock_no_ref    :   in    std_logic;                        --! No Reference from LMH1982
    
    --From LMH1981
    hsync             :   in    std_logic;                        --! HSync from LMH1981
    vsync             :   in    std_logic;                        --! VSync from LMH1981
    oddeven           :   in    std_logic;                        --! Oddeven from LMH1981
    vformat           :   in    std_logic;                        --! VFormat from LMH1981
    
    --Output
    status_genlock    :   out   std_logic_vector(15 downto 0);    --! Genlock status
    status_vformat_1  :   out   std_logic_Vector(15 downto 0);    --! Format Type and Frame (rate) type
    status_vformat_2  :   out   std_logic_Vector(15 downto 0);    --! Frame time count
    
    genlock_fvh       :   out   std_logic_vector(2 downto 0);     --! Output timing
    format_genlock    :   out   std_logic_Vector(3 downto 0);     --! Output format
    freq_genlock      :   out   std_logic_Vector(2 downto 0);     --! Output freq
    genlock_present   :   out   std_logic                         --! Reference detected
  );
end entity;

--! Architecture of ipt_genlock_if
architecture rtl of ipt_genlock_if is

  SIGNAL tof_dly              : std_logic_vector(3 downto 0) := X"0";
  SIGNAL ftof_dly             : std_logic_vector(3 downto 0) := X"0";  
  
  SIGNAL tof_toggle           : STD_LOGIC := '0';
  
  SIGNAL p_tof                : STD_LOGIC_VECTOR(2 DOWNTO 0) := "000";

  SIGNAL vsync_dly            : STD_LOGIC_VECTOR(1 DOWNTO 0) := (Others => '0');
  SIGNAL hsync_dly            : STD_LOGIC_VECTOR(1 DOWNTO 0) := (Others => '0');
  SIGNAL hsync_cnt            : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  SIGNAL h_cnt                : STD_LOGIC_VECTOR(3 DOWNTO 0) := X"0";
  SIGNAL vformat_sr           : STD_LOGIC_VECTOR(10 DOWNTO 0) := (Others => '0');
  SIGNAL vformat_latch        : STD_LOGIC_VECTOR(10 DOWNTO 0) := (Others => '0');

  SIGNAL format_typ           : std_logic_Vector(2 DOWNTO 0) := (Others => '0');
  SIGNAL format_typ_decode    : std_logic_vector(2 downto 0) := (Others => '0');
  
  SIGNAL i_format_genlock     : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  SIGNAL i_freq_genlock       : STD_LOGIC_VECTOR(2 DOWNTO 0) := (Others => '0');
  
  CONSTANT FRAME_TIM_60       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"199B";      -- 1(sec) / rate * FIX_FREQ * 8000 / 512
  CONSTANT FRAME_TIM_59       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"19A2";
  CONSTANT FRAME_TIM_50       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"1EBB";
  CONSTANT FRAME_TIM_30       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"3337";
  CONSTANT FRAME_TIM_29       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"3345";
  CONSTANT FRAME_TIM_25       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"3D76";
  CONSTANT FRAME_TIM_24       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"4005";
  CONSTANT FRAME_TIM_23       : STD_LOGIC_VECTOR(15 DOWNTO 0) :=  X"4016";
       
  CONSTANT C_FORMAT_TYP_576I  : STD_LOGIC_VECTOR(2 DOWNTO 0) := "001";
  CONSTANT C_FORMAT_TYP_480I  : STD_LOGIC_VECTOR(2 DOWNTO 0) := "010";
  CONSTANT C_FORMAT_TYP_576P  : STD_LOGIC_VECTOR(2 DOWNTO 0) := "011";
  CONSTANT C_FORMAT_TYP_480P  : STD_LOGIC_VECTOR(2 DOWNTO 0) := "100";
  CONSTANT C_FORMAT_TYP_720P  : STD_LOGIC_VECTOR(2 DOWNTO 0) := "101";
  CONSTANT C_FORMAT_TYP_1080I : STD_LOGIC_VECTOR(2 DOWNTO 0) := "110";
  CONSTANT C_FORMAT_TYP_1080P : STD_LOGIC_VECTOR(2 DOWNTO 0) := "111";
  CONSTANT C_FORMAT_TYP_UNK   : STD_LOGIC_VECTOR(2 DOWNTO 0) := "000";
  
  CONSTANT C_FRAME_60         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "111";
  CONSTANT C_FRAME_59         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "110";
  CONSTANT C_FRAME_50         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "101";
  CONSTANT C_FRAME_30         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "100";
  CONSTANT C_FRAME_29         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "011";
  CONSTANT C_FRAME_25         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "010";
  CONSTANT C_FRAME_24         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "001";
  CONSTANT C_FRAME_23         : STD_LOGIC_VECTOR(2 DOWNTO 0) := "000";
    
  SIGNAL frame_tim_sto        : STD_LOGIC_VECTOR(15 DOWNTO 0) := (Others => '0');
  
  SIGNAL frame_typ            : STD_LOGIC_VECTOR(2 DOWNTO 0);
  SIGNAL frame_cnt            : STD_LOGIC_VECTOR(24 DOWNTO 0) := (Others => '0');
  SIGNAL cnt_frames           : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  
  SIGNAL oddeven_last         : STD_LOGIC_VECTOR(1 DOWNTO 0) := (Others => '0');
  SIGNAL prog_video           : STD_LOGIC;
  
begin

  process (pll_clk) begin 
    if (rising_edge(pll_clk)) then
      if (pll_clk_en = '1') then
        p_tof <= p_tof(1 downto 0) & tof;
    
        if (p_tof(2) = '1') and (p_tof(1) = '0') then
          genlock_fvh(1) <= '1';
        else
          genlock_fvh(1) <= '0';
        end if;
        
        if (p_tof(1) = '0') then
          tof_toggle <= not tof_toggle;
        end if;
      end if;      
    end if;
  end process;
  genlock_fvh(0) <= '0';
  genlock_fvh(2) <= '0';

  process (fix_clk) begin
    if (rising_edge(fix_clk)) then
      hsync_dly <= hsync_dly(0) & hsync;
      if (hsync_dly(1) = '1') and (hsync_dly(0) = '0') then
        hsync_cnt <= (Others => '0');
      elsif (hsync_cnt /= x"F") then
        hsync_cnt <= hsync_cnt + 1;
      end if;
      if (hsync_cnt = x"E") then
        vsync_dly(0) <= vsync;        
        
      end if;              
      vsync_dly(1) <= vsync_dly(0);
      if (vsync_dly(1) = '1') and ( vsync_dly(0) = '0') then
        oddeven_last <= oddeven_last(0) & oddeven;
      end if;
    end if;
  end process;
  
  process (fix_clk) begin
    if (rising_edge(fix_clk)) then
      if (hsync_dly(1) = '1') and (hsync_dly(0) = '0') then
        vformat_sr <= vformat_sr(9 DOWNTO 0) & vformat;
        if (hsync_cnt = x"D") then
          vformat_latch <= vformat_sr;
        end if;
      end if;
    end if;
  end process;
  
  process (fix_clk) begin 
    if (rising_edge(fix_clk)) then
      case vformat_sr is
        when "00100110110" =>   format_typ <= C_FORMAT_TYP_576I;  --PAL  / 576 I
        when "00100110101" =>   format_typ <= C_FORMAT_TYP_576I;  --PAL  / 576 I        
        when "00100000100" =>   format_typ <= C_FORMAT_TYP_480I;  --NTSC / 480 I
        when "00100000011" =>   format_typ <= C_FORMAT_TYP_480I;  --NTSC / 480 I 
        when "01000001010" =>   format_typ <= C_FORMAT_TYP_480P;  --480P
        when "01001101110" =>   format_typ <= C_FORMAT_TYP_576P;  --576P
        when "01011101011" =>   format_typ <= C_FORMAT_TYP_720P;  --720P
        when "01000110000" =>   format_typ <= C_FORMAT_TYP_1080I;  --1080I  560
        when "01000101111" =>   format_typ <= C_FORMAT_TYP_1080I;  --1080I  559
        when "10001100010" =>   format_typ <= C_FORMAT_TYP_1080P;  --1080P
        when others =>        
      end case;
    end if;
  end process;

  process (fix_clk) begin 
    if (rising_edge(fix_clk)) then
      if (vsync_dly(1) = '1') and (vsync_dly(0) = '0') then
        --frame_cnt <= (Others => '0');
        cnt_frames <= cnt_frames + 1;        
      elsif (cnt_frames(3) = '1') then
        cnt_frames <= (Others => '0');
        if (prog_video = '0') then  --Double time in interlaced modes to get a frame rate.
          frame_tim_sto <= frame_cnt(23 DOWNTO 8);
        else
          frame_tim_sto <= frame_cnt(24 downto 9);
        end if;
        frame_cnt <= (Others => '0');
      else
        frame_cnt <= frame_cnt + 1;
      end if;
    end if;
  end process;
  
  process (fix_clk) Begin
    if (rising_edge(fix_clk)) then
      case frame_tim_sto(15 downto 4) is
        when FRAME_TIM_60(15 downto 4) => frame_typ <= C_FRAME_60;
        when FRAME_TIM_59(15 downto 4) => frame_typ <= C_FRAME_59;
        when FRAME_TIM_50(15 downto 4) => frame_typ <= C_FRAME_50;
        when FRAME_TIM_30(15 downto 4) => frame_typ <= C_FRAME_30;
        when FRAME_TIM_29(15 downto 4) => frame_typ <= C_FRAME_29;
        when FRAME_TIM_25(15 downto 4) => frame_typ <= C_FRAME_25;
        when FRAME_TIM_24(15 downto 4) => frame_typ <= C_FRAME_24;
        when FRAME_TIM_23(15 downto 4) => frame_typ <= C_FRAME_23;
        when others =>
      end case;
    end if;
  end process;
  
  prog_video <= '0' when oddeven_last(1) /= oddeven_last(0) else '1';  --Oddeven should toggle each field for interlace
  
  process (fix_clk) begin
    if (rising_Edge(fix_clk)) then
      if (format_typ = C_FORMAT_TYP_1080P) then
        if (frame_typ = C_FRAME_60) then
          i_format_genlock <= P1080_60;
          i_freq_genlock   <= CLK_148_50;
        elsif (frame_typ = C_FRAME_59) then
          i_format_genlock <= P1080_60;
          i_freq_genlock   <= CLK_148_35;

        elsif (frame_typ = C_FRAME_50) then
          i_format_genlock <= P1080_50;
          i_freq_genlock   <= CLK_148_50;

        elsif (frame_typ = C_FRAME_30) then
          i_format_genlock <= P1080_30;
          i_freq_genlock   <= CLK_74_250;
        elsif (frame_typ = C_FRAME_29) then
          i_format_genlock <= P1080_30;
          i_freq_genlock   <= CLK_74_176;

        elsif (frame_typ = C_FRAME_25) then
          i_format_genlock <= P1080_25;
          i_freq_genlock   <= CLK_74_250;

          elsif (frame_typ = C_FRAME_24) then
          i_format_genlock <= P1080_24;
          i_freq_genlock   <= CLK_74_250;
        elsif (frame_typ = C_FRAME_23) then
          i_format_genlock <= P1080_24;
          i_freq_genlock   <= CLK_74_176;
        else
          i_format_genlock <= UNKNOWN_VIDEO;
        end if;
      elsif (format_typ = C_FORMAT_TYP_1080I) then
        if (frame_typ = C_FRAME_30) then
          i_format_genlock <= I1080_60;
          i_freq_genlock   <= CLK_74_250;
        elsif (frame_typ = C_FRAME_29) then
          i_format_genlock <= I1080_60;
          i_freq_genlock   <= CLK_74_176;

        elsif (frame_typ = C_FRAME_25) then
          i_format_genlock <= I1080_50;
          i_freq_genlock   <= CLK_74_250;

          elsif (frame_typ = C_FRAME_24) then
          i_format_genlock <= S1080_24;
          i_freq_genlock   <= CLK_74_250;
        elsif (frame_typ = C_FRAME_23) then
          i_format_genlock <= S1080_24;
          i_freq_genlock   <= CLK_74_176;
        else
          i_format_genlock <= UNKNOWN_VIDEO;
        end if;
      elsif (format_typ = C_FORMAT_TYP_720P) then
        if (frame_typ = C_FRAME_60) then
          i_format_genlock <= P720_60;
          i_freq_genlock   <= CLK_74_250;
        elsif (frame_typ = C_FRAME_59) then
          i_format_genlock <= P720_60;
          i_freq_genlock   <= CLK_74_176;

        elsif (frame_typ = C_FRAME_50) then
          i_format_genlock <= P720_50;
          i_freq_genlock   <= CLK_74_250;

        elsif (frame_typ = C_FRAME_30) then
          i_format_genlock <= P720_30;
          i_freq_genlock   <= CLK_74_250;
        elsif (frame_typ = C_FRAME_29) then
          i_format_genlock <= P720_30;
          i_freq_genlock   <= CLK_74_176;

        elsif (frame_typ = C_FRAME_25) then
          i_format_genlock <= P720_25;
          i_freq_genlock   <= CLK_74_250;

        elsif (frame_typ = C_FRAME_24) then
          i_format_genlock <= P720_24;
          i_freq_genlock   <= CLK_74_250;
        elsif (frame_typ = C_FRAME_23) then
          i_format_genlock <= P720_24;
          i_freq_genlock   <= CLK_74_176;
        else
          i_format_genlock <= UNKNOWN_VIDEO;
        end if;
      elsif (format_typ = C_FORMAT_TYP_480I) then
        i_format_genlock <= I486_60;
        i_freq_genlock <= CLK_13_500;
      elsif (format_typ = C_FORMAT_TYP_576I) then
        i_format_genlock <= I576_50;
        i_freq_genlock <= CLK_13_500;
      else
        i_format_genlock <= UNKNOWN_VIDEO;
        i_freq_genlock   <= CLK_13_500;
      end if;
    end if;
  end process;
  
  status_genlock <= prog_video & "0" & oddeven_last & tof_toggle & "0"  & genlock_no_lock & genlock_no_ref & "0" & i_freq_genlock & i_format_genlock;  
  status_vformat_1 <= "0" & format_typ & "0" & frame_typ & x"00";
  status_vformat_2 <= frame_tim_sto;
  format_genlock <= i_format_genlock;
  freq_genlock   <= i_freq_genlock;
  

end architecture;