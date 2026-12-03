// Memory map, byte-addressed:
// 0x000..0x1ff RAM (512 bytes), 0x200 LED register,
// 0x208 seven-segment mode, 0x300 switches, 0x304 debounced BTN_C.
// All LED/display changes come from RISC-V store instructions (no CPU bypass).
module DataMemoryIO(input clk,reset,enable,input [31:0] address,writeData,
 input MemRead,MemWrite,input [2:0] funct3,
 input [15:0] physical_sw,input reset_button,
 output reg [31:0] readData,output reg [15:0] physical_leds,
 output reg [3:0] display_mode);
 reg [7:0] mem[0:511]; integer k;
 reg [31:0] raw;
 wire ram_hit=(address<32'd512);
 wire [31:0] addr_word={address[31:2],2'b00};
 wire [31:0] raw_ram={mem[addr_word+3],mem[addr_word+2],
                       mem[addr_word+1],mem[addr_word]};
 always @(*) begin
  raw=0; readData=0;
  if(MemRead) begin
   if(ram_hit && addr_word<=32'd508) raw=raw_ram >> (address[1:0]*8);
   else if(address==32'h00000300) raw={16'd0,physical_sw};
   else if(address==32'h00000304) raw={31'd0,reset_button};
   else if(address==32'h00000200) raw={16'd0,physical_leds};
   else if(address==32'h00000208) raw={28'd0,display_mode};
   case(funct3)
    3'b000: readData={{24{raw[7]}},raw[7:0]};
    3'b001: readData={{16{raw[15]}},raw[15:0]};
    3'b010: readData=raw;
    default: readData=0;
   endcase
  end
 end
 always @(posedge clk) begin
  if(reset) begin
   physical_leds<=0; display_mode<=0;
   for(k=0;k<512;k=k+1) mem[k]<=0;
  end else if(enable && MemWrite) begin
   if(address==32'h00000200 && funct3==3'b010)
       physical_leds<=writeData[15:0];
   else if(address==32'h00000208 && funct3==3'b010)
       display_mode<=writeData[3:0];
   else if(ram_hit) begin
    if(funct3==3'b000) mem[address]<=writeData[7:0];
    else if(funct3==3'b001 && address<=510 && address[0]==0) begin
      mem[address]<=writeData[7:0]; mem[address+1]<=writeData[15:8];
    end else if(funct3==3'b010 && address<=508 && address[1:0]==0) begin
      mem[address]<=writeData[7:0]; mem[address+1]<=writeData[15:8];
      mem[address+2]<=writeData[23:16];mem[address+3]<=writeData[31:24];
    end
   end
  end
 end
endmodule
