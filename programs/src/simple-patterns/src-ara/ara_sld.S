// Slides (SLDU), reductions (lane-internal + inter-lane via SLDU), mask ops (MASKU), scalar moves.
#include "asm.h"
PROLOGUE
  MATCH_START
  li t0, 1024
  li t2, 1
  li t3, 5
  .irp sew, e8, e32, e64
  vsetvli t1, t0, \sew, m1, ta, ma
  vslideup.vx v8, v16, t2
  vslidedown.vx v8, v16, t2
  vslidedown.vx v8, v16, t3
  vslide1down.vx v8, v16, t2
  NOP_16
  vredsum.vs v8, v16, v24
  vmv.x.s a1, v8
  NOP_16
  vmseq.vv v0, v16, v24
  vadd.vv v8, v16, v24, v0.t
  vcpop.m a1, v0
  NOP_16
  .endr
  MATCH_END
EPILOGUE
DATA_4K
