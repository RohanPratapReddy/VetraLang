marked:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 0
movsx rax, al
mov [rbp-8], rax
lea rax, [rbp-8]
push rax
mov eax, 1
mov rdx, rax
pop rax
mov [rax], dl
mov rax, [rbp-8]
movsx rax, al
jmp epilogue_marked
epilogue_marked:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 10 00 00 00
mov eax, 3
movsx rax, al
mov [rbp-8], rax
mov rax, [rbp-8]
jmp epilogue_main
epilogue_main:
leave
ret
