// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for
// details SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1

#include "tb_memory.h"

#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <cstring>

bool Memory::load_vmem(const std::string &path) {
  FILE *f = fopen(path.c_str(), "r");
  if (f == nullptr) {
    fprintf(stderr, "ERROR: invalid program path `%s': %s\n", path.c_str(),
            strerror(errno));
    return false;
  }
  char buf[256];
  uint32_t addr = 0;
  while (fgets(buf, sizeof(buf), f) != nullptr) {
    if (buf[0] == '#' || buf[0] == '/')
      continue;
    char *ptr = buf;
    if (buf[0] == '@') {
      addr = strtoul(ptr + 1, &ptr, 16) * 4;
      while (*ptr == ' ')
        ptr++;
    }
    while (*ptr != '\n' && *ptr != '\0') {
      char *end;
      uint32_t word = strtoul(ptr, &end, 16);
      if (end == ptr) // trailing garbage (e.g. '\r')
        break;
      ptr = end;
      for (int i = 0; i < 4; i++)
        at(addr + i) = word >> (8 * i);
      addr += 4;
      while (*ptr == ' ')
        ptr++;
    }
  }
  fclose(f);
  return true;
}

void Memory::dump(uint32_t start, uint32_t end, const std::string &path) {
  FILE *f = fopen(path.c_str(), "w");
  if (f == nullptr) {
    fprintf(stderr, "ERROR: opening `%s': %s\n", path.c_str(), strerror(errno));
    return;
  }
  for (uint32_t addr = start; addr < end; addr += 4) {
    uint32_t word = at(addr) | (at(addr + 1) << 8) | (at(addr + 2) << 16) |
                    (uint32_t(at(addr + 3)) << 24);
    fprintf(f, "%08x\n", word);
  }
  fclose(f);
}

MemPort::MemPort(unsigned width_bits, unsigned latency)
    : width_bytes_(width_bits / 8), queue_(latency) {
  for (auto &r : queue_)
    r.data.assign(width_bytes_, 0);
}

void MemPort::advance() {
  for (size_t i = queue_.size() - 1; i > 0; i--)
    queue_[i] = queue_[i - 1];
  queue_[0] = MemResponse{};
  queue_[0].data.assign(width_bytes_, 0);
}

void MemPort::write(Memory &mem, uint32_t addr, bool req, bool src,
                    const uint8_t *wdata, const uint8_t *be) {
  if (!req)
    return;
  if (mem.contains(addr)) {
    for (unsigned i = 0; i < width_bytes_; i++)
      if (be[i / 8] & (1u << (i % 8)))
        mem.at(addr + i) = wdata[i];
  } else {
    fprintf(stderr, "ERROR: WRITE ATTEMPTED OUTSIDE OF VALID ADDRESS SPACE\n");
  }
  MemResponse &r = queue_[0];
  r.valid = true;
  r.err = false;
  r.src = src;
  r.is_write = true;
}

void MemPort::load(Memory &mem, uint32_t addr, bool req, bool src) {
  if (!req)
    return;
  if (!mem.contains(addr)) {
    fprintf(stderr, "ERROR: READ ATTEMPTED OUTSIDE OF VALID ADDRESS SPACE\n");
    return;
  }
  MemResponse &r = queue_[0];
  for (unsigned i = 0; i < width_bytes_; i++)
    r.data[i] = mem.at(addr + i);
  r.valid = true;
  r.err = false;
  r.src = src;
  r.is_write = false;
}
