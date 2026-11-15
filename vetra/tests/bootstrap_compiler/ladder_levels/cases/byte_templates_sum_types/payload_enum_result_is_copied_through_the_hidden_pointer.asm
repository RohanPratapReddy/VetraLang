h:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov [rbp-8], rdi
mov [rbp-16], rsi
lea rdi, [rbp-32]
xor eax, eax
mov ecx, 2
rep stosq
lea rax, [rbp-32]
mov ecx, 0
mov [rax], ecx
lea rax, [rbp-32]
mov rsi, rax
mov rdi, [rbp-8]
mov ecx, 16
rep movsb
mov rax, [rbp-8]
jmp epilogue_h
epilogue_h:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rax, [rbp-32]
push rax
mov eax, 5
push rax
pop rsi
pop rdi
call h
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
