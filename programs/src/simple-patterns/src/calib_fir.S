#include "asm.h"
	# edn FIR inner loop + reduction tail, with variants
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
	li            a1, 0
	li            s5, 32
	la            s6, data
	li            a2, 0
	MATCH_START
	NOP_16
	# ---- fir exact
	vsetivli      zero, 1, e8, m1, ta, ma
	vmv2r.v       v8, v16
	la            a3, data
	addi          s10, a3, 256
	NOP_8
fir_exact:
	add           a4, a3, a1
	vl1re16.v     v10, (a4)
	addi          a4, a3, 412
	vl1re16.v     v11, (a4)
	add           a3, a3, s5
	vsetvli       a4, zero, e16, m1, ta, ma
	vwmacc.vv     v8, v11, v10
	bne           a3, s10, fir_exact
	NOP_16
	NOP_16
	NOP_16

	# ---- fir no vsetvli
	vsetivli      zero, 1, e8, m1, ta, ma
	vmv2r.v       v8, v16
	la            a3, data
	addi          s10, a3, 256
	NOP_8
fir_no_vsetvli:
	add           a4, a3, a1
	vl1re16.v     v10, (a4)
	addi          a4, a3, 412
	vl1re16.v     v11, (a4)
	add           a3, a3, s5
	vwmacc.vv     v8, v11, v10
	bne           a3, s10, fir_no_vsetvli
	NOP_16
	NOP_16
	NOP_16

	# ---- fir no raw
	vsetivli      zero, 1, e8, m1, ta, ma
	vmv2r.v       v8, v16
	la            a3, data
	addi          s10, a3, 256
	NOP_8
fir_no_raw:
	add           a4, a3, a1
	vl1re16.v     v10, (a4)
	addi          a4, a3, 412
	vl1re16.v     v11, (a4)
	add           a3, a3, s5
	vsetvli       a4, zero, e16, m1, ta, ma
	vwmacc.vv     v8, v13, v12
	bne           a3, s10, fir_no_raw
	NOP_16
	NOP_16
	NOP_16

	# ---- fir loads only
	vsetivli      zero, 1, e8, m1, ta, ma
	vmv2r.v       v8, v16
	la            a3, data
	addi          s10, a3, 256
	NOP_8
fir_loads_only:
	add           a4, a3, a1
	vl1re16.v     v10, (a4)
	addi          a4, a3, 412
	vl1re16.v     v11, (a4)
	add           a3, a3, s5
	vsetvli       a4, zero, e16, m1, ta, ma
	bne           a3, s10, fir_loads_only
	NOP_16
	NOP_16
	NOP_16

	# ---- fir one load
	vsetivli      zero, 1, e8, m1, ta, ma
	vmv2r.v       v8, v16
	la            a3, data
	addi          s10, a3, 256
	NOP_8
fir_one_load:
	add           a4, a3, a1
	vl1re16.v     v10, (a4)
	add           a3, a3, s5
	vsetvli       a4, zero, e16, m1, ta, ma
	vwmacc.vv     v8, v11, v10
	bne           a3, s10, fir_one_load
	NOP_16
	NOP_16
	NOP_16

	# ---- tail after vwmacc
	vsetvli       a4, zero, e16, m1, ta, ma
	vwmacc.vv     v8, v11, v10
	vsetvli       zero, zero, e32, m2, ta, ma
	vredsum.vs    v8, v8, v18
	vmv.x.s       a3, v8
	slli          a2, a2, 0x1
	add           a2, s6, a2
	NOP_16
	NOP_16
	NOP_16

	# ---- vmv.x.s alone
	vsetvli       zero, zero, e32, m2, ta, ma
	NOP_16
	vmv.x.s       a3, v8
	slli          a2, a2, 0x1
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
