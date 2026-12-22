// tb_regfile.sv - self-checking testbench for regfile.sv (book HDL Example 5.8)
`timescale 1ns/1ps
module tb_regfile;
    logic clk = 0, we3;
    logic [4:0] a1, a2, a3;
    logic [31:0] wd3, rd1, rd2;
    int errors = 0, tests = 0;
    regfile dut(.clk(clk), .we3(we3), .a1(a1), .a2(a2), .a3(a3),
        .wd3(wd3), .rd1(rd1), .rd2(rd2));
    always #5 clk = ~clk; // 10 ns clock period
    // write one register (takes one clock edge)
    task write(input [4:0] a, input [31:0] d, input we);
        @(negedge clk); we3 = we; a3 = a; wd3 = d;
        @(negedge clk); we3 = 0;
    endtask
    // read both ports and compare
    task read(input [4:0] r1, r2, input [31:0] e1, e2);
        a1 = r1; a2 = r2; #1;
        tests++;
        if (rd1 !== e1 || rd2 !== e2) begin
            errors++;
            $display("ERROR: A1=%0d A2=%0d -> RD1=%h RD2=%h (expected %h %h)",
                r1, r2, rd1, rd2, e1, e2);
        end
    endtask
    initial begin
        $dumpfile("build/tb_regfile.vcd"); $dumpvars(0, tb_regfile);
        we3 = 0; a1 = 0; a2 = 0; a3 = 0; wd3 = 0;
        // write a different value into every register x1..x31 (0x1000 + number)
        for (int i = 1; i < 32; i++) write(i, 32'h1000 + i, 1);
        for (int i = 1; i < 32; i++) read(i, 32 - i, 32'h1000 + i, 32'h1000 + 32 - i);
        // x0 must always read 0, even after a write to it
        write(0, 32'hDEADBEEF, 1);
        read(0, 0, 32'h0, 32'h0);
        // with we3 = 0 nothing is written
        write(5, 32'hFFFFFFFF, 0);
        read(5, 6, 32'h1005, 32'h1006);
        // write is synchronous: the new value appears only after the clock edge
        @(negedge clk); we3 = 1; a3 = 7; wd3 = 32'hCAFE0007; a1 = 7; #1;
        tests++;
        if (rd1 !== 32'h1007) begin errors++; $display("ERROR: x7 written too early"); end
        @(posedge clk); #1;
        tests++;
        if (rd1 !== 32'hCAFE0007) begin errors++; $display("ERROR: x7 not written"); end
        we3 = 0;
        $display("Register file: %0d tests, %0d errors", tests, errors);
        if (errors != 0) $fatal(1, "FAIL");
        $display("PASS");
        $finish;
    end
endmodule
