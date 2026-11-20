005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x0
0068  movabs rax,0x4011a0
0072  push   rax
0073  mov    eax,0x48
0078  mov    rdx,rax
007b  pop    rax
007c  mov    BYTE PTR [rax],dl
007e  movabs rax,0x4011a0
0088  push   rax
0089  mov    eax,0x1
008e  mov    rbx,rax
0091  pop    rax
0092  add    rax,rbx
0095  push   rax
0096  mov    eax,0x69
009b  mov    rdx,rax
009e  pop    rax
009f  mov    BYTE PTR [rax],dl
00a1  movabs rax,0x4011a0
00ab  push   rax
00ac  mov    eax,0x2
00b1  mov    rbx,rax
00b4  pop    rax
00b5  add    rax,rbx
00b8  push   rax
00b9  mov    eax,0xa
00be  mov    rdx,rax
00c1  pop    rax
00c2  mov    BYTE PTR [rax],dl
00c4  mov    eax,0x1
00c9  push   rax
00ca  movabs rax,0x4011a0
00d4  push   rax
00d5  mov    eax,0x3
00da  push   rax
00db  pop    rdx
00dc  pop    rsi
00dd  pop    rdi
00de  mov    eax,0x1
00e3  syscall
00e5  jmp Lea
00ea  leave
00eb  ret
