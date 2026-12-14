//---------------------------------------------
//
// Name:  AudioClk.vhd
//
// Date:  02-Oct-01    TB    Preliminary
//
// Description:
//
// This module contains the clock generator divider logic
// to enable the creation of an audio clock which is locked
// to a reference video clock. This logic works in conjunction
// with an external ICS673 clock-PLL device.
//
// The ICS673 PLL compares two signal frequencies: A 48kHz signal
// derived from the video clock, and a 48kHz signal divided down
// from the ICS673 internal oscillator. The ICS673 adjusts the
// internal oscillator frequency until the two input signals match,
// in phase and frequency. In this application, the internal oscillator
// is designed to operate at 98.304MHz, which is 2048 * 48kHz
// (although the actual clock output signals from the device arent
// pre-divided by 4 or 8, to 24.576MHz and 12.288MHz). 
//
// The difficulty with this task is generating a 48kHz signal from
// the video clock. There is no easy divide ratio between 74.25/1.001
// = 74.176MHz and the audio clock at 48kHz. The actual required ratio
// is approximately 1545.33, or to be more exact, 1543 + (30/91).
//
// In order to get an overall divide ratio of 1545.33, we use a
// "91-cycle" sequencer where we divide the input clock by 1546 for
// 30 times out of 91, and divide the clock by 1545 for 61 times out
// of 91. This means we have counted a total of (1546*30)+(1545*61)
// = 140625 clocks in 91 cycles, which is the correct ratio.
//
// The 48kHz clock may simple be taken from the MSB of the 1545 count.
// There is a little jitter in this signal (due to the extra clock count
// once in every 3 cycles), but this is largely smoothed out by the
// ICS673 PLL circuitry.
//
// All the divider cycle and count values are input from CPU-loaded
// registers (see "EncCpu.v"), which allows alternate ratios to be
// programmed as necessary to support other video and audio clock
// frequencies.
//
// This module is instantiated twice in the Frame Synchronizer
// design: Once to generate the audio clock locked to the input
// video, and once to generate the audio clock locked to output video.
// Note that the output audio master clock operates at 512 * 48kHz
// = 24.576MHz, whereas the input audio clock operates at 256 * 48kHz
// = 12.288MHz. The input parameter "DIVIDE" is used to control the
// divide ratio in each instantiation, i.e. DIVIDE is set to 7 for
// the input audio clock (see "AudioDec.v") and 8 for the output
// clock (see "AudioEnc.v").
//
//---------------------------------------------
module AudioClk
(
  input wire rstb,          // Master reset input
  input wire clk,           // Reference video clock at 27.000 / 74.176 / 74.250 / 148.352 / 148.500 MHz
  input wire [2:0] freq,    // Start count value selector
  output reg clk48          // 48kHz output clock derived from video
) ;


  reg [8:0]  numer ;        // Number of cycles of "count1" (e.g. 30)
  reg [8:0]  denom ;        // Total number of cycles in a sequence (e.g. 91)
  reg [11:0] count1 ;       // First cycle count value (e.g. 1545)
  reg [11:0] count2 ;       // First cycle count value (e.g. 1546)
  reg [8:0]  f;
  reg [11:0] c;
  reg [11:0] t;


  // Audio sample clock generator:  
  // Divide video clock appropriately to generate synchronous 48kHz source.
  // 27MHz/562.5 or 74.176MHz/1545.3297 or 74.25MHz/1546.875 or 148.35MHz/3090.659 or 148.50MHz/3093.75
  // Some jitter introduced on 48kHz clock, but good enough for embedded audio tone generator.

  always @( freq )
  begin
    case ( freq )
      3'b000 :                        // 27MHz
      begin
        numer  <=     9'b000000001;   // 1
        denom  <=     9'b000000010;   // 2
        count1 <= 12'b001000110011;   // 563
        count2 <= 12'b001000110010;   // 562
      end
      3'b001 :                        // 74.176MHz
      begin
        numer  <=     9'b000011110;   // 30
        denom  <=     9'b001011011;   // 91
        count1 <= 12'b011000001010;   // 1546
        count2 <= 12'b011000001001;   // 1545
      end
      3'b010 :                        // 74.250MHz
      begin
        numer  <=     9'b000000111;   // 7
        denom  <=     9'b000001000;   // 8
        count1 <= 12'b011000001011;   // 1547
        count2 <= 12'b011000001010;   // 1546
      end
      3'b011 :                        // 148.35MHz
      begin
        numer  <=     9'b000111100;   // 60
        denom  <=     9'b001011011;   // 91
        count1 <= 12'b110000010011;   // 3091
        count2 <= 12'b110000010010;   // 3090
      end
      default :                       // 148.50MHz
      begin
        numer  <=     9'b000000011;   // 3
        denom  <=     9'b000000100;   // 4
        count1 <= 12'b110000010110;   // 3094
        count2 <= 12'b110000010101;   // 3093
      end
    endcase
  end


  // "Ring" counter to calculate terminal count
  always @(posedge clk or negedge rstb)
  begin
    if ( ~rstb )
	 begin
      f <= 9'b000000001 ;
      c <= 12'b000000000001 ;
      t <= 12'b000000000001 ;
    end
    else
    begin
      if ( c == t )
      begin
        if ( f == numer )
        begin
          f <= f + 1 ;
          t <= count2 ;
        end
        else
        begin
          f <= 9'b000000001;
          t <= count1 ;
        end
        c <= 12'b000000000001 ;
		end
      else
        c <= c + 1 ;
    end
  end


  // Output 48kHz clock in pseudo-square-wave
  always @ (posedge clk)
  begin
    clk48 <= |c[11:8];
  end


// Finshed
endmodule
