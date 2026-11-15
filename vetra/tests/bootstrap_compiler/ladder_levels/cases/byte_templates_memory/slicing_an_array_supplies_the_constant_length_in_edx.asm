main:
.bytes 55 48 89 e5 48 81 ec 30 00 00 00
lea rdi, [rbp-24]
xor eax, eax
mov ecx, 3
rep stosq
lea rax, [rbp-24]
mov edx, 6
push rax
push rdx
mov eax, 1
push rax
mov eax, 4
cmp rax, [rsp+8]
ja bounds_stub
pop rcx
cmp rcx, rax
ja bounds_stub
sub rax, rcx
mov rdx, rax
add rsp, 8
pop rax
.bytes 48 69 c9 04 00 00 00
add rax, rcx
mov [rbp-40], rax
mov [rbp-32], rdx
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
bounds_stub:
.stub rt_trap_bounds
