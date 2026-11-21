f:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov [rbp-16], rdi
mov [rbp-8], rsi
mov [rbp-32], rdx
mov [rbp-24], rcx
mov rax, [rbp-16]
mov rdx, [rbp-8]
push rax
push rdx
mov rax, [rbp-32]
mov rdx, [rbp-24]
mov rcx, rdx
mov rdx, rax
pop rsi
pop rdi
call string_stub
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
lea rdi, [rbp-8]
xor eax, eax
mov ecx, 1
rep stosq
movabs rax, {STR+0}
jmp panic_stub
lea rax, [rbp-8]
push rax
mov eax, 1
.bytes 48 3d 04 00 00 00
jae bounds_stub
pop rcx
add rax, rcx
movzx eax, byte ptr [rax]
jmp epilogue_main
epilogue_main:
leave
ret
panic_stub:
.stub rt_panic
bounds_stub:
.stub rt_trap_bounds
string_stub:
.stub rt_str_eq
