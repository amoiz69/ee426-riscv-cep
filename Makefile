# On this Mac the suite is in the adjacent Lab 1 installation.
SUITE ?= ../EE-426/Lab1/.tools/oss-cad-suite
ifneq ($(wildcard $(SUITE)/bin/iverilog),)
BIN := $(SUITE)/bin/
endif
RTL := $(wildcard rtl/*.sv)
BOARD_RTL := fpga/board.sv fpga/result_uart.sv
UNITS := alu controller dmem extend imem pcnext regfile
PROGRAMS := riscvtest task1 task2 shifts
RAM_TESTS := $(addprefix ram-,$(PROGRAMS))

.PHONY: check assemble $(UNITS) $(PROGRAMS) $(RAM_TESTS) fpga board-test wave eda netlist
.DELETE_ON_ERROR:
check: $(UNITS) $(PROGRAMS) $(RAM_TESTS) board-test eda

build:
	mkdir -p build

assemble:
	python3 tools/assemble.py

$(UNITS): %: tb/tb_%.sv $(RTL) | build
	$(BIN)iverilog -g2012 -s tb_$@ -o build/$@.vvp $^
	$(BIN)vvp -n build/$@.vvp

$(PROGRAMS): %: tb/tb_cpu.sv $(RTL) | build
	$(BIN)iverilog -g2012 -s tb_cpu -D$@ -o build/$@.vvp $^
	$(BIN)vvp -n build/$@.vvp

$(RAM_TESTS): ram-%: tb/tb_cpu.sv $(RTL) | build
	$(BIN)iverilog -g2012 -DICEBREAKER -s tb_cpu -D$* -o build/$@.vvp $^
	$(BIN)vvp -n build/$@.vvp

wave: shifts
	$(BIN)gtkwave build/shifts.vcd tb/shifts.gtkw

board-test: tb/tb_board.sv $(BOARD_RTL) $(RTL) | build
	$(BIN)iverilog -g2012 -DICEBREAKER -s tb_board -o build/board.vvp $^
	$(BIN)vvp -n build/board.vvp

build/board.json: $(RTL) $(BOARD_RTL) programs/shifts.hex | build
	$(BIN)yosys -ql build/synth.log -p 'read_verilog -sv -DICEBREAKER $(RTL) $(BOARD_RTL); synth_ice40 -top board -json $@'

build/board.asc: build/board.json fpga/icebreaker.pcf fpga/clocks.py
	$(BIN)nextpnr-ice40 --up5k --package sg48 --pcf fpga/icebreaker.pcf --json $< --asc $@ --freq 12 --pre-pack fpga/clocks.py --seed 1 --report build/timing.json --log build/route.log

CELLS ?= $(SUITE)/share/yosys/ice40/cells_sim.v
netlist: build/board.json tb/tb_board.sv
	$(BIN)yosys -q -p 'read_json $<; write_verilog -noattr build/netlist.v'
	$(BIN)iverilog -g2012 -DNETLIST -DNO_ICE40_DEFAULT_ASSIGNMENTS -s tb_board -o build/netlist.vvp tb/tb_board.sv build/netlist.v $(CELLS)
	$(BIN)vvp -n build/netlist.vvp

fpga: build/board.asc netlist
	$(BIN)icepack $< build/board.bin

eda: | build
	python3 tools/playground.py
	$(BIN)iverilog -g2012 -s tb_cpu -o build/eda.vvp eda/design.sv eda/testbench.sv
	$(BIN)vvp -n build/eda.vvp
	mv dump.vcd build/eda.vcd
