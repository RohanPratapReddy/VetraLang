# =============================================================================
# unix_x86_64_sys.inc : the seed OS layer for Linux, Android, FreeBSD, OpenBSD, NetBSD and macOS on x86_64 (raw syscall instruction, no libc).
# Contract (all functions, SysV register args): result in rax, >= 0 success, -errno failure (BSD carry flag is folded into -errno).
# Needs: target.inc (OS_*, FMT_*), x86_64.inc, sysall.inc, sysmap.inc (NR_<logical> = SYS_<osname> or -1), unix_consts.inc.
# =============================================================================

# Derived family flags.
.ifdef OS_OPENBSD
    .set OS_ENTROPY_FN, 1
.endif
.ifdef OS_MACOS
    .set OS_ENTROPY_FN, 1
.endif
.ifdef OS_LINUXLIKE
    .set OS_FUTEX_STD, 1
.endif
.ifdef OS_NETBSD
    .set OS_FUTEX_STD, 1
.endif

# SYSCALL_I : the single place that issues the instruction (OpenBSD records each site for pinsyscalls).
.macro SYSCALL_I nr
.ifdef OS_OPENBSD
1:  syscall
    .pushsection .openbsd.syscalls, "", @progbits
    .long 1b
    .long \nr
    .popsection
.else
    syscall
.endif
.endm

# SYSRET : normalise the result and return.
.macro SYSRET
.ifdef OS_BSDSTYLE
    jnc 9f
    neg rax
9:
.endif
    ret
.endm

# SC logical, nargs : plain wrapper (args already in kernel order except rcx -> r10).
.macro SC name, nargs
FUNC vt_sys_\name
.if NR_\name < 0
    mov rax, -ENOSYS
    ret
.else
 .if \nargs >= 4
    mov r10, rcx
 .endif
    mov eax, NR_\name
    SYSCALL_I NR_\name
    SYSRET
.endif
ENDF vt_sys_\name
.endm

# ---------------------------------------------------------------- plain wrappers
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
SC rename, 2
SC unlink, 1
SC mkdir, 2
SC rmdir, 1
SC chdir, 1
SC readlink, 3
.ifdef OS_MACOS
# getdirentries64(fd, buf, size, position*): the position slot lives on the stack
FUNC vt_sys_getdents
    sub rsp, 24
    mov r10, rsp
    mov eax, NR_getdents
    syscall
    jnc 1f
    neg rax
1:  add rsp, 24
    ret
.else
SC getdents, 3
.endif
SC dup2, 2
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

# ---------------------------------------------------------------- open / stat / exit / brk
# vt_sys_open(path, flags, mode)
FUNC vt_sys_open
.ifdef OS_LINUXLIKE
    mov r10, rdx
    mov rdx, rsi
    mov rsi, rdi
    mov edi, AT_FDCWD_LINUX
    mov eax, NR_openat
    SYSCALL_I NR_openat
.else
    mov eax, NR_open
    SYSCALL_I NR_open
.endif
    SYSRET
ENDF vt_sys_open

# vt_sys_stat(path, buf)
FUNC vt_sys_stat
.ifdef OS_FREEBSD
    mov rdx, rsi
    mov rsi, rdi
    mov edi, AT_FDCWD_LINUX
    xor r10d, r10d
.endif
    mov eax, NR_stat
    SYSCALL_I NR_stat
    SYSRET
ENDF vt_sys_stat

# vt_sys_exit(code): never returns (whole process).
FUNC vt_sys_exit
    mov eax, NR_exit
    SYSCALL_I NR_exit
    hlt
ENDF vt_sys_exit

# vt_sys_brk(addr): Linux program break, other OSes: -ENOSYS (use mmap).
FUNC vt_sys_brk
.if NR_brk >= 0
    mov eax, NR_brk
    SYSCALL_I NR_brk
    ret
.else
    mov rax, -ENOSYS
    ret
.endif
ENDF vt_sys_brk

# vt_sys_gettid
FUNC vt_sys_gettid
.ifdef OS_LINUXLIKE
    mov eax, NR_gettid
    SYSCALL_I NR_gettid
    ret
.endif
.ifdef OS_FREEBSD
    sub rsp, 24
    lea rdi, [rsp]
    mov eax, NR_thr_self
    SYSCALL_I NR_thr_self
    jc 1f
    mov rax, [rsp]
    add rsp, 24
    ret
1:  neg rax
    add rsp, 24
    ret
.endif
.ifdef OS_NETBSD
    mov eax, NR_lwp_self
    SYSCALL_I NR_lwp_self
    ret
.endif
.ifdef OS_OPENBSD
    mov eax, NR_getthrid
    SYSCALL_I NR_getthrid
    ret
.endif
.ifdef OS_MACOS
    xor edi, edi
    xor esi, esi
    mov eax, NR_thread_selfid
    SYSCALL_I NR_thread_selfid
    ret
.endif
ENDF vt_sys_gettid

# ---------------------------------------------------------------- time
# vt_sys_clock_gettime(clock_id, timespec*)
FUNC vt_sys_clock_gettime
.ifdef OS_MACOS
    # no BSD-class clock_gettime: gettimeofday then usec -> nsec in place.
    push rbx
    mov rbx, rsi
    mov rdi, rsi
    xor esi, esi
    xor edx, edx
    mov eax, NR_gettimeofday
    SYSCALL_I NR_gettimeofday
    jc 1f
    imul rcx, qword ptr [rbx + 8], 1000
    mov qword ptr [rbx + 8], rcx
    xor eax, eax
    pop rbx
    ret
1:  neg rax
    pop rbx
    ret
.else
    mov eax, NR_clock_gettime
    SYSCALL_I NR_clock_gettime
    SYSRET
.endif
ENDF vt_sys_clock_gettime

# vt_sys_nanosleep(timespec*, remaining*)
FUNC vt_sys_nanosleep
.ifdef OS_MACOS
    # select(0,0,0,0,&timeval): convert ns -> us on a stack copy.
    sub rsp, 24
    mov rax, [rdi]
    mov [rsp], rax
    mov rax, [rdi + 8]
    xor edx, edx
    mov ecx, 1000
    div rcx
    mov [rsp + 8], rax
    xor edi, edi
    xor esi, esi
    xor edx, edx
    xor r10d, r10d
    mov r8, rsp
    mov eax, NR_select
    SYSCALL_I NR_select
    jnc 1f
    neg rax
1:  add rsp, 24
    ret
.else
    mov eax, NR_nanosleep
    SYSCALL_I NR_nanosleep
    SYSRET
.endif
ENDF vt_sys_nanosleep

# ---------------------------------------------------------------- random
# vt_sys_getrandom(buf, len) -> len or -errno
FUNC vt_sys_getrandom
.ifdef OS_LINUXLIKE
    xor edx, edx
    mov eax, NR_getrandom
    SYSCALL_I NR_getrandom
    ret
.endif
.ifdef OS_FREEBSD
    xor edx, edx
    mov eax, NR_getrandom
    SYSCALL_I NR_getrandom
    SYSRET
.endif
.ifdef OS_NETBSD
    xor edx, edx
    mov eax, NR_getrandom
    SYSCALL_I NR_getrandom
    SYSRET
.endif
.ifdef OS_ENTROPY_FN
    # getentropy accepts at most 256 bytes per call.
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    xor r13d, r13d
1:  cmp r13, r12
    jae 3f
    mov rsi, r12
    sub rsi, r13
    cmp rsi, 256
    jbe 2f
    mov esi, 256
2:  lea rdi, [rbx + r13]
    mov eax, NR_getentropy
    SYSCALL_I NR_getentropy
    jc 4f
    lea r13, [r13 + rsi]
    jmp 1b
3:  mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret
4:  neg rax
    pop r13
    pop r12
    pop rbx
    ret
.endif
ENDF vt_sys_getrandom

# ---------------------------------------------------------------- pipe / accept
# vt_sys_pipe(int fds[2])
FUNC vt_sys_pipe
.ifdef OS_MACOS
    push rdi
    mov eax, NR_pipe
    SYSCALL_I NR_pipe
    pop rdi
    jc 1f
    mov [rdi], eax
    mov [rdi + 4], edx
    xor eax, eax
    ret
1:  neg rax
    ret
.else
    xor esi, esi
    mov eax, NR_pipe2
    SYSCALL_I NR_pipe2
    SYSRET
.endif
ENDF vt_sys_pipe

# vt_sys_accept(fd, addr*, len*)
FUNC vt_sys_accept
.ifdef OS_LINUXLIKE
    xor r10d, r10d
    mov eax, NR_accept4
    SYSCALL_I NR_accept4
.else
    mov eax, NR_accept
    SYSCALL_I NR_accept
.endif
    SYSRET
ENDF vt_sys_accept

# ---------------------------------------------------------------- futex (per OS)
# vt_sys_futex_wait(uint32* addr, uint32 expected, timespec* timeout_or_0) -> 0, -EAGAIN (value changed), -ETIMEDOUT, -EINTR
FUNC vt_sys_futex_wait
.ifdef OS_FUTEX_STD
    mov r10, rdx
    mov edx, esi
    mov esi, 0x80                 # FUTEX_WAIT | FUTEX_PRIVATE_FLAG (NetBSD: FUTEX_WAIT = 0 as well)
    xor r8d, r8d
    xor r9d, r9d
    mov eax, NR_futex
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_OPENBSD
    mov r10, rdx
    mov edx, esi
    mov esi, 0x81                 # FUTEX_WAIT(1) | FUTEX_PRIVATE_FLAG(128)
    xor r8d, r8d
    mov eax, NR_futex
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_FREEBSD
    # _umtx_op(obj, UMTX_OP_WAIT_UINT_PRIVATE=15, val, uaddr1=0 (timeout is a bare timespec), uaddr2=timeout)
    mov r8, rdx
    mov edx, esi
    mov esi, 15
    xor r10d, r10d
    mov eax, NR_umtx_op
    SYSCALL_I NR_umtx_op
    SYSRET
.endif
.ifdef OS_MACOS
    # __ulock_wait(UL_COMPARE_AND_WAIT | ULF_NO_ERRNO, addr, value, timeout_us); 0 = wait forever
    xor r10d, r10d
    test rdx, rdx
    jz 1f
    mov rax, [rdx]
    imul r8, rax, 1000000
    mov rax, [rdx + 8]
    xor edx, edx
    mov ecx, 1000
    div rcx
    add rax, r8
    mov r10, rax
    mov rcx, 0xffffffff
    cmp r10, rcx
    jbe 1f
    mov r10, rcx
1:  mov edx, esi                  # value
    mov rsi, rdi                  # addr
    mov edi, 0x1000001            # ULF_NO_ERRNO | UL_COMPARE_AND_WAIT
    mov eax, NR_ulock_wait
    SYSCALL_I NR_ulock_wait
    SYSRET
.endif
ENDF vt_sys_futex_wait

# vt_sys_futex_wake(uint32* addr, int count) -> number woken or -errno
FUNC vt_sys_futex_wake
.ifdef OS_FUTEX_STD
    mov edx, esi
    mov esi, 0x81                 # FUTEX_WAKE | FUTEX_PRIVATE_FLAG
    xor r10d, r10d
    xor r8d, r8d
    xor r9d, r9d
    mov eax, NR_futex
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_OPENBSD
    mov edx, esi
    mov esi, 0x82                 # FUTEX_WAKE(2) | FUTEX_PRIVATE_FLAG(128)
    xor r10d, r10d
    xor r8d, r8d
    mov eax, NR_futex
    SYSCALL_I NR_futex
    SYSRET
.endif
.ifdef OS_FREEBSD
    mov edx, esi
    mov esi, 16                   # UMTX_OP_WAKE_PRIVATE
    xor r10d, r10d
    xor r8d, r8d
    mov eax, NR_umtx_op
    SYSCALL_I NR_umtx_op
    SYSRET
.endif
.ifdef OS_MACOS
    mov rsi, rdi                  # addr
    mov edi, 0x1000101            # ULF_NO_ERRNO | ULF_WAKE_ALL | UL_COMPARE_AND_WAIT
    xor edx, edx
    mov eax, NR_ulock_wake
    SYSCALL_I NR_ulock_wake
    SYSRET
.endif
ENDF vt_sys_futex_wake

# ---------------------------------------------------------------- threads
# vt_sys_thread_create(fn, arg, stack_base, stack_size, tls) -> tid (> 0) or -errno. Child runs fn(arg) then ends only that thread.
.ifdef OS_LINUXLIKE
FUNC vt_sys_thread_create
    lea rax, [rdx + rcx]
    and rax, -16
    sub rax, 16
    mov [rax], rdi
    mov [rax + 8], rsi
    mov edi, 0x50f00              # VM|FS|FILES|SIGHAND|THREAD|SYSVSEM
    test r8, r8
    jz 1f
    or edi, 0x80000               # SETTLS
1:  mov rsi, rax
    xor edx, edx
    xor r10d, r10d
    mov eax, NR_clone
    SYSCALL_I NR_clone
    test rax, rax
    jnz 2f
    xor ebp, ebp
    pop rax
    pop rdi
    call rax
    mov edi, eax
    mov eax, NR_texit
    SYSCALL_I NR_texit
    hlt
2:  ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_FREEBSD
LFUNC vt_thread_boot
    and rsp, -16
    mov rax, [rdi]
    mov rdi, [rdi + 8]
    call rax
    xor edi, edi
    mov eax, NR_thr_exit
    SYSCALL_I NR_thr_exit
    hlt
FUNC vt_sys_thread_create
    sub rsp, 120
    lea rax, [rdx + rcx]
    and rax, -16
    sub rax, 16
    mov [rax], rdi
    mov [rax + 8], rsi
    lea r9, [rip + vt_thread_boot]
    mov [rsp], r9                 # start_func
    mov [rsp + 8], rax            # arg = block
    mov [rsp + 16], rdx           # stack_base
    mov [rsp + 24], rcx           # stack_size
    mov [rsp + 32], r8            # tls_base
    mov qword ptr [rsp + 40], 0
    lea r9, [rsp + 104]
    mov [rsp + 48], r9            # child_tid
    mov [rsp + 56], r9            # parent_tid
    mov qword ptr [rsp + 64], 0
    mov qword ptr [rsp + 72], 0
    mov qword ptr [rsp + 80], 0
    mov qword ptr [rsp + 88], 0
    mov qword ptr [rsp + 96], 0
    mov rdi, rsp
    mov esi, 104
    mov eax, NR_thr_new
    SYSCALL_I NR_thr_new
    jc 1f
    mov rax, [rsp + 104]
    add rsp, 120
    ret
1:  neg rax
    add rsp, 120
    ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_OPENBSD
FUNC vt_sys_thread_create
    sub rsp, 40
    lea rax, [rdx + rcx]
    and rax, -16
    sub rax, 16
    mov [rax], rdi
    mov [rax + 8], rsi
    mov [rsp], r8                 # tf_tcb
    lea r9, [rsp + 32]
    mov [rsp + 8], r9             # tf_tid
    mov [rsp + 16], rax           # tf_stack: the child starts with rsp = block
    mov rdi, rsp
    mov esi, 24
    mov eax, NR_tfork
    SYSCALL_I NR_tfork
    jc 2f
    test rax, rax
    jnz 1f
    xor ebp, ebp                  # child (rax = 0): rsp = block
    pop rax
    pop rdi
    call rax
    xor edi, edi
    mov eax, NR_threxit
    SYSCALL_I NR_threxit
    hlt
1:  add rsp, 40
    ret
2:  neg rax
    add rsp, 40
    ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_NETBSD
LFUNC vt_thread_boot
    and rsp, -16
    mov rax, [rbx]
    mov rdi, [rbx + 8]
    call rax
    xor edi, edi
    mov eax, NR_lwp_exit
    SYSCALL_I NR_lwp_exit
    hlt
FUNC vt_sys_thread_create
    # ucontext_t of 784 bytes: flags@0 link@8 sigmask@16 stack@32(ss_sp,ss_size,ss_flags) mcontext@56 (gregs[26], tlsbase, fpregs)
    sub rsp, 800
    push rdi
    push rsi
    push rdx
    push rcx
    push r8
    lea rdi, [rsp + 40]
    xor eax, eax
    mov ecx, 100
    rep stosq
    pop r8
    pop rcx
    pop rdx
    pop rsi
    pop rdi
    lea rax, [rdx + rcx]
    and rax, -16
    sub rax, 16
    mov [rax], rdi
    mov [rax + 8], rsi
    mov dword ptr [rsp], 0x124    # _UC_CPU | _UC_STACK | _UC_TLSBASE
    mov [rsp + 32], rdx
    mov [rsp + 40], rcx
    lea r9, [rip + vt_thread_boot]
    mov [rsp + 56 + 21*8], r9     # _REG_RIP
    mov [rsp + 56 + 24*8], rax    # _REG_RSP
    mov [rsp + 56 + 13*8], rax    # _REG_RBX: the block pointer vt_thread_boot reads
    mov [rsp + 56 + 26*8], r8     # mc_tlsbase
    mov rdi, rsp
    xor esi, esi
    lea rdx, [rsp + 792]
    mov eax, NR_lwp_create
    SYSCALL_I NR_lwp_create
    jc 1f
    mov eax, [rsp + 792]
    add rsp, 800
    ret
1:  neg rax
    add rsp, 800
    ret
ENDF vt_sys_thread_create
.endif

.ifdef OS_MACOS
FUNC vt_sys_thread_create
    mov rax, -ENOSYS              # needs bsdthread_register + pthread start glue: see docs/.vetra/platform/vdk/seed/targets/GAPS.md
    ret
ENDF vt_sys_thread_create
.endif

# ---------------------------------------------------------------- signals
# vt_sys_sigaction(sig, handler, flags, old_handler_out_or_0) -> 0 / -errno. Handler gets (sig, siginfo*, ucontext*) with SA_SIGINFO semantics.
.ifdef OS_LINUXLIKE
FUNC vt_sigreturn_tramp
    mov eax, NR_rt_sigreturn
    syscall
    hlt
FUNC vt_sys_sigaction
    sub rsp, 72
    or edx, 0x04000004            # SA_RESTORER | SA_SIGINFO
    mov [rsp], rsi
    movsxd rdx, edx
    mov [rsp + 8], rdx
    lea rax, [rip + vt_sigreturn_tramp]
    mov [rsp + 16], rax
    mov qword ptr [rsp + 24], 0
    lea rdx, [rsp + 32]
    mov r8, rcx
    mov rsi, rsp
    mov r10d, 8
    mov eax, NR_rt_sigaction
    syscall
    test r8, r8
    jz 1f
    mov rcx, [rsp + 32]
    mov [r8], rcx
1:  add rsp, 72
    ret
FUNC vt_sys_sigprocmask
    mov r10d, 8
    mov eax, NR_rt_sigprocmask
    syscall
    ret
.endif
.ifdef OS_FREEBSD
FUNC vt_sys_sigaction
    # struct sigaction { handler; int flags; sigset_t mask[16] } = 32 bytes
    sub rsp, 72
    or edx, 0x40                  # SA_SIGINFO
    mov [rsp], rsi
    mov [rsp + 8], edx
    xor eax, eax
    mov [rsp + 16], rax
    mov [rsp + 24], rax
    mov r8, rcx
    mov rsi, rsp
    lea rdx, [rsp + 32]
    mov eax, NR_sigaction
    syscall
    jc 2f
    test r8, r8
    jz 1f
    mov rcx, [rsp + 32]
    mov [r8], rcx
1:  xor eax, eax
    add rsp, 72
    ret
2:  neg rax
    add rsp, 72
    ret
SC sigprocmask, 3
.endif
.ifdef OS_OPENBSD
FUNC vt_sys_sigaction
    # struct sigaction { handler; sigset_t mask(uint32); int flags } = 16 bytes
    sub rsp, 40
    or edx, 0x40
    mov [rsp], rsi
    mov dword ptr [rsp + 8], 0
    mov [rsp + 12], edx
    mov r8, rcx
    mov rsi, rsp
    lea rdx, [rsp + 16]
    mov eax, NR_sigaction
    SYSCALL_I NR_sigaction
    jc 2f
    test r8, r8
    jz 1f
    mov rcx, [rsp + 16]
    mov [r8], rcx
1:  xor eax, eax
    add rsp, 40
    ret
2:  neg rax
    add rsp, 40
    ret
# vt_sys_sigprocmask(how, uint32* set, uint32* old): OpenBSD passes the mask by value and returns the old one.
FUNC vt_sys_sigprocmask
    mov r8, rdx
    mov esi, [rsi]
    mov eax, NR_sigprocmask
    SYSCALL_I NR_sigprocmask
    jc 1f
    test r8, r8
    jz 2f
    mov [r8], eax
2:  xor eax, eax
    ret
1:  neg rax
    ret
.endif
.ifdef OS_NETBSD
# NetBSD needs a user trampoline passed to __sigaction_sigtramp (version 2 = siginfo trampoline). Layout reconstructed, see docs/.vetra/platform/vdk/seed/targets/GAPS.md.
LFUNC vt_netbsd_sigtramp
    lea rdi, [rsp + 32]           # ucontext_t* inside the signal frame
    mov eax, NR_setcontext
    syscall
    mov edi, eax
    mov eax, NR_exit
    syscall
    hlt
FUNC vt_sys_sigaction
    # struct sigaction { handler; sigset_t mask(16); int flags } = 32 bytes
    sub rsp, 72
    or edx, 0x40
    mov [rsp], rsi
    xor eax, eax
    mov [rsp + 8], rax
    mov [rsp + 16], rax
    mov [rsp + 24], edx
    mov r9, rcx
    mov rsi, rsp
    lea rdx, [rsp + 32]
    lea r10, [rip + vt_netbsd_sigtramp]
    mov r8d, 2
    mov eax, NR_sigaction_sigtramp
    syscall
    jc 2f
    test r9, r9
    jz 1f
    mov rcx, [rsp + 32]
    mov [r9], rcx
1:  xor eax, eax
    add rsp, 72
    ret
2:  neg rax
    add rsp, 72
    ret
SC sigprocmask, 3
.endif
.ifdef OS_MACOS
# Darwin: struct __sigaction { handler; tramp; mask(uint32); flags(int) } = 24 bytes; kernel calls tramp(catcher, style, sig, info, uctx).
LFUNC vt_macos_sigtramp
    push rbx
    push r12
    and rsp, -16
    mov rbx, r8
    mov r12d, esi
    mov rax, rdi
    mov edi, edx
    mov rsi, rcx
    mov rdx, r8
    call rax
    mov rdi, rbx
    mov esi, r12d
    mov eax, NR_sigreturn
    syscall
    hlt
FUNC vt_sys_sigaction
    sub rsp, 56
    or edx, 0x40
    mov [rsp], rsi
    lea rax, [rip + vt_macos_sigtramp]
    mov [rsp + 8], rax
    mov dword ptr [rsp + 16], 0
    mov [rsp + 20], edx
    mov r8, rcx
    mov rsi, rsp
    lea rdx, [rsp + 32]
    mov eax, NR_sigaction
    syscall
    jc 2f
    test r8, r8
    jz 1f
    mov rcx, [rsp + 32]
    mov [r8], rcx
1:  xor eax, eax
    add rsp, 56
    ret
2:  neg rax
    add rsp, 56
    ret
SC sigprocmask, 3
.endif

# ---------------------------------------------------------------- TLS base (see tls.s for accessors)
# vt_sys_set_tls(base): install the thread pointer (fs on ELF systems, gs on macOS).
FUNC vt_sys_set_tls
.ifdef OS_LINUXLIKE
    mov rsi, rdi
    mov edi, 0x1002               # ARCH_SET_FS
    mov eax, NR_arch_prctl
    syscall
    ret
.endif
.ifdef OS_FREEBSD
    push rdi
    mov rsi, rsp
    mov edi, 129                  # AMD64_SET_FSBASE
    mov eax, NR_sysarch
    syscall
    pop rdi
    jc 1f
    xor eax, eax
    ret
1:  neg rax
    ret
.endif
.ifdef OS_OPENBSD
    push rdi
    mov rsi, rsp
    mov edi, 9                    # AMD64_SET_FSBASE
    mov eax, NR_sysarch
    SYSCALL_I NR_sysarch
    pop rdi
    jc 1f
    xor eax, eax
    ret
1:  neg rax
    ret
.endif
.ifdef OS_NETBSD
    mov eax, NR_lwp_setprivate
    syscall
    jc 1f
    xor eax, eax
    ret
1:  neg rax
    ret
.endif
.ifdef OS_MACOS
    mov eax, 0x3000003            # machdep class: thread_fast_set_cthread_self64
    syscall
    xor eax, eax
    ret
.endif
ENDF vt_sys_set_tls
