005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  movabs rax,0x4001d0
0072  push   rax
0073  mov    eax,0x0
0078  push   rax
0079  mov    eax,0x0
007e  push   rax
007f  pop    rdx
0080  pop    rsi
0081  pop    rdi
0082  mov    r10,rdx
0085  mov    rdx,rsi
0088  mov    rsi,rdi
008b  mov    rdi,0xffffffffffffff9c
0092  mov    eax,0x101
0097  syscall
0099  mov    QWORD PTR [rbp-0x8],rax
009d  mov    rax,QWORD PTR [rbp-0x8]
00a1  push   rax
00a2  mov    eax,0x0
00a7  mov    rbx,rax
00aa  pop    rax
00ab  cmp    rax,rbx
00ae  setl   al
00b1  movzx  eax,al
00b4  test   rax,rax
00b7  je Lc7
00bd  mov    eax,0x64
00c2  jmp L116
00c7  mov    rax,QWORD PTR [rbp-0x8]
00cb  push   rax
00cc  movabs rax,0x4011e0
00d6  push   rax
00d7  mov    eax,0x10
00dc  push   rax
00dd  pop    rdx
00de  pop    rsi
00df  pop    rdi
00e0  mov    eax,0x0
00e5  syscall
00e7  mov    QWORD PTR [rbp-0x10],rax
00eb  mov    rax,QWORD PTR [rbp-0x8]
00ef  push   rax
00f0  pop    rdi
00f1  mov    eax,0x3
00f6  syscall
00f8  mov    rax,QWORD PTR [rbp-0x10]
00fc  push   rax
00fd  movabs rax,0x4011e0
0107  movzx  eax,BYTE PTR [rax]
010a  mov    rbx,rax
010d  pop    rax
010e  add    rax,rbx
0111  jmp L116
0116  leave
0117  ret
