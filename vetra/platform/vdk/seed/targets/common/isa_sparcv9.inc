// isa_sparcv9.inc : instruction layer of the sparcv9 kit (big endian, 64-bit, stack bias 2047). The kit never opens a register window: every routine is a
// leaf in terms of windows, arguments stay in %o0..%o5 and the result in %o0 (retl). ENTER/LEAVE spill the registers the shared code treats as callee-saved
// (%l0 %l1 %l2 %l3) and %o7 to a stack frame. %g1..%g4 are the scratch registers T0..T3. Branches carry explicit nop delay slots. Static code at low addresses (set sym).
// Syscalls: ta %xcc, 0x6d, %g1 = number, args %o0..%o5, carry set on error with a positive errno in %o0 (converted to -errno here).
#define WORD 8
#define ELF_IS64 1
#define A0 %o0
#define A1 %o1
#define A2 %o2
#define A3 %o3
#define A4 %o4
#define A5 %o5
#define T0 %g1
#define T1 %g2
#define T2 %g3
#define T3 %g4
#define S0 %l0
#define S1 %l1
#define S2 %l2
#define VST %l3
#define FRAME 224
#define SLOT0 176
#define SLOT(i) (SLOT0 + (i) * WORD + 2047)
#define PAGE_DEFAULT 8192
#define MAP_ANON 0x20
#define STDOUT_FD 1
#define ENOSYS_VALUE 38
#define ELF_DATA 2
#define ELF_MACHINE 43
#define ELF_FLAGS 0
#define ELF_OSABI 0
.macro FUNC name
    .text
    .globl \name
    .balign 16
    .type \name, #function
\name:
.endm
.macro ENDF name
    .size \name, . - \name
.endm
.macro SECT_RODATA
    .section ".rodata", #alloc
.endm
.macro VAR name, size
    .section ".data", #alloc, #write
    .balign 16
    .globl \name
\name:
    .skip \size
.endm
.macro FOOTER
.endm
.macro LI rd, imm
    set \imm, \rd
.endm
.macro LA rd, sym
    set \sym, \rd
.endm
.macro MV rd, rs
    mov \rs, \rd
.endm
.macro NEG rd, rs
    neg \rs, \rd
.endm
.macro ADDI rd, rs, imm
    add \rs, \imm, \rd
.endm
.macro ADD rd, a, b
    add \a, \b, \rd
.endm
.macro SUB rd, a, b
    sub \a, \b, \rd
.endm
.macro AND rd, a, b
    and \a, \b, \rd
.endm
.macro LDP rd, off, base
    ldx [\base + \off], \rd
.endm
.macro STP rs, off, base
    stx \rs, [\base + \off]
.endm
.macro LDW rd, off, base
    lduw [\base + \off], \rd
.endm
.macro STW rs, off, base
    stw \rs, [\base + \off]
.endm
.macro LDB rd, off, base
    ldub [\base + \off], \rd
.endm
.macro STB rs, off, base
    stb \rs, [\base + \off]
.endm
.macro STZB off, base
    stb %g0, [\base + \off]
.endm
.macro STZW off, base
    stw %g0, [\base + \off]
.endm
.macro STZP off, base
    stx %g0, [\base + \off]
.endm
.macro BEQ a, b, l
    cmp \a, \b
    be,pt %xcc, \l
    nop
.endm
.macro BNE a, b, l
    cmp \a, \b
    bne,pt %xcc, \l
    nop
.endm
.macro BEQZ a, l
    brz,pt \a, \l
    nop
.endm
.macro BNEZ a, l
    brnz,pt \a, \l
    nop
.endm
.macro BLTZ a, l
    brlz,pt \a, \l
    nop
.endm
.macro BLEZ a, l
    brlez,pt \a, \l
    nop
.endm
.macro BLTU a, b, l
    cmp \a, \b
    blu,pt %xcc, \l
    nop
.endm
.macro J l
    ba,pt %xcc, \l
    nop
.endm
.macro JR r
    jmp \r
    nop
.endm
.macro CALL sym
    call \sym
    nop
.endm
.macro CALLR r
    jmpl \r, %o7
    nop
.endm
.macro RET
    retl
    nop
.endm
.macro ENTER
    sub %sp, FRAME, %sp
    stx %o7, [%sp + SLOT(0)]
    stx %l0, [%sp + SLOT(1)]
    stx %l1, [%sp + SLOT(2)]
    stx %l2, [%sp + SLOT(3)]
    stx %l3, [%sp + SLOT(4)]
.endm
.macro LEAVE
    ldx [%sp + SLOT(0)], %o7
    ldx [%sp + SLOT(1)], %l0
    ldx [%sp + SLOT(2)], %l1
    ldx [%sp + SLOT(3)], %l2
    ldx [%sp + SLOT(4)], %l3
    add %sp, FRAME, %sp
.endm
.macro GETTP rd
    mov %g7, \rd
.endm
.macro SETTP rs
    mov \rs, %g7
.endm
.macro SYSNR nr
    set \nr, %g1
    ta %xcc, 0x6d
    bcc,pt %xcc, 9f
    nop
    neg %o0
9:
.endm
// A context resumes through retl, which jumps to %o7 + 8: vt_ctx_make stores entry - 8. The window registers are flushed to the stack first.
.macro CTX_MAKE
    sub %o2, 8, %o2
    stx %o1, [%o0 + 8]
    stx %o2, [%o0 + 0]
.endm
.macro CTX_SAVE base
    flushw
    stx %o7, [\base + 0]
    stx %sp, [\base + 8]
    .set _o, 16
    .irp r, %l0, %l1, %l2, %l3, %l4, %l5, %l6, %l7, %i0, %i1, %i2, %i3, %i4, %i5, %i6, %i7
    stx \r, [\base + _o]
    .set _o, _o + 8
    .endr
.endm
.macro CTX_LOAD base
    ldx [\base + 0], %o7
    ldx [\base + 8], %sp
    .set _o, 16
    .irp r, %l0, %l1, %l2, %l3, %l4, %l5, %l6, %l7, %i0, %i1, %i2, %i3, %i4, %i5, %i6, %i7
    ldx [\base + _o], \r
    .set _o, _o + 8
    .endr
.endm

#ifdef UNIT_START
FUNC _start
    add %sp, 2047 + 128, %o0
    sub %sp, 192, %sp
    call vt_start_common
    nop
ENDF _start
#endif

#ifdef UNIT_ATOMICS
.macro RMW name, ld, cas, cc, op
    FUNC vt_atomic_\name
    \ld [%o0], %g1
1:  \op
    \cas [%o0], %g1, %g2
    cmp %g1, %g2
    bne,pt \cc, 1b
    mov %g2, %g1
    retl
    mov %g1, %o0
    ENDF vt_atomic_\name
.endm
RMW fetch_add32, lduw, cas, %icc, "add %g1, %o1, %g2"
RMW fetch_and32, lduw, cas, %icc, "and %g1, %o1, %g2"
RMW fetch_or32, lduw, cas, %icc, "or %g1, %o1, %g2"
RMW fetch_xor32, lduw, cas, %icc, "xor %g1, %o1, %g2"
RMW xchg32, lduw, cas, %icc, "mov %o1, %g2"
RMW fetch_add64, ldx, casx, %xcc, "add %g1, %o1, %g2"
RMW fetch_and64, ldx, casx, %xcc, "and %g1, %o1, %g2"
RMW fetch_or64, ldx, casx, %xcc, "or %g1, %o1, %g2"
RMW fetch_xor64, ldx, casx, %xcc, "xor %g1, %o1, %g2"
RMW xchg64, ldx, casx, %xcc, "mov %o1, %g2"
FUNC vt_atomic_cas32
    membar #StoreLoad | #StoreStore
    cas [%o0], %o1, %o2
    retl
    mov %o2, %o0
ENDF vt_atomic_cas32
FUNC vt_atomic_cas64
    membar #StoreLoad | #StoreStore
    casx [%o0], %o1, %o2
    retl
    mov %o2, %o0
ENDF vt_atomic_cas64
FUNC vt_atomic_load32
    membar #StoreLoad
    retl
    lduw [%o0], %o0
ENDF vt_atomic_load32
FUNC vt_atomic_load64
    membar #StoreLoad
    retl
    ldx [%o0], %o0
ENDF vt_atomic_load64
FUNC vt_atomic_store32
    stw %o1, [%o0]
    retl
    membar #StoreLoad
ENDF vt_atomic_store32
FUNC vt_atomic_store64
    stx %o1, [%o0]
    retl
    membar #StoreLoad
ENDF vt_atomic_store64
.macro FENCEFN name, kinds
    FUNC vt_fence_\name
    retl
    membar \kinds
    ENDF vt_fence_\name
.endm
FENCEFN acquire, "#LoadLoad | #LoadStore"
FENCEFN release, "#LoadStore | #StoreStore"
FENCEFN seq_cst, "#LoadLoad | #LoadStore | #StoreLoad | #StoreStore"
FENCEFN load, "#LoadLoad"
FENCEFN store, "#StoreStore"
FUNC vt_fence_relaxed
    retl
    nop
ENDF vt_fence_relaxed
FUNC vt_cpu_pause
    retl
    nop
ENDF vt_cpu_pause
FUNC vt_has_cx16
    retl
    mov 0, %o0
ENDF vt_has_cx16
#endif

#ifdef UNIT_JIT
// vt_jit_icache_flush(addr, size) : flush every doubleword of the range, then membar #Sync.
FUNC vt_jit_icache_flush
    add %o0, %o1, %o1
    andn %o0, 7, %o0
1:  flush %o0
    add %o0, 8, %o0
    cmp %o0, %o1
    blu,pt %xcc, 1b
    nop
    membar #Sync
    retl
    mov 0, %o0
ENDF vt_jit_icache_flush
#endif
