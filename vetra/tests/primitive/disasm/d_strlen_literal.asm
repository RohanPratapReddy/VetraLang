005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    eax,0x0
0071  mov    QWORD PTR [rbp-0x10],rax
0075  mov    rax,QWORD PTR [rbp-0x8]
0079  push   rax
007a  mov    rax,QWORD PTR [rbp-0x10]
007e  mov    rbx,rax
0081  pop    rax
0082  add    rax,rbx
0085  movzx  eax,BYTE PTR [rax]
0088  push   rax
0089  mov    eax,0x0
008e  mov    rbx,rax
0091  pop    rax
0092  cmp    rax,rbx
0095  setne  al
0098  movzx  eax,al
009b  test   rax,rax
009e  je Lbe
00a4  mov    rax,QWORD PTR [rbp-0x10]
00a8  push   rax
00a9  mov    eax,0x1
00ae  mov    rbx,rax
00b1  pop    rax
00b2  add    rax,rbx
00b5  mov    QWORD PTR [rbp-0x10],rax
00b9  jmp L75
00be  mov    rax,QWORD PTR [rbp-0x10]
00c2  jmp Lc7
00c7  leave
00c8  ret
00c9  push   rbp
00ca  mov    rbp,rsp
00cd  sub    rsp,0x0
00d4  movabs rax,0x4001d0
00de  push   rax
00df  pop    rdi
00e0  call L5d
00e5  push   rax
00e6  mov    eax,0xa
00eb  mov    rbx,rax
00ee  pop    rax
00ef  imul   rax,rbx
00f3  push   rax
00f4  movabs rax,0x4001dd
00fe  push   rax
00ff  pop    rdi
0100  sub    rsp,0x8
0104  call L5d
0109  add    rsp,0x8
010d  mov    rbx,rax
0110  pop    rax
0111  add    rax,rbx
0114  jmp L119
0119  leave
011a  ret
