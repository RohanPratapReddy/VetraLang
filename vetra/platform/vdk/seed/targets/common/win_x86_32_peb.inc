# =============================================================================
# win_x86_32_peb.inc : i386 Windows loader-free API discovery (PE32). PEB = fs:[0x30]; Ldr = +0x0c; InMemoryOrderModuleList = +0x14;
# list link -> DllBase +0x10, BaseDllName Length +0x24 / Buffer +0x28. Export directory = NT headers + 0x78. Same hash as the 64-bit kit.
# WOW64: a 32-bit process on 64-bit Windows runs the same code; ntdll/kernel32 here are the 32-bit copies and system calls go through the
# WOW64 thunk (fs:[0xc0] Wow32Reserved) inside ntdll: this kit never issues int 2eh / sysenter itself.
# =============================================================================
.include "common/win_x86_32_macros.inc"
.set WAPI_EMIT, 1
.pushsection .vtwapi, "dr"
.balign 4
.globl vt_win_api_tab
vt_win_api_tab:
.popsection
.include "common/win_x86_32_api_list.inc"
VAR vt_win_slots, 4*64, 16

# vt_win_find_module(hash) -> DllBase or 0
FUNC vt_win_find_module
    push ebx
    push esi
    push edi
    mov edi, [esp + 16]
    mov eax, fs:[0x30]
    mov eax, [eax + 0x0c]
    lea edx, [eax + 0x14]
    mov ecx, [edx]
1:  cmp ecx, edx
    je 5f
    movzx ebx, word ptr [ecx + 0x24]
    mov esi, [ecx + 0x28]
    mov eax, 0x811c9dc5
    push edx
    xor edx, edx
2:  cmp edx, ebx
    jae 3f
    movzx ebx, byte ptr [esi + edx]
    or ebx, 0x20
    xor eax, ebx
    imul eax, eax, 0x01000193
    movzx ebx, word ptr [ecx + 0x24]
    add edx, 2
    jmp 2b
3:  pop edx
    cmp eax, edi
    je 4f
    mov ecx, [ecx]
    jmp 1b
4:  mov eax, [ecx + 0x10]
    jmp 6f
5:  xor eax, eax
6:  pop edi
    pop esi
    pop ebx
    ret
ENDF vt_win_find_module

# vt_win_find_export(base, hash) -> address or 0 (forwarders followed)
FUNC vt_win_find_export
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 24                     # [ebp-16] names, [ebp-20] ordinals, [ebp-24] functions, [ebp-28] dir rva, [ebp-32] dir size, [ebp-36] count
    mov ebx, [ebp + 8]
    mov eax, [ebx + 0x3c]
    add eax, ebx
    mov edx, [eax + 0x78]
    test edx, edx
    jz 9f
    mov ecx, [eax + 0x7c]
    mov [ebp - 28], edx
    mov [ebp - 32], ecx
    lea esi, [ebx + edx]
    mov eax, [esi + 0x20]
    add eax, ebx
    mov [ebp - 16], eax
    mov eax, [esi + 0x24]
    add eax, ebx
    mov [ebp - 20], eax
    mov eax, [esi + 0x1c]
    add eax, ebx
    mov [ebp - 24], eax
    mov eax, [esi + 0x18]
    mov [ebp - 36], eax
    xor ecx, ecx
1:  cmp ecx, [ebp - 36]
    jae 9f
    mov eax, [ebp - 16]
    mov esi, [eax + ecx*4]
    add esi, ebx
    mov eax, 0x811c9dc5
2:  movzx edx, byte ptr [esi]
    test edx, edx
    jz 3f
    or edx, 0x20
    xor eax, edx
    imul eax, eax, 0x01000193
    inc esi
    jmp 2b
3:  cmp eax, [ebp + 12]
    je 4f
    inc ecx
    jmp 1b
4:  mov eax, [ebp - 20]
    movzx eax, word ptr [eax + ecx*2]
    mov edx, [ebp - 24]
    mov eax, [edx + eax*4]          # function rva
    mov edx, [ebp - 28]
    cmp eax, edx
    jb 8f
    add edx, [ebp - 32]
    cmp eax, edx
    jae 8f
    lea esi, [ebx + eax]            # forwarder "DLL.Function"
    mov edi, 0x811c9dc5
5:  movzx eax, byte ptr [esi]
    cmp al, '.'
    je 6f
    test al, al
    jz 9f
    or eax, 0x20
    xor edi, eax
    imul edi, edi, 0x01000193
    inc esi
    jmp 5b
6:  inc esi
    .irp ch, 0x2e, 0x64, 0x6c, 0x6c
    xor edi, \ch | 0x20
    imul edi, edi, 0x01000193
    .endr
    mov eax, 0x811c9dc5
7:  movzx edx, byte ptr [esi]
    test edx, edx
    jz 10f
    or edx, 0x20
    xor eax, edx
    imul eax, eax, 0x01000193
    inc esi
    jmp 7b
10: push eax
    push edi
    call vt_win_find_module
    add esp, 4
    pop edx
    test eax, eax
    jz 9f
    push edx
    push eax
    call vt_win_find_export
    add esp, 8
    jmp 11f
8:  add eax, ebx
    jmp 11f
9:  xor eax, eax
11: add esp, 24
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret
ENDF vt_win_find_export

# vt_win_resolve_all() : fill every empty slot whose module is loaded (idempotent)
FUNC vt_win_resolve_all
    push ebx
    push esi
    push edi
    xor ebx, ebx
1:  cmp ebx, W_COUNT
    jae 3f
    cmp dword ptr [vt_win_slots + ebx*4], 0
    jne 2f
    mov edi, offset vt_win_api_tab
    push dword ptr [edi + ebx*8]
    call vt_win_find_module
    add esp, 4
    test eax, eax
    jz 2f
    push dword ptr [edi + ebx*8 + 4]
    push eax
    call vt_win_find_export
    add esp, 8
    mov [vt_win_slots + ebx*4], eax
2:  inc ebx
    jmp 1b
3:  pop edi
    pop esi
    pop ebx
    ret
ENDF vt_win_resolve_all
