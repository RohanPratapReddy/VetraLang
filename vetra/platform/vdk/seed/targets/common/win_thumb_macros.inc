// win_thumb_macros.inc : macros shared by every Windows on ARM (Thumb-2) file (hash constants, API table entries, slot calls, frames).
// Windows on ARM runs Thumb-2 only; the seed convention is AAPCS32 and the Windows ABI is the same, so no thunks exist. TEB = CP15 c13 (TPIDRURW).
.ifndef WM_DONE
.set WM_DONE, 1
.macro DEFHASH sym, str
    .set vt_h, 0x811c9dc5
    .irpc c, \str
        .set vt_h, ((vt_h ^ ('\c' | 0x20)) * 0x01000193) & 0xffffffff
    .endr
    .set \sym, vt_h
.endm

DEFHASH H_ntdll, ntdll.dll
DEFHASH H_kernel32, kernel32.dll
DEFHASH H_kernelbase, kernelbase.dll
DEFHASH H_bcryptp, bcryptprimitives.dll

.set WIDX, 0
.macro WAPI fname, modsym
    .set W_\fname, WIDX
    .set WIDX, WIDX + 1
    DEFHASH WH_\fname, \fname
.ifdef WAPI_EMIT
    .pushsection .vtwapi, "dr"
    .long \modsym, WH_\fname
    .popsection
.endif
.endm

// WCALL idx : call the resolved API in slot idx (r12 is the scratch register).
.macro WCALL idx
    ADRS r12, vt_win_slots
    ldr r12, [r12, #(4*\idx)]
    blx r12
.endm

// WFUNC name, locals : global function; r4, r5, r11 and lr are saved, r11 = frame base (incoming stack arguments at [r11, #16]); locals is a multiple of 8.
.macro WFUNC name, locals=0
    FUNC \name
    push {r4, r5, r11, lr}
    mov r11, sp
.if \locals
    sub sp, sp, #\locals
.endif
.endm
.macro WRET
    mov sp, r11
    pop {r4, r5, r11, pc}
.endm
.macro ENDW
.endm
.endif
