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
