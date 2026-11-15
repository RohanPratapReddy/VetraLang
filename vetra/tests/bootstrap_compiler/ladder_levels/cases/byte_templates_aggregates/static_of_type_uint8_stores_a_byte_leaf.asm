fn_main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov rax, {BSS+0}
movzx eax, byte ptr [rax]
jmp epilogue_fn_main
epilogue_fn_main:
leave
ret
main:
mov rax, {BSS+0}
.bytes 48 b9 07 00 00 00 00 00 00 00
mov [rax], cl
jmp fn_main
