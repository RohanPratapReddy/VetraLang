// =============================================================================
// jit_unix_arm32.inc : code-cache helpers (Linux, Android, FreeBSD). W^X policy: mmap RW, flip with mprotect(RW) while writing and
// mprotect(RX) before running (never both). The instruction cache is not coherent on ARMv7: vt_jit_icache_flush asks the kernel
// (Linux: the ARM private cacheflush call 0xf0002; FreeBSD: sysarch(ARM_SYNC_ICACHE); Windows: FlushInstructionCache). vt_jit_cache = { base, size, used, reserved } (16 bytes).
// =============================================================================
// vt_jit_alloc(size) -> address or -errno (size rounded up to 4 KiB)
FUNC vt_jit_alloc
    push {r4, r5, r6, lr}
    movw r2, #0xfff
    add r1, r0, r2
    bic r1, r1, r2
    mov r0, #0
    mov r2, #PROT_RW
    mov r3, #(MAP_PRIVATE | MAP_ANON)
    sub sp, sp, #8
    mvn r4, #0
    mov r5, #0
    str r4, [sp]
    str r5, [sp, #4]
    bl vt_sys_mmap
    add sp, sp, #8
    pop {r4, r5, r6, pc}
ENDF vt_jit_alloc

FUNC vt_jit_free
    b vt_sys_munmap
ENDF vt_jit_free

// vt_jit_write_begin(addr, size) -> 0 / -errno : make the range writable (and not executable).
FUNC vt_jit_write_begin
    mov r2, #PROT_RW
    b vt_sys_mprotect
ENDF vt_jit_write_begin

// vt_jit_write_end(addr, size) -> 0 / -errno : make the range executable (and not writable), then synchronise the instruction cache.
FUNC vt_jit_write_end
    push {r4, r5, lr}
    mov r4, r0
    mov r5, r1
    mov r2, #(PROT_READ | PROT_EXEC)
    bl vt_sys_mprotect
    cmp r0, #0
    bne 1f
    mov r0, r4
    mov r1, r5
    pop {r4, r5, lr}
    b vt_jit_icache_flush
1:  pop {r4, r5, pc}
ENDF vt_jit_write_end

// vt_jit_icache_flush(addr, size) -> 0
FUNC vt_jit_icache_flush
.ifdef OS_WINDOWS
    push {r11, lr}
    mov r2, r1
    mov r1, r0
    mvn r0, #0                         // current process pseudo handle
    WCALL W_FlushInstructionCache
    mov r0, #0
    pop {r11, pc}
.else
.ifdef OS_LINUXLIKE
    add r1, r0, r1
    mov r2, #0
    mov ip, r7
    movw r7, #0x0002
    movt r7, #0x000f                   // __ARM_NR_cacheflush = 0xf0002
    svc #0
    mov r7, ip
.else
    sub sp, sp, #8                     // struct arm_sync_icache_args { addr, len }, ARM_SYNC_ICACHE = 0
    str r0, [sp]
    str r1, [sp, #4]
    mov r0, #0
    mov r1, sp
    mov ip, r7
    movw r7, #165                      // sysarch
    svc #0
    mov r7, ip
    add sp, sp, #8
.endif
    mov r0, #0
    bx lr
.endif
ENDF vt_jit_icache_flush

.include "common/jit_cache_arm32.inc"
