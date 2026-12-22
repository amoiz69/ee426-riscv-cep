// Same external pin checks on RTL and the Yosys iCE40 netlist.
`timescale 1ns/1ps
module tb_board;
    logic CLK = 0, BTN_N = 1;
    wire LEDR_N, LEDG_N, TX;
    board dut(.CLK(CLK), .BTN_N(BTN_N), .LEDR_N(LEDR_N), .LEDG_N(LEDG_N), .TX(TX));
    always #41.667 CLK = ~CLK;

    task check_leds(input logic red_n, green_n);
        if ({LEDR_N, LEDG_N} !== {red_n, green_n})
            $fatal(1, "LED pins R/G=%b%b, expected %b%b", LEDR_N, LEDG_N, red_n, green_n);
    endtask

    task expect_uart(input string message);
        logic [7:0] received;
        for (int i = 0; i < message.len(); i++) begin
            @(negedge TX);
            #4340;
            if (TX !== 0)
                $fatal(1, "UART start bit was not low");
            for (int bit_index = 0; bit_index < 8; bit_index++) begin
                #8681;
                received[bit_index] = TX;
            end
            #8681;
            if (received !== message[i] || TX !== 1)
                $fatal(1, "UART byte %0d: got %h, expected %h, stop=%b",
                       i, received, message[i], TX);
        end
    endtask

    initial begin
        #25000000;
        $fatal(1, "Board test timed out waiting for UART");
    end

    initial begin
        repeat (2) begin
            expect_uart({"CPU STORE addr=0x00000064 data=0x000000C0 cycles=039 PASS", 8'h0d, 8'h0a});
            check_leds(1, 0);
            repeat (120) @(negedge CLK);
            BTN_N = 0;
            repeat (24) @(negedge CLK);
            check_leds(1, 1);
            BTN_N = 1;
        end
        $display("PASS board: startup and button reset each sent a fresh UART result and lit green");
`ifndef NETLIST
        // A corrupt first instruction makes the CPU store -1 after 10 cycles.
        dut.cpu.imem.RAM[0] = 32'h00200093;
        expect_uart({"CPU STORE addr=0x00000064 data=0xFFFFFFFF cycles=010 FAIL", 8'h0d, 8'h0a});
        check_leds(0, 1);
        $display("PASS board: invalid shift result sent FAIL and lit red");

        repeat (120) @(negedge CLK);
        BTN_N = 0;
        dut.cpu.imem.RAM[0] = 32'h00000063; // BEQ x0,x0,0: no store.
        repeat (24) @(negedge CLK);
        BTN_N = 1;
        expect_uart({"CPU TIMEOUT cycles=128", 8'h0d, 8'h0a});
        check_leds(0, 1);
        $display("PASS board: missing store sent TIMEOUT and lit red");
`endif
        $finish;
    end
endmodule
