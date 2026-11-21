main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
lea rax, [rbp-16]
lea rax, [rax+4]
movsxd rax, dword ptr [rax]
jmp epilogue_main
epilogue_main:
leave
ret
