main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
rdtsc
shl rdx, 32
or rax, rdx
jmp epilogue_main
epilogue_main:
leave
ret
