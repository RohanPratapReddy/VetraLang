main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
mov eax, 5
movzx eax, al
push rax
lea rax, [rbp-16]
mov rcx, rax
pop rax
mov [rcx], al
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
