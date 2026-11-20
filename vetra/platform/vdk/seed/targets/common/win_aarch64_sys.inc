// =============================================================================
// win_aarch64_sys.inc : the seed OS layer for Windows on ARM64 over kernel32 / kernelbase / ntdll exports resolved by hash (win_aarch64_peb.inc).
// Contract as on the other kits: result in x0, >= 0 success, -errno failure. File descriptors 0..2 map to the standard handles; every other
// descriptor is the HANDLE value itself. Paths are narrow (ANSI code page) strings. Calls the Windows kit cannot offer return -ENOSYS.
// Design limits: mmap is anonymous only and ignores the address hint; munmap frees whole allocations; threads run on a system-chosen stack
// (the caller's stack argument only supplies 24 bytes for the start block); no signals (sigaction is -ENOSYS).
// =============================================================================
.include "common/win_aarch64_macros.inc"
.include "common/win_aarch64_api_list.inc"
DEFHASH WH_ProcessPrng, ProcessPrng

SECT_RODATA
vt_win_prottab:                         // seed PROT_* (0..7) -> PAGE_* protection constant
    .byte 0x01, 0x02, 0x04, 0x04, 0x10, 0x20, 0x40, 0x40
vt_win_bcrypt_name:
    .asciz "bcryptprimitives.dll"
SECT_DATA
.balign 8
vt_win_prng:    .quad 0

.macro NOSYS name
FUNC vt_sys_\name
    mov x0, #-ENOSYS
    ret
ENDF vt_sys_\name
.endm
NOSYS fstat
NOSYS stat
NOSYS readlink
NOSYS getdents
NOSYS dup2
NOSYS execve
NOSYS wait4
NOSYS ioctl
NOSYS fcntl
NOSYS ftruncate
NOSYS kill
NOSYS getppid
NOSYS brk
NOSYS sigaltstack
NOSYS sigaction
NOSYS socket
NOSYS connect
NOSYS bind
NOSYS listen
NOSYS accept
NOSYS sendto
NOSYS recvfrom
NOSYS shutdown
NOSYS setsockopt
NOSYS getsockopt
FUNC vt_sys_madvise
    mov x0, xzr
    ret
ENDF vt_sys_madvise
FUNC vt_sys_sigprocmask
    mov x0, xzr
    ret
ENDF vt_sys_sigprocmask

// vt_win_handle(fd) -> HANDLE : 0..2 are the standard handles, anything else is returned unchanged.
LFUNC vt_win_handle
    cmp x0, #2
    b.hi 1f
    ENTER
    add x0, x0, #9
    mvn x0, x0                          // -10 - fd
    WCALL W_GetStdHandle
    LEAVE
1:  ret

// vt_win_prot(prot) -> PAGE_* constant
LFUNC vt_win_prot
    and x0, x0, #7
    ADRS x1, vt_win_prottab
    ldrb w0, [x1, x0]
    ret

// ---------------------------------------------------------------- files
WFUNC vt_sys_write, 16
    stp x1, x2, [sp]
    bl vt_win_handle
    ldp x1, x2, [sp]
    add x3, sp, #8
    str xzr, [x3]
    mov x4, xzr
    WCALL W_WriteFile
    cbz w0, 1f
    ldr w0, [sp, #8]
    WRET
1:  mov x0, #-EIO
    WRET
ENDW

WFUNC vt_sys_read, 16
    stp x1, x2, [sp]
    bl vt_win_handle
    ldp x1, x2, [sp]
    add x3, sp, #8
    str xzr, [x3]
    mov x4, xzr
    WCALL W_ReadFile
    cbz w0, 1f
    ldr w0, [sp, #8]
    WRET
1:  mov x0, #-EIO
    WRET
ENDW

WFUNC vt_sys_open, 0                     // (path, flags, mode) -> CreateFileA
    and w3, w1, #3
    mov w4, #0x80000000                 // GENERIC_READ
    cmp w3, #1
    b.ne 1f
    mov w4, #0x40000000                 // GENERIC_WRITE
    b 3f
1:  cmp w3, #2
    b.ne 3f
    mov w4, #0xc0000000
3:  tst w1, #O_CREAT
    b.eq 5f
    tst w1, #O_EXCL
    b.eq 4f
    mov w5, #1                          // CREATE_NEW
    b 7f
4:  tst w1, #O_TRUNC
    b.eq 41f
    mov w5, #2                          // CREATE_ALWAYS
    b 7f
41: mov w5, #4                          // OPEN_ALWAYS
    b 7f
5:  tst w1, #O_TRUNC
    b.eq 6f
    mov w5, #5                          // TRUNCATE_EXISTING
    b 7f
6:  mov w5, #3                          // OPEN_EXISTING
7:  mov w1, w4
    mov w2, #7                          // FILE_SHARE_READ | WRITE | DELETE
    mov x3, xzr
    mov w4, w5
    mov w5, #0x80                       // FILE_ATTRIBUTE_NORMAL
    mov x6, xzr
    WCALL W_CreateFileA
    cmn x0, #1
    b.eq 8f
    WRET
8:  mov x0, #-ENOENT
    WRET
ENDW

WFUNC vt_sys_close, 0
    cmp x0, #2
    b.hi 1f
    mov x0, xzr
    WRET
1:  WCALL W_CloseHandle
    cbz w0, 2f
    mov x0, xzr
    WRET
2:  mov x0, #-EBADF
    WRET
ENDW

WFUNC vt_sys_lseek, 16                   // (fd, off, whence) -> SetFilePointerEx
    stp x1, x2, [sp]
    bl vt_win_handle
    ldp x1, x3, [sp]
    add x2, sp, #8
    WCALL W_SetFilePointerEx
    cbz w0, 1f
    ldr x0, [sp, #8]
    WRET
1:  mov x0, #-EINVAL
    WRET
ENDW

WFUNC vt_sys_fsync, 0
    bl vt_win_handle
    WCALL W_FlushFileBuffers
    cbz w0, 1f
    mov x0, xzr
    WRET
1:  mov x0, #-EIO
    WRET
ENDW

WFUNC vt_sys_pipe, 32                    // (int fds[2]) -> CreatePipe
    str x0, [sp, #16]
    add x0, sp, #0
    add x1, sp, #8
    mov x2, xzr
    mov x3, xzr
    WCALL W_CreatePipe
    cbz w0, 1f
    ldr x2, [sp, #16]
    ldr w3, [sp]
    ldr w4, [sp, #8]
    stp w3, w4, [x2]
    mov x0, xzr
    WRET
1:  mov x0, #-EIO
    WRET
ENDW

// ---------------------------------------------------------------- path calls (narrow strings)
.macro PATHCALL name, api, nargs
WFUNC vt_sys_\name, 0
.if \nargs == 2
    mov x1, xzr
.endif
    WCALL W_\api
    cbz w0, 1f
    mov x0, xzr
    WRET
1:  mov x0, #-ENOENT
    WRET
ENDW
.endm
PATHCALL unlink, DeleteFileA, 1
PATHCALL rmdir, RemoveDirectoryA, 1
PATHCALL chdir, SetCurrentDirectoryA, 1
PATHCALL mkdir, CreateDirectoryA, 2

WFUNC vt_sys_rename, 0
    mov w2, #1                          // MOVEFILE_REPLACE_EXISTING
    WCALL W_MoveFileExA
    cbz w0, 1f
    mov x0, xzr
    WRET
1:  mov x0, #-ENOENT
    WRET
ENDW

WFUNC vt_sys_getcwd, 0
    mov x2, x0
    mov x0, x1
    mov x1, x2
    WCALL W_GetCurrentDirectoryA
    cbnz w0, 1f
    mov x0, #-EINVAL
1:  WRET
ENDW

// ---------------------------------------------------------------- memory
WFUNC vt_sys_mmap, 0                     // (addr, len, prot, flags, fd, off): anonymous memory only
    str x1, [sp, #-16]!
    mov x0, x2
    bl vt_win_prot
    mov x3, x0
    ldr x1, [sp], #16
    mov x0, xzr
    MOVC x2, 0x3000                     // MEM_COMMIT | MEM_RESERVE
    WCALL W_VirtualAlloc
    cbnz x0, 1f
    mov x0, #-ENOMEM
1:  WRET
ENDW

WFUNC vt_sys_munmap, 0
    mov x1, xzr
    mov w2, #0x8000                     // MEM_RELEASE
    WCALL W_VirtualFree
    cbz w0, 1f
    mov x0, xzr
    WRET
1:  mov x0, #-EINVAL
    WRET
ENDW

WFUNC vt_sys_mprotect, 16
    stp x0, x1, [sp]
    mov x0, x2
    bl vt_win_prot
    mov x2, x0
    ldp x0, x1, [sp]
    add x3, sp, #8
    WCALL W_VirtualProtect
    cbz w0, 1f
    mov x0, xzr
    WRET
1:  mov x0, #-EINVAL
    WRET
ENDW

// ---------------------------------------------------------------- process, time, random
WFUNC vt_sys_exit, 0
    WCALL W_ExitProcess
    brk #0xf000
ENDW
WFUNC vt_sys_getpid, 0
    WCALL W_GetCurrentProcessId
    WRET
ENDW
WFUNC vt_sys_gettid, 0
    WCALL W_GetCurrentThreadId
    WRET
ENDW

WFUNC vt_sys_clock_gettime, 32           // (clock_id, timespec*)
    str x1, [sp, #16]
    cbnz x0, 2f
    add x0, sp, #0                      // CLOCK_REALTIME: FILETIME (100 ns since 1601) -> Unix time
    WCALL W_GetSystemTimePreciseAsFileTime
    ldr x2, [sp]
    mov x3, #0x8000
    movk x3, #0xd53e, lsl #16
    movk x3, #0xb1de, lsl #32
    movk x3, #0x019d, lsl #48           // 116444736000000000
    sub x2, x2, x3
    MOVC x4, 10000000
    udiv x5, x2, x4
    msub x6, x5, x4, x2
    mov x7, #100
    mul x6, x6, x7
    b 3f
2:  add x0, sp, #0                      // monotonic: QueryPerformanceCounter / Frequency
    WCALL W_QueryPerformanceCounter
    add x0, sp, #8
    WCALL W_QueryPerformanceFrequency
    ldp x2, x3, [sp]
    udiv x5, x2, x3
    msub x6, x5, x3, x2
    MOVC x7, 1000000000
    mul x6, x6, x7
    udiv x6, x6, x3
3:  ldr x1, [sp, #16]
    stp x5, x6, [x1]
    mov x0, xzr
    WRET
ENDW

WFUNC vt_sys_nanosleep, 0                // (timespec*, remaining*) -> Sleep(ms, rounded up)
    ldp x1, x2, [x0]
    mov x3, #1000
    mul x1, x1, x3
    MOVC x3, 1000000
    add x2, x2, x3
    sub x2, x2, #1
    udiv x2, x2, x3
    add x0, x1, x2
    WCALL W_Sleep
    mov x0, xzr
    WRET
ENDW

WFUNC vt_sys_getrandom, 16               // (buf, len) -> ProcessPrng from bcryptprimitives.dll, loaded on first use
    stp x0, x1, [sp]
    ADRS x9, vt_win_prng
    ldr x10, [x9]
    cbnz x10, 1f
    ADRS x0, vt_win_bcrypt_name
    WCALL W_LoadLibraryA
    cbz x0, 2f
    MOVC w1, WH_ProcessPrng
    bl vt_win_find_export
    cbz x0, 2f
    ADRS x9, vt_win_prng
    str x0, [x9]
    mov x10, x0
1:  ldp x0, x1, [sp]
    blr x10
    ldr x0, [sp, #8]
    WRET
2:  mov x0, #-ENOSYS
    WRET
ENDW

// ---------------------------------------------------------------- futex over WaitOnAddress / WakeByAddress
WFUNC vt_sys_futex_wait, 32              // (uint32* addr, uint32 expected, timespec* timeout_or_0)
    ldr w3, [x0]
    cmp w3, w1
    b.eq 1f
    mov x0, #-EAGAIN
    WRET
1:  str w1, [sp, #16]
    mov w3, #-1                         // INFINITE
    cbz x2, 3f
    ldp x4, x5, [x2]
    mov x6, #1000
    mul x4, x4, x6
    MOVC x6, 1000000
    add x5, x5, x6
    sub x5, x5, #1
    udiv x5, x5, x6
    add x4, x4, x5
    mov x5, #0xfffffffe
    cmp x4, x5
    csel x4, x5, x4, hi
    mov w3, w4
3:  add x1, sp, #16
    mov x2, #4
    WCALL W_WaitOnAddress
    cbz w0, 4f
    mov x0, xzr
    WRET
4:  WCALL W_GetLastError
    cmp w0, #1460                       // ERROR_TIMEOUT
    b.ne 5f
    mov x0, #-ETIMEDOUT
    WRET
5:  mov x0, #-EINTR
    WRET
ENDW

WFUNC vt_sys_futex_wake, 0               // (uint32* addr, int count)
    cmp w1, #1
    b.ne 1f
    WCALL W_WakeByAddressSingle
    mov x0, xzr
    WRET
1:  WCALL W_WakeByAddressAll
    mov x0, xzr
    WRET
ENDW

// ---------------------------------------------------------------- threads and the thread pointer
// vt_sys_thread_create(fn, arg, stack_base, stack_size, tls) -> tid (> 0) or -errno. The start block {fn, arg, tls} lives at the top of the caller's stack area.
LFUNC vt_thread_boot
    ENTER
    stp x19, x20, [sp, #-16]!
    ldp x19, x20, [x0]
    ldr x0, [x0, #16]
    cbz x0, 1f
    bl vt_sys_set_tls
1:  mov x0, x20
    blr x19
    ldp x19, x20, [sp], #16
    LEAVE
    ret

WFUNC vt_sys_thread_create, 16
    add x5, x2, x3
    and x5, x5, #-16
    sub x5, x5, #32
    stp x0, x1, [x5]
    str x4, [x5, #16]
    mov x0, xzr
    mov x1, xzr
    ADRS x2, vt_thread_boot
    mov x3, x5
    mov w4, wzr
    add x5, sp, #0
    WCALL W_CreateThread
    cbz x0, 1f
    ldr w0, [sp]
    WRET
1:  mov x0, #-EAGAIN
    WRET
ENDW

// vt_sys_set_tls(base): the seed thread pointer lives in TEB.TlsSlots[VS_TLS] (TEB + 0x1480), index from TlsAlloc at start-up.
FUNC vt_sys_set_tls
    ADRS x1, vt_state
    ldr x1, [x1, #VS_TLS]
    add x2, x18, x1, lsl #3
    str x0, [x2, #0x1480]
    mov x0, xzr
    ret
ENDF vt_sys_set_tls
