@******************************************************************************
@
@ skernel.S - secure monitor routines
@
@******************************************************************************
@
@ Copyright (C) 2013 Texas Instruments Incorporated - http://www.ti.com/
@
@
@  Redistribution and use in source and binary forms, with or without
@  modification, are permitted provided that the following conditions
@  are met:
@
@    Redistributions of source code must retain the above copyright
@    notice, this list of conditions and the following disclaimer.
@
@    Redistributions in binary form must reproduce the above copyright
@    notice, this list of conditions and the following disclaimer in the
@    documentation and/or other materials provided with the
@    distribution.
@
@    Neither the name of Texas Instruments Incorporated nor the names of
@    its contributors may be used to endorse or promote products derived
@    from this software without specific prior written permission.
@
@  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
@  "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
@  LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
@  A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
@  OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
@  SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
@  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
@  DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
@  THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
@  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
@  OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
@
@******************************************************************************
#include "../config.h"

#define MON_STACK_SIZE_PER_CORE	2048
#define MON_STACK_SIZE (MON_STACK_SIZE_PER_CORE * 4)

	.align	5
	.global	skern_init
	.global	skern_command

@
@ this is a non secure entry from bootloader. r0-r3 are not used
@
	.global	_start
_start:
	.global	_skern_init
_skern_init:
	stmfd	r13!, {lr}
	bl	install_mon_stack_vec
	bl	skern_init
	ldmfd	r13!, {lr}
	mov	pc, lr

@secure code starts here
.set monitor_stack_size,  MON_STACK_SIZE_PER_CORE
.set monitor_stack_start, __stack - MON_STACK_SIZE
.set monitor_stack0_addr, monitor_stack_start + monitor_stack_size
.set monitor_stack1_addr, monitor_stack0_addr + monitor_stack_size
.set monitor_stack2_addr, monitor_stack1_addr + monitor_stack_size
.set monitor_stack3_addr, monitor_stack2_addr + monitor_stack_size
.set max_chip_id, 3

monitor_stack0_top:	.word	monitor_stack0_addr
monitor_stack1_top:	.word	monitor_stack1_addr
monitor_stack2_top:	.word	monitor_stack2_addr
monitor_stack3_top:	.word	monitor_stack3_addr

@RBL monitor stack base may change. TBD
.set rbl_mon_stack_start,  RBL_MON_STACK_START
.set rbl_mon_stack_size,   RBL_MON_STACK_SIZE
.set rbl_mon_stack_0_addr, rbl_mon_stack_start + rbl_mon_stack_size
.set rbl_mon_stack_1_addr, rbl_mon_stack_0_addr + rbl_mon_stack_size
.set rbl_mon_stack_2_addr, rbl_mon_stack_1_addr + rbl_mon_stack_size
.set rbl_mon_stack_3_addr, rbl_mon_stack_2_addr + rbl_mon_stack_size

rbl_stack0_top:		.word  rbl_mon_stack_0_addr
rbl_stack1_top:		.word  rbl_mon_stack_1_addr
rbl_stack2_top:		.word  rbl_mon_stack_2_addr
rbl_stack3_top:		.word  rbl_mon_stack_3_addr

@
@ install monitor vector using RBL call-in
@
install_mon_stack_vec:
	stmfd	r13!, {r0-r3, lr}
	bl	install_monitor_vector
	bl	chip_get_arm_num
	adr	r2, monitor_stack0_top
	lsl	r0, #2
	ldr	r3, [r2, r0]
	adr	r2, rbl_stack0_top
	ldr	r1, [r2, r0]
	mov	r0, sp		@save current SP to r0
	mov	sp, r3

	@
	@ Copy RBL stack to ours
	@
loop1:	ldr	r2, [r1], #-4
	push	{r2}
	cmp	r0, r1
	ble	loop1
	mrc    p15, 1, r0, c9, c0, 2    @ L2CTLR (w in ns 0)
	orr    r0, r0, #(0x2 << 10)     @ DRS      (2 S) <A1>Vslices: #2
	orr    r0, r0, #(0x1 << 6)      @ TRL      (2 c) <A1>V Tag ram latency :   2 cycles
	orr    r0, r0, #(0x3 << 0)      @ DRL      (4 c) <A1>V Data Ram latency : 4cycles
	mcr    p15, 1, r0, c9, c0, 2
	isb
	dsb
	ldmfd	r13!, {r0-r3, lr}
	mov	pc, lr

	.global monitor_vectors
			.align 5
monitor_vectors:
	b	mon_start
	b	mon_invalid_1
	b	mon_smi
	b	mon_pabort
	b	mon_dabort
	b	mon_invalid_2
	b	mon_irq
	b	mon_fiq

mon_start:
	movs	pc, lr

mon_invalid_1:
	movs	pc, lr

mon_smi:
	@ save context
	stmfd	r13!, {r0-r12, lr}
	mrs	r1, spsr
	stmfd	r13!, {r1}

	mov	r0, r0		@ arg 0 = command
	mov	r1, r13		@ arg 1 = regs
	bl	skern_command

	@ restore context
	add	r13, r13, #8	@ skip saved SPSR and R0
	ldmfd	r13!, {r1-r12, lr}

	@ cleanup and return, TODO: flush caches here
	@isb
	subs	pc, lr, #0	@ Exception return, state change

mon_pabort:
	movs	pc, lr

mon_dabort:
	movs	pc, lr

mon_invalid_2:
	movs	pc, lr

mon_irq:
	movs	pc, lr

mon_fiq:
	movs	pc, lr

	.global install_monitor_vector
install_monitor_vector:
	stmfd	r13!, {r1}
	ldr	r1, =monitor_vectors
	mcr	p15, #0, r1, c12, c0, #1
	ldmfd	r13!, {r1}
	mov	pc, lr

@
@ Get CPU number from MPIDR register
@
	.globl	chip_get_arm_num
chip_get_arm_num:
	mrc	p15, #0, r0, c0, c0, #5
	and	r0,  r0, #3
	bx	lr

	.align 5
__monitor_end__:
