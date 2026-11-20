# =============================================================================
# win_text_x86_32.inc : UTF-8 <-> UTF-16, command-line splitting and environment conversion for the i386 Windows kit (cdecl, pure functions).
# vt_win_u8_to_w(src, dst, max_chars) -> chars (no NUL) or -1
# vt_win_w_to_u8(src, nchars or -1, dst, max_bytes) -> bytes (NUL appended when room)
# vt_win_cmdline(wide_cmdline, buf65536) -> argc ; vt_win_env_build(wide_block, buf131072) -> char**
# =============================================================================
FUNC vt_win_u8_to_w
    push ebx
    push esi
    push edi
    mov esi, [esp + 16]
    mov edi, [esp + 20]
    mov ecx, [esp + 24]
    mov ebx, edi
    lea ecx, [edi + ecx*2 - 4]      # last position that still leaves room for a pair + NUL
1:  movzx eax, byte ptr [esi]
    inc esi
    test eax, eax
    jz 8f
    cmp edi, ecx
    ja 9f
    cmp eax, 0x80
    jb 7f
    cmp eax, 0xe0
    jb 5f
    cmp eax, 0xf0
    jb 4f
    and eax, 7                      # four bytes -> surrogate pair
    shl eax, 18
    movzx edx, byte ptr [esi]
    and edx, 0x3f
    shl edx, 12
    or eax, edx
    movzx edx, byte ptr [esi + 1]
    and edx, 0x3f
    shl edx, 6
    or eax, edx
    movzx edx, byte ptr [esi + 2]
    and edx, 0x3f
    or eax, edx
    add esi, 3
    sub eax, 0x10000
    mov edx, eax
    shr edx, 10
    add edx, 0xd800
    mov [edi], dx
    add edi, 2
    and eax, 0x3ff
    add eax, 0xdc00
    jmp 7f
4:  and eax, 0x0f
    shl eax, 12
    movzx edx, byte ptr [esi]
    and edx, 0x3f
    shl edx, 6
    or eax, edx
    movzx edx, byte ptr [esi + 1]
    and edx, 0x3f
    or eax, edx
    add esi, 2
    jmp 7f
5:  and eax, 0x1f
    shl eax, 6
    movzx edx, byte ptr [esi]
    and edx, 0x3f
    or eax, edx
    inc esi
7:  mov [edi], ax
    add edi, 2
    jmp 1b
8:  mov word ptr [edi], 0
    sub edi, ebx
    shr edi, 1
    mov eax, edi
    jmp 10f
9:  mov eax, -1
10: pop edi
    pop esi
    pop ebx
    ret
ENDF vt_win_u8_to_w

FUNC vt_win_w_to_u8
    push ebx
    push esi
    push edi
    push ebp
    mov esi, [esp + 20]
    mov ebx, [esp + 24]             # remaining units or -1
    mov edi, [esp + 28]
    mov ebp, edi                    # dst start
    mov ecx, [esp + 32]
    lea ecx, [edi + ecx - 5]
1:  test ebx, ebx
    jz 8f
    movzx eax, word ptr [esi]
    add esi, 2
    cmp dword ptr [esp + 24], -1
    je 2f
    dec ebx
    jmp 3f
2:  test eax, eax
    jz 8f
3:  cmp edi, ecx
    ja 8f
    cmp eax, 0x80
    jb 7f
    cmp eax, 0x800
    jb 6f
    mov edx, eax
    and edx, 0xfc00
    cmp edx, 0xd800
    jne 5f
    movzx edx, word ptr [esi]       # surrogate pair
    add esi, 2
    cmp dword ptr [esp + 24], -1
    je 4f
    dec ebx
4:  and eax, 0x3ff
    shl eax, 10
    and edx, 0x3ff
    or eax, edx
    add eax, 0x10000
    mov edx, eax
    shr edx, 18
    or edx, 0xf0
    mov [edi], dl
    mov edx, eax
    shr edx, 12
    and edx, 0x3f
    or edx, 0x80
    mov [edi + 1], dl
    mov edx, eax
    shr edx, 6
    and edx, 0x3f
    or edx, 0x80
    mov [edi + 2], dl
    and eax, 0x3f
    or eax, 0x80
    mov [edi + 3], al
    add edi, 4
    jmp 1b
5:  mov edx, eax
    shr edx, 12
    or edx, 0xe0
    mov [edi], dl
    mov edx, eax
    shr edx, 6
    and edx, 0x3f
    or edx, 0x80
    mov [edi + 1], dl
    and eax, 0x3f
    or eax, 0x80
    mov [edi + 2], al
    add edi, 3
    jmp 1b
6:  mov edx, eax
    shr edx, 6
    or edx, 0xc0
    mov [edi], dl
    and eax, 0x3f
    or eax, 0x80
    mov [edi + 1], al
    add edi, 2
    jmp 1b
7:  mov [edi], al
    inc edi
    jmp 1b
8:  mov byte ptr [edi], 0
    mov eax, edi
    sub eax, ebp
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret
ENDF vt_win_w_to_u8

# vt_win_cmdline: temporary UTF-16 argument at buf+2048, UTF-8 strings from buf+34816, argv array at buf. Locals: argc [ebp-16], u8 ptr [ebp-20], tmp start [ebp-24].
.macro CMD_EMIT
    mov word ptr [edi], 0
    mov eax, [ebp - 16]
    cmp eax, 255
    jae 1f
    mov ecx, [ebp - 20]
    mov edx, [ebp + 12]
    mov [edx + eax*4], ecx
    inc dword ptr [ebp - 16]
1:  push 30000
    push dword ptr [ebp - 20]
    push -1
    push dword ptr [ebp - 24]
    call vt_win_w_to_u8
    add esp, 16
    mov ecx, [ebp - 20]
    lea ecx, [ecx + eax + 1]
    mov [ebp - 20], ecx
    mov edi, [ebp - 24]
.endm
FUNC vt_win_cmdline
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 24
    mov esi, [ebp + 8]
    mov eax, [ebp + 12]
    mov dword ptr [ebp - 16], 0
    lea ecx, [eax + 34816]
    mov [ebp - 20], ecx
    lea edi, [eax + 2048]
    mov [ebp - 24], edi
    cmp word ptr [esi], 0x22
    jne 3f
    add esi, 2
1:  movzx eax, word ptr [esi]
    test eax, eax
    jz 5f
    add esi, 2
    cmp eax, 0x22
    je 5f
    mov [edi], ax
    add edi, 2
    jmp 1b
3:  movzx eax, word ptr [esi]
    test eax, eax
    jz 5f
    cmp eax, 0x20
    je 5f
    cmp eax, 9
    je 5f
    add esi, 2
    mov [edi], ax
    add edi, 2
    jmp 3b
5:  CMD_EMIT
6:  movzx eax, word ptr [esi]
    cmp eax, 0x20
    je 7f
    cmp eax, 9
    je 7f
    test eax, eax
    jz 40f
    jmp 8f
7:  add esi, 2
    jmp 6b
8:  xor edx, edx
9:  movzx eax, word ptr [esi]
    test eax, eax
    jz 30f
    cmp eax, 0x5c
    jne 20f
    xor ecx, ecx
10: cmp word ptr [esi], 0x5c
    jne 11f
    inc ecx
    add esi, 2
    jmp 10b
11: cmp word ptr [esi], 0x22
    jne 14f
    mov eax, ecx
    shr eax, 1
12: test eax, eax
    jz 13f
    mov word ptr [edi], 0x5c
    add edi, 2
    dec eax
    jmp 12b
13: add esi, 2
    test cl, 1
    jz 15f
    mov word ptr [edi], 0x22
    add edi, 2
    jmp 9b
15: xor edx, 1
    jmp 9b
14: test ecx, ecx
    jz 9b
    mov word ptr [edi], 0x5c
    add edi, 2
    dec ecx
    jmp 14b
20: cmp eax, 0x22
    jne 21f
    xor edx, 1
    add esi, 2
    jmp 9b
21: test edx, edx
    jnz 22f
    cmp eax, 0x20
    je 30f
    cmp eax, 9
    je 30f
22: mov [edi], ax
    add edi, 2
    add esi, 2
    jmp 9b
30: CMD_EMIT
    jmp 6b
40: mov edx, [ebp + 12]
    mov eax, [ebp - 16]
    mov dword ptr [edx + eax*4], 0
    add esp, 24
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret
ENDF vt_win_cmdline

# vt_win_env_build(block, buf) : pointer array (4095 entries) in the first 32 KiB, UTF-8 strings after it
FUNC vt_win_env_build
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    mov esi, [ebp + 8]
    mov edi, [ebp + 12]
    lea ebx, [edi + 32768]
    xor edx, edx
1:  cmp word ptr [esi], 0
    je 3f
    cmp edx, 4094
    jae 3f
    mov [edi + edx*4], ebx
    inc edx
    push edx
    push 8000
    push ebx
    push -1
    push esi
    call vt_win_w_to_u8
    add esp, 16
    pop edx
    lea ebx, [ebx + eax + 1]
2:  cmp word ptr [esi], 0
    lea esi, [esi + 2]
    jne 2b
    jmp 1b
3:  mov dword ptr [edi + edx*4], 0
    mov eax, edi
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret
ENDF vt_win_env_build
