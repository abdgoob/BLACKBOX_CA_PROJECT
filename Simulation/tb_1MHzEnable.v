`timescale 1ns/1ps
// 100MHz input => exactly 1 CPU enable pulse every 100 board clock cycles.
module tb_1MHzEnable;
 reg clk=0,btnU=0,btnC=0;
 reg [15:0] sw=0;
 wire [15:0] led;
 wire [6:0] seg;
 wire [3:0] an;
 wire dp;
 integer i,pulses=0;
 always #5 clk=~clk;
 Basys3_System #(.ROM_FILE("blackbox_sim_words.mem")) dut(
 .clk(clk),.btnU(btnU),.btnC(btnC),.sw(sw),
 .led(led),.seg(seg),.an(an),.dp(dp));
 initial begin
  // Observe at negative edges so the divider has settled for the next posedge.
  for(i=0;i<1000;i=i+1) begin
   @(negedge clk);
   if(dut.cpu_enable)pulses=pulses+1;
  end
  if(pulses!=10) begin $display("FAIL 1MHz CPU enable: %0d per 1000 clocks",pulses);$stop;end
  else $display("PASS 1MHz effective CPU cycle rate: 10 enables in 1000 x 100MHz clocks");
  $finish;
 end
endmodule
