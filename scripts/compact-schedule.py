#!/usr/bin/env python3
"""Compact the generated per-instruction scheduling functions into groups.

M2-ISA-R-Perf emits one scheduling-function lambda per instruction into
``<variant>_SchedulingFunction.cpp``. Instructions of the same group (see
``instrgroups.py``) share identical bodies, so this script

* extracts the body of the first instruction of every group into a function
  ``void <Group>(PerformanceModel *)`` (``<variant>_GroupSchedulingFunction.cpp``
  plus header), turning the per-register vector pipeline section into a loop
  over batches (one batch per vector register), and
* rewrites the scheduling functions so that each lambda only calls its group
  function (``<variant>_ResultSchedulingFunction.cpp``).

All outputs of a variant are built in memory and only written once the whole
input was processed successfully, so a malformed input never leaves partially
written sources behind.
"""

import argparse
import os
import pathlib
import re
import sys

from instrgroups import group_mapping

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

# The perf-sim workspace lives under <repo>/etiss-pe/etiss-perf-sim in this repo
# (the original repo used <repo>/etiss_perfsim directly).
ETISS_PERFSIM_DIR = pathlib.Path(__file__).parent.parent / "etiss-pe" / "etiss-perf-sim"
VARIANTS_DIR = ETISS_PERFSIM_DIR / "etiss_plugins/SoftwareEvalLib/libs/backends/variants"
VLENS = [64, 128, 256, 512, 1024]

BATCH_MODEL = "perfModel->vectorBatchHandModel"

# Number of batches (vector registers processed one after another) per group,
# as a VectorBatchHandModel getter. Every group with a batched pipeline section
# needs an entry.
BATCH_COUNT = {
    "V_vmv_v_xi": "getLmul()",
    "V_vmv_regs": "getNfSimm5()",
    "V_vmv_s_x": "one()",
    "V_vmv_x_s": "one()",
    "V_Load": "getLoadStoreEmul()",
    "V_Load_Stride": "getLoadStoreEmul()",
    # Whole-register loads ignore vtype: always NF registers
    "V_Load_Registers": "getNf()",
    "V_Load_Seg": "getLoadStoreEmulNf()",
    "V_Load_Index": "getIndexedEmulNf()",
    "V_Load_Index_Seg": "getIndexedEmulNf()",
    "V_Load_Mask": "one()",
    "V_Store": "getLoadStoreEmul()",
    "V_Store_Stride": "getLoadStoreEmul()",
    "V_Store_Registers": "getNf()",
    "V_Store_Seg": "getLoadStoreEmulNf()",
    "V_Store_Index": "getIndexedEmulNf()",
    "V_Store_Index_Seg": "getIndexedEmulNf()",
    "V_Store_Mask": "one()",
    "V_Div_vv": "getLmul()",
    "V_Div_vx": "getLmul()",
    "V_Ext": "getLmul()",
    "V_REDSUM": "getLmul()",
    "V_REDMINMAX": "getLmul()",
    "V_ALU_vv": "getLmul()",
    "V_ALU_m": "one()",
    "V_MUL_vv": "getLmul()",
    "V_ALU_Widening_vv": "getLmul() * 2",
    "V_MUL_Widening_vv": "getLmul() * 2",
    "V_ALU_vx": "getLmul()",
    "V_MUL_vx": "getLmul()",
    "V_ALU_Widening_vx": "getLmul() * 2",
    "V_ALU_Narrowing_vx": "getLmul()",
    "V_MUL_Widening_vx": "getLmul()",
    "V_ALU_vi": "getLmul()",
    "V_SLD_Up": "getLmul()",
    "V_SLD_Down": "getLmul()",
    "V_ELEM": "getLmul()",
    "V_GATHER_vv": "getLmul()",
    "V_GATHER_vx": "getLmul()",
    "V_INDEX": "getLmul()",
    "V_XRESULT": "one()",
}

# Default rewrite of register-operand getters inside the batch loop: batch i
# depends on register i of each operand group (and writes register i of vd).
BATCH_GETTERS = {
    "getVs1()": "getVs1(batch_i)",
    "getVs2()": "getVs2(batch_i)",
    "getVs3()": "getVs3(batch_i)",
    "setVd(": "setVd(batch_i,",
}

# Per-group exceptions to BATCH_GETTERS, for operands whose register group
# does not line up one-to-one with the batches.
_INDEXED_GETTERS = {
    # The index operand (vs2) has its own EMUL (index EEW / SEW * LMUL) and is
    # re-read for every segment field, so batch i (data register i) does not
    # simply depend on index register i.
    "getVs2()": "getIndexVs2(batch_i)",
}
GROUP_BATCH_GETTERS = {
    "V_Load_Index": _INDEXED_GETTERS,
    "V_Load_Index_Seg": _INDEXED_GETTERS,
    "V_Store_Index": _INDEXED_GETTERS,
    "V_Store_Index_Seg": _INDEXED_GETTERS,
}

# Models whose delay depends on data of the whole instruction; inside the batch
# loop they are asked for the share of one batch.
PER_BATCH_DELAY_MODELS = ("vectorLSElmDelay", "vectorLSUnitDelay", "vectorCompressDelay")

# ---------------------------------------------------------------------------
# Input patterns
# ---------------------------------------------------------------------------

# Instruction name line of a scheduling function definition, e.g. '  "vle8_v",'
INSN_NAME_RE = re.compile(r'^\s*"([^"]+)",\s*$')
# Start/end of the batched (per-register) pipeline section of a vector group
BATCH_START_RE = re.compile(r"// V[12]_Unpack")
BATCH_END_RE = re.compile(r"perfModel->(V[12])_Pack_stg = n_\1_Pack_stg;")
# Declaration of a pipeline variable, e.g. 'uint64_t n_V1_Unpack_Fixed;'
VAR_DECL_RE = re.compile(r"^\s*uint64_t\s+(\w+)\s*;\s*$")
# First batched computation: '<var> = <previous stage> + <unpack delay>;'
UNPACK_CALC_RE = re.compile(r"^\s*(n_(V[12])_Unpack_\w+)\s*=\s*[^+]*\+\s*(.*);\s*$")
# Use (not assignment) of an operand-ready microaction inside the unpack stage
OPERAND_REQ_USE_RE = re.compile(r"(n_uA_V[12]_Unpack_Req_Vs[123])(?=\s*,)")
# Dispatch stage of the vector pipelines
DISP_STAGE = "n_V_DISP_stg ="

DEF_FUNCTION_MARKER = "static SchedulingFunction *schedulingFunction__def"
GROUP_BODY_START = "// Enter"


class CompactionError(RuntimeError):
    """The scheduling function source does not have the expected structure."""


def zvl(vlen: int) -> str:
    return f"Vicuna_zvl{vlen}b"


# ---------------------------------------------------------------------------
# Line transformations
# ---------------------------------------------------------------------------


def add_dispatch_pack_dependency(line: str) -> str:
    """Make the vector dispatch stage wait for the pack stage of its pipeline.

    The generated description has no such dependency; the V1 pipeline (LSU)
    additionally needs two cycles between pack and the next dispatch.
    """
    if DISP_STAGE not in line:
        return line
    if "V1" in line:
        return line.replace("n_Dispatcher", "n_Dispatcher, perfModel->V1_Pack_stg + 2")
    return line.replace("n_Dispatcher", "n_Dispatcher, perfModel->V2_Pack_stg")


def to_batch_line(line: str, group: str) -> str:
    """Rewrite a line of the batched section for use inside the batch loop."""
    getters = {**BATCH_GETTERS, **GROUP_BATCH_GETTERS.get(group, {})}
    for single, batched in getters.items():
        line = line.replace(single, batched)
    # The previous instruction's subpipe only blocks the first batch; later
    # batches are ordered by the loop itself.
    for pipe in ("V1", "V2"):
        line = line.replace(
            f"perfModel->{pipe}_Subpipe,",
            f"(batch_i == 0) * (perfModel->{pipe}_Subpipe + 1),",
        )
    return line


# ---------------------------------------------------------------------------
# Group function extraction
# ---------------------------------------------------------------------------


class BatchSection:
    """Collects the batched pipeline section of a group and renders the loop."""

    def __init__(self, group: str):
        self.group = group
        self.declarations: list[str] = []
        self.computations: list[str] = []

    def add(self, line: str) -> None:
        line = to_batch_line(line, self.group)
        if VAR_DECL_RE.match(line):
            self.declarations.append(line)
        else:
            self.computations.append(line)

    def render(self) -> str:
        if self.group not in BATCH_COUNT:
            raise CompactionError(
                f"group {self.group} has a batched pipeline section but no "
                "entry in BATCH_COUNT"
            )
        if not self.declarations:
            raise CompactionError(f"empty batched section in group {self.group}")

        n_batches = f"{BATCH_MODEL}.{BATCH_COUNT[self.group]}"
        out = ["// Batched Pipeline Variables\n", *self.declarations]
        out.append("// Batched Pipeline Calculation Loop\n")
        out.append(f"for (size_t batch_i = 0; batch_i < {n_batches}; batch_i++) {{\n")
        out.extend(self._render_computations(n_batches))
        out.append("}\n")
        out.append("// End Batch Loop")
        return "".join(out)

    def _render_computations(self, n_batches: str) -> list[str]:
        first_var = VAR_DECL_RE.match(self.declarations[0]).group(1)
        unpack_delay = None
        out = []
        for line in self.computations:
            for model in PER_BATCH_DELAY_MODELS:
                line = line.replace(
                    f"perfModel->{model}.getDelay()",
                    f"perfModel->{model}.getDelay(batch_i, {n_batches})",
                )

            calc = UNPACK_CALC_RE.match(line)
            if calc and calc.group(1) == first_var:
                # Batch 0 starts after dispatch, every further batch after the
                # unpack of the previous one.
                _, pipe, unpack_delay = calc.groups()
                line = (
                    f"{first_var} = (batch_i == 0 ? n_V_DISP_stg : n_{pipe}_Unpack_stg)"
                    f" + {unpack_delay};\n"
                )
            elif OPERAND_REQ_USE_RE.search(line):
                # An operand register becoming ready only lets its batch start
                # unpacking, so the unpack delay still applies after it.
                if unpack_delay is None:
                    raise CompactionError(
                        f"operand dependency before the unpack delay in group "
                        f"{self.group}: {line.strip()}"
                    )
                line = OPERAND_REQ_USE_RE.sub(rf"\1 + {unpack_delay}", line)
            out.append(line)
        return out


class GroupExtractor:
    """Copies the body of each group's first instruction into a group function."""

    def __init__(self, vlen: int):
        self.vlen = vlen
        # First instruction of each group -> group
        self.representatives = {insns[0]: group for group, insns in group_mapping.items()}
        self.cpp = [
            "\n#include <algorithm>\n#include <cstdint>\n"
            '#include "PerformanceModel.h"\n'
            f'#include "{zvl(vlen)}_PerformanceModel.h"\n\n'
            f"namespace {zvl(vlen)} {{\n"
        ]
        self.hpp = [f'\n#include "PerformanceModel.h"\n\nnamespace {zvl(vlen)} {{\n']
        self.extracted: set[str] = set()
        self.group: str | None = None  # group being extracted
        self.in_body = False  # past the '// Enter' marker
        self.brace_depth = 0
        self.batch: BatchSection | None = None

    def feed(self, line: str, insn: str | None) -> None:
        if self.group is None:
            if insn in self.representatives:
                self._begin(self.representatives[insn])
            return

        if not self.in_body:
            if GROUP_BODY_START in line:
                self.in_body = True
                self.brace_depth = 1
            return

        self.brace_depth += line.count("{") - line.count("}")
        if self.brace_depth <= 0:
            self._end()
            return

        if self.batch is not None:
            self.batch.add(line)
        else:
            self.cpp.append(line)

        if self.batch is None:
            # Further '// V*_Unpack...' comments inside the section are no new start
            if BATCH_START_RE.search(line):
                self.batch = BatchSection(self.group)
        elif BATCH_END_RE.search(line):
            self.cpp.append(self.batch.render())
            self.batch = None

    def _begin(self, group: str) -> None:
        model = f"{zvl(self.vlen)}_PerformanceModel"
        self.cpp.append(
            f"void {group}(PerformanceModel *perfModel_) {{\n"
            f"{model} *perfModel = static_cast<{model} *>(perfModel_);\n"
        )
        self.hpp.append(f"void {group}(PerformanceModel *perfModel_);\n\n")
        self.group = group

    def _end(self) -> None:
        if self.batch is not None:
            raise CompactionError(f"unterminated batched section in group {self.group}")
        self.cpp.append("}\n\n")
        self.extracted.add(self.group)
        self.group = None
        self.in_body = False

    def finish(self) -> tuple[str, str]:
        if self.group is not None:
            raise CompactionError(f"input ended inside group function {self.group}")
        missing = set(group_mapping) - self.extracted
        if missing:
            print(
                f"warning: {zvl(self.vlen)}: no scheduling function found for groups "
                + ", ".join(sorted(missing)),
                file=sys.stderr,
            )
        self.cpp.append("} // Namespace")
        self.hpp.append("} // Namespace")
        return "".join(self.cpp), "".join(self.hpp)


# ---------------------------------------------------------------------------
# Result scheduling functions
# ---------------------------------------------------------------------------


class ResultWriter:
    """Replaces the body of each scheduling function by a call of its group."""

    def __init__(self, vlen: int):
        self.vlen = vlen
        self.out: list[str] = []
        self.included = False
        self.skipping = False  # inside a replaced function body
        self.paren_depth = 0

    def is_body_start(self, line: str) -> bool:
        model = f"{zvl(self.vlen)}_PerformanceModel"
        return f"{model} *perfModel" in line or f"{model}* perfModel" in line

    def feed(self, line: str, group: str | None) -> None:
        if not self.included and "namespace" in line and "//" not in line:
            self.out.append(f'#include "{zvl(self.vlen)}_GroupSchedulingFunction.hpp"\n\n')
            self.included = True

        if self.is_body_start(line):
            if group is None:
                raise CompactionError(f"scheduling function without known group: {line.strip()}")
            self.out.append(f"\t{group}(perfModel_);\n")
            self.skipping = True
            self.paren_depth = 1

        if self.skipping:
            # The body ends with the parenthesis closing 'new SchedulingFunction('
            self.paren_depth += line.count("(") - line.count(")")
            if self.paren_depth > 0:
                return
            self.skipping = False
            if "}" not in line and line.strip():
                self.out.append("}")

        self.out.append(line)

    def finish(self) -> str:
        if self.skipping:
            raise CompactionError("input ended inside a scheduling function body")
        return "".join(self.out)


# ---------------------------------------------------------------------------
# Driver
# ---------------------------------------------------------------------------


def cmake_lists(vlen: int) -> str:
    sources = "".join(
        f"    src/{zvl(vlen)}_{name}.cpp\n"
        for name in (
            "Channel",
            "InstructionPrinters",
            "Printer",
            "GroupSchedulingFunction",
            "ResultSchedulingFunction",
            "PerformanceModel",
        )
    )
    return (
        "\nTARGET_SOURCES(SWEVAL_BACKENDS_LIB PRIVATE\n"
        f"{sources})\n\n"
        "TARGET_INCLUDE_DIRECTORIES(SWEVAL_BACKENDS_LIB PRIVATE\ninclude\n)\n"
    )


def compact_variant(sched_cpp: str, vlen: int) -> dict[str, str]:
    """Return {file name: content} of all outputs for one variant."""
    insn_to_group = {insn: group for group, insns in group_mapping.items() for insn in insns}
    extractor = GroupExtractor(vlen)
    result = ResultWriter(vlen)

    group = None  # group of the scheduling function being processed
    lines = iter(sched_cpp.splitlines(keepends=True))
    for line in lines:
        name = INSN_NAME_RE.match(line)
        insn = name.group(1) if name else None
        if insn in insn_to_group:
            group = insn_to_group[insn]

        line = add_dispatch_pack_dependency(line)
        result.feed(line, group)
        extractor.feed(line, insn)

        if DEF_FUNCTION_MARKER in line:
            # The default scheduling function and everything after it is
            # copied verbatim.
            result.out.extend(lines)
            break

    group_cpp, group_hpp = extractor.finish()
    return {
        f"src/{zvl(vlen)}_GroupSchedulingFunction.cpp": group_cpp,
        f"src/{zvl(vlen)}_GroupSchedulingFunction.hpp": group_hpp,
        f"src/{zvl(vlen)}_ResultSchedulingFunction.cpp": result.finish(),
        "CMakeLists.txt": cmake_lists(vlen),
    }


def write_atomic(path: pathlib.Path, content: str) -> None:
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(content, encoding="utf-8")
    os.replace(tmp, path)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--variants-dir",
        type=pathlib.Path,
        default=None,
        help=f"directory containing the Vicuna_zvl<VLEN>b variants (default: {VARIANTS_DIR})",
    )
    parser.add_argument(
        "--vlen",
        type=int,
        action="append",
        choices=VLENS,
        help="only process this VLEN (repeatable, default: all)",
    )
    args = parser.parse_args(argv)
    variants_dir = args.variants_dir or VARIANTS_DIR

    for vlen in args.vlen or VLENS:
        variant_dir = variants_dir / zvl(vlen)
        sched_cpp = variant_dir / "src" / f"{zvl(vlen)}_SchedulingFunction.cpp"
        try:
            outputs = compact_variant(sched_cpp.read_text(encoding="utf-8"), vlen)
        except (OSError, CompactionError) as err:
            print(f"error: {zvl(vlen)}: {err}", file=sys.stderr)
            return 1
        for rel_path, content in outputs.items():
            write_atomic(variant_dir / rel_path, content)
        print(f"{zvl(vlen)}: wrote {len(outputs)} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
