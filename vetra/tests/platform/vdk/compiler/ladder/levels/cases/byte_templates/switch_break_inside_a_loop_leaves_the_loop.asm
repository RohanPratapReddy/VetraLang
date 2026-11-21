main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
mov [rbp-8], rax
head:
mov rax, [rbp-8]
.bytes 48 3d 03 00 00 00
je arm0
jmp end
arm0:
jmp loop_exit
jmp end
end:
jmp head
loop_exit:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
