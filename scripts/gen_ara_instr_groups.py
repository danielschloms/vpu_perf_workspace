#!/usr/bin/env python3
"""Generate the instruction section of the Ara CorePerfDsl.

Writes etiss-pe/code_gen/descriptions/core_perf_dsl/Ara_Instructions.corePerfDsl
(InstrGroup, MicroactionMapping, TraceValueMapping), included by CVA6_Ara.corePerfDsl.

Vector instructions are classified by name (RVV.core_desc) into Ara unit, operand
set, answer class and execution kind (see models/Ara/*.h and rtl/ara/TIMING.md).
Groups are split by encoding fields, so that every trace mapping only uses
bitfields that all instructions of the group have.
"""
import pathlib
import re
from collections import defaultdict

ROOT = pathlib.Path(__file__).resolve().parents[1]
RVV = ROOT / "etiss-pe/code_gen/descriptions/core_dsl/etiss_arch_riscv/rv_base/RVV.core_desc"
OUT = ROOT / "etiss-pe/code_gen/descriptions/core_perf_dsl/Ara_Instructions.corePerfDsl"

# AraModel.h / AraDelays.h enums
UNIT = dict(VALU=0, VMFPU=1, VLDU=2, VSTU=3, SLDU=4, MASKU=5, NONE=6)
ANS = dict(ARITH=0, VSET=1, LOAD=2, STORE=3, ELEM=4, SCALAR=5, CSR=6)
EXEC = dict(PLAIN=0, NARROW=1, WIDE=2, DIV=3, RED=4, SLIDE=5, MASK=6, ELEM_MEM=7, GATHER=8, SLIDEUP=9)
OP_VS1, OP_VS2, OP_VS3, OP_VD, OP_VD_MASK, OP_SRC_MASK = 1, 2, 4, 8, 16, 32
UA_UNIT = dict(VALU="uA_A_VALU", VMFPU="uA_A_VMFPU", VLDU="uA_A_VLDU", VSTU="uA_A_VSTU",
               SLDU="uA_A_SLDU", MASKU="uA_A_MASKU")


def instr_fields():
    """instruction name -> encoding field names (comments stripped first)."""
    text = re.sub(r"//[^\n]*", "", RVV.read_text())
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return {m.group(1).lower(): frozenset(re.findall(r"(\w+)\[", m.group(2)))
            for m in re.finditer(r"\n\s*([A-Z][A-Z0-9_]*)\s*\{\s*encoding\s*:([^;]*);", text)}


def width(name):
    m = re.search(r"e(?:i)?(8|16|32|64)", name)
    return int(m.group(1)) if m else 0


def classify(n):
    """-> (kind, unit, ops, ans, exec, lsWidth, writes_rd, slide)"""
    if n in ("vsetvli", "vsetivli", "vsetvl"):
        return "VSET", "NONE", 0, "VSET", "PLAIN", 0, True, None
    # memory
    if re.fullmatch(r"vle(8|16|32|64)(ff)?_v|vlm_v", n):
        return "LD_UNIT", "VLDU", OP_VD, "LOAD", "PLAIN", 8 if n == "vlm_v" else width(n), False, None
    if re.fullmatch(r"vl\d*r(e\d+)?_v", n):
        return "LD_WHOLE", "VLDU", OP_VD, "LOAD", "PLAIN", width(n), False, None
    if re.fullmatch(r"vlse\d+_v|vls?sege\d+(ff)?_v", n):
        return "LD_ELEM", "VLDU", OP_VD, "ELEM", "ELEM_MEM", width(n), False, None
    if re.fullmatch(r"vl[uo]x(seg\d*)?ei\d+_v", n):     # index EEW; data EEW = SEW
        return "LD_INDEX", "VLDU", OP_VS2 | OP_VD, "ELEM", "ELEM_MEM", 0, False, None
    if re.fullmatch(r"vse(8|16|32)_u|vse64_v|vsm_v", n):
        return "ST_UNIT", "VSTU", OP_VS3, "STORE", "PLAIN", 8 if n == "vsm_v" else width(n), False, None
    if n == "vsr_v":
        return "ST_WHOLE", "VSTU", OP_VS3, "STORE", "PLAIN", 0, False, None
    if re.fullmatch(r"vsse\d+_v|vss?sege\d+_v", n):
        return "ST_ELEM", "VSTU", OP_VS3, "ELEM", "ELEM_MEM", width(n), False, None
    if re.fullmatch(r"vs[uo]x(seg\d*)?ei\d+_v", n):
        return "ST_INDEX", "VSTU", OP_VS2 | OP_VS3, "ELEM", "ELEM_MEM", 0, False, None
    # scalar results / moves
    if n in ("vmv_x_s", "vfmv_f_s"):
        return "XMOVE", "VALU", OP_VS2 | OP_SRC_MASK, "SCALAR", "PLAIN", 0, n == "vmv_x_s", None
    if n in ("vcpop_m", "vfirst_m"):
        return "XRESULT", "MASKU", OP_VS2 | OP_SRC_MASK, "SCALAR", "MASK", 0, True, None
    if n in ("vmv_s_x", "vfmv_s_f"):
        return "SMOVE", "VALU", OP_VD | OP_VD_MASK, "ARITH", "PLAIN", 0, False, None
    # mask unit
    if re.fullmatch(r"vm(and|nand|andn|xor|or|nor|orn|xnor)_mm", n):
        return "MASK_LOGIC", "MASKU", OP_VS1 | OP_VS2 | OP_VD | OP_VD_MASK | OP_SRC_MASK, "ARITH", "MASK", 0, False, None
    if n in ("vmsbf_m", "vmsif_m", "vmsof_m"):
        return "MASK_SET", "MASKU", OP_VS2 | OP_VD | OP_VD_MASK | OP_SRC_MASK, "ARITH", "MASK", 0, False, None
    if n == "viota_m":
        return "MASK_IOTA", "MASKU", OP_VS2 | OP_VD | OP_SRC_MASK, "ARITH", "MASK", 0, False, None
    if n == "vid_v":
        return "MASK_ID", "MASKU", OP_VD, "ARITH", "MASK", 0, False, None
    if n.startswith("vrgather") or n == "vcompress_vm":
        ops = OP_VS2 | OP_VD | (OP_VS1 if n.endswith(("_vv", "_vm")) else 0)
        return "GATHER", "MASKU", ops, "ARITH", "GATHER", 0, False, None
    # slides
    if re.fullmatch(r"v(f)?slide(1)?(up|down)_v[xif]", n):
        slide = "1" if "slide1" in n else ("X" if n.endswith("_vx") else "I")
        return ("SLIDEUP_" if "up" in n else "SLIDE_") + slide, "SLDU", OP_VS2 | OP_VD, "ARITH", "SLIDEUP" if "up" in n else "SLIDE", 0, False, slide
    # reductions
    if re.fullmatch(r"v(w)?red\w+_vs", n):
        return "RED", "VALU", OP_VS1 | OP_VS2 | OP_VD | OP_VD_MASK, "ARITH", "RED", 0, False, None
    if re.fullmatch(r"vf(w)?red\w+_vs", n):
        return "FRED", "VMFPU", OP_VS1 | OP_VS2 | OP_VD | OP_VD_MASK, "ARITH", "RED", 0, False, None
    # operand set from the suffix
    vs = OP_VS2 | (OP_VS1 if re.search(r"_(w_)?v[vs]m?$|_wv$|_mm$", n) else 0)
    fp = n.startswith(("vf", "vmf", "vnf"))
    unit = "VMFPU" if fp else "VALU"
    if re.fullmatch(r"vms(eq|ne|ltu|lt|leu|le|gtu|gt)_v[vxi]|vm(adc|sbc)_v[vxi]m?|vmf(eq|ne|lt|le|gt|ge)_v[vf]", n):
        return "CMP", unit, vs | OP_VD | OP_VD_MASK, "ARITH", "PLAIN", 0, False, None
    if re.fullmatch(r"vn(srl|sra|clipu|clip)_w[vxi]|vnf?cvt\w*", n) or n.startswith("vfncvt"):
        return "NARROW", unit, vs | OP_VD, "ARITH", "NARROW", 0, False, None
    if re.fullmatch(r"vw(mul|mulu|mulsu|macc|maccu|maccsu|maccus)_v[vx]", n):
        return "MUL_WIDE", "VMFPU", vs | OP_VD, "ARITH", "WIDE", 0, False, None
    if re.fullmatch(r"vw(add|addu|sub|subu)(_w)?_v[vx]", n) or n.startswith("vfw"):
        return "WIDE", unit, vs | OP_VD, "ARITH", "WIDE", 0, False, None
    if re.fullmatch(r"v(div|divu|rem|remu)_v[vx]", n):
        return "DIV", "VMFPU", vs | OP_VD, "ARITH", "DIV", 0, False, None
    if re.fullmatch(r"v(mul|mulh|mulhu|mulhsu|macc|nmsac|madd|nmsub|smul)_v[vx]", n):
        return "MUL", "VMFPU", vs | OP_VD, "ARITH", "PLAIN", 0, False, None
    if n in ("vfmv_v_f", "vfmerge_vfm"):
        return "ALU", "VALU", vs | OP_VD, "ARITH", "PLAIN", 0, False, None
    if fp:
        return "FPU", "VMFPU", vs | OP_VD, "ARITH", "PLAIN", 0, False, None
    if n in ("vmv_v_x", "vmv_v_i"):
        return "ALU", "VALU", OP_VD, "ARITH", "PLAIN", 0, False, None
    if n == "vmv_v_v":
        return "ALU", "VALU", OP_VS1 | OP_VD, "ARITH", "PLAIN", 0, False, None
    return "ALU", "VALU", vs | OP_VD, "ARITH", "PLAIN", 0, False, None


def main():
    fields = instr_fields()
    groups = defaultdict(list)       # group name -> instrs
    attrs = {}                       # group name -> (cls, fieldset)
    for n in sorted(fields):
        cls = classify(n)
        f = fields[n]
        # split by the scalar/vector fields used in the mappings
        key = "".join(c for x, c in (("vs1", "1"), ("vs2", "2"), ("vs3", "3"), ("vd", "D"), ("rs1", "a"),
                                      ("rs2", "b"), ("rd", "d"), ("vm", "M")) if x in f)
        if "vm" not in f and re.search(r"_v[vxif]m$", n):   # vmerge/vadc/vsbc always read v0
            key += "0"
        lw = f"_W{cls[5]}" if cls[5] else ""
        name = f"A_{cls[0]}{lw}_{cls[1]}_{key or 'X'}"
        groups[name].append(n)
        attrs[name] = (cls, f)

    out = ["/* Generated by scripts/gen_ara_instr_groups.py. Do not edit. */", "",
           "/*********************************** Instruction Section ***********************************/",
           "", "InstrGroup {", "    // Scalar (CVA6)",
           "    Default ([?]),",
           "    Arith_0 (auipc, lui, csrrwi, csrrsi, csrrci),",
           "    Arith_Rs1 (addi, xori, ori, andi, slti, sltiu, slli, srli, srai, csrrw, csrrs, csrrc, addiw, slliw, sraiw, srliw),",
           "    Arith_Rs1_Rs2 (add, sub, xor, or, and, slt, sltu, sll, srl, sra, subw, addw),",
           "    Branch (beq, bne, blt, bge, bltu, bgeu),",
           "    Jump (jal),",
           "    JumpR (jalr),",
           "    Mul (mul, mulh, mulhu, mulhsu, mulw),",
           "    Div (div, rem, divw, remw),",
           "    DivU (divu, remu, divuw, remuw),",
           "    Load (lw, lh, lhu, lb, lbu, ld, lwu),",
           "    Store (sb, sh, sw, sd),",
           "    // compressed instructions (rd'/rs1'/rs2' = field + 8) and FP loads/stores",
           "    CLoad (cld, clw, cfld),",
           "    CLoadSp (cldsp, clwsp, cfldsp),",
           "    FLoad (fld, flw),",
           "    CStore (csd, csw),",
           "    CStoreSp (csdsp, cswsp),",
           "    FStore (cfsd, cfsdsp, fsd, fsw),",
           "    CArith_0 (cli, clui),",
           "    CArith_Rs1 (caddi, caddiw, cslli),",
           "    CArith_Rs1P (candi, csrai, csrli),",
           "    CArith_Sp (caddi16sp),",
           "    CArith_Spn (caddi4spn),",
           "    CArith_Mv (cmv),",
           "    CArith_Rs1_Rs2 (cadd),",
           "    CArith_Rs1_Rs2P (caddw, cand, cor, csub, csubw, cxor),",
           "    CBranch (cbeqz, cbnez),",
           "    CJump (cj),",
           "    CJumpR (cjr),",
           "    CJalR (cjalr),",
           "    // Vector (Ara)"]
    names = sorted(groups)
    for i, g in enumerate(names):
        out.append(f"    {g} ({', '.join(groups[g])})" + ("," if i + 1 < len(names) else ""))
    out += ["}", "", "MicroactionMapping {",
            "    [ALL] : {uA_PCGen, uA_PcCorrect, uA_CacheBlock, uA_ICacheCtrl, uA_PcPredict, uA_ICache, uA_IQ, uA_Decode, uA_Issue, uA_A_Pass},",
            "    Default : {uA_IScan, uA_ALU_def, uA_Commit},",
            "    Arith_0 : {uA_IScan, uA_ALU_reg, uA_Commit_Cb},",
            "    Arith_Rs1 : {uA_IScan, uA_OF_A, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    Arith_Rs1_Rs2 : {uA_IScan, uA_OF_A, uA_OF_B, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    Branch : {uA_IScan_br, uA_OF_A, uA_OF_B, uA_ALU_br, uA_Commit},",
            "    Jump : {uA_IScan_j, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    JumpR : {uA_IScan_jr, uA_OF_A, uA_Clobber, uA_ALU_jr, uA_Commit_Cb},",
            "    Mul : {uA_IScan, uA_OF_A, uA_OF_B, uA_Clobber, uA_MUL_I, uA_MUL_O, uA_Commit_Cb},",
            "    Div : {uA_IScan, uA_OF_A, uA_OF_B, uA_Clobber, uA_DIV, uA_Commit_Cb},",
            "    DivU : {uA_IScan, uA_OF_A, uA_OF_B, uA_Clobber, uA_DIVU, uA_Commit_Cb},",
            "    Load : {uA_IScan, uA_OF_A, uA_Clobber, uA_A_VStWait, uA_LCtrl, uA_DCache, uA_LUnit, uA_Commit_Cb},",
            "    CLoad : {uA_IScan, uA_OF_A, uA_Clobber, uA_A_VStWait, uA_LCtrl, uA_DCache, uA_LUnit, uA_Commit_Cb},",
            "    CArith_0 : {uA_IScan, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CArith_Rs1 : {uA_IScan, uA_OF_A, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CArith_Rs1P : {uA_IScan, uA_OF_A, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CArith_Sp : {uA_IScan, uA_OF_A, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CArith_Spn : {uA_IScan, uA_OF_A, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CArith_Mv : {uA_IScan, uA_OF_B, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CArith_Rs1_Rs2 : {uA_IScan, uA_OF_A, uA_OF_B, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CArith_Rs1_Rs2P : {uA_IScan, uA_OF_A, uA_OF_B, uA_Clobber, uA_ALU_reg, uA_Commit_Cb},",
            "    CBranch : {uA_IScan_br, uA_OF_A, uA_ALU_br, uA_Commit},",
            "    CJump : {uA_IScan_j, uA_ALU_def, uA_Commit},",
            "    CJumpR : {uA_IScan_jr, uA_OF_A, uA_ALU_def, uA_Commit},",
            "    CJalR : {uA_IScan_jr, uA_OF_A, uA_Clobber, uA_ALU_jr, uA_Commit_Cb},",
            "    CLoadSp : {uA_IScan, uA_OF_A, uA_Clobber, uA_A_VStWait, uA_LCtrl, uA_DCache, uA_LUnit, uA_Commit_Cb},",
            "    FLoad : {uA_IScan, uA_OF_A, uA_A_VStWait, uA_LCtrl, uA_DCache, uA_LUnit, uA_Commit},",
            "    Store : {uA_IScan, uA_OF_A, uA_OF_B, uA_A_VMemWait, uA_SCtrl, uA_SUnit, uA_Commit},",
            "    CStore : {uA_IScan, uA_OF_A, uA_OF_B, uA_A_VMemWait, uA_SCtrl, uA_SUnit, uA_Commit},",
            "    CStoreSp : {uA_IScan, uA_OF_A, uA_OF_B, uA_A_VMemWait, uA_SCtrl, uA_SUnit, uA_Commit},",
            "    FStore : {uA_IScan, uA_A_VMemWait, uA_SCtrl, uA_SUnit, uA_Commit},"]
    for i, g in enumerate(names):
        (kind, unit, ops, ans, exe, lw, writes_rd, slide), f = attrs[g]
        uas = ["uA_IScan"]
        if "rs1" in f: uas.append("uA_OF_A")
        if "rs2" in f: uas.append("uA_OF_B")
        if writes_rd: uas.append("uA_Clobber")
        uas += ["uA_ALU_def", "uA_A_Pres", "uA_A_Disp", "uA_A_DispCom"]
        if ans == "SCALAR": uas.append("uA_A_DispSrc")
        if ans == "STORE": uas.append("uA_A_DispChain")
        uas.append("uA_Commit_X" if writes_rd else "uA_Commit")
        if unit != "NONE":
            uas += ["uA_A_Start", UA_UNIT[unit], "uA_A_Done"]
        out.append(f"    {g} : {{{', '.join(uas)}}}" + ("," if i + 1 < len(names) else ""))
    out += ["}", "", "TraceValueMapping {",
            "    [ALL] : {pc = \"$pc\", isize = \"((0b$code & 3) == 3 ? 4 : 2)\"},",
            "    Arith_0 : {rd = \"$bitfield{rd}\"},",
            "    Arith_Rs1 : {rs1 = \"$bitfield{rs1}\", rd = \"$bitfield{rd}\"},",
            "    Arith_Rs1_Rs2 : {rs1 = \"$bitfield{rs1}\", rs2 = \"$bitfield{rs2}\", rd = \"$bitfield{rd}\"},",
            "    Branch : {rs1 = \"$bitfield{rs1}\", rs2 = \"$bitfield{rs2}\", brTarget = \"$pc + (((int16_t)($bitfield{imm} << 3)) >> 3)\", imm = \"($bitfield{imm} | (($bitfield{imm} & 0x1000) ? 0xFFFFFFFFFFFFE000 : 0))\"},",
            "    Jump : {rd = \"$bitfield{rd}\", brTarget = \"$pc + (((int32_t)($bitfield{imm} << 11)) >> 11)\", imm = \"($bitfield{imm} | (($bitfield{imm} & 0x1000) ? 0xFFFFFFFFFFFFE000 : 0))\"},",
            "    JumpR : {rs1 = \"$bitfield{rs1}\", rd = \"$bitfield{rd}\", brTarget = \"($reg{$bitfield{rs1}} + (((int16_t)($bitfield{imm} << 4)) >> 4)) & -2U\", imm = \"($bitfield{imm} | ((($bitfield{imm} != 0) & 0x1000) ? 0xFFFFFFFFFFFFE000 : 0))\"},",
            "    Mul : {rs1 = \"$bitfield{rs1}\", rs2 = \"$bitfield{rs2}\", rd = \"$bitfield{rd}\"},",
            "    Div : {rs1 = \"$bitfield{rs1}\", rs2 = \"$bitfield{rs2}\", rd = \"$bitfield{rd}\", rs1_data = \"$reg{$bitfield{rs1}}\", rs2_data = \"$reg{$bitfield{rs2}}\"},",
            "    DivU : {rs1 = \"$bitfield{rs1}\", rs2 = \"$bitfield{rs2}\", rd = \"$bitfield{rd}\", rs1_data = \"$reg{$bitfield{rs1}}\", rs2_data = \"$reg{$bitfield{rs2}}\"},",
            "    Load : {rs1 = \"$bitfield{rs1}\", rd = \"$bitfield{rd}\", addr = \"($reg{$bitfield{rs1}} + $bitfield{imm})\"},",
            "    Store : {rs1 = \"$bitfield{rs1}\", rs2 = \"$bitfield{rs2}\"},",
            "    CLoad : {rs1 = \"($bitfield{rs1} + 8)\", rd = \"($bitfield{rd} + 8)\", addr = \"($reg{$bitfield{rs1} + 8} + $bitfield{uimm})\"},",
            "    CLoadSp : {rs1 = \"2\", rd = \"$bitfield{rd}\", addr = \"($reg{2} + $bitfield{uimm})\"},",
            "    FLoad : {rs1 = \"$bitfield{rs1}\", addr = \"($reg{$bitfield{rs1}} + $bitfield{imm})\"},",
            "    CStore : {rs1 = \"($bitfield{rs1} + 8)\", rs2 = \"($bitfield{rs2} + 8)\"},",
            "    CStoreSp : {rs1 = \"2\", rs2 = \"$bitfield{rs2}\"},",
            "    CArith_0 : {rd = \"$bitfield{rd}\"},",
            "    CArith_Rs1 : {rs1 = \"$bitfield{rs1}\", rd = \"$bitfield{rs1}\"},",
            "    CArith_Rs1P : {rs1 = \"($bitfield{rs1} + 8)\", rd = \"($bitfield{rs1} + 8)\"},",
            "    CArith_Sp : {rs1 = \"2\", rd = \"2\"},",
            "    CArith_Spn : {rs1 = \"2\", rd = \"($bitfield{rd} + 8)\"},",
            "    CArith_Mv : {rs2 = \"$bitfield{rs2}\", rd = \"$bitfield{rd}\"},",
            "    CArith_Rs1_Rs2 : {rs1 = \"$bitfield{rd}\", rs2 = \"$bitfield{rs2}\", rd = \"$bitfield{rd}\"},",
            "    CArith_Rs1_Rs2P : {rs1 = \"($bitfield{rd} + 8)\", rs2 = \"($bitfield{rs2} + 8)\", rd = \"($bitfield{rd} + 8)\"},",
            "    CBranch : {rs1 = \"($bitfield{rs1} + 8)\", brTarget = \"$pc + (((int16_t)($bitfield{imm} << 7)) >> 7)\", imm = \"($bitfield{imm} | (($bitfield{imm} & 0x100) ? 0xFFFFFFFFFFFFFE00 : 0))\"},",
            "    CJump : {rd = \"0\", brTarget = \"$pc + (((int16_t)($bitfield{imm} << 4)) >> 4)\", imm = \"($bitfield{imm} | (($bitfield{imm} & 0x800) ? 0xFFFFFFFFFFFFF000 : 0))\"},",
            "    CJumpR : {rs1 = \"$bitfield{rs1}\", rd = \"0\", brTarget = \"($reg{$bitfield{rs1}} & -2ULL)\", imm = \"0\"},",
            "    CJalR : {rs1 = \"$bitfield{rs1}\", rd = \"1\", brTarget = \"($reg{$bitfield{rs1}} & -2ULL)\", imm = \"0\"},"]
    for i, g in enumerate(names):
        (kind, unit, ops, ans, exe, lw, writes_rd, slide), f = attrs[g]
        tv = {r: (f'"$bitfield{{{r}}}"' if r in f else '"0"') for r in ("vs1", "vs2", "vs3", "vd")}
        for r in ("rs1", "rs2", "rd"):
            if r in f and (r != "rd" or writes_rd):
                tv[r] = f'"$bitfield{{{r}}}"'
        tv["vmasked"] = '"!$bitfield{vm}"' if "vm" in f else ('"1"' if g.endswith("0") else '"0"')
        tv["vtype"] = '"$csr{0xC21}"'
        tv["vl"] = '"$csr{0xC20}"'
        tv["lsWidth"] = f'"{lw}"'
        imm = next((x for x in ("uimm", "uimm5", "simm5") if x in f), None)
        tv["sldOffset"] = {"X": '"$reg{$bitfield{rs1}}"', "1": '"1"',
                           "I": f'"$bitfield{{{imm}}}"' if imm else '"0"'}.get(slide, '"0"')
        tv["araUnit"] = f'"{UNIT[unit]}"'
        tv["araOps"] = f'"{ops}"'
        tv["araAns"] = f'"{ANS[ans]}"'
        tv["araExec"] = f'"{EXEC[exe]}"'
        body = ", ".join(f"{k} = {v}" for k, v in tv.items())
        out.append(f"    {g} : {{{body}}}" + ("," if i + 1 < len(names) else ""))
    out += ["}", ""]
    OUT.write_text("\n".join(out))
    print(f"wrote {OUT.relative_to(ROOT)}: {len(names)} vector groups, "
          f"{sum(map(len, groups.values()))} vector instructions")


if __name__ == "__main__":
    main()
