// tb_alu.sv - self-checking testbench for alu.sv (our own testbench)
// Run: iverilog -g2012 -o tb_alu.vvp tb_alu.sv alu.sv && vvp tb_alu.vvp
`timescale 1ns/1ps
module tb_alu;
    logic [31:0] SrcA, SrcB, ALUResult;
    logic [3:0] ALUControl;
    logic Zero;
    int errors = 0, tests = 0;
    alu dut(.SrcA(SrcA), .SrcB(SrcB), .ALUControl(ALUControl),
        .ALUResult(ALUResult), .Zero(Zero));
    // apply one test vector and compare with the expected result
    task check(input [3:0] ctl, input [31:0] a, b, expY, input expZ);
        ALUControl = ctl; SrcA = a; SrcB = b;
        #10;
        tests++;
        if (ALUResult !== expY || Zero !== expZ) begin
            errors++;
            $display("ERROR: ALUControl=%b SrcA=%h SrcB=%h -> ALUResult=%h Zero=%b",
                ctl, a, b, ALUResult, Zero);
            $display(" expected ALUResult=%h Zero=%b", expY, expZ);
        end
    endtask
    initial begin
        $dumpfile("build/tb_alu.vcd"); $dumpvars(0, tb_alu);
        // ALUControl SrcA SrcB ALUResult Zero
        check(4'b0000, 32'h00000000, 32'h00000000, 32'h00000000, 1); // add 0+0
        check(4'b0000, 32'h00000005, 32'h0000000C, 32'h00000011, 0); // add 5+12
        check(4'b0000, 32'hFFFFFFFF, 32'h00000001, 32'h00000000, 1); // add -1+1
        check(4'b0000, 32'h7FFFFFFF, 32'h00000001, 32'h80000000, 0); // add overflow wraps
        check(4'b0001, 32'h0000000C, 32'h00000009, 32'h00000003, 0); // sub 12-9
        check(4'b0001, 32'h00000005, 32'h00000005, 32'h00000000, 1); // sub equal: Zero
        check(4'b0001, 32'h00000003, 32'h00000005, 32'hFFFFFFFE, 0); // sub 3-5 = -2
        check(4'b0010, 32'hFF00FF00, 32'h0F0F0F0F, 32'h0F000F00, 0); // and
        check(4'b0010, 32'h0000000C, 32'h00000003, 32'h00000000, 1); // and -> 0
        check(4'b0011, 32'hFF00FF00, 32'h0F0F0F0F, 32'hFF0FFF0F, 0); // or
        check(4'b0011, 32'h00000003, 32'h00000005, 32'h00000007, 0); // or 3|5
        check(4'b0101, 32'h00000003, 32'h00000005, 32'h00000001, 0); // slt 3<5
        check(4'b0101, 32'h00000005, 32'h00000003, 32'h00000000, 1); // slt 5<3 false
        check(4'b0101, 32'hFFFFFFFF, 32'h00000001, 32'h00000001, 0); // slt -1<1 (signed)
        check(4'b0101, 32'h00000001, 32'hFFFFFFFF, 32'h00000000, 1); // slt 1<-1 false
        check(4'b0101, 32'h80000000, 32'h00000001, 32'h00000001, 0); // slt with overflow
        check(4'b0101, 32'h7FFFFFFF, 32'h80000000, 32'h00000000, 1); // slt with overflow
        // Task 1: XOR clears matching bits and sets differing bits.
        check(4'b0100, 32'h0000000F, 32'h0000003C, 32'h00000033, 0);
        check(4'b0100, 32'h55555555, 32'h55555555, 32'h00000000, 1);
        // Sweep all counts. The high bits in SrcB must have no effect.
        // Build expected words by shifting one bit per iteration.
        begin
            logic [31:0] left, logical_right, arithmetic_right;
            left = 32'h81234567;
            logical_right = left;
            arithmetic_right = left;
            for (int n = 0; n < 32; n++) begin
                check(4'b0110, 32'h81234567, 32'hffffffe0 + n, left, left == 0);
                check(4'b0111, 32'h81234567, 32'hffffffe0 + n, logical_right, logical_right == 0);
                check(4'b1000, 32'h81234567, 32'hffffffe0 + n, arithmetic_right, arithmetic_right == 0);
                left = {left[30:0], 1'b0};
                logical_right = {1'b0, logical_right[31:1]};
                arithmetic_right = {arithmetic_right[31], arithmetic_right[31:1]};
            end
        end
        check(4'b1000, 32'h7fffffff, 31, 0, 1);
        check(4'b0110, 32'h80000000, 1, 0, 1);
        $display("ALU: %0d tests, %0d errors", tests, errors);
        if (errors != 0) $fatal(1, "FAIL");
        $display("PASS");
        $finish;
    end
endmodule
