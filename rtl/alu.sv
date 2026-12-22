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
