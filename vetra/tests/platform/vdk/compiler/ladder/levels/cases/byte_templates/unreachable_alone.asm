main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
jmp unreachable_stub
mov eax, 0
jmp epilogue
epilogue:
leave
ret
unreachable_stub:
.stub rt_unreachable
