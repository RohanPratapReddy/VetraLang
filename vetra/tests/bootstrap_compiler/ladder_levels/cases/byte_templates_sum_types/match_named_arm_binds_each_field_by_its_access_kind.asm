f:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
mov [rbp-8], rdi
mov rax, [rbp-8]
mov [rbp-16], rax
mov rax, [rbp-16]
mov eax, dword ptr [rax]
.bytes 48 3d 02 00 00 00
jne arm2
mov rax, [rbp-16]
lea rax, [rax+8]
movsxd rax, dword ptr [rax]
mov [rbp-24], rax
mov rax, [rbp-16]
lea rax, [rax+12]
movsxd rax, dword ptr [rax]
mov [rbp-32], rax
mov rax, [rbp-32]
jmp epilogue_f
jmp mend
arm2:
mov eax, 0
jmp epilogue_f
mend:
mov eax, 1
jmp epilogue_f
epilogue_f:
leave
ret
main:
.bytes 55 48 89 e5 48 81 ec 00 00 00 00
mov eax, 0
jmp epilogue_main
epilogue_main:
leave
ret
