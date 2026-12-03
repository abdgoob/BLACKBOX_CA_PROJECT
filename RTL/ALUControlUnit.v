// NEW: SLT (R-type funct3=010), BLT (B-type funct3=100).
// BEQ/BNE & SUB use SUB=0001, as corrected with the instructor.
module ALUControlUnit(input [1:0] ALUOp,input [2:0] funct3,
 input [6:0] funct7,opcode,output reg [3:0] ALUControl);
 always @(*) begin
  ALUControl=4'b1111;
  case(ALUOp)
   2'b00: begin
     if(opcode==7'b0010011) begin
       case(funct3)
         3'b000: ALUControl=4'b0000; // ADDI
         3'b111: ALUControl=4'b0010; // ANDI
         3'b110: ALUControl=4'b0011; // ORI
         3'b100: ALUControl=4'b0100; // XORI (already in OEL)
         default: ALUControl=4'b1111;
       endcase
     end else ALUControl=4'b0000;
   end
   2'b01: begin
     case(funct3)
       3'b000,3'b001: ALUControl=4'b0001; // BEQ/BNE: subtraction
       3'b100: ALUControl=4'b0111;        // NEW BLT: signed less-than
       default: ALUControl=4'b1111;
     endcase
   end
   2'b10: case({funct7,funct3})
     {7'b0000000,3'b000}: ALUControl=4'b0000;
     {7'b0100000,3'b000}: ALUControl=4'b0001;
     {7'b0000000,3'b111}: ALUControl=4'b0010;
     {7'b0000000,3'b110}: ALUControl=4'b0011;
     {7'b0000000,3'b100}: ALUControl=4'b0100;
     {7'b0000000,3'b001}: ALUControl=4'b0101;
     {7'b0000000,3'b101}: ALUControl=4'b0110;
     {7'b0000000,3'b010}: ALUControl=4'b0111; // NEW SLT
     default: ALUControl=4'b1111;
   endcase
   default: ALUControl=4'b1111;
  endcase
 end
endmodule
