#include "asm.h"
	# Producer -> consumer latency calibration (bursts of 6 back-to-back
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
	# ---- vle -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vle -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vle -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vle -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vle16.v v8, (a0)
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vv -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vv -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vv -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vv -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v8, v2, v4
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vi -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vi v8, v2, 3
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vi -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vi v8, v2, 3
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vi -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vi v8, v2, 3
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vadd.vi -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vi v8, v2, 3
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmul.vv -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmul.vv -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v2, v4
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmul.vv -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v2, v4
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmul.vv -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v8, v2, v4
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.i -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.i v8, 5
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.i -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.i v8, 5
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.i -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.i v8, 5
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.i -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.i v8, 5
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.x -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.x v8, a4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.x -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.x v8, a4
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.x -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.x v8, a4
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.x -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.x v8, a4
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.v -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.v v8, v2
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.v -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.v v8, v2
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.v -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.v v8, v2
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vmv.v.v -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmv.v.v v8, v2
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vredsum -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vredsum.vs v8, v2, v4
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vredsum -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vredsum.vs v8, v2, v4
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vredsum -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vredsum.vs v8, v2, v4
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vredsum -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vredsum.vs v8, v2, v4
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vslideup -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vslideup.vi v8, v2, 1
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vslideup -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vslideup.vi v8, v2, 1
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vslideup -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vslideup.vi v8, v2, 1
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vslideup -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vslideup.vi v8, v2, 1
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vsext -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vsext.vf2 v8, v2
	vse16.v v8, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vsext -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vsext.vf2 v8, v2
	vadd.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vsext -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vsext.vf2 v8, v2
	vmul.vv v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- vsext -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vsext.vf2 v8, v2
	vredsum.vs v16, v8, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- none -> vse
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vse16.v v6, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- none -> vadd
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vadd.vv v16, v6, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- none -> vmul
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vmul.vv v16, v6, v4
	vse16.v v16, (a1)
	NOP_16
	NOP_16
	NOP_16
	# ---- none -> vredsum
	vsetvli       t0, zero, e16, m1, ta, ma
	NOP_16
	vredsum.vs v16, v6, v4
	vse16.v v16, (a1)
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
