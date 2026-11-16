005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x0
0068  mov    eax,0x4d
006d  push   rax
006e  mov    eax,0x1
0073  mov    rbx,rax
0076  pop    rax
0077  add    rax,rbx
007a  xor    eax,eax
007c  leave
007d  ret
