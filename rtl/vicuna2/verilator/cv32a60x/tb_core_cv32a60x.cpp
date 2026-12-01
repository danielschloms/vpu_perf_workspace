// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
//
// Testbench hooks for CV32A60X / CVA6 (see verilator/common/tb_core.h). Uses
// the `verilator public` signals of cva6_pipeline.

#include "tb_core.h"

#include "Vvproc_top_cva6_pipeline__Cz2.h"
#include "Vvproc_top_vproc_top.h"

#include <algorithm>
#include <deque>
#include <print>
#include <utility>

namespace tb_core {

void init_inputs(Vvproc_top &top) {
  // Only needed for gem5; fixed to 0 here.
  top.xif_issue_accept_i = 0;
  top.xif_result_valid_i = 0;
  top.xif_result_id_i = 0;
}

uint32_t fetch_pc(Vvproc_top &top) { return top.mem_iaddr_o; }

// An instruction retires when the commit PC changes. `pc_commit` is the
// combinational head-of-queue PC, so at branch/return resolution it can show a
// wrong-path value (an already retired PC, without a GPR write) for about one
// cycle. Such transients are suppressed: a genuine retire either writes a GPR
// or moves to a PC that is not among the most recently retired ones.
// info = running instruction count.
std::optional<Retired> retire(Vvproc_top &top) {
  static std::deque<uint32_t> recent_pcs; // most recent first, at most 6
  static uint32_t last_commit_pc = 0;
  static uint32_t n_instr = 0;

  auto &pipe = *top.vproc_top->i_cva6_pipeline;
  uint32_t pc = pipe.pc_commit;
  bool gpr_we = pipe.we_gpr_commit_id & 0x1;
  if (std::exchange(last_commit_pc, pc) == pc ||
      (!gpr_we && std::ranges::contains(recent_pcs, pc)))
    return std::nullopt;

  recent_pcs.push_front(pc);
  if (recent_pcs.size() > 6)
    recent_pcs.pop_back();
  return Retired{pc, ++n_instr};
}

void log_xreg_commit(Vvproc_top &top, FILE *log) {
  auto &pipe = *top.vproc_top->i_cva6_pipeline;
  if (pipe.we_gpr_commit_id)
    std::println(log, "x{} 0x{:08x}", pipe.waddr_commit_id, pipe.wdata_commit_id);
}

// The vector register file signals are not public in the CVA6 configuration.
void log_vreg_commit(Vvproc_top &, unsigned, FILE *) {}

} // namespace tb_core
