005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  movabs rax,0x4012f0
0072  push   rax
0073  mov    eax,0x10
0078  mov    rbx,rax
007b  pop    rax
007c  add    rax,rbx
007f  mov    QWORD PTR [rbp-0x8],rax
0083  movabs rax,0x4012f0
008d  push   rax
008e  mov    eax,0x30
0093  mov    rbx,rax
0096  pop    rax
0097  add    rax,rbx
009a  mov    QWORD PTR [rbp-0x10],rax
009e  movabs rax,0x4012f0
00a8  mov    QWORD PTR [rbp-0x18],rax
00ac  mov    eax,0x0
00b1  mov    QWORD PTR [rbp-0x20],rax
00b5  mov    rax,QWORD PTR [rbp-0x8]
00b9  push   rax
00ba  mov    rax,QWORD PTR [rbp-0x10]
00be  mov    rbx,rax
00c1  pop    rax
00c2  sub    rax,rbx
00c5  push   rax
00c6  mov    eax,0x0
00cb  mov    rbx,rax
00ce  pop    rax
00cf  cmp    rax,rbx
00d2  setl   al
00d5  movzx  eax,al
00d8  test   rax,rax
00db  je Lf6
00e1  mov    rax,QWORD PTR [rbp-0x20]
00e5  push   rax
00e6  mov    eax,0x1
00eb  mov    rbx,rax
00ee  pop    rax
00ef  add    rax,rbx
00f2  mov    QWORD PTR [rbp-0x20],rax
00f6  mov    rax,QWORD PTR [rbp-0x8]
00fa  push   rax
00fb  mov    rax,QWORD PTR [rbp-0x10]
00ff  mov    rbx,rax
0102  pop    rax
0103  sub    rax,rbx
0106  push   rax
0107  mov    eax,0x8
010c  mov    rbx,rax
010f  pop    rax
0110  test   rbx,rbx
0113  je L18
0119  cmp    rbx,0xffffffffffffffff
011d  jne L132
011f  movabs rcx,0x8000000000000000
0129  cmp    rax,rcx
012c  je L18
0132  cqo
0134  idiv   rbx
0137  test   rdx,rdx
013a  je L14a
013c  mov    rcx,rdx
013f  xor    rcx,rbx
0142  jns L14a
0144  dec    rax
0147  add    rdx,rbx
014a  push   rax
014b  mov    eax,0x4
0150  neg    rax
0153  mov    rbx,rax
0156  pop    rax
0157  cmp    rax,rbx
015a  sete   al
015d  movzx  eax,al
0160  test   rax,rax
0163  je L17e
0169  mov    rax,QWORD PTR [rbp-0x20]
016d  push   rax
016e  mov    eax,0x2
0173  mov    rbx,rax
0176  pop    rax
0177  add    rax,rbx
017a  mov    QWORD PTR [rbp-0x20],rax
017e  mov    rax,QWORD PTR [rbp-0x18]
0182  push   rax
0183  mov    rax,QWORD PTR [rbp-0x10]
0187  mov    rbx,rax
018a  pop    rax
018b  sub    rax,rbx
018e  push   rax
018f  mov    eax,0x0
0194  mov    rbx,rax
0197  pop    rax
0198  cmp    rax,rbx
019b  setl   al
019e  movzx  eax,al
01a1  test   rax,rax
01a4  je L1bf
01aa  mov    rax,QWORD PTR [rbp-0x20]
01ae  push   rax
01af  mov    eax,0x4
01b4  mov    rbx,rax
01b7  pop    rax
01b8  add    rax,rbx
01bb  mov    QWORD PTR [rbp-0x20],rax
01bf  mov    rax,QWORD PTR [rbp-0x8]
01c3  push   rax
01c4  mov    rax,QWORD PTR [rbp-0x18]
01c8  mov    rbx,rax
01cb  pop    rax
01cc  sub    rax,rbx
01cf  push   rax
01d0  mov    eax,0x0
01d5  mov    rbx,rax
01d8  pop    rax
01d9  cmp    rax,rbx
01dc  setg   al
01df  movzx  eax,al
01e2  test   rax,rax
01e5  je L200
01eb  mov    rax,QWORD PTR [rbp-0x20]
01ef  push   rax
01f0  mov    eax,0x8
01f5  mov    rbx,rax
01f8  pop    rax
01f9  add    rax,rbx
01fc  mov    QWORD PTR [rbp-0x20],rax
0200  mov    rax,QWORD PTR [rbp-0x8]
0204  push   rax
0205  mov    rax,QWORD PTR [rbp-0x10]
0209  mov    rbx,rax
020c  pop    rax
020d  cmp    rax,rbx
0210  setb   al
0213  movzx  eax,al
0216  test   rax,rax
0219  je L234
021f  mov    rax,QWORD PTR [rbp-0x20]
0223  push   rax
0224  mov    eax,0x10
0229  mov    rbx,rax
022c  pop    rax
022d  add    rax,rbx
0230  mov    QWORD PTR [rbp-0x20],rax
0234  mov    rax,QWORD PTR [rbp-0x20]
0238  jmp L23d
023d  leave
023e  ret
