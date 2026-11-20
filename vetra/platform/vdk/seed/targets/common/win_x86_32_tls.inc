# win_x86_32_tls.inc : thread block through TlsAlloc; fast read from TEB.TlsSlots (fs:[0xe10 + 4*index], index < 64). VS_TLS = index, VS_HEAP = 1 once allocated.
FUNC vt_tls_init
    push edi
    mov edi, [esp + 8]
    mov ecx, [esp + 12]
    xor eax, eax
    rep stosb
    mov edi, [esp + 8]
    mov [edi], edi
    cmp dword ptr [vt_state + VS_HEAP], 0
    jne 1f
    WCALL W_TlsAlloc
    cmp eax, 0xffffffff
    je 9f
    mov [vt_state + VS_TLS], eax
    mov dword ptr [vt_state + VS_HEAP], 1
1:  push edi
    push dword ptr [vt_state + VS_TLS]
    WCALL W_TlsSetValue
    test eax, eax
    jz 9f
    xor eax, eax
    pop edi
    ret
9:  mov eax, -EINVAL
    pop edi
    ret
FUNC vt_tls_alloc_main
    push 4
    push 0x3000
    push 4096
    push 0
    WCALL W_VirtualAlloc
    test eax, eax
    jz 9f
    push eax
    push 4096
    push eax
    call vt_tls_init
    add esp, 8
    mov ecx, eax
    pop eax
    test ecx, ecx
    jnz 9f
    ret
9:  xor eax, eax
    ret
FUNC vt_tls_base
    mov ecx, [vt_state + VS_TLS]
    mov eax, fs:[0xe10 + ecx*4]
    ret
FUNC vt_tls_get
    mov ecx, [vt_state + VS_TLS]
    mov eax, fs:[0xe10 + ecx*4]
    mov ecx, [esp + 4]
    mov eax, [eax + ecx]
    ret
FUNC vt_tls_set
    mov ecx, [vt_state + VS_TLS]
    mov eax, fs:[0xe10 + ecx*4]
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    mov [eax + ecx], edx
    ret
FUNC vt_tls_addr
    mov ecx, [vt_state + VS_TLS]
    mov eax, fs:[0xe10 + ecx*4]
    add eax, [esp + 4]
    ret
