005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0x2
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x0
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    rax,QWORD PTR [rbp-0x8]
007e  push   rax
007f  mov    eax,0x3e8
0084  mov    rbx,rax
0087  pop    rax
0088  cmp    rax,rbx
008b  setle  al
008e  movzx  eax,al
0091  test   rax,rax
0094  je L16e
009a  movabs rax,0x401270
00a4  push   rax
00a5  mov    rax,QWORD PTR [rbp-0x8]
00a9  mov    rbx,rax
00ac  pop    rax
00ad  add    rax,rbx
00b0  movzx  eax,BYTE PTR [rax]
00b3  push   rax
00b4  mov    eax,0x0
00b9  mov    rbx,rax
00bc  pop    rax
00bd  cmp    rax,rbx
00c0  sete   al
00c3  movzx  eax,al
00c6  test   rax,rax
00c9  je L154
00cf  mov    rax,QWORD PTR [rbp-0x10]
00d3  push   rax
00d4  mov    eax,0x1
00d9  mov    rbx,rax
00dc  pop    rax
00dd  add    rax,rbx
00e0  mov    QWORD PTR [rbp-0x10],rax
00e4  mov    rax,QWORD PTR [rbp-0x8]
00e8  push   rax
00e9  mov    rax,QWORD PTR [rbp-0x8]
00ed  mov    rbx,rax
00f0  pop    rax
00f1  imul   rax,rbx
00f5  mov    QWORD PTR [rbp-0x18],rax
00f9  mov    rax,QWORD PTR [rbp-0x18]
00fd  push   rax
00fe  mov    eax,0x3e8
0103  mov    rbx,rax
0106  pop    rax
0107  cmp    rax,rbx
010a  setle  al
010d  movzx  eax,al
0110  test   rax,rax
0113  je L154
0119  movabs rax,0x401270
0123  push   rax
0124  mov    rax,QWORD PTR [rbp-0x18]
0128  mov    rbx,rax
012b  pop    rax
012c  add    rax,rbx
012f  push   rax
0130  mov    eax,0x1
0135  mov    rdx,rax
0138  pop    rax
0139  mov    BYTE PTR [rax],dl
013b  mov    rax,QWORD PTR [rbp-0x18]
013f  push   rax
0140  mov    rax,QWORD PTR [rbp-0x8]
0144  mov    rbx,rax
0147  pop    rax
0148  add    rax,rbx
014b  mov    QWORD PTR [rbp-0x18],rax
014f  jmp Lf9
0154  mov    rax,QWORD PTR [rbp-0x8]
0158  push   rax
0159  mov    eax,0x1
015e  mov    rbx,rax
0161  pop    rax
0162  add    rax,rbx
0165  mov    QWORD PTR [rbp-0x8],rax
0169  jmp L7a
016e  mov    rax,QWORD PTR [rbp-0x10]
0172  push   rax
0173  mov    eax,0x2
0178  mov    rbx,rax
017b  pop    rax
017c  test   rbx,rbx
017f  je L18
0185  cmp    rbx,0xffffffffffffffff
0189  jne L19e
018b  movabs rcx,0x8000000000000000
0195  cmp    rax,rcx
0198  je L18
019e  cqo
01a0  idiv   rbx
01a3  test   rdx,rdx
01a6  je L1b6
01a8  mov    rcx,rdx
01ab  xor    rcx,rbx
01ae  jns L1b6
01b0  dec    rax
01b3  add    rdx,rbx
01b6  jmp L1bb
01bb  leave
01bc  ret
