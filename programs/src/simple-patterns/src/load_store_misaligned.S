#include "asm.h"
	# Unit-stride loads/stores at word-aligned and misaligned base addresses.
	# The Vicuna2 VLSU splits every 32 bit request whose address is not word
	# aligned into two memory transactions (calibration of V_Load/V_Store).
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
	addi          a1, a0, 1
	addi          a2, a0, 2
	addi          a3, a0, 3
	addi          a4, a0, 512
	addi          a5, a4, 1
	addi          a6, a4, 2
	addi          a7, a4, 3
	MATCH_START
	# e32 m1 loads, offsets 0..3
	vsetvli       zero, zero, e32, m1, ta, ma
	NOP_4
	vle32.v       v0, (a0)
	NOP_16
	vle32.v       v1, (a1)
	NOP_16
	vle32.v       v2, (a2)
	NOP_16
	vle32.v       v3, (a3)
	NOP_16
	# back-to-back misaligned loads
	vle32.v       v4, (a1)
	vle32.v       v5, (a1)
	NOP_16
	# e8 m1 / e16 m2 / e8 m4 loads
	vsetvli       zero, zero, e8, m1, ta, ma
	NOP_4
	vle8.v        v6, (a0)
	NOP_16
	vle8.v        v7, (a3)
	NOP_16
	vsetvli       zero, zero, e16, m2, ta, ma
	NOP_4
	vle16.v       v8, (a0)
	NOP_16
	vle16.v       v10, (a2)
	NOP_16
	vsetvli       zero, zero, e8, m4, ta, ma
	NOP_4
	vle8.v        v12, (a0)
	NOP_16
	vle8.v        v16, (a1)
	NOP_16
	# stores
	vsetvli       zero, zero, e32, m1, ta, ma
	NOP_4
	vse32.v       v0, (a4)
	NOP_16
	vse32.v       v0, (a5)
	NOP_16
	vse32.v       v0, (a6)
	NOP_16
	vse32.v       v0, (a7)
	NOP_16
	vse32.v       v0, (a5)
	vse32.v       v0, (a5)
	NOP_16
	vsetvli       zero, zero, e8, m4, ta, ma
	NOP_4
	vse8.v        v12, (a4)
	NOP_16
	vse8.v        v12, (a7)
	NOP_16
	# dependent load -> store at a misaligned base
	vsetvli       zero, zero, e32, m2, ta, ma
	NOP_4
	vle32.v       v20, (a2)
	vse32.v       v20, (a6)
	NOP_4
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

	.size         main, .-data
.ident "GCC:
	14.2.0"
	.section      .note.GNU-stack,"",@progbits
