005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    QWORD PTR [rbp-0x18],rdx
0074  mov    eax,0x1
0079  mov    QWORD PTR [rbp-0x20],rax
007d  mov    rax,QWORD PTR [rbp-0x8]
0081  push   rax
0082  mov    rax,QWORD PTR [rbp-0x18]
0086  mov    rbx,rax
0089  pop    rax
008a  test   rbx,rbx
008d  je L18
0093  cmp    rbx,0xffffffffffffffff
0097  jne Lac
0099  movabs rcx,0x8000000000000000
00a3  cmp    rax,rcx
00a6  je L18
00ac  cqo
00ae  idiv   rbx
00b1  test   rdx,rdx
00b4  je Lc4
00b6  mov    rcx,rdx
00b9  xor    rcx,rbx
00bc  jns Lc4
00be  dec    rax
00c1  add    rdx,rbx
00c4  mov    rax,rdx
00c7  mov    QWORD PTR [rbp-0x8],rax
00cb  mov    rax,QWORD PTR [rbp-0x10]
00cf  push   rax
00d0  mov    eax,0x0
00d5  mov    rbx,rax
00d8  pop    rax
00d9  cmp    rax,rbx
00dc  setg   al
00df  movzx  eax,al
00e2  test   rax,rax
00e5  je L1d8
00eb  mov    rax,QWORD PTR [rbp-0x10]
00ef  push   rax
00f0  mov    eax,0x1
00f5  mov    rbx,rax
00f8  pop    rax
00f9  and    rax,rbx
00fc  test   rax,rax
00ff  je L160
0105  mov    rax,QWORD PTR [rbp-0x20]
0109  push   rax
010a  mov    rax,QWORD PTR [rbp-0x8]
010e  mov    rbx,rax
0111  pop    rax
0112  imul   rax,rbx
0116  push   rax
0117  mov    rax,QWORD PTR [rbp-0x18]
011b  mov    rbx,rax
011e  pop    rax
011f  test   rbx,rbx
0122  je L18
0128  cmp    rbx,0xffffffffffffffff
012c  jne L141
012e  movabs rcx,0x8000000000000000
0138  cmp    rax,rcx
013b  je L18
0141  cqo
0143  idiv   rbx
0146  test   rdx,rdx
0149  je L159
014b  mov    rcx,rdx
014e  xor    rcx,rbx
0151  jns L159
0153  dec    rax
0156  add    rdx,rbx
0159  mov    rax,rdx
015c  mov    QWORD PTR [rbp-0x20],rax
0160  mov    rax,QWORD PTR [rbp-0x8]
0164  push   rax
0165  mov    rax,QWORD PTR [rbp-0x8]
0169  mov    rbx,rax
016c  pop    rax
016d  imul   rax,rbx
0171  push   rax
0172  mov    rax,QWORD PTR [rbp-0x18]
0176  mov    rbx,rax
0179  pop    rax
017a  test   rbx,rbx
017d  je L18
0183  cmp    rbx,0xffffffffffffffff
0187  jne L19c
0189  movabs rcx,0x8000000000000000
0193  cmp    rax,rcx
0196  je L18
019c  cqo
019e  idiv   rbx
01a1  test   rdx,rdx
01a4  je L1b4
01a6  mov    rcx,rdx
01a9  xor    rcx,rbx
01ac  jns L1b4
01ae  dec    rax
01b1  add    rdx,rbx
01b4  mov    rax,rdx
01b7  mov    QWORD PTR [rbp-0x8],rax
01bb  mov    rax,QWORD PTR [rbp-0x10]
01bf  push   rax
01c0  mov    eax,0x1
01c5  mov    rbx,rax
01c8  pop    rax
01c9  mov    rcx,rbx
01cc  sar    rax,cl
01cf  mov    QWORD PTR [rbp-0x10],rax
01d3  jmp Lcb
01d8  mov    rax,QWORD PTR [rbp-0x20]
01dc  jmp L1e1
01e1  leave
01e2  ret
01e3  push   rbp
01e4  mov    rbp,rsp
01e7  sub    rsp,0x0
01ee  mov    eax,0x3
01f3  push   rax
01f4  mov    eax,0xc8
01f9  push   rax
01fa  mov    eax,0xfb
01ff  push   rax
0200  pop    rdx
0201  pop    rsi
0202  pop    rdi
0203  call L5d
0208  jmp L20d
020d  leave
020e  ret
