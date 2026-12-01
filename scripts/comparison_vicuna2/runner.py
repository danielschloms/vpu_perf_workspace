#!/usr/bin/env python3
"""ETISS vs Verilator RTL comparison, one target at a time, with traces in tmpfs.

For each (target, HW config):
  1. run ETISS (perf estimator + assembly trace into tmpfs),
  2. run the Verilator model, only if its itrace does not exist yet
     (or with --rerun-verilator); the RTL is deterministic, so the trace is
     reused across model iterations,
  3. compare per instruction (fastcomparison) and print CPI error, ASD and the
     vector instruction statistics per unit.

Traces go to --trace-root (default /mnt/traces_ram), which must be a tmpfs
(see setup-runner.sh):
    <root>/etiss/<t>_etiss/            raw ETISS output
    <root>/verilator/<t>_Verilator_trace.txt
    <root>/match/<t>_<vlen>x<vlane>_match.txt

Usage:
    python3 runner.py                                  # all Embench targets
    python3 runner.py --suite simple-patterns -t crit_toy --no-build --keep-traces
    python3 runner.py --hw-config 128,32 --dry-run
"""

import argparse
import os
import pathlib
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass

import fastcomparison
import paths
from util import check_path, error, info, success, warn

# --------------------------------------------------------------------------
# Configuration
# --------------------------------------------------------------------------
SCALAR_CORE = os.environ.get("SCALAR_CORE", "cv32e40x")

# Logical suite name -> build subdirectory under <repo>/programs/build/src/.
SUITE_DIR_NAMES = {
    "embench_iot": "embench-iot",
    "mlperftiny": "tiny",
    "simple-patterns": "simple-patterns",
}

DEFAULT_HW_CONFIGS = [(128, 32)]  # (VLEN, VLANE_WIDTH)

ETISS_TRACE_ROTATE_BYTES = 0x10000

# The cv32a60x model records physical PCs (DRAM base 0x80000000); objdump
# addresses are logical. Verilator itrace PC = logical + this offset.
VERILATOR_ADDR_OFFSET = int(os.environ.get("VERILATOR_ADDR_OFFSET", "0x80000000"), 0)

MAX_TRACE_LINES_DIAG = 20  # raw trace lines shown on a parse failure

EMBENCH_IOT_TESTS = [
    "aha-mont64",
    "edn",
    "md5sum",
    "nsichneu",
    "sglib-combined",
    "tarfind",
    "xgboost",
    "crc32",
    "huffbench",
    "slre",
    "ud",
    "depthconv",
    "matmult-int",
    # "statemate",
    "wikisort",
    "qrduino",
    "picojpeg",
    "nettle-sha256",
    "nettle-aes",
]

# Pure-ASM vector patterns. load_div_vv_store / load_div_vx_store are excluded:
# the RTL deadlocks on vdiv.vv.
# NOTE: scripts/calib/regress.py parses this list textually; keep the format.
SIMPLE_PATTERNS_TESTS = [
    "crit_toy",
    "load_alu_vv_store",
    "load_alu_vx_store",
    "load_macc_vv_store",
    "load_mul_vv_store",
    "load_red_store",
    "load_store",
    "loadstores",
    "store_unpack_interleave",
    "vmv_red_vmv",
    "vmv_v_i_store",
    "vmv_x_s_store",
    "vmacc_inplace_ilp",
    "vsext_fanout_ilp",
    "branch",
    "load_pair_store",
    "load_vmvnr_store",
    "load_seg_unit",
    "load_stride_store",
    "load_idx_store",
    "load_mask_elemwise",
    "load_sld_store",
    "load_gather_store",
]


@dataclass
class Config:
    arch: str = "rv32im_zve32x"
    suite: str = "embench_iot"
    trace_root: pathlib.Path = pathlib.Path("/mnt/traces_ram")
    keep_traces: bool = False
    dry_run: bool = False
    rerun_verilator: bool = False
    mem_ports: int = 1
    mem_w: int = 32
    mem_sz: int = 4194304
    mem_latency: int = 1
    extra_cycles: int = 1

    @property
    def suite_dir(self) -> pathlib.Path:
        return paths.TEST_BUILD_BASE_DIR / "src" / SUITE_DIR_NAMES.get(self.suite, self.suite)

    @property
    def default_targets(self) -> list[str]:
        return SIMPLE_PATTERNS_TESTS if self.suite == "simple-patterns" else EMBENCH_IOT_TESTS


# --------------------------------------------------------------------------
# Paths
# --------------------------------------------------------------------------
def etiss_binary() -> pathlib.Path:
    return paths.PERFSIM_PRJ_SRC / "etiss-perf-sim/etiss/build/bin/bare_etiss_processor"


def etiss_base_ini() -> pathlib.Path:
    return paths.PROJECT_ROOT_DIR / "programs/runtime/etiss/ini/etiss.ini"


def verilator_binary(arch: str, vlen: int, vlane: int) -> pathlib.Path:
    """<rtl>/build/<core>/<arch>_zvl<vlen>_vl<vlane>/verilated_model (glob fallback)."""
    core_dir = paths.VERILATOR_PRJ_SRC / "build" / SCALAR_CORE
    model = core_dir / f"{arch}_zvl{vlen}_vl{vlane}" / "verilated_model"
    if not model.exists():
        cands = list(core_dir.glob(f"*zvl{vlen}_vl{vlane}*/verilated_model"))
        if cands:
            model = cands[0]
    return model


@dataclass
class TargetFiles:
    etiss_elf: pathlib.Path
    etiss_dump: pathlib.Path
    verilator_dump: pathlib.Path
    verilator_prog: pathlib.Path
    etiss_dir: pathlib.Path
    verilator_trace: pathlib.Path
    match: pathlib.Path

    @classmethod
    def of(cls, cfg: Config, target: str, vlen: int, vlane: int) -> "TargetFiles":
        d, root = cfg.suite_dir, cfg.trace_root
        return cls(
            etiss_elf=d / f"{target}_etiss",  # no .elf suffix in this repo
            etiss_dump=d / f"{target}_etiss_dump.txt",
            verilator_dump=d / f"{target}_verilator_dump.txt",
            verilator_prog=d / f"prog_{target}_verilator.txt",
            etiss_dir=root / "etiss" / f"{target}_etiss",
            verilator_trace=root / "verilator" / f"{target}_Verilator_trace.txt",
            match=root / "match" / f"{target}_{vlen}x{vlane}_match.txt",
        )


# --------------------------------------------------------------------------
# tmpfs
# --------------------------------------------------------------------------
def fs_type(path: pathlib.Path) -> str:
    try:
        return subprocess.run(
            ["stat", "-f", "-c", "%T", str(path)], capture_output=True, text=True, check=True
        ).stdout.strip()
    except Exception:
        return "?"


def ensure_trace_root(trace_root: pathlib.Path) -> None:
    try:
        trace_root.mkdir(parents=True, exist_ok=True)
    except OSError as exc:
        error("ensure_trace_root", f"Cannot create {trace_root}: {exc}")
        sys.exit(1)
    ftype = fs_type(trace_root)
    if ftype != "tmpfs":
        warn(
            "ensure_trace_root",
            f"{trace_root} is on a '{ftype}' filesystem, NOT tmpfs; traces would hit "
            f"the disk. Create the tmpfs with {pathlib.Path(__file__).with_name('setup-runner.sh')}",
        )
        sys.exit(1)
    info("ensure_trace_root", f"Trace root is tmpfs: {trace_root}")


def natural_key(name: str):
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", name)]


# --------------------------------------------------------------------------
# Simulator commands
# --------------------------------------------------------------------------
def write_etiss_dyn_ini(trace_dir: pathlib.Path, vlen: int, target: str) -> pathlib.Path:
    """Temporary dyn.ini that points the perf-estimator and trace printer at tmpfs."""
    trace_dir.mkdir(parents=True, exist_ok=True)
    ini = trace_dir / f"dyn_{target}_zvl{vlen}.ini"
    ini.write_text(
        "[Plugin PerformanceEstimatorPlugin]\n"
        f"plugin.perfEst.uArch=Vicuna_zvl{vlen}b\n"
        "plugin.perfEst.print=1\n"
        f"plugin.perfEst.printDir={trace_dir}\n"
        "\n"
        "[Plugin TracePrinterPlugin]\n"
        "plugin.tracePrinter.trace=AssemblyTrace\n"
        "plugin.tracePrinter.stream.toFile=1\n"
        f"plugin.tracePrinter.stream.fileName={target}_etiss_trace\n"
        f"plugin.tracePrinter.stream.rotateSize={ETISS_TRACE_ROTATE_BYTES:#x}\n"
        f"plugin.tracePrinter.stream.outDir={trace_dir}\n",
        encoding="utf-8",
    )
    return ini


def etiss_cmd(f: TargetFiles, target: str, vlen: int) -> list[str]:
    return [
        str(etiss_binary()),
        f"-i{etiss_base_ini()}",
        f"-i{write_etiss_dyn_ini(f.etiss_dir, vlen, target)}",
        f"--vp.elf_file={f.etiss_elf}",
        f"--arch.cpu=RV32IMACFDV_zvl{vlen}b",
    ]


def verilator_cmd(cfg: Config, f: TargetFiles, target: str, vlen: int, vlane: int) -> list[str]:
    return [
        str(verilator_binary(cfg.arch, vlen, vlane)),
        str(f.verilator_prog),
        str(cfg.mem_ports),
        str(cfg.mem_w),
        str(cfg.mem_sz),
        str(cfg.mem_latency),
        str(cfg.extra_cycles),
        f"{target}_verilator",  # TEST_NAME
        str(vlen),  # VREG_W
        "0",  # NUM_TEST_CASES
        "--itrace",
        str(f.verilator_trace),
    ]


def run_simulator(name: str, cmd: list[str], cwd: pathlib.Path, extra_env: dict | None = None) -> bool:
    info(f"run {name}", " ".join(cmd))
    env = {**os.environ, **(extra_env or {})}
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, env=env, cwd=str(cwd))
    except FileNotFoundError as exc:
        error(f"run {name}", f"binary not found: {exc}")
        return False
    if proc.returncode != 0:
        error(f"run {name}", f"exited {proc.returncode}")
        if proc.stderr.strip():
            error(f"run {name}", proc.stderr.strip().splitlines()[-1])
        return False
    return True


def combine_etiss_traces(trace_dir: pathlib.Path, target: str, root: pathlib.Path) -> tuple:
    """Concatenate the rotated ETISS timing CSVs and assembly traces."""
    timing_files = sorted(trace_dir.glob("Vicuna*_timing_*"), key=lambda p: natural_key(p.name))
    # Only the AssemblyTrace; the perf-estimator's Vicuna*_trace_*.csv is not parsed.
    asm_files = sorted(trace_dir.glob(f"{target}_etiss_trace*.txt"), key=lambda p: natural_key(p.name))

    timing_out = root / f"{target}_etiss_timing.csv"
    trace_out = root / f"{target}_etiss_trace.txt"
    with timing_out.open("w", encoding="utf-8") as out:
        for f in timing_files:
            out.write(f.read_text(encoding="utf-8"))
    with trace_out.open("w", encoding="utf-8") as out:
        for f in asm_files:
            for line in f.read_text(encoding="utf-8").splitlines():
                if line.startswith("0x"):
                    out.write(line + "\n")
    info("combine_etiss_traces", f"timing files={len(timing_files)} asm files={len(asm_files)}")
    return timing_out, trace_out


# --------------------------------------------------------------------------
# One target
# --------------------------------------------------------------------------
def compare_target(cfg: Config, target: str, vlen: int, vlane: int) -> bool:
    fname = f"compare {target}@{vlen}x{vlane}"
    f = TargetFiles.of(cfg, target, vlen, vlane)
    e_cmd = etiss_cmd(f, target, vlen)
    v_cmd = verilator_cmd(cfg, f, target, vlen, vlane)
    run_verilator = cfg.rerun_verilator or not f.verilator_trace.exists()

    if cfg.dry_run:
        info(fname, "(dry-run) ETISS: " + " ".join(e_cmd))
        info(fname, f"(dry-run) VERILATOR{'' if run_verilator else ' (skipped, trace exists)'}: " + " ".join(v_cmd))
        return True

    for p in (f.etiss_dump, f.verilator_dump, f.verilator_prog, etiss_binary()):
        check_path(p)
    if run_verilator:
        check_path(verilator_binary(cfg.arch, vlen, vlane))
    # The model opens --itrace directly; a missing parent dir means no trace.
    f.verilator_trace.parent.mkdir(parents=True, exist_ok=True)
    f.match.parent.mkdir(parents=True, exist_ok=True)

    # Scratch CWD under tmpfs: the cv32a60x RTL $fopens trace_hart_<id>.dasm into the CWD.
    run_cwd = cfg.trace_root / "run_cwd"
    run_cwd.mkdir(parents=True, exist_ok=True)

    ok = run_simulator("etiss", e_cmd, run_cwd, {"VLEN": str(vlen), "VLANE_WIDTH": str(vlane)})
    if ok and run_verilator:
        ok = run_simulator("verilator", v_cmd, run_cwd)
    elif ok:
        info(fname, f"reusing {f.verilator_trace}")
    if not ok:
        shutil.rmtree(run_cwd, ignore_errors=True)
        return False

    etiss_timing, etiss_trace = combine_etiss_traces(f.etiss_dir, target, cfg.trace_root)

    info(fname, "Comparing...")
    result, ok = None, False
    try:
        result, ok = fastcomparison.compare_fast(
            f.etiss_dump,
            f.verilator_dump,
            etiss_timing,
            etiss_trace,
            f.verilator_trace,
            f.match,
            verilator_addr_offset=VERILATOR_ADDR_OFFSET,
        )
    except fastcomparison.ParseException as exc:
        error(fname, f"Parse failure: {exc}")
        for path in (etiss_timing, etiss_trace, f.verilator_trace):
            if path.exists():
                with path.open(encoding="utf-8", errors="replace") as fh:
                    head = [next(fh, "").rstrip() for _ in range(MAX_TRACE_LINES_DIAG)]
                error(fname, f"First lines of {path.name}: {head}")
    except Exception as exc:  # noqa: BLE001 - report and continue with the next target
        error(fname, f"comparison error: {exc}")

    if ok and result is not None:
        result.printout(target)
    else:
        ok = False
        error(fname, "comparison failed")

    if not cfg.keep_traces:
        shutil.rmtree(f.etiss_dir, ignore_errors=True)
        for tmp in (etiss_timing, etiss_trace, f.verilator_trace, f.match):
            tmp.unlink(missing_ok=True)
    shutil.rmtree(run_cwd, ignore_errors=True)
    return ok


# --------------------------------------------------------------------------
# Build
# --------------------------------------------------------------------------
def is_suite_built(cfg: Config) -> bool:
    """Any objdump *_dump.txt means the build finished its POST_BUILD steps."""
    return cfg.suite_dir.exists() and any(cfg.suite_dir.glob("*_dump.txt"))


def build_suite(cfg: Config) -> bool:
    script = pathlib.Path(__file__).parent.parent / "build_programs.sh"
    if not script.exists():
        error("build", f"build helper not found ({script})")
        return False
    info("build", f"Building {cfg.suite} via {script} ...")
    proc = subprocess.run([str(script), "--mlperftiny", "--scalar-core", SCALAR_CORE])
    if proc.returncode != 0:
        error("build", f"build_programs.sh failed with code {proc.returncode}")
        return False
    if not is_suite_built(cfg):
        error("build", "build reported success but artifacts missing")
        return False
    return True


def ensure_suite_built(cfg: Config, rebuild: bool, no_build: bool) -> bool:
    if not rebuild and is_suite_built(cfg):
        info("build", f"{cfg.suite} already built")
        return True
    if no_build:
        error("build", f"{cfg.suite} not built and --no-build set")
        return False
    if cfg.dry_run:
        info("build", f"(dry-run) would build {cfg.suite}")
        return True
    return build_suite(cfg)


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------
def parse_hw_configs(values) -> list[tuple[int, int]]:
    parsed = []
    for v in values:
        try:
            vlen, vlane = (int(x) for x in v.split(","))
        except ValueError:
            error("parse_hw_configs", f"bad --hw-config '{v}' (expect VLEN,VLANE_WIDTH)")
            sys.exit(1)
        parsed.append((vlen, vlane))
    return parsed


def parse_args() -> argparse.Namespace:
    d = Config()
    p = argparse.ArgumentParser(description="ETISS vs Verilator comparison (tmpfs traces).")
    p.add_argument("--arch", default=d.arch)
    p.add_argument("--suite", default=d.suite, help="embench_iot | simple-patterns | mlperftiny")
    p.add_argument("--hw-config", action="append", dest="hw_configs", help="VLEN,VLANE_WIDTH (repeatable). Default 128,32")
    p.add_argument("-t", "--target", action="append", help="target (repeatable)")
    p.add_argument("--trace-root", default=str(d.trace_root), help="tmpfs mount root")
    p.add_argument("--keep-traces", action="store_true", help="don't delete tmpfs traces")
    p.add_argument("--dry-run", action="store_true", help="print commands, don't run")
    p.add_argument("--rerun-verilator", action="store_true", help="run Verilator even if its trace exists")
    p.add_argument("--mem-ports", type=int, default=d.mem_ports)
    p.add_argument("--mem-w", type=int, default=d.mem_w)
    p.add_argument("--mem-latency", type=int, default=d.mem_latency)
    g = p.add_mutually_exclusive_group()
    g.add_argument("--rebuild", action="store_true", help="always (re)build the suite")
    g.add_argument("--no-build", action="store_true", help="never build; fail if the suite is not built")
    return p.parse_args()


def main() -> None:
    args = parse_args()
    cfg = Config(
        arch=args.arch,
        suite=args.suite,
        trace_root=pathlib.Path(args.trace_root).resolve(),
        keep_traces=args.keep_traces,
        dry_run=args.dry_run,
        rerun_verilator=args.rerun_verilator,
        mem_ports=args.mem_ports,
        mem_w=args.mem_w,
        mem_latency=args.mem_latency,
    )
    configs = parse_hw_configs(args.hw_configs) if args.hw_configs else DEFAULT_HW_CONFIGS
    targets = args.target or cfg.default_targets

    ensure_trace_root(cfg.trace_root)

    ok_total = True
    for vlen, vlane in configs:
        info("runner", f"HW config zvl{vlen}b / vlane{vlane} ({len(targets)} targets)")
        if not ensure_suite_built(cfg, rebuild=args.rebuild, no_build=args.no_build):
            warn("runner", f"skipping {cfg.suite} @ zvl{vlen}b/vlane{vlane}: build failed")
            ok_total = False
            continue
        for target in targets:
            success("runner", f"=== {target} @ zvl{vlen}b / vlane{vlane} ===")
            ok = compare_target(cfg, target, vlen, vlane)
            ok_total &= ok
            if not ok:
                warn("runner", f"{target} failed")

    match_dir = cfg.trace_root / "match"
    if not cfg.keep_traces and match_dir.exists():
        try:
            match_dir.rmdir()  # only if empty
        except OSError:
            pass

    if ok_total:
        success("runner", "All comparisons completed")
    else:
        sys.exit(1)


if __name__ == "__main__":
    main()
