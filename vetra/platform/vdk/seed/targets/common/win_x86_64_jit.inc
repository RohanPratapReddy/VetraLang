# =============================================================================
# win_x86_64_jit.inc : code cache on Windows: VirtualAlloc RW, flip with VirtualProtect (RW while writing, RX before running), then
# FlushInstructionCache on the current process pseudo-handle (-1). Dynamic code must be registered with RtlAddFunctionTable by the runtime
# when it needs SEH unwinding through JIT frames (not done here).
# =============================================================================
WBEGIN vt_jit_alloc, 0x28
    mov rdx, rdi
    xor ecx, ecx
    mov r8d, 0x3000
    mov r9d, 4                      # PAGE_READWRITE
    WCALL W_VirtualAlloc
    test rax, rax
    jnz 1f
    mov rax, -ENOMEM
1:  WRET 0x28
ENDW

WBEGIN vt_jit_free, 0x28
    mov rcx, rdi
    xor edx, edx
    mov r8d, 0x8000
    WCALL W_VirtualFree
    xor eax, eax
    WRET 0x28
ENDW

WBEGIN vt_jit_write_begin
    mov rcx, rdi
    mov rdx, rsi
    mov r8d, 4
    lea r9, [rsp + 0x30]
    WCALL W_VirtualProtect
    test eax, eax
    jz 1f
    xor eax, eax
    WRET
1:  mov rax, -EINVAL
    WRET
ENDW

WBEGIN vt_jit_write_end
    mov [rsp + 0x38], rdi
    mov [rsp + 0x40], rsi
    mov rcx, rdi
    mov rdx, rsi
    mov r8d, 0x20                   # PAGE_EXECUTE_READ
    lea r9, [rsp + 0x30]
    WCALL W_VirtualProtect
    test eax, eax
    jz 1f
    mov rcx, -1
    mov rdx, [rsp + 0x38]
    mov r8, [rsp + 0x40]
    WCALL W_FlushInstructionCache
    xor eax, eax
    WRET
1:  mov rax, -EINVAL
    WRET
ENDW

.include "common/jit_cache_x86_64.inc"
