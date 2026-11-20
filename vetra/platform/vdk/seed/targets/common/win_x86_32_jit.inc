# win_x86_32_jit.inc : code cache on i386 Windows: VirtualAlloc RW, VirtualProtect flips, FlushInstructionCache(-1 = current process).
FUNC vt_jit_alloc
    push 4
    push 0x3000
    push dword ptr [esp + 12]
    push 0
    WCALL W_VirtualAlloc
    test eax, eax
    jnz 1f
    mov eax, -ENOMEM
1:  ret
FUNC vt_jit_free
    push 0x8000
    push 0
    push dword ptr [esp + 12]
    WCALL W_VirtualFree
    xor eax, eax
    ret
FUNC vt_jit_write_begin
    sub esp, 4
    mov eax, esp
    push eax
    push 4
    push dword ptr [esp + 20]
    push dword ptr [esp + 20]
    WCALL W_VirtualProtect
    add esp, 4
    test eax, eax
    jz 1f
    xor eax, eax
    ret
1:  mov eax, -EINVAL
    ret
FUNC vt_jit_write_end
    sub esp, 4
    mov eax, esp
    push eax
    push 0x20
    push dword ptr [esp + 20]
    push dword ptr [esp + 20]
    WCALL W_VirtualProtect
    add esp, 4
    test eax, eax
    jz 1f
    push dword ptr [esp + 8]
    push dword ptr [esp + 8]
    push -1
    WCALL W_FlushInstructionCache
    xor eax, eax
    ret
1:  mov eax, -EINVAL
    ret
.set VJ_BASE, 0
.set VJ_SIZE, 4
.set VJ_USED, 8
FUNC vt_jit_icache_flush
    push ebx
    xor eax, eax
    cpuid
    xor eax, eax
    pop ebx
    ret
.set VJ_BASE, 0
.set VJ_SIZE, 4
.set VJ_USED, 8
FUNC vt_jit_cache_init
    mov eax, [esp + 4]
    mov ecx, [esp + 8]
    mov [eax + VJ_BASE], ecx
    mov ecx, [esp + 12]
    mov [eax + VJ_SIZE], ecx
    mov dword ptr [eax + VJ_USED], 0
    ret
FUNC vt_jit_cache_alloc
    mov ecx, [esp + 4]
    mov eax, [ecx + VJ_USED]
    mov edx, [esp + 12]
    dec edx
    add eax, edx
    not edx
    and eax, edx
    mov edx, eax
    add edx, [esp + 8]
    cmp edx, [ecx + VJ_SIZE]
    ja 1f
    mov [ecx + VJ_USED], edx
    add eax, [ecx + VJ_BASE]
    ret
1:  xor eax, eax
    ret
FUNC vt_jit_patch_rel32
    mov ecx, [esp + 4]
    mov eax, [esp + 8]
    lea edx, [ecx + 4]
    sub eax, edx
    mov [ecx], eax
    xor eax, eax
    ret
FUNC vt_jit_patch_jmp5
    mov ecx, [esp + 4]
    mov byte ptr [ecx], 0xcc
    lock or dword ptr [esp], 0
    mov eax, [esp + 8]
    lea edx, [ecx + 5]
    sub eax, edx
    mov [ecx + 1], eax
    lock or dword ptr [esp], 0
    mov byte ptr [ecx], 0xe9
    xor eax, eax
    ret
