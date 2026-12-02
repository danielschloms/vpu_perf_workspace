// Vector store -> load ordering through the shared L2 port (matmult-int inner loop).
// All at e64/m1 (no reshuffles); 48 nops between cases so Ara is idle at each start.
#include "asm.h"
#define GAP NOP_16 NOP_16 NOP_16
PROLOGUE
  la a0, data
  addi a1, a0, 1024
  addi a2, a1, 1024
  li t0, 20
  vsetvli t1, t0, e64, m1, ta, ma
  vmv.v.i v1, 1
  vmv.v.i v2, 2
  vmv.v.i v3, 3
  vmv.v.i v4, 4
  GAP
  MATCH_START
  // 1. store, load from the same address (vl 20 = 160 B)
  vse64.v v1, (a0)
  vle64.v v2, (a0)
  GAP
  // 2. store, load from a different address
  vse64.v v1, (a0)
  vle64.v v2, (a1)
  GAP
  // 3. store, load, same address, vl 32 = 256 B
  li t0, 32
  vsetvli t1, t0, e64, m1, ta, ma
  vse64.v v1, (a0)
  vle64.v v2, (a0)
  GAP
  // 4. store, load, same address, vl 8 = 64 B
  li t0, 8
  vsetvli t1, t0, e64, m1, ta, ma
  vse64.v v1, (a0)
  vle64.v v2, (a0)
  GAP
  li t0, 20
  vsetvli t1, t0, e64, m1, ta, ma
  // 5. store of a just-computed value, then load
  vadd.vv v1, v3, v4
  vse64.v v1, (a0)
  vle64.v v2, (a0)
  GAP
  // 6. store, scalar load from the same address
  vse64.v v1, (a0)
  ld t2, 0(a0)
  GAP
  // 7. store, two loads
  vse64.v v1, (a0)
  vle64.v v2, (a0)
  vle64.v v3, (a1)
  GAP
  // 8. load, store to a different address
  vle64.v v2, (a1)
  vse64.v v1, (a0)
  GAP
  // 9. matmult-int inner loop body (benchmark_body.constprop.0), 4 iterations
  mv a5, a0
  mv a3, a2
  li a4, 0
  .rept 4
  snez a0, a4
  neg a0, a0
  vle64.v v2, (a5)
  vmv.v.x v0, a0
  vle64.v v4, (a1)
  ld a0, 0(a3)
  vmsne.vi v0, v0, 0
  addi a4, a4, 1
  vmv.v.x v1, a0
  vmerge.vvm v2, v3, v2, v0
  addi a3, a3, 8
  vmadd.vv v1, v4, v2
  vse64.v v1, (a5)
  .endr
  GAP
  MATCH_END
EPILOGUE
DATA_4K
