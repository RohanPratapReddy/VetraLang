main:
.bytes 55 48 89 e5 48 81 ec 30 00 00 00
lea rdi, [rbp-48]
xor eax, eax
mov ecx, 3
rep stosq
lea rax, [rbp-48]
mov ecx, 0
mov [rax], ecx
mov eax, 1
movsx rax, al
push rax
lea rax, [rbp-48]
lea rax, [rax+8]
mov rcx, rax
pop rax
mov [rcx], al
mov eax, 2
push rax
lea rax, [rbp-48]
lea rax, [rax+16]
mov rcx, rax
pop rax
mov [rcx], rax
lea rax, [rbp-48]
push rax
lea rax, [rbp-24]
mov rdi, rax
pop rsi
mov ecx, 24
rep movsb
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
