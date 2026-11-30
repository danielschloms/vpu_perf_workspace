#include "asm.h"
/*
 * Strided load/store calibration pattern.
 * Element-wise accesses with different strides and base offsets per SEW and
 * LMUL, isolated by NOP_16 so the following scalar instruction exposes each
 * latency. Used to check whether the per-element cost depends on the element
 * width or on the address alignment.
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
  addi          a1, a0, 1024
  MATCH_START
  NOP_16

  # ---- e8 m1, stride 1, base offset 0 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 1
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 1, base offset 1 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 1
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 2, base offset 0 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 2
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 2, base offset 1 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 2
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 3, base offset 0 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 3
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 3, base offset 1 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 3
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 4, base offset 0 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 4
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 4, base offset 1 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 4
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 8, base offset 0 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 8
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m1, stride 8, base offset 1 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  li            t2, 8
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 1, base offset 0 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 1
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 1, base offset 1 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 1
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 2, base offset 0 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 2
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 2, base offset 1 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 2
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 3, base offset 0 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 3
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 3, base offset 1 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 3
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 4, base offset 0 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 4
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 4, base offset 1 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 4
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 8, base offset 0 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 8
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e8 m2, stride 8, base offset 1 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  li            t2, 8
  addi          a2, a0, 1
  addi          a3, a1, 1
  NOP_16
  vlse8.v       v8, (a2), t2
  NOP_16
  vsse8.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 2, base offset 0 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 2
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 2, base offset 2 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 2
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 4, base offset 0 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 4
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 4, base offset 2 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 4
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 6, base offset 0 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 6
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 6, base offset 2 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 6
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 8, base offset 0 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 8
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m1, stride 8, base offset 2 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  li            t2, 8
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 2, base offset 0 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 2
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 2, base offset 2 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 2
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 4, base offset 0 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 4
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 4, base offset 2 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 4
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 6, base offset 0 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 6
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 6, base offset 2 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 6
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 8, base offset 0 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 8
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e16 m2, stride 8, base offset 2 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  li            t2, 8
  addi          a2, a0, 2
  addi          a3, a1, 2
  NOP_16
  vlse16.v       v8, (a2), t2
  NOP_16
  vsse16.v       v8, (a3), t2
  NOP_16
  # ---- e32 m1, stride 4, base offset 0 ----
  vsetvli       t1, zero, e32, m1, ta, ma
  li            t2, 4
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse32.v       v8, (a2), t2
  NOP_16
  vsse32.v       v8, (a3), t2
  NOP_16
  # ---- e32 m1, stride 8, base offset 0 ----
  vsetvli       t1, zero, e32, m1, ta, ma
  li            t2, 8
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse32.v       v8, (a2), t2
  NOP_16
  vsse32.v       v8, (a3), t2
  NOP_16
  # ---- e32 m1, stride 12, base offset 0 ----
  vsetvli       t1, zero, e32, m1, ta, ma
  li            t2, 12
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse32.v       v8, (a2), t2
  NOP_16
  vsse32.v       v8, (a3), t2
  NOP_16
  # ---- e32 m2, stride 4, base offset 0 ----
  vsetvli       t1, zero, e32, m2, ta, ma
  li            t2, 4
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse32.v       v8, (a2), t2
  NOP_16
  vsse32.v       v8, (a3), t2
  NOP_16
  # ---- e32 m2, stride 8, base offset 0 ----
  vsetvli       t1, zero, e32, m2, ta, ma
  li            t2, 8
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse32.v       v8, (a2), t2
  NOP_16
  vsse32.v       v8, (a3), t2
  NOP_16
  # ---- e32 m2, stride 12, base offset 0 ----
  vsetvli       t1, zero, e32, m2, ta, ma
  li            t2, 12
  addi          a2, a0, 0
  addi          a3, a1, 0
  NOP_16
  vlse32.v       v8, (a2), t2
  NOP_16
  vsse32.v       v8, (a3), t2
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

  .section      .note.GNU-stack,"",@progbits
