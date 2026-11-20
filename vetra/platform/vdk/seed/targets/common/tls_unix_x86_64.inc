# =============================================================================
# tls_unix_x86_64.inc : thread pointer access. ELF systems use fs (fs:[0] = self pointer, System V TLS variant II style block owned by the seed);
# macOS uses gs (gs:[0] = self pointer, same slot-0 convention as pthread TSD). The block layout is [self][user slots...].
# =============================================================================
# vt_tls_init(block, size) : zero the block, store the self pointer, install the thread pointer. Returns 0 / -errno.
FUNC vt_tls_init
    push rbx
    mov rbx, rdi
    mov rcx, rsi
    xor eax, eax
    rep stosb
    mov [rbx], rbx
    mov rdi, rbx
    pop rbx
    jmp vt_sys_set_tls
ENDF vt_tls_init

# vt_tls_alloc_main() -> block (a 4096-byte private mapping already installed) or 0
FUNC vt_tls_alloc_main
    push rbx
    xor edi, edi
    mov esi, 4096
    mov edx, PROT_RW
    mov ecx, MAP_PRIVATE | MAP_ANON
    mov r8, -1
    xor r9d, r9d
    call vt_sys_mmap
    cmp rax, -4095
    jae 1f
    mov rbx, rax
    mov rdi, rax
    mov esi, 4096
    call vt_tls_init
    test rax, rax
    jnz 1f
    mov rax, rbx
    pop rbx
    ret
1:  xor eax, eax
    pop rbx
    ret
ENDF vt_tls_alloc_main

# vt_tls_base() -> thread pointer ; vt_tls_get(offset) -> qword ; vt_tls_set(offset, value)
FUNC vt_tls_base
.ifdef OS_MACOS
    mov rax, gs:[0]
.else
    mov rax, fs:[0]
.endif
    ret
FUNC vt_tls_get
.ifdef OS_MACOS
    mov rax, gs:[rdi]
.else
    mov rax, fs:[rdi]
.endif
    ret
FUNC vt_tls_set
.ifdef OS_MACOS
    mov gs:[rdi], rsi
.else
    mov fs:[rdi], rsi
.endif
    ret
# vt_tls_addr(offset) -> address of the slot (lea cannot take a segment base, so add the self pointer)
FUNC vt_tls_addr
.ifdef OS_MACOS
    add rdi, gs:[0]
.else
    add rdi, fs:[0]
.endif
    mov rax, rdi
    ret
