# =============================================================================
# atomics_x86_32.inc : lock-prefixed primitives for i386 (cdecl: args on the stack, result in eax / edx:eax). x86 TSO as in the 64-bit file.
# 64-bit operations use cmpxchg8b (needs Pentium+). vt_atomic_<op><bits>(addr, value...) ; cas returns the old value, cas_ok 1/0.
# =============================================================================
.macro ATOMIC_SIZE bits, A, B, D, PTR
FUNC vt_atomic_load\bits
    mov ecx, [esp + 4]
.if \bits <= 16
    movzx eax, \PTR [ecx]
.else
    mov \A, \PTR [ecx]
.endif
    ret
FUNC vt_atomic_store\bits
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    xchg \PTR [ecx], \D
    ret
FUNC vt_atomic_xchg\bits
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    xchg \PTR [ecx], \D
.if \bits <= 16
    movzx eax, \D
.else
    mov \A, \D
.endif
    ret
FUNC vt_atomic_cas\bits
    mov ecx, [esp + 4]
    mov eax, [esp + 8]
    mov edx, [esp + 12]
    lock cmpxchg \PTR [ecx], \D
.if \bits <= 16
    movzx eax, \A
.endif
    ret
FUNC vt_atomic_cas_ok\bits
    mov ecx, [esp + 4]
    mov eax, [esp + 8]
    mov edx, [esp + 12]
    lock cmpxchg \PTR [ecx], \D
    sete al
    movzx eax, al
    ret
FUNC vt_atomic_fetch_add\bits
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    lock xadd \PTR [ecx], \D
.if \bits <= 16
    movzx eax, \D
.else
    mov \A, \D
.endif
    ret
FUNC vt_atomic_fetch_sub\bits
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    neg edx
    lock xadd \PTR [ecx], \D
.if \bits <= 16
    movzx eax, \D
.else
    mov \A, \D
.endif
    ret
.endm
ATOMIC_SIZE 8, al, bl, dl, "byte ptr"
ATOMIC_SIZE 16, ax, bx, dx, "word ptr"
ATOMIC_SIZE 32, eax, ebx, edx, "dword ptr"

# fetch_and / fetch_or / fetch_xor for 8, 16, 32 bits through a cmpxchg loop.
.macro ATOMIC_LOOP bits, op, A, V, C, PTR
FUNC vt_atomic_fetch_\op\bits
    push ebx
    mov ecx, [esp + 8]
    mov edx, [esp + 12]
    mov \A, \PTR [ecx]
1:  mov \C, \A
    \op \C, \V
    lock cmpxchg \PTR [ecx], \C
    jne 1b
.if \bits <= 16
    movzx eax, \A
.endif
    pop ebx
    ret
.endm
ATOMIC_LOOP 8, and, al, dl, bl, "byte ptr"
ATOMIC_LOOP 8, or, al, dl, bl, "byte ptr"
ATOMIC_LOOP 8, xor, al, dl, bl, "byte ptr"
ATOMIC_LOOP 16, and, ax, dx, bx, "word ptr"
ATOMIC_LOOP 16, or, ax, dx, bx, "word ptr"
ATOMIC_LOOP 16, xor, ax, dx, bx, "word ptr"
ATOMIC_LOOP 32, and, eax, edx, ebx, "dword ptr"
ATOMIC_LOOP 32, or, eax, edx, ebx, "dword ptr"
ATOMIC_LOOP 32, xor, eax, edx, ebx, "dword ptr"

# 64-bit (cmpxchg8b): operands passed as two dwords (lo, hi). Results in edx:eax.
FUNC vt_atomic_load64
    push ebx
    push edi
    mov edi, [esp + 12]
    xor eax, eax
    xor edx, edx
    xor ebx, ebx
    xor ecx, ecx
    lock cmpxchg8b [edi]
    pop edi
    pop ebx
    ret
FUNC vt_atomic_store64
    push ebx
    push edi
    mov edi, [esp + 12]
    mov ebx, [esp + 16]
    mov ecx, [esp + 20]
    mov eax, [edi]
    mov edx, [edi + 4]
1:  lock cmpxchg8b [edi]
    jne 1b
    pop edi
    pop ebx
    ret
FUNC vt_atomic_xchg64
    push ebx
    push edi
    mov edi, [esp + 12]
    mov ebx, [esp + 16]
    mov ecx, [esp + 20]
    mov eax, [edi]
    mov edx, [edi + 4]
1:  lock cmpxchg8b [edi]
    jne 1b
    pop edi
    pop ebx
    ret
# vt_atomic_cas64(addr, exp_lo, exp_hi, des_lo, des_hi) -> old (edx:eax)
FUNC vt_atomic_cas64
    push ebx
    push edi
    mov edi, [esp + 12]
    mov eax, [esp + 16]
    mov edx, [esp + 20]
    mov ebx, [esp + 24]
    mov ecx, [esp + 28]
    lock cmpxchg8b [edi]
    pop edi
    pop ebx
    ret
FUNC vt_atomic_cas_ok64
    push ebx
    push edi
    mov edi, [esp + 12]
    mov eax, [esp + 16]
    mov edx, [esp + 20]
    mov ebx, [esp + 24]
    mov ecx, [esp + 28]
    lock cmpxchg8b [edi]
    sete al
    movzx eax, al
    pop edi
    pop ebx
    ret
# vt_atomic_fetch_add64(addr, lo, hi) -> old (edx:eax)
FUNC vt_atomic_fetch_add64
    push ebx
    push edi
    push esi
    mov edi, [esp + 16]
    mov eax, [edi]
    mov edx, [edi + 4]
1:  mov ebx, eax
    mov ecx, edx
    add ebx, [esp + 20]
    adc ecx, [esp + 24]
    lock cmpxchg8b [edi]
    jne 1b
    pop esi
    pop edi
    pop ebx
    ret

FUNC vt_fence_relaxed
    ret
FUNC vt_fence_acquire
    ret
FUNC vt_fence_release
    ret
FUNC vt_fence_seq_cst
    lock or dword ptr [esp], 0      # full barrier without SSE2 (mfence needs it)
    ret
FUNC vt_fence_load
    lock or dword ptr [esp], 0
    ret
FUNC vt_fence_store
    ret
FUNC vt_cpu_pause
    pause
    ret
FUNC vt_atomic_bts32
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    lock bts dword ptr [ecx], edx
    setc al
    movzx eax, al
    ret
FUNC vt_atomic_btr32
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    lock btr dword ptr [ecx], edx
    setc al
    movzx eax, al
    ret
FUNC vt_has_cx8
    push ebx
    mov eax, 1
    cpuid
    shr edx, 8
    and edx, 1
    mov eax, edx
    pop ebx
    ret
FUNC vt_spin_lock
    mov ecx, [esp + 4]
1:  mov eax, 1
    xchg dword ptr [ecx], eax
    test eax, eax
    jz 3f
2:  pause
    cmp dword ptr [ecx], 0
    jne 2b
    jmp 1b
3:  ret
FUNC vt_spin_trylock
    mov ecx, [esp + 4]
    mov eax, 1
    xchg dword ptr [ecx], eax
    xor eax, 1
    ret
FUNC vt_spin_unlock
    mov ecx, [esp + 4]
    mov dword ptr [ecx], 0
    ret
FUNC vt_atomic_cas_ptr
    mov ecx, [esp + 4]
    mov eax, [esp + 8]
    mov edx, [esp + 12]
    lock cmpxchg dword ptr [ecx], edx
    ret
