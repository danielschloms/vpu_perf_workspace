// vadd.vv with growing vl at e32/m8: per-element cost and fixed startup.
#include "asm.h"
PROLOGUE
  MATCH_START
  .irp avl, 1, 2, 4, 8, 16, 32, 64, 128, 256, 512
  li t0, \avl
  vsetvli t1, t0, e32, m8, ta, ma
  vadd.vv v8, v16, v24
  NOP_16
  .endr
  MATCH_END
EPILOGUE
DATA_4K
