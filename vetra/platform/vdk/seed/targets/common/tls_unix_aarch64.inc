// =============================================================================
// tls_unix_aarch64.inc : thread pointer access. Every aarch64 unix OS lets user code write tpidr_el0; the seed owns that register
// (slot 0 = self pointer, [self][user slots...]). Block layout is identical to the x86 kits.
// =============================================================================
// vt_tls_init(block, size) : zero the block, store the self pointer, install the thread pointer. Returns 0 / -errno.
FUNC vt_tls_init
    mov x2, x0
    mov x3, x1
1:  cbz x3, 2f
    strb wzr, [x2], #1
    sub x3, x3, #1
    b 1b
2:  str x0, [x0]
    b vt_sys_set_tls
ENDF vt_tls_init

// vt_tls_alloc_main() -> block (a 4096-byte private mapping already installed) or 0
FUNC vt_tls_alloc_main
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

// vt_tls_base() -> thread pointer ; vt_tls_get(offset) -> qword ; vt_tls_set(offset, value) ; vt_tls_addr(offset) -> slot address
FUNC vt_tls_base
    mrs x0, tpidr_el0
    ldr x0, [x0]
    ret
ENDF vt_tls_base
FUNC vt_tls_get
    mrs x1, tpidr_el0
    ldr x0, [x1, x0]
    ret
ENDF vt_tls_get
FUNC vt_tls_set
    mrs x2, tpidr_el0
    str x1, [x2, x0]
    ret
ENDF vt_tls_set
FUNC vt_tls_addr
    mrs x1, tpidr_el0
    add x0, x1, x0
    ret
ENDF vt_tls_addr
