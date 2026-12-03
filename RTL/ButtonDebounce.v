// 10 ms stable-key filter at 100 MHz. This filters an input;
// it is NOT used to slow program execution or animate outputs.
module ButtonDebounce(input clk, input rst, input button_in,
 output reg button_out);
 reg sync0=0, sync1=0;
 reg [19:0] stable_count=0;
 initial button_out=0;
 always @(posedge clk) begin
   sync0<=button_in;
   sync1<=sync0;
   if(rst) begin
     stable_count<=0;
     button_out<=0;
   end else if(sync1==button_out) stable_count<=0;
   else if(stable_count==20'd999999) begin
     button_out<=sync1;
     stable_count<=0;
   end else stable_count<=stable_count+1'b1;
 end
endmodule
