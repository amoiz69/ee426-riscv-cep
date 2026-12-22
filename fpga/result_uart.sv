// Capture one CPU outcome and serialize it over idle-high UART (8N1).
module result_uart #(
    parameter integer CLOCKS_PER_BIT = 26
) (
    input logic clk, reset, start, timeout, passed,
    input logic [31:0] address, data,
    input logic [7:0] cycles,
    output wire tx
);
    localparam [6:0] STORE_LENGTH = 59, TIMEOUT_LENGTH = 24;
    localparam [8*STORE_LENGTH-1:0] STORE_TEXT = {
        "CPU STORE addr=0x00000000 data=0x00000000 cycles=000 PASS",
        8'h0d, 8'h0a
    };
    localparam [8*TIMEOUT_LENGTH-1:0] TIMEOUT_TEXT = {
        "CPU TIMEOUT cycles=000", 8'h0d, 8'h0a
    };
    localparam [31:0] FAIL_TEXT = "FAIL";

    logic [31:0] saved_address, saved_data;
    logic [7:0] saved_cycles;
    logic saved_timeout, saved_passed;
    logic active;
    logic [6:0] index;
    logic [7:0] character;
    logic [7:0] remainder;
    wire [7:0] hundreds = saved_cycles / 8'd100;
    wire [7:0] tens = remainder / 8'd10;
    wire [7:0] ones = remainder % 8'd10;
    assign remainder = saved_cycles % 8'd100;

    function automatic [7:0] hex_character(input [3:0] nibble);
        hex_character = (nibble < 10 ? 8'd48 : 8'd55) + {4'b0, nibble};
    endfunction

    always @* begin
        if (saved_timeout) begin
            character = TIMEOUT_TEXT[8*(TIMEOUT_LENGTH-1-index) +: 8];
            case (index)
                19: character = "0" + hundreds;
                20: character = "0" + tens;
                21: character = "0" + ones;
                default: ;
            endcase
        end else begin
            character = STORE_TEXT[8*(STORE_LENGTH-1-index) +: 8];
            if (index >= 17 && index <= 24)
                character = hex_character(saved_address[4*(24-index) +: 4]);
            else if (index >= 33 && index <= 40)
                character = hex_character(saved_data[4*(40-index) +: 4]);
            else if (!saved_passed && index >= 53 && index <= 56)
                character = FAIL_TEXT[8*(56-index) +: 8];
            else case (index)
                49: character = "0" + hundreds;
                50: character = "0" + tens;
                51: character = "0" + ones;
                default: ;
            endcase
        end
    end

    logic [9:0] frame = 10'h3ff;
    logic [3:0] bits_left = 0;
    logic [$clog2(CLOCKS_PER_BIT)-1:0] ticks;
    assign tx = frame[0];

    always_ff @(posedge clk) begin
        if (reset) begin
            active <= 0;
            index <= 0;
            frame <= 10'h3ff;
            bits_left <= 0;
            ticks <= 0;
        end else if (bits_left != 0) begin
            if (ticks == 0) begin
                frame <= {1'b1, frame[9:1]};
                bits_left <= bits_left - 1'b1;
                ticks <= CLOCKS_PER_BIT - 1;
            end else
                ticks <= ticks - 1'b1;
        end else if (active) begin
            frame <= {1'b1, character, 1'b0};
            bits_left <= 10;
            ticks <= CLOCKS_PER_BIT - 1;
            if (index == (saved_timeout ? TIMEOUT_LENGTH : STORE_LENGTH) - 1)
                active <= 0;
            else
                index <= index + 1'b1;
        end else if (start) begin
            saved_address <= address;
            saved_data <= data;
            saved_cycles <= cycles;
            saved_timeout <= timeout;
            saved_passed <= passed;
            index <= 0;
            active <= 1;
        end
    end
endmodule
