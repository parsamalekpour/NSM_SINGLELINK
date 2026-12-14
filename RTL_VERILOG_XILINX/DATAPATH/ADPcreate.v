//-----------------------------------------------------------------------------
// 
// Filename: ADPcreate.v
// 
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
// $Revision: 1.2 $ $Date: 2008/11/14 17:32:17 $
// 
// Description:
// 
//-----------------------------------------------------------------------------


module ADPcreate
(
  input  wire rstN,                  // Master reset input
  input  wire pclk,                  // cpu clock at 64M
  input  wire csN,                   // CPU chip select
  input  wire weN,                   // CPU write enable
  input  wire [8:0] addr,            // CPU address bus
  input  wire [31:0] data,           // CPU data bus
  input  wire vclk,                  // Reference video clock at 74.25MHz
  input  wire vclken,                // Video clock enable
  input  wire rtrig,                 // Read trigger for audio FIFO
  input  wire hdN,                   // 0=HD, 1=SD
  input  wire [31:0] csb,            // Channel status block
  input  wire [7:0] incr1,           // Frequency increment, channel 1
  input  wire [7:0] incr2,           // Frequency increment, channel 2
  input  wire [7:0] incr3,           // Frequency increment, channel 3
  input  wire [7:0] incr4,           // Frequency increment, channel 4
  output reg  [7:0] hdpckt,          // HD data packets formatted for insertion
  output reg  [19:0] sdpckt          // SD data packets formatted for insertion
) ;


  wire cpu_we, cbit, pbit ;
  reg  zero ;
  reg  [4:0]  pkcnt ;
  reg  [7:0]  bcnt, blk ;
  reg  [8:0]  cpu_ad, add, radd ;
  reg  [8:0]  add1, add2, add3, add4 ;
  wire [31:0] tone ;
  reg  [31:0] dtone ;
  wire [7:0] tone1, tone2, tone3, tone4 ;


  // BlockRAM mapping: Port B = Audio out, Port A = CPU in
  ram_dual_generic_w32
  #(
    .INIT_00 (256'H01045F3D0303BFA903031FF0010280180101E028010140240300A01500000000),
    .INIT_01 (256'H000953C90008B63A0108185403077A1F0006DBA001063CDE02059DDE0004FEA6),
    .INIT_02 (256'H000E3156000D9750000CFCC3020C61B7010BC631000B2A36020A8DCD0009F0FC),
    .INIT_03 (256'H0312EBE5011256E40211C12E01112AC8001093BA020FFC07010F63B7000ECAD0),
    .INIT_04 (256'H021777CE0116E941021659D20215C987021538640314A670021413B10113802B),
    .INIT_05 (256'H011BC9DB021B4322031ABB5C011A328E0119A8BE03191DF00218922B03180573),
    .INIT_06 (256'H031FD765031F59CC011EDAFE001E5AFF021DD9D4001D5783021CD411011C4F81),
    .INIT_07 (256'H0323966F0323232C0222AE8E032238990321C153032148BF0120CEE4012053C4),
    .INIT_08 (256'H0326FDBC002695EA00262C9C0325C1D5032555990324E7EC012478D403240853),
    .INIT_09 (256'H012A04E80229A98801294C8D0028EDFA03288DD300282C1C0027C8D90127640D),
    .INIT_0A (256'H012CA47B012C566E012C06AB032BB536022B6212022B0D41022AB6C8002A5EA9),
    .INIT_0B (256'H012ED5FE002E9605032E543F022E10B1032DCB5C012D8442012D3B68032CF0CF),
    .INIT_0C (256'H03309409013062C101302F9B032FFA99022FC3BE032F8B0C022F5084002F142A),
    .INIT_0D (256'H0031DA500131B8320331942A02316E380031465F00311C9F0030F0FA0130C372),
    .INIT_0E (256'H0332A5AF0032931002327E7D003267F903324F830032351C033218C60231FA82),
    .INIT_0F (256'H0332F42F0232F13D0232EC540132E5740232DC9E0232D1D20032C5100032B65A),
    .INIT_10 (256'H0032C5100232D1D20232DC9E0132E5740232EC540232F13D0332F42F0232F52B),
    .INIT_11 (256'H033218C60032351C03324F83003267F902327E7D003293100332A5AF0032B65A),
    .INIT_12 (256'H0030F0FA00311C9F0031465F02316E380331942A0131B8320031DA500231FA82),
    .INIT_13 (256'H022F5084032F8B0C022FC3BE032FFA9901302F9B013062C1033094090130C372),
    .INIT_14 (256'H012D3B68012D8442032DCB5C022E10B1032E543F002E9605012ED5FE002F142A),
    .INIT_15 (256'H022AB6C8022B0D41022B6212032BB536012C06AB012C566E012CA47B032CF0CF),
    .INIT_16 (256'H0027C8D900282C1C03288DD30028EDFA01294C8D0229A988012A04E8002A5EA9),
    .INIT_17 (256'H012478D40324E7EC032555990325C1D500262C9C002695EA0326FDBC0127640D),
    .INIT_18 (256'H0120CEE4032148BF0321C153032238990222AE8E0323232C0323966F03240853),
    .INIT_19 (256'H021CD411001D5783021DD9D4001E5AFF011EDAFE031F59CC031FD765012053C4),
    .INIT_1A (256'H0218922B03191DF00119A8BE011A328E031ABB5C021B4322011BC9DB011C4F81),
    .INIT_1B (256'H021413B10314A670021538640215C987021659D20116E941021777CE03180573),
    .INIT_1C (256'H010F63B7020FFC07001093BA01112AC80211C12E011256E40312EBE50113802B),
    .INIT_1D (256'H020A8DCD000B2A36010BC631020C61B7000CFCC3000D9750000E3156000ECAD0),
    .INIT_1E (256'H02059DDE01063CDE0006DBA003077A1F010818540008B63A000953C90009F0FC),
    .INIT_1F (256'H0300A015010140240101E0280102801803031FF00303BFA901045F3D0004FEA6),
    .INIT_20 (256'H03FBA0C301FC405700FCE01001FD7FE801FE1FD803FEBFDC01FF5FEB00000000),
    .INIT_21 (256'H02F6AC3700F749C603F7E7AC01F885E100F9246001F9C32202FA622200FB015A),
    .INIT_22 (256'H00F1CEAA03F268B002F3033D00F39E4903F439CF00F4D5CA00F5723302F60F04),
    .INIT_23 (256'H01ED141B03EDA91C02EE3ED201EED53800EF6C4600F003F903F09C4903F13530),
    .INIT_24 (256'H02E8883203E916BF02E9A62E00EA367900EAC79C00EB599000EBEC4F03EC7FD5),
    .INIT_25 (256'H03E4362502E4BCDE01E544A401E5CD7201E6574200E6E21000E76DD501E7FA8D),
    .INIT_26 (256'H01E0289B01E0A63401E1250202E1A50100E2262C02E2A87D00E32BEF03E3B07F),
    .INIT_27 (256'H01DC699101DCDCD402DD517201DDC76701DE3EAD01DEB74103DF311C03DFAC3C),
    .INIT_28 (256'H01D9024400D96A1602D9D36401DA3E2B01DAAA6701DB181403DB872C01DBF7AD),
    .INIT_29 (256'H01D5FB1802D6567803D6B37300D7120601D7722D02D7D3E402D8372703D89BF3),
    .INIT_2A (256'H03D35B8501D3A99203D3F95503D44ACA02D49DEE00D4F2BF02D5493802D5A157),
    .INIT_2B (256'H01D12A0202D169FB01D1ABC100D1EF4F01D234A401D27BBE01D2C49801D30F31),
    .INIT_2C (256'H01CF6BF703CF9D3F03CFD06501D0056702D03C4201D074F400D0AF7C00D0EBD6),
    .INIT_2D (256'H03CE25B001CE47CE03CE6BD602CE91C802CEB9A102CEE36100CF0F0601CF3C8E),
    .INIT_2E (256'H01CD5A5103CD6CF000CD818302CD980701CDB07D02CDCAE403CDE73A02CE057E),
    .INIT_2F (256'H01CD0BD100CD0EC300CD13AC03CD1A8C02CD236202CD2E2E03CD3AF000CD49A6),
    .INIT_30 (256'H03CD3AF002CD2E2E02CD236203CD1A8C00CD13AC00CD0EC301CD0BD100CD0AD5),
    .INIT_31 (256'H03CDE73A02CDCAE401CDB07D02CD980700CD818303CD6CF001CD5A5100CD49A6),
    .INIT_32 (256'H00CF0F0602CEE36102CEB9A102CE91C803CE6BD601CE47CE03CE25B002CE057E),
    .INIT_33 (256'H00D0AF7C01D074F402D03C4201D0056703CFD06503CF9D3F01CF6BF701CF3C8E),
    .INIT_34 (256'H01D2C49801D27BBE01D234A400D1EF4F01D1ABC102D169FB01D12A0200D0EBD6),
    .INIT_35 (256'H02D5493800D4F2BF02D49DEE03D44ACA03D3F95501D3A99203D35B8501D30F31),
    .INIT_36 (256'H02D8372702D7D3E401D7722D00D7120603D6B37302D6567801D5FB1802D5A157),
    .INIT_37 (256'H03DB872C01DB181401DAAA6701DA3E2B02D9D36400D96A1601D9024403D89BF3),
    .INIT_38 (256'H03DF311C01DEB74101DE3EAD01DDC76702DD517201DCDCD401DC699101DBF7AD),
    .INIT_39 (256'H00E32BEF02E2A87D00E2262C02E1A50101E1250201E0A63401E0289B03DFAC3C),
    .INIT_3A (256'H00E76DD500E6E21001E6574201E5CD7201E544A402E4BCDE03E4362503E3B07F),
    .INIT_3B (256'H00EBEC4F00EB599000EAC79C00EA367902E9A62E03E916BF02E8883201E7FA8D),
    .INIT_3C (256'H03F09C4900F003F900EF6C4601EED53802EE3ED203EDA91C01ED141B03EC7FD5),
    .INIT_3D (256'H00F5723300F4D5CA03F439CF00F39E4902F3033D03F268B000F1CEAA03F13530),
    .INIT_3E (256'H02FA622201F9C32200F9246001F885E103F7E7AC00F749C602F6AC3702F60F04),
    .INIT_3F (256'H01FF5FEB03FEBFDC01FE1FD801FD7FE800FCE01001FC405703FBA0C300FB015A)
  )
  Waveform
  (
    .CLKB   (vclk),
    .ENB    (vclken),
    .ADDRB  (radd),
    .DOB    (tone),

    .CLKA   (pclk),
    .ENA    (1'b1),
    .WEA    (cpu_we),
    .ADDRA  (addr),
    .DIA    (data)
  ) ;


  // Block RAM CPU write enable
  assign cpu_we = ( ~csN && ~weN ) ? 1'b1 : 1'b0 ;


  // Prolong 'tone' by one clock
  always @ ( posedge vclk )
  begin
    if ( vclken )
      dtone <= tone ;
  end


  // Create Channel Status Block
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      zero <= 0 ;
      bcnt <= 0 ;
      blk  <= 0 ;
    end
    else if ( vclken )
    begin
      if ( rtrig )
      begin
        if ( bcnt[2:0] == 3'B000 )
          case ( bcnt[7:3] )
            5'B00000 : blk <= csb[7:0] ;
            5'B00001 : blk <= csb[15:8] ;
            5'B00010 : blk <= csb[23:16] ;
            5'B10111 : blk <= csb[31:24] ;
            default  : blk <= 8'H00 ;
          endcase
        else
          blk <= { 1'B0, blk[7:1] } ;

        if ( bcnt == 8'HBF )
          bcnt <= 8'H00 ;
        else
          bcnt <= bcnt + 1 ;

        if ( bcnt == 8'H00 )
          zero <= 1 ;
        else
          zero <= 0 ;
      end
    end
  end

  assign cbit = blk[0] ;
  assign pbit = dtone[24] ^ zero ^ cbit ;

  assign tone1 = { tone[3:0], zero, 3'b000 } ;
  assign tone2 = tone[11:4] ;
  assign tone3 = tone[19:12] ;
  assign tone4 = { ( tone[25] ^ cbit ), cbit, 2'b00, tone[23:20] } ;


  // Create audio data packets by reading data from blockRAM and mixing with CSB
  always @ ( negedge rstN or posedge vclk )
  begin
    if ( ~rstN )
    begin
      pkcnt  <= 0 ;
      hdpckt <= 0 ;
      sdpckt <= 0 ;
      add1   <= 0 ;
      add2   <= 0 ;
      add3   <= 0 ;
      add4   <= 0 ;
      add    <= 0 ;
    end
    else if ( vclken )
    begin
      if ( rtrig )
        pkcnt <= 5'B00001 ;
      else if ( pkcnt == 5'B10001 )
        pkcnt <= 5'B00000 ;
      else if ( pkcnt != 5'B00000 )
        pkcnt <= pkcnt + 1 ;

      case ( pkcnt[1:0] )
        2'B10 : hdpckt <= tone1 ;
        2'B11 : hdpckt <= tone2 ;
        2'B00 : hdpckt <= tone3 ;
        2'B01 : hdpckt <= tone4 ;
        default : ;
      endcase

      case ( pkcnt )
        5'B00001 : sdpckt <= { ~tone[18], tone[18:10],                 ~tone[9], tone[9:4], 2'B00, zero       } ;
        5'B00010 : sdpckt <= { ~tone[9], tone[9:4], 2'B01, zero,       ~pbit, pbit, cbit, 2'B00, dtone[23:19] } ;
        5'B00011 : sdpckt <= { pbit, ~pbit, cbit, 2'B00, dtone[23:19], ~dtone[18], dtone[18:10]               } ;
        5'B00100 : sdpckt <= { ~tone[18], tone[18:10],                 ~tone[9], tone[9:4], 2'B10, zero       } ;
        5'B00101 : sdpckt <= { ~tone[9], tone[9:4], 2'B11, zero,       pbit, ~pbit, cbit, 2'B00, dtone[23:19] } ;
        5'B00110 : sdpckt <= { ~pbit, pbit, cbit, 2'B00, dtone[23:19], ~dtone[18], dtone[18:10]               } ;
        default  : ;
      endcase

      // Tone addresses
      if ( ( ~hdN && pkcnt == 5'B00100 ) || ( hdN && rtrig ) )
        radd <= add2 ;
      else if ( ( ~hdN && pkcnt == 5'B01000 ) || ( hdN && pkcnt == 5'B00010 ) )
        radd <= add3 ;
      else if ( ( ~hdN && pkcnt == 5'B01100 ) || ( hdN && pkcnt == 5'B00011 ) )
        radd <= add4 ;
      else if ( ( ~hdN && pkcnt == 5'B10000 ) || ( hdN && pkcnt == 5'B00101 ) )
        radd <= add1 ;

      // Increment tone counts
      if ( incr1 == 8'H00 )
        add1 <= 0 ;
      else if ( ( ~hdN && pkcnt == 5'B10000 ) || ( hdN && pkcnt == 5'B00101 ) )
        add1 <= add1 + { 1'B0, incr1 } ;

      if ( incr2 == 8'H00 )
        add2 <= 0 ;
      else if ( ( ~hdN && pkcnt == 5'B10000 ) || ( hdN && pkcnt == 5'B00101 ) )
        add2 <= add2 + { 1'B0, incr2 } ;

      if ( incr3 == 8'H00 )
        add3 <= 0 ;
      else if ( ( ~hdN && pkcnt == 5'B10000 ) || ( hdN && pkcnt == 5'B00101 ) )
        add3 <= add3 + { 1'B0, incr3 } ;

      if ( incr4 == 8'H00 )
        add4 <= 0 ;
      else if ( ( ~hdN && pkcnt == 5'B10000 ) || ( hdN && pkcnt == 5'B00101 ) )
        add4 <= add4 + { 1'B0, incr4 } ;
    end
  end

endmodule
