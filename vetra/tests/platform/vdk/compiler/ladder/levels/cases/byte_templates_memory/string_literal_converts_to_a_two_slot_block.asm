main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
movabs rax, {STR+0}
mov edx, 2
mov [rbp-16], rax
mov [rbp-8], rdx
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
