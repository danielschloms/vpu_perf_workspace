# Ara timing behaviour (CVA6 + Ara, 2 lanes, VLEN 2048)

Basis for the ETISS performance model of Ara. Sources:
- Ara RTL (`rtl/ara/ara`, `hardware/include/ara_pkg.sv`) and its module docs (`docs/source/modules`).
- Measurements on the Verilator model (`scripts/build_ara_verilator.sh`, `+itrace`) with the patterns in
  `programs/src/simple-patterns/src-ara/`. Numbers marked *measured* come from those runs.
  They are first observations, not yet calibrated against waveforms.

## 1. System

| Item | Value |
|---|---|
| Scalar core | CVA6, `cv64a6_imafdcv_sv39`: RV64GCV, 6 stages, in-order issue, **2 commit ports** |
| CVA6 caches | L1 I$, L1 D$ (write-through); cached region = DRAM |
| Vector unit | Ara, `NrLanes = 2`, `VLEN = 2048` (VLENB = 256), ELEN = 64 |
| Lane datapath | 64 bit per lane → **16 B/cycle** for each lane-parallel unit |
| VRF | per lane 8 single-ported 64-bit banks; v-regs all start in bank 0 (bank conflicts) |
| Memory | L2 = `tc_sram` behind AXI; AXI data width `64 * NrLanes / 2` = **64 bit (8 B/beat)** |
| Ara AXI | own port to L2 (bypasses CVA6 D$), merged with CVA6's AXI in a mux |

## 2. What the comparison sees

The itrace (`rtl/ara/tb/ara_tb_verilator.sv`) records **CVA6 commits**: PC and cycle of every committed
instruction. Up to two instructions commit per cycle (the second then has delta 0).

**A vector instruction commits when Ara has accepted it** (it was issued to Ara and Ara answered), not
when Ara has finished it. Ara's execution time only becomes visible in the commit stream through:
1. back-pressure: Ara cannot accept a new instruction (queues full, dispatcher busy),
2. instructions whose answer needs Ara's work: memory ops (exception check), scalar results, `vset*`,
3. vector CSR reads (dispatcher waits for Ara idle).

Straight-line test code shows I$ misses: *measured* +6 cycles about every 16 B of new code.

## 3. CVA6 → Ara interface

- Vector instructions are sent to Ara only when they are at the **head of CVA6's scoreboard** (commit
  point, non-speculative). The instruction commits once Ara responds.
- Younger instructions cannot commit before it (in-order commit), so a slow answer stalls the scalar
  pipeline as well.
- Memory ordering: pending vector stores block scalar memory operations; vector memory ops are not
  dispatched while a scalar store is pending.

Answer latency by class:

| Class | Instructions | Answer |
|---|---|---|
| Arithmetic | VALU, VMFPU, SLDU, MASKU ops without scalar result | 1 cycle after acceptance (exceptions only at decode). *measured*: commits 0–3 cycles after the previous vector instruction |
| `vset{i}vl{i}` | | `vl` returned to `rd`; *measured* **4 cycles** per `vsetvli` back to back |
| Load | `vle*`, `vlse*`, `vlxei*`, segment, whole-register | after the address generator reported "no exception" for the whole access. *measured* unit-stride ~**6 cycles** |
| Store | `vse*`, `vsse*`, `vsxei*` | dispatcher frozen until the VLSU reports. *measured* unit-stride: **bytes / 8 + ~5** cycles (e.g. 256 B → 37, 1024 B → 133), i.e. the store data must have been sent |
| Strided / indexed | | one AXI transaction per element: *measured* 32 elements → **~52 cycles**; indexed also waits for the index operand |
| Scalar result | `vmv.x.s`, `vcpop.m`, `vfirst.m`, `vfmv.f.s` | after the producing instructions completed (RAW) and the result came back. *measured* `vredsum` (vl 256) → `vmv.x.s`: ~190; masked `vadd` → `vcpop.m`: 66–77 |

## 4. Ara front end

### Dispatcher (`ara_dispatcher`)
- Decodes, checks legality, keeps `vl`/`vtype`/`vstart`/`vxrm`/`vxsat`.
- **EEW tracking**: every v-register has a byte-layout EEW (`eew_q[32]`). Reading a register with a different
  EEW than it was written with makes the dispatcher **inject reshuffle micro-ops (slides by 0)** for `vs1`,
  `vs2` and `vd`, and then re-issue the instruction.
  *measured*: e8/m8 → e16/m1 with three stale registers: **263 cycles**; e32 → e8/m1: 14; e8 → e64: 22.
  The cost is about one SLDU pass over each stale register (group).
- `vl = 0` instructions are NOPs, answered immediately.
- Vector CSR reads/writes go through `WAIT_IDLE` (Ara must be idle).

### Sequencer (`ara_sequencer`)
- At most **NrVInsn = 8** vector instructions in flight.
- One instruction counter per unit; issue stalls when the target unit's queue is full:

| Unit | Queue depth |
|---|---|
| VALU | 4 |
| VMFPU (mul/div/FPU) | 4 |
| VLDU | 4 |
| VSTU | 4 |
| ADDRGEN | 4 |
| SLDU | **2** |
| MASKU | **1** |

- An instruction is broadcast to all units it needs (e.g. a masked op also goes to MASKU, a store to
  VSTU + ADDRGEN, a reduction to VALU + SLDU).

### Hazards and chaining
- RAW, WAR and WAW are tracked per instruction and per operand.
- **Element-level chaining**: a dependent instruction may fetch an element of a source as soon as the
  producer has written it (credit of one element). A chained consumer runs at the producer's write rate.
- WAR/WAW on loads cannot chain: the load waits until the earlier instruction completed. WAR on a store
  source waits until the store completed.

## 5. Execution units

`T(n)` = cycles to stream `n` bytes through a lane-parallel unit at 16 B/cycle = `ceil(n / 16)`,
with `n = vl * SEW / 8` (balanced over both lanes).

| Unit | Throughput | Latency / notes |
|---|---|---|
| VALU (int, logic, compare, merge, mv, ext, shifts, fixed point) | 16 B/cycle (unpipelined SIMD ALU, 1 word/lane/cycle) | narrowing: half width per cycle (2x cycles); compare results go to MASKU |
| VMFPU multiplier | 16 B/cycle, pipelined | pipe regs EW64/32/16: 1, EW8: 0 |
| VMFPU FPU | 16 B/cycle, pipelined | FMA EW64: 5, EW32: 4, EW16: 3; div/sqrt: 3; non-comp: 1; conversion: 2 |
| VMFPU divider (int) | **serial, one element at a time** (`serdiv`) | ~SEW cycles per element (bit-serial) |
| SLDU | 16 B/cycle | only power-of-two slide amounts in one pass; others take `popcount(amount)` passes; cannot slide and reshuffle in one cycle |
| MASKU | `NrLanes * 64` mask bits per cycle | creates per-lane byte strobes for every masked op (masked ops wait for them); runs mask-logical ops, `vcpop`, `vfirst`, `viota`, `vid`; `vrgather`/`vcompress` in two stages via VALU |
| Reductions | intra-lane on VALU/VMFPU at full rate, then inter-lane via SLDU in `log2(NrLanes)` steps, final SIMD step in lane 0 | *measured* `vredsum` vl 256 e8 ≈ 190 cycles to scalar result (much more than T(256) = 16: inter-lane/SIMD tail dominates, to be calibrated) |
| VLDU / VSTU | **8 B/cycle** (AXI 64 bit) | unit-stride as AXI bursts (≤ 256 beats, no 4 KiB crossing); misaligned stores need an extra alignment phase |
| ADDRGEN | 1 AXI request per burst (unit-stride) or per element (strided/indexed) | indexed: index operand deshuffled in ADDRGEN, front end stalls until last element checked |

Memory latency (AR → first R beat) through Ara's AXI path and the L2 SRAM: a few cycles; to be measured.

## 6. Model structure (for the CorePerfDsl)

1. **Scalar**: the existing CVA6 model (`CVA6.corePerfDsl`: PC gen, I$, IQ, decode, issue, EX, commit,
   2-way commit is approximated by the existing model).
2. **Accelerator interface**: a vector instruction leaves CVA6 at its commit stage
   (`V_DISP` ≥ COM of the previous instruction); its commit is delayed by Ara's answer:
   - arithmetic: max(dispatch + 1, sequencer slot free, unit queue slot free),
   - `vset*`: dispatch + 4,
   - loads: dispatch + 6 (unit-stride), stores: data sent (bytes/8 + 5 after start),
   - scalar result: producer done + result return.
3. **Ara back end**, per unit one resource with throughput `T(n)` (or per element for strided/indexed
   memory, divider, non-p2 slides) and a queue of the depth above.
4. **Dependencies**: per v-register "last write done" time (RAW/WAW) plus chaining: a consumer can start
   one cycle after its producer started, and cannot finish before the producer finished.
5. **EEW state** per v-register: reshuffle cost (one SLDU pass per stale register) added before an
   instruction that reads a register with a different EEW.

## 7. Open points (to calibrate with waveforms)

- Exact unit start-up latencies (dispatcher → sequencer → lane sequencer → operand requester → VRF → unit).
- VRF bank conflicts between concurrent instructions.
- Reduction tail cost (~190 cycles measured for e8, m1).
- Store answer timing: all data sent, or the last B response?
- AXI memory latency and contention between CVA6 and Ara on the shared mux.
- CVA6 I$/D$ parameters for this configuration and the accuracy of the existing CVA6 model.

## 8. Model status (2026-12-01)

First, uncalibrated version: `etiss-pe/code_gen/descriptions/core_perf_dsl/CVA6_Ara.corePerfDsl`
(+ generated `Ara_Instructions.corePerfDsl`, C++ models in `models/Ara/`). It generates, builds and runs;
ETISS and the RTL stay in step (no desync) on all `src-ara` patterns and on crc32, matmult-int, aha-mont64, edn.

| Test | CPI ETISS | CPI RTL |
|---|---|---|
| ara_alu / ara_ldst / ara_mul / ara_sld | 5.15 / 5.75 / 5.14 / 6.19 | 7.45 / 8.98 / 4.85 / 6.35 |
| ara_vl / ara_vset (mostly scalar) | 5.14 / 5.15 | 1.85 / 1.97 |
| crc32 / aha-mont64 (scalar) | 5.05 / 5.33 | 1.49 / 1.48 |
| matmult-int | 5.08 | 5.51 |

Known problems, in order:
1. **Scalar front end**: the CVA6 part (taken from `CVA6.corePerfDsl`) fetches one instruction every
   5 cycles (`PC_stage` +5 per instruction, even for `c.nop`); the RTL commits ~1 per cycle. Fix first:
   every other number is dominated by it.
2. Answer/exec latencies are first guesses from section 3/5 (vset 4, load 6, store bytes/8 + 5, reduction
   tail 170, reshuffle 3 + 11 per register); calibrate with the `src-ara` patterns.
3. **edn fails its self-check on the Ara RTL** (memcmp of the 1600-byte output, ETISS passes). Suspect:
   coherence between Ara's vector stores (bypass the D$) and CVA6 scalar loads, or an RTL bug.
