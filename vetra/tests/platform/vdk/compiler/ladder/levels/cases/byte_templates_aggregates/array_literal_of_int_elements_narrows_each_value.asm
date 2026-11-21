main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 1
rep stosq
mov eax, 1
movsxd rax, eax
push rax
lea rax, [rbp-16]
mov rcx, rax
pop rax
mov [rcx], eax
mov eax, 2
movsxd rax, eax
push rax
lea rax, [rbp-16]
lea rax, [rax+4]
mov rcx, rax
pop rax
mov [rcx], eax
lea rax, [rbp-16]
push rax
lea rax, [rbp-8]
mov rdi, rax
pop rsi
mov ecx, 8
rep movsb
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
