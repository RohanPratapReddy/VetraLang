# win_x86_64_macros.inc : macros shared by every Windows x64 file (hash constants, API table entries, SEH function frames, Windows-ABI -> seed thunks).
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

.macro WCALL idx
    call qword ptr [rip + vt_win_slots + 8*\idx]
.endm

# Windows-ABI function with SEH unwind data (leaf rule: functions that neither call nor touch rsp need none; every function below that calls
# an API declares its frame so the OS unwinder can walk through the seed).
.macro FUNCW name
    .text
    .globl \name
    .balign 16
    .def \name
    .scl 2
    .type 32
    .endef
    .seh_proc \name
\name:
.endm
.macro ENDW
    .seh_endproc
.endm
# WBEGIN name[,frame] : frame must be 8 mod 16 (entry rsp is 8 mod 16): 0x20 shadow + stack args + locals.
.macro WBEGIN name, frame=0x58
    FUNCW \name
    sub rsp, \frame
    .seh_stackalloc \frame
    .seh_endprologue
.endm
.macro WRET frame=0x58
    add rsp, \frame
    ret
.endm
# WBEGIN_BIG name, pages : frame of pages*0x1000 + 0x58, probed one page at a time (guard-page rule).
.macro WBEGIN_BIG name, pages=1
    FUNCW \name
    .rept \pages
    sub rsp, 0x1000
    .seh_stackalloc 0x1000
    or qword ptr [rsp], 0
    .endr
    sub rsp, 0x58
    .seh_stackalloc 0x58
    .seh_endprologue
.endm
.macro WRET_BIG pages=1
    add rsp, 0x58 + 0x1000*\pages
    ret
.endm

.macro W2V_BEGIN name
    FUNCW \name
    push rbx
    .seh_pushreg rbx
    push rbp
    .seh_pushreg rbp
    push rdi
    .seh_pushreg rdi
    push rsi
    .seh_pushreg rsi
    push r12
    .seh_pushreg r12
    push r13
    .seh_pushreg r13
    push r14
    .seh_pushreg r14
    push r15
    .seh_pushreg r15
    sub rsp, 0xa8
    .seh_stackalloc 0xa8
    movaps [rsp], xmm6
    .seh_savexmm xmm6, 0
    movaps [rsp + 0x10], xmm7
    .seh_savexmm xmm7, 0x10
    movaps [rsp + 0x20], xmm8
    .seh_savexmm xmm8, 0x20
    movaps [rsp + 0x30], xmm9
    .seh_savexmm xmm9, 0x30
    movaps [rsp + 0x40], xmm10
    .seh_savexmm xmm10, 0x40
    movaps [rsp + 0x50], xmm11
    .seh_savexmm xmm11, 0x50
    movaps [rsp + 0x60], xmm12
    .seh_savexmm xmm12, 0x60
    movaps [rsp + 0x70], xmm13
    .seh_savexmm xmm13, 0x70
    movaps [rsp + 0x80], xmm14
    .seh_savexmm xmm14, 0x80
    movaps [rsp + 0x90], xmm15
    .seh_savexmm xmm15, 0x90
    .seh_endprologue
.endm
.macro W2V_END
    movaps xmm6, [rsp]
    movaps xmm7, [rsp + 0x10]
    movaps xmm8, [rsp + 0x20]
    movaps xmm9, [rsp + 0x30]
    movaps xmm10, [rsp + 0x40]
    movaps xmm11, [rsp + 0x50]
    movaps xmm12, [rsp + 0x60]
    movaps xmm13, [rsp + 0x70]
    movaps xmm14, [rsp + 0x80]
    movaps xmm15, [rsp + 0x90]
    add rsp, 0xa8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rsi
    pop rdi
    pop rbp
    pop rbx
    ret
.endm

.endif
