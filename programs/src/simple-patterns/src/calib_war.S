#include "asm.h"
	# WAR calibration: a load overwrites a register that an older V2
	# instruction, still queued behind other V2 work, has to read.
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
	vsetvli       t0, zero, e32, m2, ta, ma
	MATCH_START
	NOP_16
	# ---- 0 V2 ops before, then reader of v10, load to v10 (WAR v10)
	vadd.vv       v16, v10, v4
	vle32.v       v10, (a0)
	vle32.v       v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- 0 V2 ops before, then reader of v10, load to v20 (no hazard)
	vadd.vv       v16, v10, v4
	vle32.v       v20, (a0)
	vle32.v       v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- 1 V2 ops before, then reader of v10, load to v10 (WAR v10)
	vadd.vv       v24, v2, v4
	vadd.vv       v16, v10, v4
	vle32.v       v10, (a0)
	vle32.v       v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- 1 V2 ops before, then reader of v10, load to v20 (no hazard)
	vadd.vv       v24, v2, v4
	vadd.vv       v16, v10, v4
	vle32.v       v20, (a0)
	vle32.v       v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- 3 V2 ops before, then reader of v10, load to v10 (WAR v10)
	vadd.vv       v24, v2, v4
	vadd.vv       v26, v2, v4
	vadd.vv       v28, v2, v4
	vadd.vv       v16, v10, v4
	vle32.v       v10, (a0)
	vle32.v       v28, (a0)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- 3 V2 ops before, then reader of v10, load to v20 (no hazard)
	vadd.vv       v24, v2, v4
	vadd.vv       v26, v2, v4
	vadd.vv       v28, v2, v4
	vadd.vv       v16, v10, v4
	vle32.v       v20, (a0)
	vle32.v       v28, (a0)
	NOP_16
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
	.section      .note.GNU-stack,"",@progbits
