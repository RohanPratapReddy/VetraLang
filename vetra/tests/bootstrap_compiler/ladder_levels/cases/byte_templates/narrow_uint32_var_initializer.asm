main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 4000000000
mov eax, eax
mov [rbp-8], rax
mov rax, [rbp-8]
jmp epilogue
epilogue:
leave
ret
