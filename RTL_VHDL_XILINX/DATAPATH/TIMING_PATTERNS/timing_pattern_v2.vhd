-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: timing_pattern_v2.vhd,v $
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
-- $Revision: 1.4 $ $Date: 2009/10/09 16:09:20 $
--
-- Description:
-- This module generates the 100% colour bars.
--
-- ------------------------------------------------------------------------------
-- $Id: timing_pattern_v2.vhd,v 1.4 2009/10/09 16:09:20 justin.sibley Exp $
-- $Name: $
-- $Log: timing_pattern_v2.vhd,v $
-- Revision 1.4  2009/10/09 16:09:20  justin.sibley
-- Checkin audio support modifications
--
-- Revision 1.3  2008/11/28 18:32:41  justin.sibley
-- Updated documentation
--
-- Revision 1.2  2008/10/21 17:42:39  justin.sibley
-- *** empty log message ***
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
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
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

--! Run length encoded 100% bars test pattern
entity timing_pattern is
  port (
    vid_clk   :   IN  std_logic;                          --! Video clock
    vid_clk_en:   IN  std_logic;                          --! Video clock enable
    vid_rst   :   IN  std_logic;                          --! Reset

    format    :   IN  std_logic_vector(3 downto 0);       --! Video Format
    pat_tim   :   IN  std_logic;                          --! Begin test pattern generation
    fvh       :   IN  std_logic_vector(2 downto 0);       --! Video timing data
    vid_tim_data: IN  std_logic_Vector(19 downto 0);      --! Unused
    
    
    vid_data  :   OUT std_logic_vector(19 downto 0)       --! Output test pattern data
    
  );
end entity;

--! Architecture of timing_pattern
architecture RTL of timing_pattern is

  SIGNAL rom_len        : std_logic_vector(5 DOWNTO 0) := (Others => '0');
  SIGNAL rom_cb         : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_cr         : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_y          : std_logic_vector(9 DOWNTO 0);

  SIGNAL rom_len_dly    : std_logic_vector(5 DOWNTO 0) := (Others => '0');
  SIGNAL rom_cb_dly     : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_cr_dly     : std_logic_vector(9 DOWNTO 0);
  SIGNAL rom_y_dly      : std_logic_vector(9 DOWNTO 0);
  
  SIGNAL rom_len_zero   : std_logic;

  SIGNAL vid_len        : std_logic_vector(5 DOWNTO 0) := (Others => '0');
  SIGNAL vid_cb         : std_logic_vector(9 DOWNTO 0);
  SIGNAL vid_cr         : std_logic_vector(9 DOWNTO 0);
  SIGNAL vid_y          : std_logic_vector(9 DOWNTO 0);

  SIGNAL len_count      : std_logic_vector(5 DOWNTO 0) := (Others => '0');
  SIGNAL len_count_zero : std_logic;

  SIGNAL read_addr      : std_logic_vector(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_addr_nxt  : std_logic_vector(8 DOWNTO 0) := (Others => '0');
  SIGNAL read_data      : std_logic_vector(31 DOWNTO 0);
  SIGNAL read_flag      : std_logic_vector(3 DOWNTO 0);
  
  SIGNAL unv            : std_logic;

  SIGNAL update         : std_logic;
  SIGNAL update_d1      : std_logic;
  
  SIGNAL h_dly          : STD_LOGIC;
  SIGNAL tim_wait       : STD_LOGIC;       
  
  ATTRIBUTE keep        : STRING;
  ATTRIBUTE keep OF tim_wait : SIGNAL IS "TRUE";
  
  TYPE STATES is (IDLE,OUTPUT,INCR);
  SIGNAL cur_state : states;
  
  
begin

  PROCESS(vid_clk) BEGIN 
    IF RISING_EDGE(vid_clk) THEN    
      IF vid_rst = '1' THEN
        -- read_addr <= (OTHERS => '0');
      ELSIF (vid_clk_en = '1') THEN
        -- IF fvh(0) = '1' THEN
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
  
  rom_len_zero   <= '1' when rom_len   = "000000" else '0';
  len_count_zero <= '1' when len_count = "000000" else '0';
  
  process (vid_clk) begin
      -- if (fvh(0) = '1') then
    if (rising_edge(vid_clk)) then
      if (vid_clk_en = '1') THEN
        if (tim_wait = '1') and (pat_tim = '0') then
          len_count      <= (Others => '0');
          rom_len        <= (Others => '0');
          rom_len_dly    <= (Others => '0');
          update         <= '1';
          
          IF (format = I486_60) or (format = I576_50) then
            read_addr <= "000000000";
          ELSIF (format = P720_50) or (format = P720_60) or (format = P720_24) or (format = P720_25) or (format = P720_30) THEN
            read_addr <= "010000000";
          ELSE
            read_addr <= "100000000";
          END IF;
          
        else
          if ( ( rom_len_zero = '1' and len_count_zero = '1' ) or ( len_count = rom_len_dly and len_count_zero = '0' ) ) then
            read_addr      <= read_addr + 1;
            len_count      <= (Others => '0');
            update         <= '1';
          else
            len_count      <= len_count + 1;
            update         <= '0';
          end if;

          if ( update = '1' ) then
            rom_len_dly <= rom_len;
            rom_len <= read_flag & read_data(31 DOWNTO 30);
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
                  


  
  


  u_ram : ram_generic
    GENERIC MAP(

      -- SD 720 wide
      INIT_00	  => X"0006E7A4E00803ACA00803AC0008036A20000294000801572000008100080040",
      INIT_01	  => X"00027B3BE4A10348E4A103482460034800014B4822E0034F0003976720B0038C",
      INIT_02	  => X"0009429EC40A62A6C40A62A6056002A60009FAA6101002B20006E6D91F700314",
      INIT_03	  => X"0004D236C8935E42C8935E42085002420003A64206D002490005F66104B00286",
      INIT_04	  => X"000B89A2F78CA5AAF78CA5AA358001AA000C3DAA261001B5000935DA0FF00211",
      INIT_05	  => X"00071D39FC05A546FC05A5463BC001460005ED463A50014D000839653830018A",
      INIT_06	  => X"000DE49CDB6F00A4DB6F00A41CC000A4000E98A4277000B0000B88D736D00112",
      INIT_07	  => X"0000000000000000A0080040E0080040000848401E400047000A945F1C100084",
      INIT_08	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_09	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_0A	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_0B	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_0C	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_0D	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_0E	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_0F	  => X"0000000000000000000000000000000000000000000000000000000000000000",
		
      INITP_00	  => X"005F000004F0000004F0000004F0000004F0000004F0000004F0000004F00000",
      INITP_01	  => X"0000000000000000000000000000000000000000000000000000000000000000",


      -- HD 1280 Wide
    INIT_10	 => X"600803AC600803ACA00803AC0008036A20000294000801572000008100080040",
    INIT_11	 => X"E291036D2270036D00014B6D2190037100039781206003970006E7A7600803AC",
    INIT_12	 => X"00093EF20F5002FB00066B191DB0034500025F636291036D6291036D6291036D",
    INIT_13	 => X"000532C7046002DD000882ED44099EF244099EF244099EF2C4099EF2054002F2",
    INIT_14	 => X"0004529646929EB346929EB346929EB3C6929EB3067002B30002E6B3059002B7",
    INIT_15	 => X"797D6539797D6539F97D653937400139000CED3926900155000965B10E90023A",
    INIT_16	 => X"FC0664FA3BE000FA0006ACFE3B00010E0008F90E39D00124000C4934797D6539",
    INIT_17	 => X"000EA07F28C00088000BCCA6372000D20007C0F07C0664FA7C0664FA7C0664FA",
    INIT_18	 => X"000A94541E40006A000DE47A5D7F007F5D7F007F5D7F007FDD7F007F1EB0007F",
    INIT_19	 => X"00000000E00800406008004060080040E00800401FE00040000848401F000044",
    INIT_1A	 => X"0000000000000000000000000000000000000000000000000000000000000000",
    INIT_1B	 => X"0000000000000000000000000000000000000000000000000000000000000000",
    INIT_1C	 => X"0000000000000000000000000000000000000000000000000000000000000000",
    INIT_1D	 => X"0000000000000000000000000000000000000000000000000000000000000000",
    INIT_1E	 => X"0000000000000000000000000000000000000000000000000000000000000000",
    INIT_1F	 => X"0000000000000000000000000000000000000000000000000000000000000000",
                                                                
    INITP_02 => X"0000099990000009999000000999900000099990000009999000000999900000",
    INITP_03 => X"0000000000000000000000000000000000000000000000000999900000099990",



      
      -- HD 1920 Wide
      INIT_20	  => X"A00803ACA00803ACA00803AC0008036A20000294000801572000008100080040",
      INIT_21	  => X"A291036D2270036D00014B6D2190037100039781206003970006E7A7E00803AC",
      INIT_22	  => X"00093EF20F5002FB00066B191DB0034500025F63E291036DA291036DE291036D",
      INIT_23	  => X"000532C7046002DD000882EDC4099EF284099EF2C4099EF284099EF2054002F2",
      INIT_24	  => X"00045296C6929EB386929EB3C6929EB386929EB3067002B30002E6B3059002B7",
      INIT_25	  => X"B97D6539F97D6539B97D653937400139000CED3926900155000965B10E90023A",
      INIT_26	  => X"BC0664FA3BE000FA0006ACFE3B00010E0008F90E39D00124000C4934F97D6539",
      INIT_27	  => X"000EA07F28C00088000BCCA6372000D20007C0F0FC0664FABC0664FAFC0664FA",
      INIT_28	  => X"000A94541E40006A000DE47ADD7F007F9D7F007FDD7F007F9D7F007F1EB0007F",
      INIT_29	  => X"0000000060080040A0080040E0080040A00800401FE00040000848401F000044",
      INIT_2A	  => X"8000000080000000800000000000000000000000000000000000000000000000",
      INIT_2B	  => X"0000000000000000000000000000000000000000000000000000000080000000",
      INIT_2C	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_2D	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_2E	  => X"0000000000000000000000000000000000000000000000000000000000000000",
      INIT_2F	  => X"0000000000000000000000000000000000000000000000000000000000000000",
		
      INITP_04	  => X"00000DEEE000000DEEE000000DEEE000000DEEE000000DEEE000000DEEE00000",
      INITP_05	  => X"000000000000000000000000000000000000000EEEE000000EEEE000000DEEE0"

      
    )
    PORT MAP(
      CLK   => vid_clk,
      SSR   => vid_rst,
      ADDR  => read_addr,
      EN    => vid_clk_en,
      WE    => '0',
      DI    => (Others => '0'),
      DIP   => (Others => '0'),
      DO    => read_data,
      DOP   => read_flag);


  --these registers should be merged with the RAMB36 block
  PROCESS(vid_clk)
  BEGIN
    IF rising_edge(vid_clk) THEN
      if( vid_clk_en = '1') THEN
        if (unv = '1') then
          vid_data <= vid_y & vid_cb;
        else
          vid_data <= vid_y & vid_cr;
        end if;
      end if;
    END IF;
  END PROCESS;
  
  
end architecture;
