# =============================================================================
# unix_x86_32_sys.inc : seed OS layer for Linux / Android / FreeBSD on i386, no libc. Seed convention = cdecl (args on the stack).
# Linux/Android: int 0x80 or the vdso entry (vt_ksys_ptr, set from AT_SYSINFO by start.s), eax = nr, ebx ecx edx esi edi ebp = args, result -errno.
# FreeBSD: int 0x80 with the arguments left on the stack exactly as cdecl puts them; CF set on error -> folded into -errno.
# Contract: result in eax (edx:eax for 64-bit results of vt_sys_lseek on FreeBSD), >= 0 success, -errno failure.
# Linux/Android timespec arguments use the time64 layout { int64 sec, int64 nsec }; FreeBSD uses the native 32-bit time_t layout.
# =============================================================================
.ifdef OS_LINUXLIKE
.data
.balign 4
.globl vt_ksys_ptr
vt_ksys_ptr:
    .long vt_int80_stub
.text
LFUNC vt_int80_stub
    int 0x80
    ret

.macro KSYS
    call dword ptr [vt_ksys_ptr]
.endm

# SCL name, nargs : generic Linux wrapper (stack args -> ebx ecx edx esi edi ebp).
.macro SCL name, nargs
FUNC vt_sys_\name
.if NR_\name < 0
    mov eax, -ENOSYS
    ret
.else
    push ebx
    push esi
    push edi
    push ebp
 .if \nargs >= 1
    mov ebx, [esp + 20]
 .endif
 .if \nargs >= 2
    mov ecx, [esp + 24]
 .endif
 .if \nargs >= 3
    mov edx, [esp + 28]
 .endif
 .if \nargs >= 4
    mov esi, [esp + 32]
 .endif
 .if \nargs >= 5
    mov edi, [esp + 36]
 .endif
 .if \nargs >= 6
    mov ebp, [esp + 40]
 .endif
    mov eax, NR_\name
    KSYS
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret
.endif
ENDF vt_sys_\name
.endm

SCL read, 3
SCL write, 3
SCL close, 1
SCL lseek, 3
SCL fstat, 2
SCL stat, 2
SCL munmap, 2
SCL mprotect, 3
SCL madvise, 3
SCL getpid, 0
SCL getppid, 0
SCL gettid, 0
SCL rename, 2
SCL unlink, 1
SCL mkdir, 2
SCL rmdir, 1
SCL chdir, 1
SCL readlink, 3
SCL getdents, 3
SCL dup2, 2
SCL execve, 3
SCL wait4, 4
SCL ioctl, 3
SCL fcntl, 3
SCL fsync, 1
SCL ftruncate, 2
SCL kill, 2
SCL socket, 3
SCL connect, 3
SCL bind, 3
SCL listen, 2
SCL sendto, 6
SCL recvfrom, 6
SCL shutdown, 2
SCL setsockopt, 5
SCL getsockopt, 5
SCL getcwd, 2
SCL sigaltstack, 2
SCL brk, 1
SCL clock_gettime, 2
SCL llseek, 5
SCL exit, 1

# vt_sys_open(path, flags, mode) -> openat(AT_FDCWD, ...)
FUNC vt_sys_open
    push ebx
    push esi
    mov ebx, AT_FDCWD_LINUX
    mov ecx, [esp + 12]
    mov edx, [esp + 16]
    mov esi, [esp + 20]
    mov eax, NR_openat
    KSYS
    pop esi
    pop ebx
    ret

# vt_sys_mmap(addr, len, prot, flags, fd, byte_offset) -> mmap2 (offset in 4096-byte pages)
FUNC vt_sys_mmap
    push ebx
    push esi
    push edi
    push ebp
    mov ebx, [esp + 20]
    mov ecx, [esp + 24]
    mov edx, [esp + 28]
    mov esi, [esp + 32]
    mov edi, [esp + 36]
    mov ebp, [esp + 40]
    shr ebp, 12
    mov eax, NR_mmap2
    KSYS
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret

# vt_sys_nanosleep(timespec64*, rem*) -> clock_nanosleep_time64(CLOCK_MONOTONIC, 0, req, rem)
FUNC vt_sys_nanosleep
    push ebx
    push esi
    mov ebx, CLOCK_MONOTONIC
    xor ecx, ecx
    mov edx, [esp + 12]
    mov esi, [esp + 16]
    mov eax, NR_clock_nanosleep
    KSYS
    pop esi
    pop ebx
    ret

# vt_sys_getrandom(buf, len) -> len or -errno
FUNC vt_sys_getrandom
    push ebx
    mov ebx, [esp + 8]
    mov ecx, [esp + 12]
    xor edx, edx
    mov eax, NR_getrandom
    KSYS
    pop ebx
    ret

# vt_sys_pipe(int fds[2])
FUNC vt_sys_pipe
    push ebx
    mov ebx, [esp + 8]
    xor ecx, ecx
    mov eax, NR_pipe2
    KSYS
    pop ebx
    ret

# vt_sys_accept(fd, addr*, len*)
FUNC vt_sys_accept
    push ebx
    push esi
    mov ebx, [esp + 12]
    mov ecx, [esp + 16]
    mov edx, [esp + 20]
    xor esi, esi
    mov eax, NR_accept4
    KSYS
    pop esi
    pop ebx
    ret

# vt_sys_futex_wait(uint32* addr, uint32 expected, timespec64* timeout_or_0)
FUNC vt_sys_futex_wait
    push ebx
    push esi
    push edi
    push ebp
    mov ebx, [esp + 20]
    mov ecx, 0x80                   # FUTEX_WAIT | FUTEX_PRIVATE_FLAG
    mov edx, [esp + 24]
    mov esi, [esp + 28]
    xor edi, edi
    xor ebp, ebp
    mov eax, NR_futex
    KSYS
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret

# vt_sys_futex_wake(uint32* addr, int count)
FUNC vt_sys_futex_wake
    push ebx
    push esi
    push edi
    push ebp
    mov ebx, [esp + 20]
    mov ecx, 0x81                   # FUTEX_WAKE | FUTEX_PRIVATE_FLAG
    mov edx, [esp + 24]
    xor esi, esi
    xor edi, edi
    xor ebp, ebp
    mov eax, NR_futex
    KSYS
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret

# vt_sys_set_tls(base) : GDT TLS entry through set_thread_area, then gs <- selector. gs:[0] must hold the self pointer (vt_tls_init does that).
FUNC vt_sys_set_tls
    push ebx
    sub esp, 16
    mov dword ptr [esp], -1         # entry_number: let the kernel choose
    mov eax, [esp + 24]
    mov [esp + 4], eax              # base_addr
    mov dword ptr [esp + 8], 0xfffff
    mov dword ptr [esp + 12], 0x51  # seg_32bit | limit_in_pages | useable
    mov ebx, esp
    mov eax, NR_set_thread_area
    KSYS
    test eax, eax
    jnz 1f
    mov eax, [esp]
    lea eax, [eax*8 + 3]
    mov gs, ax
    xor eax, eax
1:  add esp, 16
    pop ebx
    ret

# vt_sys_thread_create(fn, arg, stack_base, stack_size, tls) -> tid or -errno
FUNC vt_sys_thread_create
    push ebx
    push esi
    push edi
    push ebp
    mov eax, [esp + 28]
    add eax, [esp + 32]
    sub eax, 48
    and eax, -16
    add eax, 12                     # block = 12 mod 16
    mov ecx, [esp + 20]
    mov [eax], ecx                  # fn
    mov ecx, [esp + 24]
    mov [eax + 4], ecx              # arg
    mov dword ptr [eax + 8], -1     # user_desc.entry_number (the child installs it itself)
    mov ecx, [esp + 36]
    mov [eax + 12], ecx             # base_addr
    mov dword ptr [eax + 16], 0xfffff
    mov dword ptr [eax + 20], 0x51
    mov ebx, 0x50f00                # VM|FS|FILES|SIGHAND|THREAD|SYSVSEM
    xor esi, esi
    mov ecx, eax                    # new stack = block
    xor edx, edx
    xor edi, edi
    mov eax, NR_clone
    int 0x80                        # inline: the child resumes here on its own stack (no ret through the vdso)
    test eax, eax
    jnz 3f
    xor ebp, ebp                    # child: esp = block = { fn, arg, user_desc }
    cmp dword ptr [esp + 12], 0
    je 2f
    lea ebx, [esp + 8]
    mov eax, NR_set_thread_area
    KSYS
    test eax, eax
    jnz 2f
    mov eax, [esp + 8]
    lea eax, [eax*8 + 3]
    mov gs, ax
2:  pop eax                         # fn
    pop ecx                         # arg
    push ecx                        # esp = block + 4 + ... : 0 mod 16 before the call
    call eax
    mov ebx, eax
    mov eax, NR_texit
    KSYS
    hlt
3:  pop ebp
    pop edi
    pop esi
    pop ebx
    ret

# vt_sys_sigaction(sig, handler, flags, old_handler_out_or_0) ; handler(sig, siginfo*, ucontext*) cdecl
LFUNC vt_sigreturn_tramp
    mov eax, NR_rt_sigreturn
    int 0x80
    hlt
FUNC vt_sys_sigaction
    push ebx
    push esi
    push edi
    sub esp, 40
    mov eax, [esp + 60]
    mov [esp], eax                  # handler
    mov eax, [esp + 64]
    or eax, 0x04000004              # SA_RESTORER | SA_SIGINFO
    mov [esp + 4], eax
    lea eax, [vt_sigreturn_tramp]
    mov [esp + 8], eax
    mov dword ptr [esp + 12], 0
    mov dword ptr [esp + 16], 0
    mov ebx, [esp + 56]
    mov ecx, esp
    lea edx, [esp + 20]
    mov esi, 8
    mov eax, NR_rt_sigaction
    KSYS
    mov ecx, [esp + 68]
    test ecx, ecx
    jz 1f
    mov edx, [esp + 20]
    mov [ecx], edx
1:  add esp, 40
    pop edi
    pop esi
    pop ebx
    ret
FUNC vt_sys_sigprocmask
    push ebx
    push esi
    mov ebx, [esp + 12]
    mov ecx, [esp + 16]
    mov edx, [esp + 20]
    mov esi, 8
    mov eax, NR_rt_sigprocmask
    KSYS
    pop esi
    pop ebx
    ret
.endif

# ---------------------------------------------------------------------------------------------------- FreeBSD i386
.ifdef OS_FREEBSD
.macro SCB name
FUNC vt_sys_\name
.if NR_\name < 0
    mov eax, -ENOSYS
    ret
.else
    mov eax, NR_\name
    int 0x80
    jnc 9f
    neg eax
9:  ret
.endif
ENDF vt_sys_\name
.endm
SCB read
SCB write
SCB close
SCB lseek
SCB fstat
SCB mmap
SCB munmap
SCB mprotect
SCB madvise
SCB getpid
SCB getppid
SCB rename
SCB unlink
SCB mkdir
SCB rmdir
SCB chdir
SCB readlink
SCB getdents
SCB dup2
SCB execve
SCB wait4
SCB ioctl
SCB fcntl
SCB fsync
SCB ftruncate
SCB kill
SCB socket
SCB connect
SCB bind
SCB listen
SCB sendto
SCB recvfrom
SCB shutdown
SCB setsockopt
SCB getsockopt
SCB getcwd
SCB sigaltstack
SCB open
SCB exit
SCB accept
SCB clock_gettime
SCB nanosleep
SCB getrandom
SCB pipe2
SCB sigprocmask

FUNC vt_sys_brk
    mov eax, -ENOSYS
    ret
FUNC vt_sys_pipe
    push 0
    push dword ptr [esp + 8]
    push 0                          # dummy return address slot for the syscall convention
    mov eax, NR_pipe2
    int 0x80
    jnc 1f
    neg eax
1:  add esp, 12
    ret
FUNC vt_sys_gettid
    sub esp, 8
    push esp
    push 0
    mov eax, NR_thr_self
    int 0x80
    jc 1f
    mov eax, [esp + 8]
    add esp, 16
    ret
1:  neg eax
    add esp, 16
    ret
# vt_sys_stat(path, buf) -> fstatat(AT_FDCWD, path, buf, 0)
FUNC vt_sys_stat
    push 0
    push dword ptr [esp + 12]
    push dword ptr [esp + 12]
    push AT_FDCWD_LINUX
    push 0
    mov eax, NR_stat
    int 0x80
    jnc 1f
    neg eax
1:  add esp, 20
    ret
# futex over _umtx_op(obj, op, val, uaddr1, uaddr2)
FUNC vt_sys_futex_wait
    push dword ptr [esp + 12]       # uaddr2 = timeout
    push 0                          # uaddr1
    push dword ptr [esp + 16]       # val
    push 15                         # UMTX_OP_WAIT_UINT_PRIVATE
    push dword ptr [esp + 20]       # obj
    push 0
    mov eax, NR_umtx_op
    int 0x80
    jnc 1f
    neg eax
1:  add esp, 24
    ret
FUNC vt_sys_futex_wake
    push 0
    push 0
    push dword ptr [esp + 16]       # val
    push 16                         # UMTX_OP_WAKE_PRIVATE
    push dword ptr [esp + 20]       # obj
    push 0
    mov eax, NR_umtx_op
    int 0x80
    jnc 1f
    neg eax
1:  add esp, 24
    ret
FUNC vt_sys_set_tls
    push dword ptr [esp + 4]
    mov eax, esp
    push eax                        # arg2: pointer to the base value
    push 10                         # I386_SET_GSBASE
    push 0
    mov eax, NR_sysarch
    int 0x80
    jc 1f
    add esp, 16
    xor eax, eax
    ret
1:  neg eax
    add esp, 16
    ret
LFUNC vt_thread_boot
    mov eax, [esp + 4]
    and esp, -16
    sub esp, 16
    mov ecx, [eax + 4]
    mov edx, [eax]
    mov [esp], ecx
    call edx
    push 0
    push 0
    mov eax, NR_thr_exit
    int 0x80
    hlt
# vt_sys_thread_create(fn, arg, stack_base, stack_size, tls)
FUNC vt_sys_thread_create
    push ebx
    sub esp, 56
    mov eax, [esp + 72]
    add eax, [esp + 76]
    sub eax, 16
    and eax, -16
    mov ecx, [esp + 64]
    mov [eax], ecx
    mov ecx, [esp + 68]
    mov [eax + 4], ecx
    lea ecx, [vt_thread_boot]
    mov [esp], ecx                  # start_func
    mov [esp + 4], eax              # arg = block
    mov ecx, [esp + 72]
    mov [esp + 8], ecx              # stack_base
    mov ecx, [esp + 76]
    mov [esp + 12], ecx             # stack_size
    mov ecx, [esp + 80]
    mov [esp + 16], ecx             # tls_base
    mov dword ptr [esp + 20], 0
    lea ecx, [esp + 52]
    mov [esp + 24], ecx             # child_tid
    mov [esp + 28], ecx             # parent_tid
    mov dword ptr [esp + 32], 0
    mov dword ptr [esp + 36], 0
    mov dword ptr [esp + 40], 0
    mov dword ptr [esp + 44], 0
    mov dword ptr [esp + 48], 0
    push 52
    push esp
    add dword ptr [esp], 4
    push 0
    mov eax, NR_thr_new
    int 0x80
    jc 1f
    add esp, 12
    mov eax, [esp + 52]
    add esp, 56
    pop ebx
    ret
1:  neg eax
    add esp, 68
    pop ebx
    ret
# vt_sys_sigaction(sig, handler, flags, old_out): struct { handler, flags, sigset[16] } = 24 bytes
FUNC vt_sys_sigaction
    sub esp, 56
    mov eax, [esp + 64]
    mov [esp], eax
    mov eax, [esp + 68]
    or eax, 0x40
    mov [esp + 4], eax
    mov dword ptr [esp + 8], 0
    mov dword ptr [esp + 12], 0
    mov dword ptr [esp + 16], 0
    mov dword ptr [esp + 20], 0
    lea eax, [esp + 24]
    push eax
    lea eax, [esp + 4]
    push eax
    push dword ptr [esp + 68]
    push 0
    mov eax, NR_sigaction
    int 0x80
    jc 1f
    add esp, 16
    mov ecx, [esp + 72]
    test ecx, ecx
    jz 2f
    mov edx, [esp + 24]
    mov [ecx], edx
2:  xor eax, eax
    add esp, 56
    ret
1:  neg eax
    add esp, 72
    ret
.endif
