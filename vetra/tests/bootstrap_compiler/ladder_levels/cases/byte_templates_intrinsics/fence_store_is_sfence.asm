main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
sfence
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
