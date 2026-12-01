// vmul / vmacc / vdiv (VMFPU multiplier and serial divider) at all SEW, LMUL m1 and m4.
#include "asm.h"
PROLOGUE
  MATCH_START
  li t0, 1024
  .irp sew, e8, e16, e32, e64
  vsetvli t1, t0, \sew, m1, ta, ma
  vmul.vv v8, v16, v24
  vmacc.vv v8, v16, v24
  vmul.vx v16, v8, t0
  NOP_16
  vsetvli t1, t0, \sew, m4, ta, ma
  vmul.vv v8, v16, v24
  vmacc.vv v8, v16, v24
  NOP_16
  .endr
  li t0, 16
  vsetvli t1, t0, e32, m1, ta, ma
  vdivu.vv v8, v16, v24
  NOP_16
  MATCH_END
EPILOGUE
DATA_4K
