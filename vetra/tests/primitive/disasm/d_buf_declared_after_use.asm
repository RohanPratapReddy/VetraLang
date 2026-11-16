005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  movabs rax,0x4011c0
0076  push   rax
0077  mov    rax,QWORD PTR [rbp-0x8]
007b  mov    rdx,rax
007e  pop    rax
007f  mov    BYTE PTR [rax],dl
0081  movabs rax,0x4011d0
008b  push   rax
008c  mov    eax,0x8
0091  mov    rbx,rax
0094  pop    rax
0095  add    rax,rbx
0098  push   rax
0099  mov    rax,QWORD PTR [rbp-0x8]
009d  push   rax
009e  mov    eax,0x2
00a3  mov    rbx,rax
00a6  pop    rax
00a7  imul   rax,rbx
00ab  mov    rdx,rax
00ae  pop    rax
00af  mov    QWORD PTR [rax],rdx
00b2  xor    eax,eax
00b4  leave
00b5  ret
00b6  push   rbp
00b7  mov    rbp,rsp
00ba  sub    rsp,0x0
00c1  mov    eax,0x15
00c6  push   rax
00c7  pop    rdi
00c8  call L5d
00cd  movabs rax,0x4011c0
00d7  movzx  eax,BYTE PTR [rax]
00da  push   rax
00db  movabs rax,0x4011d0
00e5  push   rax
00e6  mov    eax,0x8
00eb  mov    rbx,rax
00ee  pop    rax
00ef  add    rax,rbx
00f2  mov    rax,QWORD PTR [rax]
00f5  mov    rbx,rax
00f8  pop    rax
00f9  add    rax,rbx
00fc  jmp L101
0101  leave
0102  ret
