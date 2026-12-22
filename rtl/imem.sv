// imem.sv - instruction ROM, using programs/riscvtest.hex by default.
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.3, HDL Example 7.14, p. 466
module imem #(parameter MEMFILE = "programs/riscvtest.hex")(input logic [31:0] a,
        output logic [31:0] rd);
    logic [31:0] RAM[0:63];
    initial
        $readmemh(MEMFILE, RAM);
    assign rd = RAM[a[31:2]]; // word aligned
endmodule
