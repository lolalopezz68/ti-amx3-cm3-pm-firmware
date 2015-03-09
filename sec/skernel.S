@******************************************************************************
@
@ skernel.S - secure monitor routines
@
@******************************************************************************
@
@ Copyright (C) 2013-2014 Texas Instruments Incorporated - http://www.ti.com/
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

#define MON_STACK_SIZE_PER_CORE	RBL_MON_STACK_SIZE
#define MON_STACK_SIZE (MON_STACK_SIZE_PER_CORE * 4)

	.align	5
	.global	skern_init
	.global	skern_command
	.global disable_cache
	.global flush_cache

@
@ this is a non secure entry from bootloader. r0-r3 are not used
@
	.global	_start
_start:
	.global	_skern_init
_skern_init:
	push	{lr}
	push	{r0-r3}
@
@ install monitor vector using RBL call-in
@
	ldr	r1, =monitor_vectors
	mcr	p15, #0, r1, c12, c0, #1
	mrc	p15, #0, r0, c0, c0, #5
	and	r0,  r0, #3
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

	bl	flush_cache
	bl	disable_cache
	bl	disable_mmu
	bl	set_smp_bit
#ifdef ARM_ERRATA_798870
	bl      set_errata_798870
#endif
	pop	{r0-r3}
	bl	skern_init
	ldmfd	r13!, {lr}
	mov	pc, lr

@******************************************************************************
	.global	_skern_123_init
_skern_123_init:
@
@ we came here after RBL fast boot
@ we don't need to save SP and other registers
@ we just install monitor vectors and stack for us
@
@loop:	b	loop
	mrs	r8, cpsr
	bic	r8, r8, #0x1f
	orr	r8, r8, #0x16
	msr	cpsr_c, r8

	ldr	r1, =monitor_vectors
	mcr	p15, #0, r1, c12, c0, #1
	mrc	p15, #0, r0, c0, c0, #5
	and	r0,  r0, #3
	adr	r2, monitor_stack0_top
	lsl	r0, #2
	ldr	sp, [r2, r0]

	bl	flush_cache
	bl	disable_cache
	bl	disable_mmu

	bl	set_smp_bit
#ifdef ARM_ERRATA_798870
	bl      set_errata_798870
#endif
	bl	skern_123_init
@	
@ we go directly to non secure world from monitor
@
	mrc	p15, 0, r8, c1, c1, 0
	orr	r8, r8, #0x1	@ set nonsecure bit
	mcr	p15, 0, r8, c1, c1, 0
@
	mov	r8, #0
	mcr	p15, 0, r8, c8, c7, 0	@ invalidate TLBs
	mcr	p15, 0, r8, c7, c5, 0	@ invalidate icache
	mcr	p15, 0, r8, c7, c5, 6	@ invalidate BP array
	dsb
	isb
@
@ we go to non-secure SVR mode
@
	mov	r8, #0x1d0
	orr	r8, r8, #0x3
	msr	spsr, r8
	subs	pc, r0, #0

@******************************************************************************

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
#ifdef ARM_ERRATA_799270
/* use GIC register as dummy register */
#define GIC_XXX 0x02561080
errata_dummy_reg:	.word  GIC_XXX
#endif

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

set_errata_798870:
	stmfd	r13!, {r4}
	mrc    p15, 1, r4, c15, c0, 0
	orr    r4, r4, #(1 << 7)
	mcr    p15, 1, r4, c15, c0, 0
	isb
	dsb
	ldmfd	r13!, {r4}
	mov    pc, lr

	@ set smp bit
set_smp_bit:
	stmfd	r13!, {r4-r6}
	mrc    p15, 0, r4, c1, c0, 1
	orr    r4, r4, #(1 << 6)
#ifdef ARM_ERRATA_799270
	adr    r5, errata_dummy_reg
	ldr    r6, [r5]
	and    r6,r6,#0
	orr    r4,r4,r6
#endif
#ifdef ARM_ERRATA_763126
	orr    r4, r4, #(1 << 31)
#endif
	mcr    p15, 0, r4, c1, c0, 1
	isb
	dsb
	ldmfd	r13!, {r4-r6}
	mov    pc, lr

	@ Clean and invalidate all caches, destroying registers
	@ (except r6, r8, r12)
flush_cache_wipe:
	mrc 	p15, #1, r0, c0, c0, #1 	@ Read CLIDR into R0
	ands 	r3, r0, #0x07000000
	mov	r3, r3, lsr #23			@ Cache level value (naturally aligned)
	beq	finished
	mov	r10, #0
loop2:
	add	r2, r10, r10, lsr #1		@ Work out 3 x cachelevel
	mov	r1, r0, lsr r2			@ bottom 3 bits are the Cache type for
						@ this level
	and	r1, r1, #7 			@ get those 3 bits alone
	cmp	r1, #2
	blt	skip
	mcr	p15, #2, r10, c0, c0, #0 	@ write CSSELR from R10
	isb					@ ISB to sync the change to the CCSIDR
	mrc	p15, #1, r1, c0, c0, #0 	@ read current CCSIDR to R1
	and	r2, r1, #7 			@ extract the line length field
	add	r2, r2, #4			@ add 4 for the line length offset (log2
						@ 16 bytes)
	movw	r4, 0x3ff
	ands	r4, r4, r1, lsr #3 		@ R4 is the max number on the way size
						@ (right aligned)
	clz	r5, r4 				@ R5 is the bit position of the way size
						@ increment
	mov	r9, r4

loop3:
	movw	r7, 0x7fff
	ands	r7, r7, r1, lsr #13 		@ R7 is the max number of the index size
						@ (right aligned)
loop4:
	orr	r11, r10, r9, lsl r5 		@ factor in the way number and cache
						@ number into R11
	orr	r11, r11, r7, lsl r2		@ factor in the index number
	mcr	p15, #0, r11, c7, c14, #2	@ DCCISW, clean by set/way
	subs	r7, r7, #1 			@ decrement the index
	bge	loop4

	subs	r9, r9, #1 			@ decrement the way number
	bge	loop3

skip:
	add	r10, r10, #2			@ increment the cache number
	cmp	r3, r10
	bgt	loop2
	dsb

finished:
	bx	lr

clean_cache_by_addr:
	@ Find the cache line size in bytes
	mrc	p15, #0, r2, c0, c0, #1 	@ Read CTR into r2
	mov	r2,  r2, lsr #16		@ Bits 16-19 is log2 of the cache
						@ line size in words
	and	r2,  r2, #0xf
	mov	r3,  #1				@ Get the cache line size in words
	lsl	r3,  r3, r2
	lsl	r3,  r3, #2			@ And finally the cache line size
						@ in bytes
	rsb	r2,  r3, #0			@ invert the mask
	add	r1,  r0, r1			@ r1 holds the end address
	mcr	p15, #0, r0, c7, c14, #1	@ DCCIMVAC Clear the line holding
						@ the first address
	and	r0, r0, r2			@ Get the address cache line aligned
	add	r0, r0, r3			@ Move to the next cache line

loop5:

	cmp	r0, r1
	bge	loop6
	mcr	p15, #0, r0, c7, c14, #1	@ DCCIMVAC
	add	r0,  r0, r3
	b	loop5

loop6:
	dsb
	bx	lr

flush_cache:
	stmfd	r13!, {r4-r12, lr}
	bl	flush_cache_wipe
	mov	r0, r13
	ldmfd   r13!, {r4-r12, lr}
	mov	r1, #40
	b	clean_cache_by_addr

disable_mmu:
	stmfd	r13!, {r4, lr}
	mrc	p15, #0, r4, c1, c0, #0
	bic     r4,  r4,  #1
	mcr	p15, #0, r4, c1, c0, #0
	dsb
	ldmfd   r13!, {r4, lr}
	bx	lr

enable_mmu:
	stmfd	r13!, {r4, lr}
	mrc	p15, #0, r4, c1, c0, #0
	orr	r4,  r4,  #1
	mcr	p15, #0, r4, c1, c0, #0
	dsb
	ldmfd   r13!, {r4, lr}
	bx	lr

disable_cache:
	stmfd	r13!, {r4, lr}
	mrc	p15, #0, r4, c1, c0, #0
	bic     r4,  r4, #(1 << 12)			@ Instruction cache disabled
	bic	r4,  r4, #(1 <<  2)			@ Data and unified cache disabled
	mcr	p15, #0, r4, c1, c0, #0
	isb
	dsb
	ldmfd   r13!, {r4, lr}
	bx lr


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
