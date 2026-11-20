// =============================================================================
// atomics_arm32.inc (dual: ARM and Thumb-2) : exclusive-monitor primitives and fences (AAPCS32 register args, ARMv7-A).
// ldrex / strex loops bracketed by dmb ish (full barrier), so every operation is sequentially consistent; the fences map to dmb.
// vt_atomic_<op><bits>(addr, value...) ; cas returns the old value, cas_ok returns 1/0, results are zero-extended into r0. 64-bit values travel in
// even/odd register pairs (value r2:r3, results r0:r1) and use ldrexd / strexd.
// =============================================================================
.macro RMW bits, sfx, name, op
FUNC vt_atomic_\name\bits
    dmb ish
1:  ldrex\sfx r3, [r0]
    \op r12, r3, r1
    strex\sfx r2, r12, [r0]
    cmp r2, #0
    bne 1b
    dmb ish
    mov r0, r3
    bx lr
ENDF vt_atomic_\name\bits
.endm

.macro ATOMIC_SIZE bits, sfx, ZX
FUNC vt_atomic_load\bits
    ldr\sfx r0, [r0]
    dmb ish
    bx lr
ENDF vt_atomic_load\bits
FUNC vt_atomic_store\bits
    dmb ish
    str\sfx r1, [r0]
    dmb ish
    bx lr
ENDF vt_atomic_store\bits
FUNC vt_atomic_store_relaxed\bits
    str\sfx r1, [r0]
    bx lr
ENDF vt_atomic_store_relaxed\bits
FUNC vt_atomic_xchg\bits
    dmb ish
1:  ldrex\sfx r3, [r0]
    strex\sfx r2, r1, [r0]
    cmp r2, #0
    bne 1b
    dmb ish
    mov r0, r3
    bx lr
ENDF vt_atomic_xchg\bits
FUNC vt_atomic_cas\bits
    \ZX r1, r1
    dmb ish
1:  ldrex\sfx r3, [r0]
    cmp r3, r1
    bne 2f
    strex\sfx r12, r2, [r0]
    cmp r12, #0
    bne 1b
    dmb ish
    mov r0, r3
    bx lr
2:  clrex
    dmb ish
    mov r0, r3
    bx lr
ENDF vt_atomic_cas\bits
FUNC vt_atomic_cas_ok\bits
    \ZX r1, r1
    dmb ish
1:  ldrex\sfx r3, [r0]
    cmp r3, r1
    bne 2f
    strex\sfx r12, r2, [r0]
    cmp r12, #0
    bne 1b
    dmb ish
    mov r0, #1
    bx lr
2:  clrex
    dmb ish
    mov r0, #0
    bx lr
ENDF vt_atomic_cas_ok\bits
RMW \bits, \sfx, fetch_add, add
RMW \bits, \sfx, fetch_sub, sub
RMW \bits, \sfx, fetch_and, and
RMW \bits, \sfx, fetch_or, orr
RMW \bits, \sfx, fetch_xor, eor
.endm

ATOMIC_SIZE 8, b, uxtb
ATOMIC_SIZE 16, h, uxth
ATOMIC_SIZE 32, , mov

// 64-bit forms
FUNC vt_atomic_load64
    ldrexd r2, r3, [r0]
    clrex
    dmb ish
    mov r0, r2
    mov r1, r3
    bx lr
ENDF vt_atomic_load64
FUNC vt_atomic_store64
    push {r4, r5}
    dmb ish
1:  ldrexd r4, r5, [r0]
    strexd r12, r2, r3, [r0]
    cmp r12, #0
    bne 1b
    dmb ish
    pop {r4, r5}
    bx lr
ENDF vt_atomic_store64
FUNC vt_atomic_store_relaxed64
    push {r4, r5}
1:  ldrexd r4, r5, [r0]
    strexd r12, r2, r3, [r0]
    cmp r12, #0
    bne 1b
    pop {r4, r5}
    bx lr
ENDF vt_atomic_store_relaxed64
FUNC vt_atomic_xchg64
    push {r4, r5}
    dmb ish
1:  ldrexd r4, r5, [r0]
    strexd r12, r2, r3, [r0]
    cmp r12, #0
    bne 1b
    dmb ish
    mov r0, r4
    mov r1, r5
    pop {r4, r5}
    bx lr
ENDF vt_atomic_xchg64
// vt_atomic_cas64(addr, expected (r2:r3), desired (stack)) -> old (r0:r1) ; cas_ok64 -> 1 / 0
.macro CAS64 name, ok
FUNC \name
    push {r4-r7}
    ldrd r6, r7, [sp, #16]
    dmb ish
1:  ldrexd r4, r5, [r0]
    cmp r4, r2
    bne 2f
    cmp r5, r3
    bne 2f
    strexd r12, r6, r7, [r0]
    cmp r12, #0
    bne 1b
    dmb ish
.if \ok
    mov r0, #1
    mov r1, #0
.else
    mov r0, r4
    mov r1, r5
.endif
    pop {r4-r7}
    bx lr
2:  clrex
    dmb ish
.if \ok
    mov r0, #0
    mov r1, #0
.else
    mov r0, r4
    mov r1, r5
.endif
    pop {r4-r7}
    bx lr
ENDF \name
.endm
CAS64 vt_atomic_cas64, 0
CAS64 vt_atomic_cas_ok64, 1
.macro RMW64 name, lo, hi
FUNC vt_atomic_fetch_\name\()64
    push {r4-r7}
    dmb ish
1:  ldrexd r4, r5, [r0]
    \lo r6, r4, r2
    \hi r7, r5, r3
    strexd r12, r6, r7, [r0]
    cmp r12, #0
    bne 1b
    dmb ish
    mov r0, r4
    mov r1, r5
    pop {r4-r7}
    bx lr
ENDF vt_atomic_fetch_\name\()64
.endm
RMW64 add, adds, adc
RMW64 sub, subs, sbc
RMW64 and, and, and
RMW64 or, orr, orr
RMW64 xor, eor, eor

FUNC vt_fence_relaxed
    bx lr
FUNC vt_fence_acquire
    dmb ish
    bx lr
FUNC vt_fence_release
    dmb ish
    bx lr
FUNC vt_fence_seq_cst
    dmb ish
    bx lr
FUNC vt_fence_load
    dmb ish
    bx lr
FUNC vt_fence_store
    dmb ishst
    bx lr
FUNC vt_cpu_pause
    yield
    bx lr

// vt_atomic_bts32(addr, bit) -> previous bit ; vt_atomic_btr32 clears it (bit index modulo 32).
.macro BITOP name, op
FUNC \name
    push {r4}
    and r1, r1, #31
    mov r2, #1
    lsl r2, r2, r1
    dmb ish
1:  ldrex r3, [r0]
    \op r12, r3, r2
    strex r4, r12, [r0]
    cmp r4, #0
    bne 1b
    dmb ish
    lsr r0, r3, r1
    and r0, r0, #1
    pop {r4}
    bx lr
ENDF \name
.endm
BITOP vt_atomic_bts32, orr
BITOP vt_atomic_btr32, bic

// Spin lock on a 32-bit word (0 = free): vt_spin_lock(addr), vt_spin_trylock(addr) -> 1/0, vt_spin_unlock(addr).
FUNC vt_spin_lock
    mov r2, #1
1:  ldrex r1, [r0]
    cmp r1, #0
    bne 2f
    strex r3, r2, [r0]
    cmp r3, #0
    bne 1b
    dmb ish
    bx lr
2:  clrex
    yield
    b 1b
ENDF vt_spin_lock
FUNC vt_spin_trylock
    mov r2, #1
1:  ldrex r1, [r0]
    cmp r1, #0
    bne 2f
    strex r3, r2, [r0]
    cmp r3, #0
    bne 1b
    dmb ish
    mov r0, #1
    bx lr
2:  clrex
    mov r0, #0
    bx lr
ENDF vt_spin_trylock
FUNC vt_spin_unlock
    dmb ish
    mov r1, #0
    str r1, [r0]
    dmb ish
    bx lr
ENDF vt_spin_unlock

// vt_atomic_cas_ptr(addr, expected, desired) -> old (pointer-width alias for the 32-bit form).
FUNC vt_atomic_cas_ptr
    b vt_atomic_cas32
ENDF vt_atomic_cas_ptr
