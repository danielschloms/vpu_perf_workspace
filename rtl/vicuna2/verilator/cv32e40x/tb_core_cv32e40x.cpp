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

#include <print>
#include <utility>

namespace tb_core {

void init_inputs(Vvproc_top &) {}

uint32_t fetch_pc(Vvproc_top &top) { return top.vproc_top->core->pc_if; }

// An instruction retires when the WB stage PC changes; info = its encoding.
std::optional<Retired> retire(Vvproc_top &top) {
  static uint32_t last_wb_pc = 0;
  auto &core = *top.vproc_top->core;
  if (std::exchange(last_wb_pc, core.instruction_wb_pc) == core.instruction_wb_pc)
    return std::nullopt;
  return Retired{core.instruction_wb_pc, core.instruction_wb};
}

void log_xreg_commit(Vvproc_top &top, FILE *log) {
  auto &core = *top.vproc_top->core;
  if (core.rf_we_wb)
    std::println(log, "x{} 0x{:08x}", core.rf_waddr_wb, core.rf_wdata_wb);
}

// One line per vector register write, bytes MSB first (as Spike prints them),
// "XX" for bytes masked out by the write mask.
void log_vreg_commit([[maybe_unused]] Vvproc_top &top,
                     [[maybe_unused]] unsigned vreg_w,
                     [[maybe_unused]] FILE *log) {
#ifdef RISCV_ZVE32X
  auto &vc = *top.vproc_top->v_core;
  if (!vc.vregfile_wr_en_q)
    return;
  auto *data = reinterpret_cast<const uint8_t *>(&vc.vregfile_wr_data_q);
  auto *mask = reinterpret_cast<const uint8_t *>(&vc.vregfile_wr_mask_q);
  std::print(log, "v{} 0x", vc.vregfile_wr_addr_q);
  for (int i = vreg_w / 8 - 1; i >= 0; i--) {
    if (mask[i / 8] & (1u << (i % 8)))
      std::print(log, "{:02x}", data[i]);
    else
      std::print(log, "XX");
  }
  std::println(log);
#endif
}

} // namespace tb_core
