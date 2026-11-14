f:
.bytes 55 48 89 e5 48 81 ec 40 00 00 00
mov [rbp-8], rdi
mov [rbp-16], rsi
mov [rbp-24], rdx
mov [rbp-32], rcx
mov [rbp-40], r8
mov [rbp-48], r9
mov rax, [rbp+16]
mov [rbp-56], rax
mov rax, [rbp+24]
mov [rbp-64], rax
mov rax, [rbp-64]
movsxd rax, eax
mov [rbp-64], rax
mov rax, [rbp-64]
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
