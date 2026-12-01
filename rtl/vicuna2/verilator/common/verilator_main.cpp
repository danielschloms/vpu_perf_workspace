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
//                          per retired instruction (pc/info hex)
//   -t, --trace FILE       VCD waveform (requires a TRACE build)
//       --trace-start N    first cycle dumped to the VCD (default 0)
//       --trace-end N      first cycle not dumped (default 0 = until the end)
//   -c, --commit PREFIX    register commit logs:
//                          PREFIX<TEST_NAME>_{x,v}reg_commits_verilator.txt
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
#ifdef TRACE_VCD
#include "verilated_vcd_c.h"
#endif

#include "tb_core.h"
#include "tb_memory.h"

#include <cerrno>
#include <charconv>
#include <cstring>
#include <getopt.h>
#include <memory>
#include <print>
#include <string>
#include <string_view>
#include <utility>

namespace {

constexpr uint32_t MMIO_UART = 0x400;
constexpr uint32_t MMIO_EXIT = 0x408;
constexpr uint32_t TRAP_VECTOR = 0x70;
constexpr uint32_t STALL_CYCLES = 1000;
constexpr int MAX_OUTSTANDING = 2;
constexpr unsigned IMEM_W = 32;

struct FileCloser {
  void operator()(FILE *f) const { fclose(f); }
};
using File = std::unique_ptr<FILE, FileCloser>;

File open_or_die(const std::string &path) {
  File f{fopen(path.c_str(), "w")};
  if (!f) {
    std::println(stderr, "ERROR: opening `{}': {}", path, strerror(errno));
    exit(EXIT_FAILURE);
  }
  return f;
}

struct Args {
  std::string prog_list, test_name;
  unsigned mem_ports = 0, mem_w = 0, mem_sz = 0, mem_latency = 0, vreg_w = 0;
  std::string itrace, vcd, commit_prefix;
  uint64_t trace_start = 0, trace_end = 0;
};

template <class T>
bool parse_num(std::string_view s, const char *name, T &out, bool nonzero = true) {
  auto [end, ec] = std::from_chars(s.data(), s.data() + s.size(), out);
  if (ec != std::errc{} || end != s.data() + s.size() || (nonzero && out == 0)) {
    std::println(stderr, "ERROR: invalid {} argument `{}'", name, s);
    return false;
  }
  return true;
}

bool parse_args(int argc, char **argv, Args &a) {
  enum { TRACE_START = 256, TRACE_END };
  static constexpr option long_options[] = {
      {"itrace", required_argument, nullptr, 'i'},
      {"trace", required_argument, nullptr, 't'},
      {"commit", required_argument, nullptr, 'c'},
      {"trace-start", required_argument, nullptr, TRACE_START},
      {"trace-end", required_argument, nullptr, TRACE_END},
      {}};
  for (int opt; (opt = getopt_long(argc, argv, "i:t:c:", long_options, nullptr)) != -1;) {
    switch (opt) {
    case 'i': a.itrace = optarg; break;
    case 't': a.vcd = optarg; break;
    case 'c': a.commit_prefix = optarg; break;
    case TRACE_START:
      if (!parse_num(optarg, "--trace-start", a.trace_start, false)) return false;
      break;
    case TRACE_END:
      if (!parse_num(optarg, "--trace-end", a.trace_end, false)) return false;
      break;
    default: return false;
    }
  }
  // getopt_long moves the positional arguments to the end.
  if (argc - optind < 9)
    return false;
  char **pos = argv + optind;
  unsigned unused;
  a.prog_list = pos[0];
  a.test_name = pos[6];
  return parse_num(pos[1], "MEM_PORTS", a.mem_ports) &&
         parse_num(pos[2], "MEM_W", a.mem_w) &&
         parse_num(pos[3], "MEM_SZ", a.mem_sz) &&
         parse_num(pos[4], "MEM_LATENCY", a.mem_latency) &&
         parse_num(pos[5], "EXTRA_CYCLES", unused, false) &&
         parse_num(pos[7], "VREG_W", a.vreg_w) &&
         parse_num(pos[8], "NUM_TEST_CASES", unused, false);
}

// First line of the program list: "<prog> [<ref_path> <ref_start> <ref_end>]".
bool load_program(const std::string &list, Memory &mem) {
  std::ifstream f(list);
  std::string line, prog, ref;
  if (!std::getline(f, line)) {
    std::println(stderr, "ERROR: cannot read program list `{}'", list);
    return false;
  }
  uint32_t ref_start, ref_end;
  std::istringstream ss(line);
  ss >> prog >> ref >> std::hex >> ref_start >> ref_end;
  if (!mem.load_vmem(prog))
    return false;
  if (ss) // reference region given
    mem.dump(ref_start, ref_end, ref);
  return true;
}

// Per-cycle bookkeeping: cycle counter, instruction trace, waveform, commits,
// stall detection.
class Monitor {
public:
  Monitor(Vvproc_top &top, const Args &a) : top_(top), args_(a) {
    if (!a.itrace.empty()) {
      std::println(stderr, "Enable instruction tracing to {}", a.itrace);
      itrace_ = open_or_die(a.itrace);
    }
    if (!a.commit_prefix.empty()) {
      xreg_log_ = open_or_die(a.commit_prefix + a.test_name + "_xreg_commits_verilator.txt");
      vreg_log_ = open_or_die(a.commit_prefix + a.test_name + "_vreg_commits_verilator.txt");
    }
    if (!a.vcd.empty()) {
#ifdef TRACE_VCD
      Verilated::traceEverOn(true);
      vcd_ = std::make_unique<VerilatedVcdC>();
      top_.trace(vcd_.get(), 99); // 99 levels of hierarchy
      vcd_->open(a.vcd.c_str());
#else
      std::println(stderr, "ERROR: --trace needs a model built with TRACE");
      exit(EXIT_FAILURE);
#endif
    }
  }

#ifdef TRACE_VCD
  ~Monitor() {
    if (vcd_)
      vcd_->close();
  }
#endif

  // One simulated cycle: count it, record a retired instruction, dump the VCD.
  void tick() {
    cycles_++;
    if (auto r = tb_core::retire(top_); r && itrace_) {
      std::println(itrace_.get(), "{:08x}, {:08x}, {}, {}", r->pc, r->info,
                   cycles_, cycles_ - last_retire_cycle_);
      last_retire_cycle_ = cycles_;
    }
#ifdef TRACE_VCD
    if (vcd_ && (args_.trace_end == 0 ||
                 (cycles_ >= args_.trace_start && cycles_ < args_.trace_end)))
      vcd_->dump(cycles_);
#endif
  }

  void log_commits() {
    if (xreg_log_)
      tb_core::log_xreg_commit(top_, xreg_log_.get());
    if (vreg_log_)
      tb_core::log_vreg_commit(top_, args_.vreg_w, vreg_log_.get());
  }

  // True once the fetch PC has not changed for `limit` consecutive calls.
  bool stalled(uint32_t limit) {
    uint32_t pc = tb_core::fetch_pc(top_);
    stalled_cycles_ = std::exchange(last_fetch_pc_, pc) == pc ? stalled_cycles_ + 1 : 0;
    if (stalled_cycles_ < limit)
      return false;
    std::println(stderr, "ERROR: SIMULATION STALLED FOR {} CYCLES AT IF_PC = 0x{:x}",
                 limit, pc);
    return true;
  }

private:
  Vvproc_top &top_;
  const Args &args_;
  File itrace_, xreg_log_, vreg_log_;
#ifdef TRACE_VCD
  std::unique_ptr<VerilatedVcdC> vcd_;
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

// Byte 0 of a scalar store to `addr` in this cycle, if any.
std::optional<char> mmio_write(const Vvproc_top &top, uint32_t addr) {
  if (top.mem_req_o && top.mem_we_o && top.mem_addr_o == addr)
    return static_cast<char>(top.mem_wdata_o & 0xFF);
  return std::nullopt;
}

template <class T> const uint8_t *bytes(const T &v) {
  return reinterpret_cast<const uint8_t *>(&v);
}

int simulate(Vvproc_top &top, const Args &a, Memory &mem) {
  Monitor mon(top, a);
  MemPort dmem(a.mem_w, a.mem_latency), imem(IMEM_W, a.mem_latency);
  std::vector<MemPort> vmem(a.mem_ports, MemPort(a.mem_w, a.mem_latency));
  const unsigned w_bytes = a.mem_w / 8;

  // Reset: 10 cycles with rst_ni low (each half cycle counts as a cycle).
  top.mem_rvalid_i = 0;
  top.mem_irvalid_i = 0;
  for (unsigned p = 0; p < a.mem_ports; p++)
    top.vec_mem_rvalid_i[p] = 0;
  tb_core::init_inputs(top);
  top.rst_ni = 0;
  for (int i = 0; i < 10; i++) {
    for (int clk : {0, 1}) {
      top.clk_i = clk;
      top.eval();
      mon.tick();
    }
  }
  top.rst_ni = 1;
  top.eval();
  mon.tick();
  // Legacy: vector rvalid is high in the first cycle after reset. Kept so that
  // cycle counts stay identical to existing traces.
  for (unsigned p = 0; p < a.mem_ports; p++)
    top.vec_mem_rvalid_i[p] = 1;

  while (true) {
    // Rising edge.
    top.eval();
    top.clk_i = 1;
    top.eval();

    // Drive the responses due in this cycle, then shift the latency pipelines.
    const auto &dr = dmem.response();
    memcpy(&top.mem_rdata_i, dr.data.data(), w_bytes);
    top.mem_rvalid_i = dr.valid && !dr.is_write;
    top.mem_wvalid_i = dr.valid && dr.is_write;
    top.mem_err_i = dr.err;
    top.mem_src_i = dr.src;
    dmem.advance();
    for (unsigned p = 0; p < a.mem_ports; p++) {
      const auto &r = vmem[p].response();
      memcpy(&top.vec_mem_rdata_i[p], r.data.data(), w_bytes);
      top.vec_mem_err_i[p] = r.err;
      top.vec_mem_id_i[p] = r.src;        // OBI id, limited to 1 bit
      top.vec_mem_rvalid_i[p] = r.valid;  // vector stores also respond on rvalid
      vmem[p].advance();
    }

    // Grant requests of non-busy ports and serve them.
    top.mem_gnt_i = !dmem.busy && top.mem_req_o;
    top.mem_ignt_i = !imem.busy && top.mem_ireq_o;
    for (unsigned p = 0; p < a.mem_ports; p++)
      top.vec_mem_gnt_i[p] = !vmem[p].busy && top.vec_mem_req_o[p];

    const uint32_t daddr = top.mem_addr_o & ~3u;
    const bool dreq = top.mem_req_o && top.mem_gnt_i;
    dmem.write(mem, daddr, dreq && top.mem_we_o, top.mem_src_o,
               bytes(top.mem_wdata_o), bytes(top.mem_be_o));
    dmem.load(mem, daddr, dreq && !top.mem_we_o, top.mem_src_o);
    for (unsigned p = 0; p < a.mem_ports; p++) {
      const bool req = top.vec_mem_req_o[p] && top.vec_mem_gnt_i[p];
      const bool id = top.vec_mem_id_o[p];
      vmem[p].write(mem, top.vec_mem_addr_o[p], req && top.vec_mem_we_o[p], id,
                    bytes(top.vec_mem_wdata_o[p]), bytes(top.vec_mem_be_o[p]));
      vmem[p].load(mem, top.vec_mem_addr_o[p], req && !top.vec_mem_we_o[p], id);
    }

    // Instruction port (read only; src holds the OBI id).
    const auto &ir = imem.response();
    memcpy(&top.mem_irdata_i, ir.data.data(), IMEM_W / 8);
    top.mem_irvalid_i = ir.valid;
    top.mem_ierr_i = ir.err;
    top.mem_iid_i = ir.src;
    imem.advance();
    imem.load(mem, top.mem_iaddr_o, top.mem_ireq_o && top.mem_ignt_i, top.mem_iid_o);
    top.eval();

    track_outstanding(dmem, top.mem_req_o && top.mem_gnt_i,
                      top.mem_rvalid_i || top.mem_wvalid_i);
    for (unsigned p = 0; p < a.mem_ports; p++)
      track_outstanding(vmem[p], top.vec_mem_req_o[p] && top.vec_mem_gnt_i[p],
                        top.vec_mem_rvalid_i[p]);
    track_outstanding(imem, top.mem_ireq_o && top.mem_ignt_i, top.mem_irvalid_i);
    top.eval();

    // Memory mapped IO: exit code and UART.
    if (auto code = mmio_write(top, MMIO_EXIT)) {
      std::println(stderr, "{}", *code == 0 ? "SUCCESS: TEST PASS"
                                            : "ERROR: TEST FAILURE - FAILED OUTPUT VALIDATION");
      return *code != 0;
    }
    if (auto c = mmio_write(top, MMIO_UART))
      putc(*c, stderr);

    // Falling edge.
    top.clk_i = 0;
    top.eval();
    mon.tick();
    mon.log_commits();

    if (tb_core::fetch_pc(top) == TRAP_VECTOR) {
      std::println(stderr, "ERROR: TEST FAILURE - Interrupt Called");
      return 1;
    }
    if (mon.stalled(STALL_CYCLES))
      return 1;
  }
}

} // namespace

int main(int argc, char **argv) {
  std::println(stderr, "Starting Verilator Main()");
  Args args;
  if (!parse_args(argc, argv, args)) {
    std::println(stderr,
                 "Usage: {} PROG_PATHS_LIST MEM_PORTS MEM_W MEM_SZ MEM_LATENCY "
                 "EXTRA_CYCLES TEST_NAME VREG_W NUM_TEST_CASES\n"
                 "          [--itrace|-i FILE] [--trace|-t FILE] [--trace-start N] "
                 "[--trace-end N] [--commit|-c PREFIX]",
                 argv[0]);
    return 1;
  }
  Memory mem(args.mem_sz);
  if (!load_program(args.prog_list, mem))
    return 2;

  auto top = std::make_unique<Vvproc_top>();
  int exit_code = simulate(*top, args, mem);
  top->final();
  return exit_code;
}
