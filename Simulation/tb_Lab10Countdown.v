`timescale 1ns/1ps
// Project Task 1: verify original Lab 10 program produces 3,2,1,0 in this order.
module tb_Lab10Countdown;
 reg clk=0,reset=1;
 reg [15:0] sw=0;
 wire [15:0] leds;
 wire [3:0] display_mode;
 wire [31:0] pc,inst;
 integer cycle,phase;
 always #5 clk=~clk;
 TopLevelProcessor #(.ROM_FILE("lab10_sim_words.mem")) dut(
  .clk(clk),.reset(reset),.enable(1'b1),.physical_sw(sw),
  .reset_button(1'b0),.physical_leds(leds),.display_mode(display_mode),
  .debug_pc(pc),.debug_instr(inst));
 initial begin
  repeat(3) @(negedge clk);reset=0;
  repeat(30) @(negedge clk);
  sw=16'd3; phase=0;
  for(cycle=0;cycle<1600;cycle=cycle+1) begin
   @(negedge clk);
   case(phase)
    0: if(leds===16'd3) begin phase=1;$display("Lab10 LED=3 at pc=%h",pc); end
    1: if(leds===16'd2) begin phase=2;$display("Lab10 LED=2 at pc=%h",pc); end
    2: if(leds===16'd1) begin phase=3;$display("Lab10 LED=1 at pc=%h",pc); end
    3: if(leds===16'd0) begin phase=4;$display("Lab10 LED=0 at pc=%h",pc); end
   endcase
  end
  if(phase!=4) begin $display("FAIL LAB10: saw progress phase=%0d",phase);$stop;end
  else $display("PASS PROJECT TASK 1: Lab10 countdown 3 -> 2 -> 1 -> 0");
  $finish;
 end
endmodule
