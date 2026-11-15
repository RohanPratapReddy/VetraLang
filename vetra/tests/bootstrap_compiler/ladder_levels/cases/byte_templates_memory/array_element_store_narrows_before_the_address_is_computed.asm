main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
mov eax, 9
movsxd rax, eax
push rax
lea rax, [rbp-16]
push rax
mov eax, 2
.bytes 48 3d 04 00 00 00
jae bounds_stub
.bytes 48 69 c0 04 00 00 00
pop rcx
add rax, rcx
mov rcx, rax
pop rax
mov [rcx], eax
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
bounds_stub:
.stub rt_trap_bounds
