// Unit-stride, strided and indexed loads/stores, load-use chaining into vadd.
#include "asm.h"
PROLOGUE
  MATCH_START
  la a0, data
  li t0, 1024
  .irp w, 8, 16, 32, 64
  .irp lmul, m1, m4
  vsetvli t1, t0, e\w, \lmul, ta, ma
  vle\w\().v v8, (a0)
  vadd.vv v16, v8, v8
  vse\w\().v v16, (a0)
  NOP_16
  .endr
  .endr
  li t0, 32
  li t2, 8
  vsetvli t1, t0, e32, m1, ta, ma
  vlse32.v v8, (a0), t2
  vsse32.v v8, (a0), t2
  NOP_16
  vid.v v4
  vsll.vi v4, v4, 2
  vluxei32.v v8, (a0), v4
  vsuxei32.v v8, (a0), v4
  NOP_16
  MATCH_END
EPILOGUE
DATA_4K
