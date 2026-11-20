// =============================================================================
// hdr_build_aarch64.inc : template patcher, layout helpers and the PE import-table builder (AAPCS64, no OS calls: pure memory).
// vt_hdr_build(dst, values*, tmpl*, tmpl_size, patch*, npatch) -> tmpl_size    copies the template and applies the patch table.
// vt_hdr_layout_elf64 / vt_hdr_layout_pe64 / vt_hdr_layout_macho64 (values*) : fill the output fields from the HF_IN_* input slots.
// vt_pe_imports_build(dst, values*, idata_rva, dll_name*, names**, count, is64) -> bytes written (set values IMPORT/IAT fields).
// =============================================================================
FUNC vt_hdr_build
    mov x9, x0                      // dst
    mov x10, x1                     // values
    mov x11, x3                     // size (returned)
    mov x6, x0
    mov x12, x3
    mov x13, x2
1:  cbz x12, 2f
    ldrb w14, [x13], #1
    strb w14, [x6], #1
    sub x12, x12, #1
    b 1b
2:  cbz x5, 7f
    ldr w6, [x4]                    // offset
    ldrh w7, [x4, #4]               // width
    ldrh w8, [x4, #6]               // field
    ldr x8, [x10, x8, lsl #3]
    add x6, x9, x6
    cmp w7, #8
    b.ne 3f
    ldr x12, [x6]
    add x12, x12, x8
    str x12, [x6]
    b 4f
3:  ldr w12, [x6]
    add w12, w12, w8
    str w12, [x6]
4:  add x4, x4, #8
    sub x5, x5, #1
    b 2b
7:  mov x0, x11
    ret
ENDF vt_hdr_build

// ELF64: headers occupy the first page; code at 0x1000.
FUNC vt_hdr_layout_elf64
    ldr x1, [x0, #HF_IN_TEXT_SIZE*8]
    ldr x2, [x0, #HF_IN_ENTRY_OFF*8]
    MOVC x3, ELF_BASE + 0x1000
    add x2, x2, x3
    str x2, [x0, #ELF_F_ENTRY*8]
    add x2, x1, #0x1000
    str x2, [x0, #ELF_F_TEXT_FILESZ*8]
    add x2, x2, #0xfff
    and x2, x2, #-0x1000
    str x2, [x0, #ELF_F_DATA_OFF*8]
    MOVC x3, ELF_BASE
    add x3, x3, x2
    str x3, [x0, #ELF_F_DATA_VADDR*8]
    ldr x4, [x0, #HF_IN_DATA_SIZE*8]
    str x4, [x0, #ELF_F_DATA_FILESZ*8]
    ldr x5, [x0, #HF_IN_BSS_SIZE*8]
    add x4, x4, x5
    str x4, [x0, #ELF_F_DATA_MEMSZ*8]
    mov x0, xzr
    ret
ENDF vt_hdr_layout_elf64

// PE32+: headers 0x200 raw; .text rva 0x1000; .data and .idata follow, section alignment 0x1000, file alignment 0x200.
FUNC vt_hdr_layout_pe64
    ldr x1, [x0, #HF_IN_TEXT_SIZE*8]
    str x1, [x0, #PE_F_TEXT_VSIZE*8]
    add x2, x1, #0x1ff
    and x2, x2, #-0x200                     // text raw size
    str x2, [x0, #PE_F_TEXT_RAWSIZE*8]
    str x2, [x0, #PE_F_SIZE_OF_CODE*8]
    ldr x3, [x0, #HF_IN_ENTRY_OFF*8]
    add x3, x3, #0x1000
    str x3, [x0, #PE_F_ENTRY_RVA*8]
    add x3, x1, #0xfff
    and x3, x3, #-0x1000
    add x3, x3, #0x1000                     // .data rva
    str x3, [x0, #PE_F_DATA_RVA*8]
    ldr x4, [x0, #HF_IN_DATA_SIZE*8]
    ldr x5, [x0, #HF_IN_BSS_SIZE*8]
    add x5, x4, x5
    str x5, [x0, #PE_F_DATA_VSIZE*8]
    add x5, x5, #0xfff
    and x5, x5, #-0x1000
    add x5, x5, x3                          // .idata rva
    str x5, [x0, #PE_F_IDATA_RVA*8]
    add x6, x4, #0x1ff
    and x6, x6, #-0x200                     // data raw size
    str x6, [x0, #PE_F_DATA_RAWSIZE*8]
    add x7, x2, #0x200
    str x7, [x0, #PE_F_DATA_RAWPTR*8]
    add x7, x7, x6
    str x7, [x0, #PE_F_IDATA_RAWPTR*8]
    ldr x8, [x0, #HF_IN_IDATA_SIZE*8]
    str x8, [x0, #PE_F_IDATA_VSIZE*8]
    add x9, x8, #0x1ff
    and x9, x9, #-0x200
    str x9, [x0, #PE_F_IDATA_RAWSIZE*8]
    add x6, x6, x9
    str x6, [x0, #PE_F_SIZE_OF_INIT*8]
    add x8, x8, #0xfff
    and x8, x8, #-0x1000
    add x8, x8, x5
    str x8, [x0, #PE_F_SIZE_OF_IMAGE*8]
    mov x0, xzr
    ret
ENDF vt_hdr_layout_pe64

// Mach-O arm64: __TEXT = header page (16 KiB) + code (page rounded), __DATA after it.
FUNC vt_hdr_layout_macho64
    ldr x1, [x0, #HF_IN_TEXT_SIZE*8]
    ldr x2, [x0, #HF_IN_ENTRY_OFF*8]
    MOVC x3, MO_PAGE
    movk x3, #1, lsl #32                    // MO_BASE + MO_PAGE
    add x2, x2, x3
    str x2, [x0, #MO_F_ENTRY*8]
    str x3, [x0, #MO_F_TEXT_SECT_ADDR*8]
    str x1, [x0, #MO_F_TEXT_SECT_SIZE*8]
    mov x4, #MO_PAGE
    str x4, [x0, #MO_F_TEXT_SECT_OFF*8]
    add x1, x1, x4
    sub x5, x4, #1
    add x1, x1, x5
    bic x1, x1, x5
    str x1, [x0, #MO_F_TEXT_VMSIZE*8]
    str x1, [x0, #MO_F_TEXT_FILESIZE*8]
    str x1, [x0, #MO_F_DATA_FILEOFF*8]
    str x1, [x0, #MO_F_DATA_SECT_OFF*8]
    mov x6, #1
    lsl x6, x6, #32                         // MO_BASE
    add x6, x6, x1
    str x6, [x0, #MO_F_DATA_VMADDR*8]
    str x6, [x0, #MO_F_DATA_SECT_ADDR*8]
    ldr x7, [x0, #HF_IN_DATA_SIZE*8]
    str x7, [x0, #MO_F_DATA_SECT_SIZE*8]
    add x8, x7, x5
    bic x8, x8, x5
    str x8, [x0, #MO_F_DATA_FILESIZE*8]
    ldr x9, [x0, #HF_IN_BSS_SIZE*8]
    add x7, x7, x9
    add x7, x7, x5
    bic x7, x7, x5
    str x7, [x0, #MO_F_DATA_VMSIZE*8]
    mov x0, xzr
    ret
ENDF vt_hdr_layout_macho64

// vt_pe_imports_build(dst, values*, idata_rva, dll_name*, names**, count, is64) -> bytes
// Layout at idata_rva: [descriptor, null descriptor (40)][ILT (count+1 thunks)][IAT (same)][hint/name records][dll name].
FUNC vt_pe_imports_build
    mov x9, x0                      // dst
    mov x10, x1                     // values
    mov x11, x2                     // rva
    mov x12, x3                     // dll name
    mov x13, x4                     // names
    mov x14, x5                     // count
    mov x15, #8
    cbnz x6, 1f
    mov x15, #4
1:  add x16, x14, #1
    mul x16, x16, x15               // table bytes (ILT == IAT size)
    add x1, x11, #40                // ILT rva
    add x2, x1, x16                 // IAT rva
    add x3, x2, x16                 // first hint/name rva
    lsl x4, x16, #1
    add x4, x4, #40
    mov x5, x9
2:  cbz x4, 3f                      // zero the descriptor area + tables
    strb wzr, [x5], #1
    sub x4, x4, #1
    b 2b
3:  str w1, [x9]                    // OriginalFirstThunk
    str w2, [x9, #16]               // FirstThunk
    str x11, [x10, #PE_F_IMPORT_RVA*8]
    mov x4, #40
    str x4, [x10, #PE_F_IMPORT_SIZE*8]
    str x2, [x10, #PE_F_IAT_RVA*8]
    str x16, [x10, #PE_F_IAT_SIZE*8]
    sub x4, x3, x11                 // current offset inside the block
    mov x5, xzr                     // index
4:  cmp x5, x14
    b.hs 8f
    add x6, x11, x4                 // rva of this record
    mul x7, x5, x15
    add x8, x9, #40
    str w6, [x8, x7]                // ILT[i]
    sub x8, x2, x11
    add x8, x8, x7
    str w6, [x9, x8]                // IAT[i]
    strh wzr, [x9, x4]              // hint
    add x4, x4, #2
    ldr x7, [x13, x5, lsl #3]
5:  ldrb w6, [x7], #1
    strb w6, [x9, x4]
    add x4, x4, #1
    cbnz w6, 5b
    tbz x4, #0, 6f
    strb wzr, [x9, x4]              // pad to even
    add x4, x4, #1
6:  add x5, x5, #1
    b 4b
8:  add x6, x11, x4
    str w6, [x9, #12]               // descriptor Name
    mov x7, x12
9:  ldrb w6, [x7], #1
    strb w6, [x9, x4]
    add x4, x4, #1
    cbnz w6, 9b
    mov x0, x4
    ret
ENDF vt_pe_imports_build
