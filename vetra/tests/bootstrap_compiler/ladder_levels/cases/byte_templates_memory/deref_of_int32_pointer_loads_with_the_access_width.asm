main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
mov [rbp-8], rax
mov rax, [rbp-8]
movsxd rax, dword ptr [rax]
jmp epilogue_main
epilogue_main:
leave
ret
