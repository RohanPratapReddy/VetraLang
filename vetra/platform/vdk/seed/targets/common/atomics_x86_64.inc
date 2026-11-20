# =============================================================================
# atomics_x86_64.inc : lock-prefixed primitives, fences and 128-bit compare-exchange (SysV register args, all x86_64 targets).
# Memory order: x86 TSO. Loads are plain mov (acquire), stores that must be sequentially consistent use xchg, RMW use the lock prefix
# (full barrier). vt_fence_* map the Vetra memory orders: relaxed = none, acquire/release = compiler barrier only, seq_cst = mfence.
# vt_atomic_<op><bits>(addr, value...) ; cas returns the old value, cas_ok returns 1/0, results are zero-extended into rax.
# =============================================================================
.macro ATOMIC_SIZE bits, A, S, D, C, PTR
FUNC vt_atomic_load\bits
.if \bits <= 16
    movzx eax, \PTR [rdi]
.else
    mov \A, \PTR [rdi]
.endif
    ret
FUNC vt_atomic_store\bits
    xchg \PTR [rdi], \S
    ret
FUNC vt_atomic_store_relaxed\bits
    mov \PTR [rdi], \S
    ret
FUNC vt_atomic_xchg\bits
    xchg \PTR [rdi], \S
.if \bits <= 16
    movzx eax, \S
.else
    mov \A, \S
.endif
    ret
FUNC vt_atomic_cas\bits
    mov \A, \S
    lock cmpxchg \PTR [rdi], \D
.if \bits <= 16
    movzx eax, \A
.endif
    ret
FUNC vt_atomic_cas_ok\bits
    mov \A, \S
    lock cmpxchg \PTR [rdi], \D
    sete al
    movzx eax, al
    ret
FUNC vt_atomic_fetch_add\bits
    lock xadd \PTR [rdi], \S
.if \bits <= 16
    movzx eax, \S
.else
    mov \A, \S
.endif
    ret
FUNC vt_atomic_fetch_sub\bits
    neg \S
    lock xadd \PTR [rdi], \S
.if \bits <= 16
    movzx eax, \S
.else
    mov \A, \S
.endif
    ret
FUNC vt_atomic_fetch_and\bits
    mov \A, \PTR [rdi]
1:  mov \C, \A
    and \C, \S
    lock cmpxchg \PTR [rdi], \C
    jne 1b
.if \bits <= 16
    movzx eax, \A
.endif
    ret
FUNC vt_atomic_fetch_or\bits
    mov \A, \PTR [rdi]
1:  mov \C, \A
    or \C, \S
    lock cmpxchg \PTR [rdi], \C
    jne 1b
.if \bits <= 16
    movzx eax, \A
.endif
    ret
FUNC vt_atomic_fetch_xor\bits
    mov \A, \PTR [rdi]
1:  mov \C, \A
    xor \C, \S
    lock cmpxchg \PTR [rdi], \C
    jne 1b
.if \bits <= 16
    movzx eax, \A
.endif
    ret
.endm

ATOMIC_SIZE 8, al, sil, dl, cl, "byte ptr"
ATOMIC_SIZE 16, ax, si, dx, cx, "word ptr"
ATOMIC_SIZE 32, eax, esi, edx, ecx, "dword ptr"
ATOMIC_SIZE 64, rax, rsi, rdx, rcx, "qword ptr"

# Fences. relaxed: nothing; acquire/release: compiler barrier (x86 TSO); seq_cst: mfence; lfence/sfence for non-temporal and MMIO code.
FUNC vt_fence_relaxed
    ret
FUNC vt_fence_acquire
    ret
FUNC vt_fence_release
    ret
FUNC vt_fence_seq_cst
    mfence
    ret
FUNC vt_fence_load
    lfence
    ret
FUNC vt_fence_store
    sfence
    ret
FUNC vt_cpu_pause
    pause
    ret

# vt_atomic_bts64(addr, bit) -> previous bit ; vt_atomic_btr64 clears it.
FUNC vt_atomic_bts64
    lock bts qword ptr [rdi], rsi
    setc al
    movzx eax, al
    ret
FUNC vt_atomic_btr64
    lock btr qword ptr [rdi], rsi
    setc al
    movzx eax, al
    ret

# vt_atomic_cas128(addr, exp_lo, exp_hi, des_lo, des_hi, old_out*) -> 1 / 0 ; needs cmpxchg16b (see vt_has_cx16). addr must be 16-byte aligned.
FUNC vt_atomic_cas128
    push rbx
    mov rax, rsi
    mov rbx, rcx
    mov rcx, r8
    lock cmpxchg16b [rdi]
    sete r10b
    test r9, r9
    jz 1f
    mov [r9], rax
    mov [r9 + 8], rdx
1:  movzx eax, r10b
    pop rbx
    ret

# vt_atomic_load128(addr, out*) : atomic 16-byte read through cmpxchg16b with expected = desired = 0.
FUNC vt_atomic_load128
    push rbx
    mov r8, rsi
    xor eax, eax
    xor edx, edx
    xor ebx, ebx
    xor ecx, ecx
    lock cmpxchg16b [rdi]
    mov [r8], rax
    mov [r8 + 8], rdx
    pop rbx
    ret

# vt_atomic_store128(addr, lo, hi)
FUNC vt_atomic_store128
    push rbx
    mov r8, rdi
    mov rbx, rsi
    mov rcx, rdx
    mov rax, [r8]
    mov rdx, [r8 + 8]
1:  lock cmpxchg16b [r8]
    jne 1b
    pop rbx
    ret

# vt_has_cx16() -> 1 when cpuid reports CMPXCHG16B (leaf 1, ecx bit 13).
FUNC vt_has_cx16
    push rbx
    mov eax, 1
    cpuid
    shr ecx, 13
    and ecx, 1
    mov eax, ecx
    pop rbx
    ret

# Spin lock on a 32-bit word (0 = free): vt_spin_lock(addr), vt_spin_trylock(addr) -> 1/0, vt_spin_unlock(addr).
FUNC vt_spin_lock
1:  mov eax, 1
    xchg dword ptr [rdi], eax
    test eax, eax
    jz 3f
2:  pause
    cmp dword ptr [rdi], 0
    jne 2b
    jmp 1b
3:  ret
FUNC vt_spin_trylock
    mov eax, 1
    xchg dword ptr [rdi], eax
    xor eax, 1
    ret
FUNC vt_spin_unlock
    mov dword ptr [rdi], 0
    ret

# vt_atomic_cas_ptr(addr, expected, desired) -> old (pointer-width alias for the 64-bit form).
FUNC vt_atomic_cas_ptr
    mov rax, rsi
    lock cmpxchg qword ptr [rdi], rdx
    ret
