# =============================================================================
# jit_unix_x86_64.inc : code-cache helpers. W^X policy per OS:
#   Linux/Android/FreeBSD : mmap RW, flip with mprotect(RW) while writing and mprotect(RX) before running.
#   NetBSD (PaX MPROTECT) : the mapping is created with PROT_MPROTECT(PROT_EXEC) (= PROT_EXEC << 3) so the later RX flip is allowed.
#   OpenBSD               : strict W^X, RW <-> RX flips only (never both); mount must not need wxallowed.
#   macOS                 : MAP_JIT mapping created RWX (hardened runtime needs the com.apple.security.cs.allow-jit entitlement);
#                           on x86_64 no write-protect toggle exists (pthread_jit_write_protect_np is arm64 only), so begin/end are no-ops.
# x86 keeps instruction and data caches coherent; vt_jit_icache_flush only serialises the pipeline (cross-modifying code rule).
# vt_jit_cache = { base, size, used, reserved } (32 bytes).
# =============================================================================
# vt_jit_alloc(size) -> address or -errno (size rounded up to the page size)
FUNC vt_jit_alloc
    lea rsi, [rdi + 4095]
    and rsi, -4096
    xor edi, edi
.ifdef OS_MACOS
    mov edx, PROT_RWX
    mov ecx, MAP_PRIVATE | MAP_ANON | MAP_JIT
.else
 .ifdef OS_NETBSD
    mov edx, PROT_RW | (PROT_EXEC << 3)
 .else
    mov edx, PROT_RW
 .endif
    mov ecx, MAP_PRIVATE | MAP_ANON
.endif
    mov r8, -1
    xor r9d, r9d
    jmp vt_sys_mmap
ENDF vt_jit_alloc

# vt_jit_free(addr, size)
FUNC vt_jit_free
    jmp vt_sys_munmap

# vt_jit_write_begin(addr, size) -> 0 / -errno : make the range writable (and not executable).
FUNC vt_jit_write_begin
.ifdef OS_MACOS
    xor eax, eax
    ret
.else
    mov edx, PROT_RW
    jmp vt_sys_mprotect
.endif
ENDF vt_jit_write_begin

# vt_jit_write_end(addr, size) -> 0 / -errno : make the range executable (and not writable), then serialise.
FUNC vt_jit_write_end
.ifdef OS_MACOS
    xor eax, eax
    jmp vt_jit_icache_flush
.else
    push rdi
    push rsi
    mov edx, PROT_READ | PROT_EXEC
    call vt_sys_mprotect
    pop rsi
    pop rdi
    test rax, rax
    jnz 1f
    jmp vt_jit_icache_flush
1:  ret
.endif
ENDF vt_jit_write_end

.include "common/jit_cache_x86_64.inc"
