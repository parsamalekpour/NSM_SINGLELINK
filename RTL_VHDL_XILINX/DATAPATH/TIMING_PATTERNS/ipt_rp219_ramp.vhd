-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_rp219_ramp.vhd,v $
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
-- $Revision: 1.3 $ $Date: 2009/10/09 16:09:18 $
--
-- Description:
-- Generate the ramp portion of the RP219 Patterns
-- ------------------------------------------------------------------------------
-- $Id: ipt_rp219_ramp.vhd,v 1.3 2009/10/09 16:09:18 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_rp219_ramp.vhd,v $
-- Revision 1.3  2009/10/09 16:09:18  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.2  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.1  2008/08/15 14:41:17  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.4  2008/08/14 08:25:04  justin.sibley
-- - Updated software to provide buttons and switches interface
-- - Fixed 3G Standard detection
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
USE ieee.std_logic_arith.ALL;

--! Use project defines
LIBRARY work;
USE work.ipt_include.ALL;

--! Generate ramp section of RP219
entity ipt_rp219_ramp is
  port (
    vid_clk   :   IN  std_logic;                    --! Video Clock
    vid_clk_en:   IN  std_Logic;                    --! Video Clock Enable
    vid_rst   :   IN  std_logic;                    --! Reset
    out_en    :   OUT std_logic;                    --! Ramp enable
    format    :   IN  std_logic_vector(3 downto 0); --! Video Format
    fvh       :   IN  std_logic_vector(2 downto 0); --! Video timing
    vid_data  :   OUT std_logic_vector(19 downto 0) --! Output data
    
  );
end entity;

--! Architecture of ipt_rp219_ramp
architecture rtl of ipt_rp219_ramp is

  SIGNAL rampcnt : std_logic_vector(17 downto 0) := (Others => '0');
  
  SIGNAL rampinc : std_logic_vector(9 downto 0):= (Others => '0');
  
  SIGNAL fvh0_dly: std_logic;
  SIGNAL h_cnt   : std_logic_vector(11 downto 0) := (Others => '0');
  
  CONSTANT C_START_720 : std_logic_vector(11 downto 0) := X"0A8";
  CONSTANT C_START_1280 : std_logic_vector(11 downto 0) := X"12E";
  CONSTANT C_START_1920 : std_logic_vector(11 downto 0) := X"1C2";
  
  
  CONSTANT C_END_720  : std_logic_vector(11 downto 0) := X"252";
  CONSTANT C_END_1280  : std_logic_vector(11 downto 0) := X"41E";
  CONSTANT C_END_1920  : std_logic_vector(11 downto 0) := X"62A";
  
  
  
  
  CONSTANT C_INC_720 : std_logic_vector(9 downto 0) := "1000001111";
  CONSTANT C_INC_1280: std_logic_vector(9 downto 0) := "0100101001";
  CONSTANT C_INC_1920: std_logic_vector(9 downto 0) := "0011000110";
  
  SIGNAL i_out_en :   std_logic;
  
BEGIN

  process (format) begin
    case format is
      WHEN I576_50      => rampinc <= C_INC_720;
      WHEN I486_60      => rampinc <= C_INC_720;
      WHEN P720_50      => rampinc <= C_INC_1280;
      WHEN P720_60      => rampinc <= C_INC_1280;
      WHEN S1080_24      => rampinc <= C_INC_1920;
      WHEN I1080_50      => rampinc <= C_INC_1920;
      WHEN I1080_60      => rampinc <= C_INC_1920;
      WHEN P1080_24      => rampinc <= C_INC_1920;
      WHEN P1080_25      => rampinc <= C_INC_1920;
      WHEN P1080_30      => rampinc <= C_INC_1920;
      WHEN P1080_50      => rampinc <= C_INC_1920;
      WHEN P1080_60      => rampinc <= C_INC_1920;
      WHEN OTHERS       => rampinc <= C_INC_1920;
    end case;
  end process;

  process (vid_clk) begin
    if (rising_edge(vid_clk)) Then
      if (vid_clk_en = '1') THEN
        case format is
          WHEN I576_50      => if (h_cnt = C_START_720) then i_out_en <= '1'; elsif (h_cnt = C_END_720) then i_out_en <= '0'; end if;
          WHEN I486_60      => if (h_cnt = C_START_720) then i_out_en <= '1'; elsif (h_cnt = C_END_720) then i_out_en <= '0'; end if;
          WHEN P720_50      => if (h_cnt = C_START_1280) then i_out_en <= '1'; elsif (h_cnt = C_END_1280) then i_out_en <= '0'; end if;
          WHEN P720_60      => if (h_cnt = C_START_1280) then i_out_en <= '1'; elsif (h_cnt = C_END_1280) then i_out_en <= '0'; end if;
          WHEN S1080_24      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN I1080_50      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN I1080_60      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN P1080_24      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN P1080_25      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN P1080_30      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN P1080_50      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN P1080_60      => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
          WHEN OTHERS       => if (h_cnt = C_START_1920) then i_out_en <= '1'; elsif (h_cnt = C_END_1920) then i_out_en <= '0'; end if;
        end case;
      end if;
    end if;
  end process;

  
  process (vid_clk) begin
    if (rising_edge(vid_clk)) then
      if (vid_clk_en = '1') THEN
        fvh0_dly <= fvh(0);
        if (fvh(0) = '1') then  
          h_cnt <= (Others => '0');
        else
          h_cnt <= h_cnt + 1;
        end if;
        
        case format is
          WHEN I576_50      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN I486_60      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN P720_50      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN P720_60      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN S1080_24      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN I1080_50      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN I1080_60      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN P1080_24      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN P1080_25      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN P1080_30      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN P1080_50      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN P1080_60      => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
          WHEN OTHERS       => if (i_out_en = '1') then rampcnt <= rampcnt + rampinc; else rampcnt <= "000100001100000000"; end if;
        end case;
      end if;
    end if;
  end process;
  
  vid_data <= rampcnt(17 downto 8) & "1000000000";
   
--  out_en <= '1' when rampcnt /= "000000000000000000" else '0';  --Enable ramp output
  out_en <= i_out_en;
end architecture;