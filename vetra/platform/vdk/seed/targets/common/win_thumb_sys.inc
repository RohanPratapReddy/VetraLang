// =============================================================================
// win_thumb_sys.inc : the seed OS layer for Windows on ARM (Thumb-2) over kernel32 / kernelbase / ntdll exports resolved by hash (win_thumb_peb.inc).
// Contract as on the other kits: result in r0, >= 0 success, -errno failure. File descriptors 0..2 map to the standard handles; every other descriptor
// is the HANDLE value itself. Paths are narrow strings. Calls the kit cannot offer return -ENOSYS. 64-bit time uses a shift-subtract divide (no hardware
// divide is assumed). Same design limits as the ARM64 Windows kit: anonymous mmap only, whole-allocation munmap, system-chosen thread stacks, no signals.
// =============================================================================
.include "common/win_thumb_macros.inc"
.include "common/win_thumb_api_list.inc"
DEFHASH WH_ProcessPrng, ProcessPrng

SECT_RODATA
vt_win_prottab:                         // seed PROT_* (0..7) -> PAGE_* protection constant
    .byte 0x01, 0x02, 0x04, 0x04, 0x10, 0x20, 0x40, 0x40
vt_win_bcrypt_name:
    .asciz "bcryptprimitives.dll"
SECT_DATA
.balign 4
vt_win_prng:    .long 0

.macro NOSYS name
FUNC vt_sys_\name
    mvn r0, #(ENOSYS - 1)
    bx lr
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
    mov r0, #0
    bx lr
ENDF vt_sys_madvise
FUNC vt_sys_sigprocmask
    mov r0, #0
    bx lr
ENDF vt_sys_sigprocmask

// vt_win_handle(fd) -> HANDLE : 0..2 are the standard handles, anything else is returned unchanged.
LFUNC vt_win_handle
    cmp r0, #2
    bhi 1f
    push {r11, lr}
    add r0, r0, #9
    mvn r0, r0                          // -10 - fd
    WCALL W_GetStdHandle
    pop {r11, pc}
1:  bx lr

// vt_win_prot(prot) -> PAGE_* constant
LFUNC vt_win_prot
    and r0, r0, #7
    ADRS r1, vt_win_prottab
    ldrb r0, [r1, r0]
    bx lr

// vt_win_udiv64_32(n_lo r0, n_hi r1, d r2) -> quotient r0:r1, remainder r2 (d < 2^31; shift-subtract)
LFUNC vt_win_udiv64_32
    push {r4, r5}
    mov r3, #0
    mov r4, #64
    mov r5, r2
1:  adds r0, r0, r0
    adcs r1, r1, r1
    adc r3, r3, r3
    cmp r3, r5
    blo 2f
    sub r3, r3, r5
    orr r0, r0, #1
2:  subs r4, r4, #1
    bne 1b
    mov r2, r3
    pop {r4, r5}
    bx lr

// vt_win_ms(timespec*) -> milliseconds, rounded up (seconds low word * 1000 + (nsec + 999999) / 1000000)
LFUNC vt_win_ms
    push {r4, lr}
    ldr r4, [r0]
    mov r1, #1000
    mul r4, r4, r1
    ldr r0, [r0, #8]
    MOVC r1, 999999
    add r0, r0, r1
    mov r1, #0
    MOVC r2, 1000000
    bl vt_win_udiv64_32
    add r0, r0, r4
    pop {r4, pc}

// ---------------------------------------------------------------- files
WFUNC vt_sys_write, 24
    str r1, [sp, #8]
    str r2, [sp, #12]
    bl vt_win_handle
    ldr r1, [sp, #8]
    ldr r2, [sp, #12]
    add r3, sp, #16
    mov r4, #0
    str r4, [r3]
    str r4, [sp]                        // lpOverlapped
    WCALL W_WriteFile
    cmp r0, #0
    beq 1f
    ldr r0, [sp, #16]
    WRET
1:  mvn r0, #(EIO - 1)
    WRET
ENDW

WFUNC vt_sys_read, 24
    str r1, [sp, #8]
    str r2, [sp, #12]
    bl vt_win_handle
    ldr r1, [sp, #8]
    ldr r2, [sp, #12]
    add r3, sp, #16
    mov r4, #0
    str r4, [r3]
    str r4, [sp]
    WCALL W_ReadFile
    cmp r0, #0
    beq 1f
    ldr r0, [sp, #16]
    WRET
1:  mvn r0, #(EIO - 1)
    WRET
ENDW

WFUNC vt_sys_open, 16                    // (path, flags, mode) -> CreateFileA
    and r3, r1, #3
    mov r4, #0x80000000                 // GENERIC_READ
    cmp r3, #1
    bne 1f
    mov r4, #0x40000000                 // GENERIC_WRITE
    b 3f
1:  cmp r3, #2
    bne 3f
    mov r4, #0xc0000000
3:  tst r1, #O_CREAT
    beq 5f
    tst r1, #O_EXCL
    beq 4f
    mov r5, #1                          // CREATE_NEW
    b 7f
4:  tst r1, #O_TRUNC
    beq 41f
    mov r5, #2                          // CREATE_ALWAYS
    b 7f
41: mov r5, #4                          // OPEN_ALWAYS
    b 7f
5:  tst r1, #O_TRUNC
    beq 6f
    mov r5, #5                          // TRUNCATE_EXISTING
    b 7f
6:  mov r5, #3                          // OPEN_EXISTING
7:  mov r1, r4
    mov r2, #7                          // FILE_SHARE_READ | WRITE | DELETE
    mov r3, #0
    str r5, [sp]                        // dwCreationDisposition
    mov r4, #0x80
    str r4, [sp, #4]                    // FILE_ATTRIBUTE_NORMAL
    mov r4, #0
    str r4, [sp, #8]                    // hTemplateFile
    WCALL W_CreateFileA
    cmn r0, #1
    beq 8f
    WRET
8:  mvn r0, #(ENOENT - 1)
    WRET
ENDW

WFUNC vt_sys_close, 0
    cmp r0, #2
    bhi 1f
    mov r0, #0
    WRET
1:  WCALL W_CloseHandle
    cmp r0, #0
    beq 2f
    mov r0, #0
    WRET
2:  mvn r0, #(EBADF - 1)
    WRET
ENDW

WFUNC vt_sys_lseek, 16                   // (fd, off, whence) -> SetFilePointerEx(handle, 64-bit distance in r2:r3, &new, method)
    mov r4, r1
    mov r5, r2
    bl vt_win_handle
    mov r2, r4
    asr r3, r4, #31
    add r12, sp, #8
    str r12, [sp]
    str r5, [sp, #4]
    WCALL W_SetFilePointerEx
    cmp r0, #0
    beq 1f
    ldr r0, [sp, #8]
    WRET
1:  mvn r0, #(EINVAL - 1)
    WRET
ENDW

WFUNC vt_sys_fsync, 0
    bl vt_win_handle
    WCALL W_FlushFileBuffers
    cmp r0, #0
    beq 1f
    mov r0, #0
    WRET
1:  mvn r0, #(EIO - 1)
    WRET
ENDW

WFUNC vt_sys_pipe, 16                    // (int fds[2]) -> CreatePipe
    mov r4, r0
    add r0, sp, #0
    add r1, sp, #4
    mov r2, #0
    mov r3, #0
    WCALL W_CreatePipe
    cmp r0, #0
    beq 1f
    ldr r2, [sp]
    ldr r3, [sp, #4]
    str r2, [r4]
    str r3, [r4, #4]
    mov r0, #0
    WRET
1:  mvn r0, #(EIO - 1)
    WRET
ENDW

// ---------------------------------------------------------------- path calls (narrow strings)
.macro PATHCALL name, api, nargs
WFUNC vt_sys_\name, 0
.if \nargs == 2
    mov r1, #0
.endif
    WCALL W_\api
    cmp r0, #0
    beq 1f
    mov r0, #0
    WRET
1:  mvn r0, #(ENOENT - 1)
    WRET
ENDW
.endm
PATHCALL unlink, DeleteFileA, 1
PATHCALL rmdir, RemoveDirectoryA, 1
PATHCALL chdir, SetCurrentDirectoryA, 1
PATHCALL mkdir, CreateDirectoryA, 2

WFUNC vt_sys_rename, 0
    mov r2, #1                          // MOVEFILE_REPLACE_EXISTING
    WCALL W_MoveFileExA
    cmp r0, #0
    beq 1f
    mov r0, #0
    WRET
1:  mvn r0, #(ENOENT - 1)
    WRET
ENDW

WFUNC vt_sys_getcwd, 0
    mov r2, r0
    mov r0, r1
    mov r1, r2
    WCALL W_GetCurrentDirectoryA
    cmp r0, #0
    bne 1f
    mvn r0, #(EINVAL - 1)
1:  WRET
ENDW

// ---------------------------------------------------------------- memory
WFUNC vt_sys_mmap, 0                     // (addr, len, prot, flags, fd, off): anonymous memory only
    mov r4, r1
    mov r0, r2
    bl vt_win_prot
    mov r3, r0
    mov r1, r4
    mov r0, #0
    MOVC r2, 0x3000                     // MEM_COMMIT | MEM_RESERVE
    WCALL W_VirtualAlloc
    cmp r0, #0
    bne 1f
    mvn r0, #(ENOMEM - 1)
1:  WRET
ENDW

WFUNC vt_sys_munmap, 0
    mov r1, #0
    MOVC r2, 0x8000                     // MEM_RELEASE
    WCALL W_VirtualFree
    cmp r0, #0
    beq 1f
    mov r0, #0
    WRET
1:  mvn r0, #(EINVAL - 1)
    WRET
ENDW

WFUNC vt_sys_mprotect, 8
    mov r4, r0
    mov r5, r1
    mov r0, r2
    bl vt_win_prot
    mov r2, r0
    mov r0, r4
    mov r1, r5
    add r3, sp, #0
    WCALL W_VirtualProtect
    cmp r0, #0
    beq 1f
    mov r0, #0
    WRET
1:  mvn r0, #(EINVAL - 1)
    WRET
ENDW

// ---------------------------------------------------------------- process, time, random
WFUNC vt_sys_exit, 0
    WCALL W_ExitProcess
    udf #0
ENDW
WFUNC vt_sys_getpid, 0
    WCALL W_GetCurrentProcessId
    WRET
ENDW
WFUNC vt_sys_gettid, 0
    WCALL W_GetCurrentThreadId
    WRET
ENDW

WFUNC vt_sys_clock_gettime, 24           // (clock_id, timespec*) ; 64-bit seconds at +0, nanoseconds at +8
    mov r4, r1
    cmp r0, #0
    bne 2f
    add r0, sp, #0                      // CLOCK_REALTIME: FILETIME (100 ns since 1601) -> Unix time
    WCALL W_GetSystemTimePreciseAsFileTime
    ldr r0, [sp]
    ldr r1, [sp, #4]
    MOVC r2, 0xd53e8000
    MOVC r3, 0x019db1de                 // 116444736000000000
    subs r0, r0, r2
    sbc r1, r1, r3
    MOVC r2, 10000000
    bl vt_win_udiv64_32
    mov r3, #100
    mul r2, r2, r3                      // nanoseconds
    str r0, [r4]
    str r1, [r4, #4]
    str r2, [r4, #8]
    mov r3, #0
    str r3, [r4, #12]
    mov r0, #0
    WRET
2:  add r0, sp, #0                      // monotonic: QueryPerformanceCounter / Frequency
    WCALL W_QueryPerformanceCounter
    add r0, sp, #8
    WCALL W_QueryPerformanceFrequency
    ldr r5, [sp, #8]                    // frequency (low word)
    ldr r0, [sp]
    ldr r1, [sp, #4]
    mov r2, r5
    bl vt_win_udiv64_32                 // seconds in r0:r1, remainder in r2
    str r0, [r4]
    str r1, [r4, #4]
    MOVC r3, 1000000000
    umull r0, r1, r2, r3
    mov r2, r5
    bl vt_win_udiv64_32
    str r0, [r4, #8]
    mov r3, #0
    str r3, [r4, #12]
    mov r0, #0
    WRET
ENDW

WFUNC vt_sys_nanosleep, 0                // (timespec*, remaining*) -> Sleep(ms, rounded up)
    bl vt_win_ms
    WCALL W_Sleep
    mov r0, #0
    WRET
ENDW

WFUNC vt_sys_getrandom, 8                // (buf, len) -> ProcessPrng from bcryptprimitives.dll, loaded on first use
    str r0, [sp]
    str r1, [sp, #4]
    mov r4, r1
    ADRS r2, vt_win_prng
    ldr r5, [r2]
    cmp r5, #0
    bne 1f
    ADRS r0, vt_win_bcrypt_name
    WCALL W_LoadLibraryA
    cmp r0, #0
    beq 2f
    MOVC r1, WH_ProcessPrng
    bl vt_win_find_export
    cmp r0, #0
    beq 2f
    ADRS r2, vt_win_prng
    str r0, [r2]
    mov r5, r0
1:  ldr r0, [sp]
    ldr r1, [sp, #4]
    blx r5
    mov r0, r4
    WRET
2:  mvn r0, #(ENOSYS - 1)
    WRET
ENDW

// ---------------------------------------------------------------- futex over WaitOnAddress / WakeByAddress
WFUNC vt_sys_futex_wait, 16              // (uint32* addr, uint32 expected, timespec* timeout_or_0)
    ldr r3, [r0]
    cmp r3, r1
    beq 1f
    mvn r0, #(EAGAIN - 1)
    WRET
1:  str r1, [sp, #8]
    mvn r3, #0                          // INFINITE
    cmp r2, #0
    beq 3f
    mov r4, r0
    mov r0, r2
    bl vt_win_ms
    mov r3, r0
    mvn r1, #1
    cmp r3, r1
    bls 2f
    mov r3, r1                          // cap at 0xfffffffe
2:  mov r0, r4
3:  add r1, sp, #8
    mov r2, #4
    WCALL W_WaitOnAddress
    cmp r0, #0
    beq 4f
    mov r0, #0
    WRET
4:  WCALL W_GetLastError
    movw r1, #1460                      // ERROR_TIMEOUT
    cmp r0, r1
    bne 5f
    mvn r0, #(ETIMEDOUT - 1)
    WRET
5:  mvn r0, #(EINTR - 1)
    WRET
ENDW

WFUNC vt_sys_futex_wake, 0               // (uint32* addr, int count)
    cmp r1, #1
    bne 1f
    WCALL W_WakeByAddressSingle
    mov r0, #0
    WRET
1:  WCALL W_WakeByAddressAll
    mov r0, #0
    WRET
ENDW

// ---------------------------------------------------------------- threads and the thread pointer
// vt_sys_thread_create(fn, arg, stack_base, stack_size, tls (stack argument)) -> tid (> 0) or -errno. The start block {fn, arg, tls} lives at
// the top of the caller's stack area.
LFUNC vt_thread_boot
    push {r4, r5, r11, lr}
    ldr r4, [r0]
    ldr r5, [r0, #4]
    ldr r0, [r0, #8]
    cmp r0, #0
    beq 1f
    bl vt_sys_set_tls
1:  mov r0, r5
    blx r4
    pop {r4, r5, r11, pc}

WFUNC vt_sys_thread_create, 16
    ldr r4, [r11, #16]                  // tls
    add r12, r2, r3
    bic r12, r12, #7
    sub r12, r12, #16
    str r0, [r12]
    str r1, [r12, #4]
    str r4, [r12, #8]
    mov r3, r12
    mov r0, #0
    mov r1, #0
    ADRS r2, vt_thread_boot
    mov r4, #0
    str r4, [sp]                        // dwCreationFlags
    add r4, sp, #8
    str r4, [sp, #4]                    // &thread id
    WCALL W_CreateThread
    cmp r0, #0
    beq 1f
    ldr r0, [sp, #8]
    WRET
1:  mvn r0, #(EAGAIN - 1)
    WRET
ENDW

// vt_sys_set_tls(base): the seed thread pointer lives in TEB.TlsSlots[VS_TLS] (TEB + 0xe10), index from TlsAlloc at start-up.
FUNC vt_sys_set_tls
    ADRS r1, vt_state
    ldr r1, [r1, #VS_TLS]
    mrc p15, 0, r2, c13, c0, 2
    add r2, r2, r1, lsl #2
    movw r3, #0x0e10
    str r0, [r2, r3]
    mov r0, #0
    bx lr
ENDF vt_sys_set_tls
