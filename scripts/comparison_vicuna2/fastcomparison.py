"""Per-instruction comparison of an ETISS timing trace against a Verilator itrace.

Inputs:
  * ETISS timing CSV: a header line of stage names, then one line of stage
    times per instruction (repeated header lines, starting with "I", are skipped),
  * ETISS assembly trace: "0x<pc> ; <instr> # <binary encoding> ...", one line
    per instruction, in step with the timing CSV,
  * Verilator itrace: "<pc>, <encoding>, <cycle>, <delta>".

Only the region between the labels address_match_start and address_match_end
(from the objdump files) is compared. Per instruction, the ETISS delta is the
EX_stg difference to the previous instruction and the RTL delta is the itrace
delta. The result has CPI on both sides, ASD (sum of |dE - dV|) and the vector
statistics; each instruction is also written to the match file.
"""

import bisect
import pathlib
import re
from dataclasses import dataclass, field
from typing import TextIO

from util import blue, error, green, red, success, warn
from vector_stats import VectorStats

START_LABEL = "address_match_start"
END_LABEL = "address_match_end"
CYCLE_STAGE = "EX_stg"


class ParseException(Exception):
    def __str__(self):
        return "ParseException" + (f": {self.args[0]}" if self.args else "")


@dataclass
class CmpResult:
    cpi_etiss: float
    cpi_verilator: float
    sum_diff: int
    n_instrs: int
    vstats: VectorStats = field(default_factory=VectorStats)

    @property
    def cpi_error_pct(self) -> float:
        return (self.cpi_etiss / self.cpi_verilator - 1) * 100

    @property
    def adi(self) -> float:
        return self.sum_diff / self.n_instrs

    def printout(self, name: str) -> None:
        # NOTE: scripts/calib/*.py parse "CPI Error <x>% | ASD <n>"; keep the format.
        abs_err = abs(self.cpi_error_pct)
        col_err = red if abs_err >= 5.0 else blue if abs_err >= 2.5 else green
        col_adi = red if self.adi >= 0.25 else blue if self.adi >= 0.1 else green
        success(
            name,
            f"CPI ETISS {self.cpi_etiss:.4f} | CPI RTL {self.cpi_verilator:.4f} | "
            f"CPI Error {col_err(f'{self.cpi_error_pct:.4f}')}% | ASD {self.sum_diff} | "
            f"ADI {col_adi(f'{self.adi:.4f}')}",
        )
        for line in self.vstats.lines(self.n_instrs, self.sum_diff):
            print(line)


# --------------------------------------------------------------------------
# Parsing
# --------------------------------------------------------------------------
ADDR_MASK = 0x7FFFFFFF  # the Vicuna2 testbench ignores bit 31: code runs at both aliases


class SymbolMap:
    """PC -> (function, offset), from the symbol lines of an objdump.

    The ETISS and RTL binaries are linked separately (different runtimes), so
    the same instruction has different absolute PCs and immediates; its
    position relative to its function is the same on both sides."""

    def __init__(self, dump_file: pathlib.Path, offset: int = 0):
        syms = []
        with open(dump_file, encoding="utf-8") as f:
            for line in f:
                m = re.match(r"([0-9a-f]+) <([^>]+)>:", line)
                if m:
                    syms.append((int(m.group(1), 16) & ADDR_MASK, m.group(2)))
        syms.sort()
        self.addrs = [a for a, _ in syms]
        self.names = [n for _, n in syms]
        self.offset = offset

    def locate(self, pc: int) -> tuple[str, int]:
        pc = (pc - self.offset) & ADDR_MASK
        i = bisect.bisect_right(self.addrs, pc) - 1
        return (self.names[i], pc - self.addrs[i]) if i >= 0 else ("?", pc)


def read_label_addresses(dump_file: pathlib.Path) -> tuple[int, int]:
    """(start, end) addresses of the match labels in an objdump; 0 if missing."""
    start = end = 0
    with open(dump_file, encoding="utf-8") as f:
        for line in f:
            if f"<{START_LABEL}>:" in line:
                start = int(line.split(" ")[0], 16)
            elif f"<{END_LABEL}>:" in line:
                end = int(line.split(" ")[0], 16)
    return start, end


def read_addresses(
    verilator_dump_file: pathlib.Path,
    etiss_dump_file: pathlib.Path,
    verilator_addr_offset: int = 0,
) -> dict[str, int] | None:
    """Start/end addresses on both sides, or None if any is missing.

    ``verilator_addr_offset`` maps objdump (logical) addresses to the address
    space of the Verilator itrace (cv32a60x records physical PCs).
    """
    fname = "read_addresses"
    addrs = {}
    for side, dump in (("e", etiss_dump_file), ("v", verilator_dump_file)):
        try:
            start, end = read_label_addresses(dump)
        except OSError:
            error(fname, f"Could not read dump {dump}")
            return None
        if not start or not end:
            error(fname, f"{START_LABEL}/{END_LABEL} not found in {dump}")
            return None
        offset = verilator_addr_offset if side == "v" else 0
        addrs[f"{side}_start"], addrs[f"{side}_end"] = start + offset, end + offset
    return addrs


def parse_etiss_line(line: str) -> tuple[int, int, str]:
    """(pc, encoding, instr name) of an ETISS assembly trace line."""
    try:
        f = line.split(" ")
        return int(f[0], 16), int(f[4], 2), f[2]
    except (IndexError, ValueError) as exc:
        raise ParseException(f"ETISS trace line {line!r}") from exc


def parse_verilator_line(line: str) -> tuple[int, int, int, int]:
    """(pc, encoding, cycle, delta) of a Verilator itrace line."""
    try:
        f = line.split(",")
        return int(f[0], 16), int(f[1], 16), int(f[2]), int(f[3])
    except (IndexError, ValueError) as exc:
        raise ParseException(f"Verilator trace line {line!r}") from exc


def next_timing(timing: TextIO) -> list[str] | None:
    """Next ETISS timing line as fields, skipping repeated headers; None at EOF."""
    for line in timing:
        if not line.startswith("I"):
            return line.strip().split(",")
    return None


# --------------------------------------------------------------------------
# Comparison
# --------------------------------------------------------------------------
def analyze_traces(
    etiss_timing_path: pathlib.Path,
    etiss_trace_path: pathlib.Path,
    verilator_trace_path: pathlib.Path,
    match_path: pathlib.Path,
    addresses: dict[str, int],
    cycle_stage: str = CYCLE_STAGE,
    symbols: tuple[SymbolMap, SymbolMap] | None = None,
) -> tuple[CmpResult | None, bool]:
    fname = "analyze_traces"
    with open(etiss_trace_path, encoding="utf-8") as etiss_trace, open(
        verilator_trace_path, encoding="utf-8"
    ) as verilator_trace, open(etiss_timing_path, encoding="utf-8") as etiss_timing, open(
        match_path, "w", encoding="utf-8"
    ) as match_file:
        stages = etiss_timing.readline().strip().split(",")
        cyc_idx = stages.index(cycle_stage)

        # The ETISS trace skips the first instruction: drop it on the other two.
        etiss_timing.readline()
        verilator_trace.readline()

        # Skip to the start address on both sides.
        while True:
            timing = next_timing(etiss_timing)
            if timing is None:
                error(fname, "No ETISS start address found")
                return None, False
            pc_e, _, _ = parse_etiss_line(etiss_trace.readline())
            if pc_e == addresses["e_start"]:
                cycles_e_start = cycles_e_prev = int(timing[cyc_idx])
                break
        for line in verilator_trace:
            pc_v, _, cycles_v_start, _ = parse_verilator_line(line)
            if pc_v == addresses["v_start"]:
                break
        else:
            error(fname, "No Verilator start address found")
            return None, False

        n_instrs = sum_diff = 0
        n_desync, first_desync = 0, None
        pc_offset = addresses["v_start"] - addresses["e_start"]

        def same_instr(pc_e: int, pc_v: int) -> bool:
            if symbols:
                return symbols[0].locate(pc_e) == symbols[1].locate(pc_v)
            return (pc_v - pc_offset) & ADDR_MASK == pc_e & ADDR_MASK
        cycles_v = cycles_v_start
        vstats = VectorStats()
        while (timing := next_timing(etiss_timing)) is not None:
            pc_e, asm_e, instr = parse_etiss_line(etiss_trace.readline())
            pc_v, asm_v, cyc_v, delta_v = parse_verilator_line(verilator_trace.readline())

            if pc_e == addresses["e_end"] or pc_v == addresses["v_end"]:
                if pc_e != addresses["e_end"]:
                    warn(fname, "Did not reach end on ETISS")
                if pc_v != addresses["v_end"]:
                    warn(fname, "Did not reach end on Verilator")
                break

            cycles_v = cyc_v
            n_instrs += 1
            # Different instructions (function + offset) = different instruction
            # streams: the per-instruction deltas from here on compare different
            # instructions (functional mismatch). Encodings may legitimately
            # differ (separately linked ELFs: data addresses in immediates).
            if not same_instr(pc_e, pc_v):
                n_desync += 1
                if first_desync is None:
                    first_desync = (n_instrs, pc_e, asm_e, pc_v, asm_v)
            cycles_e = int(timing[cyc_idx])
            delta_e = cycles_e - cycles_e_prev
            cycles_e_prev = cycles_e
            diff = delta_e - delta_v
            sum_diff += abs(diff)
            vstats.add(instr, asm_e, abs(diff))

            # NOTE: scripts/calib/{cmp,stages}.py parse this format.
            match_file.write(
                f"{pc_e:08x} | {instr:10} | {asm_e:08x} | {asm_v:08x} | "
                f"dE: {delta_e:4} | dV: {delta_v:4} | diff: {diff:4} | "
                + "".join(f"{s}: {timing[i]} | " for i, s in enumerate(stages))
                + "\n"
            )

    if first_desync is not None:
        n, pc_e, asm_e, pc_v, asm_v = first_desync
        warn(
            fname,
            f"DESYNC: ETISS and RTL execute different instructions from match line {n} "
            f"(ETISS {pc_e:08x}: {asm_e:08x}, RTL {pc_v:08x}: {asm_v:08x}); "
            f"{n_desync} of {n_instrs} pairs differ, ASD/CPI are unreliable",
        )
    if n_instrs == 0:
        error(fname, "No instructions between start and end address")
        return None, False
    cpi_e = (cycles_e_prev - cycles_e_start) / n_instrs
    cpi_v = (cycles_v - cycles_v_start) / n_instrs
    return CmpResult(cpi_e, cpi_v, sum_diff, n_instrs, vstats), True


def compare_fast(
    etiss_dump_file: pathlib.Path,
    verilator_dump_file: pathlib.Path,
    etiss_timing_file: pathlib.Path,
    etiss_trace_file: pathlib.Path,
    verilator_trace_file: pathlib.Path,
    match_file: pathlib.Path,
    verilator_addr_offset: int = 0,
    cycle_stage: str = CYCLE_STAGE,
) -> tuple[CmpResult | None, bool]:
    """cycle_stage: ETISS stage whose time is the retire time (Vicuna2: EX_stg, CVA6/Ara: COM_stage)."""
    addresses = read_addresses(verilator_dump_file, etiss_dump_file, verilator_addr_offset)
    if addresses is None:
        return None, False
    symbols = (SymbolMap(etiss_dump_file), SymbolMap(verilator_dump_file, verilator_addr_offset))
    return analyze_traces(
        etiss_timing_file, etiss_trace_file, verilator_trace_file, match_file, addresses, cycle_stage, symbols
    )
