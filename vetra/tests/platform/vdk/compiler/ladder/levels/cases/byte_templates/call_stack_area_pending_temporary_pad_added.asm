f:
.bytes 55 48 89 e5 48 81 ec 40 00 00 00
mov [rbp-8], rdi
mov [rbp-16], rsi
mov [rbp-24], rdx
mov [rbp-32], rcx
mov [rbp-40], r8
mov [rbp-48], r9
mov rax, [rbp+16]
mov [rbp-56], rax
mov rax, [rbp+24]
mov [rbp-64], rax
mov rax, [rbp-8]
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 1
push rax
sub rsp, 24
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
mov eax, 7
mov [rsp+48], rax
mov eax, 8
mov [rsp+56], rax
pop r9
pop r8
pop rcx
pop rdx
pop rsi
pop rdi
call f
add rsp, 24
mov rbx, rax
pop rax
add rax, rbx
jmp epilogue_main
epilogue_main:
leave
ret
