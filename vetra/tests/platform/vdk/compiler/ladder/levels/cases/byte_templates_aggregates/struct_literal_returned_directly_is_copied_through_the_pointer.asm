h:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov [rbp-8], rdi
lea rdi, [rbp-24]
xor eax, eax
mov ecx, 2
rep stosq
mov eax, 1
push rax
lea rax, [rbp-24]
mov rcx, rax
pop rax
mov [rcx], rax
mov eax, 2
push rax
lea rax, [rbp-24]
lea rax, [rax+8]
mov rcx, rax
pop rax
mov [rcx], rax
lea rax, [rbp-24]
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
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
