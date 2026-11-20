# wintest.s : native test of the Windows text helpers (win_text.inc) on x86_64 linux; not part of the kit images. vt_main returns 0 when all pass.
.include "target.inc"
.include "common/x86_64.inc"
.include "common/unix_consts.inc"
.include "common/win_text.inc"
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
.balign 8
expv: .quad exp0, exp1, exp2, exp3, exp4, exp5
env_w: .short 'A', '=', '1', 0, 'B', 'B', '=', '2', '2', 0, 0
.text
LFUNC streq                          # (a, b) -> 1 / 0
1:  mov al, [rdi]
    cmp al, [rsi]
    jne 2f
    inc rdi
    inc rsi
    test al, al
    jnz 1b
    mov eax, 1
    ret
2:  xor eax, eax
    ret
FUNC vt_interp_resume
    ret
FUNC vt_main
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r15, 0
    xor edi, edi
    mov esi, 0x60000
    mov edx, PROT_RW
    mov ecx, MAP_PRIVATE | MAP_ANON
    mov r8, -1
    xor r9d, r9d
    call vt_sys_mmap
    mov rbx, rax                       # workspace
    # UTF-8 -> UTF-16
    lea rdi, [rip + u8_sample]
    lea rsi, [rbx + 0x20000]
    mov edx, 64
    call vt_win_u8_to_w
    cmp eax, 4
    jne 91f
    lea rsi, [rbx + 0x20000]
    cmp word ptr [rsi], 0xe9
    jne 92f
    cmp word ptr [rsi + 2], 0x20ac
    jne 92f
    cmp word ptr [rsi + 4], 0xd834
    jne 92f
    cmp word ptr [rsi + 6], 0xdd1e
    jne 92f
    # UTF-16 -> UTF-8 round trip
    lea rdi, [rbx + 0x20000]
    mov esi, 4
    lea rdx, [rbx + 0x21000]
    mov ecx, 64
    call vt_win_w_to_u8
    cmp eax, u8_sample_len
    jne 93f
    lea rdi, [rbx + 0x21000]
    lea rsi, [rip + u8_sample]
    call streq
    test eax, eax
    jz 94f
    # command line
    lea rdi, [rip + cmd_u8]
    lea rsi, [rbx + 0x22000]
    mov edx, 2000
    call vt_win_u8_to_w
    lea rdi, [rbx + 0x22000]
    mov rsi, rbx
    call vt_win_cmdline
    cmp eax, 6
    jne 95f
    xor r12d, r12d
1:  mov rdi, [rbx + r12*8]
    lea rax, [rip + expv]
    mov rsi, [rax + r12*8]
    call streq
    test eax, eax
    jz 96f
    inc r12d
    cmp r12d, 6
    jb 1b
    cmp qword ptr [rbx + 6*8], 0
    jne 97f
    # environment block
    lea rdi, [rip + env_w]
    lea rsi, [rbx + 0x30000]
    call vt_win_env_build
    mov rcx, [rax]
    cmp byte ptr [rcx], 'A'
    jne 98f
    mov rcx, [rax + 8]
    cmp byte ptr [rcx + 3], '2'
    jne 98f
    cmp qword ptr [rax + 16], 0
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
99: pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
FOOTER
