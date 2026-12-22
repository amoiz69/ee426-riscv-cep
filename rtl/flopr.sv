// flopr.sv - resettable flip-flop (the PC register)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.8, p. 462
module flopr #(parameter WIDTH = 8)
    (input logic clk, reset,
        input logic [WIDTH-1:0] d,
        output logic [WIDTH-1:0] q);
    always_ff @(posedge clk, posedge reset)
        if (reset) q <= 0;
        else q <= d;
endmodule
