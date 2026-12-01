// Independent and dependent vadd/vand at all SEW x LMUL combinations (VALU throughput, startup).
#include "asm.h"
PROLOGUE
  MATCH_START
  li t0, 1024
  .irp sew, e8, e16, e32, e64
  .irp lmul, m1, m2, m4, m8
  vsetvli t1, t0, \sew, \lmul, ta, ma
  vadd.vv v8, v16, v24
  vadd.vv v16, v8, v24
  vand.vv v24, v8, v16
  NOP_16
  .endr
  .endr
  MATCH_END
EPILOGUE
DATA_4K
