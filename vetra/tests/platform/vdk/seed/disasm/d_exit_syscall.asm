005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x0
0068  mov    eax,0x4d
006d  push   rax
006e  pop    rdi
006f  mov    eax,0xe7
0074  syscall
0076  mov    eax,0x0
007b  jmp L80
0080  leave
0081  ret
