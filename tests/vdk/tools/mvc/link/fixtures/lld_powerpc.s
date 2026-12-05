    .section .text.probe,"ax",@progbits
    .globl probe
    .type probe, @function
probe:
    bl far
    b before
    beq cr0, far
    lis 3, far_data+0x7ffc@ha
    addi 3, 3, far_data+0x7ffc@l
    lis 4, far_data@h
    ori 4, 4, far_data@l
    .globl far
far:
    blr
    .size probe, . - probe
    .section .text.zz,"ax",@progbits
    .globl before
before:
    blr
    .section .data.far,"aw"
    .globl far_data
far_data:
    .4byte far+8
    .4byte far - .
    .2byte 7
