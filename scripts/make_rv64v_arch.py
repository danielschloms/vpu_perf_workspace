#!/usr/bin/env python3
"""Build the ETISS arch RV64IMACFDV_zvl<VLEN>b from two generated archs.

M2-ISA-R's etiss_writer currently fails on this repo's CoreDSL (TypeError in
expr_simplifier), so the RV64 vector arch is assembled from:
  - ArchImpl/RV64IMACFD           (scalar RV64IMAFDC, generated)
  - ArchImpl/RV32IMACFDV_zvl128b  (vector instructions Zve32x/Zve32f/Zve64x, generated)

What V adds on top of RV64IMACFD (taken from the zvl128b vs. RV32IMACFD diff):
  - CPU struct: vector CSRs (vstart, vxsat, vxrm, vcsr, vl, vtype, vlenb) and V[32*VLEN/8]
  - reset: CSR pointers 8/9/10/15/3104/3105/3106, vtype.vill, vl = 0, vlenb = VLEN/8,
           mstatus.VS/FS on, misa.V
  - JIT: softvector headers/libraries; vector CSRs in the virtual struct
  - Funcs.h: softvector helper prototypes
  - the three vector instruction files

RV64 / ELEN=64 adaptations of the (RV32, Zve32) vector instruction code:
  - XLEN/FLEN argument of the softvector helpers 32 -> 64, next PC as 64-bit
  - vset{i}vl{i}: vill = bit 63, SEW=64 legal (only SEW>64 reserved),
                  LMUL=1/8 legal, 64-bit AVL

Usage: scripts/make_rv64v_arch.py [--vlen 2048]
"""
import argparse
import pathlib
import re
import shutil

ROOT = pathlib.Path(__file__).resolve().parents[1]
ARCH = ROOT / "etiss-pe/etiss-perf-sim/etiss/ArchImpl"
SCALAR, VECTOR = "RV64IMACFD", "RV32IMACFDV_zvl128b"
VECTOR_SETS = ["RVZve32x", "RVZve32f", "RVZve64x"]

ap = argparse.ArgumentParser()
ap.add_argument("--vlen", type=int, default=2048)
vlen = ap.parse_args().vlen
NEW = f"RV64IMACFDV_zvl{vlen}b"
new = NEW.lower()
src_s, src_v, dst = ARCH / SCALAR, ARCH / VECTOR, ARCH / NEW


def sub_exact(text, old, new_, count=None, what=""):
    n = text.count(old)
    if n == 0 or (count is not None and n != count):
        raise SystemExit(f"{what}: expected {count or '>0'} x {old!r}, found {n}")
    return text.replace(old, new_)


# 1. Scalar RV64 arch, renamed.
if dst.exists():
    shutil.rmtree(dst)
for f in src_s.rglob("*"):
    if f.is_dir():
        continue
    out = dst / f.relative_to(src_s).as_posix().replace(SCALAR, NEW)
    out.parent.mkdir(parents=True, exist_ok=True)
    text = f.read_text()
    out.write_text(text.replace(SCALAR, NEW).replace(SCALAR.lower(), new))

# 2. Vector instruction files, adapted to RV64 / ELEN=64.
for iset in VECTOR_SETS:
    t = (src_v / f"{VECTOR}_{iset}Instr.cpp").read_text()
    t = t.replace(VECTOR, NEW).replace(VECTOR.lower(), new)
    t = t.replace("(etiss_uint32)((ic.current_address_", "(etiss_uint64)((ic.current_address_")
    t = t.replace('_vl, 32ULL);', '_vl, 64ULL);')                      # XLEN / FLEN
    t = t.replace('_vl, 32ULL, _rounding_mode);', '_vl, 64ULL, _rounding_mode);')
    if iset == "RVZve32x":                                             # vset{i}vl{i}
        t = sub_exact(t, 'etiss_uint32 vtype_result', 'etiss_uint64 vtype_result', 3, "vset")
        t = sub_exact(t, 'vtype_result = 2147483648ULL;', 'vtype_result = 9223372036854775808ULL;', None, "vill")
        t = sub_exact(t, 'if (sew == 3ULL) { // conditional', 'if (sew > 3ULL) { // conditional', None, "sew64")
        t = sub_exact(t, 'cp.code() += "if (lmul == 6ULL) { // conditional\\n";',
                      'cp.code() += "if (lmul == 5ULL) { _vlmax = vlen / (8ULL << sew) / 8ULL; } '
                      'else if (lmul == 6ULL) { // conditional\\n";', None, "mf8")
        t = sub_exact(t, 'etiss_uint32 _avl', 'etiss_uint64 _avl', None, "avl")
    (dst / f"{NEW}_{iset}Instr.cpp").write_text(t)

# 3. CPU struct: vector CSRs and register file.
h = dst / f"{NEW}.h"
t = h.read_text()
vec_fields = "".join(f"        etiss_uint64 {r}_CSR;\n" for r in
                     ["VSTART", "VXSAT", "VXRM", "VCSR", "VL", "VTYPE", "VLENB"])
vec_fields += f"        etiss_uint8 V[{32 * vlen // 8}];\n"
t = sub_exact(t, "        etiss_uint64 RES_ADDR;\n", "        etiss_uint64 RES_ADDR;\n" + vec_fields, 1, "struct")
h.write_text(t)

# 4. Reset: zero vector state, CSR pointers, architectural reset values.
a = dst / f"{NEW}Arch.cpp"
t = a.read_text()
c = f"{new}cpu"
csr_ptrs = "".join(f"    {c}->CSR[{n}] = &{c}->{r}_CSR;\n" for n, r in
                   [(8, "VSTART"), (9, "VXSAT"), (10, "VXRM"), (15, "VCSR"),
                    (3104, "VL"), (3105, "VTYPE"), (3106, "VLENB")])
zero = "".join(f"    {c}->{r}_CSR = 0;\n" for r in
               ["VSTART", "VXSAT", "VXRM", "VCSR", "VL", "VTYPE", "VLENB"])
zero += f"    for (int i = 0; i < {32 * vlen // 8}; ++i)\n    {{\n        {c}->V[i] = 0;\n    }}\n"
anchor = f"    {c}->CSR[769] = &{c}->MISA;\n"
t = sub_exact(t, anchor, anchor + csr_ptrs + zero, 1, "csr ptrs")
t = re.sub(rf"(\*{c}->CSR\[768\] = )\d+ULL;", r"\g<1>26123ULL;", t)   # 0xB | FS | VS
t = re.sub(rf"(\*{c}->CSR\[769\] = )\d+ULL;", r"\g<1>9223372036857139501ULL;", t)  # misa |= V
anchor = f"    *{c}->CSR[4] = 4294963473ULL;\n"
t = sub_exact(t, anchor, anchor +
              f"    *{c}->CSR[3105] = 9223372036854775808ULL; // vtype.vill\n"
              f"    *{c}->CSR[3104] = 0LL; // vl\n"
              f"    *{c}->CSR[3106] = {vlen // 8}ULL; // vlenb\n", 1, "reset")
a.write_text(t)

# 5. JIT libraries and virtual struct (as in zvl128b).
s = dst / f"{NEW}ArchSpecificImp.cpp"
t = s.read_text()
t = sub_exact(t, 'cfgPar + "etiss/jit/libsoftfloat.h");',
              'cfgPar + "etiss/jit/libsoftfloat.h;etiss/jit/libsoftvector.h;etiss/jit/softvector.h");', 1, "hdrs")
t = sub_exact(t, 'cfgPar + "softfloat");', 'cfgPar + "etiss_softvector;softfloat;softvector");', 1, "libs")
anchor = "    return ret;\n}"
t = sub_exact(t, anchor,
              "    for (uint32_t i : {8u, 9u, 10u, 15u, 3104u, 3105u, 3106u}) // vector CSRs\n"
              f"        ret->addField(new CSRField_{NEW}(*ret, i));\n" + anchor, 1, "vstruct")
s.write_text(t)

# 6. Softvector helper prototypes (core-independent, not yet declared).
fh = dst / f"{NEW}Funcs.h"
t = fh.read_text()
declared = set(re.findall(r"\b(\w+)\(", t))
vh = (src_v / f"{VECTOR}Funcs.h").read_text()
body = vh[vh.index("// clang-format off"):vh.index("// clang-format on")]
extra = [l for l in body.splitlines() if l.strip().endswith(");") and VECTOR not in l
         and re.search(r"\b(\w+)\(", l).group(1) not in declared]
anchor = "    // clang-format on" if "    // clang-format on" in t else "\n#ifdef __cplusplus\n}"
t = sub_exact(t, anchor, "// softvector helpers (from " + VECTOR + ")\n" + "\n".join(extra) + "\n" + anchor, 1, "funcs")
fh.write_text(t)

# 7. CMake sources.
cm = dst / "CMakeLists.txt"
t = cm.read_text()
first = re.search(rf"\t{NEW}_\w+Instr\.cpp\n", t).group(0)
t = t.replace(first, first + "".join(f"\t{NEW}_{s_}Instr.cpp\n" for s_ in VECTOR_SETS), 1)
cm.write_text(t)

print(f"wrote {dst.relative_to(ROOT)}: {len(extra)} softvector prototypes, "
      f"{len(VECTOR_SETS)} vector instruction sets, VLEN {vlen}")
