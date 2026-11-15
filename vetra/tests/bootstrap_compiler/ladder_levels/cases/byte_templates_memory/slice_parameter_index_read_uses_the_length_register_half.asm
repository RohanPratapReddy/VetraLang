f:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov [rbp-16], rdi
mov [rbp-8], rsi
mov [rbp-24], rdx
mov rax, [rbp-16]
mov rdx, [rbp-8]
push rax
push rdx
mov rax, [rbp-24]
pop rdx
cmp rax, rdx
jae bounds_stub
.bytes 48 69 c0 04 00 00 00
pop rcx
add rax, rcx
movsxd rax, dword ptr [rax]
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
