# the bounds trap stub: write(2, "vetra: runtime trap (bounds)\n", 29) ; exit_group(1)
mov edi, 2
lea rsi, [rip+msg]
mov edx, 29
mov eax, 1
syscall
mov edi, 1
mov eax, 231
syscall
msg: .ascii "vetra: runtime trap (bounds)\n"
