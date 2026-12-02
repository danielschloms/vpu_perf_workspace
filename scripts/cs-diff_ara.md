# Ara (CVA6 + Ara, 2 lanes, VLEN 2048): model changes and evidence

One entry per change: RTL root cause, what changed, measured effect.
Model status and the timing description: [rtl/ara/TIMING.md](../rtl/ara/TIMING.md) (section 8).
Vicuna2 changes are in [cs-diff_vicuna2.md](cs-diff_vicuna2.md).

Numbers come from `scripts/comparison_ara/runner.py` (CPI ETISS / CPI RTL, ASD).

## 2026-12-02: stale RTL traces looked like desyncs (tooling)

**Symptom.** All `src-ara` patterns reported `DESYNC` (e.g. `ara_alu` from match line 5) and "did not reach end".

**Cause.** `runner.py` reuses `/mnt/traces_ram/ara/<t>_Ara_trace.txt` when it exists. The traces (15:25–15:27) were older than the rebuilt `_verilator` ELFs (15:28:30). The trace PCs no longer matched the ELF: `ara_alu` has a trace entry at `0x8000011a`, the middle of the 4-byte `vand.vv` at `0x80000118`. About 5 % of the entries were invalid like this, and every one shifted the pairing.

**Change.** `runner.py` reruns the Ara model, with a warning, when the ELF is newer than its trace.

**Effect.** No desync on any pattern. `edn` was stale too, but still fails its self-check on a fresh run (open problem, TIMING.md §8).

## 2026-12-02: scalar front end: I$ model treated all ETISS code as uncachable

**Symptom.** `PC_stage` advanced 5 cycles per instruction, even for `c.nop`. Scalar code had CPI ≈ 5.1 in ETISS vs ≈ 1.5 on the RTL.

**Root cause.** `models/cva6/ICacheModel` accepts only `0x8000_0000 ≤ pc < 0xC000_0000` as cachable and otherwise returns `MEMORY_DELAY` (5) on every fetch. ETISS links code at `0x10_0000`. On the RTL, all code runs from cached DRAM (`0x8000_0000`).

**RTL miss shape** (`ara_vl` itrace, straight-line code). The first instruction of a new 16 B line commits +6 cycles after its predecessor. The others in the line follow at +1 each, so the refill delivers the whole line.

**Change.**
- New `models/Ara/AraICacheModel.h`, linked from `CVA6_Ara.corePerfDsl` (`iCacheModel`). It keeps the cv64a6 geometry (16 KiB, 4 ways, 16 B lines) and makes every address cachable.
  - Miss latency is 6 (hit 1).
  - On a miss, the PC is released one cycle before the refill ends (`getIc_out() = t_ic - 1`), so the next instruction in the line ends its I$ access one cycle after the missing one.
  - The shared CVA6 model is unchanged.
- `programs/src/simple-patterns/src-ara/asm.h`: `main` is aligned to 64 B. Without this, ETISS `main` sits at `0x10_0000` and RTL `main` at `0x8000_0104` (after crt0), so line boundaries are 4 B apart and the misses fall on different instructions.

**Per-line check (`ara_vl`).**

| Model state | ETISS deltas on a 16 B line | RTL deltas |
|---|---|---|
| uncachable | 5, 5, 5, … | 6, 1, 1, … |
| cachable, `main` unaligned | `1, 5, 2` (misses 4 B late) | `6, 1, 1` |
| cachable, `main` aligned, miss 5 | `5, 2` | `6, 1` |
| final | `6, 1` | `6, 1` |

**Effect.**

| Test | CPI ETISS before → after | CPI RTL | ASD before → after |
|---|---|---|---|
| ara_vl | 5.14 → 1.71 | 1.85 | 702 → 85 |
| ara_vset | 5.15 → 2.05 | 1.97 | 283 → 81 |
| crc32 | 5.05 → 1.46 | 1.49 | |
| aha-mont64 | 5.33 → 1.36 | 1.48 | |
| ara_alu / ara_mul | 5.15 / 5.14 → 4.10 / 2.29 | 7.45 / 4.85 | |

In `ara_vl`, 159 of 189 instructions are now exact. The vector-heavy patterns are now 25–55 % too fast. That is the uncalibrated Ara answer and execution latencies, which the old front end had masked.

## 2026-12-02: Ara front and back end as an event model (calibrated with an RTL event trace)

**Tooling.**
- `rtl/ara/tb/ara_tb_verilator.sv` has a new `+atrace=<file>` event trace. It logs, per cycle:
  - `A`: dispatcher accepts from CVA6.
  - `D`: dispatcher state changes.
  - `Q`: the sequencer takes a request, including reshuffle uops.
  - `S`/`E`: a vinsn starts/ends on each PE.
  `runner.py` writes it next to the itrace. Adding it didn't change RTL timing (CPI RTL is identical).
- `scripts/calib/ara_atrace.py <t>`: one timeline row per vector instruction (acc, commit, reshuffle uops, Q, unit start/end).
- `ARA_MODEL_TRACE=<file>` dumps AraModel's pres/acc/iss/start/end. `scripts/calib/ara_model_vs_rtl.py <t> <file>` shows the two side by side.

**RTL facts used.** Source lines in `rtl/ara/ara/hardware/src`, cycles from the atrace.

| # | Fact | Evidence |
|---|---|---|
| 1 | CVA6 commits every vector instruction at accept + 1, including loads, stores, `vmv.x.s` and `vcpop`. Ara's latency shows up in the accept time. | all patterns |
| 2 | The dispatcher holds one request. With one pending, the next instruction is accepted in the cycle the sequencer takes it. Otherwise the next accept waits until the sequencer no longer holds a request for the lanes. A `vset` needs only the dispatcher. | ara_alu e8/m4 `vand` acc = `vadd2` Q; e8/m8 `vadd1` acc 157 = `vand` lane hand-off |
| 3 | Lanes buffer one FT register plus one command slot per operand requester (`lane_sequencer.sv:76-90, 290`). The requester finishes 3 cycles before the unit's end. | ara_alu: hand-off 157 = end 160 − 3; reshuffle case 1013 = 1016 − 3 |
| 4 | Units are serial. VALU end = max(start + T + 7, previous + T + 1), T = bytes/16. VMFPU: T + 8. A chained arithmetic consumer ends 17 (VALU) or 18 (VMFPU) after its producer, +2 for SEW > 8. | ara_alu ends exact; ara_mul `vmacc` +18 / +20 |
| 5 | Unit queues: VALU 4, SLDU 2, MASKU 1. A reduction also holds an SLDU slot; masked and compare ops hold a MASKU slot. | ara_alu Q = end of the 4th-older VALU op; ara_sld `vredsum` Q +132 |
| 6 | `vset*` that shrinks an integral LMUL puts the dispatcher in `WAIT_IDLE` (`ara_dispatcher.sv:689`). | ara_alu e8/m8 → e16/m1: 263 |
| 7 | Reshuffle (`ara_dispatcher.sv:3641`, `485-570`): the base register's EEW is checked for vd/vs2/vs1. One LMUL=1 `vslidedown` uop per stale register of the group; vd is skipped when fully overwritten. A uop issues at arrival + 1 + k, but not before its register's writer is done (slides don't chain, `ara_sequencer.sv:477`). Cost: T + 15, the next one + T + 8. With LMUL > 1, `WAIT_IDLE` follows. | ara_alu (2 uops 988/1012), ara_vset (uop issued at the `vmv.v.x` end) |
| 8 | Slides: power-of-2 amount T + 24 (serial + T + 17); other amounts bytes/2 + 4. `vslideup` also waits for vd's writer. | ara_sld |
| 9 | Loads, stores and scalar results are issued first and accepted on the ack (`ara_sequencer.sv:508-560`). Unit-stride load: issue + 3. Store: max(issue + 8, previous load end − 4), because of the shared L2 port. Strided load: 2·vl − 2; indexed: index ready + 4·vl/3; strided/indexed store: 1.5·vl + 1. `vmv.x.s`: source end + 1. `vcpop`: issue + 23. | ara_ldst, ara_sld, matmult-int |
| 10 | CVA6 issue → Ara is 2 cycles longer than the model's EX stage. | back-to-back `vsetvli` on the same rd: 4 cycles apart |
| 11 | I$ refills share the AXI/L2 with Ara. A miss more than 32 B past an in-flight vector load/store refills after its end. The instruction then reaches Ara 6 cycles after the store end. | ara_ldst: all 7 cases exactly end + 6 |
| 12 | A 32-bit instruction across a 16 B line also needs the next line (+6). New `isize` trace value: `(0b$code & 3) == 3 ? 4 : 2`. | ara_vl `0x…19e`, `0x…1ee`, `0x…21e` |
| 13 | CVA6 memory ordering (`acc_dispatcher.sv:117-129`): a scalar load doesn't issue while a vector store is pending; a scalar store doesn't issue while any vector memory op is pending. Issue ≥ vector end + 3. New groups `CLoad`/`CStore` for compressed and FP loads/stores, which were in `Default` before. | matmult-int: 299 scalar loads commit at store end + 4 |

**Changes.**
- `models/Ara/AraModel.h` is rewritten as an event model of 1–13.
- `AraAnswerDelay` returns 0 (vector CSR reads: 3); `AraExecDelay` returns 0.
- DSL:
  - new connectors `AraPres`, `Ic_mem`, `VStDone`, `VMemDone`;
  - `uA_A_Pres` first in `A_DISP_stg`;
  - `uA_A_VStWait` / `uA_A_VMemWait` in `IS_stage`;
  - unit-stage capacities set to 8 (no longer binding).
- `models/Ara/AraICacheModel.h`: `Ic_mem`, `isize`.
- Generator: `uA_A_Pres`, exec kind `SLIDEUP`, `isize`, `CLoad`/`CStore` groups.

**Effect** (CPI ETISS / RTL, ASD):

| Test | before (front-end fix only) | after |
|---|---|---|
| ara_alu | 4.10 / 7.45, 2705 | 7.48 / 7.45, 143 |
| ara_ldst | 5.50 / 8.98, 762 | 8.83 / 8.98, 63 |
| ara_mul | 2.29 / 4.85, 880 | 4.73 / 4.85, 96 |
| ara_sld | 4.84 / 6.35, 431 | 6.26 / 6.35, 81 |
| ara_vl | 1.71 / 1.85, 85 | 1.71 / 1.85, 25 |
| ara_vset | 2.05 / 1.97, 81 | 1.84 / 1.97, 20 |
| matmult-int | 3.49 / 5.51, 31991 | 5.63 / 5.51, 21737 |
| crc32 / aha-mont64 | 1.46 / 1.36 | unchanged |

Simple-pattern ASD total: 4944 → 428.

**Open (not modelled, evidence incomplete).**
- matmult-int loop top: a `vle64` reading the address the previous iteration's `vse64` wrote waits 29 more cycles in the RTL. It issues before the store's last beat, so it isn't simply "after the store". ASD 21.7k is mostly this, and the scalar `c.ld` behind it.
- An I$ line miss right after a vector instruction costs +8 in the RTL and +4 in the model (first blocks of ara_alu/ara_mul: −4…−9).
- NOPs after a vector store: RTL +4 per block (ara_ldst, −28 in total).
- A single reshuffle uop takes 37 cycles in ara_mul but 31 elsewhere (ara_mul −6 per reshuffle).
- Strided/indexed constants come from one sample each (vl 32).

## 2026-12-02: L2 port between vector loads and stores (pattern `ara_stld`)

**Pattern.** `src-ara/ara_stld.S`, all e64/m1 with 48 NOPs between the cases:
1. store → load at the same address (vl 20);
2. the same at a different address;
3. vl 32;
4. vl 8;
5. store of a `vadd` result;
6. store → scalar `ld`;
7. store → two loads;
8. load → store;
9. the matmult-int inner loop, 4 iterations.

**RTL** (`ara_atrace.py ara_stld`; for memory ops the unit starts before the accept). B = bytes/8.
- **Store ack** = issue + 3 when idle, but not before the previous load's end − 4 (case 8: 1363 = 1367 − 4; ara_ldst: 469, 657).
- **Store end** = max(start + B + 12, previous load end + B + 5, producer end + B). Cases 1/3/4 give 544/788/902. Case 5 gives 1012 = `vadd` end + 20. Case 8 gives 1392 = load end + 25. ara_ldst: 510, 794. After a VMFPU producer, add 3 (matmult-int: `vmadd` end + 23).
- **A load after a store** is issued at once, but its address is accepted only at **store end − 8**. Same and different addresses behave identically (no disambiguation; the L2 port is shared): 536, 652, 780, 894, 1004, 1223.
- **Load end** = ack + B + 11 (13 after a store); a second load is serial on the load unit (+ B + 1).
- The earlier "store ack = issue + 8" came from a matmult instance right after a load end. It is replaced.

**Effect.** ara_stld cases 1–8 within ±1. matmult-int loop-top `vle64` 30/28.

## 2026-12-02: D$, scalar loads/stores and the CVA6 front end (matmult-int, crc32)

| # | RTL fact | Evidence | Change |
|---|---|---|---|
| 14 | D$: 8 KiB, 4 ways, 32 B lines, write-through. I$: 4 KiB, 4 ways, 16 B lines (`cv64a6_imafdcv_sv39_config_pkg.sv`). `models/cva6/DCacheModel` treats ETISS addresses as uncacheable (9 cycles per load). | config pkg | New `models/Ara/AraDCacheModel.h`, hit 1, miss 7. A miss while Ara's port is busy refills after it (`Dc_mem`): commit = vector load end + 1 (`DC_EARLY` 10). I$ sets 256 → 64. |
| 15 | Scalar loads miss every 4th iteration (8 B stride, 32 B line). They commit at the second vector load's end + 1; hits commit right away. | matmult-int: 100 / 299 of the 400 `ld a0,0(a2)` | as 14 |
| 16 | `ResultArray` is at 0 mod 32 in the ETISS ELF but 16 mod 32 in the RTL ELF, so the misses fall in other iterations. | `nm` of both ELFs | Ara link script sections aligned to 64 B (`runtime/ara/CMakeLists.txt`) |
| 17 | After relinking, gp relaxation turned `auipc + sd` into one instruction in only one ELF (DESYNC in crc32 and aha-mont64). | dumps | `-mno-relax`, `-Wl,--no-relax` for the Ara platform (`programs/CMakeLists.txt`) |
| 18 | CVA6 is single issue (`SuperscalarEn = 0`); `Issue(0)` let 2 instructions issue per cycle. | config pkg; crc32 dependent ALU chains RTL 2 / ETISS 1 | `Issue(1)` in `CVA6_Ara.corePerfDsl` |
| 19 | Compressed instructions were in `Default`: no register operands (no dependencies), no branch prediction, no D$. | crc32: `c.slli`/`c.add`/`c.xor` −1 each | Groups `CArith_*`, `CBranch`, `CJump`, `CJumpR`, `CJalR`, `CLoad`, `CLoadSp`, `FLoad`, `CStore`, `CStoreSp`, `FStore`. The field + 8 for rd'/rs1'/rs2' was checked per instruction in the ETISS semantics (`+ 8ULL`). |
| 20 | CVA6 predicts every non-return `jalr` (calls included) from the BTB (`frontend.sv:218`). The CVA6 model sets a call's target to INVALID, so every `auipc + jalr` call mispredicts. | crc32 `auipc` after a call: ETISS 7 / RTL 1 | `models/Ara/AraBranchPredictionModel.h` (copy with the fix) |
| 21 | A compare (`vmsne`) frees the lanes at T + 7; its mask result comes at T + 11. | matmult-int: the next VALU op ends T + 1 after the lane end | `ue` = end − 4 for compares |
| 22 | A chain between VALU and VMFPU costs 9 (`vmerge` → `vmadd`), not the in-unit 17/18. | matmult-int | `ChainCross` = 9 |
| 23 | A VALU op without vector sources (`vmv.v.x`) ends at start + T + 4: no operand fetch. | matmult-int, ara_vset (256 B: 20) | `NoSrcFetch` = 3 |
| 24 | A scalar load commits 4 after the vector store's end. With issue 1 and hit 1, the issue gate is the end − 1. | matmult-int 299 × "+4" | `MemDoneBeforeIssue` = 1 |

**Effect.**

| Test | before | after |
|---|---|---|
| matmult-int | +2.2 %, ASD 21737 | −2.5 %, ASD 4588 |
| crc32 | −2.3 %, ASD 17182 | −1.0 %, ASD 427 |
| aha-mont64 | −7.7 %, ASD 1457 | +0.3 %, ASD 1412 |

The simple patterns are unchanged within ±10 ASD.
