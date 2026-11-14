005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x30
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  movabs rax,0x340d631b7bdddcdb
007a  neg    rax
007d  mov    QWORD PTR [rbp-0x18],rax
0081  mov    eax,0x0
0086  mov    QWORD PTR [rbp-0x20],rax
008a  mov    rax,QWORD PTR [rbp-0x20]
008e  push   rax
008f  mov    rax,QWORD PTR [rbp-0x10]
0093  mov    rbx,rax
0096  pop    rax
0097  cmp    rax,rbx
009a  setl   al
009d  movzx  eax,al
00a0  test   rax,rax
00a3  je L101
00a9  mov    rax,QWORD PTR [rbp-0x8]
00ad  push   rax
00ae  mov    rax,QWORD PTR [rbp-0x20]
00b2  mov    rbx,rax
00b5  pop    rax
00b6  add    rax,rbx
00b9  movzx  eax,BYTE PTR [rax]
00bc  mov    QWORD PTR [rbp-0x28],rax
00c0  mov    rax,QWORD PTR [rbp-0x18]
00c4  push   rax
00c5  mov    rax,QWORD PTR [rbp-0x28]
00c9  mov    rbx,rax
00cc  pop    rax
00cd  xor    rax,rbx
00d0  push   rax
00d1  movabs rax,0x100000001b3
00db  mov    rbx,rax
00de  pop    rax
00df  imul   rax,rbx
00e3  mov    QWORD PTR [rbp-0x18],rax
00e7  mov    rax,QWORD PTR [rbp-0x20]
00eb  push   rax
00ec  mov    eax,0x1
00f1  mov    rbx,rax
00f4  pop    rax
00f5  add    rax,rbx
00f8  mov    QWORD PTR [rbp-0x20],rax
00fc  jmp L8a
0101  mov    rax,QWORD PTR [rbp-0x18]
0105  jmp L10a
010a  leave
010b  ret
010c  push   rbp
010d  mov    rbp,rsp
0110  sub    rsp,0x10
0117  movabs rax,0x400230
0121  push   rax
0122  mov    eax,0x1
0127  push   rax
0128  pop    rsi
0129  pop    rdi
012a  call L5d
012f  mov    QWORD PTR [rbp-0x8],rax
0133  mov    rax,QWORD PTR [rbp-0x8]
0137  push   rax
0138  movabs rax,0x509c23b379fe1374
0142  neg    rax
0145  mov    rbx,rax
0148  pop    rax
0149  cmp    rax,rbx
014c  sete   al
014f  movzx  eax,al
0152  test   rax,rax
0155  je L165
015b  mov    eax,0x0
0160  jmp L16f
0165  mov    eax,0x1
016a  jmp L16f
016f  leave
0170  ret
