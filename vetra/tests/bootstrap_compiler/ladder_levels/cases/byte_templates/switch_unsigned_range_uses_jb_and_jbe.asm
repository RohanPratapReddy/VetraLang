main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 15
mov [rbp-8], rax
mov rax, [rbp-8]
.bytes 48 3d 0a 00 00 00
jb next
.bytes 48 3d 14 00 00 00
jbe arm0
next:
jmp end
arm0:
mov eax, 10
jmp epilogue
jmp end
end:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
