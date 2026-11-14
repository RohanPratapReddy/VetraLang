005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    rax,QWORD PTR [rbp-0x8]
0070  push   rax
0071  mov    eax,0x0
0076  mov    rbx,rax
0079  pop    rax
007a  cmp    rax,rbx
007d  sete   al
0080  movzx  eax,al
0083  test   rax,rax
0086  je L96
008c  mov    eax,0x1
0091  jmp Lb3
0096  mov    rax,QWORD PTR [rbp-0x8]
009a  push   rax
009b  mov    eax,0x1
00a0  mov    rbx,rax
00a3  pop    rax
00a4  sub    rax,rbx
00a7  push   rax
00a8  pop    rdi
00a9  call Lb5
00ae  jmp Lb3
00b3  leave
00b4  ret
00b5  push   rbp
00b6  mov    rbp,rsp
00b9  sub    rsp,0x10
00c0  mov    QWORD PTR [rbp-0x8],rdi
00c4  mov    rax,QWORD PTR [rbp-0x8]
00c8  push   rax
00c9  mov    eax,0x0
00ce  mov    rbx,rax
00d1  pop    rax
00d2  cmp    rax,rbx
00d5  sete   al
00d8  movzx  eax,al
00db  test   rax,rax
00de  je Lee
00e4  mov    eax,0x0
00e9  jmp L10b
00ee  mov    rax,QWORD PTR [rbp-0x8]
00f2  push   rax
00f3  mov    eax,0x1
00f8  mov    rbx,rax
00fb  pop    rax
00fc  sub    rax,rbx
00ff  push   rax
0100  pop    rdi
0101  call L5d
0106  jmp L10b
010b  leave
010c  ret
010d  push   rbp
010e  mov    rbp,rsp
0111  sub    rsp,0x0
0118  mov    eax,0x64
011d  push   rax
011e  pop    rdi
011f  call L5d
0124  push   rax
0125  mov    eax,0xa
012a  mov    rbx,rax
012d  pop    rax
012e  imul   rax,rbx
0132  push   rax
0133  mov    eax,0x7
0138  push   rax
0139  pop    rdi
013a  sub    rsp,0x8
013e  call Lb5
0143  add    rsp,0x8
0147  mov    rbx,rax
014a  pop    rax
014b  add    rax,rbx
014e  jmp L153
0153  leave
0154  ret
