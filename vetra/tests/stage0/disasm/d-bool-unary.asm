005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    eax,0x1
006d  test   rax,rax
0070  setne  al
0073  movzx  eax,al
0076  mov    QWORD PTR [rbp-0x8],rax
007a  mov    eax,0x3
007f  movzx  eax,al
0082  mov    QWORD PTR [rbp-0x10],rax
0086  mov    eax,0x0
008b  mov    QWORD PTR [rbp-0x18],rax
008f  mov    rax,QWORD PTR [rbp-0x8]
0093  neg    rax
0096  push   rax
0097  mov    eax,0x0
009c  mov    rbx,rax
009f  pop    rax
00a0  cmp    rax,rbx
00a3  setl   al
00a6  movzx  eax,al
00a9  test   rax,rax
00ac  je Lc7
00b2  mov    rax,QWORD PTR [rbp-0x18]
00b6  push   rax
00b7  mov    eax,0x1
00bc  mov    rbx,rax
00bf  pop    rax
00c0  add    rax,rbx
00c3  mov    QWORD PTR [rbp-0x18],rax
00c7  mov    rax,QWORD PTR [rbp-0x8]
00cb  not    rax
00ce  push   rax
00cf  mov    eax,0x2
00d4  neg    rax
00d7  mov    rbx,rax
00da  pop    rax
00db  cmp    rax,rbx
00de  sete   al
00e1  movzx  eax,al
00e4  test   rax,rax
00e7  je L102
00ed  mov    rax,QWORD PTR [rbp-0x18]
00f1  push   rax
00f2  mov    eax,0x2
00f7  mov    rbx,rax
00fa  pop    rax
00fb  add    rax,rbx
00fe  mov    QWORD PTR [rbp-0x18],rax
0102  mov    rax,QWORD PTR [rbp-0x8]
0106  test   rax,rax
0109  sete   al
010c  movzx  eax,al
010f  push   rax
0110  mov    eax,0x0
0115  mov    rbx,rax
0118  pop    rax
0119  cmp    rax,rbx
011c  sete   al
011f  movzx  eax,al
0122  test   rax,rax
0125  je L140
012b  mov    rax,QWORD PTR [rbp-0x18]
012f  push   rax
0130  mov    eax,0x4
0135  mov    rbx,rax
0138  pop    rax
0139  add    rax,rbx
013c  mov    QWORD PTR [rbp-0x18],rax
0140  mov    rax,QWORD PTR [rbp-0x10]
0144  neg    rax
0147  push   rax
0148  mov    eax,0x0
014d  mov    rbx,rax
0150  pop    rax
0151  cmp    rax,rbx
0154  setl   al
0157  movzx  eax,al
015a  test   rax,rax
015d  je L178
0163  mov    rax,QWORD PTR [rbp-0x18]
0167  push   rax
0168  mov    eax,0x8
016d  mov    rbx,rax
0170  pop    rax
0171  add    rax,rbx
0174  mov    QWORD PTR [rbp-0x18],rax
0178  mov    rax,QWORD PTR [rbp-0x18]
017c  jmp L181
0181  leave
0182  ret
