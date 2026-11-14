main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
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
setl al
movzx eax, al
test rax, rax
je for_exit
mov rax, [rbp-8]
.bytes 48 3d 01 00 00 00
je arm0
jmp end
arm0:
jmp next
jmp end
end:
next:
mov rax, [rbp-8]
push rax
mov eax, 1
mov rbx, rax
pop rax
add rax, rbx
mov [rbp-8], rax
jmp for_head
for_exit:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
