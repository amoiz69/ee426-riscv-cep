# EE426 Project 5 · Extending the single-cycle RISC-V processor

This project adds the six RV32I shift instructions to the Harris & Harris teaching processor and runs a self-test on the iCEBreaker. The board displays the test outcome on its LEDs and sends the final store and cycle count over USB serial.

## Run on the lab Mac

From the project directory, run these commands in Terminal.

```sh
make check
make wave
```

The Makefile detects the existing OSS CAD Suite under `../EE-426/Lab1/.tools/oss-cad-suite`. On another machine, set `SUITE` to the extracted suite directory, for example `make SUITE=/opt/oss-cad-suite check`. The simulation needs Make, Python 3, Icarus Verilog and vvp. GTKWave opens the saved layout. The included ROMs let you run every simulation offline.

`make check` runs seven module benches (278 checks), four programs with each data memory, the board wrapper and the two EDA Playground files. A failed assertion stops Make. Simulations print the trace to the terminal and write waveforms to `build/`.

| Command | Program | Expected word at byte 100 | Cycles to store |
| --- | --- | ---: | ---: |
| `make riscvtest` | Harris & Harris textbook test | 25 | 18 |
| `make task1` | XOR and XORI | 102 | 9 |
| `make task2` | BNE loop summing 1 through 10 | 55 | 34 |
| `make shifts` | Shift family, branch and memory self-test | 192 | 39 |

Prefix a program target with `ram-` to test the FPGA memory timing, for example `make ram-shifts`. Addresses are byte addresses, so 100 selects word 25. Programs end in a loop. The testbench stops after it verifies the final store.

## Demonstration

1. Run `make riscvtest` and show the final store. The textbook program is the baseline.
2. Run `make task2`. BNE takes the backward branch nine times and falls through when x6 reaches zero.
3. Run `make wave`. Inspect the cycle ending at 145 ns (SRL, PC 0x34) and the one ending at 175 ns (SRA, PC 0x40). Read the values immediately before the rising edge. Both shift −8 by two. SRL gives `3ffffffe` and SRA gives `fffffffe`. For SRA, the register contains 34 and only bits 4 through 0 reach the shifter.
4. At PC 0x54 the branch skips the failure jump. At PC 0x9c the processor stores `000000c0` at address `00000064`. Run `make shifts` to see the same trace in Terminal.

## Design and assembly

The starting point was EE426 Lab 2, including XOR, XORI and BNE. The processor implements a teaching subset of RV32I with word-aligned accesses inside separate 64-word instruction and data memories. Use only the supported instructions and valid addresses 0 through 252. There is no exception handler.

- `rtl/alu.sv` implements ADD, SUB, AND, OR, XOR, SLT, SLL, SRL and SRA. Register and immediate forms share operations. The right arithmetic shift treats the input as signed.
- `rtl/aludec.sv` uses funct3 and bit 30 for the shifts. The four-bit ALU control travels through `controller.sv`, `riscvsingle.sv` and `datapath.sv`. The controller combines BEQ, BNE and JAL with the next-PC mux.
- `rtl/maindec.sv` selects the register or immediate path and the result source. Other supported instructions include ADDI, ANDI, ORI, XORI, SLTI, SLLI, SRLI, SRAI, LW, SW, BEQ, BNE and JAL.
- `programs/` holds the assembly and matching Venus hex files. `tb/tb_cpu.sv` checks intermediate results, store order, cycle counts and the final RAM word. Update the expectations when changing a program.

Run `make assemble` after editing assembly, then `make check`. This requires Java and the [Berkeley Venus CLI](https://venus.cs61c.org/jvm/venus-jvm-latest.jar). A local copy is in `.tools/venus.jar` on the lab Mac. For the portable archive use `VENUS_JAR=/path/to/venus.jar make assemble`. The script uses Venus `-d`, removes the 0x prefixes and fills unused words with `addi x0, x0, 0`. The target processor uses separate code and data memories, so use Venus for assembly and the HDL testbench for execution.

## EDA Playground

Run `make eda` to regenerate and locally test the two editor files. At [EDA Playground](https://www.edaplayground.com/), sign in, select SystemVerilog/Verilog and Icarus Verilog with `-g2012`. Put [testbench.sv](eda/testbench.sv) in the left pane and [design.sv](eda/design.sv) in the right pane. The shift ROM is embedded. Enable EPWave if desired, then run. Expect `PASS shifts: mem[100]=192 in 39 cycles, BNE taken=1 fall-through=12`. The testbench writes `dump.vcd`.

## iCEBreaker V1.0

Run `make fpga` to synthesize, place, route, simulate the synthesized netlist and pack `build/board.bin`. Set `CELLS` if the Yosys iCE40 simulation library is outside `$(SUITE)/share/yosys/ice40/cells_sim.v`. The build uses Yosys, nextpnr-ice40 and IceStorm. It needs no connected board. To program a connected iCEBreaker, run `iceprog build/board.bin` with the OSS CAD Suite on PATH. The programmer writes and verifies the board's boot flash.

The first build used asynchronous data reads and exceeded capacity. The `ICEBREAKER` define selects a falling-edge RAM read and a 3 MHz CPU clock derived from the 12 MHz oscillator. This keeps one instruction per CPU cycle. The wrapper runs the 44-word shift ROM. Pin constraints come from EE426 Lab 1. Both LEDs are active low. Green indicates a store of 192 at address 100. Red indicates a wrong final value or timeout. Hold the main button to clear the LEDs, then release to repeat.

### USB serial demonstration

Open the second iCEBreaker serial port at 115200 baud, 8 data bits, no parity and one stop bit. On the lab Mac, the board's serial port was `/dev/cu.usbserial-1401`. Run `ls /dev/cu.usbserial-*` if the port number changes after reconnecting.

```sh
screen /dev/cu.usbserial-1401 115200
```

Hold the main-board button and release it. Each run captures the final memory bus transaction and emits a fresh line while the result LED stays lit.

```text
CPU STORE addr=0x00000064 data=0x000000C0 cycles=039 PASS
```

The address and data are hexadecimal. The decimal cycle count includes the clock edge that commits the store. A wrong value prints `FAIL`, and a run without a final store prints `CPU TIMEOUT cycles=128`. To quit Screen, press Control-A, then K, then Y.

### Original FPGA comparison

To repeat the asynchronous-memory capacity check with the current wrapper and the suite on PATH, omit the board define. Resource counts for the UART version differ from the archived LED-only runs.

```sh
mkdir -p build
yosys -p 'read_verilog -sv rtl/*.sv fpga/board.sv fpga/result_uart.sv; synth_ice40 -top board -json build/direct.json'
nextpnr-ice40 --up5k --package sg48 --pcf fpga/icebreaker.pcf --json build/direct.json --asc build/direct.asc --freq 12 --seed 1
```

`make fpga` writes the routing log and timing data to `build/route.log` and `build/timing.json`. The UART build passed the 3 MHz CPU constraint using 3,264 of 5,280 logic cells and two embedded RAM blocks. This build used Icarus 14.0 development, Yosys 0.71+140 and nextpnr 0.11.1-132. Device usage and timing depend on the synthesized ROM and tool versions.
