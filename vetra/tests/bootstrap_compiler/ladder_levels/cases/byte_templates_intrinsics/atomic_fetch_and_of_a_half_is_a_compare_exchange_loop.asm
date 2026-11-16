main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
push rax
mov eax, 3
pop rcx
mov rdx, rax
movzx eax, word ptr [rcx]
.bytes 89 c6
.bytes 21 d6
.bytes 66 f0 0f b1 31
.bytes 75 f5
jmp epilogue_main
epilogue_main:
leave
ret
