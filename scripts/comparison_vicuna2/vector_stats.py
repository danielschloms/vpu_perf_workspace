"""Per-unit vector instruction statistics for an ETISS vs RTL comparison.

Instructions are classified via the instruction groups in ``scripts/instrgroups.py``
(the same groups the perf model uses). For every unit we count instructions,
masked instructions (vm = 0) and the ASD (sum of |dE - dV|) they contribute.
"""

import pathlib
import sys
from collections import defaultdict
from dataclasses import dataclass, field

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from instrgroups import group_mapping  # noqa: E402

# Instruction group (prefix) -> unit. The first matching prefix wins.
_GROUP_PREFIX_TO_UNIT = [
    ("V_vset", "cfg"),
    ("V_Load", "lsu"),
    ("V_Store", "lsu"),
    ("V_ALU", "alu"),
    ("V_Ext", "alu"),
    ("V_MUL", "mul"),
    ("V_Div", "div"),
    ("V_RED", "red"),
    ("V_SLD", "slide"),
    ("V_GATHER", "elem"),
    ("V_ELEM", "elem"),
    ("V_INDEX", "elem"),
    ("V_XRESULT", "elem"),
    ("V_vmv", "move"),
]
UNIT_ORDER = [u for _, u in _GROUP_PREFIX_TO_UNIT]
UNIT_ORDER = list(dict.fromkeys(UNIT_ORDER)) + ["other"]


def _unit_of_group(group: str) -> str:
    for prefix, unit in _GROUP_PREFIX_TO_UNIT:
        if group.startswith(prefix):
            return unit
    return "other"


INSTR_TO_UNIT = {
    instr: _unit_of_group(group)
    for group, instrs in group_mapping.items()
    if group.startswith("V_")
    for instr in instrs
}

# Major opcodes of vector instructions (OP-V, LOAD-FP, STORE-FP).
_OPC_OPV, _OPC_LOAD_FP, _OPC_STORE_FP = 0x57, 0x07, 0x27


def unit_of(instr: str, encoding: int) -> str | None:
    """Unit of a vector instruction, or None for scalar instructions."""
    unit = INSTR_TO_UNIT.get(instr)
    if unit is not None:
        return unit
    if (encoding & 0x7F) in (_OPC_OPV, _OPC_LOAD_FP, _OPC_STORE_FP) and instr.startswith("v"):
        return "other"
    return None


def is_masked(unit: str, encoding: int) -> bool:
    """vm (bit 25) = 0 means masked; vset* has no mask bit."""
    return unit != "cfg" and not (encoding >> 25) & 1


@dataclass
class UnitStats:
    count: int = 0
    masked: int = 0
    asd: int = 0


@dataclass
class VectorStats:
    units: dict[str, UnitStats] = field(default_factory=lambda: defaultdict(UnitStats))

    def add(self, instr: str, encoding: int, abs_diff: int) -> None:
        unit = unit_of(instr, encoding)
        if unit is None:
            return
        s = self.units[unit]
        s.count += 1
        s.masked += is_masked(unit, encoding)
        s.asd += abs_diff

    @property
    def count(self) -> int:
        return sum(s.count for s in self.units.values())

    @property
    def asd(self) -> int:
        return sum(s.asd for s in self.units.values())

    def lines(self, n_instrs: int, total_asd: int) -> list[str]:
        """Human-readable summary: one total line plus one line per unit."""
        if not self.count:
            return [f"Vector instrs 0 (0.0% of {n_instrs}) | vector ASD 0 of {total_asd}"]
        pct = 100 * self.count / n_instrs if n_instrs else 0.0
        out = [
            f"Vector instrs {self.count} ({pct:.1f}% of {n_instrs}) | "
            f"vector ASD {self.asd} of {total_asd}"
        ]
        for unit in UNIT_ORDER:
            s = self.units.get(unit)
            if not s or not s.count:
                continue
            out.append(
                f"  {unit:9s} {s.count:8d}  masked {s.masked:7d}  ASD {s.asd:6d}"
            )
        return out
