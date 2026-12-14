-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_smpte75.vhd,v $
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
-- $Revision: 1.5 $ $Date: 2009/10/09 16:09:19 $
--
-- Description:
-- Generate SMPTE 75% Colour Bars: Generates the 75% bars, chroma bars and IQ/pluge
-- pattern.
-- ------------------------------------------------------------------------------
-- $Id: ipt_smpte75.vhd,v 1.5 2009/10/09 16:09:19 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_smpte75.vhd,v $
-- Revision 1.5  2009/10/09 16:09:19  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.4  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.3  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
--
-- Revision 1.2  2008/09/02 09:09:47  justin.sibley
-- Fix EDH Check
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
USE ieee.std_logic_arith.ALL;

--! Use project defines
LIBRARY work;
USE work.ipt_include.ALL;

--! Generate SMPTE Bars test pattern
entity ipt_smpte75 is
  port (
    vid_clk   :   IN  std_logic;                        --! Video Clock
    vid_clk_en:   in  std_logic;                        --! Video Clock Enable
    vid_rst   :   IN  std_logic;                        --! Reset
  
    format    :   IN  std_logic_vector(3 downto 0);     --! Video Format
    patsel    :   IN  std_logic_Vector(1 downto 0);     --! Unused
    pat_tim   :   IN  std_logic;                        --! Start pattern generation
    fvh       :   IN  std_logic_vector(2 downto 0);     --! Video timing
    vid_tim_data: IN  std_logic_Vector(19 downto 0);    --! Unused
    line      :   IN  std_logic_vector(10 downto 0);    --! Video Line Number
    
    vid_data  :   OUT std_logic_vector(19 downto 0)     --! Output video data
    
  );
end entity;

--! Architecture of ipt_smpte75
architecture RTL of ipt_smpte75 is
  --! 75% Colour Bars LUT
  component rle_75_75_bars_lut is
  port (
    vid_clk   :   in  std_logic;
    vid_clk_en:   in  std_logic;
    vid_rst   :   in  std_logic;
    read_addr :   in  std_logic_vector(8 downto 0);
    read_data :   out std_logic_vector(35 downto 0)
  );
  end component;
  --! Chroma Bars LUT  
  component rle_chroma_bars_lut is
  port (
    vid_clk   :   in  std_logic;
    vid_clk_en:   in  std_logic;
    vid_rst   :   in  std_logic;
    read_addr :   in  std_logic_vector(8 downto 0);
    read_data :   out std_logic_vector(35 downto 0)
  );
  end component;
  --! IQ & PLUGE LUT
  component rle_iq_pluge_lut is
  port (
    vid_clk   :   in  std_logic;
    vid_clk_en:   in  std_logic;
    vid_rst   :   in  std_logic;
    read_addr :   in  std_logic_vector(8 downto 0);
    read_data :   out std_logic_vector(35 downto 0)
  );
  end component;
  

  SIGNAL rom_len        : std_logic_vector(5 DOWNTO 0) := (Others => '0');
  SIGNAL rom_cb         : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_cr         : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_y          : std_logic_vector(9 DOWNTO 0);

  SIGNAL rom_len_dly    : std_logic_vector(5 DOWNTO 0) := (Others => '0');
  SIGNAL rom_cb_dly     : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_cr_dly     : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_y_dly      : std_logic_vector(9 DOWNTO 0);
  
  SIGNAL vid_len        : std_logic_vector(5 DOWNTO 0) := (Others => '0');
  SIGNAL vid_cb         : std_logic_vector(9 DOWNTO 0);
  SIGNAL vid_cr         : std_logic_vector(9 DOWNTO 0);
  SIGNAL vid_y          : std_logic_vector(9 DOWNTO 0);

  SIGNAL len_count      : std_logic_vector(5 DOWNTO 0) := (Others => '0');

  SIGNAL read_addr      : std_logic_vector(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_nxt  : std_logic_vector(8 DOWNTO 0);
  SIGNAL read_data      : std_logic_vector(35 DOWNTO 0);
  
  SIGNAL read_data_1    : std_logic_vector(35 downto 0);
  SIGNAL read_data_2    : std_logic_vector(35 downto 0);
  SIGNAL read_data_3    : std_logic_vector(35 downto 0);
  
  SIGNAL unv            : std_logic;

  SIGNAL update         : std_logic;
  SIGNAL update_d1      : std_logic;

  SIGNAL line_patsel    : std_logic_vector(2 downto 0);
  SIGNAL line_patsel1    : std_logic_vector(2 downto 0);
  SIGNAL line_patsel2    : std_logic_vector(2 downto 0);
  SIGNAL line_patsel3    : std_logic_vector(2 downto 0);
  SIGNAL line_patsel4    : std_logic_vector(2 downto 0);
  SIGNAL line_patsel5    : std_logic_vector(2 downto 0);
  
  SIGNAL format_typ     : std_logic_vector(4 downto 0);
  SIGNAL i_line         : std_logic_vector(11 downto 0);
  
  SIGNAL fvh_d1   : std_logic;

  SIGNAL h_dly          : STD_LOGIC;
  SIGNAL len_count_zero : STD_LOGIC; 
  SIGNAL rom_len_zero   : STD_LOGIC; 
  SIGNAL tim_wait       : STD_LOGIC;

  ATTRIBUTE keep        : STRING;
  ATTRIBUTE keep OF tim_wait : SIGNAL IS "TRUE";
  
  
begin
  
  i_line <= '0' & line;
  

  PROCESS(vid_clk) BEGIN 
    IF RISING_EDGE(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        IF (pat_tim = '1') THEN
          unv <= '1';
        ELSE
          unv <= not unv;
        END IF;

        h_dly <= fvh(0);
        
        IF (fvh(0) = '1') and (h_dly = '0') then
          tim_wait <= '1';
        elsif pat_tim = '1' then
          tim_wait <= '0';
        end if;
      END IF;
    END IF;
  END PROCESS;

  rom_len_zero   <= '1' WHEN rom_len   = "000000" ELSE '0' ;
  len_count_zero <= '1' WHEN len_count = "000000" ELSE '0' ;

  process (vid_clk) begin
    if (rising_edge(vid_clk)) then
      IF (vid_clk_en = '1') THEN
        if (tim_wait = '1') and (pat_tim = '0') then
          len_count      <= (Others => '0');
          rom_len        <= (Others => '0');
          rom_len_dly    <= (Others => '0');
          update         <= '1';
          --Reset addresses here.
          IF (format_typ = "00001") or (format_typ = "00010") then
            read_addr <= "000000000";
          ELSIF (format_typ = "00100") then
            read_addr <= "010000000";
          ELSE
            read_addr <= "100000000";
          END IF;
        else
          if ( rom_len_zero = '1' and len_count_zero = '1' ) or ( len_count = rom_len_dly and len_count_zero = '0' ) then
            read_addr      <= read_addr + 1;
            len_count      <= (Others => '0');
            update         <= '1';
          else
            len_count      <= len_count + 1;
            update         <= '0';
          end if;

          if ( update = '1' ) then
            rom_len_dly <= rom_len;
            rom_len <= read_data(35 DOWNTO 30);
            rom_cr <= read_data(29 DOWNTO 20);
            rom_cb <= read_data(19 DOWNTO 10);
            rom_y <= read_data(9 DOWNTO 0);
            rom_cb_dly <= rom_cb;
            rom_cr_dly <= rom_cr;
            rom_y_dly <= rom_y;
          end if;
          
        end if;
      end if;
    end if;
  end process;
      
  vid_y <= rom_y_dly;
  vid_cr <= rom_cr_dly;
  vid_cb <= rom_cb_dly;

  --these registers should be merged with the RAMB36 block
  PROCESS(vid_clk)
  BEGIN
    IF rising_edge(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        if (unv = '1') then
          vid_data <= vid_y & vid_cb;
        else
          vid_data <= vid_y & vid_cr;
        end if;
      END IF;
    END IF;
  END PROCESS;
  
    PROCESS (vid_clk) begin
    if (rising_edge(vid_clk)) Then
      IF (vid_clk_en = '1') THEN
        case format is
          WHEN I576_50      => format_typ <= "00001";
          WHEN I486_60      => format_typ <= "00010";
          WHEN P720_24      => format_typ <= "00100";
          WHEN P720_25      => format_typ <= "00100";
          WHEN P720_30      => format_typ <= "00100";    
          WHEN P720_50      => format_typ <= "00100";
          WHEN P720_60      => format_typ <= "00100";
          WHEN S1080_24      => format_typ <= "01000";
          WHEN I1080_50      => format_typ <= "01000";
          WHEN I1080_60      => format_typ <= "01000";
          WHEN P1080_24      => format_typ <= "10000";
          WHEN P1080_25      => format_typ <= "10000";
          WHEN P1080_30      => format_typ <= "10000";
          WHEN P1080_50      => format_typ <= "10000";
          WHEN Others       => format_typ <= "10000";
        END CASE;
      END IF;
    END IF;
  END PROCESS;

  --Generate pattern selection signals
  process (vid_clk) begin
    if (rising_edge(vid_clk)) then 
      IF (vid_clk_en = '1') THEN
        case i_line is
          when X"001" =>  line_patsel1 <= "001";  --Start First Pattern
          when X"0D6" =>  line_patsel1 <= "010";
          when X"0EE" =>  line_patsel1 <= "100";
          when X"14E" =>  line_patsel1 <= "001";
          when X"20F" =>  line_patsel1 <= "010";
          when X"227" =>  line_patsel1 <= "100";
          when others => null;
        end case;
        case i_line is
          when X"001" =>  line_patsel2 <= "001";
          when X"0B7" =>  line_patsel2 <= "010";
          when X"0CB" =>  line_patsel2 <= "100";
          when X"11B" =>  line_patsel2 <= "001";
          when X"1BD" =>  line_patsel2 <= "010";
          when X"1D1" =>  line_patsel2 <= "100";
          when others => null;
        end case;
        case i_line is
          when X"001" =>  line_patsel3 <= "001";
          when X"1FA" =>  line_patsel3 <= "010";
          when X"236" =>  line_patsel3 <= "100";
          when others => null;
        end case;
        case i_line is
          when X"001" =>  line_patsel4 <= "001";
          when X"17D" =>  line_patsel4 <= "010";
          when X"1AA" =>  line_patsel4 <= "100";
          when X"233" =>  line_patsel4 <= "001";
          when X"3AF" =>  line_patsel4 <= "010";
          when X"3DC" =>  line_patsel4 <= "100";
          when others => null;
        end case;
        case i_line is
          when X"001" =>  line_patsel5 <= "001";
          when X"2F9" =>  line_patsel5 <= "010";
          when X"353" =>  line_patsel5 <= "100";
          when others => null;
        end case;
        if (fvh(0) = '1') then
          case format_typ is 
            when "00001" => line_patsel <= line_patsel1;
            when "00010" => line_patsel <= line_patsel2;
            when "00100" => line_patsel <= line_patsel3;
            when "01000" => line_patsel <= line_patsel4;
            when Others  => line_patsel <= line_patsel5;
          end case;
        end if;
      end if;
    end if;
  end process;
  

  process (read_data_1,read_data_2,read_data_3,line_patsel) begin
    case line_patsel is
      when "001" => read_data <= read_data_1;
      when "010" => read_data <= read_data_2;
      when "100" => read_data <= read_data_3;
      when Others => read_data <= read_data_1;
    end case;
  end process;
  

  --! 75% Bars LUT
  u_rle_75_75_bars_lut:rle_75_75_bars_lut
  port map(
    vid_clk   => vid_clk   ,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst   ,
    read_addr => read_addr ,
    read_data => read_data_1
  );
  --! Chroma Bars LUT
  u_rle_chroma_bars_lut:rle_chroma_bars_lut
  port map(
    vid_clk   => vid_clk   ,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst   ,
    read_addr => read_addr ,
    read_data => read_data_2
  );
  --! IQ and PLUGE LUT
  u_rle_iq_pluge_lut:rle_iq_pluge_lut
  port map(
    vid_clk   => vid_clk   ,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst   ,
    read_addr => read_addr ,
    read_data => read_data_3
  );




end architecture;
