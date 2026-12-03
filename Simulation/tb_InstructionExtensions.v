`timescale 1ns/1ps
// Independent ROM test: LUI, signed SLT and BLT true/false; expects LEDs 0x1001.
module tb_InstructionExtensions;
 reg clk=0,reset=1;
 wire [15:0] physical_leds;
 wire [3:0] display_mode;
 wire [31:0] pc,inst;
 integer cycle;
 always #5 clk=~clk;
 TopLevelProcessor #(.ROM_FILE("isa_test_words.mem")) dut(
 .clk(clk),.reset(reset),.enable(1'b1),.physical_sw(16'd0),
 .reset_button(1'b0),.physical_leds(physical_leds),.display_mode(display_mode),
 .debug_pc(pc),.debug_instr(inst));
 initial begin
  repeat(3) @(negedge clk);reset=0;
  for(cycle=0;cycle<80;cycle=cycle+1) @(negedge clk);
  if(physical_leds!==16'h1001) begin
   $display("FAIL ISA EXTENSIONS: LED=%h expected 1001",physical_leds);
   $stop;
  end else $display("PASS ISA EXTENSIONS LUI SLT BLT (signed true/false): LED=%h",physical_leds);
  $finish;
 end
endmodule
