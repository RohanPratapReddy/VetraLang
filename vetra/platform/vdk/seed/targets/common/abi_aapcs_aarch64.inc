// =============================================================================
// abi_aapcs_aarch64.inc : calling-convention trampolines of the seed on AAPCS64 (every aarch64 kit; Windows on ARM64 uses the same rules).
// The seed convention is AAPCS64 itself, so no argument conversion exists; the trampolines isolate callee-saved state, load integer / double
// argument arrays, build coroutine contexts and spill / reload a complete machine frame for JIT side exits.
// Coroutine / setjmp context VC (176 bytes): x19-x28 @0, x29 @80, x30 (resume address) @88, sp @96, d8-d15 @104.
// Machine frame VF: x0-x30 @0 (x30 = resume address; the x18 slot is unused), sp @248, pc @256, nzcv @264, q0-q31 @272 (784 bytes).
// =============================================================================
.set VF_X0, 0
.set VF_SP, 248
.set VF_PC, 256
.set VF_NZCV, 264
.set VF_Q, 272
.set VF_SIZE, 784
.set VC_SIZE, 176

// vt_call_c(fn, int_args*, nargs) -> x0 : call a C function with any number of integer / pointer args; the first eight go in x0-x7, the rest
// on the stack. int_args must hold at least eight readable words.
FUNC vt_call_c
    ENTER
    mov x9, x0
    mov x10, x1
    cmp x2, #8
    b.ls 2f
    sub x11, x2, #8
    add x12, x11, #1
    and x12, x12, #-2
    sub sp, sp, x12, lsl #3
    add x13, x10, #64
    mov x14, xzr
1:  ldr x15, [x13, x14, lsl #3]
    str x15, [sp, x14, lsl #3]
    add x14, x14, #1
    cmp x14, x11
    b.lo 1b
2:  ldp x0, x1, [x10]
    ldp x2, x3, [x10, #16]
    ldp x4, x5, [x10, #32]
    ldp x6, x7, [x10, #48]
    blr x9
    mov sp, x29
    LEAVE
    ret
ENDF vt_call_c

// vt_call_c_fp(fn, int_args*, nint, fp_args*, nfp) -> x0 (d0 left as returned): up to 8 integer and 8 double args (both arrays: eight readable words).
FUNC vt_call_c_fp
    ENTER
    mov x9, x0
    mov x10, x1
    ldp d0, d1, [x3]
    ldp d2, d3, [x3, #16]
    ldp d4, d5, [x3, #32]
    ldp d6, d7, [x3, #48]
    ldp x0, x1, [x10]
    ldp x2, x3, [x10, #16]
    ldp x4, x5, [x10, #32]
    ldp x6, x7, [x10, #48]
    blr x9
    LEAVE
    ret
ENDF vt_call_c_fp

// vt_enter_vetra(fn, arg0, arg1, arg2) -> x0 : C-to-Vetra: same register convention, so this only isolates callee-saved state and
// loads the runtime context register x28 from vt_state. Vetra code may clobber x19-x28 (they are restored here).
FUNC vt_enter_vetra
    PUSH_CALLEE
    mov x9, x0
    mov x0, x1
    mov x1, x2
    mov x2, x3
    ADRS x28, vt_state
    blr x9
    POP_CALLEE
    ret
ENDF vt_enter_vetra

// vt_call_closure(closure*, arg) -> x0 : closure = { fn, env }; fn(env, arg).
FUNC vt_call_closure
    ldr x9, [x0]
    ldr x0, [x0, #8]
    br x9
ENDF vt_call_closure

// vt_call_vtable(obj*, slot, arg) -> x0 : obj = { vtable*, ... }; vtable[slot](obj, arg).
FUNC vt_call_vtable
    ldr x9, [x0]
    ldr x9, [x9, x1, lsl #3]
    mov x1, x2
    br x9
ENDF vt_call_vtable

// CTX_SAVE reg : store the callee-saved state at [reg].
.macro CTX_SAVE r
    stp x19, x20, [\r]
    stp x21, x22, [\r, #16]
    stp x23, x24, [\r, #32]
    stp x25, x26, [\r, #48]
    stp x27, x28, [\r, #64]
    stp x29, x30, [\r, #80]
    mov x9, sp
    str x9, [\r, #96]
    stp d8, d9, [\r, #104]
    stp d10, d11, [\r, #120]
    stp d12, d13, [\r, #136]
    stp d14, d15, [\r, #152]
.endm
.macro CTX_LOAD r
    ldp x19, x20, [\r]
    ldp x21, x22, [\r, #16]
    ldp x23, x24, [\r, #32]
    ldp x25, x26, [\r, #48]
    ldp x27, x28, [\r, #64]
    ldp x29, x30, [\r, #80]
    ldr x9, [\r, #96]
    mov sp, x9
    ldp d8, d9, [\r, #104]
    ldp d10, d11, [\r, #120]
    ldp d12, d13, [\r, #136]
    ldp d14, d15, [\r, #152]
.endm

// vt_ctx_save(ctx*) -> 0 (returns the forced non-zero value when resumed by vt_ctx_restore). setjmp-like, used by unwinding hooks.
FUNC vt_ctx_save
    CTX_SAVE x0
    mov x0, xzr
    ret
ENDF vt_ctx_save

// vt_ctx_restore(ctx*, value): never returns; vt_ctx_save returns value (forced to be non-zero).
FUNC vt_ctx_restore
    mov x2, x0
    mov x10, #1
    cmp x1, #0
    csel x0, x10, x1, eq
    CTX_LOAD x2
    ret
ENDF vt_ctx_restore

// vt_ctx_switch(from*, to*) : coroutine / async switch; saves the callee-saved state into *from and resumes *to (both VC_SIZE bytes).
FUNC vt_ctx_switch
    CTX_SAVE x0
    CTX_LOAD x1
    ret
ENDF vt_ctx_switch

// vt_ctx_make(ctx*, stack_top, fn, arg) : prepare a context so vt_ctx_switch starts fn(arg) on the new stack; fn must never return.
LFUNC vt_ctx_boot
    mov x0, x20
    blr x19
    brk #0
ENDF vt_ctx_boot
FUNC vt_ctx_make
    mov x9, x0
    mov x10, #(VC_SIZE / 16)
1:  stp xzr, xzr, [x9], #16
    subs x10, x10, #1
    b.ne 1b
    stp x2, x3, [x0]                   // x19 = fn, x20 = arg
    ADRS x9, vt_ctx_boot
    str x9, [x0, #88]
    and x1, x1, #-16
    str x1, [x0, #96]
    ret
ENDF vt_ctx_make

// vt_jit_to_interp(frame*) : JIT code spills every register into *frame (bl from the JIT: x30 = resume address, x0 = frame, whose slot receives the
// frame address), then asks the interpreter to continue; the interpreter may edit the frame; on return the registers are reloaded and execution
// resumes at frame->pc (deoptimisation / side exit). Needs vt_interp_resume(frame*) from the runtime. x16 / x17 are not preserved.
FUNC vt_jit_to_interp
    stp x0, x1, [x0, #0]
    stp x2, x3, [x0, #16]
    stp x4, x5, [x0, #32]
    stp x6, x7, [x0, #48]
    stp x8, x9, [x0, #64]
    stp x10, x11, [x0, #80]
    stp x12, x13, [x0, #96]
    stp x14, x15, [x0, #112]
    stp x16, x17, [x0, #128]
    str x19, [x0, #152]                // x18 (platform register) is neither saved nor restored
    stp x20, x21, [x0, #160]
    stp x22, x23, [x0, #176]
    stp x24, x25, [x0, #192]
    stp x26, x27, [x0, #208]
    stp x28, x29, [x0, #224]
    str x30, [x0, #240]
    mov x1, sp
    stp x1, x30, [x0, #VF_SP]          // sp, pc
    mrs x1, nzcv
    str x1, [x0, #VF_NZCV]
    add x1, x0, #VF_Q
    stp q0, q1, [x1]
    stp q2, q3, [x1, #32]
    stp q4, q5, [x1, #64]
    stp q6, q7, [x1, #96]
    stp q8, q9, [x1, #128]
    stp q10, q11, [x1, #160]
    stp q12, q13, [x1, #192]
    stp q14, q15, [x1, #224]
    stp q16, q17, [x1, #256]
    stp q18, q19, [x1, #288]
    stp q20, q21, [x1, #320]
    stp q22, q23, [x1, #352]
    stp q24, q25, [x1, #384]
    stp q26, q27, [x1, #416]
    stp q28, q29, [x1, #448]
    stp q30, q31, [x1, #480]
    str x0, [x0]
    stp x0, xzr, [sp, #-16]!           // keeps sp 16-byte aligned across the call
    bl vt_interp_resume
    ldp x0, x1, [sp], #16
    b vt_interp_to_jit
ENDF vt_jit_to_interp

// vt_interp_to_jit(frame*) : load every register from *frame and jump to frame->pc (never returns). Used for OSR entry and after deopt.
FUNC vt_interp_to_jit
    add x1, x0, #VF_Q
    ldp q0, q1, [x1]
    ldp q2, q3, [x1, #32]
    ldp q4, q5, [x1, #64]
    ldp q6, q7, [x1, #96]
    ldp q8, q9, [x1, #128]
    ldp q10, q11, [x1, #160]
    ldp q12, q13, [x1, #192]
    ldp q14, q15, [x1, #224]
    ldp q16, q17, [x1, #256]
    ldp q18, q19, [x1, #288]
    ldp q20, q21, [x1, #320]
    ldp q22, q23, [x1, #352]
    ldp q24, q25, [x1, #384]
    ldp q26, q27, [x1, #416]
    ldp q28, q29, [x1, #448]
    ldp q30, q31, [x1, #480]
    ldr x17, [x0, #VF_NZCV]
    msr nzcv, x17
    ldr x17, [x0, #VF_SP]
    mov sp, x17
    ldr x16, [x0, #VF_PC]
    ldp x2, x3, [x0, #16]
    ldp x4, x5, [x0, #32]
    ldp x6, x7, [x0, #48]
    ldp x8, x9, [x0, #64]
    ldp x10, x11, [x0, #80]
    ldp x12, x13, [x0, #96]
    ldp x14, x15, [x0, #112]
    ldr x19, [x0, #152]
    ldp x20, x21, [x0, #160]
    ldp x22, x23, [x0, #176]
    ldp x24, x25, [x0, #192]
    ldp x26, x27, [x0, #208]
    ldp x28, x29, [x0, #224]
    ldr x30, [x0, #240]
    ldp x0, x1, [x0]
    br x16
ENDF vt_interp_to_jit
