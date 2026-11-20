# =============================================================================
# encoder_driver.inc : test driver of the encoder (only in the ENCTEST build: build.sh enctest).
#
# stdin: one case per line, hexadecimal fields separated by blanks (a field may start with '-'; missing trailing fields are 0):
#   form reg rm vvvv mode base index scale flags seg aaa rnd disp imm imm2 cpumode
# stdout: the encoding of each case as lowercase hex bytes, one line per case ("bad form" for an out-of-range form id).
# With argument "names" it prints "<id> <mnemonic> <feature>" for every form instead; with "classes" it emits every construct
# emitter class (emitter_forms.inc) and prints the bytes of each, one line per class.
# Local labels .Ldrv_*.
# =============================================================================
.ifdef ENCTEST
.equ DRV_BUF, 0x4000000
.text
prim_enc_driver_main:
    # RDI = argc, RSI = argv
    cmp   rdi, 2
    jb    .Ldrv_cases
    mov   rax, qword ptr [rsi + 8]
    cmp   byte ptr [rax], 'n'
    je    .Ldrv_names
    cmp   byte ptr [rax], 'c'
    je    .Ldrv_classes
.Ldrv_cases:
    mov   edi, DRV_BUF
    call  prim_sys_mmap
    mov   r12, rax                       # input buffer
    mov   edi, DRV_BUF
    call  prim_sys_mmap
    mov   r13, rax                       # output buffer
    xor   edi, edi
    mov   rsi, r12
    mov   edx, DRV_BUF - 1
    call  prim_read_all
    test  rax, rax
    js    .Ldrv_fail
    lea   r14, [r12 + rax]               # end of input
    mov   byte ptr [r14], 0
    mov   r15, r13                       # output cursor
    mov   rbx, r12                       # input cursor
.Ldrv_line:
    cmp   rbx, r14
    jae   .Ldrv_flush
    # zero the field array
    lea   rdi, [rip + .Ldrv_fields]
    xor   eax, eax
    mov   ecx, 16
.Ldrv_zero:
    mov   qword ptr [rdi + rcx*8 - 8], rax
    dec   ecx
    jnz   .Ldrv_zero
    xor   r8d, r8d                       # field index
.Ldrv_field:
    cmp   r8d, 16
    jae   .Ldrv_eol
.Ldrv_skip:
    movzx eax, byte ptr [rbx]
    cmp   eax, ' '
    jne   .Ldrv_noskip
    inc   rbx
    jmp   .Ldrv_skip
.Ldrv_noskip:
    cmp   eax, 10
    je    .Ldrv_eol
    test  eax, eax
    jz    .Ldrv_eol
    xor   r9d, r9d                       # sign
    cmp   eax, '-'
    jne   .Ldrv_digits
    mov   r9d, 1
    inc   rbx
.Ldrv_digits:
    xor   edx, edx
.Ldrv_dloop:
    movzx eax, byte ptr [rbx]
    sub   eax, '0'
    cmp   eax, 9
    jbe   .Ldrv_dval
    movzx eax, byte ptr [rbx]
    sub   eax, 'a'
    cmp   eax, 5
    ja    .Ldrv_dend
    add   eax, 10
.Ldrv_dval:
    shl   rdx, 4
    or    rdx, rax
    inc   rbx
    jmp   .Ldrv_dloop
.Ldrv_dend:
    test  r9d, r9d
    jz    .Ldrv_store
    neg   rdx
.Ldrv_store:
    lea   rdi, [rip + .Ldrv_fields]
    mov   qword ptr [rdi + r8*8], rdx
    inc   r8d
    jmp   .Ldrv_field
.Ldrv_eol:
    # advance to the character after the newline
.Ldrv_eol_loop:
    movzx eax, byte ptr [rbx]
    test  eax, eax
    jz    .Ldrv_eol_done
    inc   rbx
    cmp   eax, 10
    jne   .Ldrv_eol_loop
.Ldrv_eol_done:
    # operand block from the fields
    lea   rsi, [rip + .Ldrv_ob]
    lea   rdi, [rip + .Ldrv_fields]
    xor   eax, eax
    mov   qword ptr [rsi], rax
    mov   qword ptr [rsi + 8], rax
    mov   qword ptr [rsi + 16], rax
    mov   qword ptr [rsi + 24], rax
    mov   rax, qword ptr [rdi + 8]
    mov   byte ptr [rsi], al
    mov   rax, qword ptr [rdi + 16]
    mov   byte ptr [rsi + 1], al
    mov   rax, qword ptr [rdi + 24]
    mov   byte ptr [rsi + 2], al
    mov   rax, qword ptr [rdi + 32]
    mov   byte ptr [rsi + 3], al
    mov   rax, qword ptr [rdi + 40]
    mov   byte ptr [rsi + 4], al
    mov   rax, qword ptr [rdi + 48]
    mov   byte ptr [rsi + 5], al
    mov   rax, qword ptr [rdi + 56]
    mov   byte ptr [rsi + 6], al
    mov   rax, qword ptr [rdi + 64]
    mov   byte ptr [rsi + 7], al
    mov   rax, qword ptr [rdi + 72]
    mov   byte ptr [rsi + 8], al
    mov   rax, qword ptr [rdi + 80]
    mov   byte ptr [rsi + 9], al
    mov   rax, qword ptr [rdi + 88]
    mov   byte ptr [rsi + 10], al
    mov   rax, qword ptr [rdi + 120]
    mov   byte ptr [rsi + 11], al
    mov   rax, qword ptr [rdi + 96]
    mov   dword ptr [rsi + 12], eax
    mov   rax, qword ptr [rdi + 104]
    mov   qword ptr [rsi + 16], rax
    mov   rax, qword ptr [rdi + 112]
    mov   qword ptr [rsi + 24], rax
    mov   rdi, qword ptr [rip + .Ldrv_fields]
    cmp   rdi, ENC_FORMS
    jae   .Ldrv_badform
    lea   rdx, [rip + .Ldrv_out]
    call  prim_enc_encode
    # hex of .Ldrv_out[0..rax)
    lea   rsi, [rip + .Ldrv_out]
    lea   rdi, [rip + .Ldrv_hexdigits]
    mov   rcx, rax
.Ldrv_hex:
    test  rcx, rcx
    jz    .Ldrv_hexend
    movzx eax, byte ptr [rsi]
    mov   edx, eax
    shr   edx, 4
    mov   dl, byte ptr [rdi + rdx]
    mov   byte ptr [r15], dl
    and   eax, 15
    mov   al, byte ptr [rdi + rax]
    mov   byte ptr [r15 + 1], al
    add   r15, 2
    inc   rsi
    dec   rcx
    jmp   .Ldrv_hex
.Ldrv_hexend:
    mov   byte ptr [r15], 10
    inc   r15
    jmp   .Ldrv_line
.Ldrv_badform:
    mov   dword ptr [r15], 0x20646162    # "bad "
    mov   dword ptr [r15 + 4], 0x6d726f66 # "form"
    mov   byte ptr [r15 + 8], 10
    add   r15, 9
    jmp   .Ldrv_line
.Ldrv_flush:
    mov   edi, 1
    mov   rsi, r13
    mov   rdx, r15
    sub   rdx, r13
    call  prim_write_all
    xor   edi, edi
    call  prim_sys_exit
.Ldrv_fail:
    mov   edi, 3
    call  prim_sys_exit

.Ldrv_classes:
    mov   edi, DRV_BUF
    call  prim_sys_mmap
    mov   r13, rax
    mov   r15, rax
    lea   rax, [r13 + 0x100000]
    STS   ST_code_cur, r13
    STS   ST_code_end, rax
    lea   r14, [r13 + 0x200000]          # hex output cursor
    mov   r12, r14
    xor   ebx, ebx
.Ldrv_cloop:
    cmp   ebx, EF_COUNT
    jae   .Ldrv_cflush
    LDS   rsi, ST_code_cur
    mov   edi, ebx
    push  rsi
    call  prim_ef_emit
    pop   rsi
    LDS   rcx, ST_code_cur
    sub   rcx, rsi
    lea   rdi, [rip + .Ldrv_hexdigits]
.Ldrv_chex:
    test  rcx, rcx
    jz    .Ldrv_chexend
    movzx eax, byte ptr [rsi]
    mov   edx, eax
    shr   edx, 4
    mov   dl, byte ptr [rdi + rdx]
    mov   byte ptr [r14], dl
    and   eax, 15
    mov   al, byte ptr [rdi + rax]
    mov   byte ptr [r14 + 1], al
    add   r14, 2
    inc   rsi
    dec   rcx
    jmp   .Ldrv_chex
.Ldrv_chexend:
    mov   byte ptr [r14], 10
    inc   r14
    inc   ebx
    jmp   .Ldrv_cloop
.Ldrv_cflush:
    mov   edi, 1
    mov   rsi, r12
    mov   rdx, r14
    sub   rdx, r12
    call  prim_write_all
    xor   edi, edi
    call  prim_sys_exit

.Ldrv_names:
    mov   edi, DRV_BUF
    call  prim_sys_mmap
    mov   r13, rax
    mov   r15, rax
    xor   ebx, ebx
.Ldrv_nloop:
    cmp   ebx, ENC_FORMS
    jae   .Ldrv_flush
    # id as eight hex digits, then name, then feature name
    mov   edi, ebx
    mov   ecx, 28
.Ldrv_nid:
    mov   eax, edi
    shr   eax, cl
    and   eax, 15
    lea   rdx, [rip + .Ldrv_hexdigits]
    mov   al, byte ptr [rdx + rax]
    mov   byte ptr [r15], al
    inc   r15
    sub   ecx, 4
    jns   .Ldrv_nid
    mov   byte ptr [r15], ' '
    inc   r15
    mov   eax, ebx
    shl   eax, 4
    lea   rcx, [rip + prim_enc_rows]
    mov   edx, dword ptr [rcx + rax + 12]
    lea   rsi, [rip + prim_enc_names]
    add   rsi, rdx
    call  .Ldrv_putstr
    mov   byte ptr [r15], ' '
    inc   r15
    mov   edi, ebx
    call  prim_enc_feature
    lea   rsi, [rip + prim_enc_feature_names]
    mov   ecx, eax
.Ldrv_fskip:
    test  ecx, ecx
    jz    .Ldrv_fput
    cmp   byte ptr [rsi], 0
    lea   rsi, [rsi + 1]
    jne   .Ldrv_fskip
    dec   ecx
    jmp   .Ldrv_fskip
.Ldrv_fput:
    call  .Ldrv_putstr
    mov   byte ptr [r15], 10
    inc   r15
    inc   ebx
    jmp   .Ldrv_nloop
.Ldrv_putstr:
    mov   al, byte ptr [rsi]
    test  al, al
    jz    .Ldrv_putend
    mov   byte ptr [r15], al
    inc   r15
    inc   rsi
    jmp   .Ldrv_putstr
.Ldrv_putend:
    ret

.section .rodata
.Ldrv_hexdigits: .ascii "0123456789abcdef"
.bss
.balign 16
.Ldrv_fields: .skip 128
.Ldrv_ob:     .skip 32
.Ldrv_out:    .skip 32
.text
.endif
