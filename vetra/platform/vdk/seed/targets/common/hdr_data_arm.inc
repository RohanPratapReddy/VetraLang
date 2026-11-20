// =============================================================================
// hdr_data_arm.inc : executable container templates for the ARM family (ELF64 aarch64, ELF32 arm EABI, PE32+ arm64, PE32 armnt, Mach-O arm64). Pure data, identical on every host
// (.long/.quad only), so a compiler running on any target can emit any container. A template is the final header bytes with zeros
// in the fields that depend on the program; vt_hdr_build (hdr_build_*.inc) copies it and applies the patch table:
//     dst[offset .. offset+width) = values[field] + (template content)      (little endian, width 4 or 8)
// values[] is an array of 64-bit words. Field numbers are the *_F_* constants below. Input slots (layout helpers): HF_IN_*.
// =============================================================================
.set HF_IN_TEXT_SIZE, 32
.set HF_IN_DATA_SIZE, 33
.set HF_IN_BSS_SIZE, 34
.set HF_IN_ENTRY_OFF, 35
.set HF_IN_IDATA_SIZE, 36

// ELF fields
.set ELF_F_ENTRY, 0
.set ELF_F_TEXT_FILESZ, 1        // headers + code
.set ELF_F_DATA_OFF, 2
.set ELF_F_DATA_VADDR, 3
.set ELF_F_DATA_FILESZ, 4
.set ELF_F_DATA_MEMSZ, 5
// PE fields
.set PE_F_SIZE_OF_CODE, 0
.set PE_F_SIZE_OF_INIT, 1
.set PE_F_ENTRY_RVA, 2
.set PE_F_SIZE_OF_IMAGE, 3
.set PE_F_IMPORT_RVA, 4
.set PE_F_IMPORT_SIZE, 5
.set PE_F_IAT_RVA, 6
.set PE_F_IAT_SIZE, 7
.set PE_F_TEXT_VSIZE, 8
.set PE_F_TEXT_RAWSIZE, 9
.set PE_F_DATA_RVA, 10
.set PE_F_DATA_VSIZE, 11
.set PE_F_DATA_RAWSIZE, 12
.set PE_F_DATA_RAWPTR, 13
.set PE_F_IDATA_RVA, 14
.set PE_F_IDATA_VSIZE, 15
.set PE_F_IDATA_RAWSIZE, 16
.set PE_F_IDATA_RAWPTR, 17
// Mach-O fields
.set MO_F_ENTRY, 0
.set MO_F_TEXT_VMSIZE, 1
.set MO_F_TEXT_FILESIZE, 2
.set MO_F_TEXT_SECT_ADDR, 3
.set MO_F_TEXT_SECT_SIZE, 4
.set MO_F_TEXT_SECT_OFF, 5
.set MO_F_DATA_VMADDR, 6
.set MO_F_DATA_VMSIZE, 7
.set MO_F_DATA_FILEOFF, 8
.set MO_F_DATA_FILESIZE, 9
.set MO_F_DATA_SECT_ADDR, 10
.set MO_F_DATA_SECT_SIZE, 11
.set MO_F_DATA_SECT_OFF, 12

.set ELF_BASE, 0x400000
.set ELF32_BASE, 0x08048000
.set PE64_BASE, 0x140000000
.set PE32_BASE, 0x400000
.set MO_BASE, 0x100000000
.set MO_PAGE, 0x4000                    // Apple arm64 page size

// PATCH table row: PATCH label, template_start, width, field
.macro PATCH label, start, width, field
    .long \label - \start
    .short \width
    .short \field
.endm

SECT_RODATA
.balign 16

// ---------------------------------------------------------------- ELF64: 64 + 2*56 bytes, padded to 0x1000
.globl vt_tmpl_elf64
vt_tmpl_elf64:
    .byte 0x7f, 'E', 'L', 'F', 2, 1, 1
.ifdef OS_FREEBSD
    .byte 9
.else
 .ifdef OS_NETBSD
    .byte 2
 .else
  .ifdef OS_OPENBSD
    .byte 12
  .else
    .byte 0
  .endif
 .endif
.endif
    .zero 8
    .short 2, 183
    .long 1
elf64_entry:
    .quad 0
    .quad 64, 0
    .long 0
    .short 64, 56, 2, 64, 0, 0
    .long 1, 5
    .quad 0, ELF_BASE, ELF_BASE
elf64_t_filesz:
    .quad 0
elf64_t_memsz:
    .quad 0
    .quad 0x1000
    .long 1, 6
elf64_d_off:
    .quad 0
elf64_d_vaddr:
    .quad 0
elf64_d_paddr:
    .quad 0
elf64_d_filesz:
    .quad 0
elf64_d_memsz:
    .quad 0
    .quad 0x1000
    .zero 0x1000 - 176
.globl vt_tmpl_elf64_size
.set vt_tmpl_elf64_size, 0x1000
.globl vt_patch_elf64
vt_patch_elf64:
    PATCH elf64_entry, vt_tmpl_elf64, 8, ELF_F_ENTRY
    PATCH elf64_t_filesz, vt_tmpl_elf64, 8, ELF_F_TEXT_FILESZ
    PATCH elf64_t_memsz, vt_tmpl_elf64, 8, ELF_F_TEXT_FILESZ
    PATCH elf64_d_off, vt_tmpl_elf64, 8, ELF_F_DATA_OFF
    PATCH elf64_d_vaddr, vt_tmpl_elf64, 8, ELF_F_DATA_VADDR
    PATCH elf64_d_paddr, vt_tmpl_elf64, 8, ELF_F_DATA_VADDR
    PATCH elf64_d_filesz, vt_tmpl_elf64, 8, ELF_F_DATA_FILESZ
    PATCH elf64_d_memsz, vt_tmpl_elf64, 8, ELF_F_DATA_MEMSZ
.globl vt_patch_elf64_count
.set vt_patch_elf64_count, 8

// ---------------------------------------------------------------- ELF32: 52 + 2*32 bytes, padded to 0x1000
.balign 16
.globl vt_tmpl_elf32
vt_tmpl_elf32:
    .byte 0x7f, 'E', 'L', 'F', 1, 1, 1
.ifdef OS_FREEBSD
    .byte 9
.else
 .ifdef OS_NETBSD
    .byte 2
 .else
  .ifdef OS_OPENBSD
    .byte 12
  .else
    .byte 0
  .endif
 .endif
.endif
    .zero 8
    .short 2, 40
    .long 1
elf32_entry:
    .long 0
    .long 52, 0, 0x05000000           // e_flags: EABI version 5
    .short 52, 32, 2, 40, 0, 0
    .long 1, 0, ELF32_BASE, ELF32_BASE
elf32_t_filesz:
    .long 0
elf32_t_memsz:
    .long 0
    .long 5, 0x1000
    .long 1
elf32_d_off:
    .long 0
elf32_d_vaddr:
    .long 0
elf32_d_paddr:
    .long 0
elf32_d_filesz:
    .long 0
elf32_d_memsz:
    .long 0
    .long 6, 0x1000
    .zero 0x1000 - 116
.globl vt_tmpl_elf32_size
.set vt_tmpl_elf32_size, 0x1000
.globl vt_patch_elf32
vt_patch_elf32:
    PATCH elf32_entry, vt_tmpl_elf32, 4, ELF_F_ENTRY
    PATCH elf32_t_filesz, vt_tmpl_elf32, 4, ELF_F_TEXT_FILESZ
    PATCH elf32_t_memsz, vt_tmpl_elf32, 4, ELF_F_TEXT_FILESZ
    PATCH elf32_d_off, vt_tmpl_elf32, 4, ELF_F_DATA_OFF
    PATCH elf32_d_vaddr, vt_tmpl_elf32, 4, ELF_F_DATA_VADDR
    PATCH elf32_d_paddr, vt_tmpl_elf32, 4, ELF_F_DATA_VADDR
    PATCH elf32_d_filesz, vt_tmpl_elf32, 4, ELF_F_DATA_FILESZ
    PATCH elf32_d_memsz, vt_tmpl_elf32, 4, ELF_F_DATA_MEMSZ
.globl vt_patch_elf32_count
.set vt_patch_elf32_count, 8

// ---------------------------------------------------------------- PE: DOS header + PE signature + COFF + optional header + 3 section headers, 0x200 bytes
.macro PE_TEMPLATE name, is64
.balign 16
.globl vt_tmpl_\name
vt_tmpl_\name:
    .ascii "MZ"
    .zero 58
    .long 0x40
    .ascii "PE\0\0"
.if \is64
    .short 0xaa64
.else
    .short 0x1c4
.endif
    .short 3
    .long 0, 0, 0
.if \is64
    .short 240, 0x22
    .short 0x20b
.else
    .short 224, 0x102
    .short 0x10b
.endif
    .byte 14, 0
\name\()_code_sz:
    .long 0
\name\()_init_sz:
    .long 0
    .long 0
\name\()_entry:
    .long 0
    .long 0x1000
.if \is64
    .quad PE64_BASE
.else
    .long 0x2000
    .long PE32_BASE
.endif
    .long 0x1000, 0x200
    .short 6, 0, 0, 0, 6, 0
    .long 0
\name\()_img_sz:
    .long 0
    .long 0x200, 0
    .short 3, 0x100
.if \is64
    .quad 0x100000, 0x1000, 0x100000, 0x1000
.else
    .long 0x100000, 0x1000, 0x100000, 0x1000
.endif
    .long 0, 16
    .quad 0                          // export
\name\()_imp_rva:
    .long 0
\name\()_imp_sz:
    .long 0
    .zero 80                         // resource .. bound import (entries 2..11)
\name\()_iat_rva:
    .long 0
\name\()_iat_sz:
    .long 0
    .zero 24                         // delay import, clr, reserved (entries 13..15)
    // .text
    .ascii ".text\0\0\0"
\name\()_t_vsz:
    .long 0
    .long 0x1000
\name\()_t_rawsz:
    .long 0
    .long 0x200
    .long 0, 0
    .short 0, 0
    .long 0x60000020
    // .data
    .ascii ".data\0\0\0"
\name\()_d_vsz:
    .long 0
\name\()_d_rva:
    .long 0
\name\()_d_rawsz:
    .long 0
\name\()_d_rawptr:
    .long 0
    .long 0, 0
    .short 0, 0
    .long 0xc0000040
    // .idata
    .ascii ".idata\0\0"
\name\()_i_vsz:
    .long 0
\name\()_i_rva:
    .long 0
\name\()_i_rawsz:
    .long 0
\name\()_i_rawptr:
    .long 0
    .long 0, 0
    .short 0, 0
    .long 0xc0000040
    .zero 0x200 - (. - vt_tmpl_\name)
.globl vt_tmpl_\name\()_size
.set vt_tmpl_\name\()_size, 0x200
.globl vt_patch_\name
vt_patch_\name:
    PATCH \name\()_code_sz, vt_tmpl_\name, 4, PE_F_SIZE_OF_CODE
    PATCH \name\()_init_sz, vt_tmpl_\name, 4, PE_F_SIZE_OF_INIT
    PATCH \name\()_entry, vt_tmpl_\name, 4, PE_F_ENTRY_RVA
    PATCH \name\()_img_sz, vt_tmpl_\name, 4, PE_F_SIZE_OF_IMAGE
    PATCH \name\()_imp_rva, vt_tmpl_\name, 4, PE_F_IMPORT_RVA
    PATCH \name\()_imp_sz, vt_tmpl_\name, 4, PE_F_IMPORT_SIZE
    PATCH \name\()_iat_rva, vt_tmpl_\name, 4, PE_F_IAT_RVA
    PATCH \name\()_iat_sz, vt_tmpl_\name, 4, PE_F_IAT_SIZE
    PATCH \name\()_t_vsz, vt_tmpl_\name, 4, PE_F_TEXT_VSIZE
    PATCH \name\()_t_rawsz, vt_tmpl_\name, 4, PE_F_TEXT_RAWSIZE
    PATCH \name\()_d_vsz, vt_tmpl_\name, 4, PE_F_DATA_VSIZE
    PATCH \name\()_d_rva, vt_tmpl_\name, 4, PE_F_DATA_RVA
    PATCH \name\()_d_rawsz, vt_tmpl_\name, 4, PE_F_DATA_RAWSIZE
    PATCH \name\()_d_rawptr, vt_tmpl_\name, 4, PE_F_DATA_RAWPTR
    PATCH \name\()_i_vsz, vt_tmpl_\name, 4, PE_F_IDATA_VSIZE
    PATCH \name\()_i_rva, vt_tmpl_\name, 4, PE_F_IDATA_RVA
    PATCH \name\()_i_rawsz, vt_tmpl_\name, 4, PE_F_IDATA_RAWSIZE
    PATCH \name\()_i_rawptr, vt_tmpl_\name, 4, PE_F_IDATA_RAWPTR
.globl vt_patch_\name\()_count
.set vt_patch_\name\()_count, 18
.endm

PE_TEMPLATE pe64, 1
PE_TEMPLATE pe32, 0

// ---------------------------------------------------------------- Mach-O arm64 (static, LC_UNIXTHREAD ARM_THREAD_STATE64), padded to one 16 KiB page
.balign 16
.globl vt_tmpl_macho64
vt_tmpl_macho64:
    .long 0xfeedfacf, 0x0100000c, 0, 2, 4, 664, 1
    .long 0
    // LC_SEGMENT_64 __PAGEZERO
    .long 0x19, 72
    .ascii "__PAGEZERO\0\0\0\0\0\0"
    .quad 0, MO_BASE, 0, 0
    .long 0, 0, 0, 0
    // LC_SEGMENT_64 __TEXT with section __text
    .long 0x19, 152
    .ascii "__TEXT\0\0\0\0\0\0\0\0\0\0"
    .quad MO_BASE
mo_t_vmsz:
    .quad 0
    .quad 0
mo_t_filesz:
    .quad 0
    .long 7, 5, 1, 0
    .ascii "__text\0\0\0\0\0\0\0\0\0\0"
    .ascii "__TEXT\0\0\0\0\0\0\0\0\0\0"
mo_ts_addr:
    .quad 0
mo_ts_size:
    .quad 0
mo_ts_off:
    .long 0
    .long 2, 0, 0, 0x80000400, 0, 0, 0
    // LC_SEGMENT_64 __DATA with section __data
    .long 0x19, 152
    .ascii "__DATA\0\0\0\0\0\0\0\0\0\0"
mo_d_vmaddr:
    .quad 0
mo_d_vmsz:
    .quad 0
mo_d_fileoff:
    .quad 0
mo_d_filesz:
    .quad 0
    .long 7, 3, 1, 0
    .ascii "__data\0\0\0\0\0\0\0\0\0\0"
    .ascii "__DATA\0\0\0\0\0\0\0\0\0\0"
mo_ds_addr:
    .quad 0
mo_ds_size:
    .quad 0
mo_ds_off:
    .long 0
    .long 3, 0, 0, 0, 0, 0, 0
    // LC_UNIXTHREAD ARM_THREAD_STATE64 (flavor 6, 68 words): x0-x28, fp, lr, sp are 32 registers, pc is register 32, then cpsr + pad
    .long 5, 288, 6, 68
    .zero 32*8
mo_pc:
    .quad 0
    .quad 0
    .zero MO_PAGE - (. - vt_tmpl_macho64)
.globl vt_tmpl_macho64_size
.set vt_tmpl_macho64_size, MO_PAGE
.globl vt_patch_macho64
vt_patch_macho64:
    PATCH mo_pc, vt_tmpl_macho64, 8, MO_F_ENTRY
    PATCH mo_t_vmsz, vt_tmpl_macho64, 8, MO_F_TEXT_VMSIZE
    PATCH mo_t_filesz, vt_tmpl_macho64, 8, MO_F_TEXT_FILESIZE
    PATCH mo_ts_addr, vt_tmpl_macho64, 8, MO_F_TEXT_SECT_ADDR
    PATCH mo_ts_size, vt_tmpl_macho64, 8, MO_F_TEXT_SECT_SIZE
    PATCH mo_ts_off, vt_tmpl_macho64, 4, MO_F_TEXT_SECT_OFF
    PATCH mo_d_vmaddr, vt_tmpl_macho64, 8, MO_F_DATA_VMADDR
    PATCH mo_d_vmsz, vt_tmpl_macho64, 8, MO_F_DATA_VMSIZE
    PATCH mo_d_fileoff, vt_tmpl_macho64, 8, MO_F_DATA_FILEOFF
    PATCH mo_d_filesz, vt_tmpl_macho64, 8, MO_F_DATA_FILESIZE
    PATCH mo_ds_addr, vt_tmpl_macho64, 8, MO_F_DATA_SECT_ADDR
    PATCH mo_ds_size, vt_tmpl_macho64, 8, MO_F_DATA_SECT_SIZE
    PATCH mo_ds_off, vt_tmpl_macho64, 4, MO_F_DATA_SECT_OFF
.globl vt_patch_macho64_count
.set vt_patch_macho64_count, 13
