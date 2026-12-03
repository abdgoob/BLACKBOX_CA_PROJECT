// immHalf is the signed, already-decoded B-type displacement in 2-byte units.
module branchAdder(input [31:0] pc, input [31:0] immHalf,
                   output [31:0] branchTarget);
    assign branchTarget=pc+(immHalf << 1);
endmodule
