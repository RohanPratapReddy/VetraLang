    .section .text.probe,"ax"
    .globl probe
    .type probe, @function
probe:
    call far_x
    jmp far_x
    movl $far_data, %eax
    movl far_data+4, %ecx
    ret
    .size probe, . - probe
    .section .text.zz,"ax"
    .globl far_x
    .type far_x, @function
far_x:
    ret
    .size far_x, . - far_x
    .section .data.far,"aw"
    .globl far_data
    .p2align 2
far_data:
    .long far_x
    .long far_x - .
    .word 7
