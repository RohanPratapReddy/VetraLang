005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    rax,QWORD PTR [rbp-0x8]
0074  push   rax
0075  mov    eax,0x0
007a  mov    rbx,rax
007d  pop    rax
007e  cmp    rax,rbx
0081  sete   al
0084  movzx  eax,al
0087  test   rax,rax
008a  je La6
0090  mov    rax,QWORD PTR [rbp-0x10]
0094  push   rax
0095  mov    eax,0x1
009a  mov    rbx,rax
009d  pop    rax
009e  add    rax,rbx
00a1  jmp L12f
00a6  mov    rax,QWORD PTR [rbp-0x10]
00aa  push   rax
00ab  mov    eax,0x0
00b0  mov    rbx,rax
00b3  pop    rax
00b4  cmp    rax,rbx
00b7  sete   al
00ba  movzx  eax,al
00bd  test   rax,rax
00c0  je Lea
00c6  mov    rax,QWORD PTR [rbp-0x8]
00ca  push   rax
00cb  mov    eax,0x1
00d0  mov    rbx,rax
00d3  pop    rax
00d4  sub    rax,rbx
00d7  push   rax
00d8  mov    eax,0x1
00dd  push   rax
00de  pop    rsi
00df  pop    rdi
00e0  call L5d
00e5  jmp L12f
00ea  mov    rax,QWORD PTR [rbp-0x8]
00ee  push   rax
00ef  mov    eax,0x1
00f4  mov    rbx,rax
00f7  pop    rax
00f8  sub    rax,rbx
00fb  push   rax
00fc  mov    rax,QWORD PTR [rbp-0x8]
0100  push   rax
0101  mov    rax,QWORD PTR [rbp-0x10]
0105  push   rax
0106  mov    eax,0x1
010b  mov    rbx,rax
010e  pop    rax
010f  sub    rax,rbx
0112  push   rax
0113  pop    rsi
0114  pop    rdi
0115  sub    rsp,0x8
0119  call L5d
011e  add    rsp,0x8
0122  push   rax
0123  pop    rsi
0124  pop    rdi
0125  call L5d
012a  jmp L12f
012f  leave
0130  ret
0131  push   rbp
0132  mov    rbp,rsp
0135  sub    rsp,0x0
013c  mov    eax,0x2
0141  push   rax
0142  mov    eax,0x3
0147  push   rax
0148  pop    rsi
0149  pop    rdi
014a  call L5d
014f  jmp L154
0154  leave
0155  ret
