# =============================================================================
# hdr_build_x86_32.inc : template patcher and layout helpers for the i386 kits (cdecl, pure memory). The values array keeps 64-bit slots
# (same data as the 64-bit kits); 32-bit formats only use the low dword.
# vt_hdr_build(dst, values*, tmpl*, tmpl_size, patch*, npatch) -> tmpl_size
# vt_hdr_layout_elf32(values*) / vt_hdr_layout_pe32(values*) : outputs from the HF_IN_* inputs.
# =============================================================================
FUNC vt_hdr_build
    push ebx
    push esi
    push edi
    push ebp
    mov edi, [esp + 20]
    mov esi, [esp + 28]
    mov ecx, [esp + 32]
    rep movsb
    mov ebx, [esp + 20]
    mov ebp, [esp + 24]
    mov esi, [esp + 36]
    mov edx, [esp + 40]
1:  test edx, edx
    jz 3f
    mov edi, [esi]
    movzx eax, word ptr [esi + 6]
    mov ecx, [ebp + eax*8 + 4]
    mov eax, [ebp + eax*8]
    add [ebx + edi], eax
    cmp word ptr [esi + 4], 8
    jne 2f
    adc [ebx + edi + 4], ecx
2:  add esi, 8
    dec edx
    jmp 1b
3:  mov eax, [esp + 32]
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret
ENDF vt_hdr_build

.macro LV reg, idx
    mov \reg, [ecx + (\idx)*8]
.endm
.macro SV idx, reg
    mov [ecx + (\idx)*8], \reg
    mov dword ptr [ecx + (\idx)*8 + 4], 0
.endm
.macro ALIGN_UP reg, boundary
    add \reg, \boundary - 1
    and \reg, -\boundary
.endm

FUNC vt_hdr_layout_elf32
    mov ecx, [esp + 4]
    LV eax, HF_IN_ENTRY_OFF
    add eax, ELF32_BASE + 0x1000
    SV ELF_F_ENTRY, eax
    LV eax, HF_IN_TEXT_SIZE
    add eax, 0x1000
    SV ELF_F_TEXT_FILESZ, eax
    ALIGN_UP eax, 0x1000
    SV ELF_F_DATA_OFF, eax
    add eax, ELF32_BASE
    SV ELF_F_DATA_VADDR, eax
    LV eax, HF_IN_DATA_SIZE
    SV ELF_F_DATA_FILESZ, eax
    LV edx, HF_IN_BSS_SIZE
    add eax, edx
    SV ELF_F_DATA_MEMSZ, eax
    xor eax, eax
    ret
ENDF vt_hdr_layout_elf32

FUNC vt_hdr_layout_pe32
    push ebx
    push esi
    mov ecx, [esp + 12]
    LV eax, HF_IN_TEXT_SIZE
    SV PE_F_TEXT_VSIZE, eax
    mov ebx, eax
    ALIGN_UP ebx, 0x200
    SV PE_F_TEXT_RAWSIZE, ebx
    SV PE_F_SIZE_OF_CODE, ebx
    LV edx, HF_IN_ENTRY_OFF
    add edx, 0x1000
    SV PE_F_ENTRY_RVA, edx
    mov esi, eax
    ALIGN_UP esi, 0x1000
    add esi, 0x1000                 # .data rva
    SV PE_F_DATA_RVA, esi
    LV edx, HF_IN_DATA_SIZE
    LV eax, HF_IN_BSS_SIZE
    add eax, edx
    SV PE_F_DATA_VSIZE, eax
    ALIGN_UP eax, 0x1000
    add eax, esi                    # .idata rva
    SV PE_F_IDATA_RVA, eax
    push eax
    mov eax, edx
    ALIGN_UP eax, 0x200
    SV PE_F_DATA_RAWSIZE, eax
    lea edx, [ebx + 0x200]
    SV PE_F_DATA_RAWPTR, edx
    add edx, eax
    SV PE_F_IDATA_RAWPTR, edx
    mov esi, eax                    # data raw size
    LV eax, HF_IN_IDATA_SIZE
    SV PE_F_IDATA_VSIZE, eax
    mov edx, eax
    ALIGN_UP edx, 0x200
    SV PE_F_IDATA_RAWSIZE, edx
    add esi, edx
    SV PE_F_SIZE_OF_INIT, esi
    ALIGN_UP eax, 0x1000
    pop edx
    add eax, edx
    SV PE_F_SIZE_OF_IMAGE, eax
    xor eax, eax
    pop esi
    pop ebx
    ret
ENDF vt_hdr_layout_pe32

# vt_pe_imports_build32(dst, values*, idata_rva, dll_name*, names**, count) -> bytes ; PE32 thunks are 4 bytes
FUNC vt_pe_imports_build32
    push ebx
    push esi
    push edi
    push ebp
    sub esp, 16
    mov edi, [esp + 36]
    mov eax, [esp + 56]
    inc eax
    shl eax, 2                      # bytes of one thunk table
    mov [esp], eax
    mov ebx, [esp + 44]             # rva of the block
    lea edx, [ebx + 40]             # ILT rva
    mov [esp + 8], edx
    lea esi, [edx + eax]            # IAT rva
    mov [esp + 4], esi
    lea ecx, [eax*2 + 40]
    xor eax, eax
    rep stosb
    mov edi, [esp + 36]
    mov eax, [esp]
    mov edx, [esp + 8]
    mov [edi], edx                  # OriginalFirstThunk
    mov [edi + 16], esi             # FirstThunk
    mov ebp, [esp + 40]
    mov [ebp + PE_F_IMPORT_RVA*8], ebx
    mov dword ptr [ebp + PE_F_IMPORT_RVA*8 + 4], 0
    mov dword ptr [ebp + PE_F_IMPORT_SIZE*8], 40
    mov dword ptr [ebp + PE_F_IMPORT_SIZE*8 + 4], 0
    mov [ebp + PE_F_IAT_RVA*8], esi
    mov dword ptr [ebp + PE_F_IAT_RVA*8 + 4], 0
    mov [ebp + PE_F_IAT_SIZE*8], eax
    mov dword ptr [ebp + PE_F_IAT_SIZE*8 + 4], 0
    mov ecx, esi
    add ecx, eax
    sub ecx, ebx                    # offset of the first hint/name record
    xor edx, edx
1:  cmp edx, [esp + 56]
    jae 4f
    lea eax, [ebx + ecx]            # rva of this record
    mov ebp, edx
    shl ebp, 2
    mov esi, [esp + 8]
    sub esi, ebx
    add esi, ebp
    mov [edi + esi], eax            # ILT[i]
    mov esi, [esp + 4]
    sub esi, ebx
    add esi, ebp
    mov [edi + esi], eax            # IAT[i]
    mov word ptr [edi + ecx], 0
    add ecx, 2
    mov esi, [esp + 52]
    mov esi, [esi + edx*4]
2:  mov al, [esi]
    mov [edi + ecx], al
    inc esi
    inc ecx
    test al, al
    jnz 2b
    test ecx, 1
    jz 3f
    mov byte ptr [edi + ecx], 0
    inc ecx
3:  inc edx
    jmp 1b
4:  lea eax, [ebx + ecx]
    mov [edi + 12], eax             # descriptor Name
    mov esi, [esp + 48]
5:  mov al, [esi]
    mov [edi + ecx], al
    inc esi
    inc ecx
    test al, al
    jnz 5b
    mov eax, ecx
    add esp, 16
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret
ENDF vt_pe_imports_build32
