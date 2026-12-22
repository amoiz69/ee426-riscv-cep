// tb_controller.sv - self-checking testbench for controller.sv (maindec.sv + aludec.sv)
// Each test applies a real instruction and compares all eight control outputs.
// An x in the expected value means "don't care" (the ==? operator ignores it).
`timescale 1ns/1ps
module tb_controller;
    logic [31:0] Instr;
    logic Zero;
    logic [1:0] ResultSrc, ImmSrc;
    logic MemWrite, PCSrc, ALUSrc, RegWrite, Jump;
    logic [3:0] ALUControl;
    logic [12:0] got;
    int errors = 0, tests = 0;
    controller dut(.op(Instr[6:0]), .funct3(Instr[14:12]), .funct7b5(Instr[30]),
        .Zero(Zero), .ResultSrc(ResultSrc), .MemWrite(MemWrite),
        .PCSrc(PCSrc), .ALUSrc(ALUSrc), .RegWrite(RegWrite), .Jump(Jump),
        .ImmSrc(ImmSrc), .ALUControl(ALUControl));
    // expected (13 bits) = {PCSrc, ResultSrc[1:0], MemWrite, ALUControl[3:0],
    // ALUSrc, ImmSrc[1:0], RegWrite, Jump}
    task check(input [31:0] ins, input z, input [12:0] exp, input string name);
        Instr = ins; Zero = z; #10;
        tests++;
        got = {PCSrc, ResultSrc, MemWrite, ALUControl, ALUSrc, ImmSrc, RegWrite, Jump};
        if ((got ==? exp) !== 1'b1) begin
            errors++;
            $display("ERROR: %-18s got %b expected %b", name, got, exp);
        end
    endtask
    initial begin
        $dumpfile("build/tb_controller.vcd"); $dumpvars(0, tb_controller);
        // bits: PCSrc_ResultSrc_MemWrite_ALUControl_ALUSrc_ImmSrc_RegWrite_Jump
        check(32'h06002103, 0, 13'b0_01_0_0000_1_00_1_0, "lw x2, 96(x0)");
        check(32'h0471AA23, 0, 13'b0_00_1_0000_1_01_0_0, "sw x7, 84(x3)");
        check(32'h004282B3, 0, 13'b0_00_0_0000_0_xx_1_0, "add x5, x5, x4");
        check(32'h402383B3, 0, 13'b0_00_0_0001_0_xx_1_0, "sub x7, x7, x2");
        check(32'h0041F2B3, 0, 13'b0_00_0_0010_0_xx_1_0, "and x5, x3, x4");
        check(32'h0023E233, 0, 13'b0_00_0_0011_0_xx_1_0, "or x4, x7, x2");
        check(32'h0041A233, 0, 13'b0_00_0_0101_0_xx_1_0, "slt x4, x3, x4");
        check(32'h00500113, 0, 13'b0_00_0_0000_1_00_1_0, "addi x2, x0, 5");
        check(32'hFF718393, 0, 13'b0_00_0_0000_1_00_1_0, "addi x7, x3, -9");
        check(32'h00F37313, 0, 13'b0_00_0_0010_1_00_1_0, "andi x6, x6, 15");
        check(32'h0064E413, 0, 13'b0_00_0_0011_1_00_1_0, "ori x8, x9, 6");
        check(32'h0052A513, 0, 13'b0_00_0_0101_1_00_1_0, "slti x10, x5, 5");
        check(32'h02728863, 0, 13'b0_00_0_0001_0_10_0_0, "beq (not taken)");
        check(32'h02728863, 1, 13'b1_00_0_0001_0_10_0_0, "beq (taken)");
        check(32'h008001EF, 0, 13'b1_10_0_0000_0_11_1_1, "jal x3, end");
        // Task 1: xor uses rs2, while xori uses the sign-extended immediate.
        check(32'h00734433, 0, 13'b0_00_0_0100_0_xx_1_0, "xor x8, x6, x7");
        check(32'hFFF44493, 0, 13'b0_00_0_0100_1_00_1_0, "xori x9, x8, -1");
        // Task 2: bne still selects subtraction, and branches when Zero is low.
        check(32'hFE031CE3, 0, 13'b1_00_0_0001_0_10_0_0, "bne (taken)");
        check(32'hFE031CE3, 1, 13'b0_00_0_0001_0_10_0_0, "bne (not taken)");
        check(32'h005093B3, 0, 13'b0_00_0_0110_0_xx_1_0, "sll x7, x1, x5");
        check(32'h01F09413, 0, 13'b0_00_0_0110_1_00_1_0, "slli x8, x1, 31");
        check(32'h003155B3, 0, 13'b0_00_0_0111_0_xx_1_0, "srl x11, x2, x3");
        check(32'h00215613, 0, 13'b0_00_0_0111_1_00_1_0, "srli x12, x2, 2");
        check(32'h405156B3, 0, 13'b0_00_0_1000_0_xx_1_0, "sra x13, x2, x5");
        check(32'h40215793, 0, 13'b0_00_0_1000_1_00_1_0, "srai x15, x2, 2");
        $display("Controller: %0d tests, %0d errors", tests, errors);
        if (errors != 0) $fatal(1, "FAIL");
        $display("PASS");
        $finish;
    end
endmodule
