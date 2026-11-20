// =============================================================================
// aarch64.inc : shared macros for every aarch64 seed kit (GNU as / llvm-mc syntax, no mangling, page-relative data addressing).
// The including file first includes the target's target.inc, which defines exactly one of FMT_ELF / FMT_COFF / FMT_MACHO and one OS_* flag.
// Internal calling convention of the seed ("vtcall") on every aarch64 target = AAPCS64: args x0-x7, result x0 (x1 second), callee-saved x19-x28
// plus x29 (frame) and x30 (link), sp 16-byte aligned at every call. x18 is the platform register (TEB on Windows, reserved on Apple and Android):
// the seed never reads or writes it outside the Windows start code. x16 / x17 are the intra-procedure scratch registers.
// =============================================================================

.macro FUNC name
    .text
    .globl \name
    .balign 16
.ifdef FMT_ELF
    .type \name, %function
.endif
.ifdef FMT_COFF
    .def \name
    .scl 2
    .type 32
    .endef
.endif
\name:
.ifdef OS_OPENBSD
    bti c
.endif
.endm

.macro LFUNC name
    .text
    .balign 16
\name:
.ifdef OS_OPENBSD
    bti c
.endif
.endm

.macro ENDF name
.ifdef FMT_ELF
    .size \name, . - \name
.endif
.endm

.macro SECT_RODATA
.ifdef FMT_ELF
    .section .rodata, "a", %progbits
.endif
.ifdef FMT_COFF
    .section .rdata, "dr"
.endif
.ifdef FMT_MACHO
    .section __TEXT, __const
.endif
.endm

.macro SECT_DATA
    .data
.endm

.macro VAR name, size, align=8
    .data
    .balign \align
    .globl \name
\name:
    .zero \size
.endm

// ADRS reg, sym : reg = address of sym (page + page offset; the three object formats spell the relocations differently).
.macro ADRS reg, sym
.ifdef FMT_MACHO
    adrp \reg, \sym@PAGE
    add \reg, \reg, \sym@PAGEOFF
.else
    adrp \reg, \sym
    add \reg, \reg, :lo12:\sym
.endif
.endm

// LDG reg, sym : reg = 64-bit value stored at sym (reg doubles as the address scratch).
.macro LDG reg, sym
    ADRS \reg, \sym
    ldr \reg, [\reg]
.endm

// MOVC reg, imm32 : load any 32-bit constant (also negative) into the 64-bit register.
.macro MOVC reg, imm
    movz \reg, #((\imm) & 0xffff)
.if (((\imm) >> 16) & 0xffff) != 0
    movk \reg, #(((\imm) >> 16) & 0xffff), lsl #16
.endif
.endm

// Frame helpers: save / restore the frame pair, and the callee-saved registers in pairs.
.macro ENTER
    stp x29, x30, [sp, #-16]!
    mov x29, sp
.endm
.macro LEAVE
    ldp x29, x30, [sp], #16
.endm
.macro PUSH_CALLEE
    stp x29, x30, [sp, #-96]!
    mov x29, sp
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x23, x24, [sp, #48]
    stp x25, x26, [sp, #64]
    stp x27, x28, [sp, #80]
.endm
.macro POP_CALLEE
    ldp x19, x20, [sp, #16]
    ldp x21, x22, [sp, #32]
    ldp x23, x24, [sp, #48]
    ldp x25, x26, [sp, #64]
    ldp x27, x28, [sp, #80]
    ldp x29, x30, [sp], #96
.endm

// Offsets of the process state block vt_state (defined in start.s of each target; all fields 8 bytes). Same numbers as the x86 kits.
.set VS_ARGC,    0
.set VS_ARGV,    8
.set VS_ENVP,    16
.set VS_AUX,     24     // auxv (ELF), apple[] (Mach-O), PEB (Windows)
.set VS_PAGE,    32     // page size
.set VS_SYSINFO, 40     // vdso entry / ntdll base / commpage
.set VS_RANDOM,  48     // AT_RANDOM pointer (16 bytes) or 0
.set VS_IMAGE,   56     // image base (PE/Mach-O) or 0
.set VS_EXTRA,   64     // os specific (Windows: pointer to API slot table)
.set VS_HEAP,    72     // os specific heap/brk start
.set VS_TLS,     80     // os specific tls index/key
.set VS_SIZE,    128

.set VT_EINVAL_COMMON, 22
.set VT_ENOMEM_COMMON, 12

.macro FOOTER
.ifdef FMT_ELF
    .section .note.GNU-stack, "", %progbits
.endif
.endm
