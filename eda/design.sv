// Generated from rtl/ and programs/shifts.hex by tools/playground.py.

// adder.sv - 32-bit adder (PC + 4 and PC + ImmExt)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.6, p. 461
module adder(input [31:0] a, b,
        output [31:0] y);
    assign y = a + b;
endmodule

// alu.sv - ALU of the single-cycle RISC-V processor (our own code)
// The book does not print the ALU: its HDL is left to Exercises 5.11 to 5.14
// (Harris & Harris, RISC-V Edition, Section 7.6.2, p. 461). The port order
// (SrcA, SrcB, ALUControl, ALUResult, Zero) matches the instance "alu alu(...)" in
// datapath.sv (HDL Example 7.5, p. 460).
// ALUControl encodings
// 0000 add (SrcA + SrcB)
// 0001 sub (SrcA - SrcB)
// 0010 and
// 0011 or
// 0100 xor (Task 1)
// 0101 slt (1 if SrcA < SrcB as signed numbers, else 0)
// 0110 sll, slli
// 0111 srl, srli
// 1000 sra, srai
module alu(input logic [31:0] SrcA, SrcB,
        input logic [3:0] ALUControl,
        output logic [31:0] ALUResult,
        output logic Zero);
    logic [31:0] CondInvB, Sum;
    logic Overflow, Less;
    // Both rs2 and an I-type shift immediate carry the count in bits 4:0.
    logic [4:0] shamt;
    assign shamt = SrcB[4:0];
    // subtraction = SrcA + (~SrcB) + 1, so one adder does both add and sub
    assign CondInvB = ALUControl[0] ? ~SrcB : SrcB;
    assign Sum = SrcA + CondInvB + {31'b0, ALUControl[0]};
    // Only SLT consumes the subtraction overflow flag.
    assign Overflow = (SrcA[31] ^ SrcB[31]) & (SrcA[31] ^ Sum[31]);
    // slt: SrcA < SrcB when SrcA - SrcB is negative (sign bit corrected for overflow)
    assign Less = Sum[31] ^ Overflow;
    always_comb begin
        case (ALUControl)
            4'b0000: ALUResult = Sum; // add
            4'b0001: ALUResult = Sum; // sub
            4'b0010: ALUResult = SrcA & SrcB; // and
            4'b0011: ALUResult = SrcA | SrcB; // or
            4'b0100: ALUResult = SrcA ^ SrcB; // xor, xori (Task 1)
            4'b0101: ALUResult = {31'b0, Less}; // slt
            4'b0110: ALUResult = SrcA << shamt;
            4'b0111: ALUResult = SrcA >> shamt;
            4'b1000: ALUResult = $signed(SrcA) >>> shamt;
            default: ALUResult = 32'b0; // not used
        endcase
    end
    assign Zero = (ALUResult == 32'b0);
endmodule

// aludec.sv - ALU Decoder: ALUControl from ALUOp, funct3, funct7[5] and op[5]
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.1, HDL Example 7.4, pp. 459-460
module aludec(input logic opb5,
        input logic [2:0] funct3,
        input logic funct7b5,
        input logic [1:0] ALUOp,
        output logic [3:0] ALUControl);
    logic RtypeSub;
    assign RtypeSub = funct7b5 & opb5; // TRUE for R-type subtract
    always_comb begin
        case(ALUOp)
            2'b00: ALUControl = 4'b0000; // addition
            2'b01: ALUControl = 4'b0001; // subtraction
            default: case(funct3) // R-type or I-type ALU
                3'b000: ALUControl = RtypeSub ? 4'b0001 : 4'b0000; // sub or add/addi
                3'b001: ALUControl = 4'b0110; // sll, slli
                3'b101: ALUControl = funct7b5 ? 4'b1000 : 4'b0111; // sra(i) or srl(i)
                3'b010: ALUControl = 4'b0101; // slt, slti
                3'b100: ALUControl = 4'b0100; // xor, xori (Task 1)
                3'b110: ALUControl = 4'b0011; // or, ori
                3'b111: ALUControl = 4'b0010; // and, andi
                default: ALUControl = 4'bxxxx; // outside the supported subset
            endcase
        endcase
    end
endmodule

// controller.sv - control unit = Main Decoder + ALU Decoder + PCSrc logic
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.1, HDL Example 7.2, p. 458
module controller(input logic [6:0] op,
        input logic [2:0] funct3,
        input logic funct7b5,
        input logic Zero,
        output logic [1:0] ResultSrc,
        output logic MemWrite,
        output logic PCSrc, ALUSrc,
        output logic RegWrite, Jump,
        output logic [1:0] ImmSrc,
        output logic [3:0] ALUControl);
    logic [1:0] ALUOp;
    logic Branch, BranchTaken;
    maindec md(op, ResultSrc, MemWrite, Branch,
        ALUSrc, RegWrite, Jump, ImmSrc, ALUOp);
    aludec ad(op[5], funct3, funct7b5, ALUOp, ALUControl);
    // The ALU subtracts for either branch. The branch's funct3 chooses the test.
    always_comb begin
        case (funct3)
            3'b000: BranchTaken = Zero;  // beq
            3'b001: BranchTaken = ~Zero; // bne (Task 2)
            default: BranchTaken = 1'b0;
        endcase
    end
    assign PCSrc = Jump | (Branch & BranchTaken);
endmodule

// datapath.sv - single-cycle datapath (Figure 7.15 of the book)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.1, HDL Example 7.5, p. 460
module datapath(input logic clk, reset,
        input logic [1:0] ResultSrc,
        input logic PCSrc, ALUSrc,
        input logic RegWrite,
        input logic [1:0] ImmSrc,
        input logic [3:0] ALUControl,
        output logic Zero,
        output logic [31:0] PC,
        input logic [31:0] Instr,
        output logic [31:0] ALUResult, WriteData,
        input logic [31:0] ReadData);
    logic [31:0] PCNext, PCPlus4, PCTarget;
    logic [31:0] ImmExt;
    logic [31:0] SrcA, SrcB;
    logic [31:0] Result;
    // next PC logic
    flopr #(32) pcreg(clk, reset, PCNext, PC);
    adder pcadd4(PC, 32'd4, PCPlus4);
    adder pcaddbranch(PC, ImmExt, PCTarget);
    mux2 #(32) pcmux(PCPlus4, PCTarget, PCSrc, PCNext);
    // register file logic
    regfile rf(clk, RegWrite, Instr[19:15], Instr[24:20],
        Instr[11:7], Result, SrcA, WriteData);
    extend ext(Instr[31:7], ImmSrc, ImmExt);
    // ALU logic
    mux2 #(32) srcbmux(WriteData, ImmExt, ALUSrc, SrcB);
    alu alu(SrcA, SrcB, ALUControl, ALUResult, Zero);
    mux3 #(32) resultmux(ALUResult, ReadData, PCPlus4,
        ResultSrc, Result);
endmodule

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

// extend.sv - Extend unit: builds the 32-bit immediate ImmExt from Instr[31:7]
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.7, p. 462
module extend(input logic [31:7] instr,
        input logic [1:0] immsrc,
        output logic [31:0] immext);
    always @* begin
        case(immsrc)
            // I-type
            2'b00: immext = {{20{instr[31]}}, instr[31:20]};
            // S-type (stores)
            2'b01: immext = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            // B-type (branches)
            2'b10: immext = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            // J-type (jal)
            2'b11: immext = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
            default: immext = 32'bx; // undefined
        endcase
    end
endmodule

// flopr.sv - resettable flip-flop (the PC register)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.8, p. 462
module flopr #(parameter WIDTH = 8)
    (input logic clk, reset,
        input logic [WIDTH-1:0] d,
        output logic [WIDTH-1:0] q);
    always_ff @(posedge clk, posedge reset)
        if (reset) q <= 0;
        else q <= d;
endmodule

// imem.sv - instruction ROM, using programs/riscvtest.hex by default.
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.3, HDL Example 7.14, p. 466
module imem #(parameter MEMFILE = "programs/riscvtest.hex")(input logic [31:0] a,
        output logic [31:0] rd);
    logic [31:0] RAM[0:63];
    initial begin
        RAM[0] = 32'h00100093;
        RAM[1] = 32'hFF800113;
        RAM[2] = 32'h00200193;
        RAM[3] = 32'h01F00213;
        RAM[4] = 32'h02200293;
        RAM[5] = 32'h00400313;
        RAM[6] = 32'h005093B3;
        RAM[7] = 32'h08639463;
        RAM[8] = 32'h01F09413;
        RAM[9] = 32'h004094B3;
        RAM[10] = 32'h06941E63;
        RAM[11] = 32'h01F45513;
        RAM[12] = 32'h06151A63;
        RAM[13] = 32'h003155B3;
        RAM[14] = 32'h00215613;
        RAM[15] = 32'h06C59463;
        RAM[16] = 32'h405156B3;
        RAM[17] = 32'hFFE00713;
        RAM[18] = 32'h04E69E63;
        RAM[19] = 32'h40215793;
        RAM[20] = 32'h04E79A63;
        RAM[21] = 32'h00D59463;
        RAM[22] = 32'h04C0006F;
        RAM[23] = 32'h41F45813;
        RAM[24] = 32'hFFF00893;
        RAM[25] = 32'h05181063;
        RAM[26] = 32'h00011913;
        RAM[27] = 32'h02291C63;
        RAM[28] = 32'h000459B3;
        RAM[29] = 32'h02899863;
        RAM[30] = 32'h40335A33;
        RAM[31] = 32'h021A1463;
        RAM[32] = 32'h00141A93;
        RAM[33] = 32'h020A9063;
        RAM[34] = 32'h06B02023;
        RAM[35] = 32'h06002B03;
        RAM[36] = 32'h00BB1A63;
        RAM[37] = 32'h00DB4BB3;
        RAM[38] = 32'h018BDC13;
        RAM[39] = 32'h07802223;
        RAM[40] = 32'h00000063;
        RAM[41] = 32'hFFF00C13;
        RAM[42] = 32'h07802223;
        RAM[43] = 32'hFE000AE3;
        RAM[44] = 32'h00000013;
        RAM[45] = 32'h00000013;
        RAM[46] = 32'h00000013;
        RAM[47] = 32'h00000013;
        RAM[48] = 32'h00000013;
        RAM[49] = 32'h00000013;
        RAM[50] = 32'h00000013;
        RAM[51] = 32'h00000013;
        RAM[52] = 32'h00000013;
        RAM[53] = 32'h00000013;
        RAM[54] = 32'h00000013;
        RAM[55] = 32'h00000013;
        RAM[56] = 32'h00000013;
        RAM[57] = 32'h00000013;
        RAM[58] = 32'h00000013;
        RAM[59] = 32'h00000013;
        RAM[60] = 32'h00000013;
        RAM[61] = 32'h00000013;
        RAM[62] = 32'h00000013;
        RAM[63] = 32'h00000013;
    end
    assign rd = RAM[a[31:2]]; // word aligned
endmodule

// maindec.sv - Main Decoder: control signals from the opcode
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.1, HDL Example 7.3, p. 459
module maindec(input logic [6:0] op,
        output logic [1:0] ResultSrc,
        output logic MemWrite,
        output logic Branch, ALUSrc,
        output logic RegWrite, Jump,
        output logic [1:0] ImmSrc,
        output logic [1:0] ALUOp);
    logic [10:0] controls;
    assign {RegWrite, ImmSrc, ALUSrc, MemWrite,
    ResultSrc, Branch, ALUOp, Jump} = controls;
    always_comb begin
        case(op)
            // RegWrite_ImmSrc_ALUSrc_MemWrite_ResultSrc_Branch_ALUOp_Jump
            7'b0000011: controls = 11'b1_00_1_0_01_0_00_0; // lw
            7'b0100011: controls = 11'b0_01_1_1_00_0_00_0; // sw
            7'b0110011: controls = 11'b1_xx_0_0_00_0_10_0; // R-type
            7'b1100011: controls = 11'b0_10_0_0_00_1_01_0; // beq and bne
            7'b0010011: controls = 11'b1_00_1_0_00_0_10_0; // I-type ALU
            7'b1101111: controls = 11'b1_11_0_0_10_0_00_1; // jal
            default: controls = 11'bx_xx_x_x_xx_x_xx_x; // unsupported opcode
        endcase
    end
endmodule

// mux2.sv - 2:1 multiplexer (PC mux and SrcB mux)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.10, p. 463
module mux2 #(parameter WIDTH = 8)
    (input logic [WIDTH-1:0] d0, d1,
        input logic s,
        output logic [WIDTH-1:0] y);
    assign y = s ? d1 : d0;
endmodule

// mux3.sv - 3:1 multiplexer (Result mux: ALUResult, ReadData, PCPlus4)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.11, p. 463
module mux3 #(parameter WIDTH = 8)
    (input logic [WIDTH-1:0] d0, d1, d2,
        input logic [1:0] s,
        output logic [WIDTH-1:0] y);
    assign y = s[1] ? d2 : (s[0] ? d1 : d0);
endmodule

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
