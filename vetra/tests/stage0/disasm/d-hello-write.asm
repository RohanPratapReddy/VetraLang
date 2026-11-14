005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x0
0068  mov    eax,0x1
006d  push   rax
006e  movabs rax,0x400150
0078  push   rax
0079  mov    eax,0xd
007e  push   rax
007f  pop    rdx
0080  pop    rsi
0081  pop    rdi
0082  mov    eax,0x1
0087  syscall
0089  mov    eax,0x0
008e  jmp L93
0093  leave
0094  ret
