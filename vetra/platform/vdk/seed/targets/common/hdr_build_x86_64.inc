# =============================================================================
# hdr_build_x86_64.inc : template patcher, layout helpers and the PE import-table builder (SysV x86_64, no OS calls: pure memory).
# vt_hdr_build(dst, values*, tmpl*, tmpl_size, patch*, npatch) -> tmpl_size    copies the template and applies the patch table.
# vt_hdr_layout_elf64 / vt_hdr_layout_pe64 / vt_hdr_layout_macho64 (values*) : fill the output fields from the HF_IN_* input slots.
# vt_pe_imports_build(dst, values*, idata_rva, dll_name*, names**, count, is64) -> bytes written (set values IMPORT/IAT fields).
# =============================================================================
FUNC vt_hdr_build
    push rbx
    mov rbx, rdi                    # dst
    mov r10, rsi                    # values
    mov rsi, rdx                    # template
    mov rdx, rcx                    # size (returned)
    rep movsb
    mov rax, rdx
1:  test r9, r9
    jz 3f
    mov edi, [r8]                   # offset
    movzx ecx, word ptr [r8 + 4]    # width
    movzx esi, word ptr [r8 + 6]    # field
    mov rsi, [r10 + rsi*8]
    cmp ecx, 8
    jne 2f
    add [rbx + rdi], rsi
    jmp 4f
2:  add [rbx + rdi], esi
4:  add r8, 8
    dec r9
    jmp 1b
3:  pop rbx
    ret
ENDF vt_hdr_build

.macro ALIGN_UP reg, boundary
    add \reg, \boundary - 1
    and \reg, -\boundary
.endm

# ELF64: headers occupy the first page; code at 0x1000.
FUNC vt_hdr_layout_elf64
    mov rax, [rdi + HF_IN_TEXT_SIZE*8]
    mov rcx, [rdi + HF_IN_ENTRY_OFF*8]
    add rcx, ELF_BASE + 0x1000
    mov [rdi + ELF_F_ENTRY*8], rcx
    lea rcx, [rax + 0x1000]
    mov [rdi + ELF_F_TEXT_FILESZ*8], rcx
    ALIGN_UP rcx, 0x1000
    mov [rdi + ELF_F_DATA_OFF*8], rcx
    mov rdx, ELF_BASE
    add rdx, rcx
    mov [rdi + ELF_F_DATA_VADDR*8], rdx
    mov rax, [rdi + HF_IN_DATA_SIZE*8]
    mov [rdi + ELF_F_DATA_FILESZ*8], rax
    add rax, [rdi + HF_IN_BSS_SIZE*8]
    mov [rdi + ELF_F_DATA_MEMSZ*8], rax
    xor eax, eax
    ret
ENDF vt_hdr_layout_elf64

# PE32+: headers 0x200 raw; .text rva 0x1000; .data and .idata follow, section alignment 0x1000, file alignment 0x200.
FUNC vt_hdr_layout_pe64
    push rbx
    mov rax, [rdi + HF_IN_TEXT_SIZE*8]
    mov [rdi + PE_F_TEXT_VSIZE*8], rax
    mov rbx, rax
    ALIGN_UP rbx, 0x200                     # text raw size
    mov [rdi + PE_F_TEXT_RAWSIZE*8], rbx
    mov [rdi + PE_F_SIZE_OF_CODE*8], rbx
    mov rcx, [rdi + HF_IN_ENTRY_OFF*8]
    add rcx, 0x1000
    mov [rdi + PE_F_ENTRY_RVA*8], rcx
    mov rcx, rax
    ALIGN_UP rcx, 0x1000
    add rcx, 0x1000                         # .data rva
    mov [rdi + PE_F_DATA_RVA*8], rcx
    mov rdx, [rdi + HF_IN_DATA_SIZE*8]
    add rdx, [rdi + HF_IN_BSS_SIZE*8]
    mov [rdi + PE_F_DATA_VSIZE*8], rdx
    ALIGN_UP rdx, 0x1000
    add rdx, rcx                            # .idata rva
    mov [rdi + PE_F_IDATA_RVA*8], rdx
    mov rax, [rdi + HF_IN_DATA_SIZE*8]
    ALIGN_UP rax, 0x200
    mov [rdi + PE_F_DATA_RAWSIZE*8], rax
    lea rsi, [rbx + 0x200]
    mov [rdi + PE_F_DATA_RAWPTR*8], rsi     # data raw pointer
    add rsi, rax
    mov [rdi + PE_F_IDATA_RAWPTR*8], rsi
    mov r8, [rdi + HF_IN_IDATA_SIZE*8]
    mov [rdi + PE_F_IDATA_VSIZE*8], r8
    mov r9, r8
    ALIGN_UP r9, 0x200
    mov [rdi + PE_F_IDATA_RAWSIZE*8], r9
    add rax, r9
    mov [rdi + PE_F_SIZE_OF_INIT*8], rax
    mov rax, r8
    ALIGN_UP rax, 0x1000
    add rax, rdx
    mov [rdi + PE_F_SIZE_OF_IMAGE*8], rax
    xor eax, eax
    pop rbx
    ret
ENDF vt_hdr_layout_pe64

# Mach-O x86_64: __TEXT = header page + code (page rounded), __DATA after it.
FUNC vt_hdr_layout_macho64
    mov rax, [rdi + HF_IN_TEXT_SIZE*8]
    mov rcx, [rdi + HF_IN_ENTRY_OFF*8]
    mov rdx, MO_BASE + 0x1000
    add rcx, rdx
    mov [rdi + MO_F_ENTRY*8], rcx
    mov [rdi + MO_F_TEXT_SECT_ADDR*8], rdx
    mov [rdi + MO_F_TEXT_SECT_SIZE*8], rax
    mov qword ptr [rdi + MO_F_TEXT_SECT_OFF*8], 0x1000
    add rax, 0x1000
    ALIGN_UP rax, 0x1000
    mov [rdi + MO_F_TEXT_VMSIZE*8], rax
    mov [rdi + MO_F_TEXT_FILESIZE*8], rax
    mov [rdi + MO_F_DATA_FILEOFF*8], rax
    mov [rdi + MO_F_DATA_SECT_OFF*8], rax
    mov rcx, MO_BASE
    add rcx, rax
    mov [rdi + MO_F_DATA_VMADDR*8], rcx
    mov [rdi + MO_F_DATA_SECT_ADDR*8], rcx
    mov rax, [rdi + HF_IN_DATA_SIZE*8]
    mov [rdi + MO_F_DATA_SECT_SIZE*8], rax
    mov rdx, rax
    ALIGN_UP rdx, 0x1000
    mov [rdi + MO_F_DATA_FILESIZE*8], rdx
    add rax, [rdi + HF_IN_BSS_SIZE*8]
    ALIGN_UP rax, 0x1000
    mov [rdi + MO_F_DATA_VMSIZE*8], rax
    xor eax, eax
    ret
ENDF vt_hdr_layout_macho64

# vt_pe_imports_build(dst, values*, idata_rva, dll_name*, names**, count, is64) -> bytes
# Layout at idata_rva: [descriptor, null descriptor (40)][ILT (count+1 thunks)][IAT (same)][hint/name records][dll name].
FUNC vt_pe_imports_build
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                    # dst
    mov r13, rsi                    # values
    mov r14, rdx                    # rva
    mov r15, r9                     # count
    mov rbx, rcx                    # dll name
    mov r10, r8                     # names
    mov r11d, 8                     # thunk size
    cmp qword ptr [rsp + 48], 0     # is64 (7th argument on the stack, above 5 pushes and the return address)
    jne 1f
    mov r11d, 4
1:  mov rax, r15
    inc rax
    imul rax, r11                   # table bytes (ILT == IAT size)
    lea rsi, [r14 + 40]             # ILT rva
    lea rdi, [rsi + rax]            # IAT rva
    lea r8, [rdi + rax]             # first hint/name rva
    # zero the descriptor area + tables
    push rdi
    push rsi
    push rax
    mov rdi, r12
    lea rcx, [rax*2 + 40]
    xor eax, eax
    rep stosb
    pop rax
    pop rsi
    pop rdi
    # import descriptor: OriginalFirstThunk, TimeDateStamp, ForwarderChain, Name, FirstThunk
    mov [r12], esi
    mov [r12 + 16], edi
    mov [r13 + PE_F_IMPORT_RVA*8], r14
    mov qword ptr [r13 + PE_F_IMPORT_SIZE*8], 40
    mov [r13 + PE_F_IAT_RVA*8], rdi
    mov [r13 + PE_F_IAT_SIZE*8], rax
    # hint/name records
    mov rcx, r8
    sub rcx, r14                    # current offset inside the block
    xor edx, edx                    # index
2:  cmp rdx, r15
    jae 4f
    mov rax, r14
    add rax, rcx                    # rva of this record
    mov r9, rdx
    imul r9, r11
    mov [r12 + 40 + r9], eax        # ILT[i]
    lea r9, [r9 + rdi]
    sub r9, r14
    mov [r12 + r9], eax             # IAT[i]
    mov word ptr [r12 + rcx], 0     # hint
    add rcx, 2
    mov r9, [r10 + rdx*8]
3:  mov al, [r9]
    mov [r12 + rcx], al
    inc r9
    inc rcx
    test al, al
    jnz 3b
    test rcx, 1
    jz 5f
    mov byte ptr [r12 + rcx], 0     # pad to even
    inc rcx
5:  inc rdx
    jmp 2b
4:  mov rax, r14
    add rax, rcx
    mov [r12 + 12], eax             # descriptor Name
    mov r9, rbx
6:  mov al, [r9]
    mov [r12 + rcx], al
    inc r9
    inc rcx
    test al, al
    jnz 6b
    mov rax, rcx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
ENDF vt_pe_imports_build
