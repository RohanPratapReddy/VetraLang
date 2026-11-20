# =============================================================================
# win_x86_64_peb.inc : Windows x64 loader-free API discovery. No import table, no libc: the module list is read from the PEB, exports are
# resolved by case-insensitive FNV-1a 32 hash (low 8 bits of each UTF-16 / ASCII char OR 0x20), forwarded exports are followed.
# PEB = gs:[0x60]; PEB.Ldr = +0x18; Ldr.InMemoryOrderModuleList = +0x20; entry link -> DllBase +0x20, BaseDllName +0x48 (Length) / +0x50 (Buffer).
# API table: WAPI name, module appends {module hash, name hash} to section .vtwapi; W_<name> is its slot index in vt_win_slots.
# =============================================================================

.include "common/win_x86_64_macros.inc"
.set WAPI_EMIT, 1
.pushsection .vtwapi, "dr"
.balign 8
.globl vt_win_api_tab
vt_win_api_tab:
.popsection
.include "common/win_x86_64_api_list.inc"

VAR vt_win_slots, 8*128, 16

# vt_win_find_module(hash) -> DllBase or 0
FUNC vt_win_find_module
    mov rax, gs:[0x60]
    mov rax, [rax + 0x18]
    lea rdx, [rax + 0x20]
    mov rcx, [rdx]
1:  cmp rcx, rdx
    je 5f
    movzx r8d, word ptr [rcx + 0x48]
    mov r9, [rcx + 0x50]
    mov eax, 0x811c9dc5
    xor r10d, r10d
2:  cmp r10d, r8d
    jae 3f
    movzx esi, byte ptr [r9 + r10]
    or esi, 0x20
    xor eax, esi
    imul eax, eax, 0x01000193
    add r10d, 2
    jmp 2b
3:  cmp eax, edi
    je 4f
    mov rcx, [rcx]
    jmp 1b
4:  mov rax, [rcx + 0x20]
    ret
5:  xor eax, eax
    ret
ENDF vt_win_find_module

# vt_win_find_export(base, hash) -> address or 0 (PE32+ export directory, forwarders followed through vt_win_find_module)
FUNC vt_win_find_export
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13d, esi
    mov eax, [r12 + 0x3c]
    add rax, r12
    mov edx, [rax + 0x88]
    test edx, edx
    jz 9f
    mov r14d, [rax + 0x8c]
    lea rbx, [r12 + rdx]
    mov r15d, [rbx + 0x18]
    mov eax, [rbx + 0x20]
    lea r8, [r12 + rax]
    mov eax, [rbx + 0x24]
    lea r9, [r12 + rax]
    mov eax, [rbx + 0x1c]
    lea r10, [r12 + rax]
    xor ecx, ecx
1:  cmp ecx, r15d
    jae 9f
    mov eax, [r8 + rcx*4]
    lea rsi, [r12 + rax]
    mov eax, 0x811c9dc5
2:  movzx edx, byte ptr [rsi]
    test edx, edx
    jz 3f
    or edx, 0x20
    xor eax, edx
    imul eax, eax, 0x01000193
    inc rsi
    jmp 2b
3:  cmp eax, r13d
    je 4f
    inc ecx
    jmp 1b
4:  movzx eax, word ptr [r9 + rcx*2]
    mov eax, [r10 + rax*4]
    mov rdx, rbx
    sub rdx, r12                    # export directory rva
    cmp rax, rdx
    jb 8f
    lea rcx, [rdx + r14]
    cmp rax, rcx
    jae 8f
    lea rsi, [r12 + rax]            # forwarder "DLL.Function"
    mov edi, 0x811c9dc5
5:  movzx eax, byte ptr [rsi]
    cmp al, '.'
    je 6f
    test al, al
    jz 9f
    or eax, 0x20
    xor edi, eax
    imul edi, edi, 0x01000193
    inc rsi
    jmp 5b
6:  inc rsi
    .irp ch, 0x2e, 0x64, 0x6c, 0x6c      # ".dll"
    xor edi, \ch | 0x20
    imul edi, edi, 0x01000193
    .endr
    mov eax, 0x811c9dc5
7:  movzx edx, byte ptr [rsi]
    test edx, edx
    jz 10f
    or edx, 0x20
    xor eax, edx
    imul eax, eax, 0x01000193
    inc rsi
    jmp 7b
10: mov r13d, eax
    call vt_win_find_module
    test rax, rax
    jz 9f
    mov rdi, rax
    mov esi, r13d
    call vt_win_find_export
    jmp 11f
8:  add rax, r12
    jmp 11f
9:  xor eax, eax
11: pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
ENDF vt_win_find_export

# vt_win_resolve_all() : fill every empty slot whose module is loaded (idempotent; called again after LoadLibrary of a lazy module).
FUNC vt_win_resolve_all
    push rbx
    push r12
    push r13
    lea r12, [rip + vt_win_api_tab]
    lea r13, [rip + vt_win_slots]
    xor ebx, ebx
1:  cmp ebx, W_COUNT
    jae 3f
    cmp qword ptr [r13 + rbx*8], 0
    jne 2f
    mov edi, [r12 + rbx*8]
    call vt_win_find_module
    test rax, rax
    jz 2f
    mov rdi, rax
    mov esi, [r12 + rbx*8 + 4]
    call vt_win_find_export
    mov [r13 + rbx*8], rax
2:  inc ebx
    jmp 1b
3:  pop r13
    pop r12
    pop rbx
    ret
ENDF vt_win_resolve_all
