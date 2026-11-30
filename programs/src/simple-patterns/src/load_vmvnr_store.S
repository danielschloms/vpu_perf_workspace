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
	la            a0, data
	addi          a1, a0, 128
	addi          a2, a1, 128
	li            a3, 10
	li            a4, 128
	MATCH_START
# li t0, 32
# vsetvli t1, t0, e32, m1, ta, ma
	vsetvli       zero, zero, e32, m1, ta, ma
	NOP_4
	vle32.v       v0,(a0)
	vmv1r.v       v0,v1
	vse32.v       v1,(a0)
	NOP_32
	vmv2r.v       v0,v2
	NOP_16
	MATCH_END
	andi          a0,a0,0
	lw            ra,28(sp)
	lw            s0,24(sp)
	addi          sp,sp,32
	RET_INSTR
	.size         main, .-main

	.data
data:
	MEM_WORDS_256
	MEM_WORDS_256

	.size         main, .-data
.ident "GCC:
	14.2.0"
	.section      .note.GNU-stack,"",@progbits

