// =============================================================================
// tls_win_thumb.inc : thread pointer access through the TEB slot array (TEB = CP15 c13/c0/2, TlsSlots at +0xe10, index in vt_state VS_TLS).
// Same block as the other kits: slot 0 = self pointer, [self][user slots...].
// =============================================================================
FUNC vt_tls_init                       // (block, size): zero the block, store the self pointer, install the thread pointer
    mov r2, r0
    mov r3, r1
    mov r12, #0
1:  cmp r3, #0
    beq 2f
    strb r12, [r2], #1
    sub r3, r3, #1
    b 1b
2:  str r0, [r0]
    b vt_sys_set_tls
ENDF vt_tls_init

FUNC vt_tls_alloc_main                 // () -> block (a 4096-byte private mapping already installed) or 0
    push {r4, r5, lr}
    mov r0, #0
    mov r1, #4096
    mov r2, #PROT_RW
    mov r3, #(MAP_PRIVATE | MAP_ANON)
    sub sp, sp, #8
    mvn r4, #0
    mov r5, #0
    str r4, [sp]
    str r5, [sp, #4]
    bl vt_sys_mmap
    add sp, sp, #8
    cmn r0, #4096
    bhs 1f
    mov r4, r0
    mov r1, #4096
    bl vt_tls_init
    cmp r0, #0
    bne 1f
    mov r0, r4
    pop {r4, r5, pc}
1:  mov r0, #0
    pop {r4, r5, pc}
ENDF vt_tls_alloc_main

// TLSBASE reg : reg = thread pointer (clobbers r12 and r3)
.macro TLSBASE reg
    ADRS r12, vt_state
    ldr r12, [r12, #VS_TLS]
    mrc p15, 0, r3, c13, c0, 2
    add r3, r3, r12, lsl #2
    movw r12, #0x0e10
    ldr \reg, [r3, r12]
.endm
FUNC vt_tls_base
    TLSBASE r0
    ldr r0, [r0]
    bx lr
ENDF vt_tls_base
FUNC vt_tls_get
    TLSBASE r1
    ldr r0, [r1, r0]
    bx lr
ENDF vt_tls_get
FUNC vt_tls_set
    TLSBASE r2
    str r1, [r2, r0]
    bx lr
ENDF vt_tls_set
FUNC vt_tls_addr
    TLSBASE r1
    add r0, r1, r0
    bx lr
ENDF vt_tls_addr
