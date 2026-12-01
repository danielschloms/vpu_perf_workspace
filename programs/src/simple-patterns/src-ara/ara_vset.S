// vsetvli changing SEW (Ara reshuffles registers whose EEW changes), scalar -> vector moves.
#include "asm.h"
PROLOGUE
  MATCH_START
  li t0, 256
  vsetvli t1, t0, e32, m1, ta, ma
  vmv.v.x v8, t0
  vsetvli t1, t0, e8, m1, ta, ma
  vadd.vv v16, v8, v8
  NOP_16
  vsetvli t1, t0, e64, m1, ta, ma
  vadd.vv v16, v8, v8
  NOP_16
  .rept 8
  vsetvli t1, t0, e32, m1, ta, ma
  .endr
  NOP_16
  MATCH_END
EPILOGUE
DATA_4K
