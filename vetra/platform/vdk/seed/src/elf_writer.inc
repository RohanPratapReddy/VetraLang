# =============================================================================
# elf_writer.inc : runtime prelude (_start stub, rt_trap), image layout, ELF64 writer
# Spec: arch 3.1 (two PT_LOAD, no section headers, entry 0x4000B0), master 3.2, decision D-9.
# Output image layout (every output):
#   file 0x000  Elf64_Ehdr (64) | Phdr0 (56) | Phdr1 (56)         = 176 bytes
#   file 0x0B0  code buffer: [_start stub][rt_trap][user functions in definition order]     (entry = 0x4000B0)
#   rodata_off  the data region (string pool), 16-byte aligned file offset
#   seg1_filesz total size of segment 0 (R+X), multiple of 16
#   Segment 1 (R+W): p_offset = seg1_filesz, filesz 0, memsz = max(align16(bss), 0x1000) holds all $buf objects
#   bss vaddr = align_up(0x400000 + seg1_filesz, 0x1000) + (seg1_filesz & 0xFFF)   (congruent to p_offset mod 0x1000)
# =============================================================================
.text

# ----------------------------------------------------------------------------------------------
# prim_emit_runtime_prelude : emit `_start` and `rt_trap` at code offset 0. Call exactly once, before the first function.
#   _start: mov rdi,[rsp]; lea rsi,[rsp+8]; call main (fix-up LABEL_MAIN); mov rdi,rax; mov eax,231; syscall
#   rt_trap: write(2, msg, len); exit_group(1)       (ST_trap_off = its code offset)
# Clobbers all scratch registers. Errors: ERR_BOOT_002 if the code buffer is full (from the emitters).
# ----------------------------------------------------------------------------------------------
prim_emit_runtime_prelude:
    lea   rsi, [rip + .Lelf_start_a]
    mov   ecx, offset ELF_START_A_LEN
    call  prim_emit_bytes
    call  prim_e_call_rel32                 # RAX = address of the rel32 field
    mov   rdi, rax
    mov   esi, LABEL_MAIN
    call  prim_fix_add
    lea   rsi, [rip + .Lelf_start_b]
    mov   ecx, offset ELF_START_B_LEN
    call  prim_emit_bytes
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_base
    sub   rax, rcx
    STS   ST_trap_off, rax
    lea   rsi, [rip + .Lelf_trap_tmpl]
    mov   ecx, offset ELF_TRAP_LEN
    call  prim_emit_bytes
    ret

# ----------------------------------------------------------------------------------------------
# prim_note_fn_defined : RDI = function symbol record whose body start (SYM_ADDR = code offset) is final.
#   If the function is named `main`, resolves LABEL_MAIN (the call in _start) and records ST_main_sym.
# Clobbers all scratch registers.
# ----------------------------------------------------------------------------------------------
prim_note_fn_defined:
    cmp   qword ptr [rdi + SYM_NAMELEN], 4
    jne   .Lelf_nfd_ret
    LDS   rcx, ST_src_base
    add   rcx, qword ptr [rdi + SYM_NAMEOFF]
    cmp   dword ptr [rcx], 0x6E69616D     # "main" little-endian
    jne   .Lelf_nfd_ret
    STS   ST_main_sym, rdi
    LDS   rsi, ST_code_base
    add   rsi, qword ptr [rdi + SYM_ADDR]
    mov   edi, LABEL_MAIN
    call  prim_fix_resolve_label
.Lelf_nfd_ret:
    ret

# ----------------------------------------------------------------------------------------------
# prim_elf_layout : compute the final image layout (call after the last function, before prim_fix_resolve_all).
#   Sets ST_text_size, ST_rodata_off, ST_rodata_vaddr, ST_seg1_filesz, ST_bss_vaddr.
# Clobbers RAX, RCX, RDX.
# ----------------------------------------------------------------------------------------------
prim_elf_layout:
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_base
    sub   rax, rcx
    STS   ST_text_size, rax
    add   rax, ELF_HDR_SIZE + 15
    and   rax, -16
    STS   ST_rodata_off, rax
    lea   rcx, [rax + ELF_BASE]
    STS   ST_rodata_vaddr, rcx
    LDS   rcx, ST_data_cur
    LDS   rdx, ST_data_base
    sub   rcx, rdx                        # rodata length
    add   rax, rcx
    add   rax, 15
    and   rax, -16
    STS   ST_seg1_filesz, rax
    lea   rcx, [rax + ELF_BASE + 0xFFF]
    and   rcx, -0x1000
    mov   edx, eax
    and   edx, 0xFFF
    add   rcx, rdx
    STS   ST_bss_vaddr, rcx
    ret

# ----------------------------------------------------------------------------------------------
# prim_elf_write : write the output executable (requires prim_elf_layout and prim_fix_resolve_all done).
#   open(outname, O_WRONLY|O_CREAT|O_TRUNC, 0600); header; code; pad; rodata; pad; fchmod 0755; close.
# Errors: ERR_BOOT_006 if the file cannot be created/written.
# ----------------------------------------------------------------------------------------------
prim_elf_write:
    push  rbx
    push  r12
    sub   rsp, 8
    # ---- header from template, then patch the layout-dependent fields
    lea   rdi, [rip + .Lelf_hdr_buf]
    lea   rsi, [rip + .Lelf_hdr_tmpl]
    mov   edx, ELF_HDR_SIZE
    call  prim_mem_copy
    lea   rdi, [rip + .Lelf_hdr_buf]
    LDS   rax, ST_seg1_filesz
    mov   qword ptr [rdi + 96], rax       # phdr0.p_filesz
    mov   qword ptr [rdi + 104], rax      # phdr0.p_memsz
    mov   qword ptr [rdi + 128], rax      # phdr1.p_offset
    LDS   rax, ST_bss_vaddr
    mov   qword ptr [rdi + 136], rax      # phdr1.p_vaddr
    mov   qword ptr [rdi + 144], rax      # phdr1.p_paddr
    LDS   rax, ST_bss_size
    add   rax, 15
    and   rax, -16
    cmp   rax, 0x1000
    jae   .Lelf_memsz_ok
    mov   eax, 0x1000
.Lelf_memsz_ok:
    mov   qword ptr [rdi + 160], rax      # phdr1.p_memsz
    # ---- create the file
    mov   qword ptr [rip + STATE + ST_tok_line], 0   # output-stage diagnostics are file-level: line 0
    LDS   rdi, ST_outname
    mov   esi, O_WRONLY_CREAT_TRUNC
    mov   edx, 0600
    call  prim_open_file                     # openat with EINTR retry
    test  rax, rax
    js    .Lelf_openfail
    mov   ebx, eax                        # fd
    STS   ST_outfd, rax
    # header
    mov   edi, ebx
    lea   rsi, [rip + .Lelf_hdr_buf]
    mov   edx, ELF_HDR_SIZE
    call  prim_write_all
    test  rax, rax
    js    .Lelf_wrfail
    # code
    mov   edi, ebx
    LDS   rsi, ST_code_base
    LDS   rdx, ST_text_size
    call  prim_write_all
    test  rax, rax
    js    .Lelf_wrfail
    # pad: rodata_off - (176 + text_size)
    LDS   rdx, ST_rodata_off
    LDS   rax, ST_text_size
    add   rax, ELF_HDR_SIZE
    sub   rdx, rax
    jz    .Lelf_nopad1
    mov   edi, ebx
    lea   rsi, [rip + .Lelf_zero16]
    call  prim_write_all
    test  rax, rax
    js    .Lelf_wrfail
.Lelf_nopad1:
    # rodata
    LDS   rdx, ST_data_cur
    LDS   rsi, ST_data_base
    sub   rdx, rsi
    jz    .Lelf_norodata
    mov   edi, ebx
    call  prim_write_all
    test  rax, rax
    js    .Lelf_wrfail
.Lelf_norodata:
    # pad: seg1_filesz - (rodata_off + rodata_len)
    LDS   rdx, ST_seg1_filesz
    LDS   rax, ST_rodata_off
    sub   rdx, rax
    LDS   rax, ST_data_cur
    LDS   rcx, ST_data_base
    sub   rax, rcx
    sub   rdx, rax
    jz    .Lelf_nopad2
    mov   edi, ebx
    lea   rsi, [rip + .Lelf_zero16]
    call  prim_write_all
    test  rax, rax
    js    .Lelf_wrfail
.Lelf_nopad2:
    # fchmod(0755) only for regular files (master 15.4 rule 4): never change the mode of a device, FIFO or socket
    mov   edi, ebx
    lea   rsi, [rip + .Lelf_stat]
    mov   eax, SYS_fstat
    syscall
    test  rax, rax
    js    .Lelf_statfail
    mov   eax, dword ptr [rip + .Lelf_stat + 24]   # st_mode
    and   eax, 0xF000
    cmp   eax, 0x8000                      # S_IFREG
    jne   .Lelf_skipchmod
    mov   edi, ebx
    mov   esi, 0755
    call  prim_sys_fchmod
    test  rax, rax
    js    .Lelf_chmodfail
.Lelf_skipchmod:
    mov   edi, ebx
    call  prim_sys_close
    test  rax, rax
    js    .Lelf_closefail
    add   rsp, 8
    pop   r12
    pop   rbx
    xor   eax, eax
    ret
.Lelf_openfail:
    lea   rsi, [rip + .Lelf_m_open]
    jmp   .Lelf_errno
.Lelf_wrfail:
    lea   rsi, [rip + .Lelf_m_write]
    jmp   .Lelf_errno
.Lelf_statfail:
    lea   rsi, [rip + .Lelf_m_stat]
    jmp   .Lelf_errno
.Lelf_chmodfail:
    lea   rsi, [rip + .Lelf_m_chmod]
    jmp   .Lelf_errno
.Lelf_closefail:
    lea   rsi, [rip + .Lelf_m_close]
.Lelf_errno:                               # RAX = -errno, RSI = message
    mov   rdx, rax
    neg   rdx
    mov   edi, ERR_BOOT_006
    jmp   prim_fatal_errno

.ifndef RELEASE
# ----------------------------------------------------------------------------------------------
# prim_dump_code : debug aid (--dump-code). Writes the code buffer (ST_code_base .. ST_code_cur) as lowercase hex, 32 bytes per line, to fd 1.
# ----------------------------------------------------------------------------------------------
prim_dump_code:
    push  rbx
    push  r12
    push  r13
    LDS   rbx, ST_code_base
    LDS   r12, ST_code_cur
.Lelf_dc_line:
    cmp   rbx, r12
    jae   .Lelf_dc_done
    lea   rdi, [rip + .Lelf_dump_buf]
    xor   r13d, r13d                      # bytes in this line
.Lelf_dc_byte:
    cmp   rbx, r12
    jae   .Lelf_dc_flush
    cmp   r13d, 32
    jae   .Lelf_dc_flush
    movzx eax, byte ptr [rbx]
    mov   ecx, eax
    shr   ecx, 4
    and   eax, 15
    lea   rdx, [rip + .Lelf_hexdigits]
    mov   cl, byte ptr [rdx + rcx]
    mov   byte ptr [rdi], cl
    mov   al, byte ptr [rdx + rax]
    mov   byte ptr [rdi + 1], al
    add   rdi, 2
    inc   rbx
    inc   r13d
    jmp   .Lelf_dc_byte
.Lelf_dc_flush:
    mov   byte ptr [rdi], 10
    inc   rdi
    lea   rsi, [rip + .Lelf_dump_buf]
    mov   rdx, rdi
    sub   rdx, rsi
    mov   edi, 1
    call  prim_write_all
    jmp   .Lelf_dc_line
.Lelf_dc_done:
    pop   r13
    pop   r12
    pop   rbx
    ret
.section .rodata
.Lelf_hexdigits: .ascii "0123456789abcdef"
.bss
.Lelf_dump_buf: .skip 80
.text
.endif

# ---- data ---------------------------------------------------------------------------------------
.section .rodata
.balign 16
.Lelf_zero16: .skip 16

# runtime templates (position independent; copied byte-for-byte into the code buffer)
.Lelf_start_a:
    mov   rdi, qword ptr [rsp]            # argc
    lea   rsi, [rsp + 8]                  # argv
.Lelf_start_a_end:
.Lelf_start_b:
    mov   rdi, rax                        # exit status = main's return value
    mov   eax, SYS_exit_group
    syscall
.Lelf_start_b_end:
.Lelf_trap_tmpl:
    mov   edi, 2
    lea   rsi, [rip + .Lelf_trap_msg]
    mov   edx, offset ELF_TRAP_MSG_LEN
    mov   eax, SYS_write
    syscall
    mov   edi, 1
    mov   eax, SYS_exit_group
    syscall
.Lelf_trap_msg: .ascii "vetra: runtime trap (arithmetic)\n"
.Lelf_trap_end:
.equ ELF_TRAP_MSG_LEN, .Lelf_trap_end - .Lelf_trap_msg
.equ ELF_START_A_LEN, .Lelf_start_a_end - .Lelf_start_a
.equ ELF_START_B_LEN, .Lelf_start_b_end - .Lelf_start_b
.equ ELF_TRAP_LEN,    .Lelf_trap_end - .Lelf_trap_tmpl

# ELF header + two program headers (arch 3.1); layout-dependent fields are patched at run time
.Lelf_hdr_tmpl:
    .byte 0x7F, 0x45, 0x4C, 0x46, 2, 1, 1, 0
    .quad 0
    .short 2, 0x3E
    .long 1
    .quad ELF_ENTRY
    .quad 64
    .quad 0
    .long 0
    .short 64, 56, 2, 64, 0, 0
    # phdr0: PT_LOAD, R+X, offset 0, vaddr/paddr 0x400000, filesz/memsz patched, align 0x1000
    .long 1, 5
    .quad 0, ELF_BASE, ELF_BASE
    .quad 0, 0, 0x1000
    # phdr1: PT_LOAD, R+W, offset/vaddr/paddr/memsz patched, filesz 0
    .long 1, 6
    .quad 0, 0, 0
    .quad 0, 0, 0x1000
.Lelf_hdr_tmpl_end:
.Lelf_m_open:  .asciz "cannot create output file"
.Lelf_m_write: .asciz "cannot write output file"
.Lelf_m_stat:  .asciz "cannot stat output file"
.Lelf_m_chmod: .asciz "cannot set output file mode"
.Lelf_m_close: .asciz "cannot close output file"
.bss
.balign 16
.Lelf_hdr_buf: .skip ELF_HDR_SIZE
.balign 16
.Lelf_stat: .skip 144
.text
