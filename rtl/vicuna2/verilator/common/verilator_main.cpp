// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
//
// Verilator testbench for vproc_top (Vicuna2 + scalar core), shared by all
// scalar cores. Core-specific signal access is in verilator/<core>/tb_core_*.cpp.
//
// Usage:
//   verilated_model PROG_PATHS_LIST MEM_PORTS MEM_W MEM_SZ MEM_LATENCY
//                   EXTRA_CYCLES TEST_NAME VREG_W NUM_TEST_CASES [options]
//
// Options:
//   -i, --itrace FILE      instruction trace: "<pc>, <info>, <cycle>, <delta>"
//                          per retired instruction (all values hex, cycle and
//                          delta decimal)
//   -t, --trace FILE       VCD waveform (requires a TRACE build)
//       --trace-start N    first cycle dumped to the VCD (default 0)
//       --trace-end N      first cycle not dumped (default 0 = until the end)
//   -c, --commit PREFIX    register commit logs:
//                          PREFIX<TEST_NAME>_xreg_commits_verilator.txt
//                          PREFIX<TEST_NAME>_vreg_commits_verilator.txt
//
// PROG_PATHS_LIST: first line "<prog.vmem> [<ref_path> <ref_start> <ref_end>]";
// the optional reference region is dumped after loading (legacy tests).
// EXTRA_CYCLES and NUM_TEST_CASES are accepted for compatibility but unused.
//
// The simulation ends with exit code 0 on a write of 0 to 0x408, and 1 on a
// non-zero write to 0x408, a jump to the trap vector (0x70) or a stall of
// 1000 cycles. Bytes written to 0x400 are printed to stderr (UART).

#include "Vvproc_top.h"
#include "verilated.h"

#include "tb_core.h"
#include "tb_memory.h"

#include <cerrno>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <getopt.h>
#include <initializer_list>
#include <string>
#include <vector>

#ifdef TRACE_VCD
#include "verilated_vcd_c.h"
#endif

namespace {

constexpr uint32_t MMIO_UART = 0x400;
constexpr uint32_t MMIO_EXIT = 0x408;
constexpr uint32_t TRAP_VECTOR = 0x70;
constexpr uint32_t STALL_CYCLES = 1000;
constexpr int MAX_OUTSTANDING = 2;
constexpr unsigned IMEM_W = 32;

struct Args {
  std::string prog_list, test_name;
  unsigned mem_ports = 0, mem_w = 0, mem_sz = 0, mem_latency = 0, vreg_w = 0;
  std::string itrace, vcd, commit_prefix;
  uint64_t trace_start = 0, trace_end = 0;
};

void usage(const char *prog) {
  fprintf(stderr,
          "Usage: %s PROG_PATHS_LIST MEM_PORTS MEM_W MEM_SZ MEM_LATENCY "
          "EXTRA_CYCLES TEST_NAME VREG_W NUM_TEST_CASES\n"
          "          [--itrace|-i FILE] [--trace|-t FILE] [--trace-start N] "
          "[--trace-end N] [--commit|-c PREFIX]\n",
          prog);
}

bool parse_uint(const char *s, const char *name, unsigned &out,
                bool nonzero) {
  char *end;
  unsigned long v = strtoul(s, &end, 10);
  if (*s == '\0' || *end != '\0' || (nonzero && v == 0)) {
    fprintf(stderr, "ERROR: invalid %s argument `%s'\n", name, s);
    return false;
  }
  out = v;
  return true;
}

bool parse_args(int argc, char **argv, Args &a) {
  enum { OPT_TRACE_START = 256, OPT_TRACE_END };
  static const option long_options[] = {
      {"itrace", required_argument, nullptr, 'i'},
      {"trace", required_argument, nullptr, 't'},
      {"commit", required_argument, nullptr, 'c'},
      {"trace-start", required_argument, nullptr, OPT_TRACE_START},
      {"trace-end", required_argument, nullptr, OPT_TRACE_END},
      {nullptr, 0, nullptr, 0}};
  int opt;
  while ((opt = getopt_long(argc, argv, "i:t:c:", long_options, nullptr)) !=
         -1) {
    switch (opt) {
    case 'i': a.itrace = optarg; break;
    case 't': a.vcd = optarg; break;
    case 'c': a.commit_prefix = optarg; break;
    case OPT_TRACE_START: a.trace_start = strtoull(optarg, nullptr, 10); break;
    case OPT_TRACE_END: a.trace_end = strtoull(optarg, nullptr, 10); break;
    default: usage(argv[0]); return false;
    }
  }
  // getopt_long moves the positional arguments to the end.
  char **pos = argv + optind;
  if (argc - optind < 9) {
    usage(argv[0]);
    return false;
  }
  unsigned unused;
  a.prog_list = pos[0];
  a.test_name = pos[6];
  return parse_uint(pos[1], "MEM_PORTS", a.mem_ports, true) &&
         parse_uint(pos[2], "MEM_W", a.mem_w, true) &&
         parse_uint(pos[3], "MEM_SZ", a.mem_sz, true) &&
         parse_uint(pos[4], "MEM_LATENCY", a.mem_latency, true) &&
         parse_uint(pos[5], "EXTRA_CYCLES", unused, false) &&
         parse_uint(pos[7], "VREG_W", a.vreg_w, true) &&
         parse_uint(pos[8], "NUM_TEST_CASES", unused, false);
}

// First line of the program list: "<prog> [<ref_path> <ref_start> <ref_end>]".
bool load_program(const std::string &list, Memory &mem) {
  FILE *f = fopen(list.c_str(), "r");
  if (f == nullptr) {
    fprintf(stderr, "ERROR: opening `%s': %s\n", list.c_str(), strerror(errno));
    return false;
  }
  char *line = nullptr;
  size_t cap = 0;
  bool ok = getline(&line, &cap, f) > 0;
  fclose(f);
  if (!ok) {
    free(line);
    return false;
  }
  std::vector<char> prog(strlen(line) + 1), ref(strlen(line) + 1);
  unsigned ref_start = 0, ref_end = 0;
  int items = sscanf(line, "%s %s %x %x", prog.data(), ref.data(), &ref_start,
                     &ref_end);
  free(line);
  if (items < 1 || !mem.load_vmem(prog.data()))
    return false;
  if (items >= 4)
    mem.dump(ref_start, ref_end, ref.data());
  return true;
}

// Per-cycle bookkeeping: cycle counter, instruction trace, waveform, commits.
class Monitor {
public:
  Monitor(Vvproc_top *top, const Args &a) : top_(top), args_(a) {
    if (!a.itrace.empty()) {
      fprintf(stderr, "Enable instruction tracing to %s\n", a.itrace.c_str());
      itrace_ = open(a.itrace);
    }
    if (!a.commit_prefix.empty()) {
      std::string base = a.commit_prefix + a.test_name;
      xreg_log_ = open(base + "_xreg_commits_verilator.txt");
      vreg_log_ = open(base + "_vreg_commits_verilator.txt");
    }
    if (!a.vcd.empty()) {
#ifdef TRACE_VCD
      Verilated::traceEverOn(true);
      vcd_ = new VerilatedVcdC;
      top_->trace(vcd_, 99); // 99 levels of hierarchy
      vcd_->open(a.vcd.c_str());
#else
      fprintf(stderr, "ERROR: --trace needs a model built with TRACE\n");
      exit(EXIT_FAILURE);
#endif
    }
  }

  ~Monitor() {
#ifdef TRACE_VCD
    if (vcd_ != nullptr) {
      vcd_->close();
      delete vcd_;
    }
#endif
    for (FILE *f : {itrace_, xreg_log_, vreg_log_})
      if (f != nullptr)
        fclose(f);
  }

  // Count a cycle and record a retired instruction.
  void tick() {
    cycles_++;
    uint32_t pc, info;
    if (tb_core::retire(top_, pc, info) && itrace_ != nullptr) {
      fprintf(itrace_, "%08x, %08x, %llu, %llu\n", pc, info,
              (unsigned long long)cycles_,
              (unsigned long long)(cycles_ - last_retire_cycle_));
      last_retire_cycle_ = cycles_;
    }
  }

  void dump_vcd() {
#ifdef TRACE_VCD
    if (vcd_ != nullptr && (args_.trace_end == 0 ||
                            (cycles_ >= args_.trace_start &&
                             cycles_ < args_.trace_end)))
      vcd_->dump(cycles_);
#endif
  }

  void log_commits() {
    if (xreg_log_ != nullptr)
      tb_core::log_xreg_commit(top_, xreg_log_);
    if (vreg_log_ != nullptr)
      tb_core::log_vreg_commit(top_, args_.vreg_w, vreg_log_);
  }

  // True once the fetch PC has not changed for `limit` consecutive calls.
  bool stalled(uint32_t limit) {
    uint32_t pc = tb_core::fetch_pc(top_);
    stalled_cycles_ = (pc == last_fetch_pc_) ? stalled_cycles_ + 1 : 0;
    last_fetch_pc_ = pc;
    if (stalled_cycles_ >= limit) {
      fprintf(stderr, "ERROR: SIMULATION STALLED FOR %u CYCLES AT IF_PC = 0x%x\n",
              limit, pc);
      return true;
    }
    return false;
  }

private:
  static FILE *open(const std::string &path) {
    FILE *f = fopen(path.c_str(), "w");
    if (f == nullptr) {
      fprintf(stderr, "ERROR: opening `%s': %s\n", path.c_str(),
              strerror(errno));
      exit(EXIT_FAILURE);
    }
    return f;
  }

  Vvproc_top *top_;
  const Args &args_;
  FILE *itrace_ = nullptr, *xreg_log_ = nullptr, *vreg_log_ = nullptr;
#ifdef TRACE_VCD
  VerilatedVcdC *vcd_ = nullptr;
#endif
  uint64_t cycles_ = 0, last_retire_cycle_ = 0;
  uint32_t stalled_cycles_ = 0, last_fetch_pc_ = 0;
};

// Update the busy state of a port after a cycle (max. 2 outstanding requests).
void track_outstanding(MemPort &port, bool granted, bool responded) {
  if (granted && ++port.outstanding == MAX_OUTSTANDING)
    port.busy = true;
  if (responded) {
    port.busy = false;
    port.outstanding--;
  }
}

// Byte `0` of a scalar store to `addr` in this cycle, if any.
bool mmio_write(Vvproc_top *top, uint32_t addr, char &byte) {
  if (top->mem_req_o && top->mem_we_o && top->mem_addr_o == addr) {
    byte = ((const char *)&top->mem_wdata_o)[0];
    return true;
  }
  return false;
}

int simulate(Vvproc_top *top, const Args &a, Memory &mem) {
  Monitor mon(top, a);
  MemPort dmem(a.mem_w, a.mem_latency), imem(IMEM_W, a.mem_latency);
  std::vector<MemPort> vmem(a.mem_ports, MemPort(a.mem_w, a.mem_latency));
  const unsigned w_bytes = a.mem_w / 8;

  // Reset: 10 cycles with rst_ni low (each half cycle counts as a cycle).
  top->mem_rvalid_i = 0;
  top->mem_irvalid_i = 0;
  for (unsigned p = 0; p < a.mem_ports; p++)
    top->vec_mem_rvalid_i[p] = 0;
  tb_core::init_inputs(top);
  top->clk_i = 0;
  top->rst_ni = 0;
  for (int i = 0; i < 10; i++) {
    for (int clk : {0, 1}) {
      top->clk_i = clk;
      top->eval();
      mon.tick();
      mon.dump_vcd();
    }
  }
  top->rst_ni = 1;
  top->eval();
  mon.tick();
  mon.dump_vcd();
  // Legacy: vector rvalid is high in the first cycle after reset. Kept so that
  // cycle counts stay identical to existing traces.
  for (unsigned p = 0; p < a.mem_ports; p++)
    top->vec_mem_rvalid_i[p] = 1;

  while (true) {
    // Rising edge.
    top->eval();
    top->clk_i = 1;
    top->eval();

    // Drive the responses due in this cycle, then shift the latency pipelines.
    {
      const MemResponse &r = dmem.response();
      memcpy(&top->mem_rdata_i, r.data.data(), w_bytes);
      top->mem_rvalid_i = r.valid && !r.is_write;
      top->mem_wvalid_i = r.valid && r.is_write;
      top->mem_err_i = r.err;
      top->mem_src_i = r.src;
    }
    for (unsigned p = 0; p < a.mem_ports; p++) {
      const MemResponse &r = vmem[p].response();
      memcpy(&top->vec_mem_rdata_i[p], r.data.data(), w_bytes);
      top->vec_mem_err_i[p] = r.err;
      top->vec_mem_id_i[p] = r.src; // OBI id, limited to 1 bit
      top->vec_mem_rvalid_i[p] = r.valid; // vector stores also respond on rvalid
    }
    dmem.advance();
    for (auto &port : vmem)
      port.advance();

    // Grant requests of non-busy ports and serve them.
    top->mem_gnt_i = !dmem.busy & top->mem_req_o;
    top->mem_ignt_i = !imem.busy & top->mem_ireq_o;
    for (unsigned p = 0; p < a.mem_ports; p++)
      top->vec_mem_gnt_i[p] = !vmem[p].busy & top->vec_mem_req_o[p];

    {
      uint32_t addr = top->mem_addr_o & 0xFFFFFFFCu;
      bool req = top->mem_req_o && top->mem_gnt_i;
      dmem.write(mem, addr, req && top->mem_we_o, top->mem_src_o,
                 (const uint8_t *)&top->mem_wdata_o,
                 (const uint8_t *)&top->mem_be_o);
      dmem.load(mem, addr, req && !top->mem_we_o, top->mem_src_o);
    }
    for (unsigned p = 0; p < a.mem_ports; p++) {
      uint32_t addr = top->vec_mem_addr_o[p];
      bool req = top->vec_mem_req_o[p] && top->vec_mem_gnt_i[p];
      bool id = top->vec_mem_id_o[p];
      vmem[p].write(mem, addr, req && top->vec_mem_we_o[p], id,
                    (const uint8_t *)&top->vec_mem_wdata_o[p],
                    (const uint8_t *)&top->vec_mem_be_o[p]);
      vmem[p].load(mem, addr, req && !top->vec_mem_we_o[p], id);
    }

    // Instruction port (read only; src holds the OBI id).
    {
      const MemResponse &r = imem.response();
      memcpy(&top->mem_irdata_i, r.data.data(), IMEM_W / 8);
      top->mem_irvalid_i = r.valid;
      top->mem_ierr_i = r.err;
      top->mem_iid_i = r.src;
    }
    imem.advance();
    imem.load(mem, top->mem_iaddr_o, top->mem_ireq_o && top->mem_ignt_i,
              top->mem_iid_o);
    top->eval();

    track_outstanding(dmem, top->mem_req_o && top->mem_gnt_i,
                      top->mem_rvalid_i || top->mem_wvalid_i);
    for (unsigned p = 0; p < a.mem_ports; p++)
      track_outstanding(vmem[p], top->vec_mem_req_o[p] && top->vec_mem_gnt_i[p],
                        top->vec_mem_rvalid_i[p]);
    track_outstanding(imem, top->mem_ireq_o && top->mem_ignt_i,
                      top->mem_irvalid_i);
    top->eval();

    // Memory mapped IO: exit code and UART.
    char byte;
    if (mmio_write(top, MMIO_EXIT, byte)) {
      if (byte == 0) {
        fprintf(stderr, "SUCCESS: TEST PASS\n");
        return 0;
      }
      fprintf(stderr, "ERROR: TEST FAILURE - FAILED OUTPUT VALIDATION\n");
      return 1;
    }
    if (mmio_write(top, MMIO_UART, byte))
      putc(byte, stderr);

    // Falling edge.
    top->clk_i = 0;
    top->eval();
    mon.tick();
    mon.dump_vcd();
    mon.log_commits();

    if (tb_core::fetch_pc(top) == TRAP_VECTOR) {
      fprintf(stderr, "ERROR: TEST FAILURE - Interrupt Called\n");
      return 1;
    }
    if (mon.stalled(STALL_CYCLES))
      return 1;
  }
}

} // namespace

int main(int argc, char **argv) {
  fprintf(stderr, "Starting Verilator Main()\n");
  Args args;
  if (!parse_args(argc, argv, args))
    return 1;

  Memory mem(args.mem_sz);
  if (!load_program(args.prog_list, mem))
    return 2;

  Vvproc_top *top = new Vvproc_top;
  int exit_code = simulate(top, args, mem);
  top->final();
  delete top;
  return exit_code;
}
