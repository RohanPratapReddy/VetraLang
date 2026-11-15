f:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov [rbp-16], rdi
mov [rbp-8], rsi
mov rax, [rbp-16]
mov rdx, [rbp-8]
push rax
push rdx
movabs rax, {STR+0}
mov edx, 3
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
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
string_stub:
.stub rt_str_eq
