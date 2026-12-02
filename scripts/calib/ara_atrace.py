#!/usr/bin/env python3
"""Per vector instruction timeline of the Ara RTL, from the runner's +itrace and +atrace logs.

    ara_atrace.py <test> [--suite simple-patterns|embench-iot] [--from PC] [-n N]

Reads /mnt/traces_ram/ara/<t>_Ara_trace.txt, <t>_Ara_atrace.txt and the RTL objdump.
One row per vector instruction, in commit order (cycles relative to 'acc'):

  pc mnemonic  acc  com=+c  [rs: N uops q@+x..+y end +z]  q=+x  <unit> +start..+end (busy)
    acc   the dispatcher accepted it from CVA6 (A)
    com   CVA6 committed it (itrace)
    rs    reshuffle uops injected for it (vslidedown vd==vs2 on the SLDU)
    q     the sequencer accepted it (Q); the next instruction's acc is >= q
    unit  L (lanes), ld, st, mk, sl: start/end on that unit (S/E), busy = end - start
  D[...] dispatcher states entered since the previous row (wait_idle, reshuffle).
"""
import argparse
import pathlib
import re
import sys
from collections import defaultdict

ROOT = pathlib.Path(__file__).resolve().parents[2]
PE_NAMES = {0: "L", 1: "L", 2: "ld", 3: "st", 4: "mk", 5: "sl"}
STATES = {0: "normal", 1: "wait_idle", 2: "wait_flush", 3: "reshuffle"}


def ara_ops():
    src = (ROOT / "rtl/ara/ara/hardware/include/ara_pkg.sv").read_text()
    i = src.index("    VADD, VSUB")
    body = re.sub(r"//.*", "", src[i:src.index("}", i)])
    return [n.strip() for n in body.split(",") if n.strip()]


def read_dump(path):
    insns = {}
    for line in open(path):
        m = re.match(r"\s+([0-9a-f]+):\s+([0-9a-f]+)\s+(\S+)", line)
        if m:
            insns[int(m.group(1), 16)] = (int(m.group(2), 16), m.group(3))
    return insns


def is_vector(word):
    op = word & 0x7F
    if op == 0x57:
        return True
    return op in (0x07, 0x27) and ((word >> 12) & 7) in (0, 5, 6, 7)


def is_mem(word):
    return word & 0x7F in (0x07, 0x27)


def is_vset(word):
    return word & 0x7F == 0x57 and (word >> 12) & 7 == 7


def is_vcsr(word):  # csrr* of vl/vtype/vstart/... go through Ara too
    return False


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("test")
    ap.add_argument("--suite", default=None)
    ap.add_argument("--trace-root", default="/mnt/traces_ram")
    ap.add_argument("--from", dest="pc_from", type=lambda s: int(s, 16))
    ap.add_argument("-n", type=int, default=10**9)
    a = ap.parse_args()

    t = a.test
    suite = a.suite or ("simple-patterns" if t.startswith("ara_") else "embench-iot")
    dump = ROOT / f"programs/build-ara/src/{suite}/{t}_verilator_dump.txt"
    itrace = pathlib.Path(a.trace_root) / "ara" / f"{t}_Ara_trace.txt"
    atrace = itrace.with_name(f"{t}_Ara_atrace.txt")
    ops = ara_ops()
    insns = read_dump(dump)

    commits = []
    for line in open(itrace):
        f = [x.strip() for x in line.split(",")]
        pc, cyc = int(f[0], 16), int(f[2])
        w = insns.get(pc)
        if w and is_vector(w[0]):
            commits.append((pc, cyc))

    accs, qs, ds = [], [], []
    # (pe, id) -> list of S / E cycles, paired by occurrence with the id's Q list
    s_ev, e_ev = defaultdict(list), defaultdict(list)
    q_by_id = defaultdict(list)
    for line in open(atrace):
        f = line.split()
        c, k = int(f[0]), f[1]
        if k == "A":
            accs.append(c)
        elif k == "Q":
            vid, op, vd, vs1, vs2, vl, sew, emul = map(int, f[2:])
            q = dict(c=c, id=vid, op=ops[op] if op < len(ops) else op, vd=vd, vs2=vs2, vl=vl,
                     sew=8 << sew, n=len(q_by_id[vid]))
            q["rs"] = q["op"] == "VSLIDEDOWN" and vd == vs2
            q_by_id[vid].append(q)
            qs.append(q)
        elif k == "D":
            ds.append((c, int(f[2])))
        elif k == "S":
            s_ev[(int(f[2]), int(f[3]))].append(c)
        elif k == "E":
            e_ev[(int(f[2]), int(f[3]))].append(c)

    def spans(q):
        out = {}
        for pe in range(6):
            ss, es = s_ev.get((pe, q["id"]), []), e_ev.get((pe, q["id"]), [])
            # pair: first S at/after Q, and the first E after that S
            s = next((x for x in ss if x >= q["c"]), None)
            if s is None or s > q["c"] + 2:
                continue
            e = next((x for x in es if x > s), None)
            n = PE_NAMES[pe]
            if n in out:
                e0 = out[n][1]
                out[n] = (min(out[n][0], s), max(e0, e) if (e and e0) else (e or e0))
            else:
                out[n] = (s, e)
        return out

    if len(accs) != len(commits):
        print(f"warning: {len(accs)} Ara accepts vs {len(commits)} vector commits", file=sys.stderr)

    mem_starts = {pe: sorted((c, v) for (p, v), cs in s_ev.items() if p == pe for c in cs) for pe in (2, 3)}
    used = set()
    qi = di = 0
    shown = 0
    active = a.pc_from is None
    for (pc, com), acc in zip(commits, accs):
        word, mn = insns[pc]
        active = active or pc == a.pc_from
        rs, own = [], None
        if not is_vset(word):
            while qi < len(qs) and qs[qi]["rs"]:
                rs.append(qs[qi]); qi += 1
            if qi < len(qs):
                own = qs[qi]; qi += 1
        dl = []
        while di < len(ds) and ds[di][0] <= com:
            dl.append(f"{STATES.get(ds[di][1], ds[di][1])}@{ds[di][0] - acc:+d}"); di += 1
        if not active or shown >= a.n:
            continue
        shown += 1
        row = f"{pc:08x} {mn:13} acc {acc:6} com {com - acc:+d}"
        if dl:
            row += "  D[" + " ".join(dl) + "]"
        if rs:
            ends = [spans(r).get("sl", (0, 0))[1] or 0 for r in rs]
            row += (f"  rs[{len(rs)} q {rs[0]['c'] - acc:+d}..{rs[-1]['c'] - acc:+d}"
                    f" end {max(ends) - acc:+d}]")
        if own and is_mem(word):
            # memory ops are issued to the unit first and accepted on the ack: take the
            # oldest unused start on the load/store PE at or before the accept
            pe = 3 if word & 0x7F == 0x27 else 2
            ss = [c for c, v in mem_starts[pe] if c <= acc + 1 and (c, v) not in used]
            if ss:
                c0 = ss[0]; v0 = next(v for c, v in mem_starts[pe] if c == c0)
                used.add((c0, v0))
                e0 = next((x for x in e_ev.get((pe, v0), []) if x > c0), None)
                row += (f"  iss {c0 - 1 - acc:+d} vl{own['vl']} e{own['sew']}  {PE_NAMES[pe]} "
                        f"{c0 - acc:+d}..{(e0 - acc) if e0 else '?':+} ({(e0 - c0) if e0 else '?'})")
        elif own:
            row += f"  q {own['c'] - acc:+d} vl{own['vl']} e{own['sew']}"
            for n, (s, e) in spans(own).items():
                row += f"  {n} {s - acc:+d}..{(e - acc) if e else '?':+} ({(e - s) if e else '?'})"
        print(row)


if __name__ == "__main__":
    main()
