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
lock cmpxchg qword ptr [rcx], rdx
sete al
movzx eax, al
test rax, rax
.bytes 0f 84 0a 00 00 00
mov eax, 1
jmp epilogue_main
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
