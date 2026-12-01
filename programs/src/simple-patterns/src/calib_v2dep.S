#include "asm.h"
	# V2 dependency calibration (bursts of 6 back-to-back
	# instructions per variant, pipeline drained in between).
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
	li            a4, 3
	MATCH_START
	NOP_16
	# ---- e16, m1 vadd indep
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vadd.vv v8, v2, v4
	vadd.vv v9, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v11, v2, v4
	vadd.vv v12, v2, v4
	vadd.vv v13, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v9, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v11, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vadd waw
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vadd raw vs2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmul indep
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmul.vv v8, v2, v4
	vmul.vv v9, v2, v4
	vmul.vv v10, v2, v4
	vmul.vv v11, v2, v4
	vmul.vv v12, v2, v4
	vmul.vv v13, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v9, v2, v4
	vmul.vv v10, v2, v4
	vmul.vv v11, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmul waw
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmul raw vs2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmacc chain
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmacc dist2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmacc.vv v8, v2, v4
	vmacc.vv v9, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v9, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v9, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v9, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v9, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmul indep
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmul.vv v8, v2, v4
	vwmul.vv v10, v2, v4
	vwmul.vv v12, v2, v4
	vwmul.vv v14, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v10, v2, v4
	vwmul.vv v12, v2, v4
	vwmul.vv v14, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v10, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmul waw
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmacc.vv chain
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmacc.vx chain
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmacc.vx dist2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmacc.vx v8, a4, v2
	vwmacc.vx v10, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v10, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v10, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v10, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v10, a4, v2
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwadd indep
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwadd.vv v8, v2, v4
	vwadd.vv v10, v2, v4
	vwadd.vv v12, v2, v4
	vwadd.vv v14, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v10, v2, v4
	vwadd.vv v12, v2, v4
	vwadd.vv v14, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v10, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwadd waw
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vadd indep
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vadd.vv v8, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v12, v2, v4
	vadd.vv v14, v2, v4
	vadd.vv v16, v2, v4
	vadd.vv v18, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v12, v2, v4
	vadd.vv v14, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vadd waw
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vadd raw vs2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmul indep
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmul.vv v8, v2, v4
	vmul.vv v10, v2, v4
	vmul.vv v12, v2, v4
	vmul.vv v14, v2, v4
	vmul.vv v16, v2, v4
	vmul.vv v18, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v10, v2, v4
	vmul.vv v12, v2, v4
	vmul.vv v14, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmul waw
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	vmul.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmul raw vs2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmacc chain
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmacc dist2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmacc.vv v8, v2, v4
	vmacc.vv v10, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v10, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v10, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v10, v2, v4
	vmacc.vv v8, v2, v4
	vmacc.vv v10, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmul indep
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmul.vv v8, v2, v4
	vwmul.vv v12, v2, v4
	vwmul.vv v16, v2, v4
	vwmul.vv v20, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v12, v2, v4
	vwmul.vv v16, v2, v4
	vwmul.vv v20, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v12, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmul waw
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	vwmul.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmacc.vv chain
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	vwmacc.vv v8, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmacc.vx chain
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmacc.vx dist2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmacc.vx v8, a4, v2
	vwmacc.vx v12, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v12, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v12, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v12, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v12, a4, v2
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwadd indep
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwadd.vv v8, v2, v4
	vwadd.vv v12, v2, v4
	vwadd.vv v16, v2, v4
	vwadd.vv v20, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v12, v2, v4
	vwadd.vv v16, v2, v4
	vwadd.vv v20, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v12, v2, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwadd waw
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
	vwadd.vv v8, v2, v4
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
	.section      .note.GNU-stack,"",@progbits
