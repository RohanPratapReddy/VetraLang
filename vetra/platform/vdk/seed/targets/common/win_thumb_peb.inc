// =============================================================================
// win_thumb_peb.inc : Windows on ARM (Thumb-2) loader-free API discovery. No import table, no libc: the module list is read from the PEB
// (TEB = CP15 c13/c0/2, PEB = TEB + 0x30, PEB.Ldr = +0x0c, Ldr.InMemoryOrderModuleList = +0x14, list link -> DllBase at +0x10), exports are matched by
// case-insensitive FNV-1a 32 hash of the ASCII name (each byte OR 0x20). Every loaded module is searched in list order; forwarded exports are skipped.
// API table: WAPI name, module appends {module hash, name hash} to section .vtwapi; W_<name> is its slot index in vt_win_slots (4-byte slots).
// =============================================================================
.include "common/win_thumb_macros.inc"
.set WAPI_EMIT, 1
.pushsection .vtwapi, "dr"
.balign 4
.globl vt_win_api_tab
vt_win_api_tab:
.popsection
.include "common/win_thumb_api_list.inc"
.pushsection .vtwapi, "dr"
.globl vt_win_api_end
vt_win_api_end:
.popsection

VAR vt_win_slots, 4*64, 8

// vt_win_find_export(base, hash) -> address or 0 (PE32 export directory; forwarders are skipped)
FUNC vt_win_find_export
    push {r4-r11, lr}
    ldr r2, [r0, #0x3c]
    add r2, r0, r2
    ldr r3, [r2, #0x78]                 // export directory rva
    cmp r3, #0
    beq 9f
    ldr r4, [r2, #0x7c]                 // export directory size
    add r4, r3, r4                      // end rva
    add r5, r0, r3                      // directory
    ldr r6, [r5, #0x18]                 // number of names
    ldr r7, [r5, #0x20]
    add r7, r0, r7                      // names
    ldr r8, [r5, #0x24]
    add r8, r0, r8                      // ordinals
    ldr r9, [r5, #0x1c]
    add r9, r0, r9                      // functions
    MOVC r10, 0x01000193                // FNV prime
    mov r2, #0
1:  cmp r2, r6
    bhs 9f
    ldr r11, [r7, r2, lsl #2]
    add r11, r0, r11
    MOVC r12, 0x811c9dc5
2:  ldrb lr, [r11], #1
    cmp lr, #0
    beq 3f
    orr lr, lr, #0x20
    eor r12, r12, lr
    mul r12, r12, r10
    b 2b
3:  cmp r12, r1
    bne 5f
    lsl r12, r2, #1
    ldrh r12, [r8, r12]
    ldr r12, [r9, r12, lsl #2]          // function rva
    cmp r12, r3
    blo 4f
    cmp r12, r4
    blo 5f                              // inside the export directory: a forwarder string, skip
4:  add r0, r0, r12
    pop {r4-r11, pc}
5:  add r2, r2, #1
    b 1b
9:  mov r0, #0
    pop {r4-r11, pc}
ENDF vt_win_find_export

// vt_win_find_api(hash) -> address or 0 : search every loaded module
FUNC vt_win_find_api
    push {r4-r6, lr}
    mov r6, r0
    mrc p15, 0, r0, c13, c0, 2
    ldr r0, [r0, #0x30]
    ldr r0, [r0, #0x0c]
    add r4, r0, #0x14                   // list head
    ldr r5, [r4]
1:  cmp r5, r4
    beq 3f
    ldr r0, [r5, #0x10]                 // DllBase
    mov r1, r6
    bl vt_win_find_export
    cmp r0, #0
    bne 4f
    ldr r5, [r5]
    b 1b
3:  mov r0, #0
4:  pop {r4-r6, pc}
ENDF vt_win_find_api

// vt_win_resolve_all() : fill vt_win_slots from the .vtwapi table (slot i = row i)
FUNC vt_win_resolve_all
    push {r4-r6, lr}
    ADRS r4, vt_win_api_tab
    ADRS r5, vt_win_api_end
    ADRS r6, vt_win_slots
1:  cmp r4, r5
    bhs 2f
    ldr r0, [r4, #4]
    bl vt_win_find_api
    str r0, [r6], #4
    add r4, r4, #8
    b 1b
2:  pop {r4-r6, pc}
ENDF vt_win_resolve_all
