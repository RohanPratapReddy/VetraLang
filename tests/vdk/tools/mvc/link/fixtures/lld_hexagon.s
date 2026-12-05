    .section .text.probe,"ax",@progbits
    .globl probe
    .type probe, @function
probe:
    { call far }
    { jump before }
    { r1 = ##far_data+0x39 }
    { if (p0) jump:nt far }
    { call ##far }
    { r2.l = #lo(far_data+0x1234) ; r3.h = #hi(far_data) }
    .size probe, . - probe
    .p2align 4
    .globl far
far:
    { jumpr r31 }
    .section .text.zz,"ax",@progbits
    .globl before
before:
    { jumpr r31 }
    .section .data.far,"aw"
    .globl far_data
far_data:
    .4byte far+8
    .4byte far - .
    .2byte 7
