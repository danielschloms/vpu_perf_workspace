// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
//
// Scalar-core specific hooks of the Verilator testbench.
//
// The generic testbench (verilator/common/) only touches the top-level ports of
// vproc_top. Everything that needs internal (verilator public) signals of the
// scalar core lives in verilator/<core>/tb_core_<core>.cpp, which implements
// the functions below.

#ifndef TB_CORE_H
#define TB_CORE_H

#include "Vvproc_top.h"

#include <cstdint>
#include <cstdio>

namespace tb_core {

// Drive core-specific top-level inputs before reset (e.g. unused ports).
void init_inputs(Vvproc_top *top);

// PC used to detect stalls and jumps to the trap vector.
uint32_t fetch_pc(Vvproc_top *top);

// Called once per simulated cycle. Returns true if an instruction retired in
// this cycle and sets the PC and the value for the second itrace column.
bool retire(Vvproc_top *top, uint32_t &pc, uint32_t &info);

// Append the scalar / vector register writes of this cycle to a commit log.
void log_xreg_commit(Vvproc_top *top, FILE *log);
void log_vreg_commit(Vvproc_top *top, unsigned vreg_w, FILE *log);

} // namespace tb_core

#endif
