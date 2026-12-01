// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
//
// Main memory and fixed-latency memory ports of the Verilator testbench.

#ifndef TB_MEMORY_H
#define TB_MEMORY_H

#include <cstdint>
#include <string>
#include <vector>

// Flat byte-addressed main memory. Addresses are masked to 31 bits.
class Memory {
public:
  explicit Memory(uint32_t size) : bytes_(size, 0) {}

  uint32_t size() const { return bytes_.size(); }
  static uint32_t mask(uint32_t addr) { return addr & 0x7FFFFFFFu; }
  bool contains(uint32_t addr) const { return mask(addr) < size(); }
  uint8_t &at(uint32_t addr) { return bytes_[mask(addr)]; }

  // Load a .vmem image ("@<word address>" lines and 32-bit hex words).
  bool load_vmem(const std::string &path);
  // Dump [start, end) as 32-bit hex words, one per line.
  void dump(uint32_t start, uint32_t end, const std::string &path);

private:
  std::vector<uint8_t> bytes_;
};

// A memory response travelling through the latency pipeline.
struct MemResponse {
  std::vector<uint8_t> data;
  bool valid = false;
  bool err = false;
  bool src = false;      // request source / OBI id (stored as a single bit)
  bool is_write = false; // response to a write (scalar data port: wvalid)
};

// One memory port with a fixed response latency (>= 1 cycle).
//
// Per cycle, in this order:
//   1. response() is driven onto the model inputs,
//   2. advance() shifts the pipeline and clears the new head,
//   3. write() / load() handle the request granted in this cycle.
class MemPort {
public:
  MemPort(unsigned width_bits, unsigned latency);

  const MemResponse &response() const { return queue_.back(); }
  void advance();

  // Writes are performed immediately; the response only signals completion.
  void write(Memory &mem, uint32_t addr, bool req, bool src,
             const uint8_t *wdata, const uint8_t *be);
  void load(Memory &mem, uint32_t addr, bool req, bool src);

  // Requests granted but not yet answered; the port is busy at 2.
  int outstanding = 0;
  bool busy = false;

private:
  unsigned width_bytes_;
  std::vector<MemResponse> queue_; // [0] = newest, back() = oldest
};

#endif
