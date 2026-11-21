main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov eax, 5
mov [rbp-8], rax
mov eax, 0
mov [rbp-16], rax
mov rax, [rbp-8]
mov [rbp-24], rax
for_head:
mov rax, [rbp-16]
push rax
mov rax, [rbp-24]
mov rbx, rax
pop rax
cmp rax, rbx
setl al
movzx eax, al
test rax, rax
je for_exit
mov rax, [rbp-16]
push rax
mov eax, 1
mov rbx, rax
pop rax
add rax, rbx

mov [rbp-16], rax
jmp for_head
for_exit:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
