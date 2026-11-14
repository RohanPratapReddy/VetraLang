main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
mov [rbp-8], rax
mov rax, [rbp-8]
.bytes 48 3d 01 00 00 00
je arm0
jmp else
arm0:
mov eax, 10
jmp epilogue
jmp end
else:
mov eax, 20
jmp epilogue
end:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
