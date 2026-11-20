// isa_riscv.inc : instruction layer of the riscv kits (riscv64 and riscv32, selected by ARCH_RISCV32). Flags: OS_LINUX / OS_FREEBSD / OS_OPENBSD.
// Syscalls: Linux a7 = number, error = -errno in a0. BSD: t0 = number, error flag in t0 with positive errno in a0 (converted to -errno here).
#ifdef ARCH_RISCV32
#define WORD 4
#else
#define WORD 8
#endif
#define A0 a0
#define A1 a1
#define A2 a2
#define A3 a3
#define A4 a4
#define A5 a5
#define T0 t0
#define T1 t1
#define T2 t2
#define T3 t3
#define S0 s1
#define S1 s2
#define S2 s3
#define VST s11
#define RA ra
#define SP sp
#define FRAME 64
#define SLOT0 0
#define SLOT(i) (SLOT0 + (i) * WORD)
#define PAGE_DEFAULT 4096
#ifdef OS_LINUX
#define MAP_ANON 0x20
#else
#define MAP_ANON 0x1000
#endif
#define STDOUT_FD 1
#define ENOSYS_VALUE 38
#ifdef OS_LINUX
#else
#undef ENOSYS_VALUE
#define ENOSYS_VALUE 78
#endif
#ifdef ARCH_RISCV32
#define ELF_MACHINE 243
#define ELF_FLAGS 5
#else
#define ELF_IS64 1
#define ELF_MACHINE 243
#define ELF_FLAGS 5
#endif
#define ELF_DATA 1
#ifdef OS_FREEBSD
#define ELF_OSABI 9
#else
#ifdef OS_OPENBSD
#define ELF_OSABI 12
#else
#define ELF_OSABI 0
#endif
#endif

.macro FUNC name
    .text
    .globl \name
    .balign 16
    .type \name, %function
\name:
.endm
.macro ENDF name
    .size \name, . - \name
.endm
.macro SECT_RODATA
    .section .rodata, "a", %progbits
.endm
.macro VAR name, size
    .data
    .balign 16
    .globl \name
\name:
    .zero \size
.endm
.macro FOOTER
    .section .note.GNU-stack, "", %progbits
.endm
.macro LI rd, imm
    li \rd, \imm
.endm
.macro LA rd, sym
    lla \rd, \sym
.endm
.macro MV rd, rs
    mv \rd, \rs
.endm
.macro NEG rd, rs
    neg \rd, \rs
.endm
.macro ADDI rd, rs, imm
    addi \rd, \rs, \imm
.endm
.macro ADD rd, a, b
    add \rd, \a, \b
.endm
.macro SUB rd, a, b
    sub \rd, \a, \b
.endm
.macro AND rd, a, b
    and \rd, \a, \b
.endm
.macro LDP rd, off, base
.if WORD == 8
    ld \rd, \off(\base)
.else
    lw \rd, \off(\base)
.endif
.endm
.macro STP rs, off, base
.if WORD == 8
    sd \rs, \off(\base)
.else
    sw \rs, \off(\base)
.endif
.endm
.macro LDW rd, off, base
.if WORD == 8
    lwu \rd, \off(\base)
.else
    lw \rd, \off(\base)
.endif
.endm
.macro STW rs, off, base
    sw \rs, \off(\base)
.endm
.macro LDB rd, off, base
    lbu \rd, \off(\base)
.endm
.macro STB rs, off, base
    sb \rs, \off(\base)
.endm
.macro STZB off, base
    sb zero, \off(\base)
.endm
.macro STZW off, base
    sw zero, \off(\base)
.endm
.macro STZP off, base
    STP zero, \off, \base
.endm
.macro BEQ a, b, l
    beq \a, \b, \l
.endm
.macro BNE a, b, l
    bne \a, \b, \l
.endm
.macro BEQZ a, l
    beqz \a, \l
.endm
.macro BNEZ a, l
    bnez \a, \l
.endm
.macro BLTZ a, l
    bltz \a, \l
.endm
.macro BLEZ a, l
    blez \a, \l
.endm
.macro BLTU a, b, l
    bltu \a, \b, \l
.endm
.macro J l
    j \l
.endm
.macro JR r
    jr \r
.endm
.macro CALL sym
    call \sym
.endm
.macro CALLR r
    jalr \r
.endm
.macro RET
    ret
.endm
.macro ENTER
    addi sp, sp, -FRAME
    STP ra, SLOT(0), sp
    STP s1, SLOT(1), sp
    STP s2, SLOT(2), sp
    STP s3, SLOT(3), sp
    STP s11, SLOT(4), sp
.endm
.macro LEAVE
    LDP ra, SLOT(0), sp
    LDP s1, SLOT(1), sp
    LDP s2, SLOT(2), sp
    LDP s3, SLOT(3), sp
    LDP s11, SLOT(4), sp
    addi sp, sp, FRAME
.endm
.macro GETTP rd
    mv \rd, tp
.endm
.macro SETTP rs
    mv tp, \rs
.endm
// SYSNR nr : issue the system call with number nr; result in a0 as -errno on failure.
.macro SYSNR nr
#ifdef OS_LINUX
    li a7, \nr
    ecall
#else
    li t0, \nr
 #ifdef OS_OPENBSD
1:  ecall
    .pushsection .openbsd.syscalls, "", %progbits
    .long 1b
    .long \nr
    .popsection
 #else
    ecall
 #endif
    beqz t0, 9f
    neg a0, a0
9:
#endif
.endm
.macro CTX_MAKE
    STP A1, 1 * WORD, A0
    STP A2, 0, A0
.endm
.macro CTX_SAVE base
    STP ra, 0, \base
    STP sp, WORD, \base
    .set _o, 2 * WORD
    .irp r, s0, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11
    STP \r, _o, \base
    .set _o, _o + WORD
    .endr
.endm
.macro CTX_LOAD base
    LDP ra, 0, \base
    LDP sp, WORD, \base
    .set _o, 2 * WORD
    .irp r, s0, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11
    LDP \r, _o, \base
    .set _o, _o + WORD
    .endr
.endm

#ifdef UNIT_START
FUNC _start
    mv a0, sp
    andi sp, sp, -16
    call vt_start_common
ENDF _start
#endif

#ifdef UNIT_ATOMICS
.macro AMOFN32 name, insn
    FUNC vt_atomic_\name\()32
    \insn\().w.aqrl a0, a1, (a0)
    ret
    ENDF vt_atomic_\name\()32
.endm
.macro AMOFN64 name, insn
    FUNC vt_atomic_\name\()64
    \insn\().d.aqrl a0, a1, (a0)
    ret
    ENDF vt_atomic_\name\()64
.endm
AMOFN32 fetch_add, amoadd
AMOFN32 fetch_and, amoand
AMOFN32 fetch_or, amoor
AMOFN32 fetch_xor, amoxor
AMOFN32 xchg, amoswap
FUNC vt_atomic_cas32
.if WORD == 8
    sext.w a1, a1
.endif
1:  lr.w.aqrl a3, (a0)
    bne a3, a1, 2f
    sc.w.rl a4, a2, (a0)
    bnez a4, 1b
2:  mv a0, a3
    ret
ENDF vt_atomic_cas32
FUNC vt_atomic_load32
    fence rw, rw
    lw a0, 0(a0)
    fence r, rw
    ret
ENDF vt_atomic_load32
FUNC vt_atomic_store32
    fence rw, w
    sw a1, 0(a0)
    fence rw, rw
    ret
ENDF vt_atomic_store32
.if WORD == 8
AMOFN64 fetch_add, amoadd
AMOFN64 fetch_and, amoand
AMOFN64 fetch_or, amoor
AMOFN64 fetch_xor, amoxor
AMOFN64 xchg, amoswap
FUNC vt_atomic_cas64
1:  lr.d.aqrl a3, (a0)
    bne a3, a1, 2f
    sc.d.rl a4, a2, (a0)
    bnez a4, 1b
2:  mv a0, a3
    ret
ENDF vt_atomic_cas64
FUNC vt_atomic_load64
    fence rw, rw
    ld a0, 0(a0)
    fence r, rw
    ret
ENDF vt_atomic_load64
FUNC vt_atomic_store64
    fence rw, w
    sd a1, 0(a0)
    fence rw, rw
    ret
ENDF vt_atomic_store64
.endif
FUNC vt_fence_acquire
    fence r, rw
    ret
ENDF vt_fence_acquire
FUNC vt_fence_release
    fence rw, w
    ret
ENDF vt_fence_release
FUNC vt_fence_seq_cst
    fence rw, rw
    ret
ENDF vt_fence_seq_cst
FUNC vt_fence_load
    fence r, r
    ret
ENDF vt_fence_load
FUNC vt_fence_store
    fence w, w
    ret
ENDF vt_fence_store
FUNC vt_fence_relaxed
    ret
ENDF vt_fence_relaxed
FUNC vt_cpu_pause
    .word 0x0100000f
    ret
ENDF vt_cpu_pause
FUNC vt_has_cx16
    li a0, 0
    ret
ENDF vt_has_cx16
#endif

#ifdef UNIT_JIT
// vt_jit_icache_flush(addr, size) : fence.i on this hart; Linux additionally asks the kernel to flush every hart (riscv_flush_icache).
FUNC vt_jit_icache_flush
    fence rw, rw
    fence.i
#ifdef OS_LINUX
    add a1, a0, a1
    li a2, 0
    li a7, NR_riscv_flush_icache
    ecall
#endif
    li a0, 0
    ret
ENDF vt_jit_icache_flush
#endif
