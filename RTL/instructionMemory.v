`timescale 1ns/1ps
// Byte-addressed PC; one 32-bit instruction per line of *_words.mem.
// Word-oriented ROM: easier to inspect in the Vivado Memory viewer.
module instructionMemory #(parameter MEMFILE="blackbox_hw_words.mem") (
 input [31:0] instAddress,output reg [31:0] instruction);
 reg [31:0] memory[0:1023];
 integer i;
 initial begin
   for(i=0;i<1024;i=i+1) memory[i]=32'h00000013; // NOP
   $readmemh(MEMFILE,memory);
 end
 always @(*) begin
   if(instAddress[1:0]==2'b00 && instAddress<=32'd4092)
      instruction=memory[instAddress[11:2]];
   else instruction=32'h00000013;
 end
endmodule
