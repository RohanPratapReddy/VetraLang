g:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov [rbp-8], rdi
mov [rbp-16], rsi
mov rax, [rbp-16]
jmp epilogue_g
epilogue_g:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
lea rax, [rbp-16]
push rax
lea rax, [rbp-32]
mov rdi, rax
pop rsi
mov ecx, 16
rep movsb
lea rax, [rbp-32]
push rax
mov eax, 3
push rax
pop rsi
pop rdi
call g
jmp epilogue_main
epilogue_main:
leave
ret
