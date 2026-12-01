---
paths:
  - "etiss-pe/code_gen/descriptions/core_perf_dsl/**"
  - "etiss-pe/etiss-perf-sim/etiss/PluginImpl/SoftwareEvalLib/libs/backends/libs/externalModels/include/models/Vicuna2/**"
  - "scripts/compact-schedule.py"
---

# What to rerun after an edit

| Edited | Run |
|---|---|
| `*.corePerfDsl` | `etiss-pe/gen_vicuna.sh > <scratch>/gen.log 2>&1`, then `scripts/calib/rebuild_regress.sh regress_<X>.txt <calib list>` |
| `models/Vicuna2/*.h` or `compact-schedule.py` | only `rebuild_regress.sh` (it runs compact-schedule and rebuild itself) |

The calib list is in the `/calib-loop` skill. `gen_vicuna.sh` also deploys into `etiss_plugins`, so don't copy generated files by hand.

- A new trace value or resource model in the DSL usually needs matching entries in `compact-schedule.py` (`PER_BATCH_DELAY_MODELS`, `GROUP_BATCH_GETTERS`, …). Check both.
- The `compact-schedule.py` refactor was verified byte-identical. For pure refactors, diff the generated SchedulingFunction before and after.
- `V_DISP_stg` = RTL pop + 2 (the start of unpack). Unpack delays are calibrated to that, so keep the offset.
