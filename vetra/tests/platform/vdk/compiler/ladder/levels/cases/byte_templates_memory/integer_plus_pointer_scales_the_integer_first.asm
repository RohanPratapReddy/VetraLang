main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
mov [rbp-8], rax
mov eax, 3
.bytes 48 69 c0 02 00 00 00
push rax
mov rax, [rbp-8]
mov rbx, rax
pop rax
add rax, rbx
mov [rbp-16], rax
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
