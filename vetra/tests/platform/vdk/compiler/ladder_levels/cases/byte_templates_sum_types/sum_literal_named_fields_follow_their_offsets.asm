main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rdi, [rbp-32]
xor eax, eax
mov ecx, 2
rep stosq
lea rax, [rbp-32]
mov ecx, 2
mov [rax], ecx
mov eax, 3
movsxd rax, eax
push rax
lea rax, [rbp-32]
lea rax, [rax+8]
mov rcx, rax
pop rax
mov [rcx], eax
mov eax, 4
movsxd rax, eax
push rax
lea rax, [rbp-32]
lea rax, [rax+12]
mov rcx, rax
pop rax
mov [rcx], eax
lea rax, [rbp-32]
push rax
lea rax, [rbp-16]
mov rdi, rax
pop rsi
mov ecx, 16
rep movsb
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
