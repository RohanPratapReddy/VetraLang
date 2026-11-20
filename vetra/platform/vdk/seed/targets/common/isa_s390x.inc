// isa_s390x.inc : instruction layer of the s390x kit (big endian, z/Architecture, base z10 instructions only).
// Seed convention (vtcall): args %r2..%r7 (six; %r7 doubles as T3), result %r2, callee-saved %r10..%r13 and %r15; %r1 %r8 %r9 are scratch besides the argument registers.
// This differs from the s390x C ABI in %r7..%r9: the helpers of this kit may clobber them, so C callers must treat them as caller-saved.
// Syscalls: svc 0 with %r1 = number, args %r2..%r7, error = -errno in %r2. mmap (number 90) takes a pointer to an argument block: the wrapper builds it.
#define WORD 8
#define ELF_IS64 1
#define ISA_OWN_MMAP 1
#define A0 %r2
#define A1 %r3
#define A2 %r4
#define A3 %r5
#define A4 %r6
#define A5 %r7
#define T0 %r1
#define T1 %r8
#define T2 %r9
#define T3 %r7
#define S0 %r10
#define S1 %r11
#define S2 %r12
#define VST %r13
#define FRAME 208
#define SLOT0 160
#define SLOT(i) (SLOT0 + (i) * WORD)
#define PAGE_DEFAULT 4096
#define MAP_ANON 0x20
#define STDOUT_FD 1
#define ENOSYS_VALUE 38
#define ELF_DATA 2
#define ELF_MACHINE 22
#define ELF_FLAGS 0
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
.if (\imm) >= -32768
 .if (\imm) <= 32767
    lghi \rd, \imm
 .else
    lgfi \rd, \imm
 .endif
.else
    lgfi \rd, \imm
.endif
.endm
.macro LA rd, sym
    larl \rd, \sym
.endm
.macro MV rd, rs
    lgr \rd, \rs
.endm
.macro NEG rd, rs
    lcgr \rd, \rs
.endm
.macro ADDI rd, rs, imm
    lgr \rd, \rs
    aghi \rd, \imm
.endm
.macro ADD rd, a, b
.ifc \rd,\b
    agr \rd, \a
.else
    lgr \rd, \a
    agr \rd, \b
.endif
.endm
.macro SUB rd, a, b
.ifc \rd,\b
    sgr \rd, \a
    lcgr \rd, \rd
.else
    lgr \rd, \a
    sgr \rd, \b
.endif
.endm
.macro AND rd, a, b
.ifc \rd,\b
    ngr \rd, \a
.else
    lgr \rd, \a
    ngr \rd, \b
.endif
.endm
.macro LDP rd, off, base
    lg \rd, \off(\base)
.endm
.macro STP rs, off, base
    stg \rs, \off(\base)
.endm
.macro LDW rd, off, base
    llgf \rd, \off(\base)
.endm
.macro STW rs, off, base
    st \rs, \off(\base)
.endm
.macro LDB rd, off, base
    llgc \rd, \off(\base)
.endm
.macro STB rs, off, base
    stc \rs, \off(\base)
.endm
.macro STZB off, base
    mvi \off(\base), 0
.endm
.macro STZW off, base
    mvhi \off(\base), 0
.endm
.macro STZP off, base
    mvghi \off(\base), 0
.endm
.macro BEQ a, b, l
    cgr \a, \b
    je \l
.endm
.macro BNE a, b, l
    cgr \a, \b
    jne \l
.endm
.macro BEQZ a, l
    ltgr \a, \a
    je \l
.endm
.macro BNEZ a, l
    ltgr \a, \a
    jne \l
.endm
.macro BLTZ a, l
    ltgr \a, \a
    jl \l
.endm
.macro BLEZ a, l
    ltgr \a, \a
    jle \l
.endm
.macro BLTU a, b, l
    clgr \a, \b
    jl \l
.endm
.macro J l
    j \l
.endm
.macro JR r
    br \r
.endm
.macro CALL sym
    brasl %r14, \sym
.endm
.macro CALLR r
    basr %r14, \r
.endm
.macro RET
    br %r14
.endm
.macro ENTER
    aghi %r15, -FRAME
    stg %r14, SLOT(0)(%r15)
    stg %r10, SLOT(1)(%r15)
    stg %r11, SLOT(2)(%r15)
    stg %r12, SLOT(3)(%r15)
    stg %r13, SLOT(4)(%r15)
.endm
.macro LEAVE
    lg %r14, SLOT(0)(%r15)
    lg %r10, SLOT(1)(%r15)
    lg %r11, SLOT(2)(%r15)
    lg %r12, SLOT(3)(%r15)
    lg %r13, SLOT(4)(%r15)
    aghi %r15, FRAME
.endm
.macro GETTP rd
    ear \rd, %a0
    sllg \rd, \rd, 32
    ear \rd, %a1
.endm
.macro SETTP rs
    sar %a1, \rs
    srlg %r0, \rs, 32
    sar %a0, %r0
.endm
.macro SYSNR nr
    LI %r1, \nr
    svc 0
.endm
.macro CTX_MAKE
    stg %r3, WORD(%r2)
    stg %r4, 0(%r2)
.endm
.macro CTX_SAVE base
    stg %r14, 0(\base)
    stg %r15, WORD(\base)
    .set _o, 2 * WORD
    .irp r, %r6, %r7, %r8, %r9, %r10, %r11, %r12, %r13
    stg \r, _o(\base)
    .set _o, _o + WORD
    .endr
.endm
.macro CTX_LOAD base
    lg %r14, 0(\base)
    lg %r15, WORD(\base)
    .set _o, 2 * WORD
    .irp r, %r6, %r7, %r8, %r9, %r10, %r11, %r12, %r13
    lg \r, _o(\base)
    .set _o, _o + WORD
    .endr
.endm

#ifdef UNIT_START
FUNC _start
    lgr %r2, %r15
    aghi %r15, -160
    nill %r15, 0xfff0
    brasl %r14, vt_start_common
ENDF _start
#endif

#ifdef UNIT_SYSCALLS
// vt_sys_mmap(addr, len, prot, flags, fd, off) : old_mmap block {addr, len, prot, flags, fd, off} of six 8-byte words on the stack.
FUNC vt_sys_mmap
    aghi %r15, -48
    stg %r2, 0(%r15)
    stg %r3, 8(%r15)
    stg %r4, 16(%r15)
    stg %r5, 24(%r15)
    stg %r6, 32(%r15)
    stg %r7, 40(%r15)
    lgr %r2, %r15
.if NR_mmap < 0
    lghi %r2, -ENOSYS_VALUE
.else
    LI %r1, NR_mmap
    svc 0
.endif
    aghi %r15, 48
    br %r14
ENDF vt_sys_mmap
#endif

#ifdef UNIT_ATOMICS
.macro RMW name, ld, mv, op, cs
    FUNC vt_atomic_\name
    \ld %r0, 0(%r2)
1:  \mv %r1, %r0
    \op %r1, %r3
    \cs %r0, %r1, 0(%r2)
    jne 1b
    \mv %r2, %r0
    br %r14
    ENDF vt_atomic_\name
.endm
RMW fetch_add32, l, lr, ar, cs
RMW fetch_and32, l, lr, nr, cs
RMW fetch_or32, l, lr, or, cs
RMW fetch_xor32, l, lr, xr, cs
RMW fetch_add64, lg, lgr, agr, csg
RMW fetch_and64, lg, lgr, ngr, csg
RMW fetch_or64, lg, lgr, ogr, csg
RMW fetch_xor64, lg, lgr, xgr, csg
FUNC vt_atomic_xchg32
    l %r0, 0(%r2)
1:  cs %r0, %r3, 0(%r2)
    jne 1b
    llgfr %r2, %r0
    br %r14
ENDF vt_atomic_xchg32
FUNC vt_atomic_xchg64
    lg %r0, 0(%r2)
1:  csg %r0, %r3, 0(%r2)
    jne 1b
    lgr %r2, %r0
    br %r14
ENDF vt_atomic_xchg64
FUNC vt_atomic_cas32
    cs %r3, %r4, 0(%r2)
    llgfr %r2, %r3
    br %r14
ENDF vt_atomic_cas32
FUNC vt_atomic_cas64
    csg %r3, %r4, 0(%r2)
    lgr %r2, %r3
    br %r14
ENDF vt_atomic_cas64
FUNC vt_atomic_load32
    llgf %r2, 0(%r2)
    br %r14
ENDF vt_atomic_load32
FUNC vt_atomic_load64
    lg %r2, 0(%r2)
    br %r14
ENDF vt_atomic_load64
FUNC vt_atomic_store32
    st %r3, 0(%r2)
    bcr 14, %r0
    br %r14
ENDF vt_atomic_store32
FUNC vt_atomic_store64
    stg %r3, 0(%r2)
    bcr 14, %r0
    br %r14
ENDF vt_atomic_store64
.macro FENCEFN name
    FUNC vt_fence_\name
    bcr 14, %r0
    br %r14
    ENDF vt_fence_\name
.endm
FENCEFN acquire
FENCEFN release
FENCEFN seq_cst
FENCEFN load
FENCEFN store
FUNC vt_fence_relaxed
    br %r14
ENDF vt_fence_relaxed
FUNC vt_cpu_pause
    br %r14
ENDF vt_cpu_pause
FUNC vt_has_cx16
    lghi %r2, 0
    br %r14
ENDF vt_has_cx16
#endif

#ifdef UNIT_JIT
// vt_jit_icache_flush(addr, size) : the instruction stream is coherent with stores on z/Architecture; a serialising branch is all that is needed.
FUNC vt_jit_icache_flush
    bcr 14, %r0
    lghi %r2, 0
    br %r14
ENDF vt_jit_icache_flush
#endif
