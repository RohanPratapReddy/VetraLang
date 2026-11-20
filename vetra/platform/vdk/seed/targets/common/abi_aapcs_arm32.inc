// =============================================================================
// abi_aapcs_arm32.inc (dual: ARM and Thumb-2) : calling-convention trampolines of the seed on AAPCS32 (hard-float VFP variant for doubles).
// The seed convention is AAPCS32 itself, so no argument conversion exists; the trampolines isolate callee-saved state, load argument arrays,
// build coroutine contexts and spill / reload a complete machine frame for JIT side exits.
// Coroutine / setjmp context VC (104 bytes): r4-r11 @0, sp @32, lr (resume address) @36, d8-d15 @40.
// Machine frame VF: r0-r12 @0, sp @52, lr @56 (resume address), pc @60, apsr flags @64, d0-d15 @72 (200 bytes).
// =============================================================================
.set VF_SP, 52
.set VF_LR, 56
.set VF_PC, 60
.set VF_APSR, 64
.set VF_D, 72
.set VF_SIZE, 200
.set VC_SIZE, 104

// vt_call_c(fn, int_args*, nargs) -> r0 : call a C function with any number of integer / pointer args; the first four go in r0-r3, the rest
// on the stack. int_args must hold at least four readable words.
FUNC vt_call_c
    push {r4-r7, r11, lr}
    mov r11, sp
    mov r4, r0
    mov r5, r1
    mov r6, r2
    cmp r6, #4
    bls 2f
    sub r7, r6, #4
    add r12, r7, #1
    bic r12, r12, #1
    lsl r12, r12, #2
    sub sp, sp, r12
    add r1, r5, #16
    mov r12, #0
1:  ldr r3, [r1, r12, lsl #2]
    str r3, [sp, r12, lsl #2]
    add r12, r12, #1
    cmp r12, r7
    blo 1b
2:  ldmia r5, {r0-r3}
    blx r4
    mov sp, r11
    pop {r4-r7, r11, pc}
ENDF vt_call_c

// vt_call_c_fp(fn, int_args*, nint, fp_args*, nfp) -> r0 (d0 left as returned): up to 4 integer args and 8 double args (arrays: readable).
FUNC vt_call_c_fp
    push {r4, r5, r11, lr}
    mov r4, r0
    mov r5, r1
    vldmia r3, {d0-d7}
    ldmia r5, {r0-r3}
    blx r4
    pop {r4, r5, r11, pc}
ENDF vt_call_c_fp

// vt_enter_vetra(fn, arg0, arg1, arg2) -> r0 : C-to-Vetra: same register convention; isolates callee-saved state and loads the runtime
// context register r10 from vt_state. Vetra code may clobber r4-r11 (they are restored here).
FUNC vt_enter_vetra
    PUSH_CALLEE
    mov r12, r0
    mov r0, r1
    mov r1, r2
    mov r2, r3
    ADRS r10, vt_state
    blx r12
    POP_CALLEE
    bx lr
ENDF vt_enter_vetra

// vt_call_closure(closure*, arg) -> r0 : closure = { fn, env }; fn(env, arg).
FUNC vt_call_closure
    ldr r12, [r0]
    ldr r0, [r0, #4]
    bx r12
ENDF vt_call_closure

// vt_call_vtable(obj*, slot, arg) -> r0 : obj = { vtable*, ... }; vtable[slot](obj, arg).
FUNC vt_call_vtable
    ldr r12, [r0]
    ldr r12, [r12, r1, lsl #2]
    mov r1, r2
    bx r12
ENDF vt_call_vtable

.macro CTX_SAVE r
    stmia \r, {r4-r11}
    mov r12, sp
    str r12, [\r, #32]
    str lr, [\r, #36]
    add r12, \r, #40
    vstmia r12, {d8-d15}
.endm
.macro CTX_LOAD r
    ldmia \r, {r4-r11}
    ldr r12, [\r, #32]
    mov sp, r12
    ldr lr, [\r, #36]
    add r12, \r, #40
    vldmia r12, {d8-d15}
.endm

// vt_ctx_save(ctx*) -> 0 (returns the forced non-zero value when resumed by vt_ctx_restore). setjmp-like, used by unwinding hooks.
FUNC vt_ctx_save
    CTX_SAVE r0
    mov r0, #0
    bx lr
ENDF vt_ctx_save

// vt_ctx_restore(ctx*, value): never returns; vt_ctx_save returns value (forced to be non-zero).
FUNC vt_ctx_restore
    mov r2, r0
    cmp r1, #0
    bne 1f
    mov r1, #1
1:  mov r0, r1
    CTX_LOAD r2
    bx lr
ENDF vt_ctx_restore

// vt_ctx_switch(from*, to*) : coroutine / async switch; saves the callee-saved state into *from and resumes *to (both VC_SIZE bytes).
FUNC vt_ctx_switch
    CTX_SAVE r0
    CTX_LOAD r1
    bx lr
ENDF vt_ctx_switch

// vt_ctx_make(ctx*, stack_top, fn, arg) : prepare a context so vt_ctx_switch starts fn(arg) on the new stack; fn must never return.
LFUNC vt_ctx_boot
    mov r0, r5
    blx r4
    udf #0
ENDF vt_ctx_boot
FUNC vt_ctx_make
    push {r4}
    mov r4, #0
    .set vt_zoff, 0
    .rept VC_SIZE / 4
    str r4, [r0, #vt_zoff]
    .set vt_zoff, vt_zoff + 4
    .endr
    pop {r4}
    str r2, [r0]                       // r4 = fn
    str r3, [r0, #4]                   // r5 = arg
    ADRS r12, vt_ctx_boot
    str r12, [r0, #36]
    bic r1, r1, #7
    str r1, [r0, #32]
    bx lr
ENDF vt_ctx_make

// vt_jit_to_interp(frame*) : JIT code spills every register into *frame (bl from the JIT: lr = resume address, r0 = frame, whose slot receives
// the frame address), then asks the interpreter to continue; the interpreter may edit the frame; on return the registers are reloaded and
// execution resumes at frame->pc. Needs vt_interp_resume(frame*) from the runtime.
FUNC vt_jit_to_interp
    stmia r0, {r0-r12}
    mov r1, sp
    str r1, [r0, #VF_SP]
    str lr, [r0, #VF_LR]
    str lr, [r0, #VF_PC]
    mrs r1, apsr
    str r1, [r0, #VF_APSR]
    add r1, r0, #VF_D
    vstmia r1, {d0-d15}
    str r0, [r0]
    push {r0, r1}                      // keeps sp 8-byte aligned across the call
    bl vt_interp_resume
    pop {r0, r1}
    b vt_interp_to_jit
ENDF vt_jit_to_interp

// vt_interp_to_jit(frame*) : load every register from *frame and jump to frame->pc (never returns). Used for OSR entry and after deopt.
FUNC vt_interp_to_jit
    add r1, r0, #VF_D
    vldmia r1, {d0-d15}
    ldr r1, [r0, #VF_APSR]
    msr apsr_nzcvq, r1
    ldr r1, [r0, #VF_SP]
    sub r1, r1, #8
    ldr r2, [r0, #48]                  // r12
    str r2, [r1]
    ldr r2, [r0, #VF_PC]
    str r2, [r1, #4]
    mov sp, r1
    ldr lr, [r0, #VF_LR]
    ldmia r0, {r0-r11}
    pop {r12, pc}
ENDF vt_interp_to_jit
