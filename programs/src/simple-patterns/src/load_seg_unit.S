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
	vsetvli       zero, zero, e8, m1, ta, ma
	NOP_4
	vlseg2e8.v    v0, (a2)
	vlseg2e8.v    v4, (a2)
	vlseg2e8.v    v8, (a2)
	vlseg2e8.v    v12, (a2)
	NOP_8
	vlseg3e8.v    v0, (a2)
	vlseg3e8.v    v4, (a2)
	vlseg3e8.v    v8, (a2)
	vlseg3e8.v    v12, (a2)
	NOP_8
	vlseg4e8.v    v0, (a2)
	vlseg4e8.v    v4, (a2)
	vlseg4e8.v    v8, (a2)
	vlseg4e8.v    v12, (a2)
	NOP_8
	vlseg5e8.v    v0, (a2)
	vlseg5e8.v    v4, (a2)
	vlseg5e8.v    v8, (a2)
	vlseg5e8.v    v12, (a2)
	NOP_8
	vlseg6e8.v    v0, (a2)
	vlseg6e8.v    v4, (a2)
	vlseg6e8.v    v8, (a2)
	vlseg6e8.v    v12, (a2)
	NOP_8
	vlseg7e8.v    v0, (a2)
	vlseg7e8.v    v4, (a2)
	vlseg7e8.v    v8, (a2)
	vlseg7e8.v    v12, (a2)
	NOP_8
	vlseg8e8.v    v0, (a2)
	vlseg8e8.v    v4, (a2)
	vlseg8e8.v    v8, (a2)
	vlseg8e8.v    v12, (a2)
	NOP_4
	MATCH_END
	andi          a0,a0,0
	lw            ra,28(sp)
	lw            s0,24(sp)
	addi          sp,sp,32
	RET_INSTR
	.size         main, .-main

	.data
	# .balign 32
data:
	MEM_WORDS_256
	MEM_WORDS_256

	.size         main, .-data
.ident "GCC:
	14.2.0"
	.section      .note.GNU-stack,"",@progbits

