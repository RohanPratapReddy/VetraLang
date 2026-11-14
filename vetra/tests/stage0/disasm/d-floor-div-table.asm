005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    QWORD PTR [rbp-0x18],rdx
0074  mov    QWORD PTR [rbp-0x20],rcx
0078  mov    rax,QWORD PTR [rbp-0x8]
007c  push   rax
007d  mov    rax,QWORD PTR [rbp-0x10]
0081  mov    rbx,rax
0084  pop    rax
0085  test   rbx,rbx
0088  je L18
008e  cmp    rbx,0xffffffffffffffff
0092  jne La7
0094  movabs rcx,0x8000000000000000
009e  cmp    rax,rcx
00a1  je L18
00a7  cqo
00a9  idiv   rbx
00ac  test   rdx,rdx
00af  je Lbf
00b1  mov    rcx,rdx
00b4  xor    rcx,rbx
00b7  jns Lbf
00b9  dec    rax
00bc  add    rdx,rbx
00bf  push   rax
00c0  mov    rax,QWORD PTR [rbp-0x18]
00c4  mov    rbx,rax
00c7  pop    rax
00c8  cmp    rax,rbx
00cb  setne  al
00ce  movzx  eax,al
00d1  test   rax,rax
00d4  je Le4
00da  mov    eax,0x1
00df  jmp L15d
00e4  mov    rax,QWORD PTR [rbp-0x8]
00e8  push   rax
00e9  mov    rax,QWORD PTR [rbp-0x10]
00ed  mov    rbx,rax
00f0  pop    rax
00f1  test   rbx,rbx
00f4  je L18
00fa  cmp    rbx,0xffffffffffffffff
00fe  jne L113
0100  movabs rcx,0x8000000000000000
010a  cmp    rax,rcx
010d  je L18
0113  cqo
0115  idiv   rbx
0118  test   rdx,rdx
011b  je L12b
011d  mov    rcx,rdx
0120  xor    rcx,rbx
0123  jns L12b
0125  dec    rax
0128  add    rdx,rbx
012b  mov    rax,rdx
012e  push   rax
012f  mov    rax,QWORD PTR [rbp-0x20]
0133  mov    rbx,rax
0136  pop    rax
0137  cmp    rax,rbx
013a  setne  al
013d  movzx  eax,al
0140  test   rax,rax
0143  je L153
0149  mov    eax,0x2
014e  jmp L15d
0153  mov    eax,0x0
0158  jmp L15d
015d  leave
015e  ret
015f  push   rbp
0160  mov    rbp,rsp
0163  sub    rsp,0x10
016a  mov    eax,0x0
016f  mov    QWORD PTR [rbp-0x8],rax
0173  mov    rax,QWORD PTR [rbp-0x8]
0177  push   rax
0178  mov    eax,0x7
017d  push   rax
017e  mov    eax,0x2
0183  push   rax
0184  mov    eax,0x3
0189  push   rax
018a  mov    eax,0x1
018f  push   rax
0190  pop    rcx
0191  pop    rdx
0192  pop    rsi
0193  pop    rdi
0194  sub    rsp,0x8
0198  call L5d
019d  add    rsp,0x8
01a1  mov    rbx,rax
01a4  pop    rax
01a5  add    rax,rbx
01a8  mov    QWORD PTR [rbp-0x8],rax
01ac  mov    rax,QWORD PTR [rbp-0x8]
01b0  push   rax
01b1  mov    eax,0x7
01b6  neg    rax
01b9  push   rax
01ba  mov    eax,0x2
01bf  push   rax
01c0  mov    eax,0x4
01c5  neg    rax
01c8  push   rax
01c9  mov    eax,0x1
01ce  push   rax
01cf  pop    rcx
01d0  pop    rdx
01d1  pop    rsi
01d2  pop    rdi
01d3  sub    rsp,0x8
01d7  call L5d
01dc  add    rsp,0x8
01e0  mov    rbx,rax
01e3  pop    rax
01e4  add    rax,rbx
01e7  mov    QWORD PTR [rbp-0x8],rax
01eb  mov    rax,QWORD PTR [rbp-0x8]
01ef  push   rax
01f0  mov    eax,0x7
01f5  push   rax
01f6  mov    eax,0x2
01fb  neg    rax
01fe  push   rax
01ff  mov    eax,0x4
0204  neg    rax
0207  push   rax
0208  mov    eax,0x1
020d  neg    rax
0210  push   rax
0211  pop    rcx
0212  pop    rdx
0213  pop    rsi
0214  pop    rdi
0215  sub    rsp,0x8
0219  call L5d
021e  add    rsp,0x8
0222  mov    rbx,rax
0225  pop    rax
0226  add    rax,rbx
0229  mov    QWORD PTR [rbp-0x8],rax
022d  mov    rax,QWORD PTR [rbp-0x8]
0231  push   rax
0232  mov    eax,0x7
0237  neg    rax
023a  push   rax
023b  mov    eax,0x2
0240  neg    rax
0243  push   rax
0244  mov    eax,0x3
0249  push   rax
024a  mov    eax,0x1
024f  neg    rax
0252  push   rax
0253  pop    rcx
0254  pop    rdx
0255  pop    rsi
0256  pop    rdi
0257  sub    rsp,0x8
025b  call L5d
0260  add    rsp,0x8
0264  mov    rbx,rax
0267  pop    rax
0268  add    rax,rbx
026b  mov    QWORD PTR [rbp-0x8],rax
026f  mov    rax,QWORD PTR [rbp-0x8]
0273  push   rax
0274  mov    eax,0x6
0279  push   rax
027a  mov    eax,0x3
027f  push   rax
0280  mov    eax,0x2
0285  push   rax
0286  mov    eax,0x0
028b  push   rax
028c  pop    rcx
028d  pop    rdx
028e  pop    rsi
028f  pop    rdi
0290  sub    rsp,0x8
0294  call L5d
0299  add    rsp,0x8
029d  mov    rbx,rax
02a0  pop    rax
02a1  add    rax,rbx
02a4  mov    QWORD PTR [rbp-0x8],rax
02a8  mov    rax,QWORD PTR [rbp-0x8]
02ac  push   rax
02ad  mov    eax,0x6
02b2  neg    rax
02b5  push   rax
02b6  mov    eax,0x3
02bb  push   rax
02bc  mov    eax,0x2
02c1  neg    rax
02c4  push   rax
02c5  mov    eax,0x0
02ca  push   rax
02cb  pop    rcx
02cc  pop    rdx
02cd  pop    rsi
02ce  pop    rdi
02cf  sub    rsp,0x8
02d3  call L5d
02d8  add    rsp,0x8
02dc  mov    rbx,rax
02df  pop    rax
02e0  add    rax,rbx
02e3  mov    QWORD PTR [rbp-0x8],rax
02e7  mov    rax,QWORD PTR [rbp-0x8]
02eb  push   rax
02ec  mov    eax,0x0
02f1  push   rax
02f2  mov    eax,0x5
02f7  push   rax
02f8  mov    eax,0x0
02fd  push   rax
02fe  mov    eax,0x0
0303  push   rax
0304  pop    rcx
0305  pop    rdx
0306  pop    rsi
0307  pop    rdi
0308  sub    rsp,0x8
030c  call L5d
0311  add    rsp,0x8
0315  mov    rbx,rax
0318  pop    rax
0319  add    rax,rbx
031c  mov    QWORD PTR [rbp-0x8],rax
0320  mov    rax,QWORD PTR [rbp-0x8]
0324  push   rax
0325  mov    eax,0x1
032a  neg    rax
032d  push   rax
032e  mov    eax,0x5
0333  push   rax
0334  mov    eax,0x1
0339  neg    rax
033c  push   rax
033d  mov    eax,0x4
0342  push   rax
0343  pop    rcx
0344  pop    rdx
0345  pop    rsi
0346  pop    rdi
0347  sub    rsp,0x8
034b  call L5d
0350  add    rsp,0x8
0354  mov    rbx,rax
0357  pop    rax
0358  add    rax,rbx
035b  mov    QWORD PTR [rbp-0x8],rax
035f  mov    rax,QWORD PTR [rbp-0x8]
0363  jmp L368
0368  leave
0369  ret
