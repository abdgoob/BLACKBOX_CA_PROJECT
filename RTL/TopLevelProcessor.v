`timescale 1ns/1ps
// Single-cycle RV32I teaching processor; one retired instruction per enable pulse.
// Memory-mapped I/O is handled ONLY through DataMemoryIO.
module TopLevelProcessor #(parameter ROM_FILE="blackbox_hw_words.mem") (
 input clk,reset,enable,input [15:0] physical_sw,input reset_button,
 output [15:0] physical_leds,output [3:0] display_mode,
 output [31:0] debug_pc,debug_instr);
 wire [31:0] pc,pc4,brTarget,selectedPC,nextPC,inst,imm;
 wire [31:0] rs1val,rs2val,operandB,aluResult,memValue,writeBack;
 wire [1:0] aluOp;
 wire RegWrite,MemRead,MemWrite,ALUSrc,MemtoReg,Branch,Jump,JumpReg,Lui;
 wire [3:0] aluCtrl; wire zero;
 wire branchTaken=Branch && ((inst[14:12]==3'b000 && zero) ||
                               (inst[14:12]==3'b001 && !zero) ||
                               (inst[14:12]==3'b100 && aluResult[0])); // NEW BLT
 wire [31:0] jalrTarget=(rs1val+imm)&32'hfffffffe;
 ProgramCounter u_pc(.clk(clk),.reset(reset),.enable(enable),.nextPC(nextPC),.pc(pc));
 pcAdder u_pcadd(.pc(pc),.pcPlus4(pc4));
 instructionMemory #(.MEMFILE(ROM_FILE)) u_rom(.instAddress(pc),.instruction(inst));
 immGen u_imm(.instruction(inst),.imm(imm));
 branchAdder u_bradd(.pc(pc),.immHalf(imm),.branchTarget(brTarget));
 mux2 u_pcmux(.in0(pc4),.in1(brTarget),.sel(branchTaken),.out(selectedPC));
 assign nextPC=JumpReg?jalrTarget:(Jump?(pc+imm):selectedPC);
 MainControl u_ctrl(.opcode(inst[6:0]),.RegWrite(RegWrite),.ALUOp(aluOp),
  .MemRead(MemRead),.MemWrite(MemWrite),.ALUSrc(ALUSrc),.MemtoReg(MemtoReg),
  .Branch(Branch),.Jump(Jump),.JumpReg(JumpReg),.Lui(Lui));
 ALUControlUnit u_aluctrl(.ALUOp(aluOp),.funct3(inst[14:12]),
  .funct7(inst[31:25]),.opcode(inst[6:0]),.ALUControl(aluCtrl));
 RegisterFile u_rf(.clk(clk),.reset(reset),.enable(enable),.RegWrite(RegWrite),
  .rs1(inst[19:15]),.rs2(inst[24:20]),.rd(inst[11:7]),
  .writeData(writeBack),.readData1(rs1val),.readData2(rs2val));
 assign operandB=ALUSrc?imm:rs2val;
 RV32ALU u_alu(.a(rs1val),.b(operandB),.aluControl(aluCtrl),
  .result(aluResult),.zero(zero));
 DataMemoryIO u_dmem(.clk(clk),.reset(reset),.enable(enable),
  .address(aluResult),.writeData(rs2val),.MemRead(MemRead),
  .MemWrite(MemWrite),.funct3(inst[14:12]),
  .physical_sw(physical_sw),.reset_button(reset_button),
  .readData(memValue),.physical_leds(physical_leds),.display_mode(display_mode));
 assign writeBack=(Jump||JumpReg)?pc4:(Lui?imm:(MemtoReg?memValue:aluResult));
 assign debug_pc=pc; assign debug_instr=inst;
endmodule
