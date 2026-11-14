005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    rax,QWORD PTR [rbp-0x8]
0070  movzx  eax,al
0073  mov    QWORD PTR [rbp-0x8],rax
0077  mov    rax,QWORD PTR [rbp-0x8]
007b  push   rax
007c  mov    eax,0x1
0081  mov    rbx,rax
0084  pop    rax
0085  add    rax,rbx
0088  movzx  eax,al
008b  jmp L90
0090  leave
0091  ret
0092  push   rbp
0093  mov    rbp,rsp
0096  sub    rsp,0x10
009d  mov    QWORD PTR [rbp-0x8],rdi
00a1  mov    rax,QWORD PTR [rbp-0x8]
00a5  test   rax,rax
00a8  setne  al
00ab  movzx  eax,al
00ae  jmp Lb3
00b3  leave
00b4  ret
00b5  push   rbp
00b6  mov    rbp,rsp
00b9  sub    rsp,0x30
00c0  mov    eax,0xff
00c5  movzx  eax,al
00c8  mov    QWORD PTR [rbp-0x8],rax
00cc  mov    rax,QWORD PTR [rbp-0x8]
00d0  push   rax
00d1  mov    eax,0x1
00d6  mov    rbx,rax
00d9  pop    rax
00da  add    rax,rbx
00dd  movzx  eax,al
00e0  mov    QWORD PTR [rbp-0x8],rax
00e4  mov    eax,0x12c
00e9  movzx  eax,al
00ec  mov    QWORD PTR [rbp-0x10],rax
00f0  mov    eax,0x0
00f5  movzx  eax,al
00f8  mov    QWORD PTR [rbp-0x18],rax
00fc  mov    rax,QWORD PTR [rbp-0x18]
0100  push   rax
0101  mov    eax,0x1
0106  mov    rbx,rax
0109  pop    rax
010a  sub    rax,rbx
010d  movzx  eax,al
0110  mov    QWORD PTR [rbp-0x18],rax
0114  mov    eax,0x5
0119  test   rax,rax
011c  setne  al
011f  movzx  eax,al
0122  mov    QWORD PTR [rbp-0x20],rax
0126  movabs rax,0x4013f0
0130  mov    QWORD PTR [rbp-0x28],rax
0134  mov    eax,0x1ff
0139  movzx  eax,al
013c  mov    rcx,rax
013f  mov    rax,QWORD PTR [rbp-0x28]
0143  mov    QWORD PTR [rax+0x0],rcx
0147  mov    eax,0x9
014c  test   rax,rax
014f  setne  al
0152  movzx  eax,al
0155  mov    rcx,rax
0158  mov    rax,QWORD PTR [rbp-0x28]
015c  mov    QWORD PTR [rax+0x8],rcx
0160  mov    eax,0x0
0165  mov    QWORD PTR [rbp-0x30],rax
0169  mov    rax,QWORD PTR [rbp-0x8]
016d  push   rax
016e  mov    eax,0x0
0173  mov    rbx,rax
0176  pop    rax
0177  cmp    rax,rbx
017a  sete   al
017d  movzx  eax,al
0180  test   rax,rax
0183  je L19e
0189  mov    rax,QWORD PTR [rbp-0x30]
018d  push   rax
018e  mov    eax,0x1
0193  mov    rbx,rax
0196  pop    rax
0197  add    rax,rbx
019a  mov    QWORD PTR [rbp-0x30],rax
019e  mov    rax,QWORD PTR [rbp-0x10]
01a2  push   rax
01a3  mov    eax,0x2c
01a8  mov    rbx,rax
01ab  pop    rax
01ac  cmp    rax,rbx
01af  sete   al
01b2  movzx  eax,al
01b5  test   rax,rax
01b8  je L1d3
01be  mov    rax,QWORD PTR [rbp-0x30]
01c2  push   rax
01c3  mov    eax,0x2
01c8  mov    rbx,rax
01cb  pop    rax
01cc  add    rax,rbx
01cf  mov    QWORD PTR [rbp-0x30],rax
01d3  mov    rax,QWORD PTR [rbp-0x18]
01d7  push   rax
01d8  mov    eax,0xff
01dd  mov    rbx,rax
01e0  pop    rax
01e1  cmp    rax,rbx
01e4  sete   al
01e7  movzx  eax,al
01ea  test   rax,rax
01ed  je L208
01f3  mov    rax,QWORD PTR [rbp-0x30]
01f7  push   rax
01f8  mov    eax,0x4
01fd  mov    rbx,rax
0200  pop    rax
0201  add    rax,rbx
0204  mov    QWORD PTR [rbp-0x30],rax
0208  mov    rax,QWORD PTR [rbp-0x20]
020c  push   rax
020d  mov    eax,0x1
0212  mov    rbx,rax
0215  pop    rax
0216  cmp    rax,rbx
0219  sete   al
021c  movzx  eax,al
021f  test   rax,rax
0222  je L23d
0228  mov    rax,QWORD PTR [rbp-0x30]
022c  push   rax
022d  mov    eax,0x8
0232  mov    rbx,rax
0235  pop    rax
0236  add    rax,rbx
0239  mov    QWORD PTR [rbp-0x30],rax
023d  mov    eax,0xff
0242  push   rax
0243  pop    rdi
0244  call L5d
0249  push   rax
024a  mov    eax,0x0
024f  mov    rbx,rax
0252  pop    rax
0253  cmp    rax,rbx
0256  sete   al
0259  movzx  eax,al
025c  test   rax,rax
025f  je L27a
0265  mov    rax,QWORD PTR [rbp-0x30]
0269  push   rax
026a  mov    eax,0x10
026f  mov    rbx,rax
0272  pop    rax
0273  add    rax,rbx
0276  mov    QWORD PTR [rbp-0x30],rax
027a  mov    eax,0x9
027f  push   rax
0280  pop    rdi
0281  call L92
0286  push   rax
0287  mov    eax,0x1
028c  mov    rbx,rax
028f  pop    rax
0290  cmp    rax,rbx
0293  sete   al
0296  movzx  eax,al
0299  test   rax,rax
029c  je L2b7
02a2  mov    rax,QWORD PTR [rbp-0x30]
02a6  push   rax
02a7  mov    eax,0x20
02ac  mov    rbx,rax
02af  pop    rax
02b0  add    rax,rbx
02b3  mov    QWORD PTR [rbp-0x30],rax
02b7  mov    rax,QWORD PTR [rbp-0x28]
02bb  mov    rax,QWORD PTR [rax+0x0]
02bf  push   rax
02c0  mov    eax,0xff
02c5  mov    rbx,rax
02c8  pop    rax
02c9  cmp    rax,rbx
02cc  sete   al
02cf  movzx  eax,al
02d2  test   rax,rax
02d5  je L2f0
02db  mov    rax,QWORD PTR [rbp-0x30]
02df  push   rax
02e0  mov    eax,0x40
02e5  mov    rbx,rax
02e8  pop    rax
02e9  add    rax,rbx
02ec  mov    QWORD PTR [rbp-0x30],rax
02f0  mov    rax,QWORD PTR [rbp-0x28]
02f4  mov    rax,QWORD PTR [rax+0x8]
02f8  push   rax
02f9  mov    eax,0x1
02fe  mov    rbx,rax
0301  pop    rax
0302  cmp    rax,rbx
0305  sete   al
0308  movzx  eax,al
030b  test   rax,rax
030e  je L329
0314  mov    rax,QWORD PTR [rbp-0x30]
0318  push   rax
0319  mov    eax,0x80
031e  mov    rbx,rax
0321  pop    rax
0322  add    rax,rbx
0325  mov    QWORD PTR [rbp-0x30],rax
0329  mov    rax,QWORD PTR [rbp-0x30]
032d  jmp L332
0332  leave
0333  ret
