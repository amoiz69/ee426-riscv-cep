// tb_extend.sv - self-checking testbench for extend.sv (book HDL Example 7.7)
// The test vectors are real instructions, most of them from riscvtest.s.
`timescale 1ns/1ps
module tb_extend;
    logic [31:0] Instr, ImmExt;
    logic [1:0] ImmSrc;
    int errors = 0, tests = 0;
    extend dut(.instr(Instr[31:7]), .immsrc(ImmSrc), .immext(ImmExt));
    task check(input [31:0] ins, input [1:0] src, input [31:0] exp, input string name);
        Instr = ins; ImmSrc = src; #10;
        tests++;
        if (ImmExt !== exp) begin
            errors++;
            $display("ERROR: %s Instr=%h ImmSrc=%b -> ImmExt=%h (expected %h)",
                name, ins, src, ImmExt, exp);
        end
    endtask
    initial begin
        $dumpfile("build/tb_extend.vcd"); $dumpvars(0, tb_extend);
        // I-type (ImmSrc = 00)
        check(32'h00500113, 2'b00, 32'h00000005, "addi x2, x0, 5");
        check(32'hFF718393, 2'b00, 32'hFFFFFFF7, "addi x7, x3, -9");
        check(32'h06002103, 2'b00, 32'h00000060, "lw x2, 96(x0)");
        check(32'h80000293, 2'b00, 32'hFFFFF800, "addi x5, x0, -2048");
        // S-type (ImmSrc = 01)
        check(32'h0471AA23, 2'b01, 32'h00000054, "sw x7, 84(x3)");
        check(32'h0221A023, 2'b01, 32'h00000020, "sw x2, 0x20(x3)");
        check(32'hFE112E23, 2'b01, 32'hFFFFFFFC, "sw x1, -4(x2)");
        // B-type (ImmSrc = 10)
        check(32'h00020463, 2'b10, 32'h00000008, "beq x4, x0, +8");
        check(32'h02728863, 2'b10, 32'h00000030, "beq x5, x7, +48");
        check(32'h00210063, 2'b10, 32'h00000000, "beq x2, x2, 0");
        check(32'hFE000EE3, 2'b10, 32'hFFFFFFFC, "beq x0, x0, -4");
        // J-type (ImmSrc = 11)
        check(32'h008001EF, 2'b11, 32'h00000008, "jal x3, +8");
        check(32'hFF9FF0EF, 2'b11, 32'hFFFFFFF8, "jal x1, -8");
        check(32'h7FFFF06F, 2'b11, 32'h000FFFFE, "jal x0, +1048574");
        $display("Extend: %0d tests, %0d errors", tests, errors);
        if (errors != 0) $fatal(1, "FAIL");
        $display("PASS");
        $finish;
    end
endmodule
