# =============================================================================
# x86_16.inc : macros for the real-mode x86_16 kit (BIOS boot sector). GNU as / llvm-mc, Intel syntax, .code16, 80386 instruction set allowed
# (the kit needs a 386 or later for 32-bit registers in the mode-switch helper; the boot sector itself is 8086 code).
# Seed convention "vtcall16" = cdecl: 16-bit stack words pushed right to left, caller pops, result ax (dx:ax for 32-bit), ax cx dx volatile,
# bx si di bp ds es ss preserved, ds = es = ss = 0 (flat 64 KiB addressing, linear == offset), direction flag clear.
# =============================================================================
.intel_syntax noprefix
.code16
.macro FUNC name
    .text
    .globl \name
    .balign 2
\name:
.endm
.macro LFUNC name
    .text
    .balign 2
\name:
.endm
.macro ENDF name
.endm
.macro VAR name, size, align=2
    .data
    .balign \align
    .globl \name
\name:
    .zero \size
.endm
.macro SECT_RODATA
    .section .rodata, "a", @progbits
.endm
.macro SECT_DATA
    .data
.endm
.macro FOOTER
    .section .note.GNU-stack, "", @progbits
.endm
# CALLn : push right to left, call, pop (16-bit words)
.macro CALL0 fn
    call \fn
.endm
.macro CALL1 fn, a0
    push \a0
    call \fn
    add sp, 2
.endm
.macro CALL2 fn, a0, a1
    push \a1
    push \a0
    call \fn
    add sp, 4
.endm
.macro CALL3 fn, a0, a1, a2
    push \a2
    push \a1
    push \a0
    call \fn
    add sp, 6
.endm
.macro CALL4 fn, a0, a1, a2, a3
    push \a3
    push \a2
    push \a1
    push \a0
    call \fn
    add sp, 8
.endm
# BIOS error convention: carry set = failure, ah = code. SYS_ERR turns it into a negative return.
.macro BIOS_FAIL_NEG
    jnc 9f
    movzx ax, ah
    neg ax
9:
.endm
# State block (16-bit fields) at vt_state.
.set VS_BOOT_DRIVE, 0
.set VS_HEAP, 2
.set VS_HEAP_END, 4
.set VS_ARGC, 6
.set VS_ARGV, 8
.set VS_TICKS_SEEN, 10
.set VS_SIZE, 32
.set BOOT_BASE, 0x7c00
.set LOAD_BASE, 0x7e00
.set ENOSYS16, 38
