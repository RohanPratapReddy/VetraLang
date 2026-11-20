// =============================================================================
// jit_unix_aarch64.inc : code-cache helpers. W^X policy per OS:
//   Linux/Android/FreeBSD : mmap RW, flip with mprotect(RW) while writing and mprotect(RX) before running.
//   NetBSD (PaX MPROTECT) : the mapping is created with PROT_MPROTECT(PROT_EXEC) (= PROT_EXEC << 3) so the later RX flip is allowed.
//   OpenBSD               : strict W^X, RW <-> RX flips only (never both).
//   Windows               : VirtualAlloc RW, VirtualProtect flips, FlushInstructionCache (through the mmap / mprotect wrappers of the kit).
//   macOS / iOS           : MAP_JIT mapping created RWX (needs the allow-jit entitlement). The per-thread write-protect toggle
//                           (pthread_jit_write_protect_np) lives in libSystem, so begin / end only flush the instruction cache here.
// The instruction cache is not coherent on aarch64: vt_jit_icache_flush cleans the data cache and invalidates the instruction cache by line.
// vt_jit_cache = { base, size, used, reserved } (32 bytes).
// =============================================================================
// vt_jit_alloc(size) -> address or -errno (size rounded up to 16 KiB, the largest page size in use)
FUNC vt_jit_alloc
    mov x9, #0x3fff
    add x1, x0, x9
    and x1, x1, #-0x4000
    mov x0, xzr
.ifdef OS_MACOS
    mov x2, #PROT_RWX
    MOVC x3, (MAP_PRIVATE | MAP_ANON | MAP_JIT)
.else
 .ifdef OS_NETBSD
    mov x2, #(PROT_RW | (PROT_EXEC << 3))
 .else
    mov x2, #PROT_RW
 .endif
    mov x3, #(MAP_PRIVATE | MAP_ANON)
.endif
    mov x4, #-1
    mov x5, xzr
    b vt_sys_mmap
ENDF vt_jit_alloc

FUNC vt_jit_free
    b vt_sys_munmap
ENDF vt_jit_free

// vt_jit_write_begin(addr, size) -> 0 / -errno : make the range writable (and not executable).
FUNC vt_jit_write_begin
.ifdef OS_MACOS
    mov x0, xzr
    ret
.else
    mov x2, #PROT_RW
    b vt_sys_mprotect
.endif
ENDF vt_jit_write_begin

// vt_jit_write_end(addr, size) -> 0 / -errno : make the range executable (and not writable), then synchronise the instruction cache.
FUNC vt_jit_write_end
.ifdef OS_MACOS
    b vt_jit_icache_flush
.else
    ENTER
    stp x0, x1, [sp, #-16]!
    mov x2, #(PROT_READ | PROT_EXEC)
    bl vt_sys_mprotect
    ldp x2, x3, [sp], #16
    cbnz x0, 1f
    mov x0, x2
    mov x1, x3
    LEAVE
    b vt_jit_icache_flush
1:  LEAVE
    ret
.endif
ENDF vt_jit_write_end

// vt_jit_icache_flush(addr, size) -> 0 : dc cvau over the range, dsb, ic ivau over the range, dsb, isb.
FUNC vt_jit_icache_flush
.ifdef OS_WINDOWS
    ENTER
    mov x2, x1
    mov x1, x0
    mov x0, #-1                        // current process pseudo handle
    WCALL W_FlushInstructionCache
    mov x0, xzr
    LEAVE
    ret
.else
.ifdef OS_MACOS
    mov x2, #64                        // Apple cores: lines of 64 bytes or more; stepping by 64 covers both
    mov x3, #64
.else
    mrs x2, ctr_el0
    ubfx x3, x2, #16, #4
    mov x4, #4
    lsl x3, x4, x3                     // data cache line
    and x2, x2, #15
    lsl x2, x4, x2                     // instruction cache line
.endif
    add x5, x0, x1
    sub x6, x3, #1
    bic x7, x0, x6
1:  dc cvau, x7
    add x7, x7, x3
    cmp x7, x5
    b.lo 1b
    dsb ish
    sub x6, x2, #1
    bic x7, x0, x6
2:  ic ivau, x7
    add x7, x7, x2
    cmp x7, x5
    b.lo 2b
    dsb ish
    isb
    mov x0, xzr
    ret
.endif
ENDF vt_jit_icache_flush

.include "common/jit_cache_aarch64.inc"
