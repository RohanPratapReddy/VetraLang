fn_main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
lea rax, [rax+8]
mov rax, qword ptr [rax]
jmp epilogue_fn_main
epilogue_fn_main:
leave
ret
main:
mov rax, {BSS+0}
.bytes 48 b9 01 00 00 00 00 00 00 00
mov [rax], rcx
mov rax, {BSS+8}
.bytes 48 b9 02 00 00 00 00 00 00 00
mov [rax], rcx
jmp fn_main
