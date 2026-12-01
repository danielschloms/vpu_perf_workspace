---
name: new-pattern
description: Add a new calib_*.S assembly micro-benchmark to simple-patterns, build its ETISS and Verilator binaries, and get a first comparison.
---

# New calibration pattern: `calib_<name>`

1. Copy the structure of the closest existing pattern, e.g. `programs/src/simple-patterns/src/calib_war.S`. Read only its first ~40 lines for the prologue and epilogue.
   Keep it minimal: one `vsetvli` per configuration under test, a few NOP-separated repetitions, and no second `vredsum` → `vmv.x.s` (known RTL hang).
2. Build:
   `cd programs/build && cmake . > /dev/null && make calib_<name>_etiss calib_<name>_verilator 2>&1 | grep -m10 -iE 'error|warning'`
3. Compare: `python3 scripts/calib/cmp.py calib_<name> --only-diff` (this runs Verilator once).
4. Add `calib_<name>` to the regression list in `.claude/skills/calib-loop/SKILL.md` and in the `rebuild_regress.sh` call in SUMMARY.md.
   Adding it to `SIMPLE_PATTERNS_TESTS` in `scripts/comparison/runner.py` is still an open task.
