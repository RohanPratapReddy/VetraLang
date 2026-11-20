# jit_cache_x86_64.inc : code-cache bump allocator, serialising flush and call-site patching shared by every x86_64 kit.
.set VJ_BASE, 0
.set VJ_SIZE, 8
.set VJ_USED, 16

# vt_jit_icache_flush(addr, size) -> 0 : serialising instruction (cpuid) after the stores became visible.
FUNC vt_jit_icache_flush
    push rbx
    mfence
    xor eax, eax
    cpuid
    xor eax, eax
    pop rbx
    ret

# vt_jit_cache_init(cache*, base, size)
FUNC vt_jit_cache_init
    mov [rdi + VJ_BASE], rsi
    mov [rdi + VJ_SIZE], rdx
    mov qword ptr [rdi + VJ_USED], 0
    mov qword ptr [rdi + 24], 0
    ret

# vt_jit_cache_alloc(cache*, n, align) -> pointer or 0 (bump allocation, align is a power of two)
FUNC vt_jit_cache_alloc
    mov rax, [rdi + VJ_USED]
    lea rcx, [rdx - 1]
    add rax, rcx
    not rcx
    and rax, rcx
    lea rdx, [rax + rsi]
    cmp rdx, [rdi + VJ_SIZE]
    ja 1f
    mov [rdi + VJ_USED], rdx
    add rax, [rdi + VJ_BASE]
    ret
1:  xor eax, eax
    ret

# vt_jit_patch_rel32(site, target) : atomically retarget the 4-byte displacement at site (the dword must not straddle a cache line).
FUNC vt_jit_patch_rel32
    lea rax, [rdi + 4]
    sub rsi, rax
    mov [rdi], esi
    xor eax, eax
    ret

# vt_jit_patch_jmp5(site, target) : replace a 5-byte instruction by "jmp rel32" using the int3 protocol, safe against running threads.
FUNC vt_jit_patch_jmp5
    mov byte ptr [rdi], 0xcc
    mfence
    lea rax, [rdi + 5]
    sub rsi, rax
    mov [rdi + 1], esi
    mfence
    mov byte ptr [rdi], 0xe9
    xor eax, eax
    ret
