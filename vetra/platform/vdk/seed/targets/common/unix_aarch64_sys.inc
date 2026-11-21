// =============================================================================
// unix_aarch64_sys.inc : the seed OS layer for Linux, Android, FreeBSD, OpenBSD, NetBSD, macOS and iOS on aarch64 (raw svc, no libc).
// Contract (all functions, AAPCS64 register args): result in x0, >= 0 success, -errno failure (the BSD carry flag is folded into -errno).
// Kernel argument registers equal the AAPCS64 ones (x0-x5), so most wrappers only load the call number.
// Number register: x8 (Linux, FreeBSD, OpenBSD), x17 (NetBSD), x16 with svc #0x80 (macOS, iOS).
// Needs: target.inc (OS_*, FMT_*), aarch64.inc, sysall.inc, sysmap (NR_<logical> = SYS_<osname> or -1), unix_consts.inc.
// =============================================================================
.ifdef OS_LINUXLIKE
    .set OS_FUTEX_STD, 1
.endif
.ifdef OS_NETBSD
    .set OS_FUTEX_STD, 1
.endif
.ifdef OS_OPENBSD
    .set OS_ENTROPY_FN, 1
.endif
.ifdef OS_MACOS
    .set OS_ENTROPY_FN, 1
.endif

// SYSCALL_I nr : load the number and issue the trap (OpenBSD records each site for pinsyscalls).
.macro SYSCALL_I nr
.ifdef OS_NETBSD
    mov x17, #\nr
.else
 .ifdef OS_MACOS
    mov x16, #\nr
 .else
    mov x8, #\nr
 .endif
.endif
.ifdef OS_MACOS
    svc #0x80
.else
 .ifdef OS_OPENBSD
1:  svc #0
    .pushsection .openbsd.syscalls, "", %progbits
    .long 1b
    .long \nr
    .popsection
 .else
    svc #0
 .endif
.endif
.endm

// SYSRET : normalise the result and return (BSD family: carry set means x0 = positive errno).
.macro SYSRET
.ifdef OS_BSDSTYLE
    b.cc 9f
    neg x0, x0
9:
.endif
    ret
.endm

// SC name, nargs : plain wrapper.
.macro SC name, nargs
FUNC vt_sys_\name
.if NR_\name < 0
    mov x0, #-ENOSYS
    ret
.else
    SYSCALL_I NR_\name
    SYSRET
.endif
ENDF vt_sys_\name
.endm

// ---------------------------------------------------------------- plain wrappers
SC read, 3
SC write, 3
SC close, 1
SC lseek, 3
SC fstat, 2
SC mmap, 6
SC munmap, 2
SC mprotect, 3
SC madvise, 3
SC getpid, 0
SC getppid, 0
SC chdir, 1
.ifdef OS_MACOS
// getdirentries64(fd, buf, size, position*): the position slot lives on the stack
FUNC vt_sys_getdents
    sub sp, sp, #16
    mov x3, sp
    SYSCALL_I NR_getdents
    add sp, sp, #16
    SYSRET
ENDF vt_sys_getdents
.else
SC getdents, 3
.endif
SC execve, 3
SC wait4, 4
SC ioctl, 3
SC fcntl, 3
SC fsync, 1
SC ftruncate, 2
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

// ---------------------------------------------------------------- path calls (Linux has only the *at forms on aarch64)
.ifdef OS_LINUXLIKE
FUNC vt_sys_open                       // (path, flags, mode) -> openat(AT_FDCWD, ...)
    mov x3, x2
    mov x2, x1
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    SYSCALL_I NR_openat
    ret
ENDF vt_sys_open
FUNC vt_sys_stat                       // (path, buf) -> newfstatat(AT_FDCWD, path, buf, 0)
    mov x2, x1
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    mov x3, xzr
    SYSCALL_I NR_stat
    ret
ENDF vt_sys_stat
FUNC vt_sys_rename
    mov x3, x1
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    mov x2, #AT_FDCWD_LINUX
    SYSCALL_I NR_rename
    ret
ENDF vt_sys_rename
FUNC vt_sys_unlink
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    mov x2, xzr
    SYSCALL_I NR_unlink
    ret
ENDF vt_sys_unlink
FUNC vt_sys_rmdir
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    mov x2, #0x200                     // AT_REMOVEDIR
    SYSCALL_I NR_unlinkat
    ret
ENDF vt_sys_rmdir
FUNC vt_sys_mkdir
    mov x2, x1
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    SYSCALL_I NR_mkdir
    ret
ENDF vt_sys_mkdir
FUNC vt_sys_readlink
    mov x3, x2
    mov x2, x1
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    SYSCALL_I NR_readlink
    ret
ENDF vt_sys_readlink
FUNC vt_sys_dup2                       // dup3(old, new, 0); equal descriptors return the descriptor
    cmp x0, x1
    b.eq 1f
    mov x2, xzr
    SYSCALL_I NR_dup2
1:  ret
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
FUNC vt_sys_stat
.ifdef OS_FREEBSD
    mov x2, x1
    mov x1, x0
    mov x0, #AT_FDCWD_LINUX
    mov x3, xzr
.endif
    SYSCALL_I NR_stat
    SYSRET
ENDF vt_sys_stat
.endif

// vt_sys_exit(code): never returns (whole process).
FUNC vt_sys_exit
    SYSCALL_I NR_exit
    brk #0
ENDF vt_sys_exit

// vt_sys_brk(addr): Linux program break, other OSes: -ENOSYS (use mmap).
FUNC vt_sys_brk
.if NR_brk >= 0
    SYSCALL_I NR_brk
    ret
.else
    mov x0, #-ENOSYS
    ret
.endif
ENDF vt_sys_brk

// vt_sys_gettid
FUNC vt_sys_gettid
.ifdef OS_LINUXLIKE
    SYSCALL_I NR_gettid
    ret
.endif
.ifdef OS_FREEBSD
    sub sp, sp, #16
    mov x0, sp
    SYSCALL_I NR_thr_self
    b.cs 1f
    ldr x0, [sp]
    add sp, sp, #16
    ret
1:  neg x0, x0
    add sp, sp, #16
    ret
.endif
.ifdef OS_NETBSD
    SYSCALL_I NR_lwp_self
    ret
.endif
.ifdef OS_OPENBSD
    SYSCALL_I NR_getthrid
    ret
.endif
.ifdef OS_MACOS
    mov x0, xzr
    mov x1, xzr
    SYSCALL_I NR_thread_selfid
    ret
.endif
ENDF vt_sys_gettid

// ---------------------------------------------------------------- time
// vt_sys_clock_gettime(clock_id, timespec*)
FUNC vt_sys_clock_gettime
.ifdef OS_MACOS
    // no BSD-class clock_gettime: gettimeofday, then usec -> nsec in place.
    stp x29, x30, [sp, #-32]!
    mov x29, sp
    str x1, [sp, #16]
    mov x0, x1
    mov x1, xzr
    mov x2, xzr
    SYSCALL_I NR_gettimeofday
    b.cs 1f
    ldr x1, [sp, #16]
    ldr w2, [x1, #8]
    mov x3, #1000
    mul x2, x2, x3
    str x2, [x1, #8]
    mov x0, xzr
    ldp x29, x30, [sp], #32
    ret
1:  neg x0, x0
    ldp x29, x30, [sp], #32
    ret
.else
    SYSCALL_I NR_clock_gettime
    SYSRET
.endif
ENDF vt_sys_clock_gettime

// vt_sys_nanosleep(timespec*, remaining*)
FUNC vt_sys_nanosleep
.ifdef OS_MACOS
    // select(0,0,0,0,&timeval): convert ns -> us on a stack copy.
    sub sp, sp, #16
    ldr x2, [x0]
    ldr x3, [x0, #8]
    mov x4, #1000
    udiv x3, x3, x4
    stp x2, x3, [sp]
    mov x0, xzr
    mov x1, xzr
    mov x2, xzr
    mov x3, xzr
    mov x4, sp
    SYSCALL_I NR_select
    add sp, sp, #16
    SYSRET
.else
    SYSCALL_I NR_nanosleep
    SYSRET
.endif
ENDF vt_sys_nanosleep

// ---------------------------------------------------------------- random
// vt_sys_getrandom(buf, len) -> len or -errno
FUNC vt_sys_getrandom
.ifdef OS_ENTROPY_FN
    // getentropy accepts at most 256 bytes per call.
    stp x29, x30, [sp, #-48]!
    mov x29, sp
    stp x19, x20, [sp, #16]
    str x21, [sp, #32]
    mov x19, x0
    mov x20, x1
    mov x21, xzr
1:  cmp x21, x20
    b.hs 3f
    sub x1, x20, x21
    cmp x1, #256
    b.ls 2f
    mov x1, #256
2:  add x0, x19, x21
    mov x9, x1
    SYSCALL_I NR_getentropy
    b.cs 4f
    add x21, x21, x9
    b 1b
3:  mov x0, x21
    b 5f
4:  neg x0, x0
5:  ldp x19, x20, [sp, #16]
    ldr x21, [sp, #32]
    ldp x29, x30, [sp], #48
    ret
.else
    mov x2, xzr
    SYSCALL_I NR_getrandom
    SYSRET
.endif
ENDF vt_sys_getrandom

// ---------------------------------------------------------------- pipe / accept
// vt_sys_pipe(int fds[2])
FUNC vt_sys_pipe
.ifdef OS_MACOS
    str x0, [sp, #-16]!
    SYSCALL_I NR_pipe
    ldr x2, [sp], #16
    b.cs 1f
    stp w0, w1, [x2]
    mov x0, xzr
    ret
1:  neg x0, x0
    ret
.else
    mov x1, xzr
    SYSCALL_I NR_pipe2
    SYSRET
.endif
ENDF vt_sys_pipe

// vt_sys_accept(fd, addr*, len*)
FUNC vt_sys_accept
.ifdef OS_LINUXLIKE
    mov x3, xzr
    SYSCALL_I NR_accept4
.else
    SYSCALL_I NR_accept
.endif
    SYSRET
ENDF vt_sys_accept

// ---------------------------------------------------------------- futex (per OS)
// vt_sys_futex_wait(uint32* addr, uint32 expected, timespec* timeout_or_0) -> 0, -EAGAIN, -ETIMEDOUT, -EINTR
FUNC vt_sys_futex_wait
.ifdef OS_FUTEX_STD
    mov x3, x2
    mov w2, w1
    mov x1, #0x80                  // FUTEX_WAIT | FUTEX_PRIVATE_FLAG (NetBSD: FUTEX_WAIT = 0 as well)
    mov x4, xzr
    mov x5, xzr
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_OPENBSD
    mov x3, x2
    mov w2, w1
    mov x1, #0x81                  // FUTEX_WAIT(1) | FUTEX_PRIVATE_FLAG(128)
    mov x4, xzr
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_FREEBSD
    // _umtx_op(obj, UMTX_OP_WAIT_UINT_PRIVATE=15, val, uaddr1=0 (bare timespec), uaddr2=timeout)
    mov x4, x2
    mov w2, w1
    mov x1, #15
    mov x3, xzr
    SYSCALL_I NR_umtx_op
    SYSRET
.endif
.ifdef OS_MACOS
    // __ulock_wait(UL_COMPARE_AND_WAIT | ULF_NO_ERRNO, addr, value, timeout_us); 0 = wait forever
    mov x3, xzr
    cbz x2, 1f
    ldr x4, [x2]
    mov x5, #16960
    movk x5, #15, lsl #16          // 1000000
    mul x4, x4, x5
    ldr x6, [x2, #8]
    mov x7, #1000
    udiv x6, x6, x7
    add x3, x4, x6
    mov x4, #0xffffffff
    cmp x3, x4
    csel x3, x4, x3, hi
    cbnz x3, 1f
    mov x3, #1
1:  mov w2, w1
    mov x1, x0
    MOVC x0, 0x1000001
    SYSCALL_I NR_ulock_wait
    SYSRET
.endif
ENDF vt_sys_futex_wait

// vt_sys_futex_wake(uint32* addr, int count) -> number woken or -errno
FUNC vt_sys_futex_wake
.ifdef OS_FUTEX_STD
    mov w2, w1
    mov x1, #0x81                  // FUTEX_WAKE | FUTEX_PRIVATE_FLAG
    mov x3, xzr
    mov x4, xzr
    mov x5, xzr
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_OPENBSD
    mov w2, w1
    mov x1, #0x82                  // FUTEX_WAKE(2) | FUTEX_PRIVATE_FLAG(128)
    mov x3, xzr
    mov x4, xzr
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_FREEBSD
    mov w2, w1
    mov x1, #16                    // UMTX_OP_WAKE_PRIVATE
    mov x3, xzr
    mov x4, xzr
    SYSCALL_I NR_umtx_op
    SYSRET
.endif
.ifdef OS_MACOS
    mov x1, x0
    MOVC x0, 0x1000101             // ULF_NO_ERRNO | ULF_WAKE_ALL | UL_COMPARE_AND_WAIT
    mov x2, xzr
    SYSCALL_I NR_ulock_wake
    SYSRET
.endif
ENDF vt_sys_futex_wake

// ---------------------------------------------------------------- threads
// vt_sys_thread_create(fn, arg, stack_base, stack_size, tls) -> tid (> 0) or -errno. Child runs fn(arg) then ends only that thread.
// A 16-byte block { fn, arg } sits at the top of the stack; the child starts with sp = block.
.ifdef OS_LINUXLIKE
FUNC vt_sys_thread_create
    add x5, x2, x3
    and x5, x5, #-16
    sub x5, x5, #16
    stp x0, x1, [x5]
    MOVC x0, 0x50f00               // VM|FS|FILES|SIGHAND|THREAD|SYSVSEM
    cbz x4, 1f
    orr x0, x0, #0x80000           // SETTLS
1:  mov x1, x5
    mov x2, xzr
    mov x3, x4
    mov x4, xzr
    SYSCALL_I NR_clone
    cbnz x0, 2f
    mov x29, xzr
    ldp x1, x0, [sp], #16          // child: fn, arg
    blr x1
    SYSCALL_I NR_texit
    brk #0
2:  ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_FREEBSD
LFUNC vt_thread_boot
    mov x2, x0
    ldp x1, x0, [x2]
    blr x1
    mov x0, xzr
    SYSCALL_I NR_thr_exit
    brk #0
FUNC vt_sys_thread_create
    sub sp, sp, #128
    add x5, x2, x3
    and x5, x5, #-16
    sub x5, x5, #16
    stp x0, x1, [x5]
    ADRS x9, vt_thread_boot
    sub x10, x5, x2                // usable stack: the kernel starts the thread at stack_base + stack_size = block
    stp x9, x5, [sp, #0]           // start_func, arg = block
    stp x2, x10, [sp, #16]         // stack_base, stack_size
    stp x4, xzr, [sp, #32]         // tls_base, tls_size
    add x9, sp, #104
    stp x9, x9, [sp, #48]          // child_tid, parent_tid
    stp xzr, xzr, [sp, #64]        // flags, rtp
    stp xzr, xzr, [sp, #80]
    str xzr, [sp, #96]
    mov x0, sp
    mov x1, #104
    SYSCALL_I NR_thr_new
    b.cs 1f
    ldr x0, [sp, #104]
    add sp, sp, #128
    ret
1:  neg x0, x0
    add sp, sp, #128
    ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_OPENBSD
FUNC vt_sys_thread_create
    sub sp, sp, #48
    add x5, x2, x3
    and x5, x5, #-16
    sub x5, x5, #16
    stp x0, x1, [x5]
    str x4, [sp]                   // tf_tcb
    add x9, sp, #32
    stp x9, x5, [sp, #8]           // tf_tid, tf_stack: the child starts with sp = block
    mov x0, sp
    mov x1, #24
    SYSCALL_I NR_tfork
    b.cs 2f
    cbnz x0, 1f
    mov x29, xzr                   // child (x0 = 0), sp = block
    ldp x1, x0, [sp], #16
    blr x1
    mov x0, xzr
    SYSCALL_I NR_threxit
    brk #0
1:  add sp, sp, #48
    ret
2:  neg x0, x0
    add sp, sp, #48
    ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_NETBSD
LFUNC vt_thread_boot
    ldp x1, x0, [x0]
    blr x1
    mov x0, xzr
    SYSCALL_I NR_lwp_exit
    brk #0
FUNC vt_sys_thread_create
    // ucontext_t of 800 bytes: flags@0 link@8 sigmask@16 stack@32 mcontext@56 (gregs[35]: x0..x30, sp=31, pc=32, spsr=33, tpidr=34)
    sub sp, sp, #832
    mov x9, sp
    mov x10, #52
1:  stp xzr, xzr, [x9], #16
    subs x10, x10, #1
    b.ne 1b
    add x5, x2, x3
    and x5, x5, #-16
    sub x5, x5, #16
    stp x0, x1, [x5]
    mov w9, #0x124                 // _UC_CPU | _UC_STACK | _UC_TLSBASE
    str w9, [sp]
    stp x2, x3, [sp, #32]
    ADRS x9, vt_thread_boot
    str x5, [sp, #56]              // x0 = block
    str x5, [sp, #56 + 31*8]       // sp
    str x9, [sp, #56 + 32*8]       // pc
    str x4, [sp, #56 + 34*8]       // tpidr
    mov x0, sp
    mov x1, xzr
    add x2, sp, #816
    SYSCALL_I NR_lwp_create
    b.cs 2f
    ldr w0, [sp, #816]
    add sp, sp, #832
    ret
2:  neg x0, x0
    add sp, sp, #832
    ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_MACOS
FUNC vt_sys_thread_create
    mov x0, #-ENOSYS               // needs bsdthread_register + pthread start glue: see GAPS.md
    ret
ENDF vt_sys_thread_create
.endif

// ---------------------------------------------------------------- signals
// vt_sys_sigaction(sig, handler, flags, old_handler_out_or_0) -> 0 / -errno. Handler gets (sig, siginfo*, ucontext*) with SA_SIGINFO semantics.
.ifdef OS_LINUXLIKE
FUNC vt_sys_sigaction                  // kernel struct { handler, flags, mask } (no restorer on aarch64: the vdso returns)
    sub sp, sp, #64
    orr x2, x2, #4                     // SA_SIGINFO
    stp x1, x2, [sp]
    str xzr, [sp, #16]
    str x3, [sp, #56]
    mov x1, sp
    add x2, sp, #24
    mov x3, #8
    SYSCALL_I NR_rt_sigaction
    ldr x3, [sp, #56]
    cbnz x0, 1f
    cbz x3, 1f
    ldr x4, [sp, #24]
    str x4, [x3]
1:  add sp, sp, #64
    ret
ENDF vt_sys_sigaction
FUNC vt_sys_sigprocmask
    mov x3, #8
    SYSCALL_I NR_rt_sigprocmask
    ret
ENDF vt_sys_sigprocmask
.endif
.ifdef OS_FREEBSD
FUNC vt_sys_sigaction                  // struct { handler; int flags; sigset_t mask[16] } = 32 bytes
    sub sp, sp, #80
    orr w2, w2, #0x40
    stp xzr, xzr, [sp, #16]
    str x1, [sp]
    str xzr, [sp, #8]
    str w2, [sp, #8]
    str x3, [sp, #64]
    mov x1, sp
    add x2, sp, #32
    SYSCALL_I NR_sigaction
    b.cs 2f
    ldr x3, [sp, #64]
    cbz x3, 1f
    ldr x4, [sp, #32]
    str x4, [x3]
1:  mov x0, xzr
    add sp, sp, #80
    ret
2:  neg x0, x0
    add sp, sp, #80
    ret
ENDF vt_sys_sigaction
SC sigprocmask, 3
.endif
.ifdef OS_OPENBSD
FUNC vt_sys_sigaction                  // struct { handler; sigset_t mask(uint32); int flags } = 16 bytes
    sub sp, sp, #48
    orr w2, w2, #0x40
    str x1, [sp]
    stp wzr, w2, [sp, #8]
    str x3, [sp, #40]
    mov x1, sp
    add x2, sp, #16
    SYSCALL_I NR_sigaction
    b.cs 2f
    ldr x3, [sp, #40]
    cbz x3, 1f
    ldr x4, [sp, #16]
    str x4, [x3]
1:  mov x0, xzr
    add sp, sp, #48
    ret
2:  neg x0, x0
    add sp, sp, #48
    ret
ENDF vt_sys_sigaction
// vt_sys_sigprocmask(how, uint32* set, uint32* old): OpenBSD passes the mask by value and returns the old one.
FUNC vt_sys_sigprocmask
    mov x9, x2
    ldr w1, [x1]
    SYSCALL_I NR_sigprocmask
    b.cs 1f
    cbz x9, 2f
    str w0, [x9]
2:  mov x0, xzr
    ret
1:  neg x0, x0
    ret
ENDF vt_sys_sigprocmask
.endif
.ifdef OS_NETBSD
// NetBSD needs a user trampoline passed to __sigaction_sigtramp (version 2 = siginfo trampoline). Layout reconstructed, see docs/.vetra/platform/vdk/seed/targets/GAPS.md.
LFUNC vt_netbsd_sigtramp
    add x0, sp, #128                   // ucontext_t* behind the 128-byte siginfo in the signal frame
    SYSCALL_I NR_setcontext
    SYSCALL_I NR_exit
    brk #0
FUNC vt_sys_sigaction                  // struct { handler; sigset_t mask(16); int flags } = 32 bytes
    sub sp, sp, #80
    orr w2, w2, #0x40
    stp xzr, xzr, [sp, #8]
    str x1, [sp]
    str xzr, [sp, #24]
    str w2, [sp, #24]
    str x3, [sp, #64]
    mov x1, sp
    add x2, sp, #32
    ADRS x3, vt_netbsd_sigtramp
    mov x4, #2
    SYSCALL_I NR_sigaction_sigtramp
    b.cs 2f
    ldr x3, [sp, #64]
    cbz x3, 1f
    ldr x4, [sp, #32]
    str x4, [x3]
1:  mov x0, xzr
    add sp, sp, #80
    ret
2:  neg x0, x0
    add sp, sp, #80
    ret
ENDF vt_sys_sigaction
SC sigprocmask, 3
.endif
.ifdef OS_MACOS
// Darwin: struct __sigaction { handler; tramp; mask(uint32); flags(int) } = 24 bytes; the kernel calls tramp(catcher, style, sig, info, uctx).
LFUNC vt_macos_sigtramp
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x19, x4
    mov w20, w1
    mov x9, x0
    mov w0, w2
    mov x1, x3
    mov x2, x4
    blr x9
    mov x0, x19
    mov w1, w20
    SYSCALL_I NR_sigreturn
    brk #0
FUNC vt_sys_sigaction
    sub sp, sp, #64
    orr w2, w2, #0x40
    str x1, [sp]
    ADRS x4, vt_macos_sigtramp
    str x4, [sp, #8]
    stp wzr, w2, [sp, #16]
    str x3, [sp, #56]
    mov x1, sp
    add x2, sp, #24
    SYSCALL_I NR_sigaction
    b.cs 2f
    ldr x3, [sp, #56]
    cbz x3, 1f
    ldr x4, [sp, #24]
    str x4, [x3]
1:  mov x0, xzr
    add sp, sp, #64
    ret
2:  neg x0, x0
    add sp, sp, #64
    ret
ENDF vt_sys_sigaction
SC sigprocmask, 3
.endif

// ---------------------------------------------------------------- TLS base (see tls.s for accessors)
// vt_sys_set_tls(base): install the thread pointer. tpidr_el0 is writable from user mode on every aarch64 OS.
FUNC vt_sys_set_tls
    msr tpidr_el0, x0
    mov x0, xzr
    ret
ENDF vt_sys_set_tls
