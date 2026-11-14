005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0xf0f0
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0xff0
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    rax,QWORD PTR [rbp-0x8]
007e  push   rax
007f  mov    rax,QWORD PTR [rbp-0x10]
0083  mov    rbx,rax
0086  pop    rax
0087  and    rax,rbx
008a  push   rax
008b  mov    rax,QWORD PTR [rbp-0x8]
008f  push   rax
0090  mov    rax,QWORD PTR [rbp-0x10]
0094  mov    rbx,rax
0097  pop    rax
0098  or     rax,rbx
009b  mov    rbx,rax
009e  pop    rax
009f  xor    rax,rbx
00a2  push   rax
00a3  mov    rax,QWORD PTR [rbp-0x8]
00a7  not    rax
00aa  mov    rbx,rax
00ad  pop    rax
00ae  xor    rax,rbx
00b1  mov    QWORD PTR [rbp-0x18],rax
00b5  mov    rax,QWORD PTR [rbp-0x18]
00b9  push   rax
00ba  mov    eax,0xff
00bf  mov    rbx,rax
00c2  pop    rax
00c3  and    rax,rbx
00c6  push   rax
00c7  mov    rax,QWORD PTR [rbp-0x8]
00cb  push   rax
00cc  mov    rax,QWORD PTR [rbp-0x10]
00d0  mov    rbx,rax
00d3  pop    rax
00d4  xor    rax,rbx
00d7  push   rax
00d8  mov    eax,0x1000
00dd  mov    rbx,rax
00e0  pop    rax
00e1  test   rbx,rbx
00e4  je L18
00ea  cmp    rbx,0xffffffffffffffff
00ee  jne L103
00f0  movabs rcx,0x8000000000000000
00fa  cmp    rax,rcx
00fd  je L18
0103  cqo
0105  idiv   rbx
0108  test   rdx,rdx
010b  je L11b
010d  mov    rcx,rdx
0110  xor    rcx,rbx
0113  jns L11b
0115  dec    rax
0118  add    rdx,rbx
011b  mov    rbx,rax
011e  pop    rax
011f  add    rax,rbx
0122  jmp L127
0127  leave
0128  ret
