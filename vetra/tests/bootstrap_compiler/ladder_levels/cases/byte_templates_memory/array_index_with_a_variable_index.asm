main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
mov [rbp-8], rax
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 1
rep stosq
lea rax, [rbp-16]
push rax
mov rax, [rbp-8]
.bytes 48 3d 04 00 00 00
jae bounds_stub
.bytes 48 69 c0 02 00 00 00
pop rcx
add rax, rcx
movsx rax, word ptr [rax]
jmp epilogue_main
epilogue_main:
leave
ret
bounds_stub:
.stub rt_trap_bounds
