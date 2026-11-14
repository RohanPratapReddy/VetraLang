005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    rax,QWORD PTR [rbp-0x8]
0070  test   rax,rax
0073  je L95
0079  movabs rax,0x4011b0
0083  push   rax
0084  mov    eax,0x5
0089  mov    rdx,rax
008c  pop    rax
008d  mov    QWORD PTR [rax],rdx
0090  jmp Lac
0095  movabs rax,0x4011b0
009f  push   rax
00a0  mov    eax,0x9
00a5  mov    rdx,rax
00a8  pop    rax
00a9  mov    QWORD PTR [rax],rdx
00ac  xor    eax,eax
00ae  leave
00af  ret
00b0  push   rbp
00b1  mov    rbp,rsp
00b4  sub    rsp,0x0
00bb  mov    eax,0x1
00c0  push   rax
00c1  pop    rdi
00c2  call L5d
00c7  mov    eax,0x0
00cc  push   rax
00cd  pop    rdi
00ce  call L5d
00d3  mov    eax,0x1
00d8  push   rax
00d9  pop    rdi
00da  call L5d
00df  movabs rax,0x4011b0
00e9  mov    rax,QWORD PTR [rax]
00ec  push   rax
00ed  pop    rdi
00ee  mov    eax,0xe7
00f3  syscall
00f5  xor    eax,eax
00f7  leave
00f8  ret
