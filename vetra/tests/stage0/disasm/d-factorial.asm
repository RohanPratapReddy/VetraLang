005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  mov    rax,QWORD PTR [rbp-0x8]
0070  push   rax
0071  mov    eax,0x1
0076  mov    rbx,rax
0079  pop    rax
007a  cmp    rax,rbx
007d  setle  al
0080  movzx  eax,al
0083  test   rax,rax
0086  je L96
008c  mov    eax,0x1
0091  jmp Lc8
0096  mov    rax,QWORD PTR [rbp-0x8]
009a  push   rax
009b  mov    rax,QWORD PTR [rbp-0x8]
009f  push   rax
00a0  mov    eax,0x1
00a5  mov    rbx,rax
00a8  pop    rax
00a9  sub    rax,rbx
00ac  push   rax
00ad  pop    rdi
00ae  sub    rsp,0x8
00b2  call L5d
00b7  add    rsp,0x8
00bb  mov    rbx,rax
00be  pop    rax
00bf  imul   rax,rbx
00c3  jmp Lc8
00c8  leave
00c9  ret
00ca  push   rbp
00cb  mov    rbp,rsp
00ce  sub    rsp,0x0
00d5  mov    eax,0xa
00da  push   rax
00db  pop    rdi
00dc  call L5d
00e1  push   rax
00e2  mov    eax,0x7080
00e7  mov    rbx,rax
00ea  pop    rax
00eb  test   rbx,rbx
00ee  je L18
00f4  cmp    rbx,0xffffffffffffffff
00f8  jne L10d
00fa  movabs rcx,0x8000000000000000
0104  cmp    rax,rcx
0107  je L18
010d  cqo
010f  idiv   rbx
0112  test   rdx,rdx
0115  je L125
0117  mov    rcx,rdx
011a  xor    rcx,rbx
011d  jns L125
011f  dec    rax
0122  add    rdx,rbx
0125  jmp L12a
012a  leave
012b  ret
