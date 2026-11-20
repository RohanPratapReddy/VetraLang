// =============================================================================
// win_aarch64_peb.inc : Windows on ARM64 loader-free API discovery. No import table, no libc: the module list is read from the PEB (x18 = TEB,
// PEB = TEB + 0x60, PEB.Ldr = +0x18, Ldr.InMemoryOrderModuleList = +0x20, list link -> DllBase at +0x20), exports are matched by case-insensitive
// FNV-1a 32 hash of the ASCII name (each byte OR 0x20). Every loaded module is searched in list order; forwarded exports are skipped, so the first
// real implementation wins (kernel32 forwards many calls to kernelbase, which is always loaded).
// API table: WAPI name, module appends {module hash, name hash} to section .vtwapi; W_<name> is its slot index in vt_win_slots.
// =============================================================================
.include "common/win_aarch64_macros.inc"
.set WAPI_EMIT, 1
.pushsection .vtwapi, "dr"
.balign 8
.globl vt_win_api_tab
vt_win_api_tab:
.popsection
.include "common/win_aarch64_api_list.inc"
.pushsection .vtwapi, "dr"
.globl vt_win_api_end
vt_win_api_end:
.popsection

VAR vt_win_slots, 8*64, 16

// vt_win_find_export(base, hash) -> address or 0 (PE32+ export directory; forwarders are skipped)
FUNC vt_win_find_export
    ldr w2, [x0, #0x3c]
    add x2, x0, x2
    ldr w3, [x2, #0x88]                 // export directory rva
    cbz w3, 9f
    ldr w4, [x2, #0x8c]                 // export directory size
    add x4, x3, x4                      // end rva
    add x5, x0, x3                      // directory
    ldr w6, [x5, #0x18]                 // number of names
    ldr w7, [x5, #0x20]
    add x7, x0, x7                      // names
    ldr w8, [x5, #0x24]
    add x8, x0, x8                      // ordinals
    ldr w9, [x5, #0x1c]
    add x9, x0, x9                      // functions
    mov w13, #0x0193
    movk w13, #0x0100, lsl #16          // FNV prime 0x01000193
    mov x10, xzr
1:  cmp x10, x6
    b.hs 9f
    ldr w11, [x7, x10, lsl #2]
    add x11, x0, x11
    MOVC w12, 0x811c9dc5
2:  ldrb w14, [x11], #1
    cbz w14, 3f
    orr w14, w14, #0x20
    eor w12, w12, w14
    mul w12, w12, w13
    b 2b
3:  cmp w12, w1
    b.ne 5f
    ldrh w14, [x8, x10, lsl #1]
    ldr w14, [x9, x14, lsl #2]          // function rva
    cmp x14, x3
    b.lo 4f
    cmp x14, x4
    b.lo 5f                             // inside the export directory: a forwarder string, skip
4:  add x0, x0, x14
    ret
5:  add x10, x10, #1
    b 1b
9:  mov x0, xzr
    ret
ENDF vt_win_find_export

// vt_win_find_api(hash) -> address or 0 : search every loaded module
FUNC vt_win_find_api
    ENTER
    stp x19, x20, [sp, #-16]!
    stp x21, x22, [sp, #-16]!
    mov w21, w0
    ldr x0, [x18, #0x60]
    ldr x0, [x0, #0x18]
    add x19, x0, #0x20                  // list head
    ldr x20, [x19]
1:  cmp x20, x19
    b.eq 3f
    ldr x0, [x20, #0x20]                // DllBase
    mov w1, w21
    bl vt_win_find_export
    cbnz x0, 4f
    ldr x20, [x20]
    b 1b
3:  mov x0, xzr
4:  ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #16
    LEAVE
    ret
ENDF vt_win_find_api

// vt_win_resolve_all() : fill vt_win_slots from the .vtwapi table (slot i = row i)
FUNC vt_win_resolve_all
    ENTER
    stp x19, x20, [sp, #-16]!
    stp x21, x22, [sp, #-16]!
    ADRS x19, vt_win_api_tab
    ADRS x20, vt_win_api_end
    ADRS x21, vt_win_slots
1:  cmp x19, x20
    b.hs 2f
    ldr w0, [x19, #4]
    bl vt_win_find_api
    str x0, [x21], #8
    add x19, x19, #8
    b 1b
2:  ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #16
    LEAVE
    ret
ENDF vt_win_resolve_all
