main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
push rax
mov eax, 3
pop rcx
lock xadd word ptr [rcx], ax
movzx eax, ax
jmp epilogue_main
epilogue_main:
leave
ret
