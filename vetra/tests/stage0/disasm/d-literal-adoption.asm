005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  movabs rax,0x9000000000000000
0072  mov    QWORD PTR [rbp-0x8],rax
0076  mov    eax,0x0
007b  mov    QWORD PTR [rbp-0x10],rax
007f  mov    eax,0x5
0084  push   rax
0085  mov    rax,QWORD PTR [rbp-0x8]
0089  mov    rbx,rax
008c  pop    rax
008d  cmp    rax,rbx
0090  setb   al
0093  movzx  eax,al
0096  test   rax,rax
0099  je Lb4
009f  mov    rax,QWORD PTR [rbp-0x10]
00a3  push   rax
00a4  mov    eax,0x1
00a9  mov    rbx,rax
00ac  pop    rax
00ad  add    rax,rbx
00b0  mov    QWORD PTR [rbp-0x10],rax
00b4  mov    rax,QWORD PTR [rbp-0x8]
00b8  push   rax
00b9  mov    eax,0x5
00be  mov    rbx,rax
00c1  pop    rax
00c2  cmp    rax,rbx
00c5  seta   al
00c8  movzx  eax,al
00cb  test   rax,rax
00ce  je Le9
00d4  mov    rax,QWORD PTR [rbp-0x10]
00d8  push   rax
00d9  mov    eax,0x2
00de  mov    rbx,rax
00e1  pop    rax
00e2  add    rax,rbx
00e5  mov    QWORD PTR [rbp-0x10],rax
00e9  mov    eax,0x7
00ee  push   rax
00ef  mov    rax,QWORD PTR [rbp-0x8]
00f3  mov    rbx,rax
00f6  pop    rax
00f7  test   rbx,rbx
00fa  je L18
0100  xor    edx,edx
0102  div    rbx
0105  push   rax
0106  mov    eax,0x0
010b  mov    rbx,rax
010e  pop    rax
010f  cmp    rax,rbx
0112  sete   al
0115  movzx  eax,al
0118  test   rax,rax
011b  je L136
0121  mov    rax,QWORD PTR [rbp-0x10]
0125  push   rax
0126  mov    eax,0x4
012b  mov    rbx,rax
012e  pop    rax
012f  add    rax,rbx
0132  mov    QWORD PTR [rbp-0x10],rax
0136  mov    rax,QWORD PTR [rbp-0x8]
013a  push   rax
013b  mov    eax,0x4
0140  mov    rbx,rax
0143  pop    rax
0144  mov    rcx,rbx
0147  shr    rax,cl
014a  push   rax
014b  movabs rax,0x900000000000000
0155  mov    rbx,rax
0158  pop    rax
0159  cmp    rax,rbx
015c  sete   al
015f  movzx  eax,al
0162  test   rax,rax
0165  je L180
016b  mov    rax,QWORD PTR [rbp-0x10]
016f  push   rax
0170  mov    eax,0x8
0175  mov    rbx,rax
0178  pop    rax
0179  add    rax,rbx
017c  mov    QWORD PTR [rbp-0x10],rax
0180  mov    eax,0x1
0185  push   rax
0186  mov    eax,0x2
018b  mov    rbx,rax
018e  pop    rax
018f  add    rax,rbx
0192  push   rax
0193  mov    rax,QWORD PTR [rbp-0x8]
0197  mov    rbx,rax
019a  pop    rax
019b  cmp    rax,rbx
019e  setb   al
01a1  movzx  eax,al
01a4  test   rax,rax
01a7  je L1c2
01ad  mov    rax,QWORD PTR [rbp-0x10]
01b1  push   rax
01b2  mov    eax,0x10
01b7  mov    rbx,rax
01ba  pop    rax
01bb  add    rax,rbx
01be  mov    QWORD PTR [rbp-0x10],rax
01c2  mov    rax,QWORD PTR [rbp-0x8]
01c6  push   rax
01c7  mov    eax,0xa
01cc  mov    rbx,rax
01cf  pop    rax
01d0  test   rbx,rbx
01d3  je L18
01d9  xor    edx,edx
01db  div    rbx
01de  mov    rax,rdx
01e1  push   rax
01e2  mov    eax,0x4
01e7  mov    rbx,rax
01ea  pop    rax
01eb  cmp    rax,rbx
01ee  sete   al
01f1  movzx  eax,al
01f4  test   rax,rax
01f7  je L212
01fd  mov    rax,QWORD PTR [rbp-0x10]
0201  push   rax
0202  mov    eax,0x20
0207  mov    rbx,rax
020a  pop    rax
020b  add    rax,rbx
020e  mov    QWORD PTR [rbp-0x10],rax
0212  mov    eax,0x1
0217  neg    rax
021a  push   rax
021b  mov    rax,QWORD PTR [rbp-0x8]
021f  mov    rbx,rax
0222  pop    rax
0223  cmp    rax,rbx
0226  setb   al
0229  movzx  eax,al
022c  test   rax,rax
022f  je L24a
0235  mov    rax,QWORD PTR [rbp-0x10]
0239  push   rax
023a  mov    eax,0x40
023f  mov    rbx,rax
0242  pop    rax
0243  add    rax,rbx
0246  mov    QWORD PTR [rbp-0x10],rax
024a  mov    rax,QWORD PTR [rbp-0x10]
024e  jmp L253
0253  leave
0254  ret
