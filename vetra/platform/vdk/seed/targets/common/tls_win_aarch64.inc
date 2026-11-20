// =============================================================================
// tls_win_aarch64.inc : thread pointer access through the TEB slot array (TEB = x18, TlsSlots at +0x1480, index in vt_state VS_TLS).
// Same block as the other kits: slot 0 = self pointer, [self][user slots...].
// =============================================================================
FUNC vt_tls_init                       // (block, size): zero the block, store the self pointer, install the thread pointer
    mov x2, x0
    mov x3, x1
1:  cbz x3, 2f
    strb wzr, [x2], #1
    sub x3, x3, #1
    b 1b
2:  str x0, [x0]
    b vt_sys_set_tls
ENDF vt_tls_init

FUNC vt_tls_alloc_main                 // () -> block (a 4096-byte private mapping already installed) or 0
    ENTER
    str x19, [sp, #-16]!
    mov x0, xzr
    mov x1, #4096
    mov x2, #PROT_RW
    mov x3, #(MAP_PRIVATE | MAP_ANON)
    mov x4, #-1
    mov x5, xzr
    bl vt_sys_mmap
    cmn x0, #4095
    b.hs 1f
    mov x19, x0
    mov x1, #4096
    bl vt_tls_init
    cbnz x0, 1f
    mov x0, x19
    b 2f
1:  mov x0, xzr
2:  ldr x19, [sp], #16
    LEAVE
    ret
ENDF vt_tls_alloc_main

// TLSBASE reg : reg = thread pointer (clobbers x16)
.macro TLSBASE reg
    ADRS x16, vt_state
    ldr x16, [x16, #VS_TLS]
    add x16, x18, x16, lsl #3
    ldr \reg, [x16, #0x1480]
.endm
FUNC vt_tls_base
    TLSBASE x0
    ldr x0, [x0]
    ret
ENDF vt_tls_base
FUNC vt_tls_get
    TLSBASE x1
    ldr x0, [x1, x0]
    ret
ENDF vt_tls_get
FUNC vt_tls_set
    TLSBASE x2
    str x1, [x2, x0]
    ret
ENDF vt_tls_set
FUNC vt_tls_addr
    TLSBASE x1
    add x0, x1, x0
    ret
ENDF vt_tls_addr
