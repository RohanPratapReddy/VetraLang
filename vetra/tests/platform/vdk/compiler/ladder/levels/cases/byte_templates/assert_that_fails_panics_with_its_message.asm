main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 1
push rax
mov eax, 2
mov rbx, rax
pop rax
cmp rax, rbx
sete al
movzx eax, al
test rax, rax
jne skip
movabs rax, {STR+0}
jmp panic_stub
skip:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
panic_stub:
.stub rt_panic
