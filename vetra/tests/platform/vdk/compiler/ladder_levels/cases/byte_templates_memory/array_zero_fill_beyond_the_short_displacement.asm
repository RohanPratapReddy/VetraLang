main:
.bytes 55 48 89 e5 48 81 ec a0 00 00 00
lea rdi, [rbp-160]
xor eax, eax
mov ecx, 20
rep stosq
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
