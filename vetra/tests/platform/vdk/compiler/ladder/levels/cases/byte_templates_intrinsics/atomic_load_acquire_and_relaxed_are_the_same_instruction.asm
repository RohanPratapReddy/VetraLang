main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
mov eax, dword ptr [rax]
push rax
mov rax, {BSS+0}
mov eax, dword ptr [rax]
mov rbx, rax
pop rax
add rax, rbx
jmp epilogue_main
epilogue_main:
leave
ret
