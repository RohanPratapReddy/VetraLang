main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 4
push rax
mov eax, 8
mov rbx, rax
pop rax
add rax, rbx
jmp epilogue_main
epilogue_main:
leave
ret
