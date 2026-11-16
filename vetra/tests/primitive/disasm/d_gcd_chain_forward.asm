005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x0
0068  mov    eax,0x3
006d  push   rax
006e  pop    rdi
006f  call L7b
0074  jmp L79
0079  leave
007a  ret
007b  push   rbp
007c  mov    rbp,rsp
007f  sub    rsp,0x10
0086  mov    QWORD PTR [rbp-0x8],rdi
008a  mov    rax,QWORD PTR [rbp-0x8]
008e  push   rax
008f  mov    eax,0x1
0094  mov    rbx,rax
0097  pop    rax
0098  add    rax,rbx
009b  push   rax
009c  pop    rdi
009d  call Lb6
00a2  push   rax
00a3  mov    eax,0x1
00a8  mov    rbx,rax
00ab  pop    rax
00ac  add    rax,rbx
00af  jmp Lb4
00b4  leave
00b5  ret
00b6  push   rbp
00b7  mov    rbp,rsp
00ba  sub    rsp,0x10
00c1  mov    QWORD PTR [rbp-0x8],rdi
00c5  mov    rax,QWORD PTR [rbp-0x8]
00c9  push   rax
00ca  mov    eax,0x2
00cf  mov    rbx,rax
00d2  pop    rax
00d3  imul   rax,rbx
00d7  push   rax
00d8  pop    rdi
00d9  call Lf2
00de  push   rax
00df  mov    eax,0x1
00e4  mov    rbx,rax
00e7  pop    rax
00e8  add    rax,rbx
00eb  jmp Lf0
00f0  leave
00f1  ret
00f2  push   rbp
00f3  mov    rbp,rsp
00f6  sub    rsp,0x10
00fd  mov    QWORD PTR [rbp-0x8],rdi
0101  mov    rax,QWORD PTR [rbp-0x8]
0105  jmp L10a
010a  leave
010b  ret
