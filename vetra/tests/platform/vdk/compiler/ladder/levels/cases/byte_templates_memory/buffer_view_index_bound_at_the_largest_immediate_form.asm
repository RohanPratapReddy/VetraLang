main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
mov [rbp-8], rax
.bytes 48 b8 90 11 40 00 00 00 00 00
push rax
mov rax, [rbp-8]
.bytes 48 3d ff ff ff 7f
jae bounds_stub
pop rcx
add rax, rcx
movzx eax, byte ptr [rax]
jmp epilogue_main
epilogue_main:
leave
ret
bounds_stub:
.stub rt_trap_bounds
