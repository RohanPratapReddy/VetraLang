    .section .text.probe_first,"ax"
    .globl before
before:
    nop
    .zero 4092
    .section .text.probe,"ax"
    .globl probe
    .type probe, %function
probe:
    .reloc ., R_AARCH64_CALL26, before
    bl .
    .reloc ., R_AARCH64_JUMP26, after
    b .
    .reloc ., R_AARCH64_CONDBR19, before
    b.eq .
    .reloc ., R_AARCH64_TSTBR14, after
    tbz x3, #5, .
    .reloc ., R_AARCH64_LD_PREL_LO19, after
    ldr x1, .
    .reloc ., R_AARCH64_ADR_PREL_LO21, before
    adr x2, .
    adrp x4, far_data+8
    add x4, x4, :lo12:far_data+8
    ldr x5, [x4, :lo12:far_data+8]
    ldr w5, [x4, :lo12:far_data+4]
    ldrh w5, [x4, :lo12:far_data+2]
    ldrb w5, [x4, :lo12:far_data+1]
    ldr q5, [x4, :lo12:far_data+16]
    movz x6, #:abs_g1:far_data
    movk x6, #:abs_g0_nc:far_data
    .globl after
after:
    ret
    .size probe, . - probe
    .section .data.far,"aw"
    .globl far_data
    .p2align 4
far_data:
    .xword after
    .4byte after - .
    .2byte after - .
    .zero 40
