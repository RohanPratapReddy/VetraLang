main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 300
movsxd rax, eax
jmp epilogue
epilogue:
leave
ret
