main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 39
push rax
pop rax
syscall
jmp epilogue_main
epilogue_main:
leave
ret
