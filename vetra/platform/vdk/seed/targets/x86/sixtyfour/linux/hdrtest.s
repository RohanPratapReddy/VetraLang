# hdrtest.s : native test of the container writers (x86_64 linux only; not part of the kit images).
# Usage: hdrtest ELF_OUT PE_OUT MACHO_OUT   - writes a minimal "exit(42)" program in each container format.
# The ELF output runs on this host and must exit with status 42; the PE and Mach-O outputs are parsed with llvm-readobj by the test runner.
.include "target.inc"
.include "common/x86_64.inc"
.include "common/unix_consts.inc"
.include "common/hdr_data.inc"
.include "common/hdr_build_x86_64.inc"
SECT_RODATA
code_elf: .byte 0xbf, 0x2a, 0, 0, 0, 0xb8, 0x3c, 0, 0, 0, 0x0f, 0x05
.set code_elf_len, 12
code_pe:  .byte 0xb9, 0x2a, 0, 0, 0, 0xc3                    # mov ecx, 42 ; ret  (never executed here)
.set code_pe_len, 6
dll_name: .asciz "kernel32.dll"
imp0:     .asciz "ExitProcess"
imp1:     .asciz "WriteFile"
.balign 8
imp_names: .quad imp0, imp1
.text
.set BUF, 0
.set VALS, 0x20000
.set VALS_SIZE, 0x400
.set IMG_SIZE, 0x40000

# write_file(path, buf, len) -> 0 / -errno
LFUNC write_file
    push rbx
    push r12
    push r13
    mov r12, rsi
    mov r13, rdx
    mov esi, O_WRONLY | O_CREAT | O_TRUNC
    mov edx, 0755
    call vt_sys_open
    test rax, rax
    js 9f
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call vt_sys_write
    cmp rax, r13
    jne 8f
    mov rdi, rbx
    call vt_sys_close
    xor eax, eax
    jmp 9f
8:  mov rax, -5
9:  pop r13
    pop r12
    pop rbx
    ret

# zero_buf(base) : clear IMG_SIZE bytes
LFUNC zero_buf
    mov rdx, rdi
    mov ecx, IMG_SIZE
    xor eax, eax
    rep stosb
    mov rax, rdx
    ret

# copy_bytes(dst, src, n)
LFUNC copy_bytes
    mov rcx, rdx
    rep movsb
    ret

FUNC vt_interp_resume
    ret

FUNC vt_main
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r15, rsi                                # argv
    xor edi, edi
    mov esi, IMG_SIZE + VALS_SIZE
    mov edx, PROT_RW
    mov ecx, MAP_PRIVATE | MAP_ANON
    mov r8, -1
    xor r9d, r9d
    call vt_sys_mmap
    cmp rax, -4095
    jae 90f
    mov rbx, rax                                # image buffer
    lea r12, [rbx + IMG_SIZE]                   # values array
    # ---------------- ELF64
    mov rdi, rbx
    call zero_buf
    lea rdi, [r12]
    xor eax, eax
    mov ecx, VALS_SIZE
    rep stosb
    mov qword ptr [r12 + HF_IN_TEXT_SIZE*8], code_elf_len
    mov qword ptr [r12 + HF_IN_DATA_SIZE*8], 16
    mov rdi, r12
    call vt_hdr_layout_elf64
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rip + vt_tmpl_elf64]
    mov ecx, vt_tmpl_elf64_size
    lea r8, [rip + vt_patch_elf64]
    mov r9d, vt_patch_elf64_count
    call vt_hdr_build
    lea rdi, [rbx + 0x1000]
    lea rsi, [rip + code_elf]
    mov edx, code_elf_len
    call copy_bytes
    mov rdi, [r15 + 8]
    mov rsi, rbx
    mov rdx, [r12 + ELF_F_DATA_OFF*8]
    add rdx, 16
    call write_file
    test rax, rax
    jnz 91f
    # ---------------- PE32+ with an import table (kernel32!ExitProcess, WriteFile)
    mov rdi, rbx
    call zero_buf
    lea rdi, [r12]
    xor eax, eax
    mov ecx, VALS_SIZE
    rep stosb
    mov qword ptr [r12 + HF_IN_TEXT_SIZE*8], code_pe_len
    mov qword ptr [r12 + HF_IN_DATA_SIZE*8], 16
    mov qword ptr [r12 + HF_IN_IDATA_SIZE*8], 256
    mov rdi, r12
    call vt_hdr_layout_pe64
    # imports are built into the .idata raw data
    mov rax, [r12 + PE_F_IDATA_RAWPTR*8]
    lea rdi, [rbx + rax]
    mov rsi, r12
    mov rdx, [r12 + PE_F_IDATA_RVA*8]
    lea rcx, [rip + dll_name]
    lea r8, [rip + imp_names]
    mov r9d, 2
    sub rsp, 8
    push 1
    call vt_pe_imports_build
    add rsp, 16
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rip + vt_tmpl_pe64]
    mov ecx, vt_tmpl_pe64_size
    lea r8, [rip + vt_patch_pe64]
    mov r9d, vt_patch_pe64_count
    call vt_hdr_build
    lea rdi, [rbx + 0x200]
    lea rsi, [rip + code_pe]
    mov edx, code_pe_len
    call copy_bytes
    mov rdi, [r15 + 16]
    mov rsi, rbx
    mov rdx, [r12 + PE_F_IDATA_RAWPTR*8]
    add rdx, [r12 + PE_F_IDATA_RAWSIZE*8]
    call write_file
    test rax, rax
    jnz 92f
    # ---------------- Mach-O x86_64
    mov rdi, rbx
    call zero_buf
    lea rdi, [r12]
    xor eax, eax
    mov ecx, VALS_SIZE
    rep stosb
    mov qword ptr [r12 + HF_IN_TEXT_SIZE*8], code_elf_len
    mov qword ptr [r12 + HF_IN_DATA_SIZE*8], 16
    mov rdi, r12
    call vt_hdr_layout_macho64
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rip + vt_tmpl_macho64]
    mov ecx, vt_tmpl_macho64_size
    lea r8, [rip + vt_patch_macho64]
    mov r9d, vt_patch_macho64_count
    call vt_hdr_build
    lea rdi, [rbx + 0x1000]
    lea rsi, [rip + code_elf]
    mov edx, code_elf_len
    call copy_bytes
    mov rdi, [r15 + 24]
    mov rsi, rbx
    mov rdx, [r12 + MO_F_DATA_FILEOFF*8]
    add rdx, [r12 + MO_F_DATA_FILESIZE*8]
    call write_file
    test rax, rax
    jnz 93f
    xor eax, eax
    jmp 99f
90: mov eax, 90
    jmp 99f
91: mov eax, 91
    jmp 99f
92: mov eax, 92
    jmp 99f
93: mov eax, 93
99: pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
FOOTER
