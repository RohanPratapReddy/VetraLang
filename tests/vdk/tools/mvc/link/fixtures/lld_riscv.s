    .section .text.probe,"ax"
    .globl probe
    .type probe, @function
probe:
    beq a0, a1, far_a
    jal ra, far_b
    c.beqz a0, far_a
    c.bnez a5, probe_back
    c.j far_b
    c.jal far_a
    lui a2, %hi(far_data+0x7f0)
    addi a2, a2, %lo(far_data+0x7f0)
    sw a3, %lo(far_data+4)(a2)
1:  auipc a4, %pcrel_hi(far_data)
    lw a5, %pcrel_lo(1b)(a4)
    sw a5, %pcrel_lo(1b)(a4)
    call far_b
    .size probe, . - probe
    .section .text.far,"ax"
    .globl far_a
    .globl far_b
    .globl probe_back
probe_back:
    ret
far_a:
    ret
    .zero 64
far_b:
    ret
    .section .data.far,"aw"
    .globl far_data
    .p2align 2
far_data:
    .4byte far_a
    .4byte far_b - .
    .2byte far_b - far_a
    .byte far_b - far_a
