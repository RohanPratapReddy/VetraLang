005d  push   rbp
005e  mov    rbp,rsp
0061  sub    rsp,0x10
0068  mov    QWORD PTR [rbp-0x8],rdi
006c  movabs rax,0x401190
0076  push   rax
0077  movabs rax,0x401190
0081  mov    rax,QWORD PTR [rax]
0084  push   rax
0085  mov    rax,QWORD PTR [rbp-0x8]
0089  mov    rbx,rax
008c  pop    rax
008d  add    rax,rbx
0090  mov    rdx,rax
0093  pop    rax
0094  mov    QWORD PTR [rax],rdx
0097  xor    eax,eax
0099  leave
009a  ret
009b  push   rbp
009c  mov    rbp,rsp
009f  sub    rsp,0x0
00a6  mov    eax,0x5
00ab  push   rax
00ac  pop    rdi
00ad  call L5d
00b2  mov    eax,0x7
00b7  push   rax
00b8  pop    rdi
00b9  call L5d
00be  mov    eax,0x1e
00c3  push   rax
00c4  pop    rdi
00c5  call L5d
00ca  movabs rax,0x401190
00d4  mov    rax,QWORD PTR [rax]
00d7  jmp Ldc
00dc  leave
00dd  ret
