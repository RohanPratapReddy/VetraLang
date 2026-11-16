main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
movsx rax, al
mov [rbp-8], rax
mov eax, 5
movsx rax, al
mov [rbp-16], rax
mov rax, [rbp-8]
push rax
mov rax, [rbp-16]
mov rbx, rax
pop rax
add rax, rbx
jmp epilogue_main
epilogue_main:
leave
ret
