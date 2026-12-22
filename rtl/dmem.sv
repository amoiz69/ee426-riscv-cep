// dmem.sv - data memory, 64 words, written on the rising edge of clk
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.3, HDL Example 7.15, p. 467
module dmem(input logic clk, we,
        input logic [31:0] a, wd,
        output logic [31:0] rd);
    logic [31:0] RAM[63:0];
`ifdef ICEBREAKER
    // Sample halfway through the CPU cycle so block RAM can supply LW
    // before the register file commits the result at the next rising edge.
    always_ff @(negedge clk)
        rd <= RAM[a[7:2]];
`else
    assign rd = RAM[a[31:2]]; // word aligned
`endif
    always_ff @(posedge clk)
        if (we) RAM[a[31:2]] <= wd;
endmodule
