main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 1
mov [rbp-8], rax
mov rax, [rbp-8]
.bytes 48 3d 01 00 00 00
jne arm2
mov eax, 1
jmp epilogue_main
jmp mend
arm2:
mov rax, [rbp-8]
.bytes 48 3d 00 00 00 00
jne mend
mov eax, 0
jmp epilogue_main
mend:
mov eax, 5
jmp epilogue_main
epilogue_main:
leave
ret
