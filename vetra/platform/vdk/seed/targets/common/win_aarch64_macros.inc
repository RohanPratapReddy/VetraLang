// win_aarch64_macros.inc : macros shared by every Windows on ARM64 file (hash constants, API table entries, SEH function frames, slot calls).
// Windows ARM64 follows AAPCS64 with x18 = TEB, x29 = frame pointer, a 16-byte aligned sp; the seed convention therefore needs no thunks.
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

// WCALL idx : call the resolved API in slot idx (x16 is the scratch register).
.macro WCALL idx
    ADRS x16, vt_win_slots
    ldr x16, [x16, #(8*\idx)]
    blr x16
.endm

// WFUNC name, locals : global function with a frame record and SEH unwind data; locals is a multiple of 16 bytes (at [sp]).
.macro WFUNC name, locals=0
    .text
    .globl \name
    .balign 16
    .def \name
    .scl 2
    .type 32
    .endef
    .seh_proc \name
\name:
    stp x29, x30, [sp, #-16]!
    .seh_save_fplr_x 16
    mov x29, sp
    .seh_set_fp
.if \locals
    sub sp, sp, #\locals
    .seh_stackalloc \locals
.endif
    .seh_endprologue
.endm
.macro WRET
    mov sp, x29
    ldp x29, x30, [sp], #16
    ret
.endm
.macro ENDW
    .seh_endproc
.endm
.endif
