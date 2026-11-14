005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    eax,0x0
0071  mov    QWORD PTR [rbp-0x10],rax
0075  mov    rax,QWORD PTR [rbp-0x8]
0079  push   rax
007a  mov    eax,0x0
007f  mov    rbx,rax
0082  pop    rax
0083  cmp    rax,rbx
0086  setne  al
0089  movzx  eax,al
008c  test   rax,rax
008f  je Ld3
0095  mov    rax,QWORD PTR [rbp-0x10]
0099  push   rax
009a  mov    rax,QWORD PTR [rbp-0x8]
009e  push   rax
009f  mov    eax,0x1
00a4  mov    rbx,rax
00a7  pop    rax
00a8  and    rax,rbx
00ab  mov    rbx,rax
00ae  pop    rax
00af  add    rax,rbx
00b2  mov    QWORD PTR [rbp-0x10],rax
00b6  mov    rax,QWORD PTR [rbp-0x8]
00ba  push   rax
00bb  mov    eax,0x1
00c0  mov    rbx,rax
00c3  pop    rax
00c4  mov    rcx,rbx
00c7  shr    rax,cl
00ca  mov    QWORD PTR [rbp-0x8],rax
00ce  jmp L75
00d3  mov    rax,QWORD PTR [rbp-0x10]
00d7  jmp Ldc
00dc  leave
00dd  ret
00de  push   rbp
00df  mov    rbp,rsp
00e2  sub    rsp,0x0
00e9  mov    rax,0xffffffffffffffff
00f0  push   rax
00f1  pop    rdi
00f2  call L5d
00f7  push   rax
00f8  movabs rax,0x8000000000000001
0102  push   rax
0103  pop    rdi
0104  sub    rsp,0x8
0108  call L5d
010d  add    rsp,0x8
0111  mov    rbx,rax
0114  pop    rax
0115  add    rax,rbx
0118  push   rax
0119  mov    eax,0x0
011e  push   rax
011f  pop    rdi
0120  sub    rsp,0x8
0124  call L5d
0129  add    rsp,0x8
012d  mov    rbx,rax
0130  pop    rax
0131  add    rax,rbx
0134  jmp L139
0139  leave
013a  ret
