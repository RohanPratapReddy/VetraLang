main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rdi, [rbp-24]
xor eax, eax
mov ecx, 3
rep stosq
lea rax, [rbp-24]
lea rax, [rax+8]
lea rax, [rax+8]
mov rax, qword ptr [rax]
jmp epilogue_main
epilogue_main:
leave
ret
