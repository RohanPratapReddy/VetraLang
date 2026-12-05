    .section .text.probe,"ax"
    .globl probe
    .type probe, @function
probe:
    beq a0, a1, far_a
    jal ra, far_b
    c.beqz a0, far_a
    c.j far_b
    lui a2, %hi(far_data+0x7f0)
    addi a2, a2, %lo(far_data+0x7f0)
    sd a3, %lo(far_data+8)(a2)
1:  auipc a4, %pcrel_hi(far_data)
    ld a5, %pcrel_lo(1b)(a4)
    sd a5, %pcrel_lo(1b)(a4)
    call far_b
    .size probe, . - probe
    .section .text.far,"ax"
    .globl far_a
    .globl far_b
far_a:
    ret
    .zero 64
far_b:
    ret
    .section .data.far,"aw"
    .globl far_data
    .p2align 3
far_data:
    .8byte far_a
    .4byte far_b - .
    .2byte far_b - far_a
