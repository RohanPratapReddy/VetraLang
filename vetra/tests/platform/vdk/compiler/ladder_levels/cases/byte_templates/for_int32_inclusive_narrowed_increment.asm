main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
movsxd rax, eax
mov [rbp-8], rax
mov eax, 3
mov [rbp-16], rax
for_head:
mov rax, [rbp-8]
push rax
mov rax, [rbp-16]
mov rbx, rax
pop rax
cmp rax, rbx
setle al
movzx eax, al
test rax, rax
je for_exit
mov rax, [rbp-8]
push rax
mov rax, [rbp-16]
mov rbx, rax
pop rax
cmp rax, rbx
sete al
movzx eax, al
test rax, rax
jne for_exit
mov rax, [rbp-8]
push rax
mov eax, 1
mov rbx, rax
pop rax
add rax, rbx
movsxd rax, eax
mov [rbp-8], rax
jmp for_head
for_exit:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
