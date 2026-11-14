005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    eax,0x2000
006d  push   rax
006e  pop    rdi
006f  mov    rsi,rdi
0072  mov    eax,0x9
0077  xor    edi,edi
0079  mov    edx,0x3
007e  mov    r10d,0x22
0084  mov    r8,0xffffffffffffffff
008b  xor    r9d,r9d
008e  syscall
0090  mov    QWORD PTR [rbp-0x8],rax
0094  mov    rax,QWORD PTR [rbp-0x8]
0098  push   rax
0099  mov    eax,0x1000
009e  mov    rbx,rax
00a1  pop    rax
00a2  add    rax,rbx
00a5  push   rax
00a6  mov    eax,0x29
00ab  mov    rdx,rax
00ae  pop    rax
00af  mov    QWORD PTR [rax],rdx
00b2  mov    rax,QWORD PTR [rbp-0x8]
00b6  push   rax
00b7  mov    eax,0x1000
00bc  mov    rbx,rax
00bf  pop    rax
00c0  add    rax,rbx
00c3  mov    rax,QWORD PTR [rax]
00c6  push   rax
00c7  mov    eax,0x1
00cc  mov    rbx,rax
00cf  pop    rax
00d0  add    rax,rbx
00d3  jmp Ld8
00d8  leave
00d9  ret
