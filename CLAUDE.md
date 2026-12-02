# perf-est-v2: calibrating the Vicuna2 ETISS perf model against the RTL

Goal: the ETISS performance model of CV32E40X + Vicuna2 (`zvl128b` only) should match the Verilator RTL cycle for cycle.
The current state, the next steps, the RTL facts and the change history are in [SUMMARY.md](SUMMARY.md).
Read only the section you need, e.g. `sed -n '/^## RTL facts/,/^## Changes/p' SUMMARY.md`.
Evidence for each model change: Vicuna2 in [scripts/cs-diff_vicuna2.md](scripts/cs-diff_vicuna2.md), Ara in [scripts/cs-diff_ara.md](scripts/cs-diff_ara.md).

## Where things are

- DSL (the source of truth): `etiss-pe/code_gen/descriptions/core_perf_dsl/{CV32E40X_Vicuna2,Vicuna2_Pipeline,Vicuna2_uAMapping}.corePerfDsl`
- Hand-written timing models: `etiss-pe/etiss-perf-sim/etiss/PluginImpl/SoftwareEvalLib/libs/backends/libs/externalModels/include/models/Vicuna2/*.h`
- Batch post-processing: `scripts/compact-schedule.py` (config tables at the top)
- Calibration tools: `scripts/calib/` (`cmp.py`, `stages.py`, `vcd.py`, `regress.py`, `rebuild_regress.sh`, `embench.py`)
- Test patterns: `programs/src/simple-patterns/src/*.S`
- Traces: `/mnt/traces_ram/{verilator,match}/` (RAM disk)
- RTL version: pinned in `rtl/rtl-pins.lock`; `scripts/rtl_pins.sh check|checkout|pin`. Run `check` before trusting RTL traces.
- Verilator testbench: `rtl/vicuna2/verilator/common/` (generic) + `<core>/tb_core_<core>.cpp` (core signals).
  Options: `--itrace`, `--trace <vcd> [--trace-start N --trace-end N]`, `--commit <prefix>` (xreg/vreg write logs).

## Hard rules

- Only `zvl128b`. Ignore the other VLEN variants, `CV32A60X_*`, and `tuned_models/`.
- Run ETISS comparisons one at a time. Parallel runs race on the shared trace files.
- Don't rerun Verilator when `/mnt/traces_ram/verilator/<t>_Verilator_trace.txt` exists.
- Known RTL bug, not a model error: the RTL hangs on a second `vredsum` followed by `vmv.x.s`.
- Each model change needs an RTL root cause (waveform or a minimal pattern), not curve fitting.
  Vicuna2: log it in `scripts/cs-diff_vicuna2.md` and add a row to the history table in SUMMARY.md.
  Ara: log it in `scripts/cs-diff_ara.md` and update `ARA_SUMMARY.md` (state table and change history).
- Don't commit unless asked. Work stays on branch `v2`.

## Skills

- `/calib-loop`: edit → regenerate → rebuild → regress against the last result
- `/investigate-mismatch <t>`: narrow a per-instruction diff down to an RTL cause
- `/new-pattern <name>`: add and build a `calib_*.S` pattern

## Ara (CVA6 + Ara, 2 lanes, VLEN 2048) — second platform

Model status, changes and open points: [ARA_SUMMARY.md](ARA_SUMMARY.md). Timing description: [rtl/ara/TIMING.md](rtl/ara/TIMING.md).

```sh
scripts/build_ara_verilator.sh                    # RTL model -> rtl/ara/build/2_lanes (Ara's own Verilator)
python3 scripts/make_rv64v_arch.py                # ETISS arch RV64IMACFDV_zvl2048b (from RV64IMACFD + zvl128b; M2-ISA-R etiss_writer is broken)
etiss-pe/gen_ara.sh && etiss-pe/etiss-perf-sim/rebuild.sh   # perf model Ara_zvl2048b (CVA6_Ara.corePerfDsl)
cd programs/build-ara && make                     # cmake -DPLATFORM=ara, toolchain ~/opt/rv64gcv (medany newlib)
cd scripts/comparison_ara && python3 runner.py --suite simple-patterns   # or -t <embench>
```
- RV64 patterns: `programs/src/simple-patterns/src-ara/`. Retire stage on the ETISS side: `COM_stage`.
- Ara ELFs are linked with 64 B section alignment and without linker relaxation, so caches and instruction streams line up with the ETISS ELFs (see ARA_SUMMARY.md).
- Ara calibration: the runner also writes the RTL event trace `/mnt/traces_ram/ara/<t>_Ara_atrace.txt`.
  `scripts/calib/ara_atrace.py <t>` (RTL timeline); `ARA_MODEL_TRACE=<f> runner.py ...` and then
  `scripts/calib/ara_model_vs_rtl.py <t> <f>` (model vs RTL per vector instruction).
  `scripts/calib/ara_rebuild_cmp.sh [--gen] --suite simple-patterns` (rebuild and compare, CPI/ASD lines only).
- Instruction groups are generated: edit `scripts/gen_ara_instr_groups.py`, not `Ara_Instructions.corePerfDsl`.
- C++ models: `etiss-pe/.../externalModels/include/models/Ara/`.
