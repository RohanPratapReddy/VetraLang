// isa_ppc64le.inc : instruction layer of the ppc64le kits (ELFv2). Registers are plain numbers (r0 only as scratch and as the zero source of the store-zero macros).
// Syscalls: sc, r0 = number, args r3..r8, CR0.SO set on error with a positive errno in r3 (converted to -errno here). Addresses are absolute (static, non-PIE).
#define WORD 8
#define ELF_IS64 1
#define A0 3
#define A1 4
#define A2 5
#define A3 6
#define A4 7
#define A5 8
#define T0 9
#define T1 10
#define T2 11
#define T3 12
#define S0 14
#define S1 15
#define S2 16
#define VST 31
#define FRAME 144
#define SLOT0 96
#define SLOT(i) (SLOT0 + (i) * WORD)
#ifdef OS_LINUX
#define PAGE_DEFAULT 65536
#define MAP_ANON 0x20
#define ENOSYS_VALUE 38
#else
#define PAGE_DEFAULT 4096
#define MAP_ANON 0x1000
#define ENOSYS_VALUE 78
#endif
#define STDOUT_FD 1
#define ELF_DATA 1
#define ELF_MACHINE 21
#define ELF_FLAGS 2
#ifdef OS_FREEBSD
#define ELF_OSABI 9
#else
#define ELF_OSABI 0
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
.if (\imm) >= -32768
 .if (\imm) <= 32767
    li \rd, \imm
 .else
    lis \rd, (((\imm) >> 16) & 0xffff)
    ori \rd, \rd, ((\imm) & 0xffff)
 .endif
.else
    lis \rd, (((\imm) >> 16) & 0xffff)
    ori \rd, \rd, ((\imm) & 0xffff)
.endif
.endm
.macro LA rd, sym
    lis \rd, \sym@highest
    ori \rd, \rd, \sym@higher
    sldi \rd, \rd, 32
    oris \rd, \rd, \sym@h
    ori \rd, \rd, \sym@l
.endm
.macro MV rd, rs
    mr \rd, \rs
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
    ld \rd, \off(\base)
.endm
.macro STP rs, off, base
    std \rs, \off(\base)
.endm
.macro LDW rd, off, base
    lwz \rd, \off(\base)
.endm
.macro STW rs, off, base
    stw \rs, \off(\base)
.endm
.macro LDB rd, off, base
    lbz \rd, \off(\base)
.endm
.macro STB rs, off, base
    stb \rs, \off(\base)
.endm
.macro STZB off, base
    li 0, 0
    stb 0, \off(\base)
.endm
.macro STZW off, base
    li 0, 0
    stw 0, \off(\base)
.endm
.macro STZP off, base
    li 0, 0
    std 0, \off(\base)
.endm
.macro BEQ a, b, l
    cmpd \a, \b
    beq \l
.endm
.macro BNE a, b, l
    cmpd \a, \b
    bne \l
.endm
.macro BEQZ a, l
    cmpdi \a, 0
    beq \l
.endm
.macro BNEZ a, l
    cmpdi \a, 0
    bne \l
.endm
.macro BLTZ a, l
    cmpdi \a, 0
    blt \l
.endm
.macro BLEZ a, l
    cmpdi \a, 0
    ble \l
.endm
.macro BLTU a, b, l
    cmpld \a, \b
    blt \l
.endm
.macro J l
    b \l
.endm
.macro JR r
    mtctr \r
    bctr
.endm
.macro CALL sym
    bl \sym
    nop
.endm
.macro CALLR r
    mtctr \r
    mr 12, \r
    bctrl
.endm
.macro RET
    blr
.endm
.macro ENTER
    mflr 0
    stdu 1, -FRAME(1)
    std 0, SLOT(0)(1)
    std 14, SLOT(1)(1)
    std 15, SLOT(2)(1)
    std 16, SLOT(3)(1)
    std 31, SLOT(4)(1)
.endm
.macro LEAVE
    ld 0, SLOT(0)(1)
    mtlr 0
    ld 14, SLOT(1)(1)
    ld 15, SLOT(2)(1)
    ld 16, SLOT(3)(1)
    ld 31, SLOT(4)(1)
    addi 1, 1, FRAME
.endm
.macro GETTP rd
    mr \rd, 13
.endm
.macro SETTP rs
    mr 13, \rs
.endm
.macro SYSNR nr
    LI 0, \nr
    sc
    bns 9f
    neg 3, 3
9:
.endm
.macro CTX_MAKE
    STP 4, WORD, 3
    STP 5, 0, 3
.endm
.macro CTX_SAVE base
    mflr 0
    std 0, 0(\base)
    std 1, WORD(\base)
    .set _o, 2 * WORD
    .irp r, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31
    std \r, _o(\base)
    .set _o, _o + WORD
    .endr
.endm
.macro CTX_LOAD base
    ld 0, 0(\base)
    mtlr 0
    ld 1, WORD(\base)
    .set _o, 2 * WORD
    .irp r, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31
    ld \r, _o(\base)
    .set _o, _o + WORD
    .endr
.endm

#ifdef UNIT_START
FUNC _start
    mr 3, 1
    clrrdi 1, 1, 4
    li 0, 0
    stdu 0, -32(1)
    bl vt_start_common
    nop
ENDF _start
#endif

#ifdef UNIT_ATOMICS
.macro RMW name, w, op
    FUNC vt_atomic_\name
    sync
1:  l\w\()arx 6, 0, 3
    \op 7, 6, 4
    st\w\()cx. 7, 0, 3
    bne- 1b
    isync
    mr 3, 6
    blr
    ENDF vt_atomic_\name
.endm
RMW fetch_add32, w, add
RMW fetch_and32, w, and
RMW fetch_or32, w, or
RMW fetch_xor32, w, xor
RMW fetch_add64, d, add
RMW fetch_and64, d, and
RMW fetch_or64, d, or
RMW fetch_xor64, d, xor
.macro XCHG name, w
    FUNC vt_atomic_\name
    sync
1:  l\w\()arx 6, 0, 3
    st\w\()cx. 4, 0, 3
    bne- 1b
    isync
    mr 3, 6
    blr
    ENDF vt_atomic_\name
.endm
XCHG xchg32, w
XCHG xchg64, d
.macro CAS name, w, cmp
    FUNC vt_atomic_\name
    sync
1:  l\w\()arx 6, 0, 3
    \cmp 6, 4
    bne- 2f
    st\w\()cx. 5, 0, 3
    bne- 1b
2:  isync
    mr 3, 6
    blr
    ENDF vt_atomic_\name
.endm
CAS cas32, w, cmpw
CAS cas64, d, cmpd
FUNC vt_atomic_load32
    sync
    lwz 3, 0(3)
    lwsync
    blr
ENDF vt_atomic_load32
FUNC vt_atomic_load64
    sync
    ld 3, 0(3)
    lwsync
    blr
ENDF vt_atomic_load64
FUNC vt_atomic_store32
    sync
    stw 4, 0(3)
    blr
ENDF vt_atomic_store32
FUNC vt_atomic_store64
    sync
    std 4, 0(3)
    blr
ENDF vt_atomic_store64
.macro FENCEFN name, insn
    FUNC vt_fence_\name
    \insn
    blr
    ENDF vt_fence_\name
.endm
FENCEFN acquire, lwsync
FENCEFN release, lwsync
FENCEFN seq_cst, sync
FENCEFN load, lwsync
FENCEFN store, lwsync
FUNC vt_fence_relaxed
    blr
ENDF vt_fence_relaxed
FUNC vt_cpu_pause
    or 27, 27, 27
    blr
ENDF vt_cpu_pause
FUNC vt_has_cx16
    li 3, 0
    blr
ENDF vt_has_cx16
#endif

#ifdef UNIT_JIT
// vt_jit_icache_flush(addr, size) : dcbst over the range, sync, icbi over the range, sync, isync (32-byte steps, finer than any line size).
FUNC vt_jit_icache_flush
    add 4, 3, 4
    clrrdi 3, 3, 5
    mr 5, 3
1:  dcbst 0, 5
    addi 5, 5, 32
    cmpld 5, 4
    blt 1b
    sync
    mr 5, 3
2:  icbi 0, 5
    addi 5, 5, 32
    cmpld 5, 4
    blt 2b
    sync
    isync
    li 3, 0
    blr
ENDF vt_jit_icache_flush
#endif
