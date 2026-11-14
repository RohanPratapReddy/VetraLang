005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    rax,QWORD PTR [rbp-0x8]
0070  jmp L75
0075  leave
0076  ret
0077  push   rbp
0078  mov    rbp,rsp
007b  sub    rsp,0x0
0082  mov    eax,0x1
0087  push   rax
0088  mov    eax,0x2
008d  push   rax
008e  pop    rdi
008f  sub    rsp,0x8
0093  call L5d
0098  add    rsp,0x8
009c  push   rax
009d  mov    eax,0x3
00a2  push   rax
00a3  mov    eax,0x4
00a8  push   rax
00a9  pop    rdi
00aa  sub    rsp,0x8
00ae  call L5d
00b3  add    rsp,0x8
00b7  push   rax
00b8  mov    eax,0x5
00bd  push   rax
00be  mov    eax,0x6
00c3  push   rax
00c4  pop    rdi
00c5  sub    rsp,0x8
00c9  call L5d
00ce  add    rsp,0x8
00d2  mov    rbx,rax
00d5  pop    rax
00d6  add    rax,rbx
00d9  mov    rbx,rax
00dc  pop    rax
00dd  imul   rax,rbx
00e1  mov    rbx,rax
00e4  pop    rax
00e5  add    rax,rbx
00e8  mov    rbx,rax
00eb  pop    rax
00ec  imul   rax,rbx
00f0  mov    rbx,rax
00f3  pop    rax
00f4  add    rax,rbx
00f7  jmp Lfc
00fc  leave
00fd  ret
