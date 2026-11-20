# jit_unix_x86_32.inc : code cache on i386 (Linux / Android / FreeBSD): mmap RW, flip with mprotect RW <-> RX, serialising cpuid after the flip.
FUNC vt_jit_alloc
    mov eax, [esp + 4]
    add eax, 4095
    and eax, -4096
    CALL6 vt_sys_mmap, 0, eax, PROT_RW, "MAP_PRIVATE | MAP_ANON", -1, 0
    ret
FUNC vt_jit_free
    jmp vt_sys_munmap
FUNC vt_jit_write_begin
    mov eax, [esp + 4]
    mov ecx, [esp + 8]
    CALL3 vt_sys_mprotect, eax, ecx, PROT_RW
    ret
FUNC vt_jit_write_end
    mov eax, [esp + 4]
    mov ecx, [esp + 8]
    CALL3 vt_sys_mprotect, eax, ecx, "PROT_READ | PROT_EXEC"
    test eax, eax
    jnz 1f
    jmp vt_jit_icache_flush
1:  ret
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
