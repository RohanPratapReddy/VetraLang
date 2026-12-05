; the names that assembler_forms.asm takes from another object
        .globl far
        .globl outside
        .globl outside_short
        .section .text.far,"ax"
far:    ret
outside:
        ret
        .section .text.short,"ax"
outside_short:
        ret
