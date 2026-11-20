main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
push rax
mov eax, 3
pop rcx
mov rdx, rax
movzx eax, byte ptr [rcx]
.bytes 89 c6
.bytes 31 d6
.bytes f0 40 0f b0 31
.bytes 75 f5
jmp epilogue_main
epilogue_main:
leave
ret
