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
lock cmpxchg dword ptr [rcx], edx
mov eax, eax
jmp epilogue_main
epilogue_main:
leave
ret
