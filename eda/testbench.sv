`define PLAYGROUND
// Run a single ROM with explicit expectations. Default is the CEP shift program.
`timescale 1ns/1ps
module tb_cpu;
`ifdef riscvtest
    localparam NAME = "riscvtest", EXPECTED = 25, CYCLES = 18;
`elsif task1
    localparam NAME = "task1", EXPECTED = 102, CYCLES = 9;
`elsif task2
    localparam NAME = "task2", EXPECTED = 55, CYCLES = 34;
`else
    localparam NAME = "shifts", EXPECTED = 192, CYCLES = 39;
`endif
    logic clk = 0, reset = 1;
    wire [31:0] data, addr;
    wire we;
    top #({"programs/", NAME, ".hex"}) dut(clk, reset, data, addr, we);
    wire [31:0] pc = dut.PC;
    wire [31:0] instr = dut.Instr;
    wire [31:0] result = dut.rvsingle.dp.Result;
    wire [31:0] srcA = dut.rvsingle.dp.SrcA;
    wire [31:0] srcB = dut.rvsingle.dp.SrcB;
    wire [3:0] control = dut.rvsingle.ALUControl;
    wire [4:0] shamt = srcB[4:0];
    wire taken = dut.rvsingle.PCSrc;
    int cycle = 0, taken_bne = 0, skipped_bne = 0;
    bit stored96 = 0;
    always #5 clk = ~clk;
    initial begin
`ifdef PLAYGROUND
        $dumpfile("dump.vcd");
`elsif ICEBREAKER
        $dumpfile({"build/ram-", NAME, ".vcd"});
`else
        $dumpfile({"build/", NAME, ".vcd"});
`endif
        $dumpvars(0, tb_cpu);
        #12 reset = 0;
        #1000 $fatal(1, "%s timed out", NAME);
    end

    task expect_result(input [31:0] expected);
        if (result !== expected || dut.rvsingle.RegWrite !== 1)
            $fatal(1, "PC %h: result %h, expected %h", pc, result, expected);
    endtask

    // Sample before the rising edge updates PC and the architectural state.
    always @(posedge clk) if (!reset) begin
        cycle++;
        if ((^instr) === 1'bx || pc[1:0] !== 0 || pc > 252 ||
            we === 1'bx || taken === 1'bx)
            $fatal(1, "Invalid fetch or control at cycle %0d, PC %h", cycle, pc);
        $display("%2d pc=%h instr=%h ctl=%b A=%h B=%h result=%h PCSrc=%b store=%b",
                 cycle, pc, instr, control, srcA, srcB, result, taken, we);
        if (instr[6:0] == 7'b1100011 && instr[14:12] == 3'b001) begin
            if (taken) taken_bne++;
            else skipped_bne++;
        end
        if (NAME == "shifts") begin
            case (pc)
                24: expect_result(4);
                32, 36: expect_result(32'h80000000);
                44, 120: expect_result(1);
                52, 56, 140: expect_result(32'h3ffffffe);
                64, 76: expect_result(32'hfffffffe);
                92: expect_result(32'hffffffff);
                104: expect_result(32'hfffffff8);
                112: expect_result(32'h80000000);
                128: expect_result(0);
                148: expect_result(32'hc0000000);
                152: expect_result(192);
            endcase
        end
        if (we) begin
            if (addr === 96 && !stored96) begin
                if (!((NAME == "shifts" && data === 32'h3ffffffe) ||
                      (NAME == "riscvtest" && data === 7)))
                    $fatal(1, "Unexpected data at 96: %h", data);
                stored96 = 1;
            end else begin
                if (addr !== 100 || data !== EXPECTED || cycle != CYCLES)
                    $fatal(1, "%s: unexpected store [%h] = %h at cycle %0d", NAME, addr, data, cycle);
                if ((NAME == "shifts" || NAME == "riscvtest") && !stored96)
                    $fatal(1, "Missing intermediate store");
                if (NAME == "task2" && (taken_bne != 9 || skipped_bne != 1))
                    $fatal(1, "BNE loop count mismatch");
                if (NAME == "shifts" && (taken_bne != 1 || skipped_bne != 12))
                    $fatal(1, "Shift program branch count mismatch: %0d/%0d", taken_bne, skipped_bne);
                #1;
                if (dut.dmem.RAM[25] !== EXPECTED)
                    $fatal(1, "Final memory write failed");
                $display("PASS %s: mem[100]=%0d in %0d cycles, BNE taken=%0d fall-through=%0d",
                         NAME, EXPECTED, cycle, taken_bne, skipped_bne);
                $finish;
            end
        end
    end
endmodule
