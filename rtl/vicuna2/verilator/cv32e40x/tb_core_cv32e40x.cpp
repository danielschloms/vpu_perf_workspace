// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
//
// Testbench hooks for CV32E40X (see verilator/common/tb_core.h). Uses the
// `verilator public` signals of cv32e40x_core and vproc_core.

#include "tb_core.h"

#include "Vvproc_top_cv32e40x_core__pi1.h"
#include "Vvproc_top_vproc_top.h"
#ifdef RISCV_ZVE32X
#include "Vvproc_top_vproc_core__pi2.h"
#endif

namespace tb_core {

void init_inputs(Vvproc_top *) {}

uint32_t fetch_pc(Vvproc_top *top) { return top->vproc_top->core->pc_if; }

// An instruction retires when the WB stage PC changes; the second itrace
// column is the instruction encoding.
bool retire(Vvproc_top *top, uint32_t &pc, uint32_t &info) {
  static uint32_t last_wb_pc = 0;
  uint32_t wb_pc = top->vproc_top->core->instruction_wb_pc;
  bool retired = wb_pc != last_wb_pc;
  last_wb_pc = wb_pc;
  pc = wb_pc;
  info = top->vproc_top->core->instruction_wb;
  return retired;
}

void log_xreg_commit(Vvproc_top *top, FILE *log) {
  if (top->vproc_top->core->rf_we_wb)
    fprintf(log, "x%d 0x%08x\n", top->vproc_top->core->rf_waddr_wb,
            top->vproc_top->core->rf_wdata_wb);
}

// One line per vector register write, bytes MSB first (as Spike prints them),
// "XX" for bytes masked out by the write mask.
void log_vreg_commit(Vvproc_top *top, unsigned vreg_w, FILE *log) {
#ifdef RISCV_ZVE32X
  auto *vc = top->vproc_top->v_core;
  if (!vc->vregfile_wr_en_q)
    return;
  const auto *data = (const unsigned char *)&vc->vregfile_wr_data_q;
  const auto *mask = (const unsigned char *)&vc->vregfile_wr_mask_q;
  fprintf(log, "v%d 0x", vc->vregfile_wr_addr_q);
  for (int i = vreg_w / 8 - 1; i >= 0; i--) {
    if (mask[i / 8] & (1u << (i % 8)))
      fprintf(log, "%02x", data[i]);
    else
      fprintf(log, "XX");
  }
  fprintf(log, "\n");
#else
  (void)top, (void)vreg_w, (void)log;
#endif
}

} // namespace tb_core
