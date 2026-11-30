#include "asm.h"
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
  MATCH_START
  li            t0, 10
  li            t1, 10

# Taken branch: 10 == 10
  beq           t0, t1, taken

# This instruction is skipped
  li            a0, 1

taken:
# Not-taken branch: 10 != 5
  li            t2, 5
  beq           t0, t2, not_taken
  NOP_4

not_taken:
  li            a2, 3
  NOP_16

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
.ident "GCC:
  14.2.0"
  .section      .note.GNU-stack,"",@progbits
