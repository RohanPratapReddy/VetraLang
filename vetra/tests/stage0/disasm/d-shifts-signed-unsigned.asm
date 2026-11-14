005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0x40
006d  neg    rax
0070  mov    QWORD PTR [rbp-0x8],rax
0074  mov    rax,0xffffffffffffffc0
007b  mov    QWORD PTR [rbp-0x10],rax
007f  mov    eax,0x0
0084  mov    QWORD PTR [rbp-0x18],rax
0088  mov    rax,QWORD PTR [rbp-0x8]
008c  push   rax
008d  mov    eax,0x3
0092  mov    rbx,rax
0095  pop    rax
0096  mov    rcx,rbx
0099  sar    rax,cl
009c  push   rax
009d  mov    eax,0x8
00a2  neg    rax
00a5  mov    rbx,rax
00a8  pop    rax
00a9  cmp    rax,rbx
00ac  sete   al
00af  movzx  eax,al
00b2  test   rax,rax
00b5  je Ld0
00bb  mov    rax,QWORD PTR [rbp-0x18]
00bf  push   rax
00c0  mov    eax,0x1
00c5  mov    rbx,rax
00c8  pop    rax
00c9  add    rax,rbx
00cc  mov    QWORD PTR [rbp-0x18],rax
00d0  mov    rax,QWORD PTR [rbp-0x10]
00d4  push   rax
00d5  mov    eax,0x3c
00da  mov    rbx,rax
00dd  pop    rax
00de  mov    rcx,rbx
00e1  shr    rax,cl
00e4  push   rax
00e5  mov    eax,0xf
00ea  mov    rbx,rax
00ed  pop    rax
00ee  cmp    rax,rbx
00f1  sete   al
00f4  movzx  eax,al
00f7  test   rax,rax
00fa  je L115
0100  mov    rax,QWORD PTR [rbp-0x18]
0104  push   rax
0105  mov    eax,0x2
010a  mov    rbx,rax
010d  pop    rax
010e  add    rax,rbx
0111  mov    QWORD PTR [rbp-0x18],rax
0115  mov    eax,0x1
011a  push   rax
011b  mov    eax,0x3e
0120  mov    rbx,rax
0123  pop    rax
0124  mov    rcx,rbx
0127  shl    rax,cl
012a  push   rax
012b  mov    eax,0x0
0130  mov    rbx,rax
0133  pop    rax
0134  cmp    rax,rbx
0137  setg   al
013a  movzx  eax,al
013d  test   rax,rax
0140  je L15b
0146  mov    rax,QWORD PTR [rbp-0x18]
014a  push   rax
014b  mov    eax,0x4
0150  mov    rbx,rax
0153  pop    rax
0154  add    rax,rbx
0157  mov    QWORD PTR [rbp-0x18],rax
015b  mov    eax,0x1
0160  push   rax
0161  mov    eax,0x3f
0166  mov    rbx,rax
0169  pop    rax
016a  mov    rcx,rbx
016d  shl    rax,cl
0170  push   rax
0171  mov    eax,0x0
0176  mov    rbx,rax
0179  pop    rax
017a  cmp    rax,rbx
017d  setl   al
0180  movzx  eax,al
0183  test   rax,rax
0186  je L1a1
018c  mov    rax,QWORD PTR [rbp-0x18]
0190  push   rax
0191  mov    eax,0x8
0196  mov    rbx,rax
0199  pop    rax
019a  add    rax,rbx
019d  mov    QWORD PTR [rbp-0x18],rax
01a1  mov    rax,QWORD PTR [rbp-0x18]
01a5  jmp L1aa
01aa  leave
01ab  ret
