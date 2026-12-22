// top.sv - processor + instruction memory + data memory (Figure 7.63 of the book)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.3, HDL Example 7.13, p. 466
module top #(parameter MEMFILE = "programs/riscvtest.hex")(input logic clk, reset,
        output logic [31:0] WriteData, DataAdr,
        output logic MemWrite);
    logic [31:0] PC, Instr, ReadData;
    // instantiate processor and memories
    riscvsingle rvsingle(clk, reset, PC, Instr, MemWrite,
        DataAdr, WriteData, ReadData);
    imem #(MEMFILE) imem(PC, Instr);
    dmem dmem(clk, MemWrite, DataAdr, WriteData, ReadData);
endmodule
