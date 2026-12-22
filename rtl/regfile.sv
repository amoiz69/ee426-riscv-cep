// regfile.sv - 32 x 32-bit register file, two read ports and one write port
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 5.5.6, HDL Example 5.8, p. 274
// One change: the book prints the address ports as [5:0]; a RISC-V register
// number has 5 bits, so they are [4:0] here (32 registers, x0 to x31).
module regfile(input logic clk,
        input logic we3,
        input logic [4:0] a1, a2, a3,
        input logic [31:0] wd3,
        output logic [31:0] rd1, rd2);
    logic [31:0] rf[31:0];
    // three ported register file
    // read two ports combinationally (A1/RD1, A2/RD2)
    // write third port on rising edge of clock (A3/WD3/WE3)
    // register 0 hardwired to 0
    always_ff @(posedge clk)
        if (we3) rf[a3] <= wd3;
    assign rd1 = (a1 != 0) ? rf[a1] : 0;
    assign rd2 = (a2 != 0) ? rf[a2] : 0;
endmodule
