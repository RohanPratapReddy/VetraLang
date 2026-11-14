005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  movabs rax,0x7fffffffffffffff
0072  mov    QWORD PTR [rbp-0x8],rax
0076  mov    rax,QWORD PTR [rbp-0x8]
007a  push   rax
007b  mov    eax,0x1
0080  mov    rbx,rax
0083  pop    rax
0084  add    rax,rbx
0087  mov    QWORD PTR [rbp-0x10],rax
008b  mov    eax,0x0
0090  mov    QWORD PTR [rbp-0x18],rax
0094  mov    rax,QWORD PTR [rbp-0x10]
0098  push   rax
0099  mov    eax,0x0
009e  mov    rbx,rax
00a1  pop    rax
00a2  cmp    rax,rbx
00a5  setl   al
00a8  movzx  eax,al
00ab  test   rax,rax
00ae  je Lc9
00b4  mov    rax,QWORD PTR [rbp-0x18]
00b8  push   rax
00b9  mov    eax,0x1
00be  mov    rbx,rax
00c1  pop    rax
00c2  add    rax,rbx
00c5  mov    QWORD PTR [rbp-0x18],rax
00c9  mov    rax,QWORD PTR [rbp-0x10]
00cd  push   rax
00ce  mov    eax,0x1
00d3  mov    rbx,rax
00d6  pop    rax
00d7  sub    rax,rbx
00da  push   rax
00db  mov    rax,QWORD PTR [rbp-0x8]
00df  mov    rbx,rax
00e2  pop    rax
00e3  cmp    rax,rbx
00e6  sete   al
00e9  movzx  eax,al
00ec  test   rax,rax
00ef  je L10a
00f5  mov    rax,QWORD PTR [rbp-0x18]
00f9  push   rax
00fa  mov    eax,0x2
00ff  mov    rbx,rax
0102  pop    rax
0103  add    rax,rbx
0106  mov    QWORD PTR [rbp-0x18],rax
010a  mov    rax,QWORD PTR [rbp-0x10]
010e  push   rax
010f  mov    eax,0x2
0114  mov    rbx,rax
0117  pop    rax
0118  test   rbx,rbx
011b  je L18
0121  cmp    rbx,0xffffffffffffffff
0125  jne L13a
0127  movabs rcx,0x8000000000000000
0131  cmp    rax,rcx
0134  je L18
013a  cqo
013c  idiv   rbx
013f  test   rdx,rdx
0142  je L152
0144  mov    rcx,rdx
0147  xor    rcx,rbx
014a  jns L152
014c  dec    rax
014f  add    rdx,rbx
0152  push   rax
0153  movabs rax,0x4000000000000000
015d  neg    rax
0160  mov    rbx,rax
0163  pop    rax
0164  cmp    rax,rbx
0167  sete   al
016a  movzx  eax,al
016d  test   rax,rax
0170  je L18b
0176  mov    rax,QWORD PTR [rbp-0x18]
017a  push   rax
017b  mov    eax,0x4
0180  mov    rbx,rax
0183  pop    rax
0184  add    rax,rbx
0187  mov    QWORD PTR [rbp-0x18],rax
018b  mov    rax,QWORD PTR [rbp-0x10]
018f  push   rax
0190  mov    eax,0x3
0195  mov    rbx,rax
0198  pop    rax
0199  test   rbx,rbx
019c  je L18
01a2  cmp    rbx,0xffffffffffffffff
01a6  jne L1bb
01a8  movabs rcx,0x8000000000000000
01b2  cmp    rax,rcx
01b5  je L18
01bb  cqo
01bd  idiv   rbx
01c0  test   rdx,rdx
01c3  je L1d3
01c5  mov    rcx,rdx
01c8  xor    rcx,rbx
01cb  jns L1d3
01cd  dec    rax
01d0  add    rdx,rbx
01d3  mov    rax,rdx
01d6  push   rax
01d7  mov    eax,0x1
01dc  mov    rbx,rax
01df  pop    rax
01e0  cmp    rax,rbx
01e3  sete   al
01e6  movzx  eax,al
01e9  test   rax,rax
01ec  je L207
01f2  mov    rax,QWORD PTR [rbp-0x18]
01f6  push   rax
01f7  mov    eax,0x8
01fc  mov    rbx,rax
01ff  pop    rax
0200  add    rax,rbx
0203  mov    QWORD PTR [rbp-0x18],rax
0207  mov    rax,QWORD PTR [rbp-0x18]
020b  jmp L210
0210  leave
0211  ret
