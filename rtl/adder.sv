// adder.sv - 32-bit adder (PC + 4 and PC + ImmExt)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.6, p. 461
module adder(input [31:0] a, b,
        output [31:0] y);
    assign y = a + b;
endmodule
