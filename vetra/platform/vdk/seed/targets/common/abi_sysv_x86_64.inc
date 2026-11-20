# =============================================================================
# abi_sysv_x86_64.inc : calling-convention trampolines of the seed on System V x86_64 (Linux, Android, BSDs, macOS).
# macOS adds: rsp 16-byte aligned at every call (same rule as SysV), red zone available but never used here, no x18 rule (that is arm64).
# Frame layout VF (vt frame) used by vt_jit_to_interp / vt_interp_to_jit: 16 GPR (rax..r15 in encoding order), rip, rflags, xmm0-15 (16 bytes each).
# =============================================================================
.set VF_RAX, 0
.set VF_RCX, 8
.set VF_RDX, 16
.set VF_RBX, 24
.set VF_RSP, 32
.set VF_RBP, 40
.set VF_RSI, 48
.set VF_RDI, 56
.set VF_R8, 64
.set VF_R9, 72
.set VF_R10, 80
.set VF_R11, 88
.set VF_R12, 96
.set VF_R13, 104
.set VF_R14, 112
.set VF_R15, 120
.set VF_RIP, 128
.set VF_RFLAGS, 136
.set VF_XMM, 144
.set VF_SIZE, 400

.ifndef OS_WINDOWS
# vt_call_c(fn, int_args*, nargs) -> rax : call a C function with up to any number of integer/pointer args (first six in registers, rest on the stack).
FUNC vt_call_c
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    mov rbx, rdi                    # fn
    mov r10, rsi                    # args
    mov r11, rdx                    # n
    mov rax, r11
    sub rax, 6
    jbe 2f
    lea r12, [rax*8 + 15]           # stack bytes for args beyond six, rounded to 16
    and r12, -16
    sub rsp, r12
    and rsp, -16
    xor ecx, ecx
1:  mov rdx, [r10 + 48 + rcx*8]
    mov [rsp + rcx*8], rdx
    inc rcx
    cmp rcx, rax
    jb 1b
    jmp 3f
2:  and rsp, -16
3:  mov rdi, [r10]
    mov rsi, [r10 + 8]
    mov rdx, [r10 + 16]
    mov rcx, [r10 + 24]
    mov r8, [r10 + 32]
    mov r9, [r10 + 40]
    xor eax, eax                    # no vector registers used (varargs)
    call rbx
    lea rsp, [rbp - 16]
    pop r12
    pop rbx
    pop rbp
    ret
ENDF vt_call_c

# vt_call_c_fp(fn, int_args*, nint, fp_args*, nfp) -> rax (xmm0 left as returned by the callee): up to 6 int and 8 double args.
FUNC vt_call_c_fp
    push rbp
    mov rbp, rsp
    push rbx
    sub rsp, 8
    mov rbx, rdi
    mov r10, rsi
    mov r11, rcx
    movsd xmm0, [r11]
    movsd xmm1, [r11 + 8]
    movsd xmm2, [r11 + 16]
    movsd xmm3, [r11 + 24]
    movsd xmm4, [r11 + 32]
    movsd xmm5, [r11 + 40]
    movsd xmm6, [r11 + 48]
    movsd xmm7, [r11 + 56]
    mov rdi, [r10]
    mov rsi, [r10 + 8]
    mov rdx, [r10 + 16]
    mov rcx, [r10 + 24]
    mov r8, [r10 + 32]
    mov r9, [r10 + 40]
    mov eax, 8                      # upper bound of vector registers used
    call rbx
    mov rbx, [rbp - 8]
    leave
    ret
ENDF vt_call_c_fp

.endif

# vt_enter_vetra(fn, arg0, arg1, arg2) -> rax : C-to-Vetra: same register convention, so this only isolates callee-saved state and
# loads the runtime context register r15 from vt_state. Vetra code may clobber rbx rbp r12-r15 (they are restored here).
FUNC vt_enter_vetra
    PUSH_CALLEE
    sub rsp, 8
    mov rax, rdi
    mov rdi, rsi
    mov rsi, rdx
    mov rdx, rcx
    lea r15, [rip + vt_state]
    call rax
    add rsp, 8
    POP_CALLEE
    ret
ENDF vt_enter_vetra

# vt_call_closure(closure*, arg) -> rax : closure = { fn, env }; fn(env, arg).
FUNC vt_call_closure
    mov rax, [rdi]
    mov rdi, [rdi + 8]
    jmp rax
ENDF vt_call_closure

# vt_call_vtable(obj*, slot, arg) -> rax : obj = { vtable*, ... }; vtable[slot](obj, arg).
FUNC vt_call_vtable
    mov rax, [rdi]
    mov rax, [rax + rsi*8]
    mov rsi, rdx
    jmp rax
ENDF vt_call_vtable

# vt_ctx_save(ctx*) -> 0 (returns 1 when resumed by vt_ctx_restore): ctx = rbx rbp r12 r13 r14 r15 rsp rip (64 bytes). setjmp-like, used by unwinding hooks.
FUNC vt_ctx_save
    mov [rdi], rbx
    mov [rdi + 8], rbp
    mov [rdi + 16], r12
    mov [rdi + 24], r13
    mov [rdi + 32], r14
    mov [rdi + 40], r15
    lea rax, [rsp + 8]
    mov [rdi + 48], rax
    mov rax, [rsp]
    mov [rdi + 56], rax
    xor eax, eax
    ret
ENDF vt_ctx_save

# vt_ctx_restore(ctx*, value): never returns; vt_ctx_save returns value (forced to be non-zero).
FUNC vt_ctx_restore
    mov eax, esi
    test eax, eax
    jnz 1f
    mov eax, 1
1:  mov rbx, [rdi]
    mov rbp, [rdi + 8]
    mov r12, [rdi + 16]
    mov r13, [rdi + 24]
    mov r14, [rdi + 32]
    mov r15, [rdi + 40]
    mov rsp, [rdi + 48]
    jmp qword ptr [rdi + 56]
ENDF vt_ctx_restore

# vt_ctx_switch(from*, to*) : coroutine/async switch; saves callee-saved + rsp into *from and resumes *to (both 56 bytes: rbx rbp r12-r15 rsp).
FUNC vt_ctx_switch
    mov [rdi], rbx
    mov [rdi + 8], rbp
    mov [rdi + 16], r12
    mov [rdi + 24], r13
    mov [rdi + 32], r14
    mov [rdi + 40], r15
    mov [rdi + 48], rsp
    mov rbx, [rsi]
    mov rbp, [rsi + 8]
    mov r12, [rsi + 16]
    mov r13, [rsi + 24]
    mov r14, [rsi + 32]
    mov r15, [rsi + 40]
    mov rsp, [rsi + 48]
    ret
ENDF vt_ctx_switch

# vt_ctx_make(ctx*, stack_top, fn, arg) : prepare a context so vt_ctx_switch starts fn(arg) on the new stack; fn must never return.
FUNC vt_ctx_make
    and rsi, -16
    sub rsi, 24
    lea rax, [rip + vt_ctx_boot]
    mov [rsi], rax                  # return address used by the first switch
    mov qword ptr [rsi + 8], 0
    mov [rdi + 48], rsi
    mov [rdi + 16], rdx             # r12 = fn
    mov [rdi + 24], rcx             # r13 = arg
    mov qword ptr [rdi], 0
    mov qword ptr [rdi + 8], 0
    mov qword ptr [rdi + 32], 0
    mov qword ptr [rdi + 40], 0
    ret
ENDF vt_ctx_make
LFUNC vt_ctx_boot
    mov rdi, r13
    call r12
    ud2
ENDF vt_ctx_boot

# vt_jit_to_interp(frame*) : JIT code spills every register into *frame, then asks the interpreter to continue; the interpreter may
# edit the frame; on return the registers are reloaded and execution resumes at frame->rip (deoptimisation / side exit).
# Needs the extern vt_interp_resume(frame*) from the runtime. Preserves all flags and registers across the round trip.
FUNC vt_jit_to_interp
    mov [rdi + VF_RAX], rax
    mov [rdi + VF_RCX], rcx
    mov [rdi + VF_RDX], rdx
    mov [rdi + VF_RBX], rbx
    lea rax, [rsp + 8]
    mov [rdi + VF_RSP], rax
    mov [rdi + VF_RBP], rbp
    mov [rdi + VF_RSI], rsi
    mov [rdi + VF_RDI], rdi
    mov [rdi + VF_R8], r8
    mov [rdi + VF_R9], r9
    mov [rdi + VF_R10], r10
    mov [rdi + VF_R11], r11
    mov [rdi + VF_R12], r12
    mov [rdi + VF_R13], r13
    mov [rdi + VF_R14], r14
    mov [rdi + VF_R15], r15
    mov rax, [rsp]
    mov [rdi + VF_RIP], rax
    pushfq
    pop rax
    mov [rdi + VF_RFLAGS], rax
    movups [rdi + VF_XMM], xmm0
    movups [rdi + VF_XMM + 16], xmm1
    movups [rdi + VF_XMM + 32], xmm2
    movups [rdi + VF_XMM + 48], xmm3
    movups [rdi + VF_XMM + 64], xmm4
    movups [rdi + VF_XMM + 80], xmm5
    movups [rdi + VF_XMM + 96], xmm6
    movups [rdi + VF_XMM + 112], xmm7
    movups [rdi + VF_XMM + 128], xmm8
    movups [rdi + VF_XMM + 144], xmm9
    movups [rdi + VF_XMM + 160], xmm10
    movups [rdi + VF_XMM + 176], xmm11
    movups [rdi + VF_XMM + 192], xmm12
    movups [rdi + VF_XMM + 208], xmm13
    movups [rdi + VF_XMM + 224], xmm14
    movups [rdi + VF_XMM + 240], xmm15
    push rdi                        # keeps rsp 16-byte aligned for the call
    call vt_interp_resume
    pop rdi
    jmp vt_interp_to_jit
ENDF vt_jit_to_interp

# vt_interp_to_jit(frame*) : load every register from *frame and jump to frame->rip (never returns). Used for OSR entry and after deopt.
FUNC vt_interp_to_jit
    movups xmm0, [rdi + VF_XMM]
    movups xmm1, [rdi + VF_XMM + 16]
    movups xmm2, [rdi + VF_XMM + 32]
    movups xmm3, [rdi + VF_XMM + 48]
    movups xmm4, [rdi + VF_XMM + 64]
    movups xmm5, [rdi + VF_XMM + 80]
    movups xmm6, [rdi + VF_XMM + 96]
    movups xmm7, [rdi + VF_XMM + 112]
    movups xmm8, [rdi + VF_XMM + 128]
    movups xmm9, [rdi + VF_XMM + 144]
    movups xmm10, [rdi + VF_XMM + 160]
    movups xmm11, [rdi + VF_XMM + 176]
    movups xmm12, [rdi + VF_XMM + 192]
    movups xmm13, [rdi + VF_XMM + 208]
    movups xmm14, [rdi + VF_XMM + 224]
    movups xmm15, [rdi + VF_XMM + 240]
    mov rsp, [rdi + VF_RSP]
    sub rsp, 16
    mov rax, [rdi + VF_RIP]
    mov [rsp + 8], rax              # resume address
    mov rax, [rdi + VF_RFLAGS]
    mov [rsp], rax
    mov rbx, [rdi + VF_RBX]
    mov rbp, [rdi + VF_RBP]
    mov rsi, [rdi + VF_RSI]
    mov r8, [rdi + VF_R8]
    mov r9, [rdi + VF_R9]
    mov r10, [rdi + VF_R10]
    mov r11, [rdi + VF_R11]
    mov r12, [rdi + VF_R12]
    mov r13, [rdi + VF_R13]
    mov r14, [rdi + VF_R14]
    mov r15, [rdi + VF_R15]
    mov rax, [rdi + VF_RAX]
    mov rcx, [rdi + VF_RCX]
    mov rdx, [rdi + VF_RDX]
    mov rdi, [rdi + VF_RDI]
    popfq
    ret
ENDF vt_interp_to_jit
