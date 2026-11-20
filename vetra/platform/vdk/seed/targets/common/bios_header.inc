# =============================================================================
# bios_header.inc : boot-sector container data for the x86_16 kit: signature, MBR partition table template and a FAT-style BPB template
# (copied into sector 0 by an image writer; the boot code does not depend on it). Offsets inside the 512-byte sector:
#   0x000 jump + code (section .boot)   0x1be partition table (4 x 16 bytes)   0x1fe signature 0x55 0xaa
# vt_mbr_entry(dst, index, boot_flag, type, lba_start, sectors) -> 0 : write one partition entry (CHS fields use the LBA-only 0xfe 0xff 0xff marker).
# =============================================================================
.section .bootsig, "a", @progbits
.globl vt_boot_signature
vt_boot_signature:
    .byte 0x55, 0xaa

.section .parttab, "a", @progbits
.globl vt_parttab_template
vt_parttab_template:
    .zero 64

SECT_RODATA
.globl vt_bpb_template
vt_bpb_template:
    .byte 0xeb, 0x3c, 0x90
    .ascii "VETRA   "                 # OEM name
    .word 512                        # bytes per sector
    .byte 1                          # sectors per cluster
    .word 1                          # reserved sectors
    .byte 2                          # FAT copies
    .word 224                        # root entries
    .word 2880                       # total sectors (1.44 MB)
    .byte 0xf0                       # media descriptor
    .word 9                          # sectors per FAT
    .word 18                         # sectors per track
    .word 2                          # heads
    .long 0                          # hidden sectors
    .long 0                          # large total sectors
.set vt_bpb_template_size, . - vt_bpb_template
.text
FUNC vt_mbr_entry
    push bp
    mov bp, sp
    push di
    mov di, [bp + 6]
    shl di, 4
    add di, [bp + 4]
    add di, 0x1be
    mov al, [bp + 8]
    mov [di], al                    # boot flag 0x80 / 0x00
    mov byte ptr [di + 1], 0xfe
    mov byte ptr [di + 2], 0xff
    mov byte ptr [di + 3], 0xff
    mov al, [bp + 10]
    mov [di + 4], al                # partition type
    mov byte ptr [di + 5], 0xfe
    mov byte ptr [di + 6], 0xff
    mov byte ptr [di + 7], 0xff
    mov eax, [bp + 12]
    mov [di + 8], eax               # first LBA
    mov eax, [bp + 16]
    mov [di + 12], eax              # sector count
    xor ax, ax
    pop di
    pop bp
    ret
