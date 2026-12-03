`timescale 1ns/1ps
// 100 MHz oscillator, SINGLE global clock domain, CPU_ENABLE every 100 ticks:
// exactly 1,000,000 retired instructions per second at a 100 MHz oscillator.
// A synchronous enable is used (no ripple/gated clock); see README clock note.
module Basys3_System #(parameter ROM_FILE="blackbox_hw_words.mem") (
 input clk,input btnU,input btnC,input [15:0] sw,
 output [15:0] led,output [6:0] seg,output [3:0] an,output dp);
 reg [1:0] reset_sync=0;
 reg [6:0] div100=0;
 always @(posedge clk) begin
  reset_sync<={reset_sync[0],btnU};
  if(reset_sync[1]) div100<=0;
  else if(div100==7'd99) div100<=0;
  else div100<=div100+1'b1;
 end
 wire cpu_enable=(div100==7'd99);
 // Two-stage input synchronizer for external DIP switches. All 16 bits are
 // sampled on the stable 100MHz board clock, before processor MMIO reads.
 // Keep switches in position before pressing BTN_C; avoid switching during a read.
 reg [15:0] sw_meta=0, sw_sync=0;
 always @(posedge clk) begin
   sw_meta<=sw;
   sw_sync<=sw_meta;
 end
 wire btn_filtered;
 ButtonDebounce u_button(.clk(clk),.rst(reset_sync[1]),
  .button_in(btnC),.button_out(btn_filtered));
 wire [3:0] display_mode;
 wire [31:0] debug_pc,debug_instr;
 TopLevelProcessor #(.ROM_FILE(ROM_FILE)) u_cpu (
  .clk(clk),.reset(reset_sync[1]),.enable(cpu_enable),
  .physical_sw(sw_sync),.reset_button(btn_filtered),
  .physical_leds(led),.display_mode(display_mode),
  .debug_pc(debug_pc),.debug_instr(debug_instr));
 SevenSegStatus u_display(.clk(clk),.reset(reset_sync[1]),
  .display_mode(display_mode),.seg(seg),.an(an),.dp(dp));
endmodule
