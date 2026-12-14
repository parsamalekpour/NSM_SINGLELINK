//-----------------------------------------------------------------------------
//
// Filename: $RCSfile: i2s_input.vhd,v $
// Project: National Semiconductor Corp. SDI Development Platform
//
// Copyright (c) 2007 Image Processing Techniques Ltd. www.imageproc.com.
//
// This file is owned and controlled by Image Processing Techniques Ltd. and
// must be used solely for design, simulation, implementation and creation of
// design files used in conjunction with National Semiconductor Corp. devices
// or technologies. Use in other designs is expressly prohibited and immediately
// terminates the license to use this file.
//
// This file is provided without any express or implied warranties, including,
// but not limited to, the implied warranties of merchantability and fitness
// for a particular purpose. It is not intended for use in life support
// appliances, devices, or systems. Use in such applications is expressly
// prohibited.
//
// Image Processing Techniques Ltd. and National Semiconductor Corp. make no
// guarantee or representation regarding the use of, or the results of the use
// of, the software and documentation in terms of correctness, accuracy,
// reliability, currentness, or otherwise; Reliance upon the results, software,
// or documentation is solely at the users own risk.
//
// $Revision: 1.1 $ $Date: 2008/11/03 15:02:45 $
//
// Description:
// Receive audio data over I2S and create audio packets.
//
// ------------------------------------------------------------------------------
// $Id: i2s_input.vhd,v 1.1 2008/11/03 15:02:45 justin.sibley Exp $
// $Name: $
// $Log: i2s_input.vhd,v $
// Revision 1.1  2008/11/03 15:02:45  justin.sibley
// Checkin of Verliog Code
//
// Revision 1.1  2008/08/15 14:41:16  justin.sibley
// Initial Checkin post divide
//
// Revision 1.3  2008/07/30 19:56:43  justin.sibley
// - Fix File Headers
// - Add software modes
// - Add Release notes
//
//-------------------------------------------------------------------------------
module i2s_input
(
  input wire rstN,              // Master reset input
  input wire sck,               // I2S bit clock input (at 50x audio sample rate)
  input wire ws,                // I2S word select input
  input wire sdi,               // I2S serial audio data input
  input wire vclk,              // Reference video clock
  input wire vclken,            // Video clock enable
  input wire rtrig,             // Read trigger for audio FIFO
  input wire hdN,               // 0=HD, 1=SD
  input wire [31:0] csb,        // Channel status block
  output reg [7:0] hdpckt,      // HD data packets formatted for insertion
  output reg [19:0] sdpckt      // SD data packets formatted for insertion
);

  `include "..\ipt_include.v"

  reg zero;
  wire cbit;
  wire pbit;
  wire xbit;
  wire p20;
  wire p24;
  reg rlsb;
  reg wsdel;
  reg wlsb;
  reg wena;
  reg [1:0] apar;
  reg [4:0] pkcnt;
  reg [5:0] bcnt;
  reg [7:0] csbcnt;
  reg [7:0] blk;
  reg [7:0] read_addr;
  reg [7:0] write_addr;
  wire [8:0] wadd;
  wire [8:0] radd;
  reg [23:0] sreg;
  wire [31:0] wdat;
  wire [31:0] rdat;
  reg [31:0] rdel;
  reg [23:0] w_aud;

  // Bit counter
  always @( negedge rstN or posedge sck )
  begin
    if ( ~rstN )
    begin
      wsdel <= 1'b0 ;
      bcnt <= 6'b000000 ;
    end
    else
    begin
      wsdel <= ws ;
      if ( wsdel && ~ws )
        bcnt <= 6'b000000 ;
      else
        bcnt <= bcnt + 1 ;
    end
  end


  // Write address enable & LSB
  always @( posedge sck )
  begin  
    if ( bcnt == 6'b010111 )
    begin
      wlsb <= 1'b0 ;
      wena <= 1'b1 ;
    end
    else if ( bcnt == 6'b110111 )
    begin
      wlsb <= 1'b1 ;
      wena <= 1'b1 ;
    end
    else
    begin
      wlsb <= 1'b0 ;
      wena <= 1'b0 ;
    end
  end


  // Main address counter
  always @( negedge rstN or posedge sck )
  begin
    if ( ~rstN )
      write_addr <= 8'h00 ;
    else if ( bcnt == 6'b110110 )
      write_addr <= write_addr + 1 ;
  end

  assign wadd = { write_addr, wlsb } ;


  // Parity bit calculations
  assign p20 = ^sreg[22:0] ;
  assign p24 = p20 ^ sdi ;


  // Input data shift register
  always @( posedge sck )
  begin
    sreg <= { sreg[22:0], sdi} ;
    apar <= { p24, p20 } ;
  end

  assign wdat = { 6'b000000, apar, sreg[23:0] } ;

  always @( wena, wdat )
  begin
    if ( wena )
      w_aud <= wdat[23:0];
  end


  // BlockRAM mapping: Port A = audio out, Port B = i2s audio in
  ram_dual_generic_w32 i2s_input_fifo_ram 
  (
    .CLKA  (sck),
    .ADDRA (wadd),
    .ENA   (1'b1),
    .WEA   (wena),
    .DIA   (wdat),

    .CLKB  (vclk),
    .ADDRB (radd),
    .ENB   (vclken),
    .DOB   (rdat)
  );


  // Prolong 'rdat' by one clock
  always @(posedge vclk)
  begin
    if ( vclken )
      rdel <= rdat ;
  end


  // Create Channel Status Block
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      zero <= 1'b0 ;
      csbcnt <= {8{1'b0}} ;
      blk <= {8{1'b0}} ;
    end
    else if ( vclken )
    begin
      if ( rtrig )
		begin
        if ( csbcnt[2:0] == 3'b000 )
        begin
          case (csbcnt[7:3])
            5'b00000 : blk <= csb[7:0] ;
            5'b00001 : blk <= csb[15:8] ;
            5'b00010 : blk <= csb[23:16] ;
            5'b10111 : blk <= csb[31:24] ;
            default  : blk <= 8'h00 ;
          endcase
        end
        else
          blk <= { 1'b0 , blk[7:1] } ;

        if ( csbcnt == 8'hBF )
          csbcnt <= 8'h00;
        else
          csbcnt <= csbcnt + 1'b1 ;

        if ( csbcnt == 8'h00 )
          zero <= 1'b1 ;
        else
          zero <= 1'b0 ;
 
      end
    end
  end

  assign cbit = blk[0] ;
  assign xbit = zero ^ cbit ;
  assign pbit = rdel[24] ^ xbit ;


  // Create audio data packets by reading data from block RAM and mixing with CSB
  always @(posedge vclk or negedge rstN)
  begin
    if ( ~rstN )
    begin
      pkcnt <= {5{1'b0}} ;
      hdpckt <= {8{1'b0}} ;
      sdpckt <= {20{1'b0}} ;
      read_addr <= {8{1'b0}} ;
      rlsb <= 1'b0 ;
    end
    else if ( vclken )
    begin
      if ( rtrig )
        pkcnt <= 5'b00001 ;
      else if ( pkcnt == 5'b10001 )
        pkcnt <= 5'b00000 ;
      else if ( pkcnt != 5'b00000 )
        pkcnt <= pkcnt + 1'b1 ;

      case (pkcnt)
        5'b00010 : hdpckt <= {rdat[3:0] , zero , 3'b000 };
        5'b00011 : hdpckt <= rdat[11:4] ;
        5'b00100 : hdpckt <= rdat[19:12] ;
        5'b00101 : hdpckt <= {( rdat[25] ^ cbit ) , cbit , 2'b00 , rdat[23:20] };
        5'b00110 : hdpckt <= {rdat[3:0] , 4'b0000 };
        5'b00111 : hdpckt <= rdat[11:4] ;
        5'b01000 : hdpckt <= rdat[19:12] ;
        5'b01001 : hdpckt <= {( rdat[25] ^ cbit ) , cbit , 2'b00 , rdat[23:20] };
        5'b01010 : hdpckt <= {4'b0000 , zero , 3'b000 };
        5'b01011 : hdpckt <= 8'b00000000 ;
        5'b01100 : hdpckt <= 8'b00000000 ;
        5'b01101 : hdpckt <= {1'b0 , cbit , 6'b000000 };
        5'b01110 : hdpckt <= 8'b00000000 ;
        5'b01111 : hdpckt <= 8'b00000000 ;
        5'b10000 : hdpckt <= 8'b00000000 ;
        5'b10001 : hdpckt <= {1'b0 , cbit , 6'b000000 };
        default  : ;
      endcase

      case (pkcnt)
        5'b00001 : sdpckt <= {{ ~ rdat[18] , rdat[18:10]                  } , { ~ rdat[9] , rdat[9:4] , 2'b00 , zero       } };
        5'b00010 : sdpckt <= {{ ~ rdat[9] , rdat[9:4] , 2'b01 , zero       } , { ~ pbit , pbit , cbit , 2'b00 , rdel[23:19] } };
        5'b00011 : sdpckt <= {{ pbit , ~ pbit , cbit , 2'b00 , rdel[23:19] } , { ~ rdel[18] , rdel[18:10]                  } };
        5'b00100 : sdpckt <= {( 10'b1000000000                       ) , { 9'b100000010 , zero                 } };
        5'b00101 : sdpckt <= {{ 9'b100000011 , zero                 } , { xbit , ~ xbit , cbit , 7'b0000000 } };
        5'b00110 : sdpckt <= {{ ~ xbit , xbit , cbit , 7'b0000000 } , ( 10'b1000000000                       ) };
        default  : ;
      endcase

      // Block RAM read address
      if ( ( ~hdN && pkcnt == 5'b01000 ) || ( hdN && rtrig ) )
      begin
        read_addr <= read_addr + 1'b1 ;
        rlsb <= 1'b0 ;
      end
      else if ( ( ~hdN && pkcnt == 5'b00100 ) || ( hdN && pkcnt == 5'b00010 ) )
        rlsb <= 1'b1 ;

    end
  end

  assign radd = { read_addr, rlsb } ;


// Finished
endmodule
