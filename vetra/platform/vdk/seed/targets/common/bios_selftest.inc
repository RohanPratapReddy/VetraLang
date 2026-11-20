# =============================================================================
# bios_selftest.inc : boot-sector self test. Prints "vt selftest ok" on the console, checks atomics, the bump allocator, cdecl16 calls and the
# interrupt-vector signal path (SIGUSR1 through int 60h), then powers off with exit code 0 (isa-debug-exit port 0F4h, ACPI, APM).
# =============================================================================
SECT_RODATA
st_msg: .asciz "vt selftest ok\n"
SECT_DATA
st_word:   .word 5
st_sigged: .word 0
.text
LFUNC st_handler
    mov word ptr [st_sigged], 1
    ret
LFUNC st_three
    push bp
    mov bp, sp
    mov ax, [bp + 4]
    add ax, [bp + 6]
    add ax, [bp + 8]
    pop bp
    ret
LFUNC st_fail
    push word ptr [esp + 2]
    call vt_sys_exit
FUNC vt_main
    CALL3 vt_atomic_cas16, "offset st_word", 5, 9
    cmp ax, 5
    je 1f
    CALL1 st_fail, 1
1:  CALL2 vt_atomic_fetch_add16, "offset st_word", 3
    cmp ax, 9
    je 2f
    CALL1 st_fail, 2
2:  cmp word ptr [st_word], 12
    je 3f
    CALL1 st_fail, 3
3:  push 0
    push 0
    push 0
    push 0
    push 64
    push 0
    call vt_sys_mmap
    add sp, 12
    cmp ax, -4095
    jb 4f
    CALL1 st_fail, 4
4:  mov bx, ax
    mov word ptr [bx], 0x1234
    cmp word ptr [bx], 0x1234
    je 5f
    CALL1 st_fail, 5
5:  push 3
    push 2
    push 1
    call st_three
    add sp, 6
    cmp ax, 6
    je 6f
    CALL1 st_fail, 6
6:  CALL4 vt_sys_sigaction, SIGUSR1, "offset st_handler", 0, 0
    test ax, ax
    je 7f
    CALL1 st_fail, 7
7:  CALL2 vt_sys_kill, 1, SIGUSR1
    cmp word ptr [st_sigged], 1
    je 8f
    CALL1 st_fail, 8
8:  CALL3 vt_sys_write, 1, "offset st_msg", 15
    xor ax, ax
    ret
