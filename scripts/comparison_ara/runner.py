#!/usr/bin/env python3
"""ETISS vs Ara RTL (Verilator) comparison, one target at a time, traces in tmpfs.

Platform: CVA6 + Ara (2 lanes, VLEN 2048).
  - ETISS: arch RV64IMACFDV_zvl2048b with the Ara_zvl2048b perf model
    (etiss-pe/gen_ara.sh, then etiss-pe/etiss-perf-sim/rebuild.sh)
  - RTL:   rtl/ara/build/<config>/Vara_tb_verilator (scripts/build_ara_verilator.sh)
  - programs: programs/build-ara (cmake -DPLATFORM=ara, see programs/CMakeLists.txt)

For each target:
  1. run ETISS (perf estimator + assembly trace into tmpfs),
  2. run the Ara model with +itrace, only if its trace does not exist yet
     (or with --rerun-verilator),
  3. compare per instruction (comparison_vicuna2/fastcomparison.py) and print
     CPI error, ASD and the vector statistics.

Traces under --trace-root (default /mnt/traces_ram, must be tmpfs):
    <root>/etiss/<t>_etiss/  <root>/ara/<t>_Ara_trace.txt  <root>/match/<t>_ara_match.txt
    <root>/ara/<t>_Ara_atrace.txt: Ara event trace (scripts/calib/ara_atrace.py)

Usage:
    python3 runner.py --suite simple-patterns -t ara_alu --keep-traces
    python3 runner.py -t crc32 -t edn
"""

import argparse
import os
import pathlib
import re
import shutil
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent / "comparison_vicuna2"))
import fastcomparison  # noqa: E402
from util import check_path, error, info, success, warn  # noqa: E402

ARA_CONFIG = os.environ.get("ARA_CONFIG", "2_lanes")
VLEN = 2048
ETISS_ARCH = f"RV64IMACFDV_zvl{VLEN}b"
ETISS_UARCH = f"Ara_zvl{VLEN}b"
ETISS_TRACE_PRINTER = "AssemblyTrace_RV64V"
ETISS_TRACE_ROTATE_BYTES = 0x10000

ETISS_BIN = ROOT / "etiss-pe/etiss-perf-sim/etiss/build/bin/bare_etiss_processor"
ETISS_INI = ROOT / "programs/runtime/etiss/ini/etiss.ini"
ARA_BIN = ROOT / f"rtl/ara/build/{ARA_CONFIG}/Vara_tb_verilator"
PROGRAMS = ROOT / "programs/build-ara/src"
SUITE_DIRS = {"embench_iot": "embench-iot", "simple-patterns": "simple-patterns"}

EMBENCH_IOT_TESTS = [
    "aha-mont64", "edn", "md5sum", "nsichneu", "sglib-combined", "tarfind", "xgboost",
    "crc32", "huffbench", "slre", "ud", "depthconv", "matmult-int", "wikisort",
    "qrduino", "picojpeg", "nettle-sha256", "nettle-aes",
]
# RV64 patterns in programs/src/simple-patterns/src-ara/
SIMPLE_PATTERNS_TESTS = sorted(
    p.stem for p in (ROOT / "programs/src/simple-patterns/src-ara").glob("*.S"))


def natural_key(name: str):
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", name)]


def ensure_tmpfs(root: pathlib.Path) -> None:
    root.mkdir(parents=True, exist_ok=True)
    fs = subprocess.run(["stat", "-f", "-c", "%T", str(root)], capture_output=True, text=True).stdout.strip()
    if fs != "tmpfs":
        error("trace root", f"{root} is on '{fs}', not tmpfs (see comparison_vicuna2/setup-runner.sh)")
        sys.exit(1)


def run(name: str, cmd: list[str], cwd: pathlib.Path, env: dict | None = None) -> bool:
    info(f"run {name}", " ".join(cmd))
    proc = subprocess.run(cmd, capture_output=True, text=True, cwd=cwd, env={**os.environ, **(env or {})})
    if proc.returncode != 0:
        error(f"run {name}", f"exited {proc.returncode}: {(proc.stderr or proc.stdout).strip()[-300:]}")
        return False
    return True


def etiss_cmd(elf: pathlib.Path, trace_dir: pathlib.Path, target: str) -> list[str]:
    trace_dir.mkdir(parents=True, exist_ok=True)
    ini = trace_dir / f"dyn_{target}.ini"
    ini.write_text(
        "[Plugin PerformanceEstimatorPlugin]\n"
        f"plugin.perfEst.uArch={ETISS_UARCH}\n"
        "plugin.perfEst.print=1\n"
        f"plugin.perfEst.printDir={trace_dir}\n\n"
        "[Plugin TracePrinterPlugin]\n"
        f"plugin.tracePrinter.trace={ETISS_TRACE_PRINTER}\n"
        "plugin.tracePrinter.stream.toFile=1\n"
        f"plugin.tracePrinter.stream.fileName={target}_etiss_trace\n"
        f"plugin.tracePrinter.stream.rotateSize={ETISS_TRACE_ROTATE_BYTES:#x}\n"
        f"plugin.tracePrinter.stream.outDir={trace_dir}\n")
    return [str(ETISS_BIN), f"-i{ETISS_INI}", f"-i{ini}", f"--vp.elf_file={elf}", f"--arch.cpu={ETISS_ARCH}"]


def combine_etiss_traces(trace_dir: pathlib.Path, target: str, root: pathlib.Path):
    timing = sorted(trace_dir.glob(f"{ETISS_UARCH}_timing_*"), key=lambda p: natural_key(p.name))
    asm = sorted(trace_dir.glob(f"{target}_etiss_trace*.txt"), key=lambda p: natural_key(p.name))
    timing_out, trace_out = root / f"{target}_etiss_timing.csv", root / f"{target}_etiss_trace.txt"
    timing_out.write_text("".join(f.read_text() for f in timing))
    with trace_out.open("w") as out:
        for f in asm:
            out.writelines(l + "\n" for l in f.read_text().splitlines() if l.startswith("0x"))
    return timing_out, trace_out


def compare_target(args, target: str) -> bool:
    d = PROGRAMS / SUITE_DIRS[args.suite]
    root = pathlib.Path(args.trace_root)
    etiss_dir = root / "etiss" / f"{target}_etiss"
    ara_trace = root / "ara" / f"{target}_Ara_trace.txt"
    match = root / "match" / f"{target}_ara_match.txt"
    for p in (d / f"{target}_etiss", d / f"{target}_verilator", ETISS_BIN):
        check_path(p)
    ara_trace.parent.mkdir(parents=True, exist_ok=True)
    match.parent.mkdir(parents=True, exist_ok=True)
    cwd = root / "run_cwd"
    cwd.mkdir(parents=True, exist_ok=True)

    if not run("etiss", etiss_cmd(d / f"{target}_etiss", etiss_dir, target), cwd):
        return False
    rtl_elf = d / f"{target}_verilator"
    stale = ara_trace.exists() and ara_trace.stat().st_mtime < rtl_elf.stat().st_mtime
    if stale:
        warn(target, f"{ara_trace} is older than {rtl_elf.name}, rerunning the Ara model")
    if args.rerun_verilator or stale or not ara_trace.exists():
        check_path(ARA_BIN)
        if not run("ara", [str(ARA_BIN), "-l", f"ram,{d / f'{target}_verilator'},elf",
                           f"+itrace={ara_trace}",
                           f"+atrace={ara_trace.with_name(f'{target}_Ara_atrace.txt')}"], cwd):
            return False
    else:
        info(target, f"reusing {ara_trace}")

    timing, trace = combine_etiss_traces(etiss_dir, target, root)
    try:
        result, ok = fastcomparison.compare_fast(
            d / f"{target}_etiss_dump.txt", d / f"{target}_verilator_dump.txt",
            timing, trace, ara_trace, match, verilator_addr_offset=0, cycle_stage="COM_stage")
    except fastcomparison.ParseException as exc:
        error(target, f"parse failure: {exc}")
        result, ok = None, False
    if ok and result is not None:
        result.printout(target)
    else:
        error(target, "comparison failed")
        ok = False

    if not args.keep_traces:
        shutil.rmtree(etiss_dir, ignore_errors=True)
        for f in (timing, trace, ara_trace, match):
            f.unlink(missing_ok=True)
    shutil.rmtree(cwd, ignore_errors=True)
    return ok


def main() -> None:
    p = argparse.ArgumentParser(description="ETISS vs Ara RTL comparison (tmpfs traces).")
    p.add_argument("--suite", default="embench_iot", choices=list(SUITE_DIRS))
    p.add_argument("-t", "--target", action="append", help="target (repeatable)")
    p.add_argument("--trace-root", default="/mnt/traces_ram")
    p.add_argument("--keep-traces", action="store_true")
    p.add_argument("--rerun-verilator", action="store_true", help="run the Ara model even if its trace exists")
    p.add_argument("--no-build", action="store_true", help="accepted for compatibility (never builds)")
    args = p.parse_args()

    ensure_tmpfs(pathlib.Path(args.trace_root))
    targets = args.target or (SIMPLE_PATTERNS_TESTS if args.suite == "simple-patterns" else EMBENCH_IOT_TESTS)
    ok_all = True
    for t in targets:
        success("ara-runner", f"=== {t} ({ETISS_UARCH} vs Ara {ARA_CONFIG}) ===")
        ok = compare_target(args, t)
        ok_all &= ok
        if not ok:
            warn("ara-runner", f"{t} failed")
    if not ok_all:
        sys.exit(1)
    success("ara-runner", "All comparisons completed")


if __name__ == "__main__":
    main()
