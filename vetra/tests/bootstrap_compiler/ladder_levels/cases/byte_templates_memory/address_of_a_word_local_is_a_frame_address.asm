main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 1
mov [rbp-8], rax
lea rax, [rbp-8]
mov [rbp-16], rax
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
