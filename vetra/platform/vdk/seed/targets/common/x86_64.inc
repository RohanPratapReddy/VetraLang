# =============================================================================
# x86_64.inc : shared macros for every x86_64 seed kit (GNU as / llvm-mc, Intel syntax, no mangling, RIP-relative data).
# The including file first includes the target's target.inc, which defines exactly one of FMT_ELF / FMT_COFF / FMT_MACHO and one OS_* flag.
# Internal calling convention of the seed ("vtcall") on every x86_64 target = System V: args rdi rsi rdx rcx r8 r9, result rax (rdx second),
# callee-saved rbx rbp r12-r15, stack 16-byte aligned at each call. Windows entry points convert in abi.s / win64 stubs.
# =============================================================================
.intel_syntax noprefix

# FUNC name : start a global, 16-byte aligned function in the text section.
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
.ifdef OS_OPENBSD
    endbr64
.endif
.endm

# LFUNC name : same, but file-local (no .globl).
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

# Section selection that is legal for all three object formats.
.macro SECT_RODATA
.ifdef FMT_ELF
    .section .rodata, "a", @progbits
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

# VAR name,size[,align] : zero-initialised global in .data.
.macro VAR name, size, align=8
    .data
    .balign \align
    .globl \name
\name:
    .zero \size
.endm

# Callee-saved register save/restore for SysV (6 pushes: rsp keeps its 8 mod 16 parity change of 48 -> caller adds pad).
.macro PUSH_CALLEE
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
.endm
.macro POP_CALLEE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
.endm

# RIP-relative helpers.
.macro LEAS reg, sym
    lea \reg, [rip + \sym]
.endm

# Offsets of the process state block vt_state (defined in start.s of each target; all fields 8 bytes).
.set VS_ARGC,    0
.set VS_ARGV,    8
.set VS_ENVP,    16
.set VS_AUX,     24     # auxv (ELF), apple[] (Mach-O), PEB (Windows)
.set VS_PAGE,    32     # page size
.set VS_SYSINFO, 40     # vdso entry / ntdll base / commpage
.set VS_RANDOM,  48     # AT_RANDOM pointer (16 bytes) or 0
.set VS_IMAGE,   56     # image base (PE/Mach-O) or 0
.set VS_EXTRA,   64     # os specific (Windows: pointer to API slot table)
.set VS_HEAP,    72     # os specific heap/brk start
.set VS_TLS,     80     # os specific tls index/key
.set VS_SIZE,    128

# Error numbers the seed returns itself (negated). Per-OS numbering is in the target errno.inc where it differs.
.set VT_EINVAL_COMMON, 22
.set VT_ENOMEM_COMMON, 12

# FOOTER : last line of every .s file (marks the stack non-executable on ELF).
.macro FOOTER
.ifdef FMT_ELF
    .section .note.GNU-stack, "", @progbits
.endif
.endm
