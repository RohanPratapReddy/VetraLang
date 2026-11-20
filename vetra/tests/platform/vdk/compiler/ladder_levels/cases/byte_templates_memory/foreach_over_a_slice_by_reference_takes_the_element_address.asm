f:
.bytes 55 48 89 e5 48 81 ec 30 00 00 00
mov [rbp-16], rdi
mov [rbp-8], rsi
mov rax, [rbp-16]
mov rdx, [rbp-8]
mov [rbp-32], rax
mov rax, rdx
mov [rbp-40], rax
mov eax, 0
mov [rbp-48], rax
for_head:
mov rax, [rbp-48]
push rax
mov rax, [rbp-40]
mov rbx, rax
pop rax
cmp rax, rbx
setb al
movzx eax, al
test rax, rax
je for_exit
mov rax, [rbp-32]
push rax
mov rax, [rbp-48]
mov rbx, rax
pop rax
add rax, rbx
mov [rbp-24], rax
mov rax, [rbp-48]
push rax
mov eax, 1
mov rbx, rax
pop rax
add rax, rbx
mov [rbp-48], rax
jmp for_head
for_exit:
mov eax, 0
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
