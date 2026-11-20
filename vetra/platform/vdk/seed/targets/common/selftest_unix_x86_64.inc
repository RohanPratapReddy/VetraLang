# =============================================================================
# selftest_unix_x86_64.inc : hello-world style exit-code test. vt_main returns 0 when every check passes (the process exit status), else the
# number of the first failing check. Prints "vt selftest ok" on success. Checks that a target cannot offer return -ENOSYS and are skipped.
# =============================================================================
.macro EXPECT cc, n
    j\cc 8f
    mov edi, \n
    jmp st_fail
8:
.endm
.macro SKIP_IF_NOSYS
    cmp rax, -ENOSYS
    je 7f
.endm

SECT_RODATA
st_msg:
    .ascii "vt selftest ok\n"
.set st_msg_len, 15
st_devnull:
.ifdef OS_WINDOWS
    .asciz "NUL"
.else
    .asciz "/dev/null"
.endif
SECT_DATA
.balign 16
st_flag:        .long 0
st_sig_flag:    .long 0
st_futex_word:  .long 7
.balign 16
st_cas128:      .quad 5, 6
st_buf:         .zero 128
st_ctx_main:    .zero 64
st_ctx_co:      .zero 64
st_ctx_flag:    .long 0

.text
LFUNC st_fail
    call vt_sys_exit

LFUNC st_thread_fn
    mov dword ptr [rdi], 1
    xor eax, eax
    ret

LFUNC st_sig_handler
    mov dword ptr [rip + st_sig_flag], 1
    ret

LFUNC st_coroutine
    mov dword ptr [rip + st_ctx_flag], 1
    lea rdi, [rip + st_ctx_co]
    lea rsi, [rip + st_ctx_main]
    call vt_ctx_switch
    ud2

.ifdef OS_WINDOWS
LFUNC st_eight_args           # Windows ABI: rcx rdx r8 r9 then [rsp+0x28], [rsp+0x30], [rsp+0x38], [rsp+0x40]
    mov rax, rcx
    lea rax, [rax + rdx*2]
    imul r8, r8, 3
    add rax, r8
    lea rax, [rax + r9*4]
    mov rcx, [rsp + 0x28]
    imul rcx, rcx, 5
    add rax, rcx
    mov rcx, [rsp + 0x30]
    imul rcx, rcx, 6
    add rax, rcx
    mov rcx, [rsp + 0x38]
    imul rcx, rcx, 7
    add rax, rcx
    mov rcx, [rsp + 0x40]
    shl rcx, 3
    add rax, rcx
    ret
.else
LFUNC st_eight_args           # (a,b,c,d,e,f,g,h) -> a+2b+3c+4d+5e+6f+7g+8h
    mov rax, rdi
    lea rax, [rax + rsi*2]
    imul rdx, rdx, 3
    add rax, rdx
    lea rax, [rax + rcx*4]
    imul r8, r8, 5
    add rax, r8
    imul r9, r9, 6
    add rax, r9
    mov rcx, [rsp + 8]
    imul rcx, rcx, 7
    add rax, rcx
    mov rcx, [rsp + 16]
    shl rcx, 3
    add rax, rcx
    ret
.endif

FUNC vt_interp_resume
    ret

FUNC vt_main
    push rbx
    push r12
    push r13
    sub rsp, 64
    # 1 getpid
    call vt_sys_getpid
    test rax, rax
    EXPECT g, 1
    # 2 write to /dev/null
    lea rdi, [rip + st_devnull]
    mov esi, O_WRONLY
    xor edx, edx
    call vt_sys_open
    test rax, rax
    EXPECT ns, 2
    mov r12, rax
    mov rdi, r12
    lea rsi, [rip + st_msg]
    mov edx, st_msg_len
    call vt_sys_write
    cmp rax, st_msg_len
    EXPECT e, 3
    mov rdi, r12
    call vt_sys_close
    test rax, rax
    EXPECT e, 4
    # 5 mmap / write / munmap
    xor edi, edi
    mov esi, 8192
    mov edx, PROT_RW
    mov ecx, MAP_PRIVATE | MAP_ANON
    mov r8, -1
    xor r9d, r9d
    call vt_sys_mmap
    cmp rax, -4095
    EXPECT b, 5
    mov r12, rax
    mov rcx, 0x1122334455667788
    mov [r12 + 4096], rcx
    mov rax, [r12 + 4096]
    cmp rax, rcx
    EXPECT e, 6
    mov rdi, r12
    mov esi, 8192
    call vt_sys_munmap
    test rax, rax
    EXPECT e, 7
    # 8 clock
    mov edi, CLOCK_REALTIME
    lea rsi, [rsp]
    call vt_sys_clock_gettime
    test rax, rax
    EXPECT e, 8
    cmp qword ptr [rsp], 1000000000
    EXPECT g, 9
    # 10 random: 32 bytes, not all zero
    lea rdi, [rip + st_buf]
    mov esi, 32
    call vt_sys_getrandom
    cmp rax, 32
    EXPECT e, 10
    lea rsi, [rip + st_buf]
    mov rax, [rsi]
    or rax, [rsi + 8]
    or rax, [rsi + 16]
    or rax, [rsi + 24]
    EXPECT ne, 11
    # 12 atomics
    lea rdi, [rip + st_flag]
    mov esi, 5
    call vt_atomic_xchg32
    test eax, eax
    EXPECT e, 12
    lea rdi, [rip + st_flag]
    mov esi, 5
    mov edx, 9
    call vt_atomic_cas32
    cmp eax, 5
    EXPECT e, 13
    lea rdi, [rip + st_flag]
    mov esi, 3
    call vt_atomic_fetch_add32
    cmp eax, 9
    EXPECT e, 14
    lea rdi, [rip + st_flag]
    call vt_atomic_load32
    cmp eax, 12
    EXPECT e, 15
    lea rdi, [rip + st_flag]
    mov esi, 0xf0
    call vt_atomic_fetch_or32
    lea rdi, [rip + st_flag]
    mov esi, 0xff
    call vt_atomic_fetch_and32
    cmp eax, 0xfc
    EXPECT e, 16
    # 17 cas128 (needs cx16: skipped when absent)
    call vt_has_cx16
    test eax, eax
    jz 1f
    lea rdi, [rip + st_cas128]
    mov esi, 5
    mov edx, 6
    mov ecx, 50
    mov r8d, 60
    lea r9, [rsp + 16]
    call vt_atomic_cas128
    cmp eax, 1
    EXPECT e, 17
    lea rax, [rip + st_cas128]
    cmp qword ptr [rax], 50
    EXPECT e, 18
    cmp qword ptr [rax + 8], 60
    EXPECT e, 19
1:
    # 20 futex: wait with a stale expected value, wake with no waiters
    lea rdi, [rip + st_futex_word]
    mov esi, 99
    xor edx, edx
    call vt_sys_futex_wait
    SKIP_IF_NOSYS
    cmp rax, -EAGAIN
    EXPECT e, 20
    lea rdi, [rip + st_futex_word]
    mov esi, 1
    call vt_sys_futex_wake
    test rax, rax
    EXPECT ns, 21
7:
    # 22 pipe
    lea rdi, [rsp + 32]
    call vt_sys_pipe
    test rax, rax
    EXPECT e, 22
    mov edi, [rsp + 36]
    lea rsi, [rip + st_msg]
    mov edx, 4
    call vt_sys_write
    cmp rax, 4
    EXPECT e, 23
    mov edi, [rsp + 32]
    lea rsi, [rip + st_buf]
    mov edx, 4
    call vt_sys_read
    cmp rax, 4
    EXPECT e, 24
    cmp dword ptr [rip + st_buf], 0x73207476       # "vt s" little endian -> 'v' 't' ' ' 's'
    EXPECT e, 25
    mov edi, [rsp + 32]
    call vt_sys_close
    mov edi, [rsp + 36]
    call vt_sys_close
    # 26 signal: handler runs on kill(self)
    mov edi, SIGUSR1
    lea rsi, [rip + st_sig_handler]
    xor edx, edx
    xor ecx, ecx
    call vt_sys_sigaction
    test rax, rax
    EXPECT e, 26
    call vt_sys_getpid
    mov rdi, rax
    mov esi, SIGUSR1
    call vt_sys_kill
    cmp dword ptr [rip + st_sig_flag], 1
    EXPECT e, 27
    # 28 tls
    call vt_tls_alloc_main
    test rax, rax
    EXPECT ne, 28
    mov r12, rax
    mov edi, 8
    mov esi, 0x1234
    call vt_tls_set
    mov edi, 8
    call vt_tls_get
    cmp rax, 0x1234
    EXPECT e, 29
    call vt_tls_base
    cmp rax, r12
    EXPECT e, 30
    # 31 coroutine switch
    xor edi, edi
    mov esi, 65536
    mov edx, PROT_RW
    mov ecx, MAP_PRIVATE | MAP_ANON
    mov r8, -1
    xor r9d, r9d
    call vt_sys_mmap
    cmp rax, -4095
    EXPECT b, 31
    mov r13, rax
    lea rdi, [rip + st_ctx_co]
    lea rsi, [r13 + 65536]
    lea rdx, [rip + st_coroutine]
    xor ecx, ecx
    call vt_ctx_make
    lea rdi, [rip + st_ctx_main]
    lea rsi, [rip + st_ctx_co]
    call vt_ctx_switch
    cmp dword ptr [rip + st_ctx_flag], 1
    EXPECT e, 32
    # 33 eight-argument C call through vt_call_c
    mov qword ptr [rsp + 0], 1
    mov qword ptr [rsp + 8], 2
    mov qword ptr [rsp + 16], 3
    mov qword ptr [rsp + 24], 4
    mov qword ptr [rsp + 32], 5
    mov qword ptr [rsp + 40], 6
    mov qword ptr [rsp + 48], 7
    mov qword ptr [rsp + 56], 8
    lea rdi, [rip + st_eight_args]
    mov rsi, rsp
    mov edx, 8
    call vt_call_c
    cmp rax, 204
    EXPECT e, 33
    # 34 JIT: write "mov eax, 42 ; ret", flip to RX, run it
    mov edi, 4096
    call vt_jit_alloc
    cmp rax, -4095
    EXPECT b, 34
    mov r12, rax
    mov rdi, r12
    mov esi, 4096
    call vt_jit_write_begin
    test rax, rax
    EXPECT e, 35
    mov dword ptr [r12], 0x2ab8
    mov dword ptr [r12 + 4], 0xc300
    mov rdi, r12
    mov esi, 4096
    call vt_jit_write_end
    test rax, rax
    EXPECT e, 36
    call r12
    cmp eax, 42
    EXPECT e, 37
    # 38 thread
    mov dword ptr [rip + st_flag], 0
    xor edi, edi
    mov esi, 65536
    mov edx, PROT_RW
    mov ecx, MAP_PRIVATE | MAP_ANON
    mov r8, -1
    xor r9d, r9d
    call vt_sys_mmap
    cmp rax, -4095
    EXPECT b, 38
    mov rdx, rax
    lea rdi, [rip + st_thread_fn]
    lea rsi, [rip + st_flag]
    mov ecx, 65536
    xor r8d, r8d
    call vt_sys_thread_create
    SKIP_IF_NOSYS
    test rax, rax
    EXPECT g, 39
    mov ecx, 100000000
2:  cmp dword ptr [rip + st_flag], 1
    je 3f
    pause
    dec ecx
    jnz 2b
    mov edi, 40
    jmp st_fail
3:
7:
    # success message
    mov edi, STDOUT_FD
    lea rsi, [rip + st_msg]
    mov edx, st_msg_len
    call vt_sys_write
    xor eax, eax
    add rsp, 64
    pop r13
    pop r12
    pop rbx
    ret
FOOTER
