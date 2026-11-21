main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-8]
xor eax, eax
mov ecx, 1
rep stosq
lea rax, [rbp-8]
push rax
mov eax, 2
.bytes 48 3d 05 00 00 00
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
