"""Run ETISS vs existing RTL traces for all embench benchmarks; print CPI error / ASD."""
import re, subprocess, sys, pathlib
ROOT = pathlib.Path("/home/dschloms/projects/perf-est-v2")
names = sorted(p.name[:-len("_Verilator_trace.txt")] for p in pathlib.Path("/mnt/traces_ram/verilator").glob("*_Verilator_trace.txt"))
bdir = ROOT / "programs/build/src/embench-iot"
names = [n for n in names if (bdir / f"{n}_etiss_dump.txt").exists() or (bdir / f"{n}_etiss").exists()]
for t in names:
    out = subprocess.run([sys.executable, "runner.py", "-t", t, "--no-build", "--keep-traces"], cwd=ROOT / "scripts/comparison", capture_output=True, text=True).stdout
    out = re.sub(r"\x1b\[[0-9;]*m", "", out)
    m = re.search(r"CPI ETISS ([\d.]+) \| CPI RTL ([\d.]+) \| CPI Error (-?[\d.]+)% \| ASD (\d+)", out)
    print(f"{t:18s} " + (f"CPI E {m.group(1)}  R {m.group(2)}  err {float(m.group(3)):+7.3f}%  ASD {int(m.group(4)):7d}" if m else "FAILED"), flush=True)
