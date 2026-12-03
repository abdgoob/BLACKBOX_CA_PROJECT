// PROTOCOL ZERO - decode of RV32I base and new LUI extension.
module MainControl(
 input [6:0] opcode,
 output reg RegWrite,output reg [1:0] ALUOp,
 output reg MemRead,MemWrite,ALUSrc,MemtoReg,Branch,Jump,JumpReg,Lui
);
 always @(*) begin
   RegWrite=0; ALUOp=2'b00; MemRead=0; MemWrite=0;
   ALUSrc=0; MemtoReg=0; Branch=0; Jump=0; JumpReg=0; Lui=0;
   case(opcode)
     7'b0110011: begin RegWrite=1; ALUOp=2'b10; end // R: now includes SLT
     7'b0010011: begin RegWrite=1; ALUSrc=1; end  // ADDI,ANDI,ORI,XORI
     7'b0000011: begin RegWrite=1; ALUSrc=1; MemRead=1; MemtoReg=1; end
     7'b0100011: begin ALUSrc=1; MemWrite=1; end
     7'b1100011: begin Branch=1; ALUOp=2'b01; end // BEQ/BNE/BLT
     7'b1101111: begin RegWrite=1; Jump=1; end
     7'b1100111: begin RegWrite=1; JumpReg=1; ALUSrc=1; end
     7'b0110111: begin RegWrite=1; Lui=1; end // NEW LUI
     default: begin end
   endcase
 end
endmodule
