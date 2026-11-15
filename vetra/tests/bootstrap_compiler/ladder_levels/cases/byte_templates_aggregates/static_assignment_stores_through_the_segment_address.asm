main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 5
push rax
mov rax, {BSS+0}
mov rcx, rax
pop rax
mov [rcx], rax
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
