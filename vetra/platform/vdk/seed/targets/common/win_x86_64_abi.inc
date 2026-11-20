# =============================================================================
# win_x86_64_abi.inc : Windows x64 trampolines. Seed-internal calls use System V registers (see x86_64.inc); this file is the border.
# Windows rules honoured: rcx rdx r8 r9 + 32-byte shadow space, rsp 16-aligned at calls, rbx rbp rdi rsi r12-r15 and xmm6-xmm15 preserved,
# leaf functions need no unwind data, every other function declares its frame with .seh_* so RtlVirtualUnwind can walk it.
# =============================================================================
.include "common/win_x86_64_macros.inc"
.include "common/abi_sysv_x86_64.inc"            # vt_ctx_*, vt_enter_vetra, closures, vtables, JIT <-> interpreter frames (internal convention)

# vt_call_c(fn, int_args*, nargs) -> rax : call a Windows-ABI function (first four in rcx rdx r8 r9, rest on the stack, shadow space added)
FUNCW vt_call_c
    push rbp
    .seh_pushreg rbp
    mov rbp, rsp
    .seh_setframe rbp, 0
    push rbx
    .seh_pushreg rbx
    .seh_endprologue
    mov rbx, rdi
    mov r10, rsi
    mov rax, rdx
    mov r11, rdx
    cmp rax, 4
    jae 1f
    mov eax, 4
1:  lea rcx, [rax*8 + 15]
    and rcx, -16
    sub rsp, rcx
    and rsp, -16
    mov rcx, r11
    sub rcx, 4
    jbe 3f
    xor edx, edx
2:  mov rax, [r10 + 32 + rdx*8]
    mov [rsp + 32 + rdx*8], rax
    inc rdx
    cmp rdx, rcx
    jb 2b
3:  mov rcx, [r10]
    mov rdx, [r10 + 8]
    mov r8, [r10 + 16]
    mov r9, [r10 + 24]
    call rbx
    mov rbx, [rbp - 8]
    leave
    ret
ENDW

# vt_call_c_fp(fn, int_args[4]*, fp_args[4]*) -> rax : positional Win64 convention; both register files are loaded, the callee reads the right one
FUNCW vt_call_c_fp
    sub rsp, 0x28
    .seh_stackalloc 0x28
    .seh_endprologue
    mov rax, rdi
    mov r10, rsi
    mov r11, rdx
    movsd xmm0, [r11]
    movsd xmm1, [r11 + 8]
    movsd xmm2, [r11 + 16]
    movsd xmm3, [r11 + 24]
    mov rcx, [r10]
    mov rdx, [r10 + 8]
    mov r8, [r10 + 16]
    mov r9, [r10 + 24]
    call rax
    add rsp, 0x28
    ret
ENDW

# vt_win2vt(target, a0, a1, a2) : a Windows-ABI entry that calls a seed function target(a0, a1, a2) (callbacks, thread procs, window procs);
# preserves everything Windows requires.
W2V_BEGIN vt_win2vt
    mov rax, rcx
    mov rdi, rdx
    mov rsi, r8
    mov rdx, r9
    call rax
    W2V_END
ENDW

# WIN2VT entry, target : generate a named Windows-ABI entry point forwarding (rcx rdx r8 r9) to the seed function `target` (rdi rsi rdx rcx).
.macro WIN2VT entry, target
    W2V_BEGIN \entry
    mov rax, rcx
    mov rdi, rcx
    mov rsi, rdx
    mov rdx, r8
    mov rcx, r9
    call \target
    W2V_END
    ENDW
.endm
