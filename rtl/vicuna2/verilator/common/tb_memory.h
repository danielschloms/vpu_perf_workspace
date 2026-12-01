// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
//
// Main memory and fixed-latency memory ports of the Verilator testbench.

#pragma once

#include <algorithm>
#include <cstdint>
#include <fstream>
#include <print>
#include <sstream>
#include <string>
#include <vector>

// Flat byte-addressed main memory. Addresses are masked to 31 bits.
class Memory {
public:
  explicit Memory(uint32_t size) : bytes_(size) {}

  bool contains(uint32_t addr) const { return mask(addr) < bytes_.size(); }
  uint8_t &at(uint32_t addr) { return bytes_[mask(addr)]; }

  // .vmem image: "@<word address>" and 32-bit hex words (little endian);
  // lines starting with '#' or '/' are comments.
  bool load_vmem(const std::string &path) {
    std::ifstream f(path);
    if (!f) {
      std::println(stderr, "ERROR: invalid program path `{}'", path);
      return false;
    }
    uint32_t addr = 0;
    for (std::string line; std::getline(f, line);) {
      if (line.empty() || line[0] == '#' || line[0] == '/')
        continue;
      std::istringstream ss(line);
      ss >> std::hex;
      if (line[0] == '@') {
        ss.ignore();
        ss >> addr;
        addr *= 4;
      }
      for (uint32_t word; ss >> word; addr += 4)
        for (int i = 0; i < 4; i++)
          at(addr + i) = word >> (8 * i);
    }
    return true;
  }

  // Dump [start, end) as 32-bit hex words, one per line.
  void dump(uint32_t start, uint32_t end, const std::string &path) {
    std::ofstream f(path);
    for (uint32_t a = start; a < end; a += 4)
      std::println(f, "{:08x}", at(a) | at(a + 1) << 8 | at(a + 2) << 16 |
                                    uint32_t(at(a + 3)) << 24);
  }

private:
  static uint32_t mask(uint32_t addr) { return addr & 0x7FFFFFFFu; }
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
  MemPort(unsigned width_bits, unsigned latency)
      : width_(width_bits / 8), queue_(latency, empty()) {}

  const MemResponse &response() const { return queue_.back(); }

  void advance() {
    std::shift_right(queue_.begin(), queue_.end(), 1);
    queue_.front() = empty();
  }

  // Writes are performed immediately; the response only signals completion.
  void write(Memory &mem, uint32_t addr, bool req, bool src,
             const uint8_t *wdata, const uint8_t *be) {
    if (!req)
      return;
    if (!mem.contains(addr))
      std::println(stderr, "ERROR: WRITE ATTEMPTED OUTSIDE OF VALID ADDRESS SPACE");
    else
      for (unsigned i = 0; i < width_; i++)
        if (be[i / 8] & (1u << (i % 8)))
          mem.at(addr + i) = wdata[i];
    respond(src, true);
  }

  void load(Memory &mem, uint32_t addr, bool req, bool src) {
    if (!req)
      return;
    if (!mem.contains(addr)) {
      std::println(stderr, "ERROR: READ ATTEMPTED OUTSIDE OF VALID ADDRESS SPACE");
      return;
    }
    for (unsigned i = 0; i < width_; i++)
      queue_.front().data[i] = mem.at(addr + i);
    respond(src, false);
  }

  // Requests granted but not yet answered; the port is busy at 2.
  int outstanding = 0;
  bool busy = false;

private:
  MemResponse empty() const { return {.data = std::vector<uint8_t>(width_)}; }
  void respond(bool src, bool is_write) {
    auto &r = queue_.front();
    r.valid = true;
    r.src = src;
    r.is_write = is_write;
  }

  unsigned width_;
  std::vector<MemResponse> queue_; // front = newest, back = oldest
};
