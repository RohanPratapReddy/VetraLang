f:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov [rbp-8], rdi
mov rax, [rbp-8]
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
mov eax, 5
push rax
mov rax, [rbp-8]
mov r11, rax
pop rdi
sub rsp, 8
call r11
add rsp, 8
mov rbx, rax
pop rax
add rax, rbx
jmp epilogue_main
epilogue_main:
leave
ret
