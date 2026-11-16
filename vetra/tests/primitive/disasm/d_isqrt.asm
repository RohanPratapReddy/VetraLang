005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    eax,0x0
0071  mov    QWORD PTR [rbp-0x10],rax
0075  mov    rax,QWORD PTR [rbp-0x10]
0079  push   rax
007a  mov    eax,0x1
007f  mov    rbx,rax
0082  pop    rax
0083  add    rax,rbx
0086  push   rax
0087  mov    rax,QWORD PTR [rbp-0x10]
008b  push   rax
008c  mov    eax,0x1
0091  mov    rbx,rax
0094  pop    rax
0095  add    rax,rbx
0098  mov    rbx,rax
009b  pop    rax
009c  imul   rax,rbx
00a0  push   rax
00a1  mov    rax,QWORD PTR [rbp-0x8]
00a5  mov    rbx,rax
00a8  pop    rax
00a9  cmp    rax,rbx
00ac  setle  al
00af  movzx  eax,al
00b2  test   rax,rax
00b5  je Ld5
00bb  mov    rax,QWORD PTR [rbp-0x10]
00bf  push   rax
00c0  mov    eax,0x1
00c5  mov    rbx,rax
00c8  pop    rax
00c9  add    rax,rbx
00cc  mov    QWORD PTR [rbp-0x10],rax
00d0  jmp L75
00d5  mov    rax,QWORD PTR [rbp-0x10]
00d9  jmp Lde
00de  leave
00df  ret
00e0  push   rbp
00e1  mov    rbp,rsp
00e4  sub    rsp,0x0
00eb  mov    eax,0xffff
00f0  push   rax
00f1  pop    rdi
00f2  call L5d
00f7  jmp Lfc
00fc  leave
00fd  ret
