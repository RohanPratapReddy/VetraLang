005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    rax,QWORD PTR [rbp-0x8]
0070  push   rax
0071  mov    eax,0x2
0076  mov    rbx,rax
0079  pop    rax
007a  cmp    rax,rbx
007d  setl   al
0080  movzx  eax,al
0083  test   rax,rax
0086  je L95
008c  mov    rax,QWORD PTR [rbp-0x8]
0090  jmp Lda
0095  mov    rax,QWORD PTR [rbp-0x8]
0099  push   rax
009a  mov    eax,0x1
009f  mov    rbx,rax
00a2  pop    rax
00a3  sub    rax,rbx
00a6  push   rax
00a7  pop    rdi
00a8  call L5d
00ad  push   rax
00ae  mov    rax,QWORD PTR [rbp-0x8]
00b2  push   rax
00b3  mov    eax,0x2
00b8  mov    rbx,rax
00bb  pop    rax
00bc  sub    rax,rbx
00bf  push   rax
00c0  pop    rdi
00c1  sub    rsp,0x8
00c5  call L5d
00ca  add    rsp,0x8
00ce  mov    rbx,rax
00d1  pop    rax
00d2  add    rax,rbx
00d5  jmp Lda
00da  leave
00db  ret
00dc  push   rbp
00dd  mov    rbp,rsp
00e0  sub    rsp,0x0
00e7  mov    eax,0xc
00ec  push   rax
00ed  pop    rdi
00ee  call L5d
00f3  jmp Lf8
00f8  leave
00f9  ret
