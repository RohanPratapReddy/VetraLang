f:
.bytes 55 48 89 e5 48 81 ec 30 00 00 00
mov [rbp-16], rdi
mov [rbp-8], rsi
mov [rbp-24], rdx
mov [rbp-32], rcx
mov rax, [rbp-16]
mov rdx, [rbp-8]
push rax
push rdx
mov rax, [rbp-24]
push rax
mov rax, [rbp-32]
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
mov [rbp-48], rax
mov [rbp-40], rdx
mov eax, 0
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
bounds_stub:
.stub rt_trap_bounds
