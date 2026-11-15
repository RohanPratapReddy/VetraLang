f:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov [rbp-16], rdi
mov [rbp-8], rsi
mov [rbp-24], rdx
mov rax, [rbp-24]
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
mov rax, [rbp-16]
mov rdx, [rbp-8]
push rax
push rdx
mov eax, 5
push rax
pop rdx
pop rsi
pop rdi
call f
jmp epilogue_main
epilogue_main:
leave
ret
