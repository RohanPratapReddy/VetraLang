005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x90
0068  mov    eax,0x1
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x2
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    eax,0x3
007f  mov    QWORD PTR [rbp-0x18],rax
0083  mov    eax,0x4
0088  mov    QWORD PTR [rbp-0x20],rax
008c  mov    eax,0x5
0091  mov    QWORD PTR [rbp-0x28],rax
0095  mov    eax,0x6
009a  mov    QWORD PTR [rbp-0x30],rax
009e  mov    eax,0x7
00a3  mov    QWORD PTR [rbp-0x38],rax
00a7  mov    eax,0x8
00ac  mov    QWORD PTR [rbp-0x40],rax
00b0  mov    eax,0x9
00b5  mov    QWORD PTR [rbp-0x48],rax
00b9  mov    eax,0xa
00be  mov    QWORD PTR [rbp-0x50],rax
00c2  mov    eax,0xb
00c7  mov    QWORD PTR [rbp-0x58],rax
00cb  mov    eax,0xc
00d0  mov    QWORD PTR [rbp-0x60],rax
00d4  mov    eax,0xd
00d9  mov    QWORD PTR [rbp-0x68],rax
00dd  mov    eax,0xe
00e2  mov    QWORD PTR [rbp-0x70],rax
00e6  mov    eax,0xf
00eb  mov    QWORD PTR [rbp-0x78],rax
00ef  mov    eax,0x10
00f4  mov    QWORD PTR [rbp-0x80],rax
00f8  mov    eax,0x11
00fd  mov    QWORD PTR [rbp-0x88],rax
0104  mov    eax,0x12
0109  mov    QWORD PTR [rbp-0x90],rax
0110  mov    rax,QWORD PTR [rbp-0x8]
0114  push   rax
0115  mov    rax,QWORD PTR [rbp-0x80]
0119  mov    rbx,rax
011c  pop    rax
011d  add    rax,rbx
0120  push   rax
0121  mov    rax,QWORD PTR [rbp-0x88]
0128  mov    rbx,rax
012b  pop    rax
012c  add    rax,rbx
012f  push   rax
0130  mov    rax,QWORD PTR [rbp-0x90]
0137  mov    rbx,rax
013a  pop    rax
013b  add    rax,rbx
013e  jmp L143
0143  leave
0144  ret
