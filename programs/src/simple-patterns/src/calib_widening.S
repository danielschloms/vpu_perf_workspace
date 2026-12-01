#include "asm.h"
	# Widening multiply/ALU throughput calibration (bursts of 6 back-to-back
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
	# ---- e16, m1 vwmacc.vx
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v10, a4, v4
	vwmacc.vx    v12, a4, v4
	vwmacc.vx    v14, a4, v4
	vwmacc.vx    v16, a4, v4
	vwmacc.vx    v18, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v10, a4, v4
	vwmacc.vx    v12, a4, v4
	vwmacc.vx    v14, a4, v4
	vwmacc.vx    v16, a4, v4
	vwmacc.vx    v18, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmacc.vv
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmacc.vv    v8, v4, v6
	vwmacc.vv    v10, v4, v6
	vwmacc.vv    v12, v4, v6
	vwmacc.vv    v14, v4, v6
	vwmacc.vv    v16, v4, v6
	vwmacc.vv    v18, v4, v6
	vwmacc.vv    v8, v4, v6
	vwmacc.vv    v10, v4, v6
	vwmacc.vv    v12, v4, v6
	vwmacc.vv    v14, v4, v6
	vwmacc.vv    v16, v4, v6
	vwmacc.vv    v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmul.vx
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmul.vx     v8, v4, a4
	vwmul.vx     v10, v4, a4
	vwmul.vx     v12, v4, a4
	vwmul.vx     v14, v4, a4
	vwmul.vx     v16, v4, a4
	vwmul.vx     v18, v4, a4
	vwmul.vx     v8, v4, a4
	vwmul.vx     v10, v4, a4
	vwmul.vx     v12, v4, a4
	vwmul.vx     v14, v4, a4
	vwmul.vx     v16, v4, a4
	vwmul.vx     v18, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmul.vv
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmul.vv     v8, v4, v6
	vwmul.vv     v10, v4, v6
	vwmul.vv     v12, v4, v6
	vwmul.vv     v14, v4, v6
	vwmul.vv     v16, v4, v6
	vwmul.vv     v18, v4, v6
	vwmul.vv     v8, v4, v6
	vwmul.vv     v10, v4, v6
	vwmul.vv     v12, v4, v6
	vwmul.vv     v14, v4, v6
	vwmul.vv     v16, v4, v6
	vwmul.vv     v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwadd.vx
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwadd.vx     v8, v4, a4
	vwadd.vx     v10, v4, a4
	vwadd.vx     v12, v4, a4
	vwadd.vx     v14, v4, a4
	vwadd.vx     v16, v4, a4
	vwadd.vx     v18, v4, a4
	vwadd.vx     v8, v4, a4
	vwadd.vx     v10, v4, a4
	vwadd.vx     v12, v4, a4
	vwadd.vx     v14, v4, a4
	vwadd.vx     v16, v4, a4
	vwadd.vx     v18, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwadd.vv
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwadd.vv     v8, v4, v6
	vwadd.vv     v10, v4, v6
	vwadd.vv     v12, v4, v6
	vwadd.vv     v14, v4, v6
	vwadd.vv     v16, v4, v6
	vwadd.vv     v18, v4, v6
	vwadd.vv     v8, v4, v6
	vwadd.vv     v10, v4, v6
	vwadd.vv     v12, v4, v6
	vwadd.vv     v14, v4, v6
	vwadd.vv     v16, v4, v6
	vwadd.vv     v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmacc.vx
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmacc.vx     v8, a4, v4
	vmacc.vx     v9, a4, v4
	vmacc.vx     v10, a4, v4
	vmacc.vx     v11, a4, v4
	vmacc.vx     v12, a4, v4
	vmacc.vx     v13, a4, v4
	vmacc.vx     v8, a4, v4
	vmacc.vx     v9, a4, v4
	vmacc.vx     v10, a4, v4
	vmacc.vx     v11, a4, v4
	vmacc.vx     v12, a4, v4
	vmacc.vx     v13, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmacc.vv
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmacc.vv     v8, v4, v6
	vmacc.vv     v9, v4, v6
	vmacc.vv     v10, v4, v6
	vmacc.vv     v11, v4, v6
	vmacc.vv     v12, v4, v6
	vmacc.vv     v13, v4, v6
	vmacc.vv     v8, v4, v6
	vmacc.vv     v9, v4, v6
	vmacc.vv     v10, v4, v6
	vmacc.vv     v11, v4, v6
	vmacc.vv     v12, v4, v6
	vmacc.vv     v13, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vmul.vx
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vmul.vx      v8, v4, a4
	vmul.vx      v9, v4, a4
	vmul.vx      v10, v4, a4
	vmul.vx      v11, v4, a4
	vmul.vx      v12, v4, a4
	vmul.vx      v13, v4, a4
	vmul.vx      v8, v4, a4
	vmul.vx      v9, v4, a4
	vmul.vx      v10, v4, a4
	vmul.vx      v11, v4, a4
	vmul.vx      v12, v4, a4
	vmul.vx      v13, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vadd.vv
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vadd.vv      v8, v4, v6
	vadd.vv      v9, v4, v6
	vadd.vv      v10, v4, v6
	vadd.vv      v11, v4, v6
	vadd.vv      v12, v4, v6
	vadd.vv      v13, v4, v6
	vadd.vv      v8, v4, v6
	vadd.vv      v9, v4, v6
	vadd.vv      v10, v4, v6
	vadd.vv      v11, v4, v6
	vadd.vv      v12, v4, v6
	vadd.vv      v13, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m1 vwmacc.vx chain
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_8
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vwmacc.vx
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v10, a4, v4
	vwmacc.vx    v12, a4, v4
	vwmacc.vx    v14, a4, v4
	vwmacc.vx    v16, a4, v4
	vwmacc.vx    v18, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v10, a4, v4
	vwmacc.vx    v12, a4, v4
	vwmacc.vx    v14, a4, v4
	vwmacc.vx    v16, a4, v4
	vwmacc.vx    v18, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vwmacc.vv
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vwmacc.vv    v8, v4, v6
	vwmacc.vv    v10, v4, v6
	vwmacc.vv    v12, v4, v6
	vwmacc.vv    v14, v4, v6
	vwmacc.vv    v16, v4, v6
	vwmacc.vv    v18, v4, v6
	vwmacc.vv    v8, v4, v6
	vwmacc.vv    v10, v4, v6
	vwmacc.vv    v12, v4, v6
	vwmacc.vv    v14, v4, v6
	vwmacc.vv    v16, v4, v6
	vwmacc.vv    v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vwmul.vx
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vwmul.vx     v8, v4, a4
	vwmul.vx     v10, v4, a4
	vwmul.vx     v12, v4, a4
	vwmul.vx     v14, v4, a4
	vwmul.vx     v16, v4, a4
	vwmul.vx     v18, v4, a4
	vwmul.vx     v8, v4, a4
	vwmul.vx     v10, v4, a4
	vwmul.vx     v12, v4, a4
	vwmul.vx     v14, v4, a4
	vwmul.vx     v16, v4, a4
	vwmul.vx     v18, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vwmul.vv
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vwmul.vv     v8, v4, v6
	vwmul.vv     v10, v4, v6
	vwmul.vv     v12, v4, v6
	vwmul.vv     v14, v4, v6
	vwmul.vv     v16, v4, v6
	vwmul.vv     v18, v4, v6
	vwmul.vv     v8, v4, v6
	vwmul.vv     v10, v4, v6
	vwmul.vv     v12, v4, v6
	vwmul.vv     v14, v4, v6
	vwmul.vv     v16, v4, v6
	vwmul.vv     v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vwadd.vx
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vwadd.vx     v8, v4, a4
	vwadd.vx     v10, v4, a4
	vwadd.vx     v12, v4, a4
	vwadd.vx     v14, v4, a4
	vwadd.vx     v16, v4, a4
	vwadd.vx     v18, v4, a4
	vwadd.vx     v8, v4, a4
	vwadd.vx     v10, v4, a4
	vwadd.vx     v12, v4, a4
	vwadd.vx     v14, v4, a4
	vwadd.vx     v16, v4, a4
	vwadd.vx     v18, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vwadd.vv
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vwadd.vv     v8, v4, v6
	vwadd.vv     v10, v4, v6
	vwadd.vv     v12, v4, v6
	vwadd.vv     v14, v4, v6
	vwadd.vv     v16, v4, v6
	vwadd.vv     v18, v4, v6
	vwadd.vv     v8, v4, v6
	vwadd.vv     v10, v4, v6
	vwadd.vv     v12, v4, v6
	vwadd.vv     v14, v4, v6
	vwadd.vv     v16, v4, v6
	vwadd.vv     v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vmacc.vx
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vmacc.vx     v8, a4, v4
	vmacc.vx     v9, a4, v4
	vmacc.vx     v10, a4, v4
	vmacc.vx     v11, a4, v4
	vmacc.vx     v12, a4, v4
	vmacc.vx     v13, a4, v4
	vmacc.vx     v8, a4, v4
	vmacc.vx     v9, a4, v4
	vmacc.vx     v10, a4, v4
	vmacc.vx     v11, a4, v4
	vmacc.vx     v12, a4, v4
	vmacc.vx     v13, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vmacc.vv
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vmacc.vv     v8, v4, v6
	vmacc.vv     v9, v4, v6
	vmacc.vv     v10, v4, v6
	vmacc.vv     v11, v4, v6
	vmacc.vv     v12, v4, v6
	vmacc.vv     v13, v4, v6
	vmacc.vv     v8, v4, v6
	vmacc.vv     v9, v4, v6
	vmacc.vv     v10, v4, v6
	vmacc.vv     v11, v4, v6
	vmacc.vv     v12, v4, v6
	vmacc.vv     v13, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vmul.vx
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vmul.vx      v8, v4, a4
	vmul.vx      v9, v4, a4
	vmul.vx      v10, v4, a4
	vmul.vx      v11, v4, a4
	vmul.vx      v12, v4, a4
	vmul.vx      v13, v4, a4
	vmul.vx      v8, v4, a4
	vmul.vx      v9, v4, a4
	vmul.vx      v10, v4, a4
	vmul.vx      v11, v4, a4
	vmul.vx      v12, v4, a4
	vmul.vx      v13, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vadd.vv
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vadd.vv      v8, v4, v6
	vadd.vv      v9, v4, v6
	vadd.vv      v10, v4, v6
	vadd.vv      v11, v4, v6
	vadd.vv      v12, v4, v6
	vadd.vv      v13, v4, v6
	vadd.vv      v8, v4, v6
	vadd.vv      v9, v4, v6
	vadd.vv      v10, v4, v6
	vadd.vv      v11, v4, v6
	vadd.vv      v12, v4, v6
	vadd.vv      v13, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e8, m1 vwmacc.vx chain
	vsetvli       t0, zero, e8, m1, ta, ma
	NOP_8
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmacc.vx
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v12, a4, v4
	vwmacc.vx    v16, a4, v4
	vwmacc.vx    v20, a4, v4
	vwmacc.vx    v24, a4, v4
	vwmacc.vx    v28, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v12, a4, v4
	vwmacc.vx    v16, a4, v4
	vwmacc.vx    v20, a4, v4
	vwmacc.vx    v24, a4, v4
	vwmacc.vx    v28, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmacc.vv
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmacc.vv    v8, v4, v6
	vwmacc.vv    v12, v4, v6
	vwmacc.vv    v16, v4, v6
	vwmacc.vv    v20, v4, v6
	vwmacc.vv    v24, v4, v6
	vwmacc.vv    v28, v4, v6
	vwmacc.vv    v8, v4, v6
	vwmacc.vv    v12, v4, v6
	vwmacc.vv    v16, v4, v6
	vwmacc.vv    v20, v4, v6
	vwmacc.vv    v24, v4, v6
	vwmacc.vv    v28, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmul.vx
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmul.vx     v8, v4, a4
	vwmul.vx     v12, v4, a4
	vwmul.vx     v16, v4, a4
	vwmul.vx     v20, v4, a4
	vwmul.vx     v24, v4, a4
	vwmul.vx     v28, v4, a4
	vwmul.vx     v8, v4, a4
	vwmul.vx     v12, v4, a4
	vwmul.vx     v16, v4, a4
	vwmul.vx     v20, v4, a4
	vwmul.vx     v24, v4, a4
	vwmul.vx     v28, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmul.vv
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmul.vv     v8, v4, v6
	vwmul.vv     v12, v4, v6
	vwmul.vv     v16, v4, v6
	vwmul.vv     v20, v4, v6
	vwmul.vv     v24, v4, v6
	vwmul.vv     v28, v4, v6
	vwmul.vv     v8, v4, v6
	vwmul.vv     v12, v4, v6
	vwmul.vv     v16, v4, v6
	vwmul.vv     v20, v4, v6
	vwmul.vv     v24, v4, v6
	vwmul.vv     v28, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwadd.vx
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwadd.vx     v8, v4, a4
	vwadd.vx     v12, v4, a4
	vwadd.vx     v16, v4, a4
	vwadd.vx     v20, v4, a4
	vwadd.vx     v24, v4, a4
	vwadd.vx     v28, v4, a4
	vwadd.vx     v8, v4, a4
	vwadd.vx     v12, v4, a4
	vwadd.vx     v16, v4, a4
	vwadd.vx     v20, v4, a4
	vwadd.vx     v24, v4, a4
	vwadd.vx     v28, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwadd.vv
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwadd.vv     v8, v4, v6
	vwadd.vv     v12, v4, v6
	vwadd.vv     v16, v4, v6
	vwadd.vv     v20, v4, v6
	vwadd.vv     v24, v4, v6
	vwadd.vv     v28, v4, v6
	vwadd.vv     v8, v4, v6
	vwadd.vv     v12, v4, v6
	vwadd.vv     v16, v4, v6
	vwadd.vv     v20, v4, v6
	vwadd.vv     v24, v4, v6
	vwadd.vv     v28, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmacc.vx
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmacc.vx     v8, a4, v4
	vmacc.vx     v10, a4, v4
	vmacc.vx     v12, a4, v4
	vmacc.vx     v14, a4, v4
	vmacc.vx     v16, a4, v4
	vmacc.vx     v18, a4, v4
	vmacc.vx     v8, a4, v4
	vmacc.vx     v10, a4, v4
	vmacc.vx     v12, a4, v4
	vmacc.vx     v14, a4, v4
	vmacc.vx     v16, a4, v4
	vmacc.vx     v18, a4, v4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmacc.vv
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmacc.vv     v8, v4, v6
	vmacc.vv     v10, v4, v6
	vmacc.vv     v12, v4, v6
	vmacc.vv     v14, v4, v6
	vmacc.vv     v16, v4, v6
	vmacc.vv     v18, v4, v6
	vmacc.vv     v8, v4, v6
	vmacc.vv     v10, v4, v6
	vmacc.vv     v12, v4, v6
	vmacc.vv     v14, v4, v6
	vmacc.vv     v16, v4, v6
	vmacc.vv     v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vmul.vx
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vmul.vx      v8, v4, a4
	vmul.vx      v10, v4, a4
	vmul.vx      v12, v4, a4
	vmul.vx      v14, v4, a4
	vmul.vx      v16, v4, a4
	vmul.vx      v18, v4, a4
	vmul.vx      v8, v4, a4
	vmul.vx      v10, v4, a4
	vmul.vx      v12, v4, a4
	vmul.vx      v14, v4, a4
	vmul.vx      v16, v4, a4
	vmul.vx      v18, v4, a4
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vadd.vv
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vadd.vv      v8, v4, v6
	vadd.vv      v10, v4, v6
	vadd.vv      v12, v4, v6
	vadd.vv      v14, v4, v6
	vadd.vv      v16, v4, v6
	vadd.vv      v18, v4, v6
	vadd.vv      v8, v4, v6
	vadd.vv      v10, v4, v6
	vadd.vv      v12, v4, v6
	vadd.vv      v14, v4, v6
	vadd.vv      v16, v4, v6
	vadd.vv      v18, v4, v6
	NOP_16
	NOP_16
	NOP_16
	# ---- e16, m2 vwmacc.vx chain
	vsetvli       t0, zero, e16, m2, ta, ma
	NOP_8
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
	vwmacc.vx    v8, a4, v4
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
