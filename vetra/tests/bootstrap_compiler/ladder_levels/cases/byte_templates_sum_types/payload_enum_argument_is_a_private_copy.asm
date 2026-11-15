g:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov [rbp-8], rdi
mov eax, 1
jmp epilogue_g
epilogue_g:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 30 00 00 00
lea rdi, [rbp-32]
xor eax, eax
mov ecx, 2
rep stosq
lea rax, [rbp-32]
mov ecx, 0
mov [rax], ecx
lea rax, [rbp-32]
push rax
lea rax, [rbp-16]
mov rdi, rax
pop rsi
mov ecx, 16
rep movsb
lea rax, [rbp-16]
push rax
lea rax, [rbp-48]
mov rdi, rax
pop rsi
mov ecx, 16
rep movsb
lea rax, [rbp-48]
push rax
pop rdi
call g
jmp epilogue_main
epilogue_main:
leave
ret
