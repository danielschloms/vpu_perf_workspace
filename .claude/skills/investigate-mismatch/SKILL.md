---
name: investigate-mismatch
description: Narrow down a per-instruction ETISS vs RTL cycle mismatch for one test (simple pattern or Embench) to a root cause in the Vicuna2 RTL, using cmp.py, stages.py and a narrow VCD window.
---

# Investigate a mismatch: `<t>`

Work from cheap to expensive, and stop when the cause is clear.

1. **Where.** Run `python3 scripts/calib/cmp.py <t> [--suite embench-iot] --only-diff` (add `--no-etiss` if the match file is current).
   For Embench, sort by |diff| and keep the top ~20. Group them by opcode/pattern, not by instance.
2. **Context.** `grep -n -B5 -A5 '<pc>' programs/build/src/<suite>/<t>_etiss_dump.txt`. Note SEW/LMUL from the preceding `vsetvli`, and whether it is masked (`v0.t`).
3. **Model view.** `python3 scripts/calib/stages.py <t> <pc_hex> 10` shows V_ID/IQ/DISP/Unpack/Pack per instruction.
4. **Check the known facts.** `sed -n '/^## RTL facts/,/^## Changes/p' SUMMARY.md`. Many diffs follow from an already-established rule that isn't applied to this group yet (check `Vicuna2_uAMapping.corePerfDsl` for the group).
5. **Isolate.** If it's still unclear, write a minimal `calib_*.S` with `/new-pattern`. Small patterns give small VCDs.
6. **Waveform**, only over a narrow window (±30 cycles around the RTL retire cycle from the itrace):
   ```sh
   cd programs/build/src/simple-patterns
   ../../../../rtl/vicuna2/build/cv32e40x/rv32im_zve32x_zvl128_vl32/verilated_model \
     prog_<t>_verilator.txt 1 32 4194304 1 1 <t>_verilator 128 0 \
     --itrace /mnt/traces_ram/verilator/<t>_Verilator_trace.txt --trace $SCRATCH/<t>.vcd
   python3 scripts/calib/vcd.py dump $SCRATCH/<t>.vcd <t0> <t1> issue_valid issue_ready pop_pipeline_disp pipe_instr_valid pipe_instr_ready vreg_wr_req pend_vreg_wr_map vec_mem_req_o instruction_wb_pc
   ```
   Signals are under `TOP.vproc_top.v_core.`. Unpack reads: `genblk6[N].pipe.genblk1.pipeline.unpack.vreg_rd_req_o` (N=0 V1/LSU, N=1 V2). Use `vcd.py list` with a regex to find others.
   Overwriting the itrace is harmless (deterministic). Put VCDs in the scratchpad and delete them when done.
7. **Write down** the established fact (one line, with the measured numbers) before changing the model. Then `/calib-loop`.
