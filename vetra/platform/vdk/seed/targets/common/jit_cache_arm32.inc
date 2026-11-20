// jit_cache_arm32.inc (dual) : code-cache bump allocator and call-site patching shared by every arm32 / thumb kit.
.set VJ_BASE, 0
.set VJ_SIZE, 4
.set VJ_USED, 8

// vt_jit_cache_init(cache*, base, size)
FUNC vt_jit_cache_init
    str r1, [r0, #VJ_BASE]
    str r2, [r0, #VJ_SIZE]
    mov r3, #0
    str r3, [r0, #VJ_USED]
    str r3, [r0, #12]
    bx lr
ENDF vt_jit_cache_init

// vt_jit_cache_alloc(cache*, n, align) -> pointer or 0 (bump allocation, align is a power of two)
FUNC vt_jit_cache_alloc
    ldr r3, [r0, #VJ_USED]
    sub r12, r2, #1
    add r3, r3, r12
    bic r3, r3, r12
    add r2, r3, r1
    ldr r1, [r0, #VJ_SIZE]
    cmp r2, r1
    bhi 1f
    str r2, [r0, #VJ_USED]
    ldr r1, [r0, #VJ_BASE]
    add r0, r3, r1
    bx lr
1:  mov r0, #0
    bx lr
ENDF vt_jit_cache_alloc

// vt_jit_patch_literal(site, value) : store a 32-bit literal (4-byte aligned, e.g. the target of a far-jump veneer) atomically, then flush.
FUNC vt_jit_patch_literal
    dmb ish
    str r1, [r0]
    dmb ish
    mov r1, #4
    b vt_jit_icache_flush
ENDF vt_jit_patch_literal

.ifndef MODE_THUMB
// vt_jit_patch_b24(site, target) -> 0 / -ERANGE : retarget the ARM-state b / bl at site (same condition and link bit, +-32 MiB; pc reads site + 8).
FUNC vt_jit_patch_b24
    ldr r2, [r0]
    bic r2, r2, #0x00ffffff
    sub r3, r1, r0
    sub r3, r3, #8
    asr r3, r3, #2
    asr r12, r3, #23
    adds r12, r12, #1                  // 0 or -1 only when the displacement fits 24 signed bits
    cmpne r12, #1
    bhi 1f
    bic r3, r3, #0xff000000
    orr r2, r2, r3
    str r2, [r0]
    mov r1, #4
    b vt_jit_icache_flush
1:  mvn r0, #33
    bx lr
ENDF vt_jit_patch_b24
.endif

// vt_jit_emit_far_jump(dst, target) -> 8 : write a jump to any address into an 8-byte slot (ARM: ldr pc, [pc, #-4]; .word target.
// Thumb: ldr.w pc, [pc]; .word target with bit 0 set for Thumb code), then flush.
FUNC vt_jit_emit_far_jump
.ifdef MODE_THUMB
    MOVC r2, 0xf000f8df
.else
    MOVC r2, 0xe51ff004
.endif
    str r2, [r0]
    str r1, [r0, #4]
    push {r4, lr}
    mov r1, #8
    bl vt_jit_icache_flush
    pop {r4, lr}
    mov r0, #8
    bx lr
ENDF vt_jit_emit_far_jump
