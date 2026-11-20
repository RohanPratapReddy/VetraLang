// =============================================================================
// unix_arm32_sys.inc : the seed OS layer for Linux, Android and FreeBSD on arm32 (raw svc #0, ARM state, no libc).
// Contract (all functions, AAPCS32 register args): result in r0, >= 0 success, -errno failure (the FreeBSD carry flag is folded into -errno).
// Number register r7 (EABI), args r0-r5; r7 is callee-saved in AAPCS32, so every wrapper parks it in ip (the libc stubs do the same).
// 64-bit values: time is 64-bit on both systems (clock_gettime64 / time64 futex on Linux); file offsets stay 32-bit (lseek, ftruncate).
// Needs: target.inc (OS_*, FMT_*), arm32.inc, sysall.inc, sysmap (NR_<logical> = SYS_<osname> or -1), unix_consts.inc.
// =============================================================================
.macro SYSCALL_I nr
    mov ip, r7
    movw r7, #\nr
    svc #0
    mov r7, ip
.endm

.macro SYSRET
.ifdef OS_BSDSTYLE
    rsbcs r0, r0, #0
.endif
    bx lr
.endm

// SC name, nargs : plain wrapper. Linux 5- and 6-argument calls read the stack arguments into r4/r5; FreeBSD reads them from the stack itself.
.macro SC name, nargs
FUNC vt_sys_\name
.if NR_\name < 0
    mvn r0, #(ENOSYS - 1)
    bx lr
.else
 .ifdef OS_BSDSTYLE
    SYSCALL_I NR_\name
    SYSRET
 .else
  .if \nargs >= 5
    push {r4, r5}
    ldr r4, [sp, #8]
    ldr r5, [sp, #12]
    SYSCALL_I NR_\name
    pop {r4, r5}
    bx lr
  .else
    SYSCALL_I NR_\name
    SYSRET
  .endif
 .endif
.endif
ENDF vt_sys_\name
.endm

SC read, 3
SC write, 3
SC close, 1
SC munmap, 2
SC mprotect, 3
SC madvise, 3
SC getpid, 0
SC getppid, 0
SC chdir, 1
SC getdents, 3
SC execve, 3
SC wait4, 4
SC ioctl, 3
SC fcntl, 3
SC fsync, 1
SC kill, 2
SC socket, 3
SC connect, 3
SC bind, 3
SC listen, 2
SC sendto, 6
SC recvfrom, 6
SC shutdown, 2
SC setsockopt, 5
SC getsockopt, 5
SC getcwd, 2
SC sigaltstack, 2
SC fstat, 2

.ifdef OS_LINUXLIKE
SC lseek, 3
SC ftruncate, 2
FUNC vt_sys_mmap                       // mmap2: the offset is in 4096-byte units
    push {r4, r5}
    ldr r4, [sp, #8]
    ldr r5, [sp, #12]
    lsr r5, r5, #12
    SYSCALL_I NR_mmap
    pop {r4, r5}
    bx lr
ENDF vt_sys_mmap
FUNC vt_sys_open                       // (path, flags, mode) -> openat(AT_FDCWD, ...)
    mov r3, r2
    mov r2, r1
    mov r1, r0
    mvn r0, #99
    SYSCALL_I NR_openat
    bx lr
ENDF vt_sys_open
FUNC vt_sys_stat                       // (path, buf) -> fstatat64(AT_FDCWD, path, buf, 0)
    mov r2, r1
    mov r1, r0
    mvn r0, #99
    mov r3, #0
    SYSCALL_I NR_stat
    bx lr
ENDF vt_sys_stat
FUNC vt_sys_rename
    mov r3, r1
    mov r1, r0
    mvn r0, #99
    mvn r2, #99
    SYSCALL_I NR_rename
    bx lr
ENDF vt_sys_rename
FUNC vt_sys_unlink
    mov r1, r0
    mvn r0, #99
    mov r2, #0
    SYSCALL_I NR_unlink
    bx lr
ENDF vt_sys_unlink
FUNC vt_sys_rmdir
    mov r1, r0
    mvn r0, #99
    mov r2, #0x200                     // AT_REMOVEDIR
    SYSCALL_I NR_unlinkat
    bx lr
ENDF vt_sys_rmdir
FUNC vt_sys_mkdir
    mov r2, r1
    mov r1, r0
    mvn r0, #99
    SYSCALL_I NR_mkdir
    bx lr
ENDF vt_sys_mkdir
FUNC vt_sys_readlink
    mov r3, r2
    mov r2, r1
    mov r1, r0
    mvn r0, #99
    SYSCALL_I NR_readlink
    bx lr
ENDF vt_sys_readlink
FUNC vt_sys_dup2                       // dup3(old, new, 0); equal descriptors return the descriptor
    cmp r0, r1
    bxeq lr
    mov r2, #0
    SYSCALL_I NR_dup2
    bx lr
ENDF vt_sys_dup2
.else
SC rename, 2
SC unlink, 1
SC mkdir, 2
SC rmdir, 1
SC readlink, 3
SC dup2, 2
FUNC vt_sys_open
    SYSCALL_I NR_open
    SYSRET
ENDF vt_sys_open
FUNC vt_sys_stat                       // fstatat(AT_FDCWD, path, buf, 0)
    mov r2, r1
    mov r1, r0
    mvn r0, #99
    mov r3, #0
    SYSCALL_I NR_stat
    SYSRET
ENDF vt_sys_stat
FUNC vt_sys_lseek                      // lseek(fd, pad, off_t off (r2:r3), whence on the stack); 32-bit offset sign-extended
    sub sp, sp, #8
    str r2, [sp]
    mov r2, r1
    asr r3, r1, #31
    mov r1, #0
    SYSCALL_I NR_lseek
    add sp, sp, #8
    SYSRET
ENDF vt_sys_lseek
FUNC vt_sys_ftruncate                  // ftruncate(fd, pad, length (r2:r3))
    mov r2, r1
    asr r3, r1, #31
    mov r1, #0
    SYSCALL_I NR_ftruncate
    SYSRET
ENDF vt_sys_ftruncate
FUNC vt_sys_mmap                       // mmap(addr, len, prot, flags, fd, pad, off_t off): rebuild the stack arguments
    push {r4, r5, lr}
    ldr r4, [sp, #12]
    ldr r5, [sp, #16]
    sub sp, sp, #16
    str r4, [sp]
    str r4, [sp, #4]
    str r5, [sp, #8]
    mov r4, #0
    str r4, [sp, #12]
    SYSCALL_I NR_mmap
    add sp, sp, #16
    pop {r4, r5, lr}
    SYSRET
ENDF vt_sys_mmap
.endif

FUNC vt_sys_exit
    SYSCALL_I NR_exit
    udf #0
ENDF vt_sys_exit

FUNC vt_sys_brk
.if NR_brk >= 0
    SYSCALL_I NR_brk
    bx lr
.else
    mvn r0, #(ENOSYS - 1)
    bx lr
.endif
ENDF vt_sys_brk

FUNC vt_sys_gettid
.ifdef OS_LINUXLIKE
    SYSCALL_I NR_gettid
    bx lr
.else
    sub sp, sp, #8
    mov r0, sp
    SYSCALL_I NR_thr_self
    bcs 1f
    ldr r0, [sp]
    add sp, sp, #8
    bx lr
1:  rsb r0, r0, #0
    add sp, sp, #8
    bx lr
.endif
ENDF vt_sys_gettid

// ---------------------------------------------------------------- time (64-bit timespec: seconds at +0, nanoseconds at +8)
FUNC vt_sys_clock_gettime
    SYSCALL_I NR_clock_gettime
    SYSRET
ENDF vt_sys_clock_gettime

FUNC vt_sys_nanosleep                  // (timespec*, remaining*)
.ifdef OS_LINUXLIKE
    mov r3, r1
    mov r2, r0
    mov r1, #0
    mov r0, #0
    SYSCALL_I NR_clock_nanosleep
    bx lr
.else
    SYSCALL_I NR_nanosleep
    SYSRET
.endif
ENDF vt_sys_nanosleep

FUNC vt_sys_getrandom                  // (buf, len) -> len or -errno
    mov r2, #0
    SYSCALL_I NR_getrandom
    SYSRET
ENDF vt_sys_getrandom

FUNC vt_sys_pipe                       // (int fds[2])
    mov r1, #0
    SYSCALL_I NR_pipe2
    SYSRET
ENDF vt_sys_pipe

FUNC vt_sys_accept                     // (fd, addr*, len*)
.ifdef OS_LINUXLIKE
    mov r3, #0
    SYSCALL_I NR_accept4
.else
    SYSCALL_I NR_accept
.endif
    SYSRET
ENDF vt_sys_accept

// ---------------------------------------------------------------- futex
// vt_sys_futex_wait(uint32* addr, uint32 expected, timespec* timeout_or_0) -> 0, -EAGAIN, -ETIMEDOUT, -EINTR
FUNC vt_sys_futex_wait
.ifdef OS_LINUXLIKE
    push {r4, r5}
    mov r3, r2
    mov r2, r1
    mov r1, #0x80                      // FUTEX_WAIT | FUTEX_PRIVATE_FLAG
    mov r4, #0
    mov r5, #0
    SYSCALL_I NR_futex
    pop {r4, r5}
    bx lr
.else
    sub sp, sp, #8                     // _umtx_op(obj, UMTX_OP_WAIT_UINT_PRIVATE=15, val, uaddr1=0, uaddr2=timeout on the stack)
    str r2, [sp]
    mov r2, r1
    mov r1, #15
    mov r3, #0
    SYSCALL_I NR_umtx_op
    add sp, sp, #8
    SYSRET
.endif
ENDF vt_sys_futex_wait

// vt_sys_futex_wake(uint32* addr, int count) -> number woken or -errno
FUNC vt_sys_futex_wake
.ifdef OS_LINUXLIKE
    push {r4, r5}
    mov r2, r1
    mov r1, #0x81                      // FUTEX_WAKE | FUTEX_PRIVATE_FLAG
    mov r3, #0
    mov r4, #0
    mov r5, #0
    SYSCALL_I NR_futex
    pop {r4, r5}
    bx lr
.else
    sub sp, sp, #8
    mov r2, #0
    str r2, [sp]
    mov r2, r1
    mov r1, #16                        // UMTX_OP_WAKE_PRIVATE
    mov r3, #0
    SYSCALL_I NR_umtx_op
    add sp, sp, #8
    SYSRET
.endif
ENDF vt_sys_futex_wake

// ---------------------------------------------------------------- threads
// vt_sys_thread_create(fn, arg, stack_base, stack_size, tls) -> tid (> 0) or -errno. Child runs fn(arg) then ends only that thread.
// A 16-byte block { fn, arg, tls, 0 } sits at the top of the stack; the child starts with sp = block and installs tls itself.
// (fn, arg, stack_base, stack_size in r0-r3; tls is the first stack argument.)
.ifdef OS_LINUXLIKE
FUNC vt_sys_thread_create
    push {r4, r5}
    ldr r4, [sp, #8]                   // tls
    add r5, r2, r3
    bic r5, r5, #7
    sub r5, r5, #16
    str r0, [r5]
    str r1, [r5, #4]
    str r4, [r5, #8]
    MOVC r0, 0x50f00                   // VM|FS|FILES|SIGHAND|THREAD|SYSVSEM
    mov r1, r5
    mov r2, #0
    mov r3, #0
    mov r4, #0
    SYSCALL_I NR_clone
    cmp r0, #0
    bne 2f
    mov r11, #0                        // child, sp = block
    ldmia sp!, {r1, r2, r3}
    add sp, sp, #4
    cmp r3, #0
    mcrne p15, 0, r3, c13, c0, 2
    mov r0, r2
    blx r1
    SYSCALL_I NR_texit
    udf #0
2:  pop {r4, r5}
    bx lr
ENDF vt_sys_thread_create
.endif

.ifdef OS_FREEBSD
LFUNC vt_thread_boot
    ldmia r0, {r1, r2, r3}
    cmp r3, #0
    mcrne p15, 0, r3, c13, c0, 2
    mov r0, r2
    blx r1
    mov r0, #0
    SYSCALL_I NR_thr_exit
    udf #0
FUNC vt_sys_thread_create
    push {r4, lr}
    ldr r4, [sp, #8]                   // tls
    sub sp, sp, #64
    add ip, r2, r3
    bic ip, ip, #7
    sub ip, ip, #16
    str r0, [ip]
    str r1, [ip, #4]
    str r4, [ip, #8]
    ADRS r0, vt_thread_boot
    str r0, [sp]                       // start_func
    str ip, [sp, #4]                   // arg = block
    str r2, [sp, #8]                   // stack_base
    sub r1, ip, r2
    str r1, [sp, #12]                  // stack_size: the thread starts at the block
    str r4, [sp, #16]                  // tls_base
    mov r1, #0
    str r1, [sp, #20]                  // tls_size
    add r0, sp, #56
    str r0, [sp, #24]                  // child_tid
    str r0, [sp, #28]                  // parent_tid
    str r1, [sp, #32]
    str r1, [sp, #36]
    str r1, [sp, #40]
    str r1, [sp, #44]
    str r1, [sp, #48]
    mov r0, sp
    mov r1, #52
    SYSCALL_I NR_thr_new
    bcs 1f
    ldr r0, [sp, #56]
    add sp, sp, #64
    pop {r4, lr}
    bx lr
1:  rsb r0, r0, #0
    add sp, sp, #64
    pop {r4, lr}
    bx lr
ENDF vt_sys_thread_create
.endif

// ---------------------------------------------------------------- signals
// vt_sys_sigaction(sig, handler, flags, old_handler_out_or_0) -> 0 / -errno. Handler gets (sig, siginfo*, ucontext*) with SA_SIGINFO semantics.
.ifdef OS_LINUXLIKE
FUNC vt_sigreturn_tramp
    movw r7, #NR_rt_sigreturn
    svc #0
    udf #0
FUNC vt_sys_sigaction                  // kernel struct { handler, flags, restorer, mask[2] } = 20 bytes
    sub sp, sp, #64
    orr r2, r2, #4                     // SA_SIGINFO
    orr r2, r2, #0x04000000            // SA_RESTORER
    str r1, [sp]
    str r2, [sp, #4]
    ADRS r12, vt_sigreturn_tramp
    str r12, [sp, #8]
    mov r12, #0
    str r12, [sp, #12]
    str r12, [sp, #16]
    str r3, [sp, #48]
    mov r1, sp
    add r2, sp, #24
    mov r3, #8
    SYSCALL_I NR_rt_sigaction
    ldr r3, [sp, #48]
    cmp r0, #0
    bne 1f
    cmp r3, #0
    beq 1f
    ldr r1, [sp, #24]
    str r1, [r3]
1:  add sp, sp, #64
    bx lr
ENDF vt_sys_sigaction
FUNC vt_sys_sigprocmask
    mov r3, #8
    SYSCALL_I NR_rt_sigprocmask
    bx lr
ENDF vt_sys_sigprocmask
.else
FUNC vt_sys_sigaction                  // struct { handler; int flags; sigset_t mask[16] } = 24 bytes
    sub sp, sp, #64
    orr r2, r2, #0x40
    mov r12, #0
    str r1, [sp]
    str r2, [sp, #4]
    str r12, [sp, #8]
    str r12, [sp, #12]
    str r12, [sp, #16]
    str r12, [sp, #20]
    str r3, [sp, #48]
    mov r1, sp
    add r2, sp, #24
    SYSCALL_I NR_sigaction
    bcs 2f
    ldr r3, [sp, #48]
    cmp r3, #0
    beq 1f
    ldr r1, [sp, #24]
    str r1, [r3]
1:  mov r0, #0
    add sp, sp, #64
    bx lr
2:  rsb r0, r0, #0
    add sp, sp, #64
    bx lr
ENDF vt_sys_sigaction
SC sigprocmask, 3
.endif

// ---------------------------------------------------------------- TLS base (see tls.s for accessors)
// vt_sys_set_tls(base): TPIDRURW is writable from user mode and preserved per thread by Linux and FreeBSD.
FUNC vt_sys_set_tls
    mcr p15, 0, r0, c13, c0, 2
    mov r0, #0
    bx lr
ENDF vt_sys_set_tls
