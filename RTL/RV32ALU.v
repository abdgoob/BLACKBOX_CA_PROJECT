// Original ALU + NEW signed set-less-than operation.
module RV32ALU(input [31:0] a,b,input [3:0] aluControl,
 output reg [31:0] result,output zero);
 always @(*) begin
  case(aluControl)
   4'b0000: result=a+b;
   4'b0001: result=a-b;
   4'b0010: result=a&b;
   4'b0011: result=a|b;
   4'b0100: result=a^b;
   4'b0101: result=a<<b[4:0];
   4'b0110: result=a>>b[4:0];
   4'b0111: result=($signed(a)<$signed(b))?32'd1:32'd0; // NEW SLT/BLT
   default: result=32'b0;
  endcase
 end
 assign zero=(result==32'd0);
endmodule
