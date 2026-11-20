// =============================================================================
// arm32.inc : shared macros for every arm32 and thumb seed kit (GNU as / llvm-mc unified syntax, ARMv7-A, VFPv3).
// The including file first includes the target's target.inc, which defines exactly one of FMT_ELF / FMT_COFF, one OS_* flag and, for the
// Windows kit, MODE_THUMB (the unix kits assemble in ARM state). Files marked "dual" use no conditional execution and no cbz/cbnz backwards
// so the same text assembles in both states.
// Internal calling convention of the seed ("vtcall") = AAPCS32: args r0-r3 then stack, result r0 (r1 second; 64-bit values in r0:r1 and in
// even/odd register pairs for arguments), callee-saved r4-r11, scratch r12 (ip), sp 8-byte aligned at every call.
// =============================================================================
.syntax unified
.ifndef FMT_COFF
    .arch armv7-a
    .fpu vfpv3
.endif
.ifdef MODE_THUMB
    .thumb
.else
    .arm
.endif

.macro FUNC name
    .text
    .globl \name
    .balign 4
.ifdef FMT_ELF
    .type \name, %function
.endif
.ifdef FMT_COFF
    .def \name
    .scl 2
    .type 32
    .endef
.endif
.ifdef MODE_THUMB
    .thumb_func
.endif
\name:
.endm

.macro LFUNC name
    .text
    .balign 4
.ifdef MODE_THUMB
    .thumb_func
.endif
\name:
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

// ADRS reg, sym : reg = absolute address of sym (static, non-PIE images).
.macro ADRS reg, sym
    movw \reg, :lower16:\sym
    movt \reg, :upper16:\sym
.endm

// LDG reg, sym : reg = 32-bit value stored at sym.
.macro LDG reg, sym
    ADRS \reg, \sym
    ldr \reg, [\reg]
.endm

// MOVC reg, imm32 : load any 32-bit constant.
.macro MOVC reg, imm
    movw \reg, #((\imm) & 0xffff)
.if (((\imm) >> 16) & 0xffff) != 0
    movt \reg, #(((\imm) >> 16) & 0xffff)
.endif
.endm

.macro ENTER
    push {r11, lr}
    mov r11, sp
.endm
.macro LEAVE
    pop {r11, lr}
.endm
// PUSH_CALLEE / POP_CALLEE : r4-r11 and lr (36 bytes) plus 4 bytes of padding keep sp 8-byte aligned.
.macro PUSH_CALLEE
    push {r4-r11, lr}
    sub sp, sp, #4
.endm
.macro POP_CALLEE
    add sp, sp, #4
    pop {r4-r11, lr}
.endm

// Process state block vt_state (same numbers as the x86_32 kit; all fields 4 bytes).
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

.set VT_EINVAL_COMMON, 22
.set VT_ENOMEM_COMMON, 12

.macro FOOTER
.ifdef FMT_ELF
    .section .note.GNU-stack, "", %progbits
.endif
.endm
