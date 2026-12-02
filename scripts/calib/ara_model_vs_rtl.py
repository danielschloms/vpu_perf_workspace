#!/usr/bin/env python3
"""Side by side: AraModel debug dump (ARA_MODEL_TRACE) vs the RTL event trace, per vector instruction.

    ara_model_vs_rtl.py <test> <model_trace> [-n N]

Times are rebased to the first vector instruction's accept on each side.
Columns: acc / iss / end for RTL and model, then the differences (model - RTL).
"""
import argparse
import re
import subprocess
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve().parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("test"); ap.add_argument("model")
    ap.add_argument("-n", type=int, default=10**9)
    a = ap.parse_args()
    rtl = subprocess.run([sys.executable, str(HERE / "ara_atrace.py"), a.test],
                         capture_output=True, text=True).stdout.splitlines()
    mod = [l.split() for l in open(a.model)]
    r0 = m0 = None
    print(f"{'pc':8} {'insn':14} | {'RTL acc':>7} {'iss':>5} {'end':>5} | {'ETS acc':>7} {'iss':>5} {'end':>5} | d_acc d_end")
    for k, (r, m) in enumerate(zip(rtl, mod)):
        if k >= a.n:
            break
        f = r.split()
        pc, mn, acc = f[0], f[1], int(f[3])
        q = re.search(r"\s{2}q ([+-]\d+)", r)
        e = re.search(r" (?:L|sl|mk|ld|st) [+-]\d+\.\.([+-]\d+)", r)
        r_iss = acc + int(q.group(1)) if q else None
        r_end = acc + int(e.group(1)) if e else None
        d = dict(zip(m[0::2], m[1::2]))
        m_acc = int(d["acc"]); m_iss = int(d["iss"]) if "iss" in d else None
        m_end = int(d["end"]) if "end" in d else None
        if r0 is None:
            r0, m0 = acc, m_acc
        rel = lambda x, b: "" if x is None else str(x - b)
        da = (m_acc - m0) - (acc - r0)
        de = "" if (r_end is None or m_end is None) else str((m_end - m0) - (r_end - r0))
        print(f"{pc} {mn:14} | {acc - r0:7} {rel(r_iss, r0):>5} {rel(r_end, r0):>5} | "
              f"{m_acc - m0:7} {rel(m_iss, m0):>5} {rel(m_end, m0):>5} | {da:5} {de:>5}")


if __name__ == "__main__":
    main()
