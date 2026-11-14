005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  call L158
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x0
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    rax,QWORD PTR [rbp-0x8]
007e  push   rax
007f  mov    eax,0x5
0084  mov    rbx,rax
0087  pop    rax
0088  cmp    rax,rbx
008b  seta   al
008e  movzx  eax,al
0091  test   rax,rax
0094  je La3
009a  mov    eax,0x1
009f  mov    QWORD PTR [rbp-0x10],rax
00a3  call L158
00a8  push   rax
00a9  mov    eax,0x2
00ae  mov    rbx,rax
00b1  pop    rax
00b2  test   rbx,rbx
00b5  je L18
00bb  xor    edx,edx
00bd  div    rbx
00c0  push   rax
00c1  movabs rax,0x4800000000000000
00cb  mov    rbx,rax
00ce  pop    rax
00cf  cmp    rax,rbx
00d2  sete   al
00d5  movzx  eax,al
00d8  test   rax,rax
00db  je Lf6
00e1  mov    rax,QWORD PTR [rbp-0x10]
00e5  push   rax
00e6  mov    eax,0x2
00eb  mov    rbx,rax
00ee  pop    rax
00ef  add    rax,rbx
00f2  mov    QWORD PTR [rbp-0x10],rax
00f6  movabs rax,0x401230
0100  mov    QWORD PTR [rbp-0x18],rax
0104  mov    eax,0x7
0109  mov    rcx,rax
010c  mov    rax,QWORD PTR [rbp-0x18]
0110  mov    QWORD PTR [rax+0x0],rcx
0114  mov    rax,QWORD PTR [rbp-0x10]
0118  push   rax
0119  mov    rax,QWORD PTR [rbp-0x18]
011d  push   rax
011e  pop    rdi
011f  sub    rsp,0x8
0123  call L13a
0128  add    rsp,0x8
012c  mov    rbx,rax
012f  pop    rax
0130  add    rax,rbx
0133  jmp L138
0138  leave
0139  ret
013a  push   rbp
013b  mov    rbp,rsp
013e  sub    rsp,0x10
0145  mov    QWORD PTR [rbp-0x8],rdi
0149  mov    rax,QWORD PTR [rbp-0x8]
014d  mov    rax,QWORD PTR [rax+0x0]
0151  jmp L156
0156  leave
0157  ret
0158  push   rbp
0159  mov    rbp,rsp
015c  sub    rsp,0x0
0163  movabs rax,0x9000000000000000
016d  jmp L172
0172  leave
0173  ret
