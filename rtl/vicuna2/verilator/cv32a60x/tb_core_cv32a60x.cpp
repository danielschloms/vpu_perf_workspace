// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
//
// Testbench hooks for CV32A60X / CVA6 (see verilator/common/tb_core.h). Uses
// the `verilator public` signals of cva6_pipeline.

#include "tb_core.h"

#include "Vvproc_top_cva6_pipeline__Cz2.h"
#include "Vvproc_top_vproc_top.h"

#include <deque>

namespace tb_core {

void init_inputs(Vvproc_top *top) {
  // Only needed for gem5; fixed to 0 here.
  top->xif_issue_accept_i = 0;
  top->xif_result_valid_i = 0;
  top->xif_result_id_i = 0;
}

uint32_t fetch_pc(Vvproc_top *top) { return top->mem_iaddr_o; }

// An instruction retires when the commit PC changes. `pc_commit` is the
// combinational head-of-queue PC, so at branch/return resolution it can show a
// wrong-path value (an already retired PC, without a GPR write) for about one
// cycle. Such transients are suppressed: a genuine retire either writes a GPR
// or moves to a PC that is not among the most recently retired ones.
// The second itrace column is the running instruction count.
bool retire(Vvproc_top *top, uint32_t &pc, uint32_t &info) {
  static constexpr size_t RECENT_PCS = 6;
  static std::deque<uint32_t> recent_pcs;
  static uint32_t last_commit_pc = 0;
  static uint32_t n_instr = 0;

  uint32_t commit_pc = top->vproc_top->i_cva6_pipeline->pc_commit;
  bool gpr_we = top->vproc_top->i_cva6_pipeline->we_gpr_commit_id & 0x1;
  bool changed = commit_pc != last_commit_pc;
  last_commit_pc = commit_pc;
  if (!changed)
    return false;

  bool recent_repeat = false;
  for (uint32_t p : recent_pcs)
    recent_repeat |= p == commit_pc;
  if (!gpr_we && recent_repeat)
    return false;

  n_instr++;
  recent_pcs.push_front(commit_pc);
  if (recent_pcs.size() > RECENT_PCS)
    recent_pcs.pop_back();
  pc = commit_pc;
  info = n_instr;
  return true;
}

void log_xreg_commit(Vvproc_top *top, FILE *log) {
  auto *pipe = top->vproc_top->i_cva6_pipeline;
  if (pipe->we_gpr_commit_id)
    fprintf(log, "x%d 0x%08x\n", pipe->waddr_commit_id, pipe->wdata_commit_id);
}

// The vector register file signals are not public in the CVA6 configuration.
void log_vreg_commit(Vvproc_top *, unsigned, FILE *) {}

} // namespace tb_core
