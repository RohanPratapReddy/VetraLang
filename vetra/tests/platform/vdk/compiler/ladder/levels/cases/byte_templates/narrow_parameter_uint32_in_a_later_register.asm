f:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov [rbp-8], rdi
mov [rbp-16], rsi
mov rax, [rbp-16]
mov eax, eax
mov [rbp-16], rax
mov rax, [rbp-16]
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
