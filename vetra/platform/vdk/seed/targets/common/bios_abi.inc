# =============================================================================
# bios_abi.inc : x86_16 calling-convention helpers (cdecl16) and the real-mode <-> protected-mode border.
# vt_call_cdecl(fn, args*, nargs) -> ax        vt_call_far(seg, off, args*, nargs) -> ax   (far callee, retf)
# vt_ctx_save/restore/switch : coroutine contexts { bx bp si di sp ip } (12 bytes)
# vt_pm_run(entry32) : switch to 32-bit flat protected mode (GDT: null, code32 0x08, data32 0x10, code16 0x18), call entry32 (cdecl, no args), come back.
# vt_unreal_enter() : load 4 GiB limits into fs/gs and return to real mode: vt_far_read32/vt_far_write32 reach any linear address afterwards.
# =============================================================================
FUNC vt_call_cdecl
    push bp
    mov bp, sp
    push si
    mov cx, [bp + 8]
    mov si, [bp + 6]
1:  test cx, cx
    jz 2f
    dec cx
    mov bx, cx
    shl bx, 1
    push word ptr [si + bx]
    jmp 1b
2:  call word ptr [bp + 4]
    mov cx, [bp + 8]
    shl cx, 1
    add sp, cx
    pop si
    pop bp
    ret
FUNC vt_call_far
    push bp
    mov bp, sp
    push si
    mov cx, [bp + 10]
    mov si, [bp + 8]
    xor bx, bx
1:  test cx, cx
    jz 2f
    dec cx
    mov bx, cx
    shl bx, 1
    push word ptr [si + bx]
    jmp 1b
2:  push cs
    mov ax, offset vt_call_far_ret
    push ax
    push word ptr [bp + 4]
    push word ptr [bp + 6]
    retf
vt_call_far_ret:
    mov cx, [bp + 10]
    shl cx, 1
    add sp, cx
    pop si
    pop bp
    ret
FUNC vt_enter_vetra
    push bp
    mov bp, sp
    push bx
    push si
    push di
    push word ptr [bp + 6]
    call word ptr [bp + 4]
    add sp, 2
    pop di
    pop si
    pop bx
    pop bp
    ret
FUNC vt_call_closure
    push bp
    mov bp, sp
    mov bx, [bp + 4]
    push word ptr [bp + 6]
    push word ptr [bx + 2]
    call word ptr [bx]
    add sp, 4
    pop bp
    ret
FUNC vt_ctx_save
    push bp
    mov bp, sp
    mov bx, [bp + 4]
    mov ax, [bp]
    mov [bx], ax
    mov [bx + 2], si
    mov [bx + 4], di
    lea ax, [bp + 4]
    mov [bx + 6], ax
    mov ax, [bp + 2]
    mov [bx + 8], ax
    xor ax, ax
    pop bp
    ret
FUNC vt_ctx_restore
    mov bx, sp
    mov ax, [bx + 4]
    mov bx, [bx + 2]
    test ax, ax
    jnz 1f
    mov ax, 1
1:  mov bp, [bx]
    mov si, [bx + 2]
    mov di, [bx + 4]
    mov sp, [bx + 6]
    jmp word ptr [bx + 8]
FUNC vt_ctx_switch
    push bp
    mov bp, sp
    mov bx, [bp + 4]
    mov [bx], bp
    mov [bx + 2], si
    mov [bx + 4], di
    mov bx, [bp + 6]
    mov bp, [bx]
    mov si, [bx + 2]
    mov di, [bx + 4]
    mov sp, bp
    pop bp
    ret

# --- protected-mode border -------------------------------------------------------------------------------------------
SECT_RODATA
.balign 8
vt_gdt:
    .quad 0
    .quad 0x00cf9a000000ffff        # 0x08 code32 base 0 limit 4 GiB
    .quad 0x00cf92000000ffff        # 0x10 data32
    .quad 0x00009a000000ffff        # 0x18 code16 (return path)
vt_gdt_end:
vt_gdtr:
    .word vt_gdt_end - vt_gdt - 1
    .long vt_gdt
.text
.balign 2
VAR vt_pm_entry, 4, 4
VAR vt_pm_sp, 4, 4
FUNC vt_pm_run
    push bp
    mov bp, sp
    pushad
    mov eax, [bp + 4]
    movzx eax, ax
    mov [vt_pm_entry], eax
    mov [vt_pm_sp], esp
    cli
    lgdt [vt_gdtr]
    mov eax, cr0
    or al, 1
    mov cr0, eax
    .byte 0x66, 0xea                # ljmp 0x08:pm_target (32-bit offset)
    .long vt_pm_target
    .word 0x08
.code32
vt_pm_target:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov esp, 0x7000
    call dword ptr [vt_pm_entry]
    .byte 0xea                      # ljmp 0x18:back16 (16-bit protected code segment, 16-bit offset form)
    .word vt_pm_back
    .word 0x18
.code16
vt_pm_back:
    mov eax, cr0
    and al, 0xfe
    mov cr0, eax
    .byte 0xea                      # ljmp 0:real
    .word vt_pm_real
    .word 0
vt_pm_real:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov esp, [vt_pm_sp]
    sti
    popad
    pop bp
    ret
FUNC vt_unreal_enter
    push ds
    push es
    cli
    lgdt [vt_gdtr]
    mov eax, cr0
    or al, 1
    mov cr0, eax
    jmp 1f
1:  mov ax, 0x10
    mov fs, ax
    mov gs, ax
    mov eax, cr0
    and al, 0xfe
    mov cr0, eax
    jmp 2f
2:  xor ax, ax
    mov fs, ax
    mov gs, ax
    pop es
    pop ds
    sti
    ret
FUNC vt_far_read32
    mov bx, sp
    mov esi, [bx + 2]
    mov eax, gs:[esi]
    mov edx, eax
    shr edx, 16
    ret
FUNC vt_far_write32
    mov bx, sp
    mov esi, [bx + 2]
    mov eax, [bx + 6]
    mov gs:[esi], eax
    xor ax, ax
    ret
