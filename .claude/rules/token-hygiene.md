# Token hygiene: never dump large files

These files are huge. Never `cat`/Read them whole:

| File | Size | Use instead |
|---|---|---|
| `/mnt/traces_ram/match/*_match.txt` | ~30 columns per line, thousands of lines | `scripts/calib/cmp.py <t> --no-etiss --only-diff`, `scripts/calib/stages.py <t> <pc> <n>` |
| `/mnt/traces_ram/verilator/*_trace.txt` | up to 100 MB | `grep -m` on a PC, or `cmp.py` |
| `*.vcd` | very large | `scripts/calib/vcd.py list` / `vcd.py dump <vcd> <t0> <t1> ...` over a narrow window |
| Generated C++: `*_SchedulingFunction.cpp`, `*_InstructionMonitors.cpp`, `*_InstructionPrinters.cpp`, `ArchImpl/**/*Instr.cpp`, `code_gen/out/**` | > 500 KB | `grep -n -m5 'name'` then `sed -n 'a,bp'`. Edit the DSL, never the generated output. |
| `programs/build/src/*/<t>_etiss_dump.txt` | full disassembly | `grep -n -A20 '<label>'` |
| `out.corePerfDsl` | preprocessed DSL | read the source `.corePerfDsl` files instead |

Also:
- Build and generator output: redirect to a log and `grep -m5 -i error` it (as `rebuild_regress.sh` does). Never stream it.
- `regress.py` output: diff it against `results/regress_U.txt` (or the latest) and show only the changed lines.
- Embench: `cmp.py <t> --suite embench-iot --no-etiss --only-diff | sort -k<diff col> | head`. Don't print the whole program.
- DSL files are 200–950 lines. Grep for the group or resource name first, then read that range.
- When you need RTL facts or history, read only that section of `SUMMARY.md`.
