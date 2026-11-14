# the 93 byte prelude of every image: the start stub (24 bytes, calls main) and the trap stub (69 bytes) for the arithmetic traps
mov rdi, [rsp]
lea rsi, [rsp+8]
call main
mov rdi, rax
mov eax, 231
syscall
mov edi, 2
lea rsi, [rip+0x18]
mov edx, 33
mov eax, 1
syscall
mov edi, 1
mov eax, 231
syscall
.ascii "vetra: runtime trap (arithmetic)\n"
