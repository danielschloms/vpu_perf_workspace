#include "asm.h"
	# Scalar -> vector operand dependencies (load-use, CSR reads).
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
	vsetvli       t0, zero, e32, m1, ta, ma
	MATCH_START
	NOP_16
	# ---- load-use into scalar add (reference)
	lw            a1, 0(a0)
	add           a2, a1, a1
	NOP_16
	# ---- load-use into vector .vx
	lw            a1, 0(a0)
	vadd.vx       v8, v2, a1
	NOP_16
	# ---- load, independent vector, then use
	lw            a1, 0(a0)
	vadd.vv       v10, v2, v4
	vadd.vx       v8, v2, a1
	NOP_16
	# ---- load-use into vector store address
	lw            a1, 0(a0)
	vse32.v       v8, (a1)
	NOP_16
	NOP_16
	# ---- csrr vlenb, independent scalar
	csrr          t6, vlenb
	add           a2, a3, a3
	NOP_16
	# ---- csrr vlenb, use in scalar
	csrr          t6, vlenb
	add           a2, t6, t6
	NOP_16
	# ---- csrr vlenb, independent vector
	csrr          t6, vlenb
	vadd.vv       v10, v2, v4
	NOP_16
	# ---- csrr vlenb, independent vector store
	csrr          t6, vlenb
	vse32.v       v8, (a0)
	NOP_16
	NOP_16
	# ---- csrr vl, independent scalar
	csrr          t6, vl
	add           a2, a3, a3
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
	.word 0x00100800
	MEM_WORDS_256
	.section      .note.GNU-stack,"",@progbits
