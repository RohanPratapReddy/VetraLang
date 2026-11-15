main:
.bytes 55 48 89 e5 48 81 ec 20 00 00 00
lea rdi, [rbp-16]
xor eax, eax
mov ecx, 2
rep stosq
lea rax, [rbp-16]
mov ecx, 1
mov [rax], ecx
mov eax, 3
push rax
lea rax, [rbp-16]
lea rax, [rax+8]
mov rcx, rax
pop rax
mov [rcx], rax
lea rax, [rbp-16]
mov [rbp-24], rax
mov rax, [rbp-24]
mov eax, dword ptr [rax]
.bytes 48 3d 01 00 00 00
jne arm2
mov rax, [rbp-24]
lea rax, [rax+8]
mov rax, qword ptr [rax]
mov [rbp-32], rax
mov rax, [rbp-32]
jmp epilogue_main
jmp mend
arm2:
mov eax, 0
jmp epilogue_main
mend:
mov eax, 1
jmp epilogue_main
epilogue_main:
leave
ret
