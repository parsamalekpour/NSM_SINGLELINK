-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: pulse_bar.vhd,v $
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
-- Generates the pulse/bar pattern.
--
-- ------------------------------------------------------------------------------
-- $Id: pulse_bar.vhd,v 1.5 2009/10/09 16:09:19 justin.sibley Exp $
-- $Name: $
-- $Log: pulse_bar.vhd,v $
-- Revision 1.5  2009/10/09 16:09:19  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.4  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.3  2008/11/03 15:02:43  justin.sibley
-- Checkin of Verliog Code
--
-- Revision 1.2  2008/10/21 17:42:39  justin.sibley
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

--! Generate pulse/bar pattern
ENTITY pulse_bar IS
PORT
(
  vid_rst       : IN STD_LOGIC ;                        --! System reset
  vid_clk       : IN STD_LOGIC ;                        --! Video clock
  vid_clk_en    : in  std_logic;                        --! Video Clock Enable
  format        : IN STD_LOGIC_VECTOR(3 DOWNTO 0) ;     --! Vide format number
  trs           : IN STD_LOGIC_VECTOR(2 DOWNTO 0) ;     --! Video timing signals
  pat_tim       : IN  STD_LOGIC;                        --! Trigger start of pattern gen.
  pattrn        : OUT STD_LOGIC_VECTOR(19 DOWNTO 0)     --! Test pattern 20-bit video out
) ;
END pulse_bar;


--! Architecture of pulse_bar
ARCHITECTURE RTL OF pulse_bar IS
  
  --Positions of pulses and transitions.
  --Constants refer to screen width here, not screen height
  CONSTANT    C_720P1     :   std_logic_vector(11 downto 0) := X"059";
  CONSTANT    C_720P2     :   std_logic_vector(11 downto 0) := X"0B4";
  CONSTANT    C_720P3     :   std_logic_vector(11 downto 0) := X"10D";
  CONSTANT    C_720P4     :   std_logic_vector(11 downto 0) := X"1BF";
  CONSTANT    C_720P5     :   std_logic_vector(11 downto 0) := X"21C";
  CONSTANT    C_720P6     :   std_logic_vector(11 downto 0) := X"273";

  CONSTANT    C_1280P1     :   std_logic_vector(11 downto 0) := X"09F";
  CONSTANT    C_1280P2     :   std_logic_vector(11 downto 0) := X"140";
  CONSTANT    C_1280P3     :   std_logic_vector(11 downto 0) := X"1DF";
  CONSTANT    C_1280P4     :   std_logic_vector(11 downto 0) := X"31D";
  CONSTANT    C_1280P5     :   std_logic_vector(11 downto 0) := X"3C0";
  CONSTANT    C_1280P6     :   std_logic_vector(11 downto 0) := X"45D";

  CONSTANT    C_1920P1     :   std_logic_vector(11 downto 0) := X"0EF";
  CONSTANT    C_1920P2     :   std_logic_vector(11 downto 0) := X"1E0";
  CONSTANT    C_1920P3     :   std_logic_vector(11 downto 0) := X"2CF";
  CONSTANT    C_1920P4     :   std_logic_vector(11 downto 0) := X"4AD";
  CONSTANT    C_1920P5     :   std_logic_vector(11 downto 0) := X"5A0";
  CONSTANT    C_1920P6     :   std_logic_vector(11 downto 0) := X"68D";

  CONSTANT    len_p1       :   std_logic_vector(3 downto 0)  := X"5";
  CONSTANT    len_p2       :   std_logic_vector(3 downto 0)  := X"3";
  CONSTANT    len_p3       :   std_logic_vector(3 downto 0)  := X"5";
  CONSTANT    len_p4       :   std_logic_vector(3 downto 0)  := X"9";
  CONSTANT    len_p5       :   std_logic_vector(3 downto 0)  := X"3";
  CONSTANT    len_p6       :   std_logic_vector(3 downto 0)  := X"9";
  --40 Entries
  
  SIGNAL      h_cnt       :   std_logic_vector(11 downto 0) := (Others => '0');
  SIGNAL      trs0_dly    :   std_logic;
  
  SIGNAL      c_pat       :   std_logic_vector(6 downto 0) := (Others => '0');
  SIGNAL      format_typ  :   std_logic_vector(2 downto 0) := (Others => '0');
  SIGNAL      count_a     :   std_logic_vector(3 downto 0) := (Others => '0');
  SIGNAL      addr_a      :   std_logic_vector(5 downto 0) := (Others => '0');
  SIGNAL      P_720       :   std_logic_vector(6 downto 0);
  SIGNAL      P_1280      :   std_logic_vector(6 downto 0);
  SIGNAL      P_1920      :   std_logic_vector(6 downto 0);
  SIGNAL      p           :   std_logic_vector(6 downto 0);
  SIGNAL      p_dly       :   std_logic_vector(6 downto 0);
  
  
  
  type val_lut is array (40 downto 0) of std_logic_vector (9 downto 0);
    constant y_val :val_lut :=(
      "0001000000",  --040 40
      "0010001101",  --08d 39
      "0101100110",  --166 38
      "1001111000",  --278 37
      "1101010111",  --357 36
      "1110101100",  --3AC 35
      "1101010111",  --357 34
      "1001111000",  --278 33
      "0101100110",  --166 32
      "0010001101",  --08D 31   F
      "0001000000",  --040 30   E
      "0010000000",  --080 29   D
      "1000000000",  --200 28   C
      "1101101100",  --36C 27   B
      "1110101100",  --3AC 26   A
      "1101011111",  --35F 25   9
      "1010000110",  --286 24   8
      "0101110100",  --174 23   7
      "0010010101",  --095 22   6
      "0001000000",  --040 21   5
      "0010010101",  --095 20   4
      "0101110100",  --174 19   3
      "1010000110",  --286 18   2
      "1101011111",  --35F 17   1
      "1110101100",  --3AC 16   0
      "1101011111",  --35F 15   F
      "0101110100",  --174 14   E
      "0001000000",  --040 13   D
      "0101110100",  --174 12   C
      "1101011111",  --35F 11   B
      "1110101100",  --3AC 10   A
      "1101101100",  --36C 9    9
      "1000000000",  --200 8    8
      "0010000000",  --080 7    7
      "0001000000",  --040 6    6
      "0010001101",  --08D 5    5
      "1001111000",  --278 4    4
      "1110101100",  --3AC 3    3
      "1001111000",  --278 2    2
      "0010001101",  --08D 1    1
      "0001000000"   --040 0    0
      
      );
  
BEGIN

  PROCESS (vid_clk) begin
    if rising_edge(vid_clk) then
      if (vid_clk_en = '1') THEN
        trs0_dly <= trs(0);
        -- if (trs0_dly = '1' and trs(0) = '0') then
          --Falling edge trs, reset counter
        if (pat_tim = '1') then --Use pat timing
          h_cnt <= (Others => '0');
        else
          h_cnt <= h_cnt + 1;
        end if;
      end if;
    end if;
  END PROCESS;
  
  PROCESS (vid_clk) begin
    if (rising_edge(vid_clk)) Then
      if (vid_clk_en = '1') THEN
        case format is
        WHEN I576_50 | I486_60 =>
          format_typ <= "001";
        WHEN P720_50 | P720_60 | P720_24 | P720_25 | P720_30 =>
          format_typ <= "010";
        WHEN OTHERS =>
          format_typ <= "100";
        END CASE;
      end if;
    END IF;
  END PROCESS;

  PROCESS (vid_clk) BEGIN
    IF (rising_edge(vid_clk)) then
      if (vid_clk_en = '1') THEN
        IF (h_cnt = C_720P1) THEN P_720(0) <= '1'; ELSE P_720(0) <= '0'; END IF;
        IF (h_cnt = C_720P2) THEN P_720(1) <= '1'; ELSE P_720(1) <= '0'; END IF;
        IF (h_cnt = C_720P3) THEN P_720(2) <= '1'; ELSE P_720(2) <= '0'; END IF;
        IF (h_cnt = C_720P4) THEN P_720(3) <= '1'; ELSE P_720(3) <= '0'; END IF;
        IF (h_cnt = C_720P5) THEN P_720(4) <= '1'; ELSE P_720(4) <= '0'; END IF;
        IF (h_cnt = C_720P6) THEN P_720(5) <= '1'; ELSE P_720(5) <= '0'; END IF;
        
        IF (h_cnt = C_1280P1) THEN P_1280(0) <= '1'; ELSE P_1280(0) <= '0'; END IF;
        IF (h_cnt = C_1280P2) THEN P_1280(1) <= '1'; ELSE P_1280(1) <= '0'; END IF;
        IF (h_cnt = C_1280P3) THEN P_1280(2) <= '1'; ELSE P_1280(2) <= '0'; END IF;
        IF (h_cnt = C_1280P4) THEN P_1280(3) <= '1'; ELSE P_1280(3) <= '0'; END IF;
        IF (h_cnt = C_1280P5) THEN P_1280(4) <= '1'; ELSE P_1280(4) <= '0'; END IF;
        IF (h_cnt = C_1280P6) THEN P_1280(5) <= '1'; ELSE P_1280(5) <= '0'; END IF;

        IF (h_cnt = C_1920P1) THEN P_1920(0) <= '1'; ELSE P_1920(0) <= '0'; END IF;
        IF (h_cnt = C_1920P2) THEN P_1920(1) <= '1'; ELSE P_1920(1) <= '0'; END IF;
        IF (h_cnt = C_1920P3) THEN P_1920(2) <= '1'; ELSE P_1920(2) <= '0'; END IF;
        IF (h_cnt = C_1920P4) THEN P_1920(3) <= '1'; ELSE P_1920(3) <= '0'; END IF;
        IF (h_cnt = C_1920P5) THEN P_1920(4) <= '1'; ELSE P_1920(4) <= '0'; END IF;
        IF (h_cnt = C_1920P6) THEN P_1920(5) <= '1'; ELSE P_1920(5) <= '0'; END IF;
      end if;
    END IF;
  END PROCESS;

  process (vid_clk) begin
    if (rising_edge(vid_clk)) Then
      if (vid_clk_en = '1') THEN
        P_720(6)  <= ( P_720(0) or P_720(1) or P_720(2) or P_720(3) or P_720(4) or P_720(5)) ;
        P_1280(6) <= ( P_1280(0) or P_1280(1) or P_1280(2) or P_1280(3) or P_1280(4) or P_1280(5));
        P_1920(6) <= ( P_1920(0) or P_1920(1) or P_1920(2) or P_1920(3) or P_1920(4) or P_1920(5)) ;
        case format_typ is
          when "001" => p <= P_720;
          WHEN "010" => p <= P_1280;
          WHEN "100" => p <= P_1920;
          when others => p <= P_720;
        end case;
        p_dly <= p;
      end if;
    end if;
  end process;
  
  PROCESS (vid_clk) begin
    if (rising_edge(vid_clk)) then
      if (vid_clk_en = '1') THEN
        -- if (trs0_dly = '1' and trs(0) = '0') then
        if (pat_tim = '1') then
          addr_a <= (Others => '0');
          count_a <= (Others => '0');
       
        elsif (count_a /= "0000") then
          if (addr_a < 40) then
            addr_a <= addr_a + 1;
          end if;
          count_a <= count_a -1;
        elsif (P(6)) = '1' then
          if (addr_a < 40) then
            addr_a <=  addr_a + 1;
          end if;
          case p_dly(5 downto 0) is
            when "000001" => count_a <= len_p1;
            when "000010" => count_a <= len_p2;
            when "000100" => count_a <= len_p3;
            when "001000" => count_a <= len_p4;
            when "010000" => count_a <= len_p5;
            when "100000" => count_a <= len_p6;
            when others   =>
          end case;
            
          
            
        END IF;
      END IF;
    END IF;
  END PROCESS;
  
  process(vid_clk) begin
    if (rising_edge(vid_clk)) then
      if (vid_clk_en = '1') THEN
        pattrn <= ( y_val(conv_integer(addr_a)) & "1000000000" );
      end if;
    end if;
  end process;
  

END ARCHITECTURE;