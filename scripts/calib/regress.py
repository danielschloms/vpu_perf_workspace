"""Run ETISS vs RTL for all simple patterns (+ calibration patterns, edn) and print CPI error / ASD."""
import re, subprocess, sys, pathlib, concurrent.futures as cf
ROOT = pathlib.Path("/home/dschloms/projects/perf-est-v2")
VMODEL = ROOT / "rtl/vicuna2/build/cv32e40x/rv32im_zve32x_zvl128_vl32/verilated_model"
sys.path.insert(0, str(ROOT / "scripts/comparison"))
src = (ROOT / "scripts/comparison/runner.py").read_text()
simple = re.findall(r'"(\w+)"', src[src.index("SIMPLE_PATTERNS_TESTS = ["):src.index("]", src.index("SIMPLE_PATTERNS_TESTS = ["))])
simple += ["load_store_misaligned", "calib_widening", "calib_v2dep"] + [a for a in sys.argv[1:] if a.startswith("calib_")]
targets = [(t, "simple-patterns") for t in dict.fromkeys(simple)] + [("edn", "embench_iot")]
def run(ts):
    t, suite = ts
    bdir = ROOT / "programs/build/src" / ("simple-patterns" if suite == "simple-patterns" else "embench-iot")
    vt = pathlib.Path(f"/mnt/traces_ram/verilator/{t}_Verilator_trace.txt")
    if not vt.exists():
        subprocess.run([str(VMODEL), f"prog_{t}_verilator.txt", "1", "32", "4194304", "1", "1", f"{t}_verilator", "128", "0", "--itrace", str(vt)], cwd=bdir, capture_output=True, timeout=600)
    out = subprocess.run([sys.executable, "runner.py", "--suite", suite, "-t", t, "--no-build", "--keep-traces"], cwd=ROOT / "scripts/comparison", capture_output=True, text=True).stdout
    out = re.sub(r"\x1b\[[0-9;]*m", "", out)
    m = re.search(r"CPI Error (-?[\d.]+)% \| ASD (\d+)", out)
    return t, (float(m.group(1)), int(m.group(2))) if m else None
with cf.ThreadPoolExecutor(1) as ex:
    res = dict(ex.map(run, targets))
tot = 0
for t, _ in targets:
    r = res[t]
    print(f"{t:26s} " + (f"CPI err {r[0]:+8.3f}%  ASD {r[1]:6d}" if r else "FAILED"))
    tot += r[1] if r else 0
print(f"{'total ASD':26s} {tot}")
