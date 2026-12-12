# SPDX-License-Identifier: Apache-2.0
"""Run one ACT ELF and decode Tartaruga's numeric console output."""

import os
import re
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory


def main(elf: Path) -> int:
    checkout = Path(__file__).resolve().parents[4]
    simulator = Path(os.environ.get("TARTARUGA_SIM", checkout / "obj_dir/Vtop")).resolve()
    if not simulator.is_file():
        print(f"Simulator not found: {simulator}. Build it in the Tartaruga checkout first.", file=sys.stderr)
        return 1

    pending = ""
    with (
        TemporaryDirectory(prefix="tartaruga-act-") as workdir,
        subprocess.Popen(
            [str(simulator), str(elf.resolve())],
            cwd=workdir,
            env={**os.environ, "GEN_TRACE": "0"},
            stdout=subprocess.PIPE,
            text=True,
        ) as process,
    ):
        assert process.stdout is not None
        for line in process.stdout:
            match = re.fullmatch(r"Output:\s+([0-9]{1,3})\s*", line)
            if match is not None and (value := int(match[1])) < 256:
                pending += chr(value)
                if value == 10:
                    print(pending, end="", flush=True)
                    pending = ""
            else:
                if pending:
                    print(pending, flush=True)
                    pending = ""
                print(line, end="", flush=True)
        if pending:
            print(pending, flush=True)
        returncode = process.wait()
    return returncode if returncode >= 0 else 128 - returncode


if __name__ == "__main__":
    sys.exit(main(Path(sys.argv[1])))
