main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rdi, [rbp-32]
xor eax, eax
mov ecx, 2
rep stosq
mov eax, 1
lea rdi, [rbp-32]
mov ecx, 9
rep stosb
lea rax, [rbp-32]
push rax
lea rax, [rbp-16]
mov rdi, rax
pop rsi
mov ecx, 9
rep movsb
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
