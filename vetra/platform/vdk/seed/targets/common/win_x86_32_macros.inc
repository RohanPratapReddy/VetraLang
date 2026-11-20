# win_x86_32_macros.inc : hash constants, API table rows and stdcall helpers for the i386 Windows kit.
.ifndef WM32_DONE
.set WM32_DONE, 1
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
DEFHASH H_ws2, ws2_32.dll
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
# WCALL idx : stdcall through the slot table (the callee removes its arguments)
.macro WCALL idx
    call dword ptr [vt_win_slots + 4*\idx]
.endm
.endif
