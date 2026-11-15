f:
.bytes 55 48 89 e5 48 81 ec 40 00 00 00
mov [rbp-8], rdi
mov [rbp-16], rsi
mov [rbp-24], rdx
mov [rbp-32], rcx
mov [rbp-40], r8
mov [rbp-48], r9
mov rax, [rbp+16]
mov [rbp-64], rax
mov rax, [rbp+24]
mov [rbp-56], rax
mov rax, [rbp-64]
mov rdx, [rbp-56]
mov rax, rdx
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
movabs rax, {STR+0}
mov edx, 2
mov [rbp-16], rax
mov [rbp-8], rdx
sub rsp, 16
mov eax, 1
push rax
mov eax, 2
push rax
mov eax, 3
push rax
mov eax, 4
push rax
mov eax, 5
push rax
mov eax, 6
push rax
mov rax, [rbp-16]
mov rdx, [rbp-8]
mov [rsp+48], rax
mov [rsp+56], rdx
pop r9
pop r8
pop rcx
pop rdx
pop rsi
pop rdi
call f
add rsp, 16
jmp epilogue_main
epilogue_main:
leave
ret
