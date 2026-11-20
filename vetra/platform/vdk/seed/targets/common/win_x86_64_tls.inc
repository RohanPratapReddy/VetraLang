# =============================================================================
# win_x86_64_tls.inc : thread-local block through a TlsAlloc index; fast reads go straight to TEB.TlsSlots (gs:[0x1480 + 8*index], index < 64).
# Block layout as on the other OSes: [self pointer][user slots]. State: VS_TLS = index, VS_HEAP = 1 once the index exists.
# =============================================================================
WBEGIN vt_tls_init
    mov [rsp + 0x30], rdi
    mov rax, rdi
    mov rcx, rsi
    xor eax, eax
    rep stosb
    mov rdi, [rsp + 0x30]
    mov [rdi], rdi
    lea r10, [rip + vt_state]
    cmp qword ptr [r10 + VS_HEAP], 0
    jne 1f
    WCALL W_TlsAlloc
    cmp eax, 0xffffffff
    je 9f
    lea r10, [rip + vt_state]
    mov [r10 + VS_TLS], rax
    mov qword ptr [r10 + VS_HEAP], 1
1:  lea r10, [rip + vt_state]
    mov ecx, [r10 + VS_TLS]
    mov rdx, [rsp + 0x30]
    WCALL W_TlsSetValue
    test eax, eax
    jz 9f
    xor eax, eax
    WRET
9:  mov rax, -EINVAL
    WRET
ENDW

WBEGIN vt_tls_alloc_main
    xor ecx, ecx
    mov edx, 4096
    mov r8d, 0x3000
    mov r9d, 4
    WCALL W_VirtualAlloc
    test rax, rax
    jz 9f
    mov [rsp + 0x30], rax
    mov rdi, rax
    mov esi, 4096
    call vt_tls_init
    test rax, rax
    jnz 9f
    mov rax, [rsp + 0x30]
    WRET
9:  xor eax, eax
    WRET
ENDW

FUNC vt_tls_base
    lea rcx, [rip + vt_state]
    mov ecx, [rcx + VS_TLS]
    mov rax, gs:[0x1480 + rcx*8]
    ret
FUNC vt_tls_get
    lea rcx, [rip + vt_state]
    mov ecx, [rcx + VS_TLS]
    mov rax, gs:[0x1480 + rcx*8]
    mov rax, [rax + rdi]
    ret
FUNC vt_tls_set
    lea rcx, [rip + vt_state]
    mov ecx, [rcx + VS_TLS]
    mov rax, gs:[0x1480 + rcx*8]
    mov [rax + rdi], rsi
    ret
FUNC vt_tls_addr
    lea rcx, [rip + vt_state]
    mov ecx, [rcx + VS_TLS]
    mov rax, gs:[0x1480 + rcx*8]
    add rax, rdi
    ret
