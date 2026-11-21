main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 5
movsxd rax, eax
mov [rbp-8], rax
mov eax, 1
movsx rax, ax
mov [rbp-16], rax
mov rax, [rbp-8]
movsx rax, ax
movsx rax, ax
mov [rbp-16], rax
mov rax, [rbp-16]
jmp epilogue
epilogue:
leave
ret
