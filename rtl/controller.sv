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
