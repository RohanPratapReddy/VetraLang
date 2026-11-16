005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    rax,QWORD PTR [rbp-0x8]
0074  push   rax
0075  mov    rax,QWORD PTR [rbp-0x10]
0079  mov    rdx,rax
007c  pop    rax
007d  mov    QWORD PTR [rax],rdx
0080  xor    eax,eax
0082  leave
0083  ret
0084  push   rbp
0085  mov    rbp,rsp
0088  sub    rsp,0x10
008f  mov    eax,0x1
0094  mov    QWORD PTR [rbp-0x8],rax
0098  lea    rax,[rbp-0x8]
009c  push   rax
009d  mov    eax,0x29
00a2  push   rax
00a3  pop    rsi
00a4  pop    rdi
00a5  call L5d
00aa  mov    rax,QWORD PTR [rbp-0x8]
00ae  push   rax
00af  mov    eax,0x1
00b4  mov    rbx,rax
00b7  pop    rax
00b8  add    rax,rbx
00bb  jmp Lc0
00c0  leave
00c1  ret
