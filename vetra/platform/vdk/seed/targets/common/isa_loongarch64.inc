// isa_loongarch64.inc : instruction layer of the loongarch64 kit. Syscalls: syscall 0, a7 = number, error = -errno in a0. Atomics: ll.w/sc.w and amo*_db.
#define WORD 8
#define ELF_IS64 1
#define A0 $a0
#define A1 $a1
#define A2 $a2
#define A3 $a3
#define A4 $a4
#define A5 $a5
#define T0 $t0
#define T1 $t1
#define T2 $t2
#define T3 $t3
#define S0 $s0
#define S1 $s1
#define S2 $s2
#define VST $s8
#define FRAME 64
#define SLOT0 0
#define SLOT(i) (SLOT0 + (i) * WORD)
#define PAGE_DEFAULT 16384
#define MAP_ANON 0x20
#define STDOUT_FD 1
#ifdef OS_LINUX
#define ENOSYS_VALUE 38
#else
#define ENOSYS_VALUE 78
#endif
#define ELF_DATA 1
#define ELF_MACHINE 258
#define ELF_FLAGS 0x43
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
    li.d \rd, \imm
.endm
.macro LA rd, sym
    la.local \rd, \sym
.endm
.macro MV rd, rs
    move \rd, \rs
.endm
.macro NEG rd, rs
    sub.d \rd, $zero, \rs
.endm
.macro ADDI rd, rs, imm
    addi.d \rd, \rs, \imm
.endm
.macro ADD rd, a, b
    add.d \rd, \a, \b
.endm
.macro SUB rd, a, b
    sub.d \rd, \a, \b
.endm
.macro AND rd, a, b
    and \rd, \a, \b
.endm
.macro LDP rd, off, base
    ld.d \rd, \base, \off
.endm
.macro STP rs, off, base
    st.d \rs, \base, \off
.endm
.macro LDW rd, off, base
    ld.wu \rd, \base, \off
.endm
.macro STW rs, off, base
    st.w \rs, \base, \off
.endm
.macro LDB rd, off, base
    ld.bu \rd, \base, \off
.endm
.macro STB rs, off, base
    st.b \rs, \base, \off
.endm
.macro STZB off, base
    st.b $zero, \base, \off
.endm
.macro STZW off, base
    st.w $zero, \base, \off
.endm
.macro STZP off, base
    st.d $zero, \base, \off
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
    bl \sym
.endm
.macro CALLR r
    jirl $ra, \r, 0
.endm
.macro RET
    ret
.endm
.macro ENTER
    addi.d $sp, $sp, -FRAME
    st.d $ra, $sp, SLOT(0)
    st.d $s0, $sp, SLOT(1)
    st.d $s1, $sp, SLOT(2)
    st.d $s2, $sp, SLOT(3)
    st.d $s8, $sp, SLOT(4)
.endm
.macro LEAVE
    ld.d $ra, $sp, SLOT(0)
    ld.d $s0, $sp, SLOT(1)
    ld.d $s1, $sp, SLOT(2)
    ld.d $s2, $sp, SLOT(3)
    ld.d $s8, $sp, SLOT(4)
    addi.d $sp, $sp, FRAME
.endm
.macro GETTP rd
    move \rd, $tp
.endm
.macro SETTP rs
    move $tp, \rs
.endm
.macro SYSNR nr
    li.w $a7, \nr
    syscall 0
.endm
.macro CTX_MAKE
    STP $a1, 1 * WORD, $a0
    STP $a2, 0, $a0
.endm
.macro CTX_SAVE base
    STP $ra, 0, \base
    STP $sp, WORD, \base
    .set _o, 2 * WORD
    .irp r, $s0, $s1, $s2, $s3, $s4, $s5, $s6, $s7, $s8, $fp
    STP \r, _o, \base
    .set _o, _o + WORD
    .endr
.endm
.macro CTX_LOAD base
    LDP $ra, 0, \base
    LDP $sp, WORD, \base
    .set _o, 2 * WORD
    .irp r, $s0, $s1, $s2, $s3, $s4, $s5, $s6, $s7, $s8, $fp
    LDP \r, _o, \base
    .set _o, _o + WORD
    .endr
.endm

#ifdef UNIT_START
FUNC _start
    move $a0, $sp
    addi.d $t0, $zero, -16
    and $sp, $sp, $t0
    bl vt_start_common
ENDF _start
#endif

#ifdef UNIT_ATOMICS
.macro AMOW name, insn
    FUNC vt_atomic_\name\()32
    \insn\().w $t0, $a1, $a0
    move $a0, $t0
    ret
    ENDF vt_atomic_\name\()32
    FUNC vt_atomic_\name\()64
    \insn\().d $t0, $a1, $a0
    move $a0, $t0
    ret
    ENDF vt_atomic_\name\()64
.endm
AMOW fetch_add, amadd_db
AMOW fetch_and, amand_db
AMOW fetch_or, amor_db
AMOW fetch_xor, amxor_db
AMOW xchg, amswap_db
FUNC vt_atomic_cas32
    addi.w $a1, $a1, 0
1:  ll.w $t0, $a0, 0
    bne $t0, $a1, 2f
    move $t1, $a2
    sc.w $t1, $a0, 0
    beqz $t1, 1b
2:  dbar 0
    move $a0, $t0
    ret
ENDF vt_atomic_cas32
FUNC vt_atomic_cas64
1:  ll.d $t0, $a0, 0
    bne $t0, $a1, 2f
    move $t1, $a2
    sc.d $t1, $a0, 0
    beqz $t1, 1b
2:  dbar 0
    move $a0, $t0
    ret
ENDF vt_atomic_cas64
FUNC vt_atomic_load32
    dbar 0
    ld.w $a0, $a0, 0
    dbar 0
    ret
ENDF vt_atomic_load32
FUNC vt_atomic_store32
    dbar 0
    st.w $a1, $a0, 0
    dbar 0
    ret
ENDF vt_atomic_store32
FUNC vt_atomic_load64
    dbar 0
    ld.d $a0, $a0, 0
    dbar 0
    ret
ENDF vt_atomic_load64
FUNC vt_atomic_store64
    dbar 0
    st.d $a1, $a0, 0
    dbar 0
    ret
ENDF vt_atomic_store64
.macro FENCEFN name
    FUNC vt_fence_\name
    dbar 0
    ret
    ENDF vt_fence_\name
.endm
FENCEFN acquire
FENCEFN release
FENCEFN seq_cst
FENCEFN load
FENCEFN store
FUNC vt_fence_relaxed
    ret
ENDF vt_fence_relaxed
FUNC vt_cpu_pause
    nop
    ret
ENDF vt_cpu_pause
FUNC vt_has_cx16
    li.w $a0, 0
    ret
ENDF vt_has_cx16
#endif

#ifdef UNIT_JIT
// vt_jit_icache_flush(addr, size) : data barrier then ibar (instruction barrier) on this core; the kernel keeps the other cores coherent on remote fence.
FUNC vt_jit_icache_flush
    dbar 0
    ibar 0
    li.w $a0, 0
    ret
ENDF vt_jit_icache_flush
#endif
