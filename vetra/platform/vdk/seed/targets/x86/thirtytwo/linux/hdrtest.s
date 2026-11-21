# hdrtest.s : native test of the i386 container writers (x86_32 linux only; not part of the kit images).
# Usage: hdrtest ELF_OUT PE_OUT   - writes a minimal "exit(42)" program as ELF32 (runs here) and as PE32 with an import table (parsed by llvm-readobj).
.include "target.inc"
.include "common/x86_32.inc"
.include "common/unix_consts.inc"
.include "common/hdr_data.inc"
.include "common/hdr_build_x86_32.inc"
SECT_RODATA
code_elf: .byte 0xbb, 0x2a, 0, 0, 0, 0xb8, 0x01, 0, 0, 0, 0xcd, 0x80
.set code_elf_len, 12
code_pe:  .byte 0xb9, 0x2a, 0, 0, 0, 0xc3
.set code_pe_len, 6
dll_name: .asciz "kernel32.dll"
imp0:     .asciz "ExitProcess"
imp1:     .asciz "WriteFile"
.balign 4
imp_names: .long imp0, imp1
.text
.set IMG_SIZE, 0x40000
.set VALS_SIZE, 0x400
FUNC vt_interp_resume
    ret
LFUNC write_file                      # (path, buf, len) -> 0 / -errno
    push ebx
    push esi
    mov eax, [esp + 12]
    CALL3 vt_sys_open, eax, "O_WRONLY | O_CREAT | O_TRUNC", 0755
    test eax, eax
    js 9f
    mov ebx, eax
    mov ecx, [esp + 16]
    mov edx, [esp + 20]
    CALL3 vt_sys_write, ebx, ecx, edx
    cmp eax, [esp + 20]
    jne 8f
    CALL1 vt_sys_close, ebx
    xor eax, eax
    jmp 9f
8:  mov eax, -5
9:  pop esi
    pop ebx
    ret
FUNC vt_main
    push ebx
    push esi
    push edi
    push ebp
    mov ebp, [esp + 24]               # argv
    CALL6 vt_sys_mmap, 0, IMG_SIZE + VALS_SIZE, PROT_RW, "MAP_PRIVATE | MAP_ANON", -1, 0
    cmp eax, -4095
    jae 90f
    mov ebx, eax
    lea esi, [ebx + IMG_SIZE]
    # ---------------- ELF32
    mov dword ptr [esi + HF_IN_TEXT_SIZE*8], code_elf_len
    mov dword ptr [esi + HF_IN_DATA_SIZE*8], 16
    push esi
    call vt_hdr_layout_elf32
    add esp, 4
    push vt_patch_elf32_count
    mov eax, offset vt_patch_elf32
    push eax
    push vt_tmpl_elf32_size
    mov eax, offset vt_tmpl_elf32
    push eax
    push esi
    push ebx
    call vt_hdr_build
    add esp, 24
    lea edi, [ebx + 0x1000]
    mov esi, offset code_elf
    mov ecx, code_elf_len
    rep movsb
    lea esi, [ebx + IMG_SIZE]
    mov edx, [esi + ELF_F_DATA_OFF*8]
    add edx, 16
    mov eax, [ebp + 4]
    CALL3 write_file, eax, ebx, edx
    test eax, eax
    jnz 91f
    # ---------------- PE32 with imports
    mov edi, ebx
    mov ecx, IMG_SIZE
    xor eax, eax
    rep stosb
    lea esi, [ebx + IMG_SIZE]
    mov edi, esi
    mov ecx, VALS_SIZE / 4
    rep stosd
    mov dword ptr [esi + HF_IN_TEXT_SIZE*8], code_pe_len
    mov dword ptr [esi + HF_IN_DATA_SIZE*8], 16
    mov dword ptr [esi + HF_IN_IDATA_SIZE*8], 256
    push esi
    call vt_hdr_layout_pe32
    add esp, 4
    push 2
    mov eax, offset imp_names
    push eax
    mov eax, offset dll_name
    push eax
    push dword ptr [esi + PE_F_IDATA_RVA*8]
    push esi
    mov eax, [esi + PE_F_IDATA_RAWPTR*8]
    add eax, ebx
    push eax
    call vt_pe_imports_build32
    add esp, 24
    push vt_patch_pe32_count
    mov eax, offset vt_patch_pe32
    push eax
    push vt_tmpl_pe32_size
    mov eax, offset vt_tmpl_pe32
    push eax
    push esi
    push ebx
    call vt_hdr_build
    add esp, 24
    lea edi, [ebx + 0x200]
    mov esi, offset code_pe
    mov ecx, code_pe_len
    rep movsb
    lea esi, [ebx + IMG_SIZE]
    mov edx, [esi + PE_F_IDATA_RAWPTR*8]
    add edx, [esi + PE_F_IDATA_RAWSIZE*8]
    mov eax, [ebp + 8]
    CALL3 write_file, eax, ebx, edx
    test eax, eax
    jnz 92f
    xor eax, eax
    jmp 99f
90: mov eax, 90
    jmp 99f
91: mov eax, 91
    jmp 99f
92: mov eax, 92
99: pop ebp
    pop edi
    pop esi
    pop ebx
    ret
FOOTER
