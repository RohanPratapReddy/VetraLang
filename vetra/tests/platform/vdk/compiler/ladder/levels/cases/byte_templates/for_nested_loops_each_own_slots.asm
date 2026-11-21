main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov eax, 0
mov [rbp-8], rax
mov eax, 2
mov [rbp-16], rax
for_head_outer:
mov rax, [rbp-8]
push rax
mov rax, [rbp-16]
mov rbx, rax
pop rax
cmp rax, rbx
setl al
movzx eax, al
test rax, rax
je for_exit_outer
mov eax, 0
mov [rbp-24], rax
mov eax, 3
mov [rbp-32], rax
for_head_inner:
mov rax, [rbp-24]
push rax
mov rax, [rbp-32]
mov rbx, rax
pop rax
cmp rax, rbx
setl al
movzx eax, al
test rax, rax
je for_exit_inner
mov rax, [rbp-24]
push rax
mov eax, 1
mov rbx, rax
pop rax
add rax, rbx

mov [rbp-24], rax
jmp for_head_inner
for_exit_inner:
mov rax, [rbp-8]
push rax
mov eax, 1
mov rbx, rax
pop rax
add rax, rbx

mov [rbp-8], rax
jmp for_head_outer
for_exit_outer:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
