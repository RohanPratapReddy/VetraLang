main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 1
push rax
mov eax, 1
push rax
mov rax, {BSS+0}
push rax
mov eax, 2
push rax
pop rdx
pop rsi
pop rdi
pop rax
syscall
jmp epilogue_main
epilogue_main:
leave
ret
