main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-8]
xor eax, eax
mov ecx, 1
rep stosq
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
