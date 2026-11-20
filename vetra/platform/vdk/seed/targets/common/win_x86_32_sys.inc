# =============================================================================
# win_x86_32_sys.inc : seed OS layer for i386 Windows (PE32) over kernel32 / ntdll stdcall exports found through the PEB.
# Seed convention cdecl; contract as in the other kits: eax >= 0 success, -errno failure, fd == HANDLE (0..2 = std handles).
# Not implemented on this kit (return -ENOSYS, listed in the README): execve, wait4, ioctl, sockets, readlink, fcntl, getppid.
# timespec = { int64 sec, int64 nsec }.
# =============================================================================
SECT_RODATA
.balign 4
vt_win_prot:
    .long 0x01, 0x02, 0x04, 0x04, 0x10, 0x20, 0x40, 0x40
vt_win_errtab:
    .long 2, 2, 3, 2, 5, 13, 6, 9, 8, 12, 14, 12, 32, 16, 33, 16, 38, 0, 80, 17
    .long 87, 22, 109, 32, 123, 22, 183, 17, 258, 110, 995, 4, 1450, 12, 0, 0
vt_win_str_prng: .asciz "bcryptprimitives.dll"
SECT_DATA
.balign 16
vt_win_handlers: .zero 4*32
vt_win_veh_on:   .long 0

FUNC vt_win_err
    WCALL W_GetLastError
    mov edx, offset vt_win_errtab
1:  mov ecx, [edx]
    test ecx, ecx
    jz 3f
    cmp ecx, eax
    je 2f
    add edx, 8
    jmp 1b
2:  mov eax, [edx + 4]
    neg eax
    ret
3:  mov eax, -EIO
    ret

.macro FD2H argoff
    mov eax, [ebp + \argoff]
    cmp eax, 2
    ja 1f
    mov ecx, -10
    sub ecx, eax
    push ecx
    WCALL W_GetStdHandle
1:
.endm
.macro ENOSYS_FN name
FUNC vt_sys_\name
    mov eax, -ENOSYS
    ret
.endm
ENOSYS_FN execve
ENOSYS_FN wait4
ENOSYS_FN ioctl
ENOSYS_FN readlink
ENOSYS_FN fcntl
ENOSYS_FN getppid
ENOSYS_FN brk
ENOSYS_FN socket
ENOSYS_FN connect
ENOSYS_FN bind
ENOSYS_FN listen
ENOSYS_FN accept
ENOSYS_FN sendto
ENOSYS_FN recvfrom
ENOSYS_FN shutdown
ENOSYS_FN setsockopt
ENOSYS_FN getsockopt
FUNC vt_sys_madvise
    xor eax, eax
    ret
FUNC vt_sys_sigaltstack
    xor eax, eax
    ret
FUNC vt_sys_sigprocmask
    xor eax, eax
    ret

FUNC vt_sys_write
    push ebp
    mov ebp, esp
    sub esp, 8
    FD2H 8
    lea ecx, [ebp - 4]
    push 0
    push ecx
    push dword ptr [ebp + 16]
    push dword ptr [ebp + 12]
    push eax
    WCALL W_WriteFile
    test eax, eax
    jz 1f
    mov eax, [ebp - 4]
    leave
    ret
1:  call vt_win_err
    leave
    ret
FUNC vt_sys_read
    push ebp
    mov ebp, esp
    sub esp, 8
    FD2H 8
    lea ecx, [ebp - 4]
    push 0
    push ecx
    push dword ptr [ebp + 16]
    push dword ptr [ebp + 12]
    push eax
    WCALL W_ReadFile
    test eax, eax
    jz 1f
    mov eax, [ebp - 4]
    leave
    ret
1:  call vt_win_err
    cmp eax, -EPIPE
    jne 2f
    xor eax, eax
2:  leave
    ret
FUNC vt_sys_close
    push dword ptr [esp + 4]
    WCALL W_CloseHandle
    test eax, eax
    jz 1f
    xor eax, eax
    ret
1:  mov eax, -EBADF
    ret
FUNC vt_sys_lseek
    push ebp
    mov ebp, esp
    sub esp, 8
    FD2H 8
    mov edx, eax
    mov eax, [ebp + 12]
    cdq
    lea ecx, [ebp - 8]
    push dword ptr [ebp + 16]
    push ecx
    push edx
    push eax
    push dword ptr [ebp + 8]
    WCALL W_SetFilePointerEx
    test eax, eax
    jz 1f
    mov eax, [ebp - 8]
    leave
    ret
1:  call vt_win_err
    leave
    ret
FUNC vt_sys_fsync
    push dword ptr [esp + 4]
    WCALL W_FlushFileBuffers
    test eax, eax
    jz 1f
    xor eax, eax
    ret
1:  call vt_win_err
    ret
FUNC vt_sys_ftruncate
    push ebp
    mov ebp, esp
    sub esp, 8
    lea ecx, [ebp - 8]
    push 0
    push ecx
    push 0
    push dword ptr [ebp + 12]
    push dword ptr [ebp + 8]
    WCALL W_SetFilePointerEx
    test eax, eax
    jz 1f
    push dword ptr [ebp + 8]
    WCALL W_SetEndOfFile
    test eax, eax
    jz 1f
    xor eax, eax
    leave
    ret
1:  call vt_win_err
    leave
    ret

# vt_sys_open(path, flags, mode)
FUNC vt_sys_open
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 0x1000
    or dword ptr [esp], 0
    mov eax, esp
    CALL3 vt_win_u8_to_w, "dword ptr [ebp + 8]", eax, 2040
    test eax, eax
    js 9f
    mov esi, [ebp + 12]
    mov eax, esi
    and eax, 3
    mov edx, 0x80000000
    cmp eax, 1
    jne 1f
    mov edx, 0x40000000
1:  cmp eax, 2
    jne 2f
    mov edx, 0xc0000000
2:  test esi, O_APPEND
    jz 3f
    and edx, 0x80000000
    or edx, 4
3:  mov eax, 3
    test esi, O_CREAT
    jz 6f
    mov eax, 4
    test esi, O_EXCL
    jz 4f
    mov eax, 1
    jmp 7f
4:  test esi, O_TRUNC
    jz 7f
    mov eax, 2
    jmp 7f
6:  test esi, O_TRUNC
    jz 7f
    mov eax, 5
7:  mov ecx, 0x80
    test esi, O_DIRECTORY
    jz 8f
    mov ecx, 0x02000000
8:  push 0
    push ecx
    push eax
    push 0
    push 7
    push edx
    lea eax, [esp + 24]
    push eax
    WCALL W_CreateFileW
    cmp eax, -1
    je 10f
    add esp, 0x1000
    jmp 11f
9:  mov eax, -EINVAL
    jmp 12f
10: call vt_win_err
12: add esp, 0x1000
11: pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# vt_sys_fstat(handle, buf): buf = 6 x u64 { size, mode, last_write_filetime, attributes, nlink, file_index }
FUNC vt_sys_fstat
    push ebp
    mov ebp, esp
    sub esp, 56
    FD2H 8
    lea ecx, [ebp - 56]
    push ecx
    push eax
    WCALL W_GetFileInformationByHandle
    test eax, eax
    jz 1f
    mov edx, [ebp + 12]
    mov eax, [ebp - 56 + 36]
    mov [edx], eax
    mov eax, [ebp - 56 + 32]
    mov [edx + 4], eax
    mov eax, [ebp - 56]
    mov ecx, 0x81a4
    test al, 0x10
    jz 2f
    mov ecx, 0x41ed
2:  mov [edx + 8], ecx
    mov dword ptr [edx + 12], 0
    mov [edx + 24], eax
    mov dword ptr [edx + 28], 0
    mov eax, [ebp - 56 + 20]
    mov [edx + 16], eax
    mov eax, [ebp - 56 + 24]
    mov [edx + 20], eax
    mov eax, [ebp - 56 + 40]
    mov [edx + 32], eax
    mov dword ptr [edx + 36], 0
    mov eax, [ebp - 56 + 48]
    mov [edx + 40], eax
    mov eax, [ebp - 56 + 44]
    mov [edx + 44], eax
    xor eax, eax
    leave
    ret
1:  call vt_win_err
    leave
    ret

# vt_sys_stat(path, buf)
FUNC vt_sys_stat
    push ebp
    mov ebp, esp
    push ebx
    sub esp, 0x1000
    or dword ptr [esp], 0
    mov eax, esp
    CALL3 vt_win_u8_to_w, "dword ptr [ebp + 8]", eax, 2040
    test eax, eax
    js 9f
    push 0
    push 0x02000000
    push 3
    push 0
    push 7
    push 0x80
    lea eax, [esp + 24]
    push eax
    WCALL W_CreateFileW
    cmp eax, -1
    je 10f
    mov ebx, eax
    push dword ptr [ebp + 12]
    push ebx
    call vt_sys_fstat
    add esp, 8
    push eax
    push ebx
    WCALL W_CloseHandle
    pop eax
    jmp 11f
9:  mov eax, -EINVAL
    jmp 11f
10: call vt_win_err
11: add esp, 0x1000
    pop ebx
    pop ebp
    ret

# ---------------------------------------------------------------- memory
FUNC vt_sys_mmap
    push ebp
    mov ebp, esp
    push ebx
    mov eax, [ebp + 16]
    and eax, 7
    mov ebx, [vt_win_prot + eax*4]
    cmp dword ptr [ebp + 24], -1
    jne 2f
    push ebx
    push 0x3000
    push dword ptr [ebp + 12]
    push dword ptr [ebp + 8]
    WCALL W_VirtualAlloc
    test eax, eax
    jnz 9f
    mov eax, -ENOMEM
    jmp 9f
2:  push 0                           # file backed, private copy-on-write view
    push 0
    push 0
    push 8
    push 0
    push dword ptr [ebp + 24]
    WCALL W_CreateFileMappingW
    test eax, eax
    jz 8f
    mov ebx, eax
    push dword ptr [ebp + 12]
    push dword ptr [ebp + 28]
    push 0
    push 1
    push ebx
    WCALL W_MapViewOfFile
    push eax
    push ebx
    WCALL W_CloseHandle
    pop eax
    test eax, eax
    jnz 9f
    mov eax, -ENOMEM
    jmp 9f
8:  call vt_win_err
9:  pop ebx
    pop ebp
    ret
FUNC vt_sys_munmap
    push 0x8000
    push 0
    push dword ptr [esp + 12]
    WCALL W_VirtualFree
    test eax, eax
    jnz 1f
    push dword ptr [esp + 4]
    WCALL W_UnmapViewOfFile
    test eax, eax
    jz 2f
1:  xor eax, eax
    ret
2:  mov eax, -EINVAL
    ret
FUNC vt_sys_mprotect
    push ebp
    mov ebp, esp
    sub esp, 8
    mov eax, [ebp + 16]
    and eax, 7
    mov eax, [vt_win_prot + eax*4]
    lea ecx, [ebp - 4]
    push ecx
    push eax
    push dword ptr [ebp + 12]
    push dword ptr [ebp + 8]
    WCALL W_VirtualProtect
    test eax, eax
    jz 1f
    xor eax, eax
    leave
    ret
1:  mov eax, -EINVAL
    leave
    ret

# ---------------------------------------------------------------- process / time
FUNC vt_sys_exit
    push dword ptr [esp + 4]
    WCALL W_ExitProcess
    int3
FUNC vt_sys_getpid
    WCALL W_GetCurrentProcessId
    ret
FUNC vt_sys_gettid
    WCALL W_GetCurrentThreadId
    ret

# vt_win_div1e7(lo, hi, q64*) -> remainder ; unsigned 64-bit division by 10^7 using two 32-bit divs
LFUNC vt_win_div1e7
    push ebx
    mov ebx, 10000000
    mov eax, [esp + 12]
    xor edx, edx
    div ebx
    mov ecx, [esp + 16]
    mov [ecx + 4], eax
    mov eax, [esp + 8]
    div ebx
    mov [ecx], eax
    mov eax, edx
    pop ebx
    ret

# vt_sys_clock_gettime(clock, timespec64*) : REALTIME = precise system time, anything else = KUSER_SHARED_DATA.InterruptTime
FUNC vt_sys_clock_gettime
    push ebp
    mov ebp, esp
    sub esp, 16
    cmp dword ptr [ebp + 8], 0
    jne 2f
    lea eax, [ebp - 8]
    push eax
    WCALL W_GetSystemTimePreciseAsFileTime
    mov eax, [ebp - 8]
    mov edx, [ebp - 4]
    sub eax, 0xd53e8000              # 116444736000000000 = 0x019DB1DED53E8000
    sbb edx, 0x019db1de
    jmp 4f
2:  mov edx, 0x7ffe0000
3:  mov edx, [0x7ffe0000 + 0x0c]
    mov eax, [0x7ffe0000 + 0x08]
    cmp edx, [0x7ffe0000 + 0x10]
    jne 3b
4:  mov [ebp - 8], eax
    mov [ebp - 4], edx
    lea ecx, [ebp - 16]
    push ecx
    push edx
    push eax
    call vt_win_div1e7
    add esp, 12
    imul eax, eax, 100
    mov ecx, [ebp + 12]
    mov [ecx + 8], eax
    mov dword ptr [ecx + 12], 0
    mov eax, [ebp - 16]
    mov [ecx], eax
    mov eax, [ebp - 12]
    mov [ecx + 4], eax
    xor eax, eax
    leave
    ret
FUNC vt_sys_nanosleep
    mov ecx, [esp + 4]
    mov eax, [ecx]
    imul eax, eax, 1000
    mov edx, [ecx + 8]
    add edx, 999999
    push eax
    mov eax, edx
    xor edx, edx
    mov ecx, 1000000
    div ecx
    pop ecx
    add eax, ecx
    push eax
    WCALL W_Sleep
    xor eax, eax
    ret

# ---------------------------------------------------------------- random / futex
FUNC vt_sys_getrandom
    cmp dword ptr [vt_win_slots + 4*W_ProcessPrng], 0
    jne 1f
    mov eax, offset vt_win_str_prng
    push eax
    WCALL W_LoadLibraryA
    test eax, eax
    jz 2f
    call vt_win_resolve_all
    cmp dword ptr [vt_win_slots + 4*W_ProcessPrng], 0
    je 2f
1:  push dword ptr [esp + 8]
    push dword ptr [esp + 8]
    WCALL W_ProcessPrng
    test eax, eax
    jz 2f
    mov eax, [esp + 8]
    ret
2:  mov eax, -EIO
    ret
FUNC vt_sys_futex_wait
    push ebp
    mov ebp, esp
    push ebx
    sub esp, 16
    mov eax, [ebp + 12]
    mov ecx, [ebp + 8]
    cmp [ecx], eax
    jne 7f
    mov [ebp - 8], eax              # compare copy
    xor edx, edx
    mov ebx, [ebp + 16]
    test ebx, ebx
    jz 1f
    mov eax, [ebx]
    mov ecx, 10000000
    mul ecx                         # sec * 10^7
    mov [ebp - 16], eax
    mov [ebp - 12], edx
    mov eax, [ebx + 8]
    xor edx, edx
    mov ecx, 100
    div ecx                         # nsec / 100
    add [ebp - 16], eax
    adc dword ptr [ebp - 12], 0
    neg dword ptr [ebp - 12]        # negative = relative timeout
    neg dword ptr [ebp - 16]
    sbb dword ptr [ebp - 12], 0
    lea edx, [ebp - 16]
1:  push edx
    push 4
    lea eax, [ebp - 8]
    push eax
    push dword ptr [ebp + 8]
    WCALL W_RtlWaitOnAddress
    cmp eax, 0x102
    je 8f
    test eax, eax
    js 9f
    xor eax, eax
    jmp 10f
7:  mov eax, -EAGAIN
    jmp 10f
8:  mov eax, -ETIMEDOUT
    jmp 10f
9:  mov eax, -EINVAL
10: add esp, 16
    pop ebx
    pop ebp
    ret
FUNC vt_sys_futex_wake
    push dword ptr [esp + 4]
    cmp dword ptr [esp + 12], 1
    jne 1f
    WCALL W_RtlWakeAddressSingle
    xor eax, eax
    ret
1:  WCALL W_RtlWakeAddressAll
    xor eax, eax
    ret

# ---------------------------------------------------------------- threads / signals
# vt_win_thread_boot(block*) : stdcall thread start, block = { fn, arg, tls }
LFUNC vt_win_thread_boot
    push ebx
    mov ebx, [esp + 8]
    mov eax, [ebx + 8]
    test eax, eax
    jz 1f
    push eax
    push dword ptr [vt_state + VS_TLS]
    WCALL W_TlsSetValue
1:  sub esp, 12
    mov eax, [ebx + 4]
    mov [esp], eax
    call dword ptr [ebx]
    add esp, 12
    pop ebx
    ret 4
FUNC vt_sys_thread_create
    push ebp
    mov ebp, esp
    sub esp, 8
    mov edx, [ebp + 16]
    mov eax, [ebp + 8]
    mov [edx], eax
    mov eax, [ebp + 12]
    mov [edx + 4], eax
    mov eax, [ebp + 24]
    mov [edx + 8], eax
    xor eax, eax
    cmp dword ptr [ebp + 20], 0
    je 1f
    mov eax, 0x10000
1:  lea ecx, [ebp - 4]
    push ecx
    push eax
    push edx
    mov eax, offset vt_win_thread_boot
    push eax
    push dword ptr [ebp + 20]
    push 0
    WCALL W_CreateThread
    test eax, eax
    jz 2f
    push eax
    WCALL W_CloseHandle
    mov eax, [ebp - 4]
    leave
    ret
2:  call vt_win_err
    leave
    ret

# vt_win_veh_entry(EXCEPTION_POINTERS*) : stdcall, returns -1 (continue execution) when a seed handler ran, else 0
LFUNC vt_win_veh_entry
    push ebx
    mov ebx, [esp + 8]
    mov eax, [ebx]
    mov eax, [eax]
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
2:  mov eax, [vt_win_handlers + ecx*4]
    test eax, eax
    jz 8f
    sub esp, 12
    mov [esp], ecx
    mov edx, [ebx]
    mov [esp + 4], edx
    mov edx, [ebx + 4]
    mov [esp + 8], edx
    call eax
    add esp, 12
    mov eax, -1
    jmp 9f
8:  xor eax, eax
9:  pop ebx
    ret 4

# vt_sys_sigaction(sig, handler, flags, old_out_or_0) ; handler(sig, EXCEPTION_RECORD*, CONTEXT*)
FUNC vt_sys_sigaction
    mov ecx, [esp + 4]
    cmp ecx, 32
    jae 8f
    mov eax, [vt_win_handlers + ecx*4]
    mov edx, [esp + 16]
    test edx, edx
    jz 1f
    mov [edx], eax
1:  mov eax, [esp + 8]
    mov [vt_win_handlers + ecx*4], eax
    cmp dword ptr [vt_win_veh_on], 0
    jne 2f
    mov dword ptr [vt_win_veh_on], 1
    mov eax, offset vt_win_veh_entry
    push eax
    push 1
    WCALL W_AddVectoredExceptionHandler
2:  xor eax, eax
    ret
8:  mov eax, -EINVAL
    ret
FUNC vt_sys_kill
    WCALL W_GetCurrentProcessId
    cmp eax, [esp + 4]
    jne 8f
    mov ecx, [esp + 8]
    test ecx, ecx
    jz 7f
    cmp ecx, 32
    jae 9f
    mov eax, [vt_win_handlers + ecx*4]
    test eax, eax
    jz 6f
    sub esp, 12
    mov [esp], ecx
    mov dword ptr [esp + 4], 0
    mov dword ptr [esp + 8], 0
    call eax
    add esp, 12
7:  xor eax, eax
    ret
6:  add ecx, 128
    push ecx
    WCALL W_ExitProcess
8:  mov eax, -ENOSYS
    ret
9:  mov eax, -EINVAL
    ret

# ---------------------------------------------------------------- path functions (one UTF-16 buffer on the stack)
.macro WPATH1 name, api, second_zero=0
FUNC vt_sys_\name
    push ebp
    mov ebp, esp
    sub esp, 0x1000
    or dword ptr [esp], 0
    mov eax, esp
    CALL3 vt_win_u8_to_w, "dword ptr [ebp + 8]", eax, 2040
    test eax, eax
    js 9f
.if \second_zero
    push 0
.endif
    push esp
    lea eax, [ebp - 0x1000]
    mov [esp], eax
    WCALL \api
    test eax, eax
    jz 8f
    xor eax, eax
    leave
    ret
8:  call vt_win_err
    leave
    ret
9:  mov eax, -EINVAL
    leave
    ret
.endm
WPATH1 unlink, W_DeleteFileW
WPATH1 rmdir, W_RemoveDirectoryW
WPATH1 chdir, W_SetCurrentDirectoryW
WPATH1 mkdir, W_CreateDirectoryW, 1

# vt_sys_rename(old, new)
FUNC vt_sys_rename
    push ebp
    mov ebp, esp
    sub esp, 0x1000
    or dword ptr [esp], 0
    sub esp, 0x1000
    or dword ptr [esp], 0
    mov eax, esp
    CALL3 vt_win_u8_to_w, "dword ptr [ebp + 8]", eax, 2040
    test eax, eax
    js 9f
    lea eax, [ebp - 0x1000]
    CALL3 vt_win_u8_to_w, "dword ptr [ebp + 12]", eax, 2040
    test eax, eax
    js 9f
    push 1                           # MOVEFILE_REPLACE_EXISTING
    lea eax, [ebp - 0x1000]
    push eax
    lea eax, [ebp - 0x2000]
    push eax
    WCALL W_MoveFileExW
    test eax, eax
    jz 8f
    xor eax, eax
    leave
    ret
8:  call vt_win_err
    leave
    ret
9:  mov eax, -EINVAL
    leave
    ret

# vt_sys_getcwd(buf, size) -> length including NUL
FUNC vt_sys_getcwd
    push ebp
    mov ebp, esp
    sub esp, 0x1000
    or dword ptr [esp], 0
    mov eax, esp
    push eax
    push 2040
    WCALL W_GetCurrentDirectoryW
    test eax, eax
    jz 8f
    lea ecx, [ebp - 0x1000]
    push dword ptr [ebp + 12]
    push dword ptr [ebp + 8]
    push eax
    push ecx
    call vt_win_w_to_u8
    add esp, 16
    inc eax
    leave
    ret
8:  call vt_win_err
    leave
    ret

FUNC vt_sys_pipe
    push ebp
    mov ebp, esp
    sub esp, 8
    push 0
    push 0
    lea eax, [ebp - 4]
    push eax
    lea eax, [ebp - 8]
    push eax
    WCALL W_CreatePipe
    test eax, eax
    jz 1f
    mov ecx, [ebp + 8]
    mov eax, [ebp - 8]
    mov [ecx], eax
    mov eax, [ebp - 4]
    mov [ecx + 4], eax
    xor eax, eax
    leave
    ret
1:  call vt_win_err
    leave
    ret
FUNC vt_sys_dup2
    push ebp
    mov ebp, esp
    cmp dword ptr [ebp + 12], 2
    ja 8f
    FD2H 8
    push eax
    mov ecx, -10
    sub ecx, [ebp + 12]
    push ecx
    WCALL W_SetStdHandle
    test eax, eax
    jz 7f
    mov eax, [ebp + 12]
    leave
    ret
7:  call vt_win_err
    leave
    ret
8:  mov eax, -ENOSYS
    leave
    ret

# vt_sys_getdents(dir_handle, buf, size) -> bytes of FILE_DIRECTORY_INFORMATION, 0 at the end
FUNC vt_sys_getdents
    push ebp
    mov ebp, esp
    sub esp, 16
    push 0                           # RestartScan
    push 0                           # FileName
    push 0                           # ReturnSingleEntry
    push 1                           # FileDirectoryInformation
    push dword ptr [ebp + 16]
    push dword ptr [ebp + 12]
    lea eax, [ebp - 16]
    push eax
    push 0
    push 0
    push 0
    push dword ptr [ebp + 8]
    WCALL W_NtQueryDirectoryFile
    test eax, eax
    jz 1f
    cmp eax, 0x80000006
    je 2f
    mov eax, -EIO
    leave
    ret
1:  mov eax, [ebp - 12]
    leave
    ret
2:  xor eax, eax
    leave
    ret
