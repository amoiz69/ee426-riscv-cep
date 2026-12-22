"""Rebuild the fixed-size ROMs with the Berkeley Venus CLI."""
import os
from pathlib import Path
import re
import subprocess

jar = os.environ.get("VENUS_JAR", ".tools/venus.jar")
if not Path(jar).is_file():
    raise SystemExit("Set VENUS_JAR to the Venus jar path. See README.md.")
images = {}
for source in sorted(Path("programs").glob("*.s")):
    result = subprocess.run(["java", "-jar", jar, "-d", str(source)],
                            check=True, text=True, stdout=subprocess.PIPE)
    lines = result.stdout.splitlines()
    if not 1 <= len(lines) <= 64 or not all(re.fullmatch(r"0x[0-9a-fA-F]{8}", line) for line in lines):
        raise SystemExit(f"Invalid Venus dump or ROM overflow for {source}:\n{result.stdout}")
    words = [line[2:].upper() for line in lines]
    print(f"{source}: {len(words)} words")
    words.extend(["00000013"] * (64 - len(words)))  # addi x0, x0, 0
    images[source.with_suffix(".hex")] = "\n".join(words) + "\n"
for target, image in images.items():
    target.write_text(image)
