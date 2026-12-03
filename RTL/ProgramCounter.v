`timescale 1ns/1ps
module ProgramCounter(input clk, input reset, input enable,
                      input [31:0] nextPC, output reg [31:0] pc);
    always @(posedge clk) begin
        if(reset) pc <= 32'd0;
        else if(enable) pc <= nextPC;
    end
endmodule
