main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
mov [rbp-8], rax
mov rax, [rbp-8]
mov eax, 20
jmp epilogue
mov eax, 0
jmp epilogue
epilogue:
leave
ret
