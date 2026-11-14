005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  movabs rax,0x401340
0072  push   rax
0073  mov    eax,0x8
0078  mov    rbx,rax
007b  pop    rax
007c  add    rax,rbx
007f  mov    QWORD PTR [rbp-0x8],rax
0083  movabs rax,0x401340
008d  push   rax
008e  mov    eax,0x18
0093  mov    rbx,rax
0096  pop    rax
0097  add    rax,rbx
009a  mov    QWORD PTR [rbp-0x10],rax
009e  mov    eax,0x0
00a3  mov    QWORD PTR [rbp-0x18],rax
00a7  mov    rax,QWORD PTR [rbp-0x8]
00ab  push   rax
00ac  mov    rax,QWORD PTR [rbp-0x10]
00b0  mov    rbx,rax
00b3  pop    rax
00b4  sub    rax,rbx
00b7  push   rax
00b8  mov    eax,0x0
00bd  mov    rbx,rax
00c0  pop    rax
00c1  cmp    rax,rbx
00c4  setl   al
00c7  movzx  eax,al
00ca  test   rax,rax
00cd  je Le8
00d3  mov    rax,QWORD PTR [rbp-0x18]
00d7  push   rax
00d8  mov    eax,0x1
00dd  mov    rbx,rax
00e0  pop    rax
00e1  add    rax,rbx
00e4  mov    QWORD PTR [rbp-0x18],rax
00e8  mov    rax,QWORD PTR [rbp-0x10]
00ec  push   rax
00ed  mov    rax,QWORD PTR [rbp-0x8]
00f1  mov    rbx,rax
00f4  pop    rax
00f5  sub    rax,rbx
00f8  push   rax
00f9  mov    eax,0x0
00fe  mov    rbx,rax
0101  pop    rax
0102  cmp    rax,rbx
0105  setg   al
0108  movzx  eax,al
010b  test   rax,rax
010e  je L129
0114  mov    rax,QWORD PTR [rbp-0x18]
0118  push   rax
0119  mov    eax,0x2
011e  mov    rbx,rax
0121  pop    rax
0122  add    rax,rbx
0125  mov    QWORD PTR [rbp-0x18],rax
0129  mov    rax,QWORD PTR [rbp-0x8]
012d  push   rax
012e  mov    rax,QWORD PTR [rbp-0x10]
0132  mov    rbx,rax
0135  pop    rax
0136  sub    rax,rbx
0139  push   rax
013a  mov    eax,0x1
013f  mov    rbx,rax
0142  pop    rax
0143  mov    rcx,rbx
0146  sar    rax,cl
0149  push   rax
014a  mov    eax,0x8
014f  neg    rax
0152  mov    rbx,rax
0155  pop    rax
0156  cmp    rax,rbx
0159  sete   al
015c  movzx  eax,al
015f  test   rax,rax
0162  je L17d
0168  mov    rax,QWORD PTR [rbp-0x18]
016c  push   rax
016d  mov    eax,0x4
0172  mov    rbx,rax
0175  pop    rax
0176  add    rax,rbx
0179  mov    QWORD PTR [rbp-0x18],rax
017d  mov    rax,QWORD PTR [rbp-0x8]
0181  push   rax
0182  mov    rax,QWORD PTR [rbp-0x10]
0186  mov    rbx,rax
0189  pop    rax
018a  sub    rax,rbx
018d  push   rax
018e  mov    eax,0x2
0193  mov    rbx,rax
0196  pop    rax
0197  test   rbx,rbx
019a  je L18
01a0  cmp    rbx,0xffffffffffffffff
01a4  jne L1b9
01a6  movabs rcx,0x8000000000000000
01b0  cmp    rax,rcx
01b3  je L18
01b9  cqo
01bb  idiv   rbx
01be  test   rdx,rdx
01c1  je L1d1
01c3  mov    rcx,rdx
01c6  xor    rcx,rbx
01c9  jns L1d1
01cb  dec    rax
01ce  add    rdx,rbx
01d1  push   rax
01d2  mov    eax,0x8
01d7  neg    rax
01da  mov    rbx,rax
01dd  pop    rax
01de  cmp    rax,rbx
01e1  sete   al
01e4  movzx  eax,al
01e7  test   rax,rax
01ea  je L205
01f0  mov    rax,QWORD PTR [rbp-0x18]
01f4  push   rax
01f5  mov    eax,0x8
01fa  mov    rbx,rax
01fd  pop    rax
01fe  add    rax,rbx
0201  mov    QWORD PTR [rbp-0x18],rax
0205  mov    rax,QWORD PTR [rbp-0x8]
0209  push   rax
020a  mov    rax,QWORD PTR [rbp-0x10]
020e  mov    rbx,rax
0211  pop    rax
0212  cmp    rax,rbx
0215  setb   al
0218  movzx  eax,al
021b  test   rax,rax
021e  je L239
0224  mov    rax,QWORD PTR [rbp-0x18]
0228  push   rax
0229  mov    eax,0x10
022e  mov    rbx,rax
0231  pop    rax
0232  add    rax,rbx
0235  mov    QWORD PTR [rbp-0x18],rax
0239  mov    rax,QWORD PTR [rbp-0x10]
023d  push   rax
023e  mov    rax,QWORD PTR [rbp-0x8]
0242  mov    rbx,rax
0245  pop    rax
0246  sub    rax,rbx
0249  push   rax
024a  mov    eax,0x10
024f  mov    rbx,rax
0252  pop    rax
0253  cmp    rax,rbx
0256  sete   al
0259  movzx  eax,al
025c  test   rax,rax
025f  je L27a
0265  mov    rax,QWORD PTR [rbp-0x18]
0269  push   rax
026a  mov    eax,0x20
026f  mov    rbx,rax
0272  pop    rax
0273  add    rax,rbx
0276  mov    QWORD PTR [rbp-0x18],rax
027a  mov    rax,QWORD PTR [rbp-0x18]
027e  jmp L283
0283  leave
0284  ret
