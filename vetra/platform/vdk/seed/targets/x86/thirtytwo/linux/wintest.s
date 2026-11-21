# wintest.s : native test of the i386 Windows text helpers (win_text_x86_32.inc) on x86_32 linux; not part of the kit images.
.include "target.inc"
.include "common/x86_32.inc"
.include "common/unix_consts.inc"
.include "common/win_text_x86_32.inc"
SECT_RODATA
u8_sample:  .byte 0xc3, 0xa9, 0xe2, 0x82, 0xac, 0xf0, 0x9d, 0x84, 0x9e, 0
.set u8_sample_len, 9
cmd_u8:     .asciz "\"C:\\prog dir\\a.exe\" a \"b c\" d\\\"e x\\\\ \"y z\""
exp0: .asciz "C:\\prog dir\\a.exe"
exp1: .asciz "a"
exp2: .asciz "b c"
exp3: .asciz "d\"e"
exp4: .asciz "x\\\\"
exp5: .asciz "y z"
.balign 4
expv: .long exp0, exp1, exp2, exp3, exp4, exp5
env_w: .short 'A', '=', '1', 0, 'B', 'B', '=', '2', '2', 0, 0
.text
LFUNC streq
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
1:  mov al, [ecx]
    cmp al, [edx]
    jne 2f
    inc ecx
    inc edx
    test al, al
    jnz 1b
    mov eax, 1
    ret
2:  xor eax, eax
    ret
FUNC vt_interp_resume
    ret
FUNC vt_main
    push ebx
    push esi
    CALL6 vt_sys_mmap, 0, 0x60000, PROT_RW, "MAP_PRIVATE | MAP_ANON", -1, 0
    mov ebx, eax
    lea ecx, [ebx + 0x20000]
    mov eax, offset u8_sample
    CALL3 vt_win_u8_to_w, eax, ecx, 64
    cmp eax, 4
    jne 91f
    lea esi, [ebx + 0x20000]
    cmp word ptr [esi], 0xe9
    jne 92f
    cmp word ptr [esi + 2], 0x20ac
    jne 92f
    cmp word ptr [esi + 4], 0xd834
    jne 92f
    cmp word ptr [esi + 6], 0xdd1e
    jne 92f
    lea ecx, [ebx + 0x21000]
    CALL4 vt_win_w_to_u8, esi, 4, ecx, 64
    cmp eax, u8_sample_len
    jne 93f
    lea ecx, [ebx + 0x21000]
    mov edx, offset u8_sample
    CALL2 streq, ecx, edx
    test eax, eax
    jz 94f
    lea ecx, [ebx + 0x22000]
    mov eax, offset cmd_u8
    CALL3 vt_win_u8_to_w, eax, ecx, 2000
    lea ecx, [ebx + 0x22000]
    CALL2 vt_win_cmdline, ecx, ebx
    cmp eax, 6
    jne 95f
    xor esi, esi
1:  mov ecx, [ebx + esi*4]
    mov edx, [expv + esi*4]
    CALL2 streq, ecx, edx
    test eax, eax
    jz 96f
    inc esi
    cmp esi, 6
    jb 1b
    cmp dword ptr [ebx + 24], 0
    jne 97f
    lea edx, [ebx + 0x30000]
    mov eax, offset env_w
    CALL2 vt_win_env_build, eax, edx
    mov ecx, [eax]
    cmp byte ptr [ecx], 'A'
    jne 98f
    mov ecx, [eax + 4]
    cmp byte ptr [ecx + 3], '2'
    jne 98f
    cmp dword ptr [eax + 8], 0
    jne 98f
    xor eax, eax
    jmp 99f
91: mov eax, 91
    jmp 99f
92: mov eax, 92
    jmp 99f
93: mov eax, 93
    jmp 99f
94: mov eax, 94
    jmp 99f
95: mov eax, 95
    jmp 99f
96: mov eax, 96
    jmp 99f
97: mov eax, 97
    jmp 99f
98: mov eax, 98
99: pop esi
    pop ebx
    ret
FOOTER
