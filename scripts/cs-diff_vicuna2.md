# compact-schedule.py: changes

`compact-schedule.py` post-processes the generated `<variant>_SchedulingFunction.cpp`:

- It extracts one group function per instruction group (`<variant>_GroupSchedulingFunction.cpp/.hpp`), with the vector pipeline section turned into a loop over batches.
- It rewrites the per-instruction lambdas so they only call their group function (`<variant>_ResultSchedulingFunction.cpp`).

This change restructures the script for readability and robustness, and adds one intended change to the model: the index-operand dependency of indexed loads/stores.

## Output changes

**Unchanged with the override disabled.** Run on copies of all 5 VLEN inputs with `GROUP_BATCH_GETTERS` cleared, the new script's output is byte-identical to the old script's: all four outputs per variant, `CMakeLists.txt` included.

**Intended change: index register dependencies.** In the four indexed groups (`V_Load_Index`, `V_Load_Index_Seg`, `V_Store_Index`, `V_Store_Index_Seg`), the index operand request now calls `getIndexVs2(batch_i)` instead of `getVs2(batch_i)`. In zvl128b that changes exactly 4 lines:

```diff
-n_uA_V1_Unpack_Req_Vs2 = std::max({n_V_DISP_stg, perfModel->vectorBatchHandModel.getVs2(batch_i)});
+n_uA_V1_Unpack_Req_Vs2 = std::max({n_V_DISP_stg, perfModel->vectorBatchHandModel.getIndexVs2(batch_i)});
```

`getVs2(batch_i)` assumed batch *i* reads index register `vs2+i`. That is wrong in two ways:

- The index group has its own EMUL (index EEW / SEW × LMUL).
- The RTL re-reads the same index group for every segment field.

As a result, `vluxseg4ei8` at e8/m1 depended on `vs2+1..3`, which aren't index registers, and `vluxei32` at e8/m1 ignored `vs2+1..3`, which are.

The new getter `getIndexVs2(batch)` lives in `models/Vicuna2/VectorBatchHandModel.h` (backends `externalModels`), together with a private helper `getVlmax()`. For a batch it:

1. Maps the batch to its data register within the field: `batch % LMUL`.
2. Takes that register's element range, `[r·VLEN/SEW, (r+1)·VLEN/SEW)`, capped at VLMAX for fractional LMUL.
3. Returns the latest ready time over all index registers that hold those elements' indices (index EEW = `lsWidth`).

A standalone C++ test checked these cases (VLEN=128), all passing:

| Instruction, vtype | Batches | Index registers per batch |
|---|---|---|
| `vluxseg4ei8`, e8 m1 | 4 | v0, v0, v0, v0 (reused per field) |
| `vluxei32`, e8 m1 | 1 | v0–v3 |
| `vluxei8`, e32 m4 | 4 | v0 for all (shared) |
| `vluxseg2ei16`, e8 m2 | 4 | v0–v1, v2–v3, v0–v1, v2–v3 |
| `vluxei32`, e8 mf2 | 1 | v0–v1 (VLMAX = 8) |
| `vluxei16`, e32 m8 | 8 | v0, v0, v1, v1, v2, v2, v3, v3 |

Register numbers are relative to `vs2`.

**Follow-up: unit-stride misalignment (fix 2).** `vectorLSUnitDelay` was added to `PER_BATCH_DELAY_MODELS`. `V_Load`/`V_Store` now use the new `V1_Unpack_Unit` resource (model `models/Vicuna2/VectorLSUnitDelay.h`, trace `rs1_data`) instead of `V1_Unpack_Fixed`, so their unpack delay is generated as `vectorLSUnitDelay.getDelay(batch_i, <n_batches>)`. The script itself needed no other change: the new resource name already matches `UNPACK_CALC_RE` and `BATCH_START_RE`.

## Calibration against the RTL

Further changes to the generated code, each traced to a root cause in the RTL. Each was measured with Verilator: the instruction trace, and for the pipeline-timing rules the VCD waveform. Unless noted, a change is a config table in the script.

| Change | Config / function | Generated code | RTL root cause |
|---|---|---|---|
| Widening `.vx` runs 2·LMUL batches like `.vv`. | `BATCH_COUNT` | Batch loop bound | Widening `.vx` and `.vv` decode identically: one batch per destination register. |
| Widening: batch i reads source register i/2. | `GROUP_BATCH_GETTERS` (`_WIDENING_GETTERS`) | `getVs1/2(batch_i / 2)` | One source read every second batch. |
| Narrowing runs 2·LMUL batches; destination register i/2 is written after batch i+1. | `BATCH_COUNT`, `NARROWING_GROUPS` | `if (batch_i % 2) …setVd(batch_i / 2, …)` | The unpack reads the 2·LMUL wide source registers one by one (waveform: 4 reads, 4 cycles apart, at e16/m2). |
| V2 dispatch is 3 cycles after the previous instruction's last unpack. | `add_cross_pipeline_dependencies()` | `perfModel->V2_Unpack_stg + 3` in `n_V_DISP_stg` | Waveform: queue pop 5 cycles after the last register read. |
| WAW: dispatch waits until the earlier V2 result is 2 cycles past readable. | `WAW_EXTRA_DELAY` | `setVd(batch_i, n_V2_Pack, 2)` | The pending-write bit clears on the granted register write, and the dispatcher checks only WAW. |
| The vector unit receives an instruction only when it leaves scalar ID. | `add_cross_pipeline_dependencies()`, `SCALAR_ID_LEAVE` | `n_V_ID_stg` includes `std::max(n_ID_stg + 1, getWbFreeSignal()) - 1` | X-interface issue happens in ID; an in-order scalar core holds it behind a stalled vector instruction. |
| An instruction takes its predecessor's queue slot 2 cycles before that one reaches `V_DISP_stg`; dispatch stays in order. | `QUEUE_FREE_BEFORE_DISPATCH` | `n_V_IQ_stg`: `max(V_DISP_stg, 2) - 2`; `n_V_DISP_stg`: `V_DISP_stg + 1` | Waveform: a 4-entry fall-through queue is popped 1 cycle after issue, and the scalar core retires 1 cycle after the pop. `V_DISP_stg` (start of unpack) lies 2 cycles after the pop. |
| Register writes of both pipelines share one write port; the older instruction wins. | `SHARED_WRITE_PORT` | `n_X_Pack = claimWritePort(n_X_Pack)` before each `setVd(batch_i, …)` | `VPORT_WR_CNT = 1`; the arbiter grants by age. |
| Per-batch delays for slide-down and reductions. | `PER_BATCH_DELAY_MODELS` (+ `vectorSldDownDelay`, `vectorRedDelay`) | `getDelay(batch_i, n)` | See the model table below. |

Two experiments in between were reverted because the waveform contradicted them:
- dispatching V2 instructions early into a pipeline input register;
- splitting WAW into a dispatch part and an unpack part.

The queue-slot rule above replaces both.

### Model and DSL changes this relies on

Models are in `externalModels/include/models/Vicuna2/`; DSL files are in `code_gen/descriptions/core_perf_dsl/`.

| Change | Where | RTL measurement |
|---|---|---|
| `getIndexVs2(batch)` (fix 1, see above). | `VectorBatchHandModel.h` | — |
| Separate WAW readiness per register: `vectorRegisterWawReady`, `setVd(i, ts, wawDelay)`, `getMaxVdGroup*` use `maxWawTime`. | `VectorBatchHandModel.h` | See `WAW_EXTRA_DELAY`. |
| Reductions check WAW on vd only (`getMaxVdReg`, `uA_V_DISP_Req_MaxVdReg`, `uA_V_DEC_ID_DISP_RED_`). | Header, `Vicuna2_Pipeline`, `Vicuna2_uAMapping` | `vproc_pending_wr.sv` marks a single register for REDSUM/REDMINMAX. |
| `claimWritePort(cycle)` | `VectorBatchHandModel.h` | See `SHARED_WRITE_PORT`. |
| Unit-stride delay: `max(1, VLEN·EMUL/32)` words with EMUL = EEW/SEW·LMUL; whole-register accesses (`lsWhole`) always use a full register; misaligned is 3 per word, minus 1 on the last. | `VectorLSUnitDelay.h`; trace `rs1_data, vtype, lsWidth, lsWhole` | `calib_frac`: EMUL 1, ½, ¼ → 11, 9, 8 cycles. |
| Mask loads/stores (`vlm`/`vsm`) use the unit-stride model with EEW = 8. | `V_Load_Mask`, `V_Store_Mask` | `load_gather_store`: `vlm` at e16 = 9, at e32 = 8 cycles. |
| Slide-down skips `min(⌊offset_bytes/4⌋, group_words − 1)` extra cycles in the first batch; `vslide1down` skips none. | `VectorSldDownDelay.h`, trace `sldOffset` (subsets `V_SLD_AMT_X/I/1`) | `load_sld_store` |
| Reductions add log₂(32/SEW) cycles in the last batch. | `VectorRedDelay.h`, `V2_REDSUM`/`V2_REDMINMAX` | +2 at e8, +1 at e16, 0 at e32. |
| `vmv.x.s` unpacks element 0 only (1 cycle). | `V2_Unpack_Elem0` | — |
| `vmv.x.s`, `vcpop` and `vfirst` write their scalar result (`uA_V2_Pack_X`, `V2_Pack_X (2)`). | `Vicuna2_Pipeline`, `Vicuna2_uAMapping` | A dependent scalar instruction can leave ID 1 cycle after the scalar pipeline is released. |
| `vset*` releases its successors from its actual ID time (`uA_EX_VsetIssue`). | `CV32E40X_Vicuna2` | — |
| Vector instructions that read `x[rs1]` wait for it in scalar ID (`uA_V_SCALAR_RS1_`). Groups with `.vi`/`.wi` forms are excluded. | `Vicuna2_uAMapping` | `calib_xdep`: load-use stalls 1 cycle (RTL `source_xreg_valid`). |
| A CSR instruction on a vector CSR delays the next vector instruction by 1 cycle (`csrAddr`, `uA_EX_VCsrIssue`, `uA_ID_Req_VCsrSignal`). | `CV32E40X_Vicuna2`, header | `calib_xdep`: `csrr vlenb` followed by any vector instruction (RTL `csr_access_stall`). |

### Calibration patterns

These are in `programs/src/simple-patterns/src/`. They aren't in `runner.py`'s `SIMPLE_PATTERNS_TESTS` yet.

| Pattern | Covers |
|---|---|
| `load_store_misaligned` | Misaligned unit-stride, strided and segment accesses |
| `calib_widening` | Throughput of widening multiply and ALU ops |
| `calib_v2dep`, `calib_deplat`, `calib_chain`, `calib_fir` | V2 RAW and WAW latencies, V2 → V1 |
| `calib_red1`–`calib_red6` | Reductions and `vmv.x.s` |
| `calib_frac` | Fractional-EMUL unit-stride loads and stores |
| `calib_war` | Loads behind queued V2 work (no WAR check in the RTL) |
| `calib_edn` | The inner loop of edn |
| `calib_xdep` | Scalar → vector dependencies (load-use, vector CSR reads) |

The RTL waveform for a pattern comes from adding `--trace <file>.vcd` to the Verilator command line. Tracing is compiled into the model.

## Behaviour changes besides the output

| | Before | After |
|---|---|---|
| Writing outputs | Output files were opened for writing before parsing started, so a failure left them truncated. | Outputs are built in memory and written per file with an atomic replace (`.tmp` + `os.replace`), only after the variant was processed without errors. |
| Malformed input | `KeyError` / `IndexError` deep in the loop, or silently wrong output. | `CompactionError` with the variant and group name, and exit code 1. |
| Groups missing from the input | Silently skipped. | Warning on stderr, e.g. `no scheduling function found for groups ...`. |
| Command line | None; always all 5 VLENs in the default tree. | `--vlen N` (repeatable) and `--variants-dir DIR`. With no arguments it behaves as before. |
| `#include` of the group header | Written before every line containing `namespace` without `//`. | Written once. |

Errors that are now detected:

- A group has a batched section but no entry in `BATCH_COUNT`.
- A batched section is empty, or isn't terminated before its function ends.
- An operand dependency (`Req_VsN`) appears before the unpack delay is known.
- The input ends inside a group function or a scheduling-function body.
- A scheduling function's instruction belongs to no group.

## Structure

The old single loop with seven state flags is split into one class per output. Both are fed line by line from `compact_variant()`.

| Old | New |
|---|---|
| `group_batch_fun_mapping`, `batch_model_name` | `BATCH_COUNT`, `BATCH_MODEL` |
| Getter replacements hard-coded in `batch_static_replace()` | `BATCH_GETTERS` (default), `GROUP_BATCH_GETTERS` (per-group overrides) |
| `("vectorLSElmDelay", "vectorCompressDelay")` inline in `write_batch()` | `PER_BATCH_DELAY_MODELS` |
| `batch_static_replace()` | `to_batch_line(line, group)` |
| `hack_disp_dependency()` | `add_dispatch_pack_dependency()` |
| `process_batch_line()`, `write_batch()`, `write_batch_computations()` | `BatchSection.add()` / `.render()` |
| `found_extraction_fun()` and the extraction branch of `main()` | `GroupExtractor` |
| Result-file branch of `main()` (`fun_copy`, `result_paren_level`, `inline`) | `ResultWriter` |
| `get_header_cpp()`, `get_header_hpp()` | Inlined into `GroupExtractor.__init__()` |
| `write_cmake()` | `cmake_lists()` (returns the text) |
| — | `compact_variant()` (one variant, in memory), `write_atomic()` |

### Parsing

String slicing was replaced by named regexes:

| Purpose | Before | After |
|---|---|---|
| Instruction name of a lambda | Every group's instructions searched as `'"insn"' in line`, for every line | `INSN_NAME_RE` plus a dict lookup |
| Batch start / end | Substring checks | `BATCH_START_RE`, `BATCH_END_RE` |
| Variable declaration | `"uint64_t" in line and "=" not in line` | `VAR_DECL_RE` |
| First batched variable | `split(" ")[1][:-1]` | `VAR_DECL_RE` group |
| Unpack delay | Text after the first `+`, minus the last character | `UNPACK_CALC_RE` |
| Pipeline (V1/V2) of the unpack stage | `"V1" in calc_line` | `UNPACK_CALC_RE` group |
| Operand requests in the unpack stage | `"Req_VsN,"` substring, replacing all `Req_VsN` in the line | `OPERAND_REQ_USE_RE` (uses followed by `,` only) |

The old script also treated the `// V1_Unpack_stg` comment inside a batched section as another batch start. That was harmless there, because it only re-set a flag. The new code ignores start markers while a section is already open, so the collected lines aren't discarded.

## Running

```sh
cd scripts
python3 compact-schedule.py                 # all VLENs, default variants tree
python3 compact-schedule.py --vlen 128      # one variant
python3 compact-schedule.py --variants-dir /path/to/variants
```

`instrgroups.py` must be importable; it is when you run the script from `scripts/`. After regenerating, rebuild ETISS (`rebuild.sh`) so the changes take effect.

## Known follow-ups

The zvl64b, 256b, 512b and 1024b inputs have no scheduling functions for 14 groups, so the script warns for them. Those variants were generated from an older DSL and need regenerating from the current `CV32E40X_Vicuna2.corePerfDsl` before they can be compared with zvl128b. The 14 groups are:

- `V_ALU_Narrowing_vx`, `V_ALU_m`
- `V_GATHER_vv`, `V_GATHER_vx`
- `V_Load_Stride`, `V_Load_Seg`, `V_Load_Index`, `V_Load_Index_Seg`, `V_Load_Mask`
- `V_Store_Stride`, `V_Store_Seg`, `V_Store_Index`, `V_Store_Index_Seg`, `V_Store_Mask`
