// tb_dmem.sv - self-checking testbench for dmem.sv (book HDL Example 7.15)
`timescale 1ns/1ps
module tb_dmem;
    logic clk = 0, we;
    logic [31:0] a, wd, rd;
    int errors = 0, tests = 0;
    dmem dut(.clk(clk), .we(we), .a(a), .wd(wd), .rd(rd));
    always #5 clk = ~clk;
    task store(input [31:0] addr, data); // like sw: one clock edge with we = 1
        @(negedge clk); we = 1; a = addr; wd = data;
        @(negedge clk); we = 0;
    endtask
    task load(input [31:0] addr, exp); // like lw: combinational read
        a = addr; #1;
        tests++;
        if (rd !== exp) begin
            errors++;
            $display("ERROR: a=%h -> rd=%h (expected %h)", addr, rd, exp);
        end
    endtask
    initial begin
        $dumpfile("build/tb_dmem.vcd"); $dumpvars(0, tb_dmem);
        we = 0; a = 0; wd = 0;
        // fill all 64 words, then read them back
        for (int i = 0; i < 64; i++) store(4 * i, 32'hA5000000 + i);
        for (int i = 0; i < 64; i++) load(4 * i, 32'hA5000000 + i);
        // address 96 = word 24 and address 100 = word 25 (used by the test program)
        store(96, 7); store(100, 25);
        load(96, 7); load(100, 25);
        // we = 0: the memory must not change
        @(negedge clk); we = 0; a = 100; wd = 32'hFFFFFFFF;
        @(negedge clk);
        load(100, 25);
        $display("Data memory: %0d tests, %0d errors", tests, errors);
        if (errors != 0) $fatal(1, "FAIL");
        $display("PASS");
        $finish;
    end
endmodule
