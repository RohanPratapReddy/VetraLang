// isa_mips.inc : instruction layer of the mips kits: mips64 (n64, big endian, ARCH_MIPS64) and mips32 (o32, little endian, ARCH_MIPS32).
// Seed convention (vtcall): args $a0..$a3 then $8 $9 (A4 A5; on o32 these are registers, not stack slots), result in $v0 and mirrored in $a0 (RET copies it).
// Syscalls: syscall, $v0 = number, error = $a3 != 0 with a positive errno in $v0 (converted to -errno here). o32 reads args 5 and 6 from 16($sp) and 20($sp):
// SYSNR6 spills $8 and $9 there first. The assembler fills branch delay slots (reorder mode).
.option pic0
#ifdef ARCH_MIPS64
#define WORD 8
#define ELF_IS64 1
#define ELF_DATA 2
#define ELF_FLAGS 0x80000005
#define SLOT0 32
#else
#define WORD 4
#define ELF_DATA 1
#define ELF_FLAGS 0x70001005
#define SLOT0 32
#endif
#define ISA_SYSNR6 1
#define A0 $4
#define A1 $5
#define A2 $6
#define A3 $7
#define A4 $8
#define A5 $9
#define T0 $12
#define T1 $13
#define T2 $14
#define T3 $15
#define S0 $16
#define S1 $17
#define S2 $18
#define VST $23
#define FRAME 80
#define SLOT(i) (SLOT0 + (i) * WORD)
#define PAGE_DEFAULT 4096
#define MAP_ANON 0x800
#define STDOUT_FD 1
#define ENOSYS_VALUE 38
#define ELF_MACHINE 8
#define ELF_OSABI 0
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
#ifdef ARCH_MIPS64
    dla \rd, \sym
#else
    la \rd, \sym
#endif
.endm
.macro MV rd, rs
    move \rd, \rs
.endm
.macro NEG rd, rs
#ifdef ARCH_MIPS64
    dsubu \rd, $0, \rs
#else
    subu \rd, $0, \rs
#endif
.endm
.macro ADDI rd, rs, imm
#ifdef ARCH_MIPS64
    daddiu \rd, \rs, \imm
#else
    addiu \rd, \rs, \imm
#endif
.endm
.macro ADD rd, a, b
#ifdef ARCH_MIPS64
    daddu \rd, \a, \b
#else
    addu \rd, \a, \b
#endif
.endm
.macro SUB rd, a, b
#ifdef ARCH_MIPS64
    dsubu \rd, \a, \b
#else
    subu \rd, \a, \b
#endif
.endm
.macro AND rd, a, b
    and \rd, \a, \b
.endm
.macro LDP rd, off, base
#ifdef ARCH_MIPS64
    ld \rd, \off(\base)
#else
    lw \rd, \off(\base)
#endif
.endm
.macro STP rs, off, base
#ifdef ARCH_MIPS64
    sd \rs, \off(\base)
#else
    sw \rs, \off(\base)
#endif
.endm
.macro LDW rd, off, base
#ifdef ARCH_MIPS64
    lwu \rd, \off(\base)
#else
    lw \rd, \off(\base)
#endif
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
    sb $0, \off(\base)
.endm
.macro STZW off, base
    sw $0, \off(\base)
.endm
.macro STZP off, base
    STP $0, \off, \base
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
    b \l
.endm
.macro JR r
    jr \r
.endm
.macro CALL sym
    jal \sym
.endm
.macro CALLR r
    jalr \r
.endm
// RET : return with the result mirrored into $v0 (delay slot)
.macro RET
    .set push
    .set noreorder
    jr $31
    move $2, $4
    .set pop
.endm
.macro ENTER
    ADDI $29, $29, -FRAME
    STP $31, SLOT(0), $29
    STP $16, SLOT(1), $29
    STP $17, SLOT(2), $29
    STP $18, SLOT(3), $29
    STP $23, SLOT(4), $29
.endm
.macro LEAVE
    LDP $31, SLOT(0), $29
    LDP $16, SLOT(1), $29
    LDP $17, SLOT(2), $29
    LDP $18, SLOT(3), $29
    LDP $23, SLOT(4), $29
    ADDI $29, $29, FRAME
.endm
.macro GETTP rd
    rdhwr \rd, $29
.endm
// SETTP rs : set_thread_area (the user-local register is read-only from user mode)
.macro SETTP rs
    move $4, \rs
    li $2, NR_set_thread_area
    syscall
.endm
.macro SYSNR nr
    li $2, \nr
    syscall
    beqz $7, 9f
    NEG $2, $2
9:  move $4, $2
.endm
.macro SYSNR6 nr
#ifdef ARCH_MIPS32
    sw $8, 16($29)
    sw $9, 20($29)
#endif
    SYSNR \nr
.endm
.macro CTX_MAKE
    STP $5, WORD, $4
    STP $6, 0, $4
.endm
.macro CTX_SAVE base
    STP $31, 0, \base
    STP $29, WORD, \base
    .set _o, 2 * WORD
    .irp r, $16, $17, $18, $19, $20, $21, $22, $23, $30, $28
    STP \r, _o, \base
    .set _o, _o + WORD
    .endr
.endm
.macro CTX_LOAD base
    LDP $31, 0, \base
    LDP $29, WORD, \base
    .set _o, 2 * WORD
    .irp r, $16, $17, $18, $19, $20, $21, $22, $23, $30, $28
    LDP \r, _o, \base
    .set _o, _o + WORD
    .endr
.endm

#ifdef UNIT_START
FUNC _start
    move $4, $29
    li $12, -16
    and $29, $29, $12
    ADDI $29, $29, -32
    jal vt_start_common
ENDF _start
#endif

#ifdef UNIT_ATOMICS
.macro RMW name, ll, sc, op
    FUNC vt_atomic_\name
    sync
1:  \ll $2, 0($4)
    \op $12, $2, $5
    \sc $12, 0($4)
    beqz $12, 1b
    sync
    move $4, $2
    RET
    ENDF vt_atomic_\name
.endm
.macro XCHG name, ll, sc
    FUNC vt_atomic_\name
    sync
1:  \ll $2, 0($4)
    move $12, $5
    \sc $12, 0($4)
    beqz $12, 1b
    sync
    move $4, $2
    RET
    ENDF vt_atomic_\name
.endm
.macro CAS name, ll, sc
    FUNC vt_atomic_\name
    sync
1:  \ll $2, 0($4)
    bne $2, $5, 2f
    move $12, $6
    \sc $12, 0($4)
    beqz $12, 1b
2:  sync
    move $4, $2
    RET
    ENDF vt_atomic_\name
.endm
RMW fetch_add32, ll, sc, addu
RMW fetch_and32, ll, sc, and
RMW fetch_or32, ll, sc, or
RMW fetch_xor32, ll, sc, xor
XCHG xchg32, ll, sc
CAS cas32, ll, sc
FUNC vt_atomic_load32
    sync
    lw $4, 0($4)
    sync
    RET
ENDF vt_atomic_load32
FUNC vt_atomic_store32
    sync
    sw $5, 0($4)
    sync
    RET
ENDF vt_atomic_store32
#ifdef ARCH_MIPS64
RMW fetch_add64, lld, scd, daddu
RMW fetch_and64, lld, scd, and
RMW fetch_or64, lld, scd, or
RMW fetch_xor64, lld, scd, xor
XCHG xchg64, lld, scd
CAS cas64, lld, scd
FUNC vt_atomic_load64
    sync
    ld $4, 0($4)
    sync
    RET
ENDF vt_atomic_load64
FUNC vt_atomic_store64
    sync
    sd $5, 0($4)
    sync
    RET
ENDF vt_atomic_store64
#endif
.macro FENCEFN name
    FUNC vt_fence_\name
    sync
    RET
    ENDF vt_fence_\name
.endm
FENCEFN acquire
FENCEFN release
FENCEFN seq_cst
FENCEFN load
FENCEFN store
FUNC vt_fence_relaxed
    RET
ENDF vt_fence_relaxed
FUNC vt_cpu_pause
    nop
    RET
ENDF vt_cpu_pause
FUNC vt_has_cx16
    li $4, 0
    RET
ENDF vt_has_cx16
#endif

#ifdef UNIT_JIT
// vt_jit_icache_flush(addr, size) : synci over the range (step from rdhwr $1), sync, then jr.hb to clear the instruction hazard.
FUNC vt_jit_icache_flush
    ADD $5, $4, $5
    rdhwr $12, $1
    beqz $12, 2f
1:  synci 0($4)
    ADD $4, $4, $12
    sltu $13, $4, $5
    bnez $13, 1b
2:  sync
    li $4, 0
    .set push
    .set noreorder
    jr.hb $31
    move $2, $4
    .set pop
ENDF vt_jit_icache_flush
#endif
