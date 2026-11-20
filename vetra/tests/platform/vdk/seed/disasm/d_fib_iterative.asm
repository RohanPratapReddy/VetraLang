005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0x0
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x1
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    eax,0x0
007f  mov    QWORD PTR [rbp-0x18],rax
0083  mov    rax,QWORD PTR [rbp-0x18]
0087  push   rax
0088  mov    eax,0x14
008d  mov    rbx,rax
0090  pop    rax
0091  cmp    rax,rbx
0094  setl   al
0097  movzx  eax,al
009a  test   rax,rax
009d  je Le1
00a3  mov    rax,QWORD PTR [rbp-0x8]
00a7  push   rax
00a8  mov    rax,QWORD PTR [rbp-0x10]
00ac  mov    rbx,rax
00af  pop    rax
00b0  add    rax,rbx
00b3  mov    QWORD PTR [rbp-0x20],rax
00b7  mov    rax,QWORD PTR [rbp-0x10]
00bb  mov    QWORD PTR [rbp-0x8],rax
00bf  mov    rax,QWORD PTR [rbp-0x20]
00c3  mov    QWORD PTR [rbp-0x10],rax
00c7  mov    rax,QWORD PTR [rbp-0x18]
00cb  push   rax
00cc  mov    eax,0x1
00d1  mov    rbx,rax
00d4  pop    rax
00d5  add    rax,rbx
00d8  mov    QWORD PTR [rbp-0x18],rax
00dc  jmp L83
00e1  mov    rax,QWORD PTR [rbp-0x8]
00e5  push   rax
00e6  mov    eax,0xfb
00eb  mov    rbx,rax
00ee  pop    rax
00ef  test   rbx,rbx
00f2  je L18
00f8  cmp    rbx,0xffffffffffffffff
00fc  jne L111
00fe  movabs rcx,0x8000000000000000
0108  cmp    rax,rcx
010b  je L18
0111  cqo
0113  idiv   rbx
0116  test   rdx,rdx
0119  je L129
011b  mov    rcx,rdx
011e  xor    rcx,rbx
0121  jns L129
0123  dec    rax
0126  add    rdx,rbx
0129  mov    rax,rdx
012c  jmp L131
0131  leave
0132  ret
