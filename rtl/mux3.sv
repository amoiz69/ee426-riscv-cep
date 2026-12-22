// mux3.sv - 3:1 multiplexer (Result mux: ALUResult, ReadData, PCPlus4)
// Source: Harris & Harris, Digital Design and Computer Architecture, RISC-V Edition,
// Section 7.6.2, HDL Example 7.11, p. 463
module mux3 #(parameter WIDTH = 8)
    (input logic [WIDTH-1:0] d0, d1, d2,
        input logic [1:0] s,
        output logic [WIDTH-1:0] y);
    assign y = s[1] ? d2 : (s[0] ? d1 : d0);
endmodule
