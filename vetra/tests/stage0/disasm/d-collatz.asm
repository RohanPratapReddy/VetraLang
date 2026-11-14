005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    eax,0x1b
006d  mov    QWORD PTR [rbp-0x8],rax
0071  mov    eax,0x0
0076  mov    QWORD PTR [rbp-0x10],rax
007a  mov    rax,QWORD PTR [rbp-0x8]
007e  push   rax
007f  mov    eax,0x1
0084  mov    rbx,rax
0087  pop    rax
0088  cmp    rax,rbx
008b  setne  al
008e  movzx  eax,al
0091  test   rax,rax
0094  je L18f
009a  mov    rax,QWORD PTR [rbp-0x8]
009e  push   rax
009f  mov    eax,0x2
00a4  mov    rbx,rax
00a7  pop    rax
00a8  test   rbx,rbx
00ab  je L18
00b1  cmp    rbx,0xffffffffffffffff
00b5  jne Lca
00b7  movabs rcx,0x8000000000000000
00c1  cmp    rax,rcx
00c4  je L18
00ca  cqo
00cc  idiv   rbx
00cf  test   rdx,rdx
00d2  je Le2
00d4  mov    rcx,rdx
00d7  xor    rcx,rbx
00da  jns Le2
00dc  dec    rax
00df  add    rdx,rbx
00e2  mov    rax,rdx
00e5  push   rax
00e6  mov    eax,0x0
00eb  mov    rbx,rax
00ee  pop    rax
00ef  cmp    rax,rbx
00f2  sete   al
00f5  movzx  eax,al
00f8  test   rax,rax
00fb  je L152
0101  mov    rax,QWORD PTR [rbp-0x8]
0105  push   rax
0106  mov    eax,0x2
010b  mov    rbx,rax
010e  pop    rax
010f  test   rbx,rbx
0112  je L18
0118  cmp    rbx,0xffffffffffffffff
011c  jne L131
011e  movabs rcx,0x8000000000000000
0128  cmp    rax,rcx
012b  je L18
0131  cqo
0133  idiv   rbx
0136  test   rdx,rdx
0139  je L149
013b  mov    rcx,rdx
013e  xor    rcx,rbx
0141  jns L149
0143  dec    rax
0146  add    rdx,rbx
0149  mov    QWORD PTR [rbp-0x8],rax
014d  jmp L175
0152  mov    eax,0x3
0157  push   rax
0158  mov    rax,QWORD PTR [rbp-0x8]
015c  mov    rbx,rax
015f  pop    rax
0160  imul   rax,rbx
0164  push   rax
0165  mov    eax,0x1
016a  mov    rbx,rax
016d  pop    rax
016e  add    rax,rbx
0171  mov    QWORD PTR [rbp-0x8],rax
0175  mov    rax,QWORD PTR [rbp-0x10]
0179  push   rax
017a  mov    eax,0x1
017f  mov    rbx,rax
0182  pop    rax
0183  add    rax,rbx
0186  mov    QWORD PTR [rbp-0x10],rax
018a  jmp L7a
018f  mov    rax,QWORD PTR [rbp-0x10]
0193  jmp L198
0198  leave
0199  ret
