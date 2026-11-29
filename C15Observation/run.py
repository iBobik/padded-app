"""Build and open the standalone, fixture-only walkthrough."""
import subprocess
import sys
import tempfile
from pathlib import Path


def main():
    source = Path(__file__).with_name("Observation.swift").resolve()
    with tempfile.TemporaryDirectory(prefix="C15Observation-") as scratch:
        executable = Path(scratch) / "C15Walkthrough"
        subprocess.run(["xcrun", "swiftc", "-module-cache-path",
                        str(Path(scratch) / "modules"), str(source),
                        "-o", str(executable)], cwd=scratch, check=True)
        return subprocess.run([str(executable), *sys.argv[1:]], cwd=scratch).returncode


if __name__ == "__main__":
    sys.exit(main())
