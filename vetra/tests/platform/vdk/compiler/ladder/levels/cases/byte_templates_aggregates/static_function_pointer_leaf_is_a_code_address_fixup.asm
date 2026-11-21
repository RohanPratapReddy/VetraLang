f:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov [rbp-8], rdi
mov rax, [rbp-8]
jmp epilogue_f
epilogue_f:
leave
ret
fn_main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 5
push rax
mov rax, {BSS+0}
mov rax, qword ptr [rax]
mov r11, rax
pop rdi
call r11
jmp epilogue_fn_main
epilogue_fn_main:
leave
ret
main:
mov rax, {BSS+0}
mov rcx, {ADDR+f}
mov [rax], rcx
jmp fn_main
