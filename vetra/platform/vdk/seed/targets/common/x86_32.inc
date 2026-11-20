# =============================================================================
# x86_32.inc : shared macros for every x86_32 seed kit (GNU as / llvm-mc, Intel syntax, 32-bit, no mangling, absolute addressing: the images
# are linked at a fixed base with no relocation table). Seed-internal convention "vtcall32" = cdecl: args on the stack right to left,
# result eax (edx:eax for 64-bit), callee-saved ebx ebp esi edi, caller removes the args, esp 16-byte aligned at calls.
# The including file first includes target.inc (FMT_ELF or FMT_COFF, OS_*).
# =============================================================================
.intel_syntax noprefix

.macro FUNC name
    .text
    .globl \name
    .balign 16
.ifdef FMT_ELF
    .type \name, @function
.endif
.ifdef FMT_COFF
    .def \name
    .scl 2
    .type 32
    .endef
.endif
\name:
.endm
.macro LFUNC name
    .text
    .balign 16
\name:
.endm
.macro ENDF name
.ifdef FMT_ELF
    .size \name, . - \name
.endif
.endm
.macro SECT_RODATA
.ifdef FMT_ELF
    .section .rodata, "a", @progbits
.endif
.ifdef FMT_COFF
    .section .rdata, "dr"
.endif
.endm
.macro SECT_DATA
    .data
.endm
.macro VAR name, size, align=4
    .data
    .balign \align
    .globl \name
\name:
    .zero \size
.endm
.macro FOOTER
.ifdef FMT_ELF
    .section .note.GNU-stack, "", @progbits
.endif
.endm

# CALLn fn, args... : push right to left, call, remove (cdecl). n = number of arguments.
.macro CALL0 fn
    call \fn
.endm
.macro CALL1 fn, a0
    push \a0
    call \fn
    add esp, 4
.endm
.macro CALL2 fn, a0, a1
    push \a1
    push \a0
    call \fn
    add esp, 8
.endm
.macro CALL3 fn, a0, a1, a2
    push \a2
    push \a1
    push \a0
    call \fn
    add esp, 12
.endm
.macro CALL4 fn, a0, a1, a2, a3
    push \a3
    push \a2
    push \a1
    push \a0
    call \fn
    add esp, 16
.endm
.macro CALL5 fn, a0, a1, a2, a3, a4
    push \a4
    push \a3
    push \a2
    push \a1
    push \a0
    call \fn
    add esp, 20
.endm
.macro CALL6 fn, a0, a1, a2, a3, a4, a5
    push \a5
    push \a4
    push \a3
    push \a2
    push \a1
    push \a0
    call \fn
    add esp, 24
.endm

# State block vt_state (4-byte fields).
.set VS_ARGC, 0
.set VS_ARGV, 4
.set VS_ENVP, 8
.set VS_AUX, 12
.set VS_PAGE, 16
.set VS_SYSINFO, 20
.set VS_RANDOM, 24
.set VS_IMAGE, 28
.set VS_EXTRA, 32
.set VS_HEAP, 36
.set VS_TLS, 40
.set VS_SIZE, 64
