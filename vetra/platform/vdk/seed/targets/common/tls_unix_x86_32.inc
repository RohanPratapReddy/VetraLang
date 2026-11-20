# tls_unix_x86_32.inc : thread pointer on i386 = gs (Linux: set_thread_area GDT entry; FreeBSD: sysarch I386_SET_GSBASE). gs:[0] = self pointer.
FUNC vt_tls_init
    push edi
    mov edi, [esp + 8]
    mov ecx, [esp + 12]
    xor eax, eax
    rep stosb
    mov edi, [esp + 8]
    mov [edi], edi
    push edi
    call vt_sys_set_tls
    add esp, 4
    pop edi
    ret
FUNC vt_tls_alloc_main
    push ebx
    sub esp, 8
    CALL6 vt_sys_mmap, 0, 4096, PROT_RW, "MAP_PRIVATE | MAP_ANON", -1, 0
    cmp eax, -4095
    jae 1f
    mov ebx, eax
    CALL2 vt_tls_init, ebx, 4096
    test eax, eax
    jnz 1f
    mov eax, ebx
    add esp, 8
    pop ebx
    ret
1:  xor eax, eax
    add esp, 8
    pop ebx
    ret
FUNC vt_tls_base
    mov eax, gs:[0]
    ret
FUNC vt_tls_get
    mov ecx, [esp + 4]
    mov eax, gs:[ecx]
    ret
FUNC vt_tls_set
    mov ecx, [esp + 4]
    mov eax, [esp + 8]
    mov gs:[ecx], eax
    ret
FUNC vt_tls_addr
    mov eax, gs:[0]
    add eax, [esp + 4]
    ret
