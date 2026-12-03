// OPTIONAL DESIGN TOP: hardware proof that LUI, SLT and BLT all work.
// PASS -> LED12 + LED0 = 0x1001. FAIL -> LED14 = 0x4000.
module ISATest_Top(input clk,btnU,btnC,input [15:0] sw,
 output [15:0] led,output [6:0] seg,output [3:0] an,output dp);
 Basys3_System #(.ROM_FILE("isa_test_words.mem")) board(
  .clk(clk),.btnU(btnU),.btnC(btnC),.sw(sw),
  .led(led),.seg(seg),.an(an),.dp(dp));
endmodule
