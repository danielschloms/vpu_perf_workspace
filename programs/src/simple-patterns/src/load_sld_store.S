#include "asm.h"
/*
 * Slide unit (VSLD) calibration pattern.
 * For every SEW (8/16/32) and LMUL (1/2/4/8) at VLMAX, each slide variant
 * (up/down by register and immediate, slide1up/down, a large down slide)
 * runs isolated between NOP_16 blocks, followed by a dependent store.
 * The last part of each block issues two slides back-to-back plus a dependent
 * vadd to expose structural and result latencies.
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
  li            t5, 1
  li            t6, 5
  MATCH_START
  NOP_16

  # ---- e8, m1 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  vle8.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse8.v       v16, (a1)
  NOP_16
  # ---- e8, m2 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  vle8.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse8.v       v16, (a1)
  NOP_16
  # ---- e8, m4 ----
  vsetvli       t1, zero, e8, m4, ta, ma
  vle8.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse8.v       v16, (a1)
  NOP_16
  # ---- e8, m8 ----
  vsetvli       t1, zero, e8, m8, ta, ma
  vle8.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse8.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse8.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse8.v       v16, (a1)
  NOP_16
  # ---- e16, m1 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  vle16.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse16.v       v16, (a1)
  NOP_16
  # ---- e16, m2 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  vle16.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse16.v       v16, (a1)
  NOP_16
  # ---- e16, m4 ----
  vsetvli       t1, zero, e16, m4, ta, ma
  vle16.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse16.v       v16, (a1)
  NOP_16
  # ---- e16, m8 ----
  vsetvli       t1, zero, e16, m8, ta, ma
  vle16.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse16.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse16.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse16.v       v16, (a1)
  NOP_16
  # ---- e32, m1 ----
  vsetvli       t1, zero, e32, m1, ta, ma
  vle32.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse32.v       v16, (a1)
  NOP_16
  # ---- e32, m2 ----
  vsetvli       t1, zero, e32, m2, ta, ma
  vle32.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse32.v       v16, (a1)
  NOP_16
  # ---- e32, m4 ----
  vsetvli       t1, zero, e32, m4, ta, ma
  vle32.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse32.v       v16, (a1)
  NOP_16
  # ---- e32, m8 ----
  vsetvli       t1, zero, e32, m8, ta, ma
  vle32.v       v8, (a0)
  NOP_16
  vslideup.vx   v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1up.vx  v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslide1down.vx v16, v8, t5
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vi   v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vi v16, v8, 3
  vse32.v       v16, (a1)
  NOP_16
  vslidedown.vx v16, v8, t6
  vse32.v       v16, (a1)
  NOP_16
  vslideup.vx   v16, v8, t5
  vslidedown.vx v24, v8, t5
  vadd.vv       v16, v16, v24
  vse32.v       v16, (a1)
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
  MEM_WORDS_256
  MEM_WORDS_256

  .size         main, .-data
  .section      .note.GNU-stack,"",@progbits
