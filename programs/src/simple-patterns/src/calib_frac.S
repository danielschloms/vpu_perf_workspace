#include "asm.h"
	# Unit-stride loads/stores with fractional EMUL (EEW < SEW): bursts of
	# 6 independent accesses per variant, pipeline drained in between.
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
	# ---- e8, m1 vle8.v
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vle8.v      v8, (a0)
	vle8.v      v12, (a0)
	vle8.v      v16, (a0)
	vle8.v      v20, (a0)
	vle8.v      v24, (a0)
	vle8.v      v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vle8.v
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vle8.v      v8, (a0)
	vle8.v      v12, (a0)
	vle8.v      v16, (a0)
	vle8.v      v20, (a0)
	vle8.v      v24, (a0)
	vle8.v      v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	# ---- e32, m1 vle8.v
	vsetvli       t0, zero, e32, m1, ta, ma
	NOP_8
	vle8.v      v8, (a0)
	vle8.v      v12, (a0)
	vle8.v      v16, (a0)
	vle8.v      v20, (a0)
	vle8.v      v24, (a0)
	vle8.v      v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	# ---- e32, m2 vle8.v
	vsetvli       t0, zero, e32, m2, ta, ma
	NOP_8
	vle8.v      v8, (a0)
	vle8.v      v12, (a0)
	vle8.v      v16, (a0)
	vle8.v      v20, (a0)
	vle8.v      v24, (a0)
	vle8.v      v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	# ---- e32, m1 vle16.v
	vsetvli       t0, zero, e32, m1, ta, ma
	NOP_8
	vle16.v      v8, (a0)
	vle16.v      v12, (a0)
	vle16.v      v16, (a0)
	vle16.v      v20, (a0)
	vle16.v      v24, (a0)
	vle16.v      v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	# ---- e32, m4 vle8.v
	vsetvli       t0, zero, e32, m4, ta, ma
	NOP_8
	vle8.v      v8, (a0)
	vle8.v      v12, (a0)
	vle8.v      v16, (a0)
	vle8.v      v20, (a0)
	vle8.v      v24, (a0)
	vle8.v      v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vse8.v
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vse8.v      v8, (a1)
	vse8.v      v12, (a1)
	vse8.v      v16, (a1)
	vse8.v      v20, (a1)
	vse8.v      v24, (a1)
	vse8.v      v28, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vse8.v
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vse8.v      v8, (a1)
	vse8.v      v12, (a1)
	vse8.v      v16, (a1)
	vse8.v      v20, (a1)
	vse8.v      v24, (a1)
	vse8.v      v28, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- e32, m1 vse8.v
	vsetvli       t0, zero, e32, m1, ta, ma
	NOP_8
	vse8.v      v8, (a1)
	vse8.v      v12, (a1)
	vse8.v      v16, (a1)
	vse8.v      v20, (a1)
	vse8.v      v24, (a1)
	vse8.v      v28, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- e32, m2 vse8.v
	vsetvli       t0, zero, e32, m2, ta, ma
	NOP_8
	vse8.v      v8, (a1)
	vse8.v      v12, (a1)
	vse8.v      v16, (a1)
	vse8.v      v20, (a1)
	vse8.v      v24, (a1)
	vse8.v      v28, (a1)
	NOP_16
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
	MEM_WORDS_256
	.section      .note.GNU-stack,"",@progbits
