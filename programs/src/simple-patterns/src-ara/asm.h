#pragma once
/* RV64 simple patterns for Ara (CVA6 + Ara) and ETISS RV64IMACFDV.
 * Both runtimes end the program when main returns: Ara's crt0 writes a0 to the
 * EOC register, the ETISS runtime calls exit() (semihosting). */
#define RET_INSTR li a0, 0; ret

/* Start and end label for the ETISS/RTL address matching */
#define MATCH_START address_match_start:
#define MATCH_END address_match_end:

#define PROLOGUE        \
  .text;                \
  .balign 64; /* same I$ line offset in the ETISS and RTL ELFs */ \
  .globl main;          \
  .type main, @function;\
main:                   \
  addi sp, sp, -16;     \
  sd   ra, 8(sp);

#define EPILOGUE        \
  ld   ra, 8(sp);       \
  addi sp, sp, 16;      \
  RET_INSTR

#define NOP_4  nop; nop; nop; nop;
#define NOP_16 NOP_4 NOP_4 NOP_4 NOP_4

/* 4 KiB of data (enough for VLEN=2048, LMUL=8 at e8 = 2 KiB per register group) */
#define DATA_4K .data; .align 6; data: .rept 1024; .word 0x12345678; .endr
