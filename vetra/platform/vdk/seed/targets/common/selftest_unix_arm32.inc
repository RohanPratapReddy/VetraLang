// =============================================================================
// selftest_unix_arm32.inc : hello-world style exit-code test (ARM state). vt_main returns 0 when every check passes (the process exit status),
// else the number of the first failing check. Prints "vt selftest ok" on success. Checks that a target cannot offer return -ENOSYS and are skipped.
// =============================================================================
.macro EXPECT cc, n
    b\cc 8f
    mov r0, #\n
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
st_val64:       .quad 5
st_buf:         .zero 128
st_args:        .long 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
st_ctx_main:    .zero 104
st_ctx_co:      .zero 104
st_ctx_flag:    .long 0
.balign 16
st_costack:     .zero 4096

.text
LFUNC st_fail
    bl vt_sys_exit

LFUNC st_thread_fn
    mov r1, #1
    str r1, [r0]
    mov r0, #0
    bx lr

LFUNC st_sig_handler
    ADRS r1, st_sig_flag
    mov r2, #1
    str r2, [r1]
    bx lr

LFUNC st_coroutine
    ADRS r1, st_ctx_flag
    mov r2, #1
    str r2, [r1]
    ADRS r0, st_ctx_co
    ADRS r1, st_ctx_main
    bl vt_ctx_switch
    udf #0

LFUNC st_ten                            // sum of ten integer arguments (four in registers, six on the stack)
    add r0, r0, r1
    add r0, r0, r2
    add r0, r0, r3
    ldr r1, [sp]
    add r0, r0, r1
    ldr r1, [sp, #4]
    add r0, r0, r1
    ldr r1, [sp, #8]
    add r0, r0, r1
    ldr r1, [sp, #12]
    add r0, r0, r1
    ldr r1, [sp, #16]
    add r0, r0, r1
    ldr r1, [sp, #20]
    add r0, r0, r1
    bx lr

// MMAP_CALL : r0-r3 set; fd = -1 and offset 0 go on the stack
.macro MMAP_CALL
    sub sp, sp, #8
    mvn r4, #0
    str r4, [sp]
    mov r4, #0
    str r4, [sp, #4]
    bl vt_sys_mmap
    add sp, sp, #8
.endm

// vt_interp_resume : stub for the runtime hook the side-exit code calls (the self test never deoptimises).
FUNC vt_interp_resume
    bx lr
ENDF vt_interp_resume

FUNC vt_main
    PUSH_CALLEE
    // 1 getpid
    bl vt_sys_getpid
    cmp r0, #0
    EXPECT gt, 1
    // 2-4 open / write / close
    ADRS r0, st_devnull
    mov r1, #O_WRONLY
    mov r2, #0
    bl vt_sys_open
    cmp r0, #0
    EXPECT ge, 2
    mov r4, r0
    ADRS r1, st_msg
    mov r2, #st_msg_len
    bl vt_sys_write
    cmp r0, #st_msg_len
    EXPECT eq, 3
    mov r0, r4
    bl vt_sys_close
    cmp r0, #0
    EXPECT eq, 4
    // 5-7 mmap / munmap
    mov r0, #0
    mov r1, #8192
    mov r2, #PROT_RW
    mov r3, #(MAP_PRIVATE | MAP_ANON)
    MMAP_CALL
    cmn r0, #4096
    EXPECT lo, 5
    mov r4, r0
    MOVC r5, 0x1234
    str r5, [r4]
    ldr r6, [r4]
    cmp r6, r5
    EXPECT eq, 6
    mov r0, r4
    mov r1, #8192
    bl vt_sys_munmap
    cmp r0, #0
    EXPECT eq, 7
    // 8 clock, 9 getrandom
    mov r0, #CLOCK_MONOTONIC
    ADRS r1, st_buf
    bl vt_sys_clock_gettime
    cmp r0, #0
    EXPECT eq, 8
    ADRS r0, st_buf
    mov r1, #16
    bl vt_sys_getrandom
    cmp r0, #16
    EXPECT eq, 9
    // 10-13 atomics
    ADRS r4, st_flag
    mov r0, r4
    mov r1, #5
    bl vt_atomic_store32
    mov r0, r4
    mov r1, #3
    bl vt_atomic_fetch_add32
    cmp r0, #5
    EXPECT eq, 10
    mov r0, r4
    bl vt_atomic_load32
    cmp r0, #8
    EXPECT eq, 11
    mov r0, r4
    mov r1, #8
    mov r2, #20
    bl vt_atomic_cas32
    cmp r0, #8
    EXPECT eq, 12
    mov r0, r4
    mov r1, #1
    mov r2, #2
    bl vt_atomic_cas_ok32
    cmp r0, #0
    EXPECT eq, 13
    // 14-15 64-bit compare-exchange
    ADRS r0, st_val64
    mov r2, #5
    mov r3, #0
    sub sp, sp, #8
    mov r4, #9
    str r4, [sp]
    mov r4, #0
    str r4, [sp, #4]
    bl vt_atomic_cas64
    add sp, sp, #8
    cmp r0, #5
    EXPECT eq, 14
    ADRS r0, st_val64
    bl vt_atomic_load64
    cmp r0, #9
    EXPECT eq, 15
    bl vt_fence_seq_cst
    // 17 futex: a mismatching expected value must not block
    ADRS r0, st_futex_word
    mov r1, #0
    mov r2, #0
    bl vt_sys_futex_wait
    cmn r0, #ENOSYS
    beq 1f
    cmp r0, #0
    beq 1f
    cmn r0, #EAGAIN
    EXPECT eq, 17
1:  ADRS r0, st_futex_word
    mov r1, #1
    bl vt_sys_futex_wake
    cmp r0, #0
    EXPECT ge, 18
    // 19-21 pipe
    ADRS r0, st_buf
    bl vt_sys_pipe
    cmn r0, #ENOSYS
    beq 2f
    cmp r0, #0
    EXPECT eq, 19
    ADRS r1, st_buf
    ldmia r1, {r4, r5}
    mov r0, r5
    ADRS r1, st_msg
    mov r2, #1
    bl vt_sys_write
    cmp r0, #1
    EXPECT eq, 20
    mov r0, r4
    ADRS r1, st_buf
    add r1, r1, #16
    mov r2, #1
    bl vt_sys_read
    cmp r0, #1
    EXPECT eq, 21
    mov r0, r4
    bl vt_sys_close
    mov r0, r5
    bl vt_sys_close
2:  // 22-23 signal delivery to self
    mov r0, #SIGUSR1
    ADRS r1, st_sig_handler
    mov r2, #0
    mov r3, #0
    bl vt_sys_sigaction
    cmn r0, #ENOSYS
    beq 3f
    cmp r0, #0
    EXPECT eq, 22
    bl vt_sys_getpid
    mov r1, #SIGUSR1
    bl vt_sys_kill
    ADRS r1, st_sig_flag
    ldr r2, [r1]
    cmp r2, #1
    EXPECT eq, 23
3:  // 24-26 TLS
    bl vt_tls_alloc_main
    cmp r0, #0
    bne 4f
    mov r0, #24
    b st_fail
4:  mov r4, r0
    bl vt_tls_base
    cmp r0, r4
    EXPECT eq, 25
    mov r0, #8
    mov r1, #0x77
    bl vt_tls_set
    mov r0, #8
    bl vt_tls_get
    cmp r0, #0x77
    EXPECT eq, 26
    // 27 coroutine switch
    ADRS r0, st_ctx_co
    ADRS r1, st_costack
    add r1, r1, #4096
    ADRS r2, st_coroutine
    mov r3, #0
    bl vt_ctx_make
    ADRS r0, st_ctx_main
    ADRS r1, st_ctx_co
    bl vt_ctx_switch
    ADRS r1, st_ctx_flag
    ldr r2, [r1]
    cmp r2, #1
    EXPECT eq, 27
    // 28 ten-argument C call
    ADRS r0, st_ten
    ADRS r1, st_args
    mov r2, #10
    bl vt_call_c
    cmp r0, #55
    EXPECT eq, 28
    // 29-32 JIT: write "mov r0, #42; bx lr" into a fresh page, flip, run
    mov r0, #4096
    bl vt_jit_alloc
    cmn r0, #4096
    EXPECT lo, 29
    mov r4, r0
    mov r1, #4096
    bl vt_jit_write_begin
    cmp r0, #0
    EXPECT eq, 30
.ifdef MODE_THUMB
    MOVC r5, 0x4770202a                 // movs r0, #42 ; bx lr (Thumb)
    mov r6, #0
.else
    MOVC r5, 0xe3a0002a                 // mov r0, #42
    MOVC r6, 0xe12fff1e                 // bx lr
.endif
    str r5, [r4]
    str r6, [r4, #4]
    mov r0, r4
    mov r1, #4096
    bl vt_jit_write_end
    cmp r0, #0
    EXPECT eq, 31
.ifdef MODE_THUMB
    orr r4, r4, #1
.endif
    blx r4
    cmp r0, #42
    EXPECT eq, 32
    // 33-35 thread
    mov r0, #0
    MOVC r1, 65536
    mov r2, #PROT_RW
    mov r3, #(MAP_PRIVATE | MAP_ANON)
    MMAP_CALL
    cmn r0, #4096
    EXPECT lo, 33
    mov r2, r0
    ADRS r0, st_thread_fn
    ADRS r1, st_thr_flag
    MOVC r3, 65536
    sub sp, sp, #8
    mov r4, #0
    str r4, [sp]
    bl vt_sys_thread_create
    add sp, sp, #8
    cmn r0, #ENOSYS
    beq 7f
    cmp r0, #0
    EXPECT gt, 34
    movw r4, #2000
5:  ADRS r1, st_thr_flag
    ldr r2, [r1]
    dmb ish
    cmp r2, #0
    bne 7f
    ADRS r0, st_buf
    add r0, r0, #64
    mov r1, #0
    str r1, [r0]
    str r1, [r0, #4]
    MOVC r1, 1000000
    str r1, [r0, #8]
    str r1, [r0, #12]
    mov r1, #0
    str r1, [r0, #12]
    bl vt_sys_nanosleep
    subs r4, r4, #1
    bne 5b
    mov r0, #35
    b st_fail
7:  mov r0, #STDOUT_FD
    ADRS r1, st_msg
    mov r2, #st_msg_len
    bl vt_sys_write
    mov r0, #0
    POP_CALLEE
    bx lr
ENDF vt_main
