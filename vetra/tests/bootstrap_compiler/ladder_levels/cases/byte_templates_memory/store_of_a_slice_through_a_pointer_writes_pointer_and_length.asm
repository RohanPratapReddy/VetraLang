main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov eax, 0
mov [rbp-8], rax
movabs rax, {STR+0}
mov edx, 2
mov [rbp-24], rax
mov [rbp-16], rdx
mov rax, [rbp-24]
mov rdx, [rbp-16]
push rax
push rdx
mov rax, [rbp-8]
mov rcx, rax
pop rdx
pop rax
mov [rcx], rax
mov [rcx+8], rdx
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
