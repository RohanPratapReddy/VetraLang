# =============================================================================
# win_x86_64_sys.inc : seed OS layer for Windows x86_64 on kernel32 / ntdll exports found through the PEB (see win_x86_64_peb.inc).
# Same contract as unix_x86_64_sys.inc: SysV register arguments, result in rax, >= 0 success, -errno failure (Win32 error codes are mapped by
# vt_win_err; the mapping table is below). fd == HANDLE; fds 0, 1, 2 mean the standard handles. Sockets are SOCKET values returned as fds.
# Anything the platform cannot express returns -ENOSYS and is listed in the README.
# =============================================================================
SECT_RODATA
.balign 4
vt_win_prot:                            # (PROT_READ=1 | PROT_WRITE=2 | PROT_EXEC=4) -> PAGE_* constant
    .long 0x01, 0x02, 0x04, 0x04, 0x10, 0x20, 0x40, 0x40
vt_win_errtab:                          # { Win32 error, errno }; 0 ends; errno 0 = end of file
    .long 2, 2, 3, 2, 5, 13, 6, 9, 8, 12, 14, 12, 32, 16, 33, 16, 38, 0, 80, 17
    .long 87, 22, 109, 32, 123, 22, 183, 17, 258, 110, 995, 4, 1450, 12, 0, 0
vt_win_str_prng: .asciz "bcryptprimitives.dll"
vt_win_str_ws2:  .asciz "ws2_32.dll"
SECT_DATA
.balign 16
vt_win_handlers: .zero 8*32
vt_win_veh_on:   .long 0
vt_win_ctrl_on:  .long 0
vt_win_ws_state: .long 0
vt_win_qpf:      .quad 0
vt_win_children: .zero 16*16

# vt_win_err() -> -errno from GetLastError
FUNCW vt_win_err
    sub rsp, 0x28
    .seh_stackalloc 0x28
    .seh_endprologue
    WCALL W_GetLastError
    lea rdx, [rip + vt_win_errtab]
1:  mov ecx, [rdx]
    test ecx, ecx
    jz 3f
    cmp ecx, eax
    je 2f
    add rdx, 8
    jmp 1b
2:  mov eax, [rdx + 4]
    neg rax
    add rsp, 0x28
    ret
3:  mov rax, -EIO
    add rsp, 0x28
    ret
ENDW

.macro FD2H
    cmp rdi, 2
    ja 1f
    mov rcx, -10
    sub rcx, rdi
    WCALL W_GetStdHandle
    mov rdi, rax
1:
.endm

# ---------------------------------------------------------------- I/O
WBEGIN vt_sys_write
    mov [rsp + 0x30], rdx
    FD2H
    mov rcx, rdi
    mov rdx, rsi
    mov r8d, [rsp + 0x30]
    lea r9, [rsp + 0x38]
    mov qword ptr [rsp + 0x20], 0
    WCALL W_WriteFile
    test eax, eax
    jz 1f
    mov eax, [rsp + 0x38]
    WRET
1:  call vt_win_err
    WRET
ENDW

WBEGIN vt_sys_read
    mov [rsp + 0x30], rdx
    FD2H
    mov rcx, rdi
    mov rdx, rsi
    mov r8d, [rsp + 0x30]
    lea r9, [rsp + 0x38]
    mov qword ptr [rsp + 0x20], 0
    WCALL W_ReadFile
    test eax, eax
    jz 1f
    mov eax, [rsp + 0x38]
    WRET
1:  call vt_win_err
    cmp rax, -EPIPE                 # broken pipe on read = end of stream
    jne 2f
    xor eax, eax
2:  WRET
ENDW

WBEGIN vt_sys_close, 0x28
    mov rcx, rdi
    WCALL W_CloseHandle
    test eax, eax
    jz 1f
    xor eax, eax
    WRET 0x28
1:  mov rax, -EBADF
    WRET 0x28
ENDW

WBEGIN vt_sys_lseek
    FD2H
    mov rcx, rdi
    mov r9d, edx
    mov rdx, rsi
    lea r8, [rsp + 0x30]
    WCALL W_SetFilePointerEx
    test eax, eax
    jz 1f
    mov rax, [rsp + 0x30]
    WRET
1:  call vt_win_err
    WRET
ENDW

WBEGIN vt_sys_fsync, 0x28
    mov rcx, rdi
    WCALL W_FlushFileBuffers
    test eax, eax
    jz 1f
    xor eax, eax
    WRET 0x28
1:  call vt_win_err
    WRET 0x28
ENDW

WBEGIN vt_sys_ftruncate
    mov [rsp + 0x30], rdi
    mov rcx, rdi
    mov rdx, rsi
    xor r9d, r9d
    xor r8d, r8d
    WCALL W_SetFilePointerEx
    test eax, eax
    jz 1f
    mov rcx, [rsp + 0x30]
    WCALL W_SetEndOfFile
    test eax, eax
    jz 1f
    xor eax, eax
    WRET
1:  call vt_win_err
    WRET
ENDW

# ---------------------------------------------------------------- open / stat / fstat
# vt_sys_open(path, flags, mode)
WBEGIN_BIG vt_sys_open
    mov [rsp + 0x38], rsi
    lea rsi, [rsp + 0x58]
    mov edx, 2040
    call vt_win_u8_to_w
    test eax, eax
    js 9f
    mov esi, [rsp + 0x38]
    mov eax, esi
    and eax, 3
    mov edx, 0x80000000             # GENERIC_READ
    cmp eax, 1
    jne 1f
    mov edx, 0x40000000             # GENERIC_WRITE
1:  cmp eax, 2
    jne 2f
    mov edx, 0xc0000000
2:  test esi, O_APPEND
    jz 3f
    and edx, 0x80000000
    or edx, 4                       # FILE_APPEND_DATA
3:  mov eax, 3                      # OPEN_EXISTING
    test esi, O_CREAT
    jz 6f
    mov eax, 4                      # OPEN_ALWAYS
    test esi, O_EXCL
    jz 4f
    mov eax, 1                      # CREATE_NEW
    jmp 7f
4:  test esi, O_TRUNC
    jz 7f
    mov eax, 2                      # CREATE_ALWAYS
    jmp 7f
6:  test esi, O_TRUNC
    jz 7f
    mov eax, 5                      # TRUNCATE_EXISTING
7:  mov [rsp + 0x20], rax
    mov eax, 0x80                   # FILE_ATTRIBUTE_NORMAL
    test esi, O_DIRECTORY
    jz 8f
    mov eax, 0x02000000             # FILE_FLAG_BACKUP_SEMANTICS
8:  mov [rsp + 0x28], rax
    mov qword ptr [rsp + 0x30], 0
    lea rcx, [rsp + 0x58]
    mov r8d, 7
    xor r9d, r9d
    WCALL W_CreateFileW
    cmp rax, -1
    je 10f
    WRET_BIG
9:  mov rax, -EINVAL
    WRET_BIG
10: call vt_win_err
    WRET_BIG
ENDW

# vt_sys_fstat(handle, buf): buf = { size, mode, last_write_filetime, attributes, nlink, file_index } (6 qwords)
WBEGIN vt_sys_fstat, 0x88
    mov [rsp + 0x70], rsi
    FD2H
    mov rcx, rdi
    lea rdx, [rsp + 0x30]
    WCALL W_GetFileInformationByHandle
    test eax, eax
    jz 1f
    mov rdi, [rsp + 0x70]
    mov eax, [rsp + 0x30 + 36]
    mov ecx, [rsp + 0x30 + 32]
    shl rcx, 32
    or rax, rcx
    mov [rdi], rax
    mov eax, [rsp + 0x30]
    mov ecx, 0x81a4                 # S_IFREG | 0644
    mov edx, 0x41ed                 # S_IFDIR | 0755
    test al, 0x10
    cmovnz ecx, edx
    mov [rdi + 8], rcx
    mov [rdi + 24], rax
    mov rax, [rsp + 0x30 + 20]
    mov [rdi + 16], rax
    mov eax, [rsp + 0x30 + 40]
    mov [rdi + 32], rax
    mov eax, [rsp + 0x30 + 44]
    shl rax, 32
    mov ecx, [rsp + 0x30 + 48]
    or rax, rcx
    mov [rdi + 40], rax
    xor eax, eax
    WRET 0x88
1:  call vt_win_err
    WRET 0x88
ENDW

# vt_sys_stat(path, buf)
WBEGIN_BIG vt_sys_stat
    mov [rsp + 0x38], rsi
    lea rsi, [rsp + 0x58]
    mov edx, 2040
    call vt_win_u8_to_w
    test eax, eax
    js 9f
    mov qword ptr [rsp + 0x20], 3
    mov qword ptr [rsp + 0x28], 0x02000000
    mov qword ptr [rsp + 0x30], 0
    lea rcx, [rsp + 0x58]
    mov edx, 0x80                   # FILE_READ_ATTRIBUTES
    mov r8d, 7
    xor r9d, r9d
    WCALL W_CreateFileW
    cmp rax, -1
    je 10f
    mov [rsp + 0x40], rax
    mov rdi, rax
    mov rsi, [rsp + 0x38]
    call vt_sys_fstat
    mov [rsp + 0x48], rax
    mov rcx, [rsp + 0x40]
    WCALL W_CloseHandle
    mov rax, [rsp + 0x48]
    WRET_BIG
9:  mov rax, -EINVAL
    WRET_BIG
10: call vt_win_err
    WRET_BIG
ENDW

# ---------------------------------------------------------------- memory
WBEGIN vt_sys_mmap, 0x68
    mov [rsp + 0x30], rdi
    mov [rsp + 0x38], rsi
    mov [rsp + 0x40], r8
    mov [rsp + 0x48], r9
    mov eax, edx
    and eax, 7
    lea rcx, [rip + vt_win_prot]
    mov eax, [rcx + rax*4]
    cmp r8, -1
    jne 2f
    mov rcx, rdi
    mov rdx, rsi
    mov r8d, 0x3000                 # MEM_COMMIT | MEM_RESERVE
    mov r9d, eax
    WCALL W_VirtualAlloc
    test rax, rax
    jz 8f
    WRET 0x68
2:  mov rcx, r8                     # file backed: private copy-on-write view
    xor edx, edx
    mov r8d, 8                      # PAGE_WRITECOPY
    xor r9d, r9d
    mov qword ptr [rsp + 0x20], 0
    mov qword ptr [rsp + 0x28], 0
    WCALL W_CreateFileMappingW
    test rax, rax
    jz 9f
    mov [rsp + 0x58], rax
    mov rcx, rax
    mov edx, 1                      # FILE_MAP_COPY
    mov rax, [rsp + 0x48]
    mov r8, rax
    shr r8, 32
    mov r9d, eax
    mov rax, [rsp + 0x38]
    mov [rsp + 0x20], rax
    WCALL W_MapViewOfFile
    mov [rsp + 0x60], rax
    mov rcx, [rsp + 0x58]
    WCALL W_CloseHandle
    mov rax, [rsp + 0x60]
    test rax, rax
    jz 8f
    WRET 0x68
8:  mov rax, -ENOMEM
    WRET 0x68
9:  call vt_win_err
    WRET 0x68
ENDW

WBEGIN vt_sys_munmap
    mov [rsp + 0x30], rdi
    mov rcx, rdi
    xor edx, edx
    mov r8d, 0x8000                 # MEM_RELEASE
    WCALL W_VirtualFree
    test eax, eax
    jnz 1f
    mov rcx, [rsp + 0x30]
    WCALL W_UnmapViewOfFile
    test eax, eax
    jz 2f
1:  xor eax, eax
    WRET
2:  mov rax, -EINVAL
    WRET
ENDW

WBEGIN vt_sys_mprotect
    and edx, 7
    lea rax, [rip + vt_win_prot]
    mov r8d, [rax + rdx*4]
    mov rcx, rdi
    mov rdx, rsi
    lea r9, [rsp + 0x30]
    WCALL W_VirtualProtect
    test eax, eax
    jz 1f
    xor eax, eax
    WRET
1:  mov rax, -EINVAL
    WRET
ENDW

FUNC vt_sys_madvise
    xor eax, eax
    ret

# ---------------------------------------------------------------- process
WBEGIN vt_sys_exit, 0x28
    mov ecx, edi
    WCALL W_ExitProcess
    int3
ENDW
WBEGIN vt_sys_getpid, 0x28
    WCALL W_GetCurrentProcessId
    WRET 0x28
ENDW
WBEGIN vt_sys_gettid, 0x28
    WCALL W_GetCurrentThreadId
    WRET 0x28
ENDW
FUNC vt_sys_getppid
    mov rax, -ENOSYS
    ret
FUNC vt_sys_brk
    mov rax, -ENOSYS
    ret
FUNC vt_sys_readlink
    mov rax, -ENOSYS
    ret
FUNC vt_sys_fcntl
    mov rax, -ENOSYS
    ret
FUNC vt_sys_sigaltstack
    xor eax, eax
    ret
FUNC vt_sys_sigprocmask
    xor eax, eax
    ret

# ---------------------------------------------------------------- time
WBEGIN vt_sys_clock_gettime
    mov [rsp + 0x30], rsi
    test edi, edi
    jnz 2f
    lea rcx, [rsp + 0x38]
    WCALL W_GetSystemTimePreciseAsFileTime
    mov rax, [rsp + 0x38]
    mov rcx, 116444736000000000
    sub rax, rcx
    xor edx, edx
    mov ecx, 10000000
    div rcx
    imul rdx, rdx, 100
    mov rsi, [rsp + 0x30]
    mov [rsi], rax
    mov [rsi + 8], rdx
    xor eax, eax
    WRET
2:  lea rcx, [rsp + 0x38]
    WCALL W_QueryPerformanceCounter
    lea rcx, [rsp + 0x40]
    WCALL W_QueryPerformanceFrequency
    mov rax, [rsp + 0x38]
    xor edx, edx
    mov rcx, [rsp + 0x40]
    div rcx
    mov r8, rax
    mov rax, rdx
    mov rdx, 1000000000
    mul rdx
    div rcx
    mov rsi, [rsp + 0x30]
    mov [rsi], r8
    mov [rsi + 8], rax
    xor eax, eax
    WRET
ENDW

WBEGIN vt_sys_nanosleep, 0x28
    mov rax, [rdi]
    imul r8, rax, 1000
    mov rax, [rdi + 8]
    add rax, 999999
    xor edx, edx
    mov ecx, 1000000
    div rcx
    add rax, r8
    mov rcx, 0xfffffffe
    cmp rax, rcx
    cmova rax, rcx
    mov rcx, rax
    WCALL W_Sleep
    xor eax, eax
    WRET 0x28
ENDW

# ---------------------------------------------------------------- random (ProcessPrng from bcryptprimitives, loaded on first use)
WBEGIN vt_sys_getrandom
    mov [rsp + 0x30], rdi
    mov [rsp + 0x38], rsi
    cmp qword ptr [rip + vt_win_slots + 8*W_ProcessPrng], 0
    jne 1f
    lea rcx, [rip + vt_win_str_prng]
    WCALL W_LoadLibraryA
    test rax, rax
    jz 2f
    call vt_win_resolve_all
    cmp qword ptr [rip + vt_win_slots + 8*W_ProcessPrng], 0
    je 2f
1:  mov rcx, [rsp + 0x30]
    mov rdx, [rsp + 0x38]
    WCALL W_ProcessPrng
    test eax, eax
    jz 2f
    mov rax, [rsp + 0x38]
    WRET
2:  mov rax, -EIO
    WRET
ENDW

# ---------------------------------------------------------------- futex (WaitOnAddress family from ntdll)
WBEGIN vt_sys_futex_wait
    mov [rsp + 0x30], esi
    cmp [rdi], esi
    jne 7f
    xor r9d, r9d
    test rdx, rdx
    jz 1f
    mov rax, [rdx]
    imul rax, rax, 10000000
    mov rcx, [rdx + 8]
    mov r8, rax
    mov rax, rcx
    xor edx, edx
    mov ecx, 100
    div rcx
    add rax, r8
    neg rax
    mov [rsp + 0x38], rax           # relative timeout, 100 ns units, negative
    lea r9, [rsp + 0x38]
1:  mov rcx, rdi
    lea rdx, [rsp + 0x30]
    mov r8d, 4
    WCALL W_RtlWaitOnAddress
    cmp eax, 0x102                  # STATUS_TIMEOUT
    je 8f
    test eax, eax
    js 9f
    xor eax, eax
    WRET
7:  mov rax, -EAGAIN
    WRET
8:  mov rax, -ETIMEDOUT
    WRET
9:  mov rax, -EINVAL
    WRET
ENDW

WBEGIN vt_sys_futex_wake, 0x28
    mov rcx, rdi
    cmp esi, 1
    jne 1f
    WCALL W_RtlWakeAddressSingle
    xor eax, eax
    WRET 0x28
1:  WCALL W_RtlWakeAddressAll
    xor eax, eax
    WRET 0x28
ENDW

# ---------------------------------------------------------------- threads
# vt_win_thread_boot(block*) : Windows-ABI thread entry; block = { fn, arg, tls } lives at the start of the caller supplied stack memory.
FUNCW vt_win_thread_boot
    push rbx
    .seh_pushreg rbx
    sub rsp, 0x20
    .seh_stackalloc 0x20
    .seh_endprologue
    mov rbx, rcx
    mov rdx, [rbx + 16]
    test rdx, rdx
    jz 1f
    lea rax, [rip + vt_state]
    mov ecx, [rax + VS_TLS]
    WCALL W_TlsSetValue
1:  mov rdi, [rbx + 8]
    mov rax, [rbx]
    call rax
    add rsp, 0x20
    pop rbx
    ret
ENDW

# vt_sys_thread_create(fn, arg, stack_base, stack_size, tls) -> thread id or -errno (the OS allocates the stack: size is a reservation)
WBEGIN vt_sys_thread_create
    mov [rdx], rdi
    mov [rdx + 8], rsi
    mov [rdx + 16], r8
    mov r9, rdx                     # lpParameter
    mov edx, ecx                    # dwStackSize
    xor ecx, ecx
    lea r8, [rip + vt_win_thread_boot]
    xor eax, eax
    test edx, edx
    jz 1f
    mov eax, 0x10000                # STACK_SIZE_PARAM_IS_A_RESERVATION
1:  mov [rsp + 0x20], rax
    lea rax, [rsp + 0x30]
    mov [rsp + 0x28], rax
    WCALL W_CreateThread
    test rax, rax
    jz 2f
    mov rcx, rax
    WCALL W_CloseHandle
    mov eax, [rsp + 0x30]
    WRET
2:  call vt_win_err
    WRET
ENDW

# ---------------------------------------------------------------- signals: vectored exception handling
# vt_win_veh_entry(EXCEPTION_POINTERS*) -> EXCEPTION_CONTINUE_EXECUTION (-1) when a seed handler ran, else EXCEPTION_CONTINUE_SEARCH (0)
W2V_BEGIN vt_win_veh_entry
    mov rbx, rcx
    mov rax, [rbx]
    mov eax, [rax]                  # ExceptionCode
    mov ecx, SIGSEGV
    cmp eax, 0xc0000005
    je 2f
    cmp eax, 0xc00000fd
    je 2f
    mov ecx, SIGBUS
    cmp eax, 0xc0000006
    je 2f
    mov ecx, SIGILL
    cmp eax, 0xc000001d
    je 2f
    cmp eax, 0xc000001e
    je 2f
    mov ecx, SIGFPE
    cmp eax, 0xc0000094
    je 2f
    cmp eax, 0xc0000095
    je 2f
    cmp eax, 0xc000008e
    jb 1f
    cmp eax, 0xc0000093
    jbe 2f
1:  mov ecx, SIGTRAP
    cmp eax, 0x80000003
    je 2f
    cmp eax, 0x80000004
    je 2f
    xor eax, eax
    jmp 9f
2:  lea rdx, [rip + vt_win_handlers]
    mov rax, [rdx + rcx*8]
    test rax, rax
    jz 8f
    mov edi, ecx
    mov rsi, [rbx]                  # EXCEPTION_RECORD*  (siginfo)
    mov rdx, [rbx + 8]              # CONTEXT*           (ucontext, the handler may edit rip/regs)
    call rax
    mov eax, -1
    jmp 9f
8:  xor eax, eax
9:  W2V_END
ENDW

# vt_win_ctrl_entry(DWORD type) -> TRUE when handled : console Ctrl-C/Break -> SIGINT, close/logoff/shutdown -> SIGTERM
W2V_BEGIN vt_win_ctrl_entry
    mov ecx, SIGINT
    cmp edx, 1
    jb 1f
    je 1f
    mov ecx, SIGTERM
1:  lea rdx, [rip + vt_win_handlers]
    mov rax, [rdx + rcx*8]
    test rax, rax
    jz 8f
    mov edi, ecx
    xor esi, esi
    xor edx, edx
    call rax
    mov eax, 1
    jmp 9f
8:  xor eax, eax
9:  W2V_END
ENDW

# vt_sys_sigaction(sig, handler, flags, old_out_or_0) : handler(sig, EXCEPTION_RECORD*, CONTEXT*)
WBEGIN vt_sys_sigaction
    cmp edi, 32
    jae 8f
    mov eax, edi
    lea rdx, [rip + vt_win_handlers]
    mov rax, [rdx + rax*8]
    test rcx, rcx
    jz 1f
    mov [rcx], rax
1:  mov eax, edi
    mov [rdx + rax*8], rsi
    cmp dword ptr [rip + vt_win_veh_on], 0
    jne 2f
    mov dword ptr [rip + vt_win_veh_on], 1
    mov [rsp + 0x30], rdi
    mov ecx, 1
    lea rdx, [rip + vt_win_veh_entry]
    WCALL W_AddVectoredExceptionHandler
    mov rdi, [rsp + 0x30]
2:  cmp edi, SIGINT
    je 3f
    cmp edi, SIGTERM
    jne 4f
3:  cmp dword ptr [rip + vt_win_ctrl_on], 0
    jne 4f
    mov dword ptr [rip + vt_win_ctrl_on], 1
    lea rcx, [rip + vt_win_ctrl_entry]
    mov edx, 1
    WCALL W_SetConsoleCtrlHandler
4:  xor eax, eax
    WRET
8:  mov rax, -EINVAL
    WRET
ENDW

# vt_sys_kill(pid, sig) : own process only (raise): runs the handler, or terminates with 128+sig when there is none.
WBEGIN vt_sys_kill
    mov [rsp + 0x30], rdi
    mov [rsp + 0x38], rsi
    WCALL W_GetCurrentProcessId
    mov rdi, [rsp + 0x30]
    mov rsi, [rsp + 0x38]
    cmp eax, edi
    jne 8f
    test esi, esi
    jz 7f
    cmp esi, 32
    jae 9f
    lea rdx, [rip + vt_win_handlers]
    mov rax, [rdx + rsi*8]
    test rax, rax
    jz 6f
    mov edi, esi
    xor esi, esi
    xor edx, edx
    call rax
7:  xor eax, eax
    WRET
6:  lea ecx, [rsi + 128]
    WCALL W_ExitProcess
8:  mov rax, -ENOSYS
    WRET
9:  mov rax, -EINVAL
    WRET
ENDW

# ---------------------------------------------------------------- path functions
.macro WPATH1 name, api, second_zero=0
WBEGIN_BIG vt_sys_\name
    lea rsi, [rsp + 0x58]
    mov edx, 2040
    call vt_win_u8_to_w
    test eax, eax
    js 9f
    lea rcx, [rsp + 0x58]
.if \second_zero
    xor edx, edx
.endif
    WCALL \api
    test eax, eax
    jz 8f
    xor eax, eax
    WRET_BIG
8:  call vt_win_err
    WRET_BIG
9:  mov rax, -EINVAL
    WRET_BIG
ENDW
.endm
WPATH1 unlink, W_DeleteFileW
WPATH1 rmdir, W_RemoveDirectoryW
WPATH1 chdir, W_SetCurrentDirectoryW
WPATH1 mkdir, W_CreateDirectoryW, 1

# vt_sys_rename(old, new)
WBEGIN_BIG vt_sys_rename, 2
    mov [rsp + 0x30], rsi
    lea rsi, [rsp + 0x58]
    mov edx, 2040
    call vt_win_u8_to_w
    test eax, eax
    js 9f
    mov rdi, [rsp + 0x30]
    lea rsi, [rsp + 0x1058]
    mov edx, 2040
    call vt_win_u8_to_w
    test eax, eax
    js 9f
    lea rcx, [rsp + 0x58]
    lea rdx, [rsp + 0x1058]
    mov r8d, 1                      # MOVEFILE_REPLACE_EXISTING
    WCALL W_MoveFileExW
    test eax, eax
    jz 8f
    xor eax, eax
    WRET_BIG 2
8:  call vt_win_err
    WRET_BIG 2
9:  mov rax, -EINVAL
    WRET_BIG 2
ENDW

# vt_sys_getcwd(buf, size) -> length including NUL, or -errno
WBEGIN_BIG vt_sys_getcwd
    mov [rsp + 0x30], rdi
    mov [rsp + 0x38], rsi
    mov ecx, 2040
    lea rdx, [rsp + 0x58]
    WCALL W_GetCurrentDirectoryW
    test eax, eax
    jz 8f
    mov esi, eax
    lea rdi, [rsp + 0x58]
    mov rdx, [rsp + 0x30]
    mov rcx, [rsp + 0x38]
    call vt_win_w_to_u8
    inc rax
    WRET_BIG
8:  call vt_win_err
    WRET_BIG
ENDW

# ---------------------------------------------------------------- pipe / dup2 / ioctl / directory listing
WBEGIN vt_sys_pipe
    mov [rsp + 0x40], rdi
    lea rcx, [rsp + 0x30]
    lea rdx, [rsp + 0x38]
    xor r8d, r8d
    xor r9d, r9d
    WCALL W_CreatePipe
    test eax, eax
    jz 1f
    mov rdi, [rsp + 0x40]
    mov eax, [rsp + 0x30]
    mov [rdi], eax
    mov eax, [rsp + 0x38]
    mov [rdi + 4], eax
    xor eax, eax
    WRET
1:  call vt_win_err
    WRET
ENDW

# vt_sys_dup2(old, new) : only onto fds 0..2 (SetStdHandle); anything else -ENOSYS
WBEGIN vt_sys_dup2
    cmp rsi, 2
    ja 8f
    mov [rsp + 0x30], rsi
    FD2H
    mov rcx, -10
    sub rcx, [rsp + 0x30]
    mov rdx, rdi
    WCALL W_SetStdHandle
    test eax, eax
    jz 7f
    mov rax, [rsp + 0x30]
    WRET
7:  call vt_win_err
    WRET
8:  mov rax, -ENOSYS
    WRET
ENDW

# vt_sys_ioctl(handle, code, req*) with req = { in*, in_len, out*, out_len } ; returns bytes returned
WBEGIN vt_sys_ioctl
    mov rcx, rdi
    mov rax, rdx
    mov rdx, rsi
    mov r8, [rax]
    mov r9d, [rax + 8]
    mov r10, [rax + 16]
    mov [rsp + 0x20], r10
    mov r10d, [rax + 24]
    mov [rsp + 0x28], r10
    lea r10, [rsp + 0x40]
    mov [rsp + 0x30], r10
    mov qword ptr [rsp + 0x38], 0
    WCALL W_DeviceIoControl
    test eax, eax
    jz 1f
    mov eax, [rsp + 0x40]
    WRET
1:  call vt_win_err
    WRET
ENDW

# vt_sys_getdents(dir_handle, buf, size) -> bytes of FILE_DIRECTORY_INFORMATION records, 0 at the end
WBEGIN vt_sys_getdents, 0x78
    mov rcx, rdi
    lea rax, [rsp + 0x58]
    mov [rsp + 0x20], rax           # IoStatusBlock
    mov [rsp + 0x28], rsi           # FileInformation
    mov [rsp + 0x30], rdx           # Length
    mov qword ptr [rsp + 0x38], 1   # FileDirectoryInformation
    mov qword ptr [rsp + 0x40], 0   # ReturnSingleEntry
    mov qword ptr [rsp + 0x48], 0   # FileName
    mov qword ptr [rsp + 0x50], 0   # RestartScan
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    WCALL W_NtQueryDirectoryFile
    test eax, eax
    jz 1f
    cmp eax, 0x80000006             # STATUS_NO_MORE_FILES
    je 2f
    mov rax, -EIO
    WRET 0x78
1:  mov rax, [rsp + 0x58 + 8]
    WRET 0x78
2:  xor eax, eax
    WRET 0x78
ENDW

# vt_win_cmdline_build(argv, dst, tmp) -> wide chars written (no NUL); tmp = 4096 bytes scratch. Quotes arguments with blanks/quotes or empty.
LFUNC vt_win_cmdline_build
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov r15, rsi                    # dst start
    xor ebx, ebx
1:  mov rdi, [r12 + rbx*8]
    test rdi, rdi
    jz 9f
    test ebx, ebx
    jz 2f
    mov word ptr [r13], 0x20
    add r13, 2
2:  mov rsi, r14
    mov edx, 2040
    call vt_win_u8_to_w
    xor ecx, ecx                    # need quotes?
    mov r8, r14
    cmp word ptr [r8], 0
    jne 3f
    mov ecx, 1
3:  movzx eax, word ptr [r8]
    test eax, eax
    jz 5f
    cmp eax, 0x20
    je 4f
    cmp eax, 9
    je 4f
    cmp eax, 0x22
    jne 6f
4:  mov ecx, 1
6:  add r8, 2
    jmp 3b
5:  test ecx, ecx
    jz 7f
    mov word ptr [r13], 0x22
    add r13, 2
7:  mov r8, r14
8:  movzx eax, word ptr [r8]
    test eax, eax
    jz 10f
    cmp eax, 0x22
    jne 11f
    mov word ptr [r13], 0x5c        # escape an embedded quote
    add r13, 2
11: mov [r13], ax
    add r13, 2
    add r8, 2
    jmp 8b
10: test ecx, ecx
    jz 12f
    mov word ptr [r13], 0x22
    add r13, 2
12: inc ebx
    jmp 1b
9:  mov word ptr [r13], 0
    mov rax, r13
    sub rax, r15
    shr rax, 1
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
ENDF vt_win_cmdline_build

# vt_sys_spawn(path, argv, envp) -> child pid or -errno ; envp is ignored (the child inherits the environment)
WBEGIN_BIG vt_sys_spawn, 11
    mov [rsp + 0x30], rsi
    lea rsi, [rsp + 0x100]
    mov edx, 2040
    call vt_win_u8_to_w
    test eax, eax
    js 9f
    mov rdi, [rsp + 0x30]
    lea rsi, [rsp + 0x1100]
    lea rdx, [rsp + 0xa058]
    call vt_win_cmdline_build
    # STARTUPINFOW (cb = 0x68) at rsp+0x58, PROCESS_INFORMATION at rsp+0xc8
    lea rdi, [rsp + 0x58]
    xor eax, eax
    mov ecx, 0x68 + 24
    rep stosb
    mov dword ptr [rsp + 0x58], 0x68
    lea rcx, [rsp + 0x100]
    lea rdx, [rsp + 0x1100]
    xor r8d, r8d
    xor r9d, r9d
    mov qword ptr [rsp + 0x20], 1            # bInheritHandles
    mov qword ptr [rsp + 0x28], 0x400        # CREATE_UNICODE_ENVIRONMENT
    mov qword ptr [rsp + 0x30], 0
    mov qword ptr [rsp + 0x38], 0
    lea rax, [rsp + 0x58]
    mov [rsp + 0x40], rax
    lea rax, [rsp + 0xc8]
    mov [rsp + 0x48], rax
    WCALL W_CreateProcessW
    test eax, eax
    jz 8f
    mov rcx, [rsp + 0xc8 + 8]                # hThread
    WCALL W_CloseHandle
    mov eax, [rsp + 0xc8 + 16]               # dwProcessId
    lea rdx, [rip + vt_win_children]
    xor ecx, ecx
1:  cmp qword ptr [rdx + rcx*8], 0
    je 2f
    add ecx, 2
    cmp ecx, 32
    jb 1b
    jmp 3f
2:  mov [rdx + rcx*8], rax
    mov r8, [rsp + 0xc8]
    mov [rdx + rcx*8 + 8], r8
3:  WRET_BIG 11
8:  call vt_win_err
    WRET_BIG 11
9:  mov rax, -EINVAL
    WRET_BIG 11
ENDW

# vt_sys_wait4(pid, status*, options, rusage*) : pid -1 = any child; options bit 0 = WNOHANG ; status = exit code << 8
WBEGIN vt_sys_wait4
    mov [rsp + 0x30], rsi
    mov [rsp + 0x38], rdx
    lea r8, [rip + vt_win_children]
    xor ecx, ecx
1:  mov rax, [r8 + rcx*8]
    test rax, rax
    jz 2f
    cmp edi, -1
    je 3f
    cmp eax, edi
    je 3f
2:  add ecx, 2
    cmp ecx, 32
    jb 1b
    mov rax, -10                    # ECHILD
    WRET
3:  mov [rsp + 0x40], rcx
    mov [rsp + 0x48], rax
    mov rcx, [r8 + rcx*8 + 8]
    mov [rsp + 0x50], rcx
    mov edx, -1
    test dword ptr [rsp + 0x38], 1
    jz 4f
    xor edx, edx
4:  WCALL W_WaitForSingleObject
    cmp eax, 0x102
    jne 5f
    xor eax, eax
    WRET
5:  mov rcx, [rsp + 0x50]
    lea rdx, [rsp + 0x58]
    mov dword ptr [rsp + 0x58], 0
    WCALL W_GetExitCodeProcess
    mov rdx, [rsp + 0x30]
    test rdx, rdx
    jz 6f
    mov eax, [rsp + 0x58]
    and eax, 0xff
    shl eax, 8
    mov [rdx], eax
6:  mov rcx, [rsp + 0x50]
    WCALL W_CloseHandle
    mov rcx, [rsp + 0x40]
    lea r8, [rip + vt_win_children]
    mov qword ptr [r8 + rcx*8], 0
    mov qword ptr [r8 + rcx*8 + 8], 0
    mov rax, [rsp + 0x48]
    WRET
ENDW

# vt_sys_execve(path, argv, envp) : spawn, wait, exit with the child's code (Windows has no replace-image exec)
WBEGIN vt_sys_execve
    call vt_sys_spawn
    test rax, rax
    js 1f
    mov rdi, rax
    lea rsi, [rsp + 0x30]
    xor edx, edx
    xor ecx, ecx
    call vt_sys_wait4
    mov ecx, [rsp + 0x30]
    shr ecx, 8
    WCALL W_ExitProcess
1:  WRET
ENDW

# ---------------------------------------------------------------- sockets (ws2_32 loaded on the first call)
WBEGIN vt_win_ws_ready, 0x1d8
    cmp dword ptr [rip + vt_win_ws_state], 1
    je 2f
    lea rcx, [rip + vt_win_str_ws2]
    WCALL W_LoadLibraryA
    test rax, rax
    jz 9f
    call vt_win_resolve_all
    mov ecx, 0x202
    lea rdx, [rsp + 0x30]
    WCALL W_WSAStartup
    test eax, eax
    jnz 9f
    mov dword ptr [rip + vt_win_ws_state], 1
2:  xor eax, eax
    WRET 0x1d8
9:  mov eax, -1
    WRET 0x1d8
ENDW

.macro WSOCK name
WBEGIN vt_sys_\name, 0x78
    mov [rsp + 0x30], rdi
    mov [rsp + 0x38], rsi
    mov [rsp + 0x40], rdx
    mov [rsp + 0x48], rcx
    mov [rsp + 0x50], r8
    mov [rsp + 0x58], r9
    call vt_win_ws_ready
    test eax, eax
    jnz 9f
    mov rcx, [rsp + 0x30]
    mov rdx, [rsp + 0x38]
    mov r8, [rsp + 0x40]
    mov r9, [rsp + 0x48]
    mov rax, [rsp + 0x50]
    mov [rsp + 0x20], rax
    mov rax, [rsp + 0x58]
    mov [rsp + 0x28], rax
    WCALL W_\name
    movsxd rax, eax
    test rax, rax
    js 9f
    WRET 0x78
9:  mov rax, -EIO
    WRET 0x78
ENDW
.endm
WSOCK socket
WSOCK connect
WSOCK bind
WSOCK listen
WSOCK accept
WSOCK sendto
WSOCK recvfrom
WSOCK shutdown
WSOCK setsockopt
WSOCK getsockopt
WSOCK closesocket
