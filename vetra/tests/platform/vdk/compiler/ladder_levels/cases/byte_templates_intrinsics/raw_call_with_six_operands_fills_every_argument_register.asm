main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 9
push rax
mov eax, 0
push rax
mov eax, 4096
push rax
mov eax, 3
push rax
mov eax, 34
push rax
mov eax, 1
neg rax
push rax
mov eax, 0
push rax
pop r9
pop r8
pop r10
pop rdx
pop rsi
pop rdi
pop rax
syscall
jmp epilogue_main
epilogue_main:
leave
ret
