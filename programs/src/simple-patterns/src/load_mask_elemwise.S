#include "asm.h"
/*
 * Masked element-wise load/store calibration pattern.
 * e8, m1, VLMAX = 16. For different v0 masks (none/all/low half/alternating/
 * single element active) runs masked strided, indexed, segment and unit-stride
 * accesses, to check whether inactive elements cost memory cycles.
 * The last block uses vl < VLMAX to check whether tail elements cost cycles.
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
  li            t2, 1
  vsetvli       t1, zero, e8, m1, ta, ma
  la            a2, idx8
  vle8.v        v16, (a2)
  MATCH_START
  NOP_16

  # ---- mask none ----
  vsetvli       t1, zero, e8, m1, ta, mu
  la            a2, mask_none
  vlm.v         v0, (a2)
  NOP_16
  vlse8.v       v8, (a0), t2, v0.t
  NOP_16
  vsse8.v       v8, (a1), t2, v0.t
  NOP_16
  vluxei8.v     v8, (a0), v16, v0.t
  NOP_16
  vlseg2e8.v    v8, (a0), v0.t
  NOP_16
  vle8.v        v8, (a0), v0.t
  NOP_16
  # ---- mask all ----
  vsetvli       t1, zero, e8, m1, ta, mu
  la            a2, mask_all
  vlm.v         v0, (a2)
  NOP_16
  vlse8.v       v8, (a0), t2, v0.t
  NOP_16
  vsse8.v       v8, (a1), t2, v0.t
  NOP_16
  vluxei8.v     v8, (a0), v16, v0.t
  NOP_16
  vlseg2e8.v    v8, (a0), v0.t
  NOP_16
  vle8.v        v8, (a0), v0.t
  NOP_16
  # ---- mask low8 ----
  vsetvli       t1, zero, e8, m1, ta, mu
  la            a2, mask_low8
  vlm.v         v0, (a2)
  NOP_16
  vlse8.v       v8, (a0), t2, v0.t
  NOP_16
  vsse8.v       v8, (a1), t2, v0.t
  NOP_16
  vluxei8.v     v8, (a0), v16, v0.t
  NOP_16
  vlseg2e8.v    v8, (a0), v0.t
  NOP_16
  vle8.v        v8, (a0), v0.t
  NOP_16
  # ---- mask alt ----
  vsetvli       t1, zero, e8, m1, ta, mu
  la            a2, mask_alt
  vlm.v         v0, (a2)
  NOP_16
  vlse8.v       v8, (a0), t2, v0.t
  NOP_16
  vsse8.v       v8, (a1), t2, v0.t
  NOP_16
  vluxei8.v     v8, (a0), v16, v0.t
  NOP_16
  vlseg2e8.v    v8, (a0), v0.t
  NOP_16
  vle8.v        v8, (a0), v0.t
  NOP_16
  # ---- mask one ----
  vsetvli       t1, zero, e8, m1, ta, mu
  la            a2, mask_one
  vlm.v         v0, (a2)
  NOP_16
  vlse8.v       v8, (a0), t2, v0.t
  NOP_16
  vsse8.v       v8, (a1), t2, v0.t
  NOP_16
  vluxei8.v     v8, (a0), v16, v0.t
  NOP_16
  vlseg2e8.v    v8, (a0), v0.t
  NOP_16
  vle8.v        v8, (a0), v0.t
  NOP_16
  # ---- vl < VLMAX (vl = 5) ----
  li            t3, 5
  vsetvli       t1, t3, e8, m1, ta, ma
  NOP_16
  vlse8.v       v8, (a0), t2
  NOP_16
  vluxei8.v     v8, (a0), v16
  NOP_16
  vlseg2e8.v    v8, (a0)
  NOP_16
  vsse8.v       v8, (a1), t2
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
idx8:
  .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
  .align 2
mask_none:
  .byte 0x00,0x00
  .align 2
mask_all:
  .byte 0xff,0xff
  .align 2
mask_low8:
  .byte 0xff,0x00
  .align 2
mask_alt:
  .byte 0x55,0x55
  .align 2
mask_one:
  .byte 0x01,0x00
  .align 2

  .section      .note.GNU-stack,"",@progbits
