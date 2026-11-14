main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
mov [rbp-8], rax
mov rax, [rbp-8]
movabs rcx, 0x8000000000000000
cmp rax, rcx
je arm0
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
