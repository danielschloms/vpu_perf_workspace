#include "asm.h"
	# edn: vwmacc -> vredsum same reg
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
	la            a1, data
	li            a2, 3
	vsetvli       t0, zero, e32, m2, ta, ma
	MATCH_START
	NOP_16
# ---- edn: vwmacc -> vredsum same reg
	vsetvli a4, zero, e16, m1, ta, ma
	NOP_16
	vwmacc.vv v8, v11, v10
	vsetvli zero, zero, e32, m2, ta, ma
	vredsum.vs v8, v8, v18
	vmv.x.s a3, v8
	slli a2, a2, 1
	NOP_16
	NOP_16
	MATCH_END
	andi          a0,a0,0
	lw            ra,28(sp)
	lw            s0,24(sp)
	addi          sp,sp,32
	RET_INSTR
	.size         main, .-main
	.data
	.balign 32
data:
	MEM_WORDS_256
	.section      .note.GNU-stack,"",@progbits
