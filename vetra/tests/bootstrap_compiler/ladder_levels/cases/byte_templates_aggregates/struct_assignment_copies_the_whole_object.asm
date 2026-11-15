main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
lea rdi, [rbp-32]
xor eax, eax
mov ecx, 2
rep stosq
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
