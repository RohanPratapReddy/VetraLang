main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
mov [rbp-8], rax
mov rax, [rbp-8]
.bytes 48 3d 03 00 00 00
je outer_arm
jmp outer_else
outer_arm:
mov rax, [rbp-8]
.bytes 48 3d 04 00 00 00
je inner_arm
jmp inner_else
inner_arm:
mov eax, 10
jmp epilogue
jmp inner_end
inner_else:
mov eax, 20
jmp epilogue
inner_end:
jmp outer_end
outer_else:
mov eax, 30
jmp epilogue
outer_end:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
