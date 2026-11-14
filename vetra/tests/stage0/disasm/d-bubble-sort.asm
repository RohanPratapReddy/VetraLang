005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0x0
006d  mov    QWORD PTR [rbp-0x8],rax
0071  movabs rax,0x4014a0
007b  push   rax
007c  mov    eax,0x0
0081  mov    rbx,rax
0084  pop    rax
0085  add    rax,rbx
0088  push   rax
0089  mov    eax,0x9
008e  mov    rdx,rax
0091  pop    rax
0092  mov    BYTE PTR [rax],dl
0094  movabs rax,0x4014a0
009e  push   rax
009f  mov    eax,0x1
00a4  mov    rbx,rax
00a7  pop    rax
00a8  add    rax,rbx
00ab  push   rax
00ac  mov    eax,0x3
00b1  mov    rdx,rax
00b4  pop    rax
00b5  mov    BYTE PTR [rax],dl
00b7  movabs rax,0x4014a0
00c1  push   rax
00c2  mov    eax,0x2
00c7  mov    rbx,rax
00ca  pop    rax
00cb  add    rax,rbx
00ce  push   rax
00cf  mov    eax,0x7
00d4  mov    rdx,rax
00d7  pop    rax
00d8  mov    BYTE PTR [rax],dl
00da  movabs rax,0x4014a0
00e4  push   rax
00e5  mov    eax,0x3
00ea  mov    rbx,rax
00ed  pop    rax
00ee  add    rax,rbx
00f1  push   rax
00f2  mov    eax,0x1
00f7  mov    rdx,rax
00fa  pop    rax
00fb  mov    BYTE PTR [rax],dl
00fd  movabs rax,0x4014a0
0107  push   rax
0108  mov    eax,0x4
010d  mov    rbx,rax
0110  pop    rax
0111  add    rax,rbx
0114  push   rax
0115  mov    eax,0x8
011a  mov    rdx,rax
011d  pop    rax
011e  mov    BYTE PTR [rax],dl
0120  movabs rax,0x4014a0
012a  push   rax
012b  mov    eax,0x5
0130  mov    rbx,rax
0133  pop    rax
0134  add    rax,rbx
0137  push   rax
0138  mov    eax,0x2
013d  mov    rdx,rax
0140  pop    rax
0141  mov    BYTE PTR [rax],dl
0143  movabs rax,0x4014a0
014d  push   rax
014e  mov    eax,0x6
0153  mov    rbx,rax
0156  pop    rax
0157  add    rax,rbx
015a  push   rax
015b  mov    eax,0x6
0160  mov    rdx,rax
0163  pop    rax
0164  mov    BYTE PTR [rax],dl
0166  movabs rax,0x4014a0
0170  push   rax
0171  mov    eax,0x7
0176  mov    rbx,rax
0179  pop    rax
017a  add    rax,rbx
017d  push   rax
017e  mov    eax,0x4
0183  mov    rdx,rax
0186  pop    rax
0187  mov    BYTE PTR [rax],dl
0189  movabs rax,0x4014a0
0193  push   rax
0194  mov    eax,0x8
0199  mov    rbx,rax
019c  pop    rax
019d  add    rax,rbx
01a0  push   rax
01a1  mov    eax,0x5
01a6  mov    rdx,rax
01a9  pop    rax
01aa  mov    BYTE PTR [rax],dl
01ac  movabs rax,0x4014a0
01b6  push   rax
01b7  mov    eax,0x9
01bc  mov    rbx,rax
01bf  pop    rax
01c0  add    rax,rbx
01c3  push   rax
01c4  mov    eax,0x0
01c9  mov    rdx,rax
01cc  pop    rax
01cd  mov    BYTE PTR [rax],dl
01cf  mov    rax,QWORD PTR [rbp-0x8]
01d3  push   rax
01d4  mov    eax,0xa
01d9  mov    rbx,rax
01dc  pop    rax
01dd  cmp    rax,rbx
01e0  setl   al
01e3  movzx  eax,al
01e6  test   rax,rax
01e9  je L33c
01ef  mov    eax,0x0
01f4  mov    QWORD PTR [rbp-0x10],rax
01f8  mov    rax,QWORD PTR [rbp-0x10]
01fc  push   rax
01fd  mov    eax,0x9
0202  push   rax
0203  mov    rax,QWORD PTR [rbp-0x8]
0207  mov    rbx,rax
020a  pop    rax
020b  sub    rax,rbx
020e  mov    rbx,rax
0211  pop    rax
0212  cmp    rax,rbx
0215  setl   al
0218  movzx  eax,al
021b  test   rax,rax
021e  je L322
0224  movabs rax,0x4014a0
022e  push   rax
022f  mov    rax,QWORD PTR [rbp-0x10]
0233  mov    rbx,rax
0236  pop    rax
0237  add    rax,rbx
023a  movzx  eax,BYTE PTR [rax]
023d  push   rax
023e  movabs rax,0x4014a0
0248  push   rax
0249  mov    rax,QWORD PTR [rbp-0x10]
024d  mov    rbx,rax
0250  pop    rax
0251  add    rax,rbx
0254  push   rax
0255  mov    eax,0x1
025a  mov    rbx,rax
025d  pop    rax
025e  add    rax,rbx
0261  movzx  eax,BYTE PTR [rax]
0264  mov    rbx,rax
0267  pop    rax
0268  cmp    rax,rbx
026b  seta   al
026e  movzx  eax,al
0271  test   rax,rax
0274  je L308
027a  movabs rax,0x4014a0
0284  push   rax
0285  mov    rax,QWORD PTR [rbp-0x10]
0289  mov    rbx,rax
028c  pop    rax
028d  add    rax,rbx
0290  movzx  eax,BYTE PTR [rax]
0293  mov    QWORD PTR [rbp-0x18],rax
0297  movabs rax,0x4014a0
02a1  push   rax
02a2  mov    rax,QWORD PTR [rbp-0x10]
02a6  mov    rbx,rax
02a9  pop    rax
02aa  add    rax,rbx
02ad  push   rax
02ae  movabs rax,0x4014a0
02b8  push   rax
02b9  mov    rax,QWORD PTR [rbp-0x10]
02bd  mov    rbx,rax
02c0  pop    rax
02c1  add    rax,rbx
02c4  push   rax
02c5  mov    eax,0x1
02ca  mov    rbx,rax
02cd  pop    rax
02ce  add    rax,rbx
02d1  movzx  eax,BYTE PTR [rax]
02d4  mov    rdx,rax
02d7  pop    rax
02d8  mov    BYTE PTR [rax],dl
02da  movabs rax,0x4014a0
02e4  push   rax
02e5  mov    rax,QWORD PTR [rbp-0x10]
02e9  mov    rbx,rax
02ec  pop    rax
02ed  add    rax,rbx
02f0  push   rax
02f1  mov    eax,0x1
02f6  mov    rbx,rax
02f9  pop    rax
02fa  add    rax,rbx
02fd  push   rax
02fe  mov    rax,QWORD PTR [rbp-0x18]
0302  mov    rdx,rax
0305  pop    rax
0306  mov    BYTE PTR [rax],dl
0308  mov    rax,QWORD PTR [rbp-0x10]
030c  push   rax
030d  mov    eax,0x1
0312  mov    rbx,rax
0315  pop    rax
0316  add    rax,rbx
0319  mov    QWORD PTR [rbp-0x10],rax
031d  jmp L1f8
0322  mov    rax,QWORD PTR [rbp-0x8]
0326  push   rax
0327  mov    eax,0x1
032c  mov    rbx,rax
032f  pop    rax
0330  add    rax,rbx
0333  mov    QWORD PTR [rbp-0x8],rax
0337  jmp L1cf
033c  movabs rax,0x4014a0
0346  movzx  eax,BYTE PTR [rax]
0349  push   rax
034a  mov    eax,0x1
034f  mov    rbx,rax
0352  pop    rax
0353  imul   rax,rbx
0357  push   rax
0358  movabs rax,0x4014a0
0362  push   rax
0363  mov    eax,0x1
0368  mov    rbx,rax
036b  pop    rax
036c  add    rax,rbx
036f  movzx  eax,BYTE PTR [rax]
0372  push   rax
0373  mov    eax,0x2
0378  mov    rbx,rax
037b  pop    rax
037c  imul   rax,rbx
0380  mov    rbx,rax
0383  pop    rax
0384  add    rax,rbx
0387  push   rax
0388  movabs rax,0x4014a0
0392  push   rax
0393  mov    eax,0x9
0398  mov    rbx,rax
039b  pop    rax
039c  add    rax,rbx
039f  movzx  eax,BYTE PTR [rax]
03a2  push   rax
03a3  mov    eax,0x3
03a8  mov    rbx,rax
03ab  pop    rax
03ac  imul   rax,rbx
03b0  mov    rbx,rax
03b3  pop    rax
03b4  add    rax,rbx
03b7  push   rax
03b8  movabs rax,0x4014a0
03c2  push   rax
03c3  mov    eax,0x4
03c8  mov    rbx,rax
03cb  pop    rax
03cc  add    rax,rbx
03cf  movzx  eax,BYTE PTR [rax]
03d2  push   rax
03d3  mov    eax,0x4
03d8  mov    rbx,rax
03db  pop    rax
03dc  imul   rax,rbx
03e0  mov    rbx,rax
03e3  pop    rax
03e4  add    rax,rbx
03e7  jmp L3ec
03ec  leave
03ed  ret
