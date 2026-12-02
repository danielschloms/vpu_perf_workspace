# Ara (CVA6 + Ara, 2 lanes, VLEN 2048): perf model status

Goal: the ETISS model `Ara_zvl2048b` (`etiss-pe/code_gen/descriptions/core_perf_dsl/CVA6_Ara.corePerfDsl`) should match the Ara Verilator RTL cycle for cycle.

- Timing description of the hardware: [rtl/ara/TIMING.md](rtl/ara/TIMING.md).
- Evidence for each model change (RTL source line and measured cycles): [scripts/cs-diff_ara.md](scripts/cs-diff_ara.md).
- The Vicuna2 counterpart of this file is [SUMMARY.md](SUMMARY.md).

## Current state (2026-12-02)

| Test | CPI ETISS | CPI RTL | Error | ASD |
|---|---|---|---|---|
| ara_alu | 7.48 | 7.45 | +0.4 % | 143 |
| ara_ldst | 8.89 | 8.98 | −1.0 % | 82 |
| ara_mul | 4.73 | 4.85 | −2.4 % | 96 |
| ara_sld | 6.26 | 6.35 | −1.3 % | 81 |
| ara_stld (new) | 2.65 | 2.84 | −6.4 % | 398 |
| ara_vl | 1.71 | 1.85 | −7.2 % | 25 |
| ara_vset | 1.82 | 1.97 | −7.4 % | 17 |
| matmult-int | 5.37 | 5.51 | −2.5 % | 4588 |
| crc32 | 1.50 | 1.51 | −1.0 % | 427 |
| aha-mont64 | 1.48 | 1.47 | +0.3 % | 1412 |

All tests stay in step with the RTL (no desync). The other Embench programs haven't been run against the current model yet. **edn fails its self-check on the RTL**: the testbench exits with status 1; ETISS passes.

Starting point this session (2026-12-02 morning), before any fix: the patterns diverged (stale traces), and the scalar CPI was ~5 (I$ bug).

| Test | morning (after the I$ fix) | ASD then | now |
|---|---|---|---|
| ara_alu / ara_ldst / ara_mul / ara_sld | −45 / −39 / −53 / −24 % | 2705 / 762 / 880 / 431 | 143 / 82 / 96 / 81 |
| matmult-int | −37 % | 31991 | 4588 |
| crc32 | −2 % | 17182 | 427 |

## Model structure

| Part | Where | What |
|---|---|---|
| CVA6 pipeline | `CVA6_Ara.corePerfDsl` | Taken from `CVA6.corePerfDsl`. Now single issue (`Issue(1)`; RTL `SuperscalarEn = 0`). |
| I$ | `models/Ara/AraICacheModel.h` | 4 KiB, 4 ways, 16 B lines, everything cacheable. Miss +6. A 32-bit instruction across a line also needs the next line. Refills wait for Ara's memory traffic (`Ic_mem`). |
| D$ | `models/Ara/AraDCacheModel.h` | 8 KiB, 4 ways, 32 B lines, everything cacheable. Hit 1. Misses wait for Ara's memory traffic (`Dc_mem`). |
| Branch prediction | `models/Ara/AraBranchPredictionModel.h` | Copy of the CVA6 model. Indirect calls are predicted from the BTB, as in CVA6's frontend. |
| Ara | `models/Ara/AraModel.h` | Event model: dispatcher, sequencer, lane hand-off, unit queues, serial units, chaining, reshuffle, WAIT_IDLE, the shared L2 port, and CVA6's memory ordering. `AraPres` hands it each vector instruction's arrival time; it returns the accept time (CVA6 commits at accept + 1). |
| Instruction groups | `scripts/gen_ara_instr_groups.py` | Generates `Ara_Instructions.corePerfDsl`. Also defines the compressed and FP groups (`CArith_*`, `CBranch`, `CJump*`, `CLoad*`, `FLoad`, `CStore*`, `FStore`) and the trace values `isize`, `araAns`, `araExec`. |

The other CVA6 targets (`CVA6.corePerfDsl`, `models/cva6/*`) are unchanged. All fixes are Ara-specific copies.

## Changes (newest last)

| Change | Effect | Evidence |
|---|---|---|
| `runner.py` reruns the RTL when the ELF is newer than its trace | The false DESYNCs are gone | cs-diff_ara.md, "stale RTL traces" |
| I$: every address cacheable, miss 6, refill shape; `main` aligned to 64 B in `src-ara/asm.h` | Scalar CPI 5 → 1.5 | "scalar front end" |
| RTL event trace `+atrace` and the tools `ara_atrace.py`, `ara_model_vs_rtl.py`, `ARA_MODEL_TRACE` | — | "event model" |
| AraModel event model, facts 1–13 | Pattern ASD 4944 → 428 | "event model" |
| New pattern `ara_stld`: vector store → load at the same or a different address, sizes 8/20/32, data from a `vadd`, store → scalar `ld`, load → store, matmult inner loop | — | "L2 port" |
| L2 port: store ack = issue + 3 (≥ load end − 4); store end = max(start + B + 12, load end + B + 5, producer end + B [+3 after VMFPU]); load ack ≥ store end − 8; load end = ack + B + 11/13; loads serial. B = bytes/8 | ara_stld cases 1–8 within ±1 | "L2 port" |
| D$ model (RTL geometry, misses behind Ara's port); compressed and FP loads/stores get the D$ path | matmult `c.ld` misses at the right time | "D$ / scalar" |
| Section alignment 64 B in the Ara link script (`runtime/ara/CMakeLists.txt`) | Same D$ line phase in the ETISS and RTL ELFs; matmult ASD 15.7k → 6.0k | "D$ / scalar" |
| `-mno-relax` / `--no-relax` for the Ara platform (`programs/CMakeLists.txt`) | Same instruction streams after relinking (gp relaxation differed) | "D$ / scalar" |
| Single issue, compressed ALU/branch/jump groups with register operands, D$ hit 1 | crc32 ASD 17182 → 427; aha-mont64 +0.3 % | "D$ / scalar" |
| BTB prediction for indirect calls | crc32 `auipc` after a call: 7 → 1 | "D$ / scalar" |
| Compare frees the VALU at T + 7; VALU↔VMFPU chain 9; no-source VALU op T + 4; scalar ld/st issue gate at the vector end − 1 | matmult ASD → 4588 | "D$ / scalar" |

## Open points, in order

1. **edn** fails on the RTL (ETISS passes). It needs its own investigation: the memory coherence between Ara's stores and CVA6's D$, or an RTL bug.
2. **matmult-int**: `vmadd` is +3 in 300 of 400 iterations; the copy-loop `ld`/`vle64` are −6 each.
3. **ara_stld −6 %**: the NOP blocks commit 2 per cycle more often in ETISS than in the RTL (dual commit, −1 per pair). This is the CVA6 commit model, not Ara.
4. **Front end**: an I$ miss right after a vector instruction costs +8 in the RTL vs +4 in the model; the NOPs after a vector store take +4 in the RTL.
5. **Reshuffle uop**: 37 cycles in ara_mul vs 31 elsewhere. The strided/indexed constants come from one sample each.
6. The remaining Embench programs haven't been run against the current model.

## Workflow

```sh
# after a model header / DSL / generator change
etiss-pe/gen_ara.sh                     # only after DSL or generator changes
scripts/calib/ara_rebuild_cmp.sh --suite simple-patterns
# per-instruction analysis of one test
cd scripts/comparison_ara && ARA_MODEL_TRACE=/tmp/m.txt python3 runner.py --suite simple-patterns -t ara_stld --keep-traces
python3 scripts/calib/ara_atrace.py ara_stld               # RTL: accept / issue / unit start-end per vector instruction
python3 scripts/calib/ara_model_vs_rtl.py ara_stld /tmp/m.txt
```
- After `programs/build-ara` is rebuilt, the runner reruns the RTL by itself, because the `_verilator` ELF is newer than its trace.
- RTL model: `scripts/build_ara_verilator.sh` (~30 s). The testbench has `+itrace` and `+atrace`.
