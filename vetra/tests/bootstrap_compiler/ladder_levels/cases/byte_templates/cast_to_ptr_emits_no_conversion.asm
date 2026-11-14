main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 4096
mov [rbp-8], rax
mov eax, 0
jmp epilogue
epilogue:
leave
ret
