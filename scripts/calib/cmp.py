"""cmp.py <target> [--suite simple-patterns] [--all] [--rerun-etiss]

Per instruction: cycles until the next instruction retires (ETISS EX_stg delta
vs. RTL retire delta), next to the disassembly. Runs Verilator only if its
trace does not exist yet; runs ETISS (via runner.py) unless --no-etiss.
"""
import argparse
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path("/home/dschloms/projects/perf-est-v2")
TRACES = pathlib.Path("/mnt/traces_ram")
VMODEL = ROOT / "rtl/vicuna2/build/cv32e40x/rv32im_zve32x_zvl128_vl32/verilated_model"

ap = argparse.ArgumentParser()
ap.add_argument("target")
ap.add_argument("--suite", default="simple-patterns")
ap.add_argument("--all", action="store_true", help="also print scalar instructions")
ap.add_argument("--no-etiss", action="store_true")
ap.add_argument("--only-diff", action="store_true")
args = ap.parse_args()
t = args.target
suite_dir = "simple-patterns" if args.suite == "simple-patterns" else "embench-iot"
bdir = ROOT / "programs/build/src" / suite_dir

vtrace = TRACES / "verilator" / f"{t}_Verilator_trace.txt"
if not vtrace.exists():
    subprocess.run([str(VMODEL), f"prog_{t}_verilator.txt", "1", "32", "4194304", "1", "1",
                    f"{t}_verilator", "128", "0", "--itrace", str(vtrace)],
                   cwd=bdir, check=True, capture_output=True)
if not args.no_etiss:
    suite_arg = ["--suite", args.suite] if args.suite == "simple-patterns" else []
    out = subprocess.run([sys.executable, "runner.py", *suite_arg, "-t", t, "--no-build", "--keep-traces"],
                         cwd=ROOT / "scripts/comparison", capture_output=True, text=True).stdout
    for line in out.splitlines():
        if "CPI" in line:
            print(re.sub(r"\x1b\[[0-9;]*m", "", line).strip())

asm = {}
for line in open(bdir / f"{t}_etiss_dump.txt"):
    m = re.match(r"\s*([0-9a-f]+):\s+[0-9a-f]+\s+(.*)", line)
    if m:
        asm[int(m.group(1), 16)] = re.sub(r"\s+", " ", m.group(2).split("#")[0].strip())

rows = []
for line in open(TRACES / "match" / f"{t}_128x32_match.txt"):
    f = [x.strip() for x in line.split("|")]
    if len(f) > 6 and f[4].startswith("dE"):
        rows.append((int(f[0], 16), int(f[4].split(":")[1]), int(f[5].split(":")[1])))

total = 0
for i, (pc, _, _) in enumerate(rows[:-1]):
    a = asm.get(pc, "?")
    de, dv = rows[i + 1][1], rows[i + 1][2]
    total += abs(de - dv)
    if not args.all and not a.startswith("v"):
        continue
    if args.only_diff and de == dv:
        continue
    print(f"{pc:08x} {a:40s} E {de:3d}  R {dv:3d}  {de - dv:+d}")
print("sum |diff|:", total)
