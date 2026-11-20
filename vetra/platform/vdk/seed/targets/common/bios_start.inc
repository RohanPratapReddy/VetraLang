# =============================================================================
# bios_start.inc : boot sector entry and BIOS services bring-up (x86_16 kit). The boot sector occupies section .boot (linked at 0x7c00, exactly
# 510 bytes of code and data) and header.s supplies the 0x55 0xaa signature (.bootsig at 0x7dfe). The rest of the image (every other
# section) is linked from 0x7e00 and loaded by the boot code with INT 13h (extended read when available, CHS otherwise).
# Symbols from the linker script: vt_image_sectors (total 512-byte sectors of the image), vt_image_end (first free byte after the image).
# Contract with the program: vt_main() (cdecl16, no arguments) returns the exit code in ax.
# =============================================================================
.section .boot, "ax", @progbits
.globl _start
_start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, BOOT_BASE
    sti
    cld
    mov [boot_drive], dl
    mov si, offset boot_msg
    call boot_print
    # extended read present? (INT 13h AH=41h, BX=55AAh)
    mov ah, 0x41
    mov bx, 0x55aa
    int 0x13
    jc chs_path
    cmp bx, 0xaa55
    jne chs_path
    mov word ptr [dap + 2], offset vt_image_sectors
    sub word ptr [dap + 2], 1                 # the boot sector itself is already in memory
    mov ah, 0x42
    mov dl, [boot_drive]
    mov si, offset dap
    int 0x13
    jc disk_error
    jmp loaded
chs_path:
    mov ah, 0x08                              # drive geometry: cl = sectors (bits 0-5), dh = last head
    mov dl, [boot_drive]
    int 0x13
    jc disk_error
    and cl, 0x3f
    mov [chs_spt], cl
    inc dh
    mov [chs_heads], dh
    mov bx, LOAD_BASE
    mov cx, offset vt_image_sectors
    dec cx
    mov word ptr [chs_lba], 1
chs_loop:
    test cx, cx
    jz loaded
    push cx
    mov ax, [chs_lba]
    xor dx, dx
    movzx si, byte ptr [chs_spt]
    div si                                    # ax = lba / spt, dx = lba % spt
    inc dl
    mov cl, dl                                # sector (1-based)
    xor dx, dx
    movzx si, byte ptr [chs_heads]
    div si                                    # ax = cylinder, dx = head
    mov ch, al
    shl ah, 6
    or cl, ah
    mov dh, dl
    mov dl, [boot_drive]
    mov ax, 0x0201
    int 0x13
    jc disk_error
    pop cx
    add bx, 512
    inc word ptr [chs_lba]
    dec cx
    jmp chs_loop
loaded:
    mov dl, [boot_drive]
    jmp vt_boot_continue
disk_error:
    mov si, offset err_msg
    call boot_print
1:  hlt
    jmp 1b
boot_print:
    lodsb
    test al, al
    jz 2f
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    jmp boot_print
2:  ret
boot_drive: .byte 0
chs_spt:    .byte 0
chs_heads:  .byte 0
            .byte 0
chs_lba:    .word 0
.balign 4
dap:        .byte 16, 0
            .word 0                           # sector count (patched)
            .word LOAD_BASE, 0                # buffer offset:segment
            .quad 1                           # first LBA
boot_msg:   .asciz "vt boot\r\n"
err_msg:    .asciz "vt disk error"

# ---------------------------------------------------------------- loaded image continues here
.text
.globl vt_boot_continue
vt_boot_continue:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov sp, BOOT_BASE
    mov [vt_state + VS_BOOT_DRIVE], dl
    mov word ptr [vt_state + VS_HEAP], offset vt_image_end
    mov ax, offset vt_image_end
    add ax, 15
    and ax, -16
    mov [vt_state + VS_HEAP], ax
    mov word ptr [vt_state + VS_HEAP_END], 0xfff0     # flat 64 KiB: top of the data segment
    mov word ptr [vt_state + VS_ARGC], 0
    mov word ptr [vt_state + VS_ARGV], 0
    call vt_a20_enable
    call vt_main
    push ax
    call vt_sys_exit
1:  hlt
    jmp 1b

VAR vt_state, VS_SIZE, 16
