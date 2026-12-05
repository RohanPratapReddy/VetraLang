    .syntax unified
    .thumb
    .section .text.probe,"ax",%progbits
    .globl probe
    .thumb_func
probe:
    bl far_x
    b.w far_x
    ldr r0, =far_data
    movw r1, #:lower16:far_data
    movt r1, #:upper16:far_data
    bx lr
    .ltorg
    .size probe, . - probe
    .section .text.zz,"ax",%progbits
    .globl far_x
    .thumb_func
far_x:
    bx lr
    .size far_x, . - far_x
    .section .data.far,"aw",%progbits
    .globl far_data
    .p2align 2
far_data:
    .4byte far_x
    .4byte far_x - .
    .2byte 7
