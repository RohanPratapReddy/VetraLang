    .set noreorder
    .section .text.probe,"ax",@progbits
    .globl probe
    .type probe, @function
probe:
    jal far
    nop
    j .Llocal
    nop
    lui $4, %hi(far_data+0x7ffc)
    addiu $4, $4, %lo(far_data+0x7ffc)
    lui $5, %hi(far_data+4)
    lw $6, %lo(far_data+4)($5)
    lui $7, %hi(local_data+8)
    lw $8, %lo(local_data+8)($7)
    .size probe, . - probe
    .section .text.probe_second,"ax",@progbits
.Llocal:
    nop
    .globl far
far:
    jr $31
    nop
    .section .data.far,"aw"
    .globl far_data
far_data:
    .4byte far+8
    .4byte .Llocal
    .space 32
local_data:
    .4byte local_data
    .2byte 5
