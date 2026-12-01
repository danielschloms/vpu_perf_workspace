#include "asm.h"
	# Dependent chain length calibration (bursts of 6 back-to-back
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
	la            a0, data
	addi          a1, a0, 256
	MATCH_START
	NOP_16
	# ---- e16, m1|vadd raw|1
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd raw|2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd raw|4
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd raw|8
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd raw|16
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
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
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vmul raw|1
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vmul raw|2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vmul raw|4
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vmul raw|8
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vmul raw|16
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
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
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd waw|1
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd waw|2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd waw|4
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd waw|8
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd waw|16
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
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
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd indep|1
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd indep|2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd indep|4
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v9, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd indep|8
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v9, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v11, v2, v4
	vadd.vv v12, v2, v4
	vadd.vv v13, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vadd indep|16
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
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
	vadd.vv v12, v2, v4
	vadd.vv v13, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v9, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vwmacc.vx|1
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vwmacc.vx|2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vwmacc.vx|4
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vwmacc.vx|8
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vwmacc.vx|16
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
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
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vle raw->vadd|1
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vle raw->vadd|2
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vle raw->vadd|4
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vle raw->vadd|8
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1|vle raw->vadd|16
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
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
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd raw|1
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd raw|2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd raw|4
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd raw|8
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd raw|16
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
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
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vmul raw|1
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vmul raw|2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vmul raw|4
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vmul raw|8
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vmul raw|16
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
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
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vmul.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd waw|1
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd waw|2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd waw|4
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd waw|8
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd waw|16
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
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
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd indep|1
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd indep|2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd indep|4
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v12, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd indep|8
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v12, v2, v4
	vadd.vv v14, v2, v4
	vadd.vv v16, v2, v4
	vadd.vv v18, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vadd indep|16
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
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
	vadd.vv v16, v2, v4
	vadd.vv v18, v2, v4
	vadd.vv v8, v2, v4
	vadd.vv v10, v2, v4
	vadd.vv v12, v2, v4
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vwmacc.vx|1
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vwmacc.vx|2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vwmacc.vx|4
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vwmacc.vx|8
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vwmacc.vx|16
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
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
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vwmacc.vx v8, a4, v2
	vse32.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vle raw->vadd|1
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vle raw->vadd|2
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vle raw->vadd|4
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vle raw->vadd|8
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2|vle raw->vadd|16
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_16
	vle16.v v8, (a0)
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
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vadd.vv v8, v8, v4
	vse16.v v8, (a1)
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
	MEM_WORDS_256
	.section      .note.GNU-stack,"",@progbits
