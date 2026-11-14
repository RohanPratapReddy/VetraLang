005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    eax,0x0
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x0
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    rax,QWORD PTR [rbp-0x8]
007e  push   rax
007f  mov    eax,0x14
0084  mov    rbx,rax
0087  pop    rax
0088  cmp    rax,rbx
008b  setl   al
008e  movzx  eax,al
0091  test   rax,rax
0094  je L159
009a  mov    rax,QWORD PTR [rbp-0x8]
009e  push   rax
009f  mov    eax,0x1
00a4  mov    rbx,rax
00a7  pop    rax
00a8  add    rax,rbx
00ab  mov    QWORD PTR [rbp-0x8],rax
00af  mov    rax,QWORD PTR [rbp-0x8]
00b3  push   rax
00b4  mov    eax,0x3
00b9  mov    rbx,rax
00bc  pop    rax
00bd  test   rbx,rbx
00c0  je L18
00c6  cmp    rbx,0xffffffffffffffff
00ca  jne Ldf
00cc  movabs rcx,0x8000000000000000
00d6  cmp    rax,rcx
00d9  je L18
00df  cqo
00e1  idiv   rbx
00e4  test   rdx,rdx
00e7  je Lf7
00e9  mov    rcx,rdx
00ec  xor    rcx,rbx
00ef  jns Lf7
00f1  dec    rax
00f4  add    rdx,rbx
00f7  mov    rax,rdx
00fa  push   rax
00fb  mov    eax,0x0
0100  mov    rbx,rax
0103  pop    rax
0104  cmp    rax,rbx
0107  sete   al
010a  movzx  eax,al
010d  test   rax,rax
0110  je L11b
0116  jmp L7a
011b  mov    rax,QWORD PTR [rbp-0x8]
011f  push   rax
0120  mov    eax,0xf
0125  mov    rbx,rax
0128  pop    rax
0129  cmp    rax,rbx
012c  setg   al
012f  movzx  eax,al
0132  test   rax,rax
0135  je L140
013b  jmp L159
0140  mov    rax,QWORD PTR [rbp-0x10]
0144  push   rax
0145  mov    rax,QWORD PTR [rbp-0x8]
0149  mov    rbx,rax
014c  pop    rax
014d  add    rax,rbx
0150  mov    QWORD PTR [rbp-0x10],rax
0154  jmp L7a
0159  mov    rax,QWORD PTR [rbp-0x10]
015d  jmp L162
0162  leave
0163  ret
