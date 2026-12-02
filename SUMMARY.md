# Session summary: calibrating the Vicuna2 perf model against the RTL

Goal: an accurate ETISS performance model of CV32E40X + Vicuna2. Only the `zvl128b` variant is generated and compared; ignore the other VLEN variants for now. Each model change was traced to a root cause in the RTL, measured with Verilator.

Known and ignored: the RTL hangs on a second `vredsum` followed by `vmv.x.s` (an RTL bug).

## Status

| Metric | Start | Now |
|---|---|---|
| Regression total ASD (simple patterns, `calib_*`, edn) | 3626 | 46 |
| edn | CPI −4.85 %, ASD 1973 | CPI −0.05 %, ASD 16 |
| Other Embench | — | 14 of 17 exact; matmult-int −0.21 %, nettle-sha256 +0.13 %, **qrduino −2.85 %, picojpeg −3.52 %** |

ASD is the sum over all instructions of |ETISS delta − RTL delta|, where a delta is the number of cycles until the next instruction retires.

Nothing is committed. Work is on branch `v2`. Uncommitted:
- `scripts/compact-schedule.py` and `scripts/cs-diff_vicuna2.md`
- the DSL files
- the Vicuna2 model headers
- the new `calib_*.S` patterns

## Next steps

0. **qrduino desync (2026-12-01).** ETISS and the RTL execute *different instruction streams*, so the
   per-instruction ASD/CPI for qrduino are not timing errors. `fastcomparison` prints `DESYNC` when the PCs
   differ (compared modulo bit 31; encodings may differ in data-address immediates).
   - qrduino: from match line 138430, `bltu s8,a3` at 0x1010a8 (`badness < mindem` in `qrencode()`).
     Taken per mask iteration: host-native reference 0,1; ETISS 0,1; **RTL 0,5**. The RTL computes wrong
     `badcheck()` values. `verify_benchmark` passes anyway, because it only checks the pre-mask frame copy.
   - picojpeg does NOT desync (its differing encodings are only data-address immediates: the ETISS
     and RTL ELFs are linked separately). Its -3.5 % is a real timing error.
   - Suspect: the RTL submodule is 13 commits past the recorded `a7ac10f`, at `ec5cd85`
     (redsum, vregpack/unpack, unit wrapper, single write port). The model was built 2026-11-09.
   - Still wrong with vicuna2_core `231efbb` (pulled 2026-12-01).
   - Next: run the model with `--commit <prefix>` (xreg/vreg write logs) and diff `badcheck()` against ETISS,
     or rebuild at `a7ac10f`.
   - Until then, qrduino's masked-memory hot spots in step 1 may be artefacts; picojpeg's are real.

1. **Masked memory ops (qrduino, picojpeg).** The hot spots:
   - Masked indexed loads (`vluxei32 … v0.t` at e8/mf2, off by −16 to +9 per instruction).
   - Mask logic (`vmor.mm`, `vmand.mm`, `vmnor.mm`), and `vmerge`/`vmv1r` (picojpeg).
   - Masked unit-stride and strided accesses (`vle16 … v0.t`, `vlse16 … v0.t`).
   - The `vsetvli` right after a masked load (−1).

   `VectorLSElmDelay` assumes the cost doesn't depend on the mask; that is probably wrong. Write a `calib_mask.S` and trace it in the waveform.
2. Small leftovers:
   - `load_sld_store` 16: slideup + slidedown + vadd at m ≥ 2, −1 (−3 at e32).
   - `calib_edn` 4: the `bne` after `vs2r`, 1 cycle late in the RTL.
   - `crit_toy` 3, `vmacc_inplace_ilp` 2, `load_gather_store` 2 (a `vle32` after `vid`), `calib_war` 2.
3. Add the `calib_*` patterns to `SIMPLE_PATTERNS_TESTS` in `scripts/comparison/runner.py`.
4. Commit.

## Workflow

```sh
# 1. DSL -> generated code (also deploys into etiss_plugins)
etiss-pe/gen_vicuna.sh
# 2. Batch compaction
cd scripts && python3 compact-schedule.py --vlen 128
# 3. Build ETISS
etiss-pe/etiss-perf-sim/rebuild.sh
# 4. Compare one test (runner.py runs Verilator only if its trace is missing, or with --rerun-verilator;
#    it also prints vector instruction counts, masked counts and ASD per unit)
cd scripts/comparison && python3 runner.py --suite simple-patterns -t <test> --no-build --keep-traces
#    embench: omit --suite
```

**RTL traces.** If `/mnt/traces_ram/verilator/<t>_Verilator_trace.txt` already exists, don't rerun Verilator. Otherwise, from `programs/build/src/simple-patterns` (or `embench-iot`):

```sh
rtl/vicuna2/build/cv32e40x/rv32im_zve32x_zvl128_vl32/verilated_model \
  prog_<t>_verilator.txt 1 32 4194304 1 1 <t>_verilator 128 0 \
  --itrace /mnt/traces_ram/verilator/<t>_Verilator_trace.txt [--trace <file>.vcd]
```

`--trace` writes a VCD with one dump per cycle. Its timestamps use the same cycle counter as the itrace. Useful signals, all under `TOP.vproc_top.v_core.`:

| Signal | Meaning |
|---|---|
| `xif_issue_if.issue_valid` / `issue_ready` | X-interface issue |
| `pop_pipeline_disp` | Dispatch-queue pop (the dispatch) |
| `pipe_instr_valid` / `pipe_instr_ready` | Bit 0 = V1 (LSU), bit 1 = V2 |
| `genblk6[N].pipe.genblk1.pipeline.unpack.vreg_rd_req_o` | Register reads; N = 0 (V1) or 1 (V2) |
| `vreg_wr_req`, `pipe_vreg_wr_addr` | Register writes |
| `pend_vreg_wr_map` | Pending-write bitmap |
| `TOP.vec_mem_req_o[0]` | Vector memory requests |
| `core.instruction_wb_pc` | Scalar WB stage PC |

**New patterns.** Add the `.S` file to `programs/src/simple-patterns/src/`, then in `programs/build` run `cmake . && make <t>_etiss <t>_verilator`.

Outputs:
- Match files: `/mnt/traces_ram/match/<t>_128x32_match.txt`. Per instruction they hold `dE`/`dV` deltas and all ETISS stage times.
- Disassembly: `programs/build/src/<suite>/<t>_etiss_dump.txt`.

## Tools (`scripts/calib/`)

| Tool | Purpose |
|---|---|
| `cmp.py <t> [--suite embench-iot] [--all] [--no-etiss] [--only-diff]` | Per-instruction E/R deltas next to the disassembly. Runs Verilator only if the trace is missing. |
| `stages.py <t> <pc_hex> <n>` | ETISS stage times (V_ID, V_IQ, V_DISP, unpack, pack) from the match file |
| `vcd.py list <vcd> <regex>` / `vcd.py dump <vcd> <t0> <t1> <signal-suffix>...` | Per-cycle table of signals from a VCD |
| `regress.py [calib_*...]` | Sequential regression: CPI error and ASD per test, plus the total |
| `rebuild_regress.sh <name> [calib_*...]` | compact-schedule → rebuild → regress; writes `results/<name>` and prints it next to the baseline. Run `gen_vicuna.sh` first if the DSL changed. |
| `embench.py` | All Embench benchmarks against their existing RTL traces |

`results/` holds `regress_baseline.txt` (the start), `regress_U.txt` (the latest, total 46) and `embench_U.txt`.

The current regression call:

```sh
scripts/calib/rebuild_regress.sh regress_X.txt calib_deplat calib_chain calib_fir calib_red1 calib_red2 calib_red3 calib_red4 calib_red5 calib_red6 calib_frac calib_widening calib_v2dep calib_war calib_edn calib_xdep
```

Run ETISS comparisons strictly one at a time. Parallel runs race on the shared trace files.

## RTL facts established

Waveform-measured unless noted.

- **Front end:**
  - Issue happens in scalar ID, into a 4-entry fall-through dispatch queue.
  - The pop (dispatch) is 1 cycle after issue, and the scalar core retires 1 cycle after the pop.
  - The model's `V_DISP_stg` is pop + 2. That is the start of unpack, and the unpack delays are calibrated to it.
- **Dispatcher:** dispatches in order and checks only WAW, against a pending-write bitmap. A bit clears on the granted register write. No WAR protection exists: the pending-read signals are unconnected.
- **V2 pipeline:**
  - The next instruction is dispatched (popped) 5 cycles after the previous instruction's last register read. In model terms, that is `V2_Unpack_stg + 3`.
  - Independent ops take 4·n + 3 cycles each, where n is the number of batches.
- **Widening/narrowing batches:** widening runs 2·LMUL batches and reads a source register every second batch. Narrowing reads its 2·LMUL wide source registers one by one.
- **Reductions:** only `vd` (a single register) is marked pending. The end costs log₂(32/SEW) extra cycles.
- **Register write port:** a single port (`VPORT_WR_CNT = 1`) shared by V1 and V2; the oldest instruction wins.
- **Unit-stride:**
  - 1 cycle per 32-bit word aligned, 3 misaligned (−1 on the last word).
  - Words = `max(1, VLEN·EMUL/32)` with EMUL = EEW/SEW·LMUL.
  - Whole-register accesses always move full registers.
  - `vlm`/`vsm` behave like EEW = 8.
- **Element-wise access** (strided, segment, indexed): 1 cycle per element aligned, 3 misaligned, always over VLMAX elements.
- **Slide-down:** `+min(⌊offset_bytes/4⌋, group_words − 1)` cycles; `vslide1down` +0.
- **`vmv.x.s`:**
  - Dispatch needs the instruction to be committed, i.e. the previous instruction has left scalar WB.
  - Only element 0 is unpacked.
  - A dependent scalar instruction can leave ID 1 cycle after the scalar pipeline is released.
- **Scalar → vector:**
  - Vector instructions need `x[rs1]` valid in ID, so a load-use costs +1.
  - A CSR access to a vector CSR stalls the next issue by 1 cycle (`csr_access_stall`).

## Changes made (details and evidence in `scripts/cs-diff_vicuna2.md`)

**`scripts/compact-schedule.py`.** Refactored earlier; the output was verified byte-identical. Config tables and rules:
- `BATCH_COUNT`: widening `.vx` and narrowing run 2·LMUL batches.
- `GROUP_BATCH_GETTERS`:
  - indexed groups use `getIndexVs2(batch_i)`;
  - widening groups use `getVs1/2(batch_i / 2)`.
- `NARROWING_GROUPS`: `setVd(batch_i / 2)` on odd batches only.
- `PER_BATCH_DELAY_MODELS` adds `vectorLSUnitDelay`, `vectorSldDownDelay` and `vectorRedDelay`.
- `WAW_EXTRA_DELAY = {"V2": 2}`.
- `QUEUE_FREE_BEFORE_DISPATCH = 2`: the `V_IQ_stg` line uses `max(V_DISP_stg, 2) - 2`, and the `V_DISP` line gets `V_DISP_stg + 1`.
- `SHARED_WRITE_PORT`: `claimWritePort()` before each `setVd(batch_i, …)`.
- `add_cross_pipeline_dependencies()`:
  - `V_ID` ≥ `SCALAR_ID_LEAVE`;
  - V1 dispatch ≥ `V1_Pack + 2`;
  - V2 dispatch ≥ `V2_Unpack + 3`;
  - the queue-slot rule.

**Models** (`etiss-pe/etiss-perf-sim/etiss/PluginImpl/SoftwareEvalLib/libs/backends/libs/externalModels/include/models/Vicuna2/`):
- **`VectorBatchHandModel.h`:**
  - `getIndexVs2`;
  - a WAW array with `setVd(i, ts, wawDelay)` and `maxWawTime`;
  - `getMaxVdReg`, `claimWritePort`;
  - VCsr signal: `setVCsrSignal`, `getVCsrSignal`, `isVectorCsr`, `csrAddr_ptr`.
- **New:** `VectorLSUnitDelay.h` (alignment, fractional EMUL, `lsWhole`), `VectorSldDownDelay.h`, `VectorRedDelay.h`.

**DSL** (`etiss-pe/code_gen/descriptions/core_perf_dsl/`):
- **`CV32E40X_Vicuna2.corePerfDsl`:**
  - New trace values `rs1_data`, `lsWhole`, `csrAddr`, `sldOffset`.
  - Resource models `vectorLSUnitDelay`, `vectorSldDownDelay`, `vectorRedDelay`.
  - Slide-amount subsets `V_SLD_AMT_X/I/1`.
  - Mask load/store trace values (EEW 8).
  - `EX_VsetIssue` / `uA_EX_VsetIssue`.
  - `EX_VCsrIssue`, `uA_EX_VCsrIssue` (added to `Csr_Ra`/`Csr_X`), and `uA_ID_Req_VCsrSignal`.
- **`Vicuna2_Pipeline.corePerfDsl`:**
  - `MaxVdReg` and `VCsrSignal` connectors.
  - `V1_Unpack_Unit`, `V2_Unpack_Elem0`.
  - `V2_SLD_DOWN (vectorSldDownDelay)`, `V2_REDSUM/REDMINMAX (vectorRedDelay)`, `V2_Pack_X (2)`.
- **`Vicuna2_uAMapping.corePerfDsl`:**
  - `uA_V_SCALAR_` requests the VCsr signal.
  - New `uA_V_SCALAR_RS1_`, used by groups that read `x[rs1]`; groups with `.vi`/`.wi` forms are excluded.
  - New `uA_V_DEC_ID_DISP_RED_` for reductions.
  - Unit-stride, whole-register and mask groups use `uA_V1_Unpack_Unit`.
  - `vmv.x.s` uses `Elem0`; `vmv.x.s` and `V_XRESULT` use `uA_V2_Pack_X`.
  - vset groups use `uA_EX_VsetIssue`.

**Calibration patterns** in `programs/src/simple-patterns/src/`:
- `load_store_misaligned`
- `calib_widening`, `calib_v2dep`, `calib_deplat`, `calib_chain`, `calib_fir`
- `calib_red1`–`6`
- `calib_frac`, `calib_war`, `calib_edn`, `calib_xdep`

## History (regression total ASD)

| Step | Change | Regression total ASD |
|---|---|---|
| baseline | — | 3626 |
| A–I | widening `.vx` batches; V2 dispatch rule; WAW +2; V_ID after scalar ID; vset release from ID; `vmv.x.s` Elem0; `SCALAR_ID_LEAVE`; reductions without the group WAW check | 632 |
| J | WAW on the single reduction `vd` | 532 |
| K | Fractional EMUL for unit-stride | 505 |
| L, M | Dispatch-ahead and WAW split (later reverted) | 337 |
| N | Shared write port | 338 |
| O | Queue-slot rule (replaces L and M) | 265 |
| P | Narrowing/widening batches | 187 |
| Q | Scalar `rs1` dependency and vector CSR stall | 145 |
| R, S | Slide-down offset | 94 |
| T | Mask loads with EEW = 8, reduction tail | 52 |
| U | `vmv.x.s` writes `Xd` | 46 |

From step O on, the totals also include patterns added in that step (`calib_war`, `calib_edn`, `calib_xdep`). Each of those was exact or nearly so when added.
