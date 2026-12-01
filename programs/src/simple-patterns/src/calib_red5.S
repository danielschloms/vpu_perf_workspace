#include "asm.h"
	# idle reduction -> vse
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
# ---- idle reduction -> vse
	vsetvli zero, zero, e32, m2, ta, ma
	NOP_16
	vredsum.vs v8, v2, v18
	vse32.v v8, (a1)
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
