005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0x0
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x0
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    rax,QWORD PTR [rbp-0x8]
007e  push   rax
007f  mov    eax,0xa
0084  mov    rbx,rax
0087  pop    rax
0088  cmp    rax,rbx
008b  setl   al
008e  movzx  eax,al
0091  test   rax,rax
0094  je L13c
009a  mov    eax,0x0
009f  mov    QWORD PTR [rbp-0x18],rax
00a3  mov    rax,QWORD PTR [rbp-0x18]
00a7  push   rax
00a8  mov    eax,0xa
00ad  mov    rbx,rax
00b0  pop    rax
00b1  cmp    rax,rbx
00b4  setl   al
00b7  movzx  eax,al
00ba  test   rax,rax
00bd  je L122
00c3  mov    rax,QWORD PTR [rbp-0x18]
00c7  push   rax
00c8  mov    rax,QWORD PTR [rbp-0x8]
00cc  mov    rbx,rax
00cf  pop    rax
00d0  cmp    rax,rbx
00d3  setg   al
00d6  movzx  eax,al
00d9  test   rax,rax
00dc  je Le7
00e2  jmp L122
00e7  mov    rax,QWORD PTR [rbp-0x10]
00eb  push   rax
00ec  mov    rax,QWORD PTR [rbp-0x8]
00f0  push   rax
00f1  mov    rax,QWORD PTR [rbp-0x18]
00f5  mov    rbx,rax
00f8  pop    rax
00f9  imul   rax,rbx
00fd  mov    rbx,rax
0100  pop    rax
0101  add    rax,rbx
0104  mov    QWORD PTR [rbp-0x10],rax
0108  mov    rax,QWORD PTR [rbp-0x18]
010c  push   rax
010d  mov    eax,0x1
0112  mov    rbx,rax
0115  pop    rax
0116  add    rax,rbx
0119  mov    QWORD PTR [rbp-0x18],rax
011d  jmp La3
0122  mov    rax,QWORD PTR [rbp-0x8]
0126  push   rax
0127  mov    eax,0x1
012c  mov    rbx,rax
012f  pop    rax
0130  add    rax,rbx
0133  mov    QWORD PTR [rbp-0x8],rax
0137  jmp L7a
013c  mov    rax,QWORD PTR [rbp-0x10]
0140  push   rax
0141  mov    eax,0x100
0146  mov    rbx,rax
0149  pop    rax
014a  test   rbx,rbx
014d  je L18
0153  cmp    rbx,0xffffffffffffffff
0157  jne L16c
0159  movabs rcx,0x8000000000000000
0163  cmp    rax,rcx
0166  je L18
016c  cqo
016e  idiv   rbx
0171  test   rdx,rdx
0174  je L184
0176  mov    rcx,rdx
0179  xor    rcx,rbx
017c  jns L184
017e  dec    rax
0181  add    rdx,rbx
0184  mov    rax,rdx
0187  jmp L18c
018c  leave
018d  ret
