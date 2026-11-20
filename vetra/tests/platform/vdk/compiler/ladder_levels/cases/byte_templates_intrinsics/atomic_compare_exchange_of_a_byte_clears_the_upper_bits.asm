main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
push rax
mov eax, 1
push rax
mov eax, 2
mov rdx, rax
pop rax
pop rcx
lock cmpxchg byte ptr [rcx], dl
movzx eax, al
jmp epilogue_main
epilogue_main:
leave
ret
