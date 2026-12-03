// Four-digit Basys 3 7-segment status display, scanned at ~1.5 kHz per digit.
// Scanning is display refresh only; CPU program timing comes from assembly.
// Seven-segment glyphs approximate letters that cannot be shown perfectly.
module SevenSegStatus(input clk,input reset,input [3:0] display_mode,
  output reg [6:0] seg,output reg [3:0] an,output dp);
 reg [15:0] refresh=0;
 reg [4:0] letter;
 reg [19:0] characters;
 assign dp=1'b1; // decimal points off, active low
 // Letter indices: 0 space 1 - 2 C 3 O 4 d 5 E 6 H 7 I
 // 8 n 9 t 10 P 11 L 12 F 13 A 14 U 15 r 16 S 17 2 18 1
 always @(*) begin
  case(display_mode)
   4'd0: characters={5'd1,5'd1,5'd1,5'd1}; // ----
   4'd1: characters={5'd2,5'd3,5'd4,5'd5}; // COdE
   4'd2: characters={5'd6,5'd7,5'd8,5'd9}; // HInt
   4'd3: characters={5'd10,5'd6,5'd1,5'd17}; // PH-2 (H approximated)
   4'd4: characters={5'd3,5'd10,5'd5,5'd8}; // OPEn (O, P, E, n)
   4'd5: characters={5'd11,5'd3,5'd2,5'd0}; // LOC (lockdown)
   4'd6: characters={5'd12,5'd13,5'd7,5'd11}; // FAIL
   default: characters={5'd1,5'd1,5'd1,5'd1};
  endcase
 end
 always @(posedge clk) begin
  if(reset) refresh<=0;
  else refresh<=refresh+1'b1;
 end
 always @(*) begin
  case(refresh[15:14])
   2'd0: begin an=4'b1110; letter=characters[4:0]; end
   2'd1: begin an=4'b1101; letter=characters[9:5]; end
   2'd2: begin an=4'b1011; letter=characters[14:10]; end
   default: begin an=4'b0111; letter=characters[19:15]; end
  endcase
  case(letter)
   5'd0: seg=7'b1111111; // blank
   5'd1: seg=7'b0111111; // -
   5'd2: seg=7'b1000110; // C
   5'd3: seg=7'b1000000; // O (0)
   5'd4: seg=7'b0100001; // d
   5'd5: seg=7'b0000110; // E
   5'd6: seg=7'b0001001; // H
   5'd7: seg=7'b1111001; // I (1)
   5'd8: seg=7'b0101011; // n
   5'd9: seg=7'b0000111; // t
   5'd10: seg=7'b0001100; // P
   5'd11: seg=7'b1000111; // L
   5'd12: seg=7'b0001110; // F
   5'd13: seg=7'b0001000; // A
   5'd14: seg=7'b1000001; // U
   5'd15: seg=7'b0101111; // r
   5'd16: seg=7'b0010010; // S
   5'd17: seg=7'b0100100; // 2
   5'd18: seg=7'b1111001; // 1
   default: seg=7'b1111111;
  endcase
 end
endmodule
