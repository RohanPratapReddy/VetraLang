# =============================================================================
# win_text.inc : UTF-8 <-> UTF-16, Windows command-line splitting and environment block conversion (pure functions, SysV x86_64 registers).
# vt_win_u8_to_w(src, dst, max_chars) -> chars written (no NUL) or -1       clobbers rax rcx rdx rsi rdi r8 r9
# vt_win_w_to_u8(src, nchars or -1, dst, max_bytes) -> bytes written (no NUL; NUL appended when room)   clobbers rax rcx rdx rsi rdi r8-r10
# vt_win_cmdline(wide_cmdline, buf65536) -> argc ; argv = buf (NULL terminated), strings are UTF-8 inside buf
# vt_win_env_build(wide_block, buf131072) -> char** (NULL terminated, UTF-8 strings inside buf)
# =============================================================================
FUNC vt_win_u8_to_w
    mov r8, rsi
    mov edx, edx
    lea r9, [rsi + rdx*2 - 4]
1:  movzx eax, byte ptr [rdi]
    inc rdi
    test eax, eax
    jz 8f
    cmp rsi, r9
    ja 9f
    cmp eax, 0x80
    jb 7f
    cmp eax, 0xe0
    jb 5f
    cmp eax, 0xf0
    jb 4f
    and eax, 7                      # four-byte sequence -> surrogate pair
    shl eax, 18
    movzx ecx, byte ptr [rdi]
    and ecx, 0x3f
    shl ecx, 12
    or eax, ecx
    movzx ecx, byte ptr [rdi + 1]
    and ecx, 0x3f
    shl ecx, 6
    or eax, ecx
    movzx ecx, byte ptr [rdi + 2]
    and ecx, 0x3f
    or eax, ecx
    add rdi, 3
    sub eax, 0x10000
    mov ecx, eax
    shr ecx, 10
    add ecx, 0xd800
    mov [rsi], cx
    add rsi, 2
    and eax, 0x3ff
    add eax, 0xdc00
    jmp 7f
4:  and eax, 0x0f                   # three bytes
    shl eax, 12
    movzx ecx, byte ptr [rdi]
    and ecx, 0x3f
    shl ecx, 6
    or eax, ecx
    movzx ecx, byte ptr [rdi + 1]
    and ecx, 0x3f
    or eax, ecx
    add rdi, 2
    jmp 7f
5:  and eax, 0x1f                   # two bytes
    shl eax, 6
    movzx ecx, byte ptr [rdi]
    and ecx, 0x3f
    or eax, ecx
    inc rdi
7:  mov [rsi], ax
    add rsi, 2
    jmp 1b
8:  mov word ptr [rsi], 0
    sub rsi, r8
    shr rsi, 1
    mov eax, esi
    ret
9:  mov eax, -1
    ret
ENDF vt_win_u8_to_w

FUNC vt_win_w_to_u8
    mov r8d, esi                    # remaining units (-1 = until NUL)
    mov r9, rdx                     # dst start
    mov r10d, ecx
    lea r10, [rdx + r10 - 5]        # last position where a full sequence (4) + NUL still fits
1:  test r8d, r8d
    jz 8f
    movzx eax, word ptr [rdi]
    add rdi, 2
    cmp esi, -1
    je 2f
    dec r8d
    jmp 3f
2:  test eax, eax
    jz 8f
3:  cmp rdx, r10
    ja 8f
    cmp eax, 0x80
    jb 7f
    cmp eax, 0x800
    jb 6f
    mov ecx, eax
    and ecx, 0xfc00
    cmp ecx, 0xd800
    jne 5f
    movzx ecx, word ptr [rdi]       # high surrogate: combine with the next unit
    add rdi, 2
    cmp esi, -1
    jne 4f
    jmp 4f
4:  and eax, 0x3ff
    shl eax, 10
    and ecx, 0x3ff
    or eax, ecx
    add eax, 0x10000
    mov ecx, eax
    shr ecx, 18
    or ecx, 0xf0
    mov [rdx], cl
    mov ecx, eax
    shr ecx, 12
    and ecx, 0x3f
    or ecx, 0x80
    mov [rdx + 1], cl
    mov ecx, eax
    shr ecx, 6
    and ecx, 0x3f
    or ecx, 0x80
    mov [rdx + 2], cl
    and eax, 0x3f
    or eax, 0x80
    mov [rdx + 3], al
    add rdx, 4
    cmp esi, -1
    je 1b
    sub r8d, 1
    jmp 1b
5:  mov ecx, eax                    # three bytes
    shr ecx, 12
    or ecx, 0xe0
    mov [rdx], cl
    mov ecx, eax
    shr ecx, 6
    and ecx, 0x3f
    or ecx, 0x80
    mov [rdx + 1], cl
    and eax, 0x3f
    or eax, 0x80
    mov [rdx + 2], al
    add rdx, 3
    jmp 1b
6:  mov ecx, eax                    # two bytes
    shr ecx, 6
    or ecx, 0xc0
    mov [rdx], cl
    and eax, 0x3f
    or eax, 0x80
    mov [rdx + 1], al
    add rdx, 2
    jmp 1b
7:  mov [rdx], al
    inc rdx
    jmp 1b
8:  mov byte ptr [rdx], 0
    mov rax, rdx
    sub rax, r9
    ret
ENDF vt_win_w_to_u8

# Command line: first token = program name (quotes only), others use the 2n/2n+1 backslash rules. Temporary UTF-16 argument at buf+2048.
LFUNC vt_win_cmd_emit
    sub rsp, 8
    mov word ptr [rbp], 0
    cmp ebx, 255
    jae 1f
    mov [r13 + rbx*8], r14
    inc ebx
1:  mov rdi, r15
    mov esi, -1
    mov rdx, r14
    mov ecx, 30000
    call vt_win_w_to_u8
    lea r14, [r14 + rax + 1]
    add rsp, 8
    ret
FUNC vt_win_cmdline
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov r12, rdi
    mov r13, rsi
    lea r14, [rsi + 34816]
    lea r15, [rsi + 2048]
    xor ebx, ebx
    mov rbp, r15
    cmp word ptr [r12], 0x22
    jne 3f
    add r12, 2
1:  movzx eax, word ptr [r12]
    test eax, eax
    jz 5f
    add r12, 2
    cmp eax, 0x22
    je 5f
    mov [rbp], ax
    add rbp, 2
    jmp 1b
3:  movzx eax, word ptr [r12]
    test eax, eax
    jz 5f
    cmp eax, 0x20
    je 5f
    cmp eax, 9
    je 5f
    add r12, 2
    mov [rbp], ax
    add rbp, 2
    jmp 3b
5:  call vt_win_cmd_emit
6:  movzx eax, word ptr [r12]        # skip blanks between arguments
    cmp eax, 0x20
    je 7f
    cmp eax, 9
    je 7f
    test eax, eax
    jz 40f
    jmp 8f
7:  add r12, 2
    jmp 6b
8:  mov rbp, r15
    xor r8d, r8d                    # inside quotes
9:  movzx eax, word ptr [r12]
    test eax, eax
    jz 30f
    cmp eax, 0x5c
    jne 20f
    xor ecx, ecx                    # count backslashes
10: cmp word ptr [r12], 0x5c
    jne 11f
    inc ecx
    add r12, 2
    jmp 10b
11: cmp word ptr [r12], 0x22
    jne 14f
    mov edx, ecx
    shr edx, 1
12: test edx, edx                   # n/2 literal backslashes
    jz 13f
    mov word ptr [rbp], 0x5c
    add rbp, 2
    dec edx
    jmp 12b
13: add r12, 2
    test cl, 1
    jz 15f
    mov word ptr [rbp], 0x22        # odd: escaped quote
    add rbp, 2
    jmp 9b
15: xor r8d, 1                      # even: quote toggles
    jmp 9b
14: test ecx, ecx                   # backslashes not followed by a quote are literal
    jz 9b
    mov word ptr [rbp], 0x5c
    add rbp, 2
    dec ecx
    jmp 14b
20: cmp eax, 0x22
    jne 21f
    xor r8d, 1
    add r12, 2
    jmp 9b
21: test r8d, r8d
    jnz 22f
    cmp eax, 0x20
    je 30f
    cmp eax, 9
    je 30f
22: mov [rbp], ax
    add rbp, 2
    add r12, 2
    jmp 9b
30: call vt_win_cmd_emit
    jmp 6b
40: mov qword ptr [r13 + rbx*8], 0
    mov eax, ebx
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
ENDF vt_win_cmdline

# vt_win_env_build(block, buf) : pointer array (4095 entries max) in the first 32 KiB, UTF-8 strings after it.
FUNC vt_win_env_build
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13, rsi
    lea r14, [rsi + 32768]
    xor ebx, ebx
1:  cmp word ptr [r12], 0
    je 3f
    cmp ebx, 4094
    jae 3f
    mov [r13 + rbx*8], r14
    inc ebx
    mov rdi, r12
    mov esi, -1
    mov rdx, r14
    mov ecx, 8000
    call vt_win_w_to_u8
    lea r14, [r14 + rax + 1]
2:  cmp word ptr [r12], 0           # advance past this wide string
    lea r12, [r12 + 2]
    jne 2b
    jmp 1b
3:  mov qword ptr [r13 + rbx*8], 0
    mov rax, r13
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
ENDF vt_win_env_build
