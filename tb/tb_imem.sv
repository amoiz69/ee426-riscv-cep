// tb_imem.sv - self-checking testbench for imem.sv (book HDL Example 7.14)
// Checks that $readmemh loaded programs/riscvtest.hex: several instructions are compared
// with the machine code printed in the book (Figure 7.65, p. 464).
`timescale 1ns/1ps
module tb_imem;
    logic [31:0] a, rd;
    int errors = 0, tests = 0;
    imem dut(.a(a), .rd(rd));
    task check(input [31:0] addr, exp);
        a = addr; #10;
        tests++;
        if (rd !== exp) begin
            errors++;
            $display("ERROR: a=%h -> rd=%h (expected %h)", addr, rd, exp);
        end
    endtask
    initial begin
        $dumpfile("build/tb_imem.vcd"); $dumpvars(0, tb_imem);
        check(32'h00, 32'h00500113); // addi x2, x0, 5
        check(32'h04, 32'h00C00193); // addi x3, x0, 12
        check(32'h08, 32'hFF718393); // addi x7, x3, -9
        check(32'h0C, 32'h0023E233); // or x4, x7, x2
        check(32'h40, 32'h008001EF); // jal x3, end
        check(32'h4C, 32'h0221A023); // sw x2, 0x20(x3)
        check(32'h50, 32'h00210063); // beq x2, x2, done
        $display("Instruction memory: %0d tests, %0d errors", tests, errors);
        if (errors != 0) $fatal(1, "FAIL");
        $display("PASS");
        $finish;
    end
endmodule
