main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
head:
jmp head
jmp after
jmp head
after:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
