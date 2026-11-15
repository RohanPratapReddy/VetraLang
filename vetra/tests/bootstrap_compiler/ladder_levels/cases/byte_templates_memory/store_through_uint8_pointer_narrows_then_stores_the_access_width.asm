main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
mov [rbp-8], rax
mov eax, 1
movzx eax, al
push rax
mov rax, [rbp-8]
mov rcx, rax
pop rax
mov [rcx], al
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
