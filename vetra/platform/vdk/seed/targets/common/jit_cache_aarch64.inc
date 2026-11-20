// jit_cache_aarch64.inc : code-cache bump allocator, instruction-cache maintenance and call-site patching shared by every aarch64 kit.
.set VJ_BASE, 0
.set VJ_SIZE, 8
.set VJ_USED, 16

// vt_jit_cache_init(cache*, base, size)
FUNC vt_jit_cache_init
    stp x1, x2, [x0]
    stp xzr, xzr, [x0, #16]
    ret
ENDF vt_jit_cache_init

// vt_jit_cache_alloc(cache*, n, align) -> pointer or 0 (bump allocation, align is a power of two)
FUNC vt_jit_cache_alloc
    ldr x3, [x0, #VJ_USED]
    sub x4, x2, #1
    add x3, x3, x4
    bic x3, x3, x4
    add x5, x3, x1
    ldr x6, [x0, #VJ_SIZE]
    cmp x5, x6
    b.hi 1f
    str x5, [x0, #VJ_USED]
    ldr x6, [x0, #VJ_BASE]
    add x0, x3, x6
    ret
1:  mov x0, xzr
    ret
ENDF vt_jit_cache_alloc

// vt_jit_patch_b26(site, target) -> 0 / -ERANGE : retarget the b / bl at site (same opcode, new 26-bit word displacement, +-128 MiB).
FUNC vt_jit_patch_b26
    ldr w2, [x0]
    and w2, w2, #0xfc000000
    sub x3, x1, x0
    asr x3, x3, #2
    sbfx x4, x3, #0, #26
    cmp x4, x3
    b.ne 1f
    and w4, w4, #0x3ffffff
    orr w2, w2, w4
    str w2, [x0]
    mov x1, #4
    b vt_jit_icache_flush
1:  mov x0, #-34
    ret
ENDF vt_jit_patch_b26

// vt_jit_patch_literal(site, value) : store a 64-bit literal (8-byte aligned, e.g. the target of an "ldr x16, lit; br x16" veneer) atomically, then flush.
FUNC vt_jit_patch_literal
    stlr x1, [x0]
    mov x1, #8
    b vt_jit_icache_flush
ENDF vt_jit_patch_literal

// vt_jit_emit_far_jump(dst, target) -> 16 : write "ldr x16, #8; br x16; .quad target" (a jump to any address) at dst (16-byte slot), then flush.
FUNC vt_jit_emit_far_jump
    MOVC x2, 0x58000050
    MOVC x3, 0xd61f0200
    stp w2, w3, [x0]
    str x1, [x0, #8]
    ENTER
    mov x1, #16
    bl vt_jit_icache_flush
    LEAVE
    mov x0, #16
    ret
ENDF vt_jit_emit_far_jump
