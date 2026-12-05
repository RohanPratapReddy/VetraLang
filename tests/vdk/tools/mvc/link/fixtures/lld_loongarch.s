    .section .text.probe_first,"ax"
    .globl before
before:
    nop
    .zero 4092
    .section .text.probe,"ax"
    .globl probe
    .type probe, @function
probe:
    .reloc ., R_LARCH_B26, before
    bl 0
    .reloc ., R_LARCH_B26, after
    b 0
    .reloc ., R_LARCH_B21, before
    beqz $a0, 0
    .reloc ., R_LARCH_B16, after
    beq $a0, $a1, 0
    pcalau12i $a2, %pc_hi20(far_data+8)
    addi.d $a2, $a2, %pc_lo12(far_data+8)
    lu12i.w $a3, %abs_hi20(far_data)
    ori $a3, $a3, %abs_lo12(far_data)
    lu32i.d $a3, %abs64_lo20(far_data)
    lu52i.d $a3, $a3, %abs64_hi12(far_data)
    .reloc ., R_LARCH_PCREL20_S2, after
    pcaddi $a4, 0
    .globl after
after:
    ret
    .size probe, . - probe
    .section .data.far,"aw"
    .globl far_data
    .p2align 4
far_data:
    .8byte after
    .4byte after - .
    .2byte after - before
