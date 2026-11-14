main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
mov [rbp-8], rax
mov rax, [rbp-8]
.bytes 48 3d 01 00 00 00
je arm0
.bytes 48 3d 02 00 00 00
jl skip_a
.bytes 48 3d 04 00 00 00
jle arm1
skip_a:
.bytes 48 3d 09 00 00 00
je arm1
.bytes 48 3d 64 00 00 00
jl skip_b
cmp rax, 200
jle arm2
skip_b:
jmp else
arm0:
mov eax, 10
jmp epilogue
jmp end
arm1:
mov eax, 20
jmp epilogue
jmp end
arm2:
mov eax, 30
jmp epilogue
jmp end
else:
mov eax, 40
jmp epilogue
end:
mov eax, 0
jmp epilogue
epilogue:
leave
ret
