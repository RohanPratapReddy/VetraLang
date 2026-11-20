005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  movabs rax,0x401290
0076  push   rax
0077  movabs rax,0x401290
0081  movzx  eax,BYTE PTR [rax]
0084  push   rax
0085  mov    eax,0x1
008a  mov    rbx,rax
008d  pop    rax
008e  add    rax,rbx
0091  mov    rdx,rax
0094  pop    rax
0095  mov    BYTE PTR [rax],dl
0097  mov    rax,QWORD PTR [rbp-0x8]
009b  jmp La0
00a0  leave
00a1  ret
00a2  push   rbp
00a3  mov    rbp,rsp
00a6  sub    rsp,0x10
00ad  mov    eax,0x0
00b2  mov    QWORD PTR [rbp-0x8],rax
00b6  mov    eax,0x0
00bb  push   rax
00bc  pop    rdi
00bd  call L5d
00c2  test   rax,rax
00c5  je Le0
00cb  mov    eax,0x1
00d0  push   rax
00d1  pop    rdi
00d2  call L5d
00d7  test   rax,rax
00da  setne  al
00dd  movzx  eax,al
00e0  test   rax,rax
00e3  je Lf2
00e9  mov    eax,0x64
00ee  mov    QWORD PTR [rbp-0x8],rax
00f2  mov    eax,0x1
00f7  push   rax
00f8  pop    rdi
00f9  call L5d
00fe  test   rax,rax
0101  je L111
0107  mov    eax,0x1
010c  jmp L126
0111  mov    eax,0x1
0116  push   rax
0117  pop    rdi
0118  call L5d
011d  test   rax,rax
0120  setne  al
0123  movzx  eax,al
0126  test   rax,rax
0129  je L144
012f  mov    rax,QWORD PTR [rbp-0x8]
0133  push   rax
0134  mov    eax,0xa
0139  mov    rbx,rax
013c  pop    rax
013d  add    rax,rbx
0140  mov    QWORD PTR [rbp-0x8],rax
0144  mov    eax,0x0
0149  push   rax
014a  pop    rdi
014b  call L5d
0150  test   rax,rax
0153  je L163
0159  mov    eax,0x1
015e  jmp L178
0163  mov    eax,0x0
0168  push   rax
0169  pop    rdi
016a  call L5d
016f  test   rax,rax
0172  setne  al
0175  movzx  eax,al
0178  test   rax,rax
017b  je L196
0181  mov    rax,QWORD PTR [rbp-0x8]
0185  push   rax
0186  mov    eax,0x32
018b  mov    rbx,rax
018e  pop    rax
018f  add    rax,rbx
0192  mov    QWORD PTR [rbp-0x8],rax
0196  mov    rax,QWORD PTR [rbp-0x8]
019a  push   rax
019b  movabs rax,0x401290
01a5  movzx  eax,BYTE PTR [rax]
01a8  push   rax
01a9  mov    eax,0x64
01ae  mov    rbx,rax
01b1  pop    rax
01b2  imul   rax,rbx
01b6  push   rax
01b7  mov    eax,0x64
01bc  mov    rbx,rax
01bf  pop    rax
01c0  test   rbx,rbx
01c3  je L18
01c9  xor    edx,edx
01cb  div    rbx
01ce  mov    rbx,rax
01d1  pop    rax
01d2  add    rax,rbx
01d5  jmp L1da
01da  leave
01db  ret
