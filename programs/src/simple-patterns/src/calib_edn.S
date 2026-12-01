#include "asm.h"
	# Inner loop of embench edn (vec_mpy1 style): whole-register loads,
	# widening multiply, narrowing shift, add, whole-register store.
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
	addi          a1, a1, 512
	li            a6, 3
	li            s9, 32
	addi          a2, a1, 160
	vsetvli       a3, zero, e16, m2, ta, ma
	MATCH_START
	NOP_16
loop:
	vl2re16.v     v12, (a1)
	addi          a3, a1, -400
	vl2re16.v     v14, (a3)
	vwmul.vx      v8, v12, a6
	vnsrl.wi      v12, v8, 15
	vadd.vv       v8, v14, v12
	add           a1, a1, s9
	vs2r.v        v8, (a3)
	bne           a1, a2, loop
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
	MEM_WORDS_256
	MEM_WORDS_256
	.section      .note.GNU-stack,"",@progbits
