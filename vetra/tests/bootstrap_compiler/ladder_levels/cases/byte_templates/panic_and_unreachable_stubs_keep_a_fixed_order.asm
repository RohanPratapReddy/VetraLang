main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
mov [rbp-8], rax
mov rax, [rbp-8]
test rax, rax
je if_end
jmp unreachable_stub
if_end:
movabs rax, {STR+0}
jmp panic_stub
mov eax, 0
jmp epilogue
epilogue:
leave
ret
panic_stub:
.stub rt_panic
unreachable_stub:
.stub rt_unreachable
