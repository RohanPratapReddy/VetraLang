005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x30
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    eax,0x0
0075  mov    QWORD PTR [rbp-0x18],rax
0079  mov    rax,QWORD PTR [rbp-0x8]
007d  mov    QWORD PTR [rbp-0x20],rax
0081  mov    rax,QWORD PTR [rbp-0x8]
0085  push   rax
0086  mov    eax,0x0
008b  mov    rbx,rax
008e  pop    rax
008f  cmp    rax,rbx
0092  sete   al
0095  movzx  eax,al
0098  test   rax,rax
009b  je Lbb
00a1  mov    rax,QWORD PTR [rbp-0x10]
00a5  push   rax
00a6  mov    eax,0x30
00ab  mov    rdx,rax
00ae  pop    rax
00af  mov    BYTE PTR [rax],dl
00b1  mov    eax,0x1
00b6  jmp L247
00bb  mov    rax,QWORD PTR [rbp-0x20]
00bf  push   rax
00c0  mov    eax,0x0
00c5  mov    rbx,rax
00c8  pop    rax
00c9  cmp    rax,rbx
00cc  setg   al
00cf  movzx  eax,al
00d2  test   rax,rax
00d5  je L141
00db  mov    rax,QWORD PTR [rbp-0x18]
00df  push   rax
00e0  mov    eax,0x1
00e5  mov    rbx,rax
00e8  pop    rax
00e9  add    rax,rbx
00ec  mov    QWORD PTR [rbp-0x18],rax
00f0  mov    rax,QWORD PTR [rbp-0x20]
00f4  push   rax
00f5  mov    eax,0xa
00fa  mov    rbx,rax
00fd  pop    rax
00fe  test   rbx,rbx
0101  je L18
0107  cmp    rbx,0xffffffffffffffff
010b  jne L120
010d  movabs rcx,0x8000000000000000
0117  cmp    rax,rcx
011a  je L18
0120  cqo
0122  idiv   rbx
0125  test   rdx,rdx
0128  je L138
012a  mov    rcx,rdx
012d  xor    rcx,rbx
0130  jns L138
0132  dec    rax
0135  add    rdx,rbx
0138  mov    QWORD PTR [rbp-0x20],rax
013c  jmp Lbb
0141  mov    rax,QWORD PTR [rbp-0x18]
0145  mov    QWORD PTR [rbp-0x28],rax
0149  mov    rax,QWORD PTR [rbp-0x8]
014d  push   rax
014e  mov    eax,0x0
0153  mov    rbx,rax
0156  pop    rax
0157  cmp    rax,rbx
015a  setg   al
015d  movzx  eax,al
0160  test   rax,rax
0163  je L23e
0169  mov    rax,QWORD PTR [rbp-0x28]
016d  push   rax
016e  mov    eax,0x1
0173  mov    rbx,rax
0176  pop    rax
0177  sub    rax,rbx
017a  mov    QWORD PTR [rbp-0x28],rax
017e  mov    rax,QWORD PTR [rbp-0x10]
0182  push   rax
0183  mov    rax,QWORD PTR [rbp-0x28]
0187  mov    rbx,rax
018a  pop    rax
018b  add    rax,rbx
018e  push   rax
018f  mov    eax,0x30
0194  push   rax
0195  mov    rax,QWORD PTR [rbp-0x8]
0199  push   rax
019a  mov    eax,0xa
019f  mov    rbx,rax
01a2  pop    rax
01a3  test   rbx,rbx
01a6  je L18
01ac  cmp    rbx,0xffffffffffffffff
01b0  jne L1c5
01b2  movabs rcx,0x8000000000000000
01bc  cmp    rax,rcx
01bf  je L18
01c5  cqo
01c7  idiv   rbx
01ca  test   rdx,rdx
01cd  je L1dd
01cf  mov    rcx,rdx
01d2  xor    rcx,rbx
01d5  jns L1dd
01d7  dec    rax
01da  add    rdx,rbx
01dd  mov    rax,rdx
01e0  mov    rbx,rax
01e3  pop    rax
01e4  add    rax,rbx
01e7  mov    rdx,rax
01ea  pop    rax
01eb  mov    BYTE PTR [rax],dl
01ed  mov    rax,QWORD PTR [rbp-0x8]
01f1  push   rax
01f2  mov    eax,0xa
01f7  mov    rbx,rax
01fa  pop    rax
01fb  test   rbx,rbx
01fe  je L18
0204  cmp    rbx,0xffffffffffffffff
0208  jne L21d
020a  movabs rcx,0x8000000000000000
0214  cmp    rax,rcx
0217  je L18
021d  cqo
021f  idiv   rbx
0222  test   rdx,rdx
0225  je L235
0227  mov    rcx,rdx
022a  xor    rcx,rbx
022d  jns L235
022f  dec    rax
0232  add    rdx,rbx
0235  mov    QWORD PTR [rbp-0x8],rax
0239  jmp L149
023e  mov    rax,QWORD PTR [rbp-0x18]
0242  jmp L247
0247  leave
0248  ret
0249  push   rbp
024a  mov    rbp,rsp
024d  sub    rsp,0x10
0254  mov    eax,0x12d687
0259  push   rax
025a  movabs rax,0x401380
0264  push   rax
0265  pop    rsi
0266  pop    rdi
0267  call L5d
026c  mov    QWORD PTR [rbp-0x8],rax
0270  movabs rax,0x401380
027a  push   rax
027b  mov    rax,QWORD PTR [rbp-0x8]
027f  mov    rbx,rax
0282  pop    rax
0283  add    rax,rbx
0286  push   rax
0287  mov    eax,0xa
028c  mov    rdx,rax
028f  pop    rax
0290  mov    BYTE PTR [rax],dl
0292  mov    eax,0x1
0297  push   rax
0298  movabs rax,0x401380
02a2  push   rax
02a3  mov    rax,QWORD PTR [rbp-0x8]
02a7  push   rax
02a8  mov    eax,0x1
02ad  mov    rbx,rax
02b0  pop    rax
02b1  add    rax,rbx
02b4  push   rax
02b5  pop    rdx
02b6  pop    rsi
02b7  pop    rdi
02b8  mov    eax,0x1
02bd  syscall
02bf  mov    rax,QWORD PTR [rbp-0x8]
02c3  jmp L2c8
02c8  leave
02c9  ret
