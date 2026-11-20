main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
push rax
mov eax, 3
pop rcx
mov rdx, rax
mov rax, qword ptr [rcx]
.bytes 48 89 c6
.bytes 48 21 d6
.bytes f0 48 0f b1 31
.bytes 75 f3
jmp epilogue_main
epilogue_main:
leave
ret
