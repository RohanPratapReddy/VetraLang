005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    QWORD PTR [rbp-0x18],rdx
0074  movabs rax,0x401240
007e  push   rax
007f  mov    rax,QWORD PTR [rbp-0x8]
0083  push   rax
0084  mov    eax,0x10
0089  mov    rbx,rax
008c  pop    rax
008d  imul   rax,rbx
0091  mov    rbx,rax
0094  pop    rax
0095  add    rax,rbx
0098  mov    QWORD PTR [rbp-0x20],rax
009c  mov    rax,QWORD PTR [rbp-0x10]
00a0  mov    rcx,rax
00a3  mov    rax,QWORD PTR [rbp-0x20]
00a7  mov    QWORD PTR [rax+0x0],rcx
00ab  mov    rax,QWORD PTR [rbp-0x18]
00af  mov    rcx,rax
00b2  mov    rax,QWORD PTR [rbp-0x20]
00b6  mov    QWORD PTR [rax+0x8],rcx
00ba  mov    rax,QWORD PTR [rbp-0x20]
00be  jmp Lc3
00c3  leave
00c4  ret
00c5  push   rbp
00c6  mov    rbp,rsp
00c9  sub    rsp,0x30
00d0  mov    eax,0x0
00d5  push   rax
00d6  mov    eax,0xa
00db  push   rax
00dc  mov    eax,0x0
00e1  push   rax
00e2  pop    rdx
00e3  pop    rsi
00e4  pop    rdi
00e5  call L5d
00ea  mov    QWORD PTR [rbp-0x8],rax
00ee  mov    eax,0x1
00f3  push   rax
00f4  mov    eax,0x14
00f9  push   rax
00fa  mov    rax,QWORD PTR [rbp-0x8]
00fe  push   rax
00ff  pop    rdx
0100  pop    rsi
0101  pop    rdi
0102  call L5d
0107  mov    QWORD PTR [rbp-0x10],rax
010b  mov    eax,0x2
0110  push   rax
0111  mov    eax,0x1e
0116  push   rax
0117  mov    rax,QWORD PTR [rbp-0x10]
011b  push   rax
011c  pop    rdx
011d  pop    rsi
011e  pop    rdi
011f  call L5d
0124  mov    QWORD PTR [rbp-0x18],rax
0128  mov    eax,0x0
012d  mov    QWORD PTR [rbp-0x20],rax
0131  mov    rax,QWORD PTR [rbp-0x18]
0135  mov    QWORD PTR [rbp-0x28],rax
0139  mov    rax,QWORD PTR [rbp-0x28]
013d  push   rax
013e  mov    eax,0x0
0143  mov    rbx,rax
0146  pop    rax
0147  cmp    rax,rbx
014a  setne  al
014d  movzx  eax,al
0150  test   rax,rax
0153  je L182
0159  mov    rax,QWORD PTR [rbp-0x20]
015d  push   rax
015e  mov    rax,QWORD PTR [rbp-0x28]
0162  mov    rax,QWORD PTR [rax+0x0]
0166  mov    rbx,rax
0169  pop    rax
016a  add    rax,rbx
016d  mov    QWORD PTR [rbp-0x20],rax
0171  mov    rax,QWORD PTR [rbp-0x28]
0175  mov    rax,QWORD PTR [rax+0x8]
0179  mov    QWORD PTR [rbp-0x28],rax
017d  jmp L139
0182  mov    rax,QWORD PTR [rbp-0x20]
0186  jmp L18b
018b  leave
018c  ret
