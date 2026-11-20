# the panic stub: r8 = the NUL terminated message address (the jumping code left it in rax), r9 = its length by scan;
# write(2, "vetra: panic: ", 14) ; write(2, message, length) ; write(2, "\n", 1) ; exit_group(1)
mov r8, rax
xor r9d, r9d
1: cmp byte ptr [r8+r9], 0
je 2f
inc r9
jmp 1b
2:
mov edi, 2
lea rsi, [rip+msg_head]
mov edx, 14
mov eax, 1
syscall
mov edi, 2
mov rsi, r8
mov rdx, r9
mov eax, 1
syscall
mov edi, 2
lea rsi, [rip+msg_tail]
mov edx, 1
mov eax, 1
syscall
mov edi, 1
mov eax, 231
syscall
msg_head: .ascii "vetra: panic: "
msg_tail: .ascii "\n"
