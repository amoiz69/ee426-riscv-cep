"""Bundle the shift test into two files for EDA Playground's editor panes."""
from pathlib import Path

rom = Path("programs/shifts.hex").read_text().splitlines()
init = ["initial begin"]
for index, word in enumerate(rom):
    init.append(f"        RAM[{index}] = 32'h{word};")
init.append("    end")

blocks = ["// Generated from rtl/ and programs/shifts.hex by tools/playground.py.\n"]
for path in sorted(Path("rtl").glob("*.sv")):
    text = path.read_text()
    if path.name == "imem.sv":
        marker = "initial\n        $readmemh(MEMFILE, RAM);"
        if marker not in text:
            raise SystemExit("Update ROM initialization marker")
        text = text.replace(marker, "\n".join(init))
    blocks.append(text)
Path("eda").mkdir(exist_ok=True)
Path("eda/design.sv").write_text("\n".join(blocks))
bench = Path("tb/tb_cpu.sv").read_text()
Path("eda/testbench.sv").write_text("`define PLAYGROUND\n" + bench)
