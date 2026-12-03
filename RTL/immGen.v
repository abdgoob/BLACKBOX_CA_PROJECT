// RV32I immediates. B type is represented in halfword units to match branchAdder.
// NEW: LUI U-type immediate support.
module immGen(input [31:0] instruction,output reg [31:0] imm);
 wire [6:0] opcode=instruction[6:0];
 always @(*) begin
  case(opcode)
   7'b0010011,7'b0000011,7'b1100111:
      imm={{20{instruction[31]}},instruction[31:20]}; // I
   7'b0100011:
      imm={{20{instruction[31]}},instruction[31:25],instruction[11:7]}; // S
   7'b1100011:
      imm={{20{instruction[31]}},instruction[31],instruction[7],instruction[30:25],instruction[11:8]}; // B /2
   7'b1101111:
      imm={{11{instruction[31]}},instruction[31],instruction[19:12],instruction[20],instruction[30:21],1'b0}; // J
   7'b0110111:
      imm={instruction[31:12],12'b0}; // NEW U: LUI
   default: imm=32'd0;
  endcase
 end
endmodule
