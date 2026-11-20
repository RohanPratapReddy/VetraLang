main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rdi, [rbp-24]
xor eax, eax
mov ecx, 3
rep stosq
lea rax, [rbp-24]
push rax
mov eax, 2
.bytes 48 3d 03 00 00 00
jae bounds_stub
.bytes 48 69 c0 08 00 00 00
pop rcx
add rax, rcx
mov rax, qword ptr [rax]
jmp epilogue_main
epilogue_main:
leave
ret
bounds_stub:
.stub rt_trap_bounds
