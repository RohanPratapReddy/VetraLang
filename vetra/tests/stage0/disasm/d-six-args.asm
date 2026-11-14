005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x30
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    QWORD PTR [rbp-0x18],rdx
0074  mov    QWORD PTR [rbp-0x20],rcx
0078  mov    QWORD PTR [rbp-0x28],r8
007c  mov    QWORD PTR [rbp-0x30],r9
0080  mov    rax,QWORD PTR [rbp-0x8]
0084  push   rax
0085  mov    rax,QWORD PTR [rbp-0x10]
0089  push   rax
008a  mov    eax,0x2
008f  mov    rbx,rax
0092  pop    rax
0093  imul   rax,rbx
0097  mov    rbx,rax
009a  pop    rax
009b  add    rax,rbx
009e  push   rax
009f  mov    rax,QWORD PTR [rbp-0x18]
00a3  push   rax
00a4  mov    eax,0x3
00a9  mov    rbx,rax
00ac  pop    rax
00ad  imul   rax,rbx
00b1  mov    rbx,rax
00b4  pop    rax
00b5  add    rax,rbx
00b8  push   rax
00b9  mov    rax,QWORD PTR [rbp-0x20]
00bd  push   rax
00be  mov    eax,0x4
00c3  mov    rbx,rax
00c6  pop    rax
00c7  imul   rax,rbx
00cb  mov    rbx,rax
00ce  pop    rax
00cf  add    rax,rbx
00d2  push   rax
00d3  mov    rax,QWORD PTR [rbp-0x28]
00d7  push   rax
00d8  mov    eax,0x5
00dd  mov    rbx,rax
00e0  pop    rax
00e1  imul   rax,rbx
00e5  mov    rbx,rax
00e8  pop    rax
00e9  add    rax,rbx
00ec  push   rax
00ed  mov    rax,QWORD PTR [rbp-0x30]
00f1  push   rax
00f2  mov    eax,0x6
00f7  mov    rbx,rax
00fa  pop    rax
00fb  imul   rax,rbx
00ff  mov    rbx,rax
0102  pop    rax
0103  add    rax,rbx
0106  jmp L10b
010b  leave
010c  ret
010d  push   rbp
010e  mov    rbp,rsp
0111  sub    rsp,0x0
0118  mov    eax,0x1
011d  push   rax
011e  mov    eax,0x2
0123  push   rax
0124  mov    eax,0x3
0129  push   rax
012a  mov    eax,0x4
012f  push   rax
0130  mov    eax,0x5
0135  push   rax
0136  mov    eax,0x6
013b  push   rax
013c  pop    r9
013e  pop    r8
0140  pop    rcx
0141  pop    rdx
0142  pop    rsi
0143  pop    rdi
0144  call L5d
0149  push   rax
014a  mov    eax,0x6
014f  push   rax
0150  mov    eax,0x5
0155  push   rax
0156  mov    eax,0x4
015b  push   rax
015c  mov    eax,0x3
0161  push   rax
0162  mov    eax,0x2
0167  push   rax
0168  mov    eax,0x1
016d  push   rax
016e  pop    r9
0170  pop    r8
0172  pop    rcx
0173  pop    rdx
0174  pop    rsi
0175  pop    rdi
0176  sub    rsp,0x8
017a  call L5d
017f  add    rsp,0x8
0183  mov    rbx,rax
0186  pop    rax
0187  add    rax,rbx
018a  jmp L18f
018f  leave
0190  ret
