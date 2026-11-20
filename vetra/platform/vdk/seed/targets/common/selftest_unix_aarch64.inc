// =============================================================================
// selftest_unix_aarch64.inc : hello-world style exit-code test. vt_main returns 0 when every check passes (the process exit status), else the
// number of the first failing check. Prints "vt selftest ok" on success. Checks that a target cannot offer return -ENOSYS and are skipped.
// =============================================================================
.macro EXPECT cc, n
    b.\cc 8f
    mov x0, #\n
    b st_fail
8:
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
st_thr_flag:    .long 0
.balign 16
st_cas128:      .quad 5, 6
st_buf:         .zero 128
st_args:        .quad 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
st_ctx_main:    .zero 176
st_ctx_co:      .zero 176
st_ctx_flag:    .long 0
.balign 16
st_costack:     .zero 4096

.text
LFUNC st_fail
    bl vt_sys_exit

LFUNC st_thread_fn
    mov w1, #1
    str w1, [x0]
    mov x0, xzr
    ret

LFUNC st_sig_handler
    ADRS x1, st_sig_flag
    mov w2, #1
    str w2, [x1]
    ret

LFUNC st_coroutine
    ADRS x1, st_ctx_flag
    mov w2, #1
    str w2, [x1]
    ADRS x0, st_ctx_co
    ADRS x1, st_ctx_main
    bl vt_ctx_switch
    brk #0

LFUNC st_ten                            // sum of ten integer arguments (eight in registers, two on the stack)
    add x0, x0, x1
    add x0, x0, x2
    add x0, x0, x3
    add x0, x0, x4
    add x0, x0, x5
    add x0, x0, x6
    add x0, x0, x7
    ldp x8, x9, [sp]
    add x0, x0, x8
    add x0, x0, x9
    ret

// vt_interp_resume : stub for the runtime hook the side-exit code calls (the self test never deoptimises).
FUNC vt_interp_resume
    ret
ENDF vt_interp_resume

FUNC vt_main
    PUSH_CALLEE
    // 1 getpid
    bl vt_sys_getpid
    cmp x0, #0
    EXPECT gt, 1
    // 2-4 open / write / close
    ADRS x0, st_devnull
    mov x1, #O_WRONLY
    mov x2, xzr
    bl vt_sys_open
    cmp x0, #0
    EXPECT ge, 2
    mov x19, x0
    ADRS x1, st_msg
    mov x2, #st_msg_len
    bl vt_sys_write
    cmp x0, #st_msg_len
    EXPECT eq, 3
    mov x0, x19
    bl vt_sys_close
    cmp x0, #0
    EXPECT eq, 4
    // 5-7 mmap / munmap
    mov x0, xzr
    mov x1, #8192
    mov x2, #PROT_RW
    mov x3, #(MAP_PRIVATE | MAP_ANON)
    mov x4, #-1
    mov x5, xzr
    bl vt_sys_mmap
    cmn x0, #4095
    EXPECT lo, 5
    mov x19, x0
    MOVC x9, 0x1234
    str x9, [x19]
    ldr x10, [x19]
    cmp x10, x9
    EXPECT eq, 6
    mov x0, x19
    mov x1, #8192
    bl vt_sys_munmap
    cmp x0, #0
    EXPECT eq, 7
    // 8 clock, 9 getrandom
    mov x0, #CLOCK_MONOTONIC
    ADRS x1, st_buf
    bl vt_sys_clock_gettime
    cmp x0, #0
    EXPECT eq, 8
    ADRS x0, st_buf
    mov x1, #16
    bl vt_sys_getrandom
    cmp x0, #16
    EXPECT eq, 9
    // 10-14 atomics
    ADRS x19, st_flag
    mov x0, x19
    mov w1, #5
    bl vt_atomic_store32
    mov x0, x19
    mov w1, #3
    bl vt_atomic_fetch_add32
    cmp w0, #5
    EXPECT eq, 10
    mov x0, x19
    bl vt_atomic_load32
    cmp w0, #8
    EXPECT eq, 11
    mov x0, x19
    mov w1, #8
    mov w2, #20
    bl vt_atomic_cas32
    cmp w0, #8
    EXPECT eq, 12
    mov x0, x19
    mov w1, #1
    mov w2, #2
    bl vt_atomic_cas_ok32
    cmp w0, #0
    EXPECT eq, 13
    ADRS x0, st_cas128
    mov x1, #5
    mov x2, #6
    mov x3, #7
    mov x4, #8
    ADRS x5, st_buf
    bl vt_atomic_cas128
    cmp x0, #1
    EXPECT eq, 14
    ADRS x0, st_cas128
    ADRS x1, st_buf
    bl vt_atomic_load128
    ADRS x1, st_buf
    ldp x2, x3, [x1]
    cmp x2, #7
    EXPECT eq, 15
    cmp x3, #8
    EXPECT eq, 16
    bl vt_fence_seq_cst
    // 17 futex: a mismatching expected value must not block
    ADRS x0, st_futex_word
    mov w1, #0
    mov x2, xzr
    bl vt_sys_futex_wait
    cmn x0, #ENOSYS
    b.eq 1f
    cmp x0, #0
    b.eq 1f
    cmn x0, #EAGAIN
    EXPECT eq, 17
1:  ADRS x0, st_futex_word
    mov w1, #1
    bl vt_sys_futex_wake
    cmp x0, #0
    EXPECT ge, 18
    // 19-20 pipe
    ADRS x0, st_buf
    bl vt_sys_pipe
    cmn x0, #ENOSYS
    b.eq 2f
    cmp x0, #0
    EXPECT eq, 19
    ADRS x1, st_buf
    ldp w19, w20, [x1]
    mov w0, w20
    ADRS x1, st_msg
    mov x2, #1
    bl vt_sys_write
    cmp x0, #1
    EXPECT eq, 20
    mov w0, w19
    ADRS x1, st_buf
    add x1, x1, #16
    mov x2, #1
    bl vt_sys_read
    cmp x0, #1
    EXPECT eq, 21
    mov w0, w19
    bl vt_sys_close
    mov w0, w20
    bl vt_sys_close
2:  // 22 signal delivery to self
    mov x0, #SIGUSR1
    ADRS x1, st_sig_handler
    mov x2, xzr
    mov x3, xzr
    bl vt_sys_sigaction
    cmn x0, #ENOSYS
    b.eq 3f
    cmp x0, #0
    EXPECT eq, 22
    bl vt_sys_getpid
    mov x1, #SIGUSR1
    bl vt_sys_kill
    ADRS x1, st_sig_flag
    ldr w2, [x1]
    cmp w2, #1
    EXPECT eq, 23
3:  // 24-26 TLS
    bl vt_tls_alloc_main
    cbnz x0, 4f
    mov x0, #24
    b st_fail
4:  mov x19, x0
    bl vt_tls_base
    cmp x0, x19
    EXPECT eq, 25
    mov x0, #8
    mov x1, #0x77
    bl vt_tls_set
    mov x0, #8
    bl vt_tls_get
    cmp x0, #0x77
    EXPECT eq, 26
    // 27 coroutine switch
    ADRS x0, st_ctx_co
    ADRS x1, st_costack
    add x1, x1, #4096
    ADRS x2, st_coroutine
    mov x3, xzr
    bl vt_ctx_make
    ADRS x0, st_ctx_main
    ADRS x1, st_ctx_co
    bl vt_ctx_switch
    ADRS x1, st_ctx_flag
    ldr w2, [x1]
    cmp w2, #1
    EXPECT eq, 27
    // 28 ten-argument C call
    ADRS x0, st_ten
    ADRS x1, st_args
    mov x2, #10
    bl vt_call_c
    cmp x0, #55
    EXPECT eq, 28
    // 29-30 JIT: write "mov x0, #42; ret" into a fresh page, flip, run
    mov x0, #4096
    bl vt_jit_alloc
    cmn x0, #4095
    EXPECT lo, 29
    mov x19, x0
    mov x1, #4096
    bl vt_jit_write_begin
    cmp x0, #0
    EXPECT eq, 30
    MOVC x9, 0xd2800540
    MOVC x10, 0xd65f03c0
    stp w9, w10, [x19]
    mov x0, x19
    mov x1, #4096
    bl vt_jit_write_end
    cmp x0, #0
    EXPECT eq, 31
    blr x19
    cmp x0, #42
    EXPECT eq, 32
    // 33 thread
    mov x0, xzr
    mov x1, #65536
    mov x2, #PROT_RW
    mov x3, #(MAP_PRIVATE | MAP_ANON)
    mov x4, #-1
    mov x5, xzr
    bl vt_sys_mmap
    cmn x0, #4095
    EXPECT lo, 33
    mov x2, x0
    ADRS x0, st_thread_fn
    ADRS x1, st_thr_flag
    mov x3, #65536
    mov x4, xzr
    bl vt_sys_thread_create
    cmn x0, #ENOSYS
    b.eq 7f
    cmp x0, #0
    EXPECT gt, 34
    mov x19, #2000
5:  ADRS x1, st_thr_flag
    ldar w2, [x1]
    cbnz w2, 7f
    ADRS x0, st_buf
    add x0, x0, #64
    stp xzr, xzr, [x0]
    MOVC x1, 1000000
    str x1, [x0, #8]
    mov x1, xzr
    bl vt_sys_nanosleep
    subs x19, x19, #1
    b.ne 5b
    mov x0, #35
    b st_fail
7:  mov x0, #STDOUT_FD
    ADRS x1, st_msg
    mov x2, #st_msg_len
    bl vt_sys_write
    mov x0, xzr
    POP_CALLEE
    ret
ENDF vt_main
