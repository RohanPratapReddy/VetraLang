f:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov [rbp-16], rdi
mov [rbp-8], rsi
mov [rbp-24], rdx
mov eax, 5
movzx eax, al
push rax
mov rax, [rbp-16]
mov rdx, [rbp-8]
push rax
push rdx
mov rax, [rbp-24]
pop rdx
cmp rax, rdx
jae bounds_stub
pop rcx
add rax, rcx
mov rcx, rax
pop rax
mov [rcx], al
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
