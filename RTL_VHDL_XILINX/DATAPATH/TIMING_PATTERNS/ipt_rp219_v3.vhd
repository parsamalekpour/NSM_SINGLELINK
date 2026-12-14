-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: ipt_rp219_v3.vhd,v $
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
-- Generates the RP219 testpattern.  It uses four lookup tables containing the
-- various colour bar and other patterns, as well as a ramp module.
--
-- ------------------------------------------------------------------------------
-- $Id: ipt_rp219_v3.vhd,v 1.5 2009/10/09 16:09:19 justin.sibley Exp $
-- $Name: $
-- $Log: ipt_rp219_v3.vhd,v $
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
-- Revision 1.5  2008/08/11 13:42:32  justin.sibley
-- - Fixed timing for all formats
-- - Genlock operation correct
-- - Altera PLLs lock correctly
-- - Xilinx now meets timing
-- - Pulse bar broken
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
USE work.ipt_include.all;

--! Generate SMTPE RP219 Pattern
ENTITY ipt_rp219 IS
  PORT
  (
    vid_clk       : IN  STD_LOGIC;                    --! Video Clock
    vid_clk_en    : IN  STD_LOGIC;                    --! Video Clock Enable
    vid_rst       : IN  STD_LOGIC;                    --! Video Reset
    
    format        : IN  STD_LOGIC_VECTOR(3 DOWNTO 0); --! Video Format
    sub_patsel    : IN  STD_LOGIC_VECTOR(2 DOWNTO 0); --! Select sub-patterns
    fvh           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0); --! Video timing
    pat_tim       : IN  STD_LOGIC;                    --! Start pattern generation
    vid_tim_data  : IN  STD_LOGIC_VECTOR(19 DOWNTO 0);--! 
    line          : IN  STD_LOGIC_VECTOR(10 DOWNTO 0);--! Line number
    
    vid_data      : OUT STD_LOGIC_VECTOR(19 DOWNTO 0) --! Test Pattern output.
  );
END ENTITY;

--! Architecture of ipt_rp219
ARCHITECTURE RTL OF ipt_rp219 IS

  --! RLE ROM for First Section
  COMPONENT rle_rp_219_1 IS  
  PORT
  (
    vid_clk       : IN  STD_LOGIC;
    vid_clk_en    : IN  STD_LOGIC;
    vid_rst       : IN  STD_LOGIC;
    read_addr     : IN  STD_LOGIC_VECTOR(8 DOWNTO 0);
    read_data     : OUT STD_LOGIC_VECTOR(35 DOWNTO 0)
  );
  END COMPONENT;

  --! RLE ROM for Second Section
  COMPONENT rle_rp_219_2 is
  PORT
  (
    vid_clk       : IN  STD_LOGIC;
    vid_clk_en    : IN  STD_LOGIC;
    vid_rst       : IN  STD_LOGIC;
    read_addr     : IN  STD_LOGIC_VECTOR(8 DOWNTO 0);
    read_data     : OUT STD_LOGIC_VECTOR(35 DOWNTO 0)
  );
  END COMPONENT;

  --! RLE ROM for Third Section
  COMPONENT rle_rp_219_3 IS
  PORT
  (
    vid_clk       : IN  STD_LOGIC;
    vid_clk_en    : IN  STD_LOGIC;
    vid_rst       : IN  STD_LOGIC;
    read_addr     : IN  STD_LOGIC_VECTOR(8 DOWNTO 0);
    read_data     : OUT STD_LOGIC_VECTOR(35 DOWNTO 0)
  );
  END COMPONENT; 

  --! RLE ROM for Fourth SECTION
  COMPONENT rle_rp_219_4 IS
  PORT
  (
    vid_clk       : IN  STD_LOGIC;
    vid_clk_en    : IN  STD_LOGIC;
    vid_rst       : IN  STD_LOGIC;
    read_addr     : IN  STD_LOGIC_VECTOR(8 DOWNTO 0);
    read_data     : OUT STD_LOGIC_VECTOR(35 DOWNTO 0)
  );
  END COMPONENT;  

  --! Generate ramp in third section
  COMPONENT ipt_rp219_ramp IS
  PORT
  (
    vid_clk       : IN  STD_LOGIC;
    vid_clk_en    : in  STD_LOGIC;
    vid_rst       : IN  STD_LOGIC;
    format        : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);    
    fvh           : IN  STD_LOGIC_VECTOR(2 DOWNTO 0);  
    out_en        : OUT STD_LOGIC;
    vid_data      : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)  
  );
  END COMPONENT;
  
  SIGNAL rom_len                : STD_LOGIC_VECTOR(5 DOWNTO 0) := (Others => '0');
  SIGNAL rom_cb                 : STD_LOGIC_VECTOR(9 DOWNTO 0);
  SIGNAL rom_cr                 : STD_LOGIC_VECTOR(9 DOWNTO 0);
  SIGNAL rom_y                  : STD_LOGIC_VECTOR(9 DOWNTO 0);

  SIGNAL rom_len_dly            : STD_LOGIC_VECTOR(5 DOWNTO 0) := (Others => '0');
  SIGNAL rom_cb_dly             : STD_LOGIC_VECTOR(9 DOWNTO 0);
  SIGNAL rom_cr_dly             : STD_LOGIC_VECTOR(9 DOWNTO 0);
  SIGNAL rom_y_dly              : STD_LOGIC_VECTOR(9 DOWNTO 0);

  SIGNAL vid_cb                 : STD_LOGIC_VECTOR(9 DOWNTO 0);
  SIGNAL vid_cr                 : STD_LOGIC_VECTOR(9 DOWNTO 0);
  SIGNAL vid_y                  : STD_LOGIC_VECTOR(9 DOWNTO 0);

  SIGNAL len_count              : STD_LOGIC_VECTOR(5 DOWNTO 0) := (Others => '0');

  SIGNAL read_addr              : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_nxt          : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_2_a      : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_2_b      : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_2_c      : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_2_d      : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');

  SIGNAL read_addr_219_2_nxt_a  : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_2_nxt_b  : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_2_nxt_c  : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_2_nxt_d  : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');

  SIGNAL read_addr_219_2        : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_219_3        : STD_LOGIC_VECTOR(8 DOWNTO 0) := (Others => '0');
  
  SIGNAL read_addr_219_3_nxt    : STD_LOGIC_VECTOR(8 DOWNTO 0);
  
  SIGNAL read_data              : STD_LOGIC_VECTOR(35 DOWNTO 0) := (Others => '0');
  
  SIGNAL read_data_1            : STD_LOGIC_VECTOR(35 DOWNTO 0);
  SIGNAL read_data_2            : STD_LOGIC_VECTOR(35 DOWNTO 0);
  SIGNAL read_data_3            : STD_LOGIC_VECTOR(35 DOWNTO 0);
  SIGNAL read_data_4            : STD_LOGIC_VECTOR(35 DOWNTO 0);
  SIGNAL read_data_1_reg        : STD_LOGIC_VECTOR(35 DOWNTO 0);
  SIGNAL read_data_2_reg        : STD_LOGIC_VECTOR(35 DOWNTO 0);
  SIGNAL read_data_3_reg        : STD_LOGIC_VECTOR(35 DOWNTO 0);
  SIGNAL read_data_4_reg        : STD_LOGIC_VECTOR(35 DOWNTO 0);
  
  SIGNAL read_data_ramp         : STD_LOGIC_VECTOR(19 DOWNTO 0);
  
  SIGNAL ramp_en                : STD_LOGIC;
  SIGNAL unv                    : STD_LOGIC;
  SIGNAL update                 : STD_LOGIC;
 
  SIGNAL line_patsel            : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  SIGNAL line_patsel1           : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  SIGNAL line_patsel2           : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  SIGNAL line_patsel3           : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  SIGNAL line_patsel4           : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  SIGNAL line_patsel5           : STD_LOGIC_VECTOR(3 DOWNTO 0) := (Others => '0');
  
  SIGNAL format_typ             : STD_LOGIC_VECTOR(4 DOWNTO 0) := (Others => '0');
  SIGNAL addr_rst               : STD_LOGIC_VECTOR(1 DOWNTO 0);
  SIGNAL i_line                 : STD_LOGIC_VECTOR(11 DOWNTO 0) := (Others => '0');
  
  SIGNAL h_dly                  : STD_LOGIC;
  SIGNAL tim_wait               : STD_LOGIC;
  SIGNAL rom_len_zero           : STD_LOGIC;
  SIGNAL len_count_zero         : STD_LOGIC;

  ATTRIBUTE keep        : STRING;
  ATTRIBUTE keep OF tim_wait : SIGNAL IS "TRUE";
  
BEGIN

  PROCESS(vid_clk)
  BEGIN 
    IF RISING_EDGE(vid_clk) THEN
      IF ( vid_clk_en = '1' ) THEN
        IF pat_tim = '1' THEN
          unv <= '1';
        ELSE
          unv <= NOT unv;
        END IF;

        h_dly <= fvh(0);
        
        IF ( fvh(0) = '1' AND h_dly = '0' ) THEN
          tim_wait <= '1';
        ELSIF pat_tim = '1' THEN
          tim_wait <= '0';
        END IF;
        
      END IF;      
    END IF;
  END PROCESS;


  addr_rst(1) <= format_typ(4) OR format_typ(3) ;
  addr_rst(0) <= format_typ(2) ;

  rom_len_zero   <= '1' WHEN rom_len   = "000000" ELSE '0' ;
  len_count_zero <= '1' WHEN len_count = "000000" ELSE '0' ;
  
  PROCESS (vid_clk)
  BEGIN
    IF (rising_edge(vid_clk)) THEN
      IF (vid_clk_en = '1') THEN
        if ( tim_wait = '1' and pat_tim = '0' ) then
          len_count      <= (Others => '0');
          rom_len        <= (Others => '0');
          update         <= '1';
          read_addr         <= ( addr_rst & "0000000" );
          read_addr_219_2_a <= ( addr_rst & "0000000" );
          read_addr_219_2_b <= ( addr_rst & "0000000" );
          read_addr_219_2_c <= ( addr_rst & "0000000" );
          read_addr_219_2_d <= ( addr_rst & "0000000" );
          read_addr_219_3   <= ( addr_rst & "0000000" );
        else
          if ( ( rom_len_zero = '1' and len_count_zero = '1' ) or ( len_count = rom_len_dly AND len_count_zero = '0' ) ) then
            read_addr         <= read_addr_nxt;
            read_addr_219_2_a <= read_addr_219_2_nxt_a;
            read_addr_219_2_b <= read_addr_219_2_nxt_b;
            read_addr_219_2_c <= read_addr_219_2_nxt_c;
            read_addr_219_2_d <= read_addr_219_2_nxt_d;
            read_addr_219_3   <= read_addr_219_3_nxt;
            
            len_count      <= (Others => '0');
            update         <= '1';
          else
            len_count      <= len_count + 1;
            update         <= '0';
          end if;

          if ( update = '1' ) then
            if ( line_patsel(0) = '1' ) then
              rom_len <= read_data_1(35 DOWNTO 30);
              rom_cr  <= read_data_1(29 DOWNTO 20);
              rom_cb  <= read_data_1(19 DOWNTO 10);
              rom_y   <= read_data_1(9 DOWNTO 0);
            elsif (line_patsel(1) = '1') THEN
              rom_len <= read_data_2(35 DOWNTO 30);
              rom_cr  <= read_data_2(29 DOWNTO 20);
              rom_cb  <= read_data_2(19 DOWNTO 10);
              rom_y   <= read_data_2(9 DOWNTO 0);
            elsif (line_patsel(2) = '1') THEN
              rom_len <= read_data_3(35 DOWNTO 30);
              rom_cr  <= read_data_3(29 DOWNTO 20);
              rom_cb  <= read_data_3(19 DOWNTO 10);
              rom_y   <= read_data_3(9 DOWNTO 0);
            elsif (line_patsel(3) = '1') THEN
              rom_len <= read_data_4(35 DOWNTO 30);
              rom_cr  <= read_data_4(29 DOWNTO 20);
              rom_cb  <= read_data_4(19 DOWNTO 10);
              rom_y   <= read_data_4(9 DOWNTO 0);
            END IF;
              
            rom_cb_dly  <= rom_cb;
            rom_cr_dly  <= rom_cr;
            rom_y_dly   <= rom_y;
            rom_len_dly <= rom_len;
          END IF;
        END IF;
      END IF;
    END IF;
  END PROCESS;
  
  
  PROCESS ( read_addr_219_2_a, read_addr_219_2_b, read_addr_219_2_c, read_addr_219_2_d, sub_patsel )
  BEGIN
    CASE sub_patsel(1 downto 0) is
      WHEN "00" =>    read_addr_219_2 <= read_addr_219_2_a;
      WHEN "01" =>    read_addr_219_2 <= read_addr_219_2_b;
      WHEN "10" =>    read_addr_219_2 <= read_addr_219_2_c;
      WHEN "11" =>    read_addr_219_2 <= read_addr_219_2_d;
      WHEN OTHERS =>  read_addr_219_2 <= read_addr_219_2_a;
    END CASE;
  END PROCESS;
      
  --Perform all the magic 'jumps' required to select sub-patterns     
  PROCESS (	read_addr, read_addr_219_2_a, read_addr_219_2_b, read_addr_219_2_c, read_addr_219_2_d,
				read_addr_219_2_nxt_a, read_addr_219_2_nxt_b, read_addr_219_2_nxt_c, read_addr_219_2_nxt_d,
				read_addr_219_3, read_addr_219_3_nxt, sub_patsel )
	BEGIN
    CASE (read_addr_219_2_b) IS
      WHEN ( '0' & X"07" ) => read_addr_219_2_nxt_b <= ( '0' & X"40" );
      WHEN ( '0' & X"4D" ) => read_addr_219_2_nxt_b <= ( '0' & X"10" );
      WHEN ( '0' & X"8A" ) => read_addr_219_2_nxt_b <= ( '0' & X"C0" );
      WHEN ( '0' & X"D1" ) => read_addr_219_2_nxt_b <= ( '0' & X"96" );
      WHEN ( '1' & X"0B" ) => read_addr_219_2_nxt_b <= ( '1' & X"40" );
      WHEN ( '1' & X"52" ) => read_addr_219_2_nxt_b <= ( '1' & X"18" );
      WHEN OTHERS          => read_addr_219_2_nxt_b <= read_addr_219_2_b + 1;
    END CASE;

    CASE (read_addr_219_2_c) IS
      WHEN ( '0' & X"07" ) => read_addr_219_2_nxt_c <= ( '0' & X"54" );
      WHEN ( '0' & X"61" ) => read_addr_219_2_nxt_c <= ( '0' & X"10" );
      WHEN ( '0' & X"8A" ) => read_addr_219_2_nxt_c <= ( '0' & X"D4" );
      WHEN ( '0' & X"E6" ) => read_addr_219_2_nxt_c <= ( '0' & X"96" );
      WHEN ( '1' & X"0B" ) => read_addr_219_2_nxt_c <= ( '1' & X"54" );
      WHEN ( '1' & X"67" ) => read_addr_219_2_nxt_c <= ( '1' & X"18" );
      WHEN OTHERS          => read_addr_219_2_nxt_c <= read_addr_219_2_c + 1;
    END CASE;

    CASE read_addr_219_2_d IS
      WHEN ( '0' & X"07" ) => read_addr_219_2_nxt_d <= ( '0' & X"6A" );
      WHEN ( '0' & X"77" ) => read_addr_219_2_nxt_d <= ( '0' & X"10" );
      WHEN ( '0' & X"8A" ) => read_addr_219_2_nxt_d <= ( '0' & X"EA" );
      WHEN ( '0' & X"FC" ) => read_addr_219_2_nxt_d <= ( '0' & X"96" );
      WHEN ( '1' & X"0B" ) => read_addr_219_2_nxt_d <= ( '1' & X"6A" );
      WHEN ( '1' & X"7D" ) => read_addr_219_2_nxt_d <= ( '1' & X"18" );
      WHEN OTHERS          => read_addr_219_2_nxt_d <= read_addr_219_2_d + 1;
    END CASE;

    read_addr_219_2_nxt_a <= read_addr_219_2_a + 1;

    IF (sub_patsel(2) = '1') THEN
      CASE (read_addr_219_3) IS
        WHEN ( '0' & X"07" ) => read_addr_219_3_nxt <= ( '0' & X"60" );
        WHEN ( '0' & X"6B" ) => read_addr_219_3_nxt <= ( '0' & X"10" );
        WHEN ( '0' & X"8A" ) => read_addr_219_3_nxt <= ( '0' & X"E0" );
        WHEN ( '0' & X"F2" ) => read_addr_219_3_nxt <= ( '0' & X"96" );
        WHEN ( '1' & X"0B" ) => read_addr_219_3_nxt <= ( '1' & X"60" );
        WHEN ( '1' & X"73" ) => read_addr_219_3_nxt <= ( '1' & X"18" );
        WHEN OTHERS          => read_addr_219_3_nxt <= read_addr_219_3 + 1;
      END CASE;
    ELSE
      read_addr_219_3_nxt <= read_addr_219_3 + 1;
    END IF;
    
    read_addr_nxt <= read_addr + 1;
  END PROCESS;


  vid_y  <= rom_y_dly;
  vid_cr <= rom_cr_dly;
  vid_cb <= rom_cb_dly;

  PROCESS(vid_clk)
  BEGIN
    IF rising_edge(vid_clk) THEN
      IF (vid_clk_en = '1') THEN
        if (line_patsel = "0100" and ramp_en = '1') then
          vid_data <= read_data_ramp;
        elsif (unv = '1') then
          vid_data <= vid_y & vid_cb;
        else
          vid_data <= vid_y & vid_cr;
        end if;
      end if;
    END IF;
  END PROCESS;

  PROCESS (vid_clk)
  BEGIN
    IF (rising_edge(vid_clk)) THEN
      IF (vid_clk_en = '1') THEN
        CASE format IS
          WHEN I576_50  => format_typ <= "00001";
          WHEN I486_60  => format_typ <= "00010";
          WHEN P720_24  => format_typ <= "00100";
          WHEN P720_25  => format_typ <= "00100";
          WHEN P720_30  => format_typ <= "00100";    
          WHEN P720_50  => format_typ <= "00100";
          WHEN P720_60  => format_typ <= "00100";
          WHEN S1080_24 => format_typ <= "01000";
          WHEN I1080_50 => format_typ <= "01000";
          WHEN I1080_60 => format_typ <= "01000";
          WHEN P1080_24 => format_typ <= "10000";
          WHEN P1080_25 => format_typ <= "10000";
          WHEN P1080_30 => format_typ <= "10000";
          WHEN P1080_50 => format_typ <= "10000";
          WHEN OTHERS   => format_typ <= "10000";
        END CASE;
      END IF;
    END IF;
  END PROCESS;

  --Generate pattern selection signals
  PROCESS (vid_clk)
  BEGIN
    IF (rising_edge(vid_clk)) THEN 
      IF (vid_clk_en = '1') THEN
        i_line <= '0' & line;                      
      
        case i_line is
          when X"001" => line_patsel1 <= "0001";  --Start First Pattern
          when X"0BF" => line_patsel1 <= "0010";
          when X"0D7" => line_patsel1 <= "0100";
          when X"0EF" => line_patsel1 <= "1000";
          when X"14F" => line_patsel1 <= "0001";
          when X"1F8" => line_patsel1 <= "0010";
          when X"210" => line_patsel1 <= "0100";
          when X"228" => line_patsel1 <= "1000";
          when others => null;
        end case;
        case i_line is
          when X"001" => line_patsel2 <= "0001";
          when X"0A3" => line_patsel2 <= "0010";
          when X"0B8" => line_patsel2 <= "0100";
          when X"0CD" => line_patsel2 <= "1000";
          when X"11A" => line_patsel2 <= "0001";
          when X"1A9" => line_patsel2 <= "0010";
          when X"1BE" => line_patsel2 <= "0100";
          when X"1D3" => line_patsel2 <= "1000";
          when others => null;
        end case;
        case i_line is
          when X"001" => line_patsel3 <= "0001";
          when X"1BE" => line_patsel3 <= "0010";
          when X"1FA" => line_patsel3 <= "0100";
          when X"236" => line_patsel3 <= "1000";
          when others => null;
        end case;
        case i_line is
          when X"001" => line_patsel4 <= "0001";
          when X"150" => line_patsel4 <= "0010";
          when X"17D" => line_patsel4 <= "0100";
          when X"1AA" => line_patsel4 <= "1000";
          when X"244" => line_patsel4 <= "0001";
          when X"383" => line_patsel4 <= "0010";
          when X"3B0" => line_patsel4 <= "0100";
          when X"3DD" => line_patsel4 <= "1000";
          when others => null;
        end case;
        case i_line is
          when X"001" => line_patsel5 <= "0001";
          when X"29F" => line_patsel5 <= "0010";
          when X"2F9" => line_patsel5 <= "0100";
          when X"353" => line_patsel5 <= "1000";
          when others => null;
        end case;
        
        IF (fvh(0) = '1') THEN
          CASE format_typ IS 
            WHEN "00001" => line_patsel <= line_patsel1;
            WHEN "00010" => line_patsel <= line_patsel2;
            WHEN "00100" => line_patsel <= line_patsel3;
            WHEN "01000" => line_patsel <= line_patsel4;
            WHEN OTHERS  => line_patsel <= line_patsel5;
          END CASE;
        END IF;
      END IF;
    END IF;
  END PROCESS;
  

  PROCESS (vid_clk)
  BEGIN
    IF (rising_edge(vid_clk)) THEN  
      IF (vid_clk_en = '1') THEN
        read_data_1_reg <= read_data_1;
        read_data_2_reg <= read_data_2;
        read_data_3_reg <= read_data_3;
        read_data_4_reg <= read_data_4;
      END IF;
    END IF;
  END PROCESS;
  
    
  --LUTS
  --! First Section RLE LUT
  u_rle_rp_219_1 : rle_rp_219_1
  port map
  (
    vid_clk   => vid_clk,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst,
    read_addr => read_addr,
    read_data => read_data_1
  );

  --! Second Section RLE LUT
  u_rle_rp_219_2 : rle_rp_219_2
  port map
  (
    vid_clk   => vid_clk,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst,
    read_addr => read_addr_219_2,
    read_data => read_data_2
  );

  --! Third Section RLE LUT
  u_rle_rp_219_3 : rle_rp_219_3
  port map
  (
    vid_clk   => vid_clk,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst,
    read_addr => read_addr_219_3,
    read_data => read_data_3
  );

  --! Fourth Section RLE LUT
  u_rle_rp_219_4 : rle_rp_219_4
  port map
  (
    vid_clk   => vid_clk,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst,
    read_addr => read_addr,
    read_data => read_data_4
  );

  --! Third Section Ramp
  u_ipt_rp219_ramp : ipt_rp219_ramp
  port map
  (
    vid_clk   => vid_clk,
    vid_clk_en=> vid_clk_en,
    vid_rst   => vid_rst,
    format    => format,
    fvh       => fvh,
    out_en    => ramp_en,
    vid_data  => read_data_ramp  
  );
  
end architecture;
