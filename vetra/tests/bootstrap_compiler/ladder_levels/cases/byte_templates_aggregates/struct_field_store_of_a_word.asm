main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
mov eax, 5
push rax
lea rax, [rbp-16]
lea rax, [rax+8]
mov rcx, rax
pop rax
mov [rcx], rax
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
