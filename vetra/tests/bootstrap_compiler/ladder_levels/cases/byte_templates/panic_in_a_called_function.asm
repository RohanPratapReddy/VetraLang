f:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
movabs rax, {STR+0}
jmp panic_stub
mov eax, 0
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
call f
jmp epilogue_main
epilogue_main:
leave
ret
panic_stub:
.stub rt_panic
