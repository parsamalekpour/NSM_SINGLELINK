-------------------------------------------------------------------------------
--
-- Filename: $RCSfile: i2s_transmit.vhd,v $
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
-- $Revision: 1.1 $ $Date: 2008/08/15 14:41:18 $
--
-- Description:
-- Output data over I2S.  This module is designed to read directly from a FIFO
-- When the INCR signal is set the next sample should be presented on the D
-- input.
--
-- ------------------------------------------------------------------------------
-- $Id: i2s_transmit.vhd,v 1.1 2008/08/15 14:41:18 justin.sibley Exp $
-- $Name: $
-- $Log: i2s_transmit.vhd,v $
-- Revision 1.1  2008/08/15 14:41:18  justin.sibley
-- Initial Checkin post divide
--
-- Revision 1.3  2008/07/30 19:56:44  justin.sibley
-- - Fix File Headers
-- - Add software modes
-- - Add Release notes
--
---------------------------------------------------------------------------------


LIBRARY ieee ;
USE ieee.std_logic_1164.ALL ;
USE ieee.std_logic_unsigned.ALL ;

ENTITY i2s_transmit IS
  PORT (
    SCK   :   IN    STD_LOGIC;
    SDA   :   OUT    STD_LOGIC;
    WS    :   IN    STD_LOGIC;
    EN    :   IN   STD_LOGIC;
    TEST  :   IN   STD_LOGIC;
    D     :   IN   STD_LOGIC_VECTOR(23 DOWNTO 0);
    INCR  :   OUT  STD_LOGIC
    
  );
END ENTITY;

ARCHITECTURE RTL OF i2s_transmit IS
  
  SIGNAL  WSD   :   STD_LOGIC;
  SIGNAL  WSD2  :   STD_LOGIC; 
  SIGNAL  WSP   :   STD_LOGIC;

  SIGNAL  SR    :   STD_LOGIC_VECTOR(23 DOWNTO 0);

BEGIN

  PROCESS (SCK) BEGIN
    IF (rising_edge(SCK)) THEN
      WSD <= WS;
      WSD2 <= WSD;
    END IF;
  END PROCESS;
  
  WSP <= WS xor WSD;

  PROCESS (SCK) BEGIN
    IF (rising_edge(SCK)) THEN
      IF (wsp = '1') THEN
        IF (TEST = '0') THEN
          SR <= D;
        ELSIF (TEST = '1') THEN
          IF (WS = '1') THEN  
            SR <= X"905501";
          ELSE
            SR <= X"80C301";
          END IF;
        END IF;    
        incr <= '1';
      ELSE
        incr <= '0';
        SR <= SR(22 downto 0) & '0';
      END IF;
    END IF;
  END PROCESS;
  
  SDA <= SR(23) and EN;

END ARCHITECTURE;