// =============================================================================
// hdr_build_arm32.inc (dual) : template patcher, layout helpers and the PE32 import-table builder (AAPCS32, no OS calls: pure memory).
// The values array keeps 64-bit slots (same data as the 64-bit kits); 32-bit formats only use the low word.
// vt_hdr_build(dst, values*, tmpl*, tmpl_size, patch*, npatch) -> tmpl_size   (patch and npatch are the stack arguments)
// vt_hdr_layout_elf32(values*) / vt_hdr_layout_pe32(values*) : outputs from the HF_IN_* inputs.
// vt_pe_imports_build32(dst, values*, idata_rva, dll_name*, names**, count) -> bytes ; PE32 thunks are 4 bytes (count is the stack argument)
// =============================================================================
FUNC vt_hdr_build
    push {r4-r8, lr}
    ldr r4, [sp, #24]               // patch table
    ldr r5, [sp, #28]               // npatch
    mov r8, r3                      // size (returned)
    mov r6, r0                      // dst
    mov r7, r3
    mov lr, r2
1:  cmp r7, #0
    beq 2f
    ldrb r12, [lr], #1
    strb r12, [r0], #1
    sub r7, r7, #1
    b 1b
2:  cmp r5, #0
    beq 7f
    ldr r0, [r4]                    // offset
    ldrh r2, [r4, #4]               // width
    ldrh r3, [r4, #6]               // field
    add r3, r1, r3, lsl #3
    ldr r12, [r3]                   // low word of the value
    add r0, r6, r0
    cmp r2, #8
    bne 3f
    ldr r7, [r3, #4]
    ldr lr, [r0]
    adds lr, lr, r12
    str lr, [r0]
    ldr lr, [r0, #4]
    adc lr, lr, r7
    str lr, [r0, #4]
    b 4f
3:  ldr lr, [r0]
    add lr, lr, r12
    str lr, [r0]
4:  add r4, r4, #8
    sub r5, r5, #1
    b 2b
7:  mov r0, r8
    pop {r4-r8, pc}
ENDF vt_hdr_build

// ELF32: headers occupy the first page; code at 0x1000.
FUNC vt_hdr_layout_elf32
    push {r4, r5}
    ldr r1, [r0, #HF_IN_TEXT_SIZE*8]
    ldr r2, [r0, #HF_IN_ENTRY_OFF*8]
    MOVC r3, ELF32_BASE + 0x1000
    add r2, r2, r3
    str r2, [r0, #ELF_F_ENTRY*8]
    add r2, r1, #0x1000
    str r2, [r0, #ELF_F_TEXT_FILESZ*8]
    movw r3, #0xfff
    add r2, r2, r3
    bic r2, r2, r3
    str r2, [r0, #ELF_F_DATA_OFF*8]
    MOVC r3, ELF32_BASE
    add r3, r3, r2
    str r3, [r0, #ELF_F_DATA_VADDR*8]
    ldr r4, [r0, #HF_IN_DATA_SIZE*8]
    str r4, [r0, #ELF_F_DATA_FILESZ*8]
    ldr r5, [r0, #HF_IN_BSS_SIZE*8]
    add r4, r4, r5
    str r4, [r0, #ELF_F_DATA_MEMSZ*8]
    mov r0, #0
    pop {r4, r5}
    bx lr
ENDF vt_hdr_layout_elf32

// PE32: headers 0x200 raw; .text rva 0x1000; .data and .idata follow, section alignment 0x1000, file alignment 0x200.
FUNC vt_hdr_layout_pe32
    push {r4-r9}
    movw r8, #0xfff
    movw r9, #0x1ff
    ldr r1, [r0, #HF_IN_TEXT_SIZE*8]
    str r1, [r0, #PE_F_TEXT_VSIZE*8]
    add r2, r1, r9
    bic r2, r2, r9                      // text raw size
    str r2, [r0, #PE_F_TEXT_RAWSIZE*8]
    str r2, [r0, #PE_F_SIZE_OF_CODE*8]
    ldr r3, [r0, #HF_IN_ENTRY_OFF*8]
    add r3, r3, #0x1000
    str r3, [r0, #PE_F_ENTRY_RVA*8]
    add r3, r1, r8
    bic r3, r3, r8
    add r3, r3, #0x1000                     // .data rva
    str r3, [r0, #PE_F_DATA_RVA*8]
    ldr r4, [r0, #HF_IN_DATA_SIZE*8]
    ldr r5, [r0, #HF_IN_BSS_SIZE*8]
    add r5, r4, r5
    str r5, [r0, #PE_F_DATA_VSIZE*8]
    add r5, r5, r8
    bic r5, r5, r8
    add r5, r5, r3                          // .idata rva
    str r5, [r0, #PE_F_IDATA_RVA*8]
    add r6, r4, r9
    bic r6, r6, r9                      // data raw size
    str r6, [r0, #PE_F_DATA_RAWSIZE*8]
    add r7, r2, #0x200
    str r7, [r0, #PE_F_DATA_RAWPTR*8]
    add r7, r7, r6
    str r7, [r0, #PE_F_IDATA_RAWPTR*8]
    ldr r1, [r0, #HF_IN_IDATA_SIZE*8]
    str r1, [r0, #PE_F_IDATA_VSIZE*8]
    add r2, r1, r9
    bic r2, r2, r9
    str r2, [r0, #PE_F_IDATA_RAWSIZE*8]
    add r6, r6, r2
    str r6, [r0, #PE_F_SIZE_OF_INIT*8]
    add r1, r1, r8
    bic r1, r1, r8
    add r1, r1, r5
    str r1, [r0, #PE_F_SIZE_OF_IMAGE*8]
    mov r0, #0
    pop {r4-r9}
    bx lr
ENDF vt_hdr_layout_pe32

// vt_pe_imports_build32(dst, values*, idata_rva, dll_name*, names**, count) -> bytes
// Layout at idata_rva: [descriptor, null descriptor (40)][ILT (count+1 thunks)][IAT (same)][hint/name records][dll name].
FUNC vt_pe_imports_build32
    push {r4-r11, lr}
    ldr r6, [sp, #40]               // count
    mov r4, r0                      // dst
    mov r5, r1                      // values
    mov r8, r2                      // rva
    mov r9, r3                      // dll name
    ldr r10, [sp, #36]              // names (fifth argument, first stack word)
    add r7, r6, #1
    lsl r7, r7, #2                  // table bytes (ILT == IAT size)
    add r0, r8, #40                 // ILT rva
    add r1, r0, r7                  // IAT rva
    add r2, r1, r7                  // first hint/name rva
    lsl r3, r7, #1
    add r3, r3, #40
    mov r11, r4
    mov r12, #0
1:  cmp r3, #0
    beq 3f                          // zero the descriptor area + tables
    strb r12, [r11], #1
    sub r3, r3, #1
    b 1b
3:  str r0, [r4]                    // OriginalFirstThunk
    str r1, [r4, #16]               // FirstThunk
    str r8, [r5, #PE_F_IMPORT_RVA*8]
    mov r3, #40
    str r3, [r5, #PE_F_IMPORT_SIZE*8]
    str r1, [r5, #PE_F_IAT_RVA*8]
    str r7, [r5, #PE_F_IAT_SIZE*8]
    sub r3, r2, r8                  // current offset inside the block
    mov r11, #0                     // index
    sub r1, r1, r8                  // IAT offset inside the block
4:  cmp r11, r6
    bhs 8f
    add r2, r8, r3                  // rva of this record
    lsl r0, r11, #2
    add r12, r4, #40
    str r2, [r12, r0]               // ILT[i]
    add r12, r1, r0
    str r2, [r4, r12]               // IAT[i]
    mov r12, #0
    strh r12, [r4, r3]              // hint
    add r3, r3, #2
    ldr r0, [r10, r11, lsl #2]
5:  ldrb r2, [r0], #1
    strb r2, [r4, r3]
    add r3, r3, #1
    cmp r2, #0
    bne 5b
    tst r3, #1
    beq 6f
    strb r12, [r4, r3]              // pad to even
    add r3, r3, #1
6:  add r11, r11, #1
    b 4b
8:  add r2, r8, r3
    str r2, [r4, #12]               // descriptor Name
    mov r0, r9
9:  ldrb r2, [r0], #1
    strb r2, [r4, r3]
    add r3, r3, #1
    cmp r2, #0
    bne 9b
    mov r0, r3
    pop {r4-r11, pc}
ENDF vt_pe_imports_build32
