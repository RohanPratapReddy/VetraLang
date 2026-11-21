main:
.bytes 55 48 89 e5 48 81 ec 40 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
mov eax, 0
mov [rbp-24], rax
lea rax, [rbp-16]
mov edx, 3
mov [rbp-40], rax
mov rax, rdx
mov [rbp-48], rax
mov eax, 0
mov [rbp-56], rax
for_head:
mov rax, [rbp-56]
push rax
mov rax, [rbp-48]
mov rbx, rax
pop rax
cmp rax, rbx
setb al
movzx eax, al
test rax, rax
je for_exit
mov rax, [rbp-40]
push rax
mov rax, [rbp-56]
.bytes 48 69 c0 04 00 00 00
mov rbx, rax
pop rax
add rax, rbx
movsxd rax, dword ptr [rax]
mov [rbp-32], rax
mov rax, [rbp-24]
push rax
mov rax, [rbp-32]
mov rbx, rax
pop rax
add rax, rbx
mov [rbp-24], rax
mov rax, [rbp-56]
push rax
mov eax, 1
mov rbx, rax
pop rax
add rax, rbx
mov [rbp-56], rax
jmp for_head
for_exit:
mov rax, [rbp-24]
jmp epilogue_main
epilogue_main:
leave
ret
