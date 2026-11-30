#include "asm.h"
/*
 * Gather / compress (VGATHER, VELEM) calibration pattern.
 * For SEW 8/16/32 and LMUL 1/2/4 at VLMAX: vrgather.vv/vx/vi, vrgatherei16.vv
 * and vcompress.vm (all-ones and alternating mask), each isolated between
 * NOP_16 blocks and followed by a dependent store, then two back-to-back
 * gathers plus a dependent vadd.
 */
  .option       nopic
  .attribute    unaligned_access, 0
  .attribute    stack_align, 16
  .text
  .align        2
  .globl        main
  .type         main, @function
main:
  addi          sp,sp,-32
  sw            ra,28(sp)
  sw            s0,24(sp)
  addi          s0,sp,32
  la            a0, data
  addi          a1, a0, 512
  la            a2, mask_all
  la            a3, mask_alt
  li            t5, 1
  MATCH_START
  NOP_16

  # ---- e8, m1 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e8, m1, ta, ma
  vid.v         v4
  vle8.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse8.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse8.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse8.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse8.v       v24, (a1)
  NOP_16
  # ---- e8, m2 ----
  vsetvli       t1, zero, e16, m4, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e8, m2, ta, ma
  vid.v         v4
  vle8.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse8.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse8.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse8.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse8.v       v24, (a1)
  NOP_16
  # ---- e8, m4 ----
  vsetvli       t1, zero, e16, m8, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e8, m4, ta, ma
  vid.v         v4
  vle8.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse8.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse8.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse8.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse8.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse8.v       v24, (a1)
  NOP_16
  # ---- e16, m1 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e16, m1, ta, ma
  vid.v         v4
  vle16.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse16.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse16.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse16.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse16.v       v24, (a1)
  NOP_16
  # ---- e16, m2 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e16, m2, ta, ma
  vid.v         v4
  vle16.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse16.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse16.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse16.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse16.v       v24, (a1)
  NOP_16
  # ---- e16, m4 ----
  vsetvli       t1, zero, e16, m4, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e16, m4, ta, ma
  vid.v         v4
  vle16.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse16.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse16.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse16.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse16.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse16.v       v24, (a1)
  NOP_16
  # ---- e32, m1 ----
  vsetvli       t1, zero, e16, mf2, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e32, m1, ta, ma
  vid.v         v4
  vle32.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse32.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse32.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse32.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse32.v       v24, (a1)
  NOP_16
  # ---- e32, m2 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e32, m2, ta, ma
  vid.v         v4
  vle32.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse32.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse32.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse32.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse32.v       v24, (a1)
  NOP_16
  # ---- e32, m4 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  vid.v         v16
  vsetvli       t1, zero, e32, m4, ta, ma
  vid.v         v4
  vle32.v       v8, (a0)
  vlm.v         v0, (a2)
  NOP_16
  vrgather.vv   v24, v8, v4
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vx   v24, v8, t5
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vi   v24, v8, 3
  vse32.v       v24, (a1)
  NOP_16
  vrgatherei16.vv v24, v8, v16
  vse32.v       v24, (a1)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse32.v       v24, (a1)
  NOP_16
  vlm.v         v0, (a3)
  NOP_16
  vcompress.vm  v24, v8, v0
  vse32.v       v24, (a1)
  NOP_16
  vrgather.vv   v24, v8, v4
  vrgather.vv   v12, v8, v4
  vadd.vv       v24, v24, v12
  vse32.v       v24, (a1)
  NOP_16
  NOP_128

  MATCH_END
  lw            ra,28(sp)
  lw            s0,24(sp)
  addi          sp,sp,32
  RET_INSTR
  .size         main, .-main

  .data
data:
  MEM_WORDS_256
  MEM_WORDS_256
  .align 2
mask_all:
  .word 0xffffffff, 0xffffffff
  .align 2
mask_alt:
  .word 0x55555555, 0x55555555

  .section      .note.GNU-stack,"",@progbits
