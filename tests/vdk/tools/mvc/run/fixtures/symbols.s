/* routines and data written in assembly, under plain names, for the x86_64 symbol tests */
    .text
    .globl asm_twice
    .type asm_twice,@function
asm_twice:
    leaq (%rdi,%rdi), %rax
    ret
    .globl asm_calls_back
    .type asm_calls_back,@function
asm_calls_back:
    jmp mvc_answer
    .data
    .p2align 3
    .globl asm_table
    .type asm_table,@object
    .size asm_table, 16
asm_table:
    .quad 11, 31
    .section .note.GNU-stack,"",@progbits
