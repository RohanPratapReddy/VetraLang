# =============================================================================
# abi_cdecl_x86_32.inc : i386 trampolines. Seed convention = cdecl; C and Windows entry points are cdecl / stdcall (callee pops) / fastcall.
# Frame vf32 (JIT <-> interpreter): eax ecx edx ebx esp ebp esi edi (8 words), eip, eflags, pad, xmm0-7 (16 bytes each) = 176 bytes.
# =============================================================================
.set VF_EAX, 0
.set VF_ECX, 4
.set VF_EDX, 8
.set VF_EBX, 12
.set VF_ESP, 16
.set VF_EBP, 20
.set VF_ESI, 24
.set VF_EDI, 28
.set VF_EIP, 32
.set VF_EFLAGS, 36
.set VF_XMM, 48
.set VF_SIZE, 176

# vt_call_cdecl(fn, args*, nargs) -> eax : push args right to left, call, pop (callee-saved registers are the callee's job)
FUNC vt_call_cdecl
    push ebp
    mov ebp, esp
    push ebx
    push esi
    mov ecx, [ebp + 16]
    mov esi, [ebp + 12]
    lea eax, [ecx*4 + 15]
    and eax, -16
    sub esp, eax
    and esp, -16
    mov edx, ecx
1:  test edx, edx
    jz 2f
    dec edx
    mov eax, [esi + edx*4]
    mov [esp + edx*4], eax
    jmp 1b
2:  call dword ptr [ebp + 8]
    lea esp, [ebp - 8]
    pop esi
    pop ebx
    pop ebp
    ret
ENDF vt_call_cdecl

# vt_call_stdcall(fn, args*, nargs) -> eax : callee removes the arguments (Windows API); args stay laid out for the call
FUNC vt_call_stdcall
    push ebp
    mov ebp, esp
    push ebx
    push esi
    mov ecx, [ebp + 16]
    mov esi, [ebp + 12]
    lea eax, [ecx*4 + 15]
    and eax, -16
    sub esp, eax
    and esp, -16
    mov edx, ecx
1:  test edx, edx
    jz 2f
    dec edx
    mov eax, [esi + edx*4]
    mov [esp + edx*4], eax
    jmp 1b
2:  call dword ptr [ebp + 8]
    lea esp, [ebp - 8]
    pop esi
    pop ebx
    pop ebp
    ret
ENDF vt_call_stdcall

# vt_call_fastcall(fn, a0, a1, args*, nstack) : a0 -> ecx, a1 -> edx, the rest on the stack (callee pops)
FUNC vt_call_fastcall
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    mov ebx, [ebp + 8]
    mov ecx, [ebp + 12]
    mov edx, [ebp + 16]
    mov esi, [ebp + 20]
    mov eax, [ebp + 24]
    push ecx
    push edx
    lea eax, [eax*4 + 15]
    and eax, -16
    sub esp, eax
    and esp, -16
    mov eax, [ebp + 24]
1:  test eax, eax
    jz 2f
    dec eax
    mov edi, [esi + eax*4]
    mov [esp + eax*4], edi
    jmp 1b
2:  mov ecx, [ebp - 16]
    mov edx, [ebp - 20]
    call ebx
    lea esp, [ebp - 12]
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret
ENDF vt_call_fastcall

# vt_enter_vetra(fn, a0, a1, a2) -> eax : isolate callee-saved registers around a seed call
FUNC vt_enter_vetra
    push ebx
    push esi
    push edi
    push ebp
    sub esp, 12
    mov eax, [esp + 36]
    mov [esp], eax
    mov eax, [esp + 40]
    mov [esp + 4], eax
    mov eax, [esp + 44]
    mov [esp + 8], eax
    call dword ptr [esp + 32]
    add esp, 12
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret
ENDF vt_enter_vetra

# vt_call_closure(closure*, arg) : closure = { fn, env } ; fn(env, arg)
FUNC vt_call_closure
    sub esp, 12
    mov eax, [esp + 16]
    mov ecx, [eax + 4]
    mov edx, [esp + 20]
    mov [esp], ecx
    mov [esp + 4], edx
    call dword ptr [eax]
    add esp, 12
    ret
ENDF vt_call_closure

# vt_call_vtable(obj*, slot, arg) : vtable[slot](obj, arg)
FUNC vt_call_vtable
    sub esp, 12
    mov eax, [esp + 16]
    mov edx, [esp + 20]
    mov ecx, [eax]
    mov ecx, [ecx + edx*4]
    mov edx, [esp + 24]
    mov [esp], eax
    mov [esp + 4], edx
    call ecx
    add esp, 12
    ret
ENDF vt_call_vtable

# vt_ctx_save(ctx*) -> 0 (1 when resumed): ctx = ebx ebp esi edi esp eip (24 bytes)
FUNC vt_ctx_save
    mov eax, [esp + 4]
    mov [eax], ebx
    mov [eax + 4], ebp
    mov [eax + 8], esi
    mov [eax + 12], edi
    lea ecx, [esp + 4]
    mov [eax + 16], ecx
    mov ecx, [esp]
    mov [eax + 20], ecx
    xor eax, eax
    ret
ENDF vt_ctx_save
# vt_ctx_restore(ctx*, value) : never returns
FUNC vt_ctx_restore
    mov ecx, [esp + 4]
    mov eax, [esp + 8]
    test eax, eax
    jnz 1f
    mov eax, 1
1:  mov ebx, [ecx]
    mov ebp, [ecx + 4]
    mov esi, [ecx + 8]
    mov edi, [ecx + 12]
    mov esp, [ecx + 16]
    jmp dword ptr [ecx + 20]
ENDF vt_ctx_restore

# vt_ctx_switch(from*, to*) : coroutine switch; ctx = ebx ebp esi edi esp (20 bytes)
FUNC vt_ctx_switch
    mov eax, [esp + 4]
    mov ecx, [esp + 8]
    mov [eax], ebx
    mov [eax + 4], ebp
    mov [eax + 8], esi
    mov [eax + 12], edi
    mov [eax + 16], esp
    mov ebx, [ecx]
    mov ebp, [ecx + 4]
    mov esi, [ecx + 8]
    mov edi, [ecx + 12]
    mov esp, [ecx + 16]
    ret
ENDF vt_ctx_switch

# vt_ctx_make(ctx*, stack_top, fn, arg) : first switch runs fn(arg) on the new stack (fn must not return)
FUNC vt_ctx_make
    mov eax, [esp + 4]
    mov ecx, [esp + 8]
    and ecx, -16
    sub ecx, 32
    lea edx, [vt_ctx_boot]
    mov [ecx], edx                  # return address of the first switch
    mov edx, [esp + 12]
    mov [eax + 8], edx              # esi = fn
    mov edx, [esp + 16]
    mov [eax + 12], edx             # edi = arg
    mov [eax + 16], ecx
    mov dword ptr [eax], 0
    mov dword ptr [eax + 4], 0
    ret
ENDF vt_ctx_make
LFUNC vt_ctx_boot
    sub esp, 12                     # esp = 16k + 4 after the switch's ret: -> 0 mod 16 after this
    mov [esp], edi
    call esi
    ud2

# vt_jit_to_interp(frame*) : spill all registers into *frame, call vt_interp_resume(frame*), reload and resume at frame->eip.
FUNC vt_jit_to_interp
    push eax
    mov eax, [esp + 8]
    mov [eax + VF_ECX], ecx
    mov [eax + VF_EDX], edx
    mov [eax + VF_EBX], ebx
    mov [eax + VF_EBP], ebp
    mov [eax + VF_ESI], esi
    mov [eax + VF_EDI], edi
    mov ecx, [esp]
    mov [eax + VF_EAX], ecx
    lea ecx, [esp + 8]
    mov [eax + VF_ESP], ecx
    mov ecx, [esp + 4]
    mov [eax + VF_EIP], ecx
    pushfd
    pop ecx
    mov [eax + VF_EFLAGS], ecx
    movups [eax + VF_XMM], xmm0
    movups [eax + VF_XMM + 16], xmm1
    movups [eax + VF_XMM + 32], xmm2
    movups [eax + VF_XMM + 48], xmm3
    movups [eax + VF_XMM + 64], xmm4
    movups [eax + VF_XMM + 80], xmm5
    movups [eax + VF_XMM + 96], xmm6
    movups [eax + VF_XMM + 112], xmm7
    sub esp, 16
    mov [esp], eax
    call vt_interp_resume
    add esp, 16
    mov eax, [esp + 8]
    jmp vt_interp_to_jit_core
ENDF vt_jit_to_interp

# vt_interp_to_jit(frame*) : load every register from *frame and jump to frame->eip
FUNC vt_interp_to_jit
    mov eax, [esp + 4]
vt_interp_to_jit_core:
    movups xmm0, [eax + VF_XMM]
    movups xmm1, [eax + VF_XMM + 16]
    movups xmm2, [eax + VF_XMM + 32]
    movups xmm3, [eax + VF_XMM + 48]
    movups xmm4, [eax + VF_XMM + 64]
    movups xmm5, [eax + VF_XMM + 80]
    movups xmm6, [eax + VF_XMM + 96]
    movups xmm7, [eax + VF_XMM + 112]
    mov esp, [eax + VF_ESP]
    sub esp, 8
    mov ecx, [eax + VF_EIP]
    mov [esp + 4], ecx
    mov ecx, [eax + VF_EFLAGS]
    mov [esp], ecx
    mov ebx, [eax + VF_EBX]
    mov ebp, [eax + VF_EBP]
    mov esi, [eax + VF_ESI]
    mov edi, [eax + VF_EDI]
    mov ecx, [eax + VF_ECX]
    mov edx, [eax + VF_EDX]
    mov eax, [eax + VF_EAX]
    popfd
    ret
ENDF vt_interp_to_jit
