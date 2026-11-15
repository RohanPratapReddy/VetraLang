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
xor eax, 1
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
string_stub:
.stub rt_str_eq
