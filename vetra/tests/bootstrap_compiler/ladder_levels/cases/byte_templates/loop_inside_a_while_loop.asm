main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
outer:
mov eax, 1
test rax, rax
je outer_after
inner:
jmp inner_after
jmp inner
inner_after:
jmp outer_after
jmp outer
outer_after:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
