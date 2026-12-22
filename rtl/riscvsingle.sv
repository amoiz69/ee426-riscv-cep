// riscvsingle.sv - single-cycle RISC-V processor (controller + datapath)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.1, HDL Example 7.1, p. 457
// PCSrc is declared below. The book uses PCSrc without declaring it,
// which works only because Verilog then creates an implicit 1-bit wire.
module riscvsingle(input logic clk, reset,
        output logic [31:0] PC,
        input logic [31:0] Instr,
        output logic MemWrite,
        output logic [31:0] ALUResult, WriteData,
        input logic [31:0] ReadData);
    logic ALUSrc, RegWrite, Jump, Zero;
    logic PCSrc; // added: not declared in the book
    logic [1:0] ResultSrc, ImmSrc;
    logic [3:0] ALUControl;
    controller c(Instr[6:0], Instr[14:12], Instr[30], Zero,
        ResultSrc, MemWrite, PCSrc,
        ALUSrc, RegWrite, Jump,
        ImmSrc, ALUControl);
    datapath dp(clk, reset, ResultSrc, PCSrc,
        ALUSrc, RegWrite,
        ImmSrc, ALUControl,
        Zero, PC, Instr,
        ALUResult, WriteData, ReadData);
endmodule
