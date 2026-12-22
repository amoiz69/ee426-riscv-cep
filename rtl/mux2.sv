// mux2.sv - 2:1 multiplexer (PC mux and SrcB mux)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.10, p. 463
module mux2 #(parameter WIDTH = 8)
    (input logic [WIDTH-1:0] d0, d1,
        input logic s,
        output logic [WIDTH-1:0] y);
    assign y = s ? d1 : d0;
endmodule
