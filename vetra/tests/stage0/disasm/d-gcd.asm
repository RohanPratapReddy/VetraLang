005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x20
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    QWORD PTR [rbp-0x10],rsi
0070  mov    rax,QWORD PTR [rbp-0x10]
0074  push   rax
0075  mov    eax,0x0
007a  mov    rbx,rax
007d  pop    rax
007e  cmp    rax,rbx
0081  setne  al
0084  movzx  eax,al
0087  test   rax,rax
008a  je Lf3
0090  mov    rax,QWORD PTR [rbp-0x8]
0094  push   rax
0095  mov    rax,QWORD PTR [rbp-0x10]
0099  mov    rbx,rax
009c  pop    rax
009d  test   rbx,rbx
00a0  je L18
00a6  cmp    rbx,0xffffffffffffffff
00aa  jne Lbf
00ac  movabs rcx,0x8000000000000000
00b6  cmp    rax,rcx
00b9  je L18
00bf  cqo
00c1  idiv   rbx
00c4  test   rdx,rdx
00c7  je Ld7
00c9  mov    rcx,rdx
00cc  xor    rcx,rbx
00cf  jns Ld7
00d1  dec    rax
00d4  add    rdx,rbx
00d7  mov    rax,rdx
00da  mov    QWORD PTR [rbp-0x18],rax
00de  mov    rax,QWORD PTR [rbp-0x10]
00e2  mov    QWORD PTR [rbp-0x8],rax
00e6  mov    rax,QWORD PTR [rbp-0x18]
00ea  mov    QWORD PTR [rbp-0x10],rax
00ee  jmp L70
00f3  mov    rax,QWORD PTR [rbp-0x8]
00f7  jmp Lfc
00fc  leave
00fd  ret
00fe  push   rbp
00ff  mov    rbp,rsp
0102  sub    rsp,0x0
0109  mov    eax,0x42f
010e  push   rax
010f  mov    eax,0x1ce
0114  push   rax
0115  pop    rsi
0116  pop    rdi
0117  call L5d
011c  push   rax
011d  mov    eax,0x11
0122  push   rax
0123  mov    eax,0x5
0128  push   rax
0129  pop    rsi
012a  pop    rdi
012b  sub    rsp,0x8
012f  call L5d
0134  add    rsp,0x8
0138  mov    rbx,rax
013b  pop    rax
013c  add    rax,rbx
013f  jmp L144
0144  leave
0145  ret
