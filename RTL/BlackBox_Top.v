// SET AS DESIGN TOP for Course Project Task 2b.
module BlackBox_Top(input clk,btnU,btnC,input [15:0] sw,
 output [15:0] led,output [6:0] seg,output [3:0] an,output dp);
 Basys3_System #(.ROM_FILE("blackbox_hw_words.mem")) board(
  .clk(clk),.btnU(btnU),.btnC(btnC),.sw(sw),
  .led(led),.seg(seg),.an(an),.dp(dp));
endmodule
