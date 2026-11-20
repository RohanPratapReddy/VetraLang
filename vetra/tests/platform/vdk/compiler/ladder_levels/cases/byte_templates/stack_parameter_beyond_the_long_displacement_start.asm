f:
.bytes 55 48 89 e5 48 81 ec b0 00 00 00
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
mov rax, [rbp-176]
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
