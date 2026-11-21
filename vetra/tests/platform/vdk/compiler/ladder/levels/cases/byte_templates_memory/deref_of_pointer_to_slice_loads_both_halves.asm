main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov eax, 0
mov [rbp-8], rax
mov rax, [rbp-8]
mov rdx, [rax+8]
mov rax, [rax]
mov [rbp-24], rax
mov [rbp-16], rdx
mov rax, [rbp-24]
mov rdx, [rbp-16]
mov rax, rdx
jmp epilogue_main
epilogue_main:
leave
ret
