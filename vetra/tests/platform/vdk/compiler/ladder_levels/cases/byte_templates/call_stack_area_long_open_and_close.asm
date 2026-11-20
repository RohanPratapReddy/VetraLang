f:
.bytes 55 48 89 e5 48 81 ec e0 00 00 00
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
mov rax, [rbp+32]
mov [rbp-72], rax
mov rax, [rbp+40]
mov [rbp-80], rax
mov rax, [rbp+48]
mov [rbp-88], rax
mov rax, [rbp+56]
mov [rbp-96], rax
mov rax, [rbp+64]
mov [rbp-104], rax
mov rax, [rbp+72]
mov [rbp-112], rax
mov rax, [rbp+80]
mov [rbp-120], rax
mov rax, [rbp+88]
mov [rbp-128], rax
mov rax, [rbp+96]
mov [rbp-136], rax
mov rax, [rbp+104]
mov [rbp-144], rax
mov rax, [rbp+112]
mov [rbp-152], rax
mov rax, [rbp+120]
mov [rbp-160], rax
mov rax, [rbp+128]
mov [rbp-168], rax
mov rax, [rbp+136]
mov [rbp-176], rax
mov rax, [rbp+144]
mov [rbp-184], rax
mov rax, [rbp+152]
mov [rbp-192], rax
mov rax, [rbp+160]
mov [rbp-200], rax
mov rax, [rbp+168]
mov [rbp-208], rax
mov rax, [rbp+176]
mov [rbp-216], rax
mov rax, [rbp-8]
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
sub rsp, 176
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
mov eax, 9
mov [rsp+64], rax
mov eax, 10
mov [rsp+72], rax
mov eax, 11
mov [rsp+80], rax
mov eax, 12
mov [rsp+88], rax
mov eax, 13
mov [rsp+96], rax
mov eax, 14
mov [rsp+104], rax
mov eax, 15
mov [rsp+112], rax
mov eax, 16
mov [rsp+120], rax
mov eax, 17
mov [rsp+128], rax
mov eax, 18
mov [rsp+136], rax
mov eax, 19
mov [rsp+144], rax
mov eax, 20
mov [rsp+152], rax
mov eax, 21
mov [rsp+160], rax
mov eax, 22
mov [rsp+168], rax
mov eax, 23
mov [rsp+176], rax
mov eax, 24
mov [rsp+184], rax
mov eax, 25
mov [rsp+192], rax
mov eax, 26
mov [rsp+200], rax
mov eax, 27
mov [rsp+208], rax
pop r9
pop r8
pop rcx
pop rdx
pop rsi
pop rdi
call f
add rsp, 176
jmp epilogue_main
epilogue_main:
leave
ret
