005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x30
0068  mov    eax,0x0
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x1
0076  test   rax,rax
0079  je L9c
007f  mov    eax,0xa
0084  mov    QWORD PTR [rbp-0x10],rax
0088  mov    rax,QWORD PTR [rbp-0x8]
008c  push   rax
008d  mov    rax,QWORD PTR [rbp-0x10]
0091  mov    rbx,rax
0094  pop    rax
0095  add    rax,rbx
0098  mov    QWORD PTR [rbp-0x8],rax
009c  mov    eax,0x1
00a1  test   rax,rax
00a4  je Lc7
00aa  mov    eax,0x14
00af  mov    QWORD PTR [rbp-0x18],rax
00b3  mov    rax,QWORD PTR [rbp-0x8]
00b7  push   rax
00b8  mov    rax,QWORD PTR [rbp-0x18]
00bc  mov    rbx,rax
00bf  pop    rax
00c0  add    rax,rbx
00c3  mov    QWORD PTR [rbp-0x8],rax
00c7  mov    rax,QWORD PTR [rbp-0x8]
00cb  push   rax
00cc  mov    eax,0x64
00d1  mov    rbx,rax
00d4  pop    rax
00d5  cmp    rax,rbx
00d8  setl   al
00db  movzx  eax,al
00de  test   rax,rax
00e1  je L109
00e7  mov    eax,0x5
00ec  mov    QWORD PTR [rbp-0x20],rax
00f0  mov    rax,QWORD PTR [rbp-0x8]
00f4  push   rax
00f5  mov    rax,QWORD PTR [rbp-0x20]
00f9  mov    rbx,rax
00fc  pop    rax
00fd  add    rax,rbx
0100  mov    QWORD PTR [rbp-0x8],rax
0104  jmp Lc7
0109  mov    eax,0x1
010e  mov    QWORD PTR [rbp-0x28],rax
0112  mov    rax,QWORD PTR [rbp-0x8]
0116  push   rax
0117  mov    rax,QWORD PTR [rbp-0x28]
011b  mov    rbx,rax
011e  pop    rax
011f  add    rax,rbx
0122  jmp L127
0127  leave
0128  ret
