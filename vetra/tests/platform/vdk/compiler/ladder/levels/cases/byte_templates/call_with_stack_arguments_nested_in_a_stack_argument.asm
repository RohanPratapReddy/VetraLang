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
mov rax, [rbp-56]
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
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
sub rsp, 16
mov eax, 11
push rax
mov eax, 12
push rax
mov eax, 13
push rax
mov eax, 14
push rax
mov eax, 15
push rax
mov eax, 16
push rax
mov eax, 17
mov [rsp+0x30], rax
pop r9
pop r8
pop rcx
pop rdx
pop rsi
pop rdi
call f
add rsp, 16
mov [rsp+0x30], rax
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
