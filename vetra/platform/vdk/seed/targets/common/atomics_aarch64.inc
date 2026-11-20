// =============================================================================
// atomics_aarch64.inc : exclusive-monitor primitives, fences and 128-bit compare-exchange (AAPCS64 register args, all aarch64 targets).
// Baseline ARMv8.0 (ldaxr/stlxr loops), no LSE needed. Memory order: loads are ldar (acquire), seq_cst stores are stlr + dmb ish, RMW loops are
// acquire-release. Fences: relaxed = none, acquire = dmb ishld, release / seq_cst = dmb ish, load = dmb ishld, store = dmb ishst.
// vt_atomic_<op><bits>(addr, value...) ; cas returns the old value, cas_ok returns 1/0, results are zero-extended into x0.
// =============================================================================
// RMW name, op : 1: old = ldaxr; new = old op value; stlxr; retry; return old
.macro RMW bits, sfx, R, name, op
FUNC vt_atomic_\name\bits
1:  ldaxr\sfx \R\()3, [x0]
    \op \R\()4, \R\()3, \R\()1
    stlxr\sfx w5, \R\()4, [x0]
    cbnz w5, 1b
    mov \R\()0, \R\()3
    ret
ENDF vt_atomic_\name\bits
.endm

.macro ATOMIC_SIZE bits, sfx, R, EXT
FUNC vt_atomic_load\bits
    ldar\sfx \R\()0, [x0]
    ret
ENDF vt_atomic_load\bits
FUNC vt_atomic_store\bits
    stlr\sfx \R\()1, [x0]
    dmb ish
    ret
ENDF vt_atomic_store\bits
FUNC vt_atomic_store_relaxed\bits
    str\sfx \R\()1, [x0]
    ret
ENDF vt_atomic_store_relaxed\bits
FUNC vt_atomic_xchg\bits
1:  ldaxr\sfx \R\()2, [x0]
    stlxr\sfx w3, \R\()1, [x0]
    cbnz w3, 1b
    mov \R\()0, \R\()2
    ret
ENDF vt_atomic_xchg\bits
FUNC vt_atomic_cas\bits
1:  ldaxr\sfx \R\()3, [x0]
    cmp \R\()3, \R\()1 \EXT
    b.ne 2f
    stlxr\sfx w4, \R\()2, [x0]
    cbnz w4, 1b
    mov \R\()0, \R\()3
    ret
2:  clrex
    mov \R\()0, \R\()3
    ret
ENDF vt_atomic_cas\bits
FUNC vt_atomic_cas_ok\bits
1:  ldaxr\sfx \R\()3, [x0]
    cmp \R\()3, \R\()1 \EXT
    b.ne 2f
    stlxr\sfx w4, \R\()2, [x0]
    cbnz w4, 1b
    mov w0, #1
    ret
2:  clrex
    mov w0, #0
    ret
ENDF vt_atomic_cas_ok\bits
RMW \bits, \sfx, \R, fetch_add, add
RMW \bits, \sfx, \R, fetch_sub, sub
RMW \bits, \sfx, \R, fetch_and, and
RMW \bits, \sfx, \R, fetch_or, orr
RMW \bits, \sfx, \R, fetch_xor, eor
.endm

ATOMIC_SIZE 8, b, w, ", uxtb"
ATOMIC_SIZE 16, h, w, ", uxth"
ATOMIC_SIZE 32, , w, ""
ATOMIC_SIZE 64, , x, ""

FUNC vt_fence_relaxed
    ret
FUNC vt_fence_acquire
    dmb ishld
    ret
FUNC vt_fence_release
    dmb ish
    ret
FUNC vt_fence_seq_cst
    dmb ish
    ret
FUNC vt_fence_load
    dmb ishld
    ret
FUNC vt_fence_store
    dmb ishst
    ret
FUNC vt_cpu_pause
    yield
    ret

// vt_atomic_bts64(addr, bit) -> previous bit ; vt_atomic_btr64 clears it (bit index modulo 64).
FUNC vt_atomic_bts64
    mov x2, #1
    lsl x2, x2, x1
1:  ldaxr x3, [x0]
    orr x4, x3, x2
    stlxr w5, x4, [x0]
    cbnz w5, 1b
    lsr x0, x3, x1
    and x0, x0, #1
    ret
FUNC vt_atomic_btr64
    mov x2, #1
    lsl x2, x2, x1
1:  ldaxr x3, [x0]
    bic x4, x3, x2
    stlxr w5, x4, [x0]
    cbnz w5, 1b
    lsr x0, x3, x1
    and x0, x0, #1
    ret

// vt_atomic_cas128(addr, exp_lo, exp_hi, des_lo, des_hi, old_out*) -> 1 / 0 ; addr must be 16-byte aligned (ldaxp / stlxp pair).
FUNC vt_atomic_cas128
1:  ldaxp x6, x7, [x0]
    cmp x6, x1
    ccmp x7, x2, #0, eq
    b.ne 2f
    stlxp w8, x3, x4, [x0]
    cbnz w8, 1b
    mov x0, #1
    b 3f
2:  clrex
    mov x0, #0
3:  cbz x5, 4f
    stp x6, x7, [x5]
4:  ret
ENDF vt_atomic_cas128

// vt_atomic_load128(addr, out*) : atomic 16-byte read (exclusive pair load, store back what was read).
FUNC vt_atomic_load128
1:  ldaxp x2, x3, [x0]
    stlxp w4, x2, x3, [x0]
    cbnz w4, 1b
    stp x2, x3, [x1]
    ret
ENDF vt_atomic_load128

// vt_atomic_store128(addr, lo, hi)
FUNC vt_atomic_store128
1:  ldaxp x3, x4, [x0]
    stlxp w5, x1, x2, [x0]
    cbnz w5, 1b
    ret
ENDF vt_atomic_store128

// vt_has_cx16() -> 1 : the exclusive pair covers 128-bit compare-exchange on every ARMv8 core (name kept for parity with the x86 kits).
FUNC vt_has_cx16
    mov w0, #1
    ret
ENDF vt_has_cx16

// Spin lock on a 32-bit word (0 = free): vt_spin_lock(addr), vt_spin_trylock(addr) -> 1/0, vt_spin_unlock(addr).
FUNC vt_spin_lock
    mov w2, #1
1:  ldaxr w1, [x0]
    cbnz w1, 2f
    stxr w3, w2, [x0]
    cbnz w3, 1b
    ret
2:  clrex
    yield
    b 1b
ENDF vt_spin_lock
FUNC vt_spin_trylock
    mov w2, #1
1:  ldaxr w1, [x0]
    cbnz w1, 2f
    stxr w3, w2, [x0]
    cbnz w3, 1b
    mov w0, #1
    ret
2:  clrex
    mov w0, #0
    ret
ENDF vt_spin_trylock
FUNC vt_spin_unlock
    stlr wzr, [x0]
    ret
ENDF vt_spin_unlock

// vt_atomic_cas_ptr(addr, expected, desired) -> old (pointer-width alias for the 64-bit form).
FUNC vt_atomic_cas_ptr
    b vt_atomic_cas64
ENDF vt_atomic_cas_ptr
