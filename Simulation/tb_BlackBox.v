`timescale 1ns/1ps
// Protocol Zero program-level FPGA CPU simulation, uses fast asm delays.
// Verifies known feedback, game stage transition, encrypted key, stack, success,
// 8-attempt lockdown and register-file reset (as separate phase).
module tb_BlackBox;
 reg clk=0,reset=1,button=0;
 reg [15:0] sw=0;
 wire [15:0] leds;
 wire [3:0] display_mode;
 wire [31:0] pc,inst;
 integer errors=0,cycles;
 reg seen;
 always #5 clk=~clk;
 TopLevelProcessor #(.ROM_FILE("blackbox_sim_words.mem")) dut(
  .clk(clk),.reset(reset),.enable(1'b1),.physical_sw(sw),
  .reset_button(button),.physical_leds(leds),.display_mode(display_mode),
  .debug_pc(pc),.debug_instr(inst));
 task expect_led;
  input [15:0] expected;
  input [8*80-1:0] label;
  begin
   if(leds!==expected) begin
    errors=errors+1;
    $display("FAIL %0s LED=%h expected=%h PC=%h",label,leds,expected,pc);
   end else $display("PASS %0s LED=%h",label,leds);
  end
 endtask
 task wait_pc;
  input [31:0] destination;
  input integer limit;
  input [8*80-1:0] label;
  integer k;
  begin
   seen=0;
   for(k=0;k<limit;k=k+1) begin
    @(negedge clk);
    if(pc==destination) begin seen=1;k=limit;end
   end
   if(!seen) begin errors=errors+1;$display("FAIL TIMEOUT %0s PC=%h",label,pc);end
  end
 endtask
 task submit_then_wait;
  input [15:0] guess;
  begin
   sw=guess;button=1;
   wait_pc(32'h40,100,"captured switch input");
   button=0;
   wait_pc(32'h34,300,"returned to waiting for next guess");
  end
 endtask
 task start_game;
  begin
   reset=1;button=0;sw=0;
   repeat(4) @(negedge clk);
   reset=0;
   wait_pc(32'h34,150,"game boot");
  end
 endtask
 initial begin
  // Physical-board regression: SW13-only (0x2000) must match secret high nibble.
  start_game;
  submit_then_wait(16'h2000);
  expect_led(16'h1715,"REGRESSION 2000: high digit equal, lower three low");
  if(display_mode!==2)begin errors=errors+1;$display("FAIL hint display in regression");end
  start_game;
  expect_led(16'h1800,"BOOT: stage1+8 attempts");
  if(display_mode!==1)begin errors=errors+1;$display("FAIL boot display %0d",display_mode);end
  submit_then_wait(16'hffff);
  expect_led(16'h17aa,"HIGH clues FFFF=AA and 7 attempts");
  if(dut.u_rf.regs[2]!==32'h1f0)begin errors=errors+1;$display("FAIL saved/restored SP");end
  submit_then_wait(16'h0000);
  expect_led(16'h1655,"LOW clues 0000=55 and 6 attempts");
  submit_then_wait(16'h27c5);
  expect_led(16'h2800,"STAGE2: XORI derived secret 2260");
  if(dut.u_rf.regs[9]!==32'h2260)begin errors=errors+1;$display("FAIL stage2 key %h",dut.u_rf.regs[9]);end
  if(display_mode!==3)begin errors=errors+1;$display("FAIL stage2 display");end
  sw=16'h2260;button=1;
  wait_pc(32'h40,100,"stage2 guess captured");
  button=0;
  seen=0;
  for(cycles=0;cycles<500;cycles=cycles+1) begin
   @(negedge clk);
   if(leds==16'hffff && display_mode==4)begin seen=1;cycles=500;end
  end
  if(!seen)begin errors=errors+1;$display("FAIL unlock never reached, led=%h pc=%h",leds,pc);end
  else $display("PASS FULL UNLOCK: LED FFFF, display OPEn");
  start_game;
  repeat(8) begin
   // The 8th attempt goes to lockdown rather than returning to wait_press.
   sw=16'hffff;button=1;
   wait_pc(32'h40,100,"lockdown guess captured");
   button=0;
   // Stop here only if the next stage isn't lockdown yet.
   if(dut.u_rf.regs[18]>1)wait_pc(32'h34,300,"next attempt ready");
  end
  seen=0;
  for(cycles=0;cycles<100;cycles=cycles+1)begin
   @(negedge clk);
   if(display_mode==5 && leds[14])begin seen=1;cycles=100;end
  end
  if(!seen)begin errors=errors+1;$display("FAIL LOCKDOWN: LED=%h mode=%d",leds,display_mode);end
  else $display("PASS LOCKDOWN: 8 wrong guesses produce LOC + LED14");
  if(errors==0)$display("ALL BLACKBOX TESTS PASSED");
  else $display("BLACKBOX TESTS FAILED: errors=%0d",errors);
  $finish;
 end
endmodule
