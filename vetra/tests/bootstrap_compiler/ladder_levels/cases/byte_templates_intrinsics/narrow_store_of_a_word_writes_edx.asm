main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
push rax
mov eax, 5
mov rdx, rax
pop rax
mov dword ptr [rax], edx
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
