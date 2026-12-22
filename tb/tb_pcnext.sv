// tb_pcnext.sv - self-checking testbench for the next-PC logic of datapath.sv:
// pcreg (flopr), pcadd4 and pcaddbranch (adder), pcmux (mux2), wired exactly as in
// HDL Example 7.5 (p. 460). The Result mux (mux3) is tested at the end.
`timescale 1ns/1ps
module tb_pcnext;
    logic clk = 0, reset, PCSrc;
    logic [31:0] ImmExt, PC, PCNext, PCPlus4, PCTarget;
    logic [31:0] ALUResult, ReadData, Result;
    logic [1:0] ResultSrc;
    int errors = 0, tests = 0;
    // next PC logic (the same four lines as in datapath.sv)
    flopr #(32) pcreg(clk, reset, PCNext, PC);
    adder pcadd4(PC, 32'd4, PCPlus4);
    adder pcaddbranch(PC, ImmExt, PCTarget);
    mux2 #(32) pcmux(PCPlus4, PCTarget, PCSrc, PCNext);
    // result mux
    mux3 #(32) resultmux(ALUResult, ReadData, PCPlus4, ResultSrc, Result);
    always #5 clk = ~clk;
    // called just after a falling edge: apply the inputs, wait for the
    // rising edge, then check the new PC
    task step(input src, input [31:0] imm, expPC);
        PCSrc = src; ImmExt = imm;
        @(posedge clk); #1;
        tests++;
        if (PC !== expPC) begin
            errors++;
            $display("ERROR: PCSrc=%b ImmExt=%h -> PC=%h (expected %h)", src, imm, PC, expPC);
        end
        @(negedge clk);
    endtask
    task result(input [1:0] s, input [31:0] exp);
        ResultSrc = s; #1;
        tests++;
        if (Result !== exp) begin
            errors++;
            $display("ERROR: ResultSrc=%b -> Result=%h (expected %h)", s, Result, exp);
        end
    endtask
    initial begin
        $dumpfile("build/tb_pcnext.vcd"); $dumpvars(0, tb_pcnext);
        reset = 1; PCSrc = 0; ImmExt = 0;
        @(negedge clk); // a rising edge has passed while reset = 1
        tests++;
        if (PC !== 0) begin errors++; $display("ERROR: PC is not 0 during reset"); end
        reset = 0;
        step(0, 32'h0, 32'h04); // PC + 4
        step(0, 32'h0, 32'h08);
        step(0, 32'h0, 32'h0C);
        step(1, 32'h10, 32'h1C); // branch taken: 0x0C + 0x10
        step(0, 32'h10, 32'h20); // PCTarget ignored when PCSrc = 0
        step(1, 32'hFFFFFFF8, 32'h18); // backward branch: 0x20 - 8
        step(1, 32'h0, 32'h18); // branch to itself (infinite loop)
        // combinational outputs
        ImmExt = 32'h40; #1;
        tests++;
        if (PCPlus4 !== 32'h1C || PCTarget !== 32'h58) begin
            errors++;
            $display("ERROR: PCPlus4=%h PCTarget=%h (expected 1c 58)", PCPlus4, PCTarget);
        end
        // result mux: 00 ALUResult (R/I-type), 01 ReadData (lw), 10 PCPlus4 (jal)
        ALUResult = 32'h11111111; ReadData = 32'h22222222;
        result(2'b00, 32'h11111111);
        result(2'b01, 32'h22222222);
        result(2'b10, 32'h0000001C);
        // asynchronous reset
        reset = 1; #1;
        tests++;
        if (PC !== 0) begin errors++; $display("ERROR: reset did not clear PC"); end
        $display("Next-PC logic and result mux: %0d tests, %0d errors", tests, errors);
        if (errors != 0) $fatal(1, "FAIL");
        $display("PASS");
        $finish;
    end
endmodule
