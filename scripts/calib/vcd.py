"""vcd.py list <vcd> <regex>            : list signal paths
   vcd.py dump <vcd> <t0> <t1> <path>...: per-cycle values (rising clk) of signals"""
import re, sys

def header(fn):
    scope, sigs = [], {}
    with open(fn) as f:
        for line in f:
            t = line.split()
            if not t: continue
            if t[0] == "$scope": scope.append(t[2])
            elif t[0] == "$upscope": scope.pop()
            elif t[0] == "$var":
                sigs.setdefault(t[3], []).append(".".join(scope + [t[4]]))
            elif t[0] == "$enddefinitions": break
    return sigs

mode, fn = sys.argv[1], sys.argv[2]
sigs = header(fn)
if mode == "list":
    rx = re.compile(sys.argv[3])
    for code, paths in sigs.items():
        for p in paths:
            if rx.search(p): print(code, p)
    sys.exit()
t0, t1 = int(sys.argv[3]), int(sys.argv[4])
want = sys.argv[5:]
path2code = {p: c for c, ps in sigs.items() for p in ps}
codes = []
for w in want:
    m = [p for p in path2code if p.endswith(w)]
    if not m: sys.exit(f"no signal {w}")
    codes.append(path2code[sorted(m, key=len)[0]])
val = {c: "x" for c in set(codes)}
out = []
cur = None
def flush(t):
    if t is not None and t0 <= t <= t1:
        out.append((t, [val[x] for x in codes]))
with open(fn) as f:
    for line in f:
        if line.startswith("$enddefinitions"): break
    for line in f:
        line = line.strip()
        if not line: continue
        if line[0] == "#":
            flush(cur); cur = int(line[1:])
            if cur > t1: break
            continue
        if line[0] in "01xz":
            c, v = line[1:], line[0]
        elif line[0] == "b":
            v, c = line[1:].split()
        else:
            continue
        if c in val:
            val[c] = v
    else:
        flush(cur)
print("cyc  " + " | ".join(w.split(".")[-1] for w in want))
for cyc, vs in out:
    print(f"{cyc:5d} " + " | ".join((str(int(v, 2)) if set(v) <= {"0", "1"} else v) for v in vs))
