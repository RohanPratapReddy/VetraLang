main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
movabs rax, {STR+0}
mov edx, 1
mov [rbp-16], rax
mov [rbp-8], rdx
lea rax, [rbp-16]
mov [rbp-24], rax
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
