// Run the Venus self-test and latch its final store. Press the button to repeat.
module board(input logic CLK, BTN_N, output logic LEDR_N, LEDG_N, TX);
`ifdef ICEBREAKER
    logic [1:0] divider = 0;
    always_ff @(posedge CLK)
        divider <= divider + 1'b1;
    wire clk = divider[1]; // 12 MHz / 4 = 3 MHz
    localparam UART_DIVISOR = 26;
`else
    wire clk = CLK;
    localparam UART_DIVISOR = 104;
`endif
    logic [2:0] start = 0;
    always_ff @(posedge clk)
        start <= {start[1:0], BTN_N};
    wire reset = !start[2];
    wire [31:0] data, addr;
    wire we;
    top #("programs/shifts.hex") cpu(clk, reset, data, addr, we);

    logic [6:0] cycles;
    wire running = LEDG_N && LEDR_N;
    wire final_store = we && addr == 32'd100;
    wire timed_out = (&cycles) && !final_store;
    wire passed = final_store && data == 32'd192;
    wire [7:0] elapsed_cycles = {1'b0, cycles} + 8'd1;

    result_uart #(.CLOCKS_PER_BIT(UART_DIVISOR)) reporter (
        .clk(clk), .reset(reset), .start(running && (final_store || timed_out)),
        .timeout(timed_out), .passed(passed), .address(addr), .data(data),
        .cycles(elapsed_cycles), .tx(TX)
    );

    always_ff @(posedge clk) begin
        if (reset) begin
            cycles <= 0;
            LEDG_N <= 1;
            LEDR_N <= 1;
        end else if (running) begin
            cycles <= cycles + 1'b1;
            if (final_store || timed_out) begin
                LEDG_N <= !passed;
                LEDR_N <= passed;
            end
        end
    end
endmodule
