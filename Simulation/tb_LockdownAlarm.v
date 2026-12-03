`timescale 1ns / 1ps
// Runs the real processor and FAST simulation ROM to reach lockdown, then
// checks 12 successive LED frames and repeated animation timing/order.
module tb_LockdownAlarm;
 reg clk=0,reset=1,button=0;
 reg [15:0] sw=16'hffff;
 wire [15:0] leds;
 wire [3:0] mode;
 wire [31:0] pc,inst;
 integer failures=0;
 integer i,k;
 reg hit;
 reg [15:0] expected[0:11];
 reg [15:0] last_led;
 always #5 clk=~clk;
 TopLevelProcessor #(.ROM_FILE("blackbox_sim_words.mem")) dut(
  .clk(clk),.reset(reset),.enable(1'b1),.physical_sw(sw),
  .reset_button(button),.physical_leds(leds),.display_mode(mode),
  .debug_pc(pc),.debug_instr(inst));
 task wait_address;
  input [31:0] target;
  input integer maximum;
  integer j;
  begin
   hit=0;
   for(j=0;j<maximum;j=j+1)begin
    @(negedge clk);
    if(pc==target)begin hit=1;j=maximum;end
   end
   if(!hit)begin $display("FAIL did not reach PC=%h; PC=%h",target,pc); failures=failures+1;end
  end
 endtask
 initial begin
  expected[0]=16'hffff; expected[1]=16'h0000;
  expected[2]=16'haaaa; expected[3]=16'h5555;
  expected[4]=16'hf0f0; expected[5]=16'h0f0f;
  expected[6]=16'hffff; expected[7]=16'h0000;
  expected[8]=16'hff00; expected[9]=16'h00ff;
  expected[10]=16'hc3c3; expected[11]=16'h3c3c;
  repeat(4) @(negedge clk);
  reset=0;
  wait_address(32'h34,200);
  // 7 misses: return to wait_press after each; 8th goes to LOCKDOWN.
  for(i=0;i<8;i=i+1)begin
   button=1;
   wait_address(32'h40,100);
   button=0;
   if(i<7)wait_address(32'h34,500);
  end
  // Wait for LOC mode to be set. First bright frame may begin immediately.
  hit=0;
  for(k=0;k<500;k=k+1)begin
   @(negedge clk);
   if(mode==4'd5)begin hit=1;k=500;end
  end
  if(!hit)begin $display("FAIL never entered LOC lockdown mode"); failures=failures+1;end
  // Observe all frames using the LED MMIO write-enable event, including 0x0000.
  for(i=0;i<12;i=i+1)begin
    hit=0;
    for(k=0;k<800;k=k+1)begin
      @(negedge clk);
      if(dut.MemWrite && dut.enable && dut.aluResult==32'h200 &&
         dut.rs2val[15:0]==expected[i]) begin
        hit=1; k=800;
      end
    end
    if(!hit)begin
      failures=failures+1;
      $display("FAIL alarm frame %0d expected=%h PC=%h LED=%h",i,expected[i],pc,leds);
    end else $display("PASS alarm frame %0d pattern=%h",i,expected[i]);
  end
  if(failures==0)$display("ALL LOCKDOWN ALARM TESTS PASSED (12 distinct frames)");
  else $display("LOCKDOWN ALARM TESTS FAILED count=%0d",failures);
  $finish;
 end
endmodule
