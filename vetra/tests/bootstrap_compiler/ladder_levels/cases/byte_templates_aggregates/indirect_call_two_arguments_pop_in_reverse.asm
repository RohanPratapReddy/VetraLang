f:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov [rbp-8], rdi
mov [rbp-16], rsi
mov rax, [rbp-16]
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov rax, {ADDR+f}
mov [rbp-8], rax
mov eax, 1
push rax
mov eax, 2
push rax
mov rax, [rbp-8]
mov r11, rax
pop rsi
pop rdi
call r11
jmp epilogue_main
epilogue_main:
leave
ret
