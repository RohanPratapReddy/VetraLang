main:
.bytes 55 48 89 e5 48 81 ec 30 00 00 00
lea rdi, [rbp-48]
xor eax, eax
mov ecx, 3
rep stosq
mov eax, 7
lea rdi, [rbp-48]
mov ecx, 5
rep stosd
lea rax, [rbp-48]
push rax
lea rax, [rbp-24]
mov rdi, rax
pop rsi
mov ecx, 20
rep movsb
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
