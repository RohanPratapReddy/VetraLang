005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0x1
006d  neg    rax
0070  mov    QWORD PTR [rbp-0x8],rax
0074  mov    rax,0xffffffffffffffff
007b  mov    QWORD PTR [rbp-0x10],rax
007f  mov    eax,0x0
0084  mov    QWORD PTR [rbp-0x18],rax
0088  mov    rax,QWORD PTR [rbp-0x8]
008c  push   rax
008d  mov    eax,0x0
0092  mov    rbx,rax
0095  pop    rax
0096  cmp    rax,rbx
0099  setl   al
009c  movzx  eax,al
009f  test   rax,rax
00a2  je Lbd
00a8  mov    rax,QWORD PTR [rbp-0x18]
00ac  push   rax
00ad  mov    eax,0x1
00b2  mov    rbx,rax
00b5  pop    rax
00b6  add    rax,rbx
00b9  mov    QWORD PTR [rbp-0x18],rax
00bd  mov    rax,QWORD PTR [rbp-0x10]
00c1  push   rax
00c2  mov    eax,0x0
00c7  mov    rbx,rax
00ca  pop    rax
00cb  cmp    rax,rbx
00ce  seta   al
00d1  movzx  eax,al
00d4  test   rax,rax
00d7  je Lf2
00dd  mov    rax,QWORD PTR [rbp-0x18]
00e1  push   rax
00e2  mov    eax,0x2
00e7  mov    rbx,rax
00ea  pop    rax
00eb  add    rax,rbx
00ee  mov    QWORD PTR [rbp-0x18],rax
00f2  mov    rax,QWORD PTR [rbp-0x8]
00f6  push   rax
00f7  mov    rax,QWORD PTR [rbp-0x10]
00fb  mov    rbx,rax
00fe  pop    rax
00ff  cmp    rax,rbx
0102  sete   al
0105  movzx  eax,al
0108  test   rax,rax
010b  je L126
0111  mov    rax,QWORD PTR [rbp-0x18]
0115  push   rax
0116  mov    eax,0x4
011b  mov    rbx,rax
011e  pop    rax
011f  add    rax,rbx
0122  mov    QWORD PTR [rbp-0x18],rax
0126  mov    rax,QWORD PTR [rbp-0x8]
012a  push   rax
012b  mov    eax,0x0
0130  mov    rbx,rax
0133  pop    rax
0134  cmp    rax,rbx
0137  setge  al
013a  movzx  eax,al
013d  test   rax,rax
0140  sete   al
0143  movzx  eax,al
0146  test   rax,rax
0149  je L164
014f  mov    rax,QWORD PTR [rbp-0x18]
0153  push   rax
0154  mov    eax,0x8
0159  mov    rbx,rax
015c  pop    rax
015d  add    rax,rbx
0160  mov    QWORD PTR [rbp-0x18],rax
0164  mov    rax,QWORD PTR [rbp-0x10]
0168  push   rax
0169  mov    eax,0x1
016e  mov    rbx,rax
0171  pop    rax
0172  cmp    rax,rbx
0175  setae  al
0178  movzx  eax,al
017b  test   rax,rax
017e  je L199
0184  mov    rax,QWORD PTR [rbp-0x18]
0188  push   rax
0189  mov    eax,0x10
018e  mov    rbx,rax
0191  pop    rax
0192  add    rax,rbx
0195  mov    QWORD PTR [rbp-0x18],rax
0199  mov    rax,QWORD PTR [rbp-0x18]
019d  jmp L1a2
01a2  leave
01a3  ret
