#!/usr/bin/env python3
"""One-shot ETISS vs RTL comparison of Embench on Vicuna2 and Ara, with a summary table.

Runs scripts/comparison_vicuna2/runner.py and scripts/comparison_ara/runner.py once per
benchmark (sequentially: the runners share the tmpfs trace root), parses their result
lines and writes

    scripts/results/embench_<date>.md   Markdown table + per-platform summary
    scripts/results/embench_<date>.csv  one row per (platform, benchmark)

Usage:
    python3 scripts/compare_all.py                       # both platforms, all Embench
    python3 scripts/compare_all.py --platform ara -t edn -t crc32
    python3 scripts/compare_all.py --rerun-verilator     # regenerate the RTL traces too

Prerequisites (built beforehand): ETISS with the Vicuna_zvl128b and Ara_zvl2048b models,
programs/build (Vicuna2) and programs/build-ara (Ara), both Verilator models.
RTL traces are kept in /mnt/traces_ram and reused unless --rerun-verilator.
"""
import argparse
import csv
import datetime
import pathlib
import re
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parents[1]
RUNNERS = {
    "vicuna2": (ROOT / "scripts/comparison_vicuna2", ["--no-build"]),
    "ara": (ROOT / "scripts/comparison_ara", []),
}
EMBENCH = [
    "aha-mont64", "crc32", "depthconv", "edn", "huffbench", "matmult-int", "md5sum",
    "nettle-aes", "nettle-sha256", "nsichneu", "picojpeg", "qrduino", "sglib-combined",
    "slre", "tarfind", "ud", "wikisort", "xgboost",
]
COLUMNS = ["platform", "benchmark", "status", "instrs", "cpi_etiss", "cpi_rtl", "cpi_err_pct",
           "asd", "adi", "vec_pct", "vec_asd_pct", "desync_pairs", "time_s"]

RE_CPI = re.compile(r"CPI ETISS ([\d.]+) \| CPI RTL ([\d.]+) \| CPI Error (-?[\d.]+)% \| ASD (\d+) \| ADI ([\d.]+)")
RE_VEC = re.compile(r"Vector instrs (\d+)(?: \(([\d.]+)% of (\d+)\) \| vector ASD (\d+) of (\d+))?")
RE_DESYNC = re.compile(r"DESYNC: .* (\d+) of (\d+) pairs differ")


def run_one(platform: str, bench: str, rerun: bool) -> dict:
    cwd, extra = RUNNERS[platform]
    cmd = [sys.executable, "runner.py", "-t", bench, "--keep-traces", *extra]
    if rerun:
        cmd.append("--rerun-verilator")
    t0 = time.time()
    out = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True).stdout
    out = re.sub(r"\x1b\[[0-9;]*m", "", out)
    row = {"platform": platform, "benchmark": bench, "time_s": round(time.time() - t0)}
    m = RE_CPI.search(out)
    if not m:
        return {**row, "status": "failed"}
    row.update(cpi_etiss=float(m[1]), cpi_rtl=float(m[2]), cpi_err_pct=float(m[3]),
               asd=int(m[4]), adi=float(m[5]), status="ok")
    v = RE_VEC.search(out)
    if v and v[2]:
        row.update(vec_pct=float(v[2]), instrs=int(v[3]),
                   vec_asd_pct=round(100 * int(v[4]) / int(v[5]), 1) if int(v[5]) else 0.0)
    elif v:
        row.update(vec_pct=0.0, vec_asd_pct=0.0)
    d = RE_DESYNC.search(out)
    if d:
        row.update(desync_pairs=int(d[1]), instrs=int(d[2]), status="desync")
    return row


def fmt(v, spec=""):
    return "" if v is None or v == "" else format(v, spec)


def write_outputs(rows: list[dict], out_dir: pathlib.Path) -> pathlib.Path:
    out_dir.mkdir(parents=True, exist_ok=True)
    stem = out_dir / f"embench_{datetime.date.today().isoformat()}"
    with open(stem.with_suffix(".csv"), "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=COLUMNS)
        w.writeheader()
        w.writerows({k: r.get(k, "") for k in COLUMNS} for r in rows)

    md = [f"# Embench: ETISS vs RTL ({datetime.datetime.now():%Y-%m-%d %H:%M})", "",
          "CPI error = CPI_ETISS / CPI_RTL - 1. ASD = sum over instructions of |dE - dV|, ADI = ASD per "
          "instruction. *desync*: ETISS and RTL executed different instructions, ASD/CPI unreliable.", ""]
    for platform in dict.fromkeys(r["platform"] for r in rows):
        prs = [r for r in rows if r["platform"] == platform]
        md += [f"## {platform}", "",
               "| Benchmark | Status | Instrs | CPI ETISS | CPI RTL | CPI error | ASD | ADI | Vector instrs | Vector share of ASD |",
               "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|"]
        for r in prs:
            md.append(f"| {r['benchmark']} | {r['status']} | {fmt(r.get('instrs'))} | {fmt(r.get('cpi_etiss'), '.4f')} | "
                      f"{fmt(r.get('cpi_rtl'), '.4f')} | {fmt(r.get('cpi_err_pct'), '+.2f')}{'%' if 'cpi_err_pct' in r else ''} | "
                      f"{fmt(r.get('asd'))} | {fmt(r.get('adi'), '.4f')} | "
                      f"{fmt(r.get('vec_pct'), '.1f')}{'%' if 'vec_pct' in r else ''} | "
                      f"{fmt(r.get('vec_asd_pct'), '.1f')}{'%' if 'vec_asd_pct' in r else ''} |")
        ok = [r for r in prs if r["status"] == "ok"]
        if ok:
            mean_abs = sum(abs(r["cpi_err_pct"]) for r in ok) / len(ok)
            worst = max(ok, key=lambda r: abs(r["cpi_err_pct"]))
            exact = sum(r["asd"] == 0 for r in ok)
            md += ["", f"**Summary** ({len(ok)} of {len(prs)} valid): mean |CPI error| **{mean_abs:.2f}%**, "
                       f"max {worst['cpi_err_pct']:+.2f}% ({worst['benchmark']}), "
                       f"total ASD {sum(r['asd'] for r in ok)}, cycle-exact (ASD 0): {exact}."]
        bad = [f"{r['benchmark']} ({r['status']})" for r in prs if r["status"] != "ok"]
        if bad:
            md.append(f"Not valid: {', '.join(bad)}.")
        md.append("")
    path = stem.with_suffix(".md")
    path.write_text("\n".join(md))
    return path


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--platform", action="append", choices=list(RUNNERS), help="default: both")
    ap.add_argument("-t", "--target", action="append", help="benchmark (repeatable), default: all Embench")
    ap.add_argument("--rerun-verilator", action="store_true", help="regenerate the RTL traces")
    ap.add_argument("--out", default=str(ROOT / "scripts/results"))
    args = ap.parse_args()

    rows = []
    for platform in args.platform or list(RUNNERS):
        for bench in args.target or EMBENCH:
            r = run_one(platform, bench, args.rerun_verilator)
            rows.append(r)
            print(f"{platform:8s} {bench:15s} {r['status']:7s} "
                  f"CPI err {fmt(r.get('cpi_err_pct'), '+8.2f'):>8s}%  ASD {fmt(r.get('asd')):>8s}  ({r['time_s']} s)",
                  flush=True)
    path = write_outputs(rows, pathlib.Path(args.out))
    print(f"\nwrote {path} and {path.with_suffix('.csv')}")


if __name__ == "__main__":
    main()
