#include "asm.h"
/*
 * Indexed load/store calibration pattern.
 * For every data SEW (8/16/32), LMUL (1/2, plus mf2/mf4 cases) and index EEW (8/16/32) an index
 * vector addressing contiguous elements is loaded, then unordered/ordered
 * indexed loads and an unordered indexed store run isolated between NOP_16
 * blocks, so the following scalar instruction exposes each latency.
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
  MATCH_START
  NOP_16

  # ---- data e8 m1, index ei8 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  la            a2, idx8_1
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vloxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e8 m1, index ei16 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  la            a2, idx16_1
  vle16.v       v16, (a2)
  NOP_16
  vluxei16.v    v8, (a0), v16
  NOP_16
  vloxei16.v    v8, (a0), v16
  NOP_16
  vsuxei16.v    v8, (a1), v16
  NOP_16
  # ---- data e8 m1, index ei32 ----
  vsetvli       t1, zero, e8, m1, ta, ma
  la            a2, idx32_1
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vloxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e8 m2, index ei8 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  la            a2, idx8_1
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vloxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e8 m2, index ei16 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  la            a2, idx16_1
  vle16.v       v16, (a2)
  NOP_16
  vluxei16.v    v8, (a0), v16
  NOP_16
  vloxei16.v    v8, (a0), v16
  NOP_16
  vsuxei16.v    v8, (a1), v16
  NOP_16
  # ---- data e8 m2, index ei32 ----
  vsetvli       t1, zero, e8, m2, ta, ma
  la            a2, idx32_1
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vloxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e16 m1, index ei8 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  la            a2, idx8_2
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vloxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e16 m1, index ei16 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  la            a2, idx16_2
  vle16.v       v16, (a2)
  NOP_16
  vluxei16.v    v8, (a0), v16
  NOP_16
  vloxei16.v    v8, (a0), v16
  NOP_16
  vsuxei16.v    v8, (a1), v16
  NOP_16
  # ---- data e16 m1, index ei32 ----
  vsetvli       t1, zero, e16, m1, ta, ma
  la            a2, idx32_2
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vloxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e16 m2, index ei8 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  la            a2, idx8_2
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vloxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e16 m2, index ei16 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  la            a2, idx16_2
  vle16.v       v16, (a2)
  NOP_16
  vluxei16.v    v8, (a0), v16
  NOP_16
  vloxei16.v    v8, (a0), v16
  NOP_16
  vsuxei16.v    v8, (a1), v16
  NOP_16
  # ---- data e16 m2, index ei32 ----
  vsetvli       t1, zero, e16, m2, ta, ma
  la            a2, idx32_2
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vloxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e32 m1, index ei8 ----
  vsetvli       t1, zero, e32, m1, ta, ma
  la            a2, idx8_4
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vloxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e32 m1, index ei16 ----
  vsetvli       t1, zero, e32, m1, ta, ma
  la            a2, idx16_4
  vle16.v       v16, (a2)
  NOP_16
  vluxei16.v    v8, (a0), v16
  NOP_16
  vloxei16.v    v8, (a0), v16
  NOP_16
  vsuxei16.v    v8, (a1), v16
  NOP_16
  # ---- data e32 m1, index ei32 ----
  vsetvli       t1, zero, e32, m1, ta, ma
  la            a2, idx32_4
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vloxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e32 m2, index ei8 ----
  vsetvli       t1, zero, e32, m2, ta, ma
  la            a2, idx8_4
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vloxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e32 m2, index ei16 ----
  vsetvli       t1, zero, e32, m2, ta, ma
  la            a2, idx16_4
  vle16.v       v16, (a2)
  NOP_16
  vluxei16.v    v8, (a0), v16
  NOP_16
  vloxei16.v    v8, (a0), v16
  NOP_16
  vsuxei16.v    v8, (a1), v16
  NOP_16
  # ---- data e32 m2, index ei32 ----
  vsetvli       t1, zero, e32, m2, ta, ma
  la            a2, idx32_4
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vloxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e8 mf2, index ei8 (fractional LMUL) ----
  vsetvli       t1, zero, e8, mf2, ta, ma
  la            a2, idx8_1
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e8 mf2, index ei32 (fractional LMUL) ----
  vsetvli       t1, zero, e8, mf2, ta, ma
  la            a2, idx32_1
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e8 mf4, index ei8 (fractional LMUL) ----
  vsetvli       t1, zero, e8, mf4, ta, ma
  la            a2, idx8_1
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e8 mf4, index ei32 (fractional LMUL) ----
  vsetvli       t1, zero, e8, mf4, ta, ma
  la            a2, idx32_1
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
  NOP_16
  # ---- data e16 mf2, index ei8 (fractional LMUL) ----
  vsetvli       t1, zero, e16, mf2, ta, ma
  la            a2, idx8_2
  vle8.v       v16, (a2)
  NOP_16
  vluxei8.v    v8, (a0), v16
  NOP_16
  vsuxei8.v    v8, (a1), v16
  NOP_16
  # ---- data e16 mf2, index ei32 (fractional LMUL) ----
  vsetvli       t1, zero, e16, mf2, ta, ma
  la            a2, idx32_2
  vle32.v       v16, (a2)
  NOP_16
  vluxei32.v    v8, (a0), v16
  NOP_16
  vsuxei32.v    v8, (a1), v16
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
idx8_1:
  .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31
  .align 2
idx16_1:
  .half 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31
  .align 2
idx32_1:
  .word 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31
  .align 2
idx8_2:
  .byte 0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50, 52, 54, 56, 58, 60, 62
  .align 2
idx16_2:
  .half 0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50, 52, 54, 56, 58, 60, 62
  .align 2
idx32_2:
  .word 0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50, 52, 54, 56, 58, 60, 62
  .align 2
idx8_4:
  .byte 0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 68, 72, 76, 80, 84, 88, 92, 96, 100, 104, 108, 112, 116, 120, 124
  .align 2
idx16_4:
  .half 0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 68, 72, 76, 80, 84, 88, 92, 96, 100, 104, 108, 112, 116, 120, 124
  .align 2
idx32_4:
  .word 0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 68, 72, 76, 80, 84, 88, 92, 96, 100, 104, 108, 112, 116, 120, 124

  .section      .note.GNU-stack,"",@progbits
