# =============================================================================
# emitter.inc : machine-code emitters, rel32 patching, fix-up table (arch 2.2)
#
# The codegen buffer is [ST_code_base, ST_code_end); ST_code_cur is the write pointer.  EVERY store goes through
# prim_emit_bytes, which checks the room first: no room => ERR_BOOT_002 (prim_fail_region REG_CODE, --arena-mb hint),
# nothing written, ST_code_cur unchanged.  Every emitter returns RAX = address of the FIRST byte it emitted, except
# the rel32 emitters (call/jmp/jcc) which return the address of the 4-byte rel32 field (placeholder 0), and
# prim_e_prologue which returns the address of the imm32 field.  All emitters clobber RAX RCX RDX RSI RDI R8-R11 only.
# Byte sequences are those of docs/vetra/x86_64/1-seed-contract.md sections A and B (see tests/platform/vdk/seed/bytes/).
#
# Fix-up table: ST_patch_base[ST_patch_count], 16-byte records {u64 site_ptr, u64 label_id}, capacity ST_patch_cap.
#   label id: function label = symbol id of the function (prim_sym_index_of); FIX_RODATA / FIX_BSS flag bits (63/62)
#   mark imm64 sites that hold a data/bss OFFSET to be relocated in prim_fix_resolve_all; LABEL_MAIN = the call to main.
#
# Local labels: .Lem_* (code) .Lfx_* (fix-ups).   Tests: prim_st_emit (SELFTEST) at the end of this file.
# =============================================================================
.text

# prim_emit_bytes : RSI = source pointer, RCX = byte count -> RAX = address of the first emitted byte.
#   Bounds check first: cur + n > ST_code_end => ERR_BOOT_002 (never returns), nothing stored.  Byte copy loop.
#   Clobbers RAX RDX RDI R8 (RSI, RCX preserved).
prim_emit_bytes:
    LDS   rax, ST_code_cur
    LDS   rdx, ST_code_end
    mov   r8, rdx
    sub   r8, rax                       # room (cur <= end is an invariant; cur > end borrows)
    jb    .Lem_full
    cmp   rcx, r8
    ja    .Lem_full
    xor   edx, edx
.Lem_copy:
    cmp   rdx, rcx
    jae   .Lem_copied
    movzx edi, byte ptr [rsi + rdx]
    mov   byte ptr [rax + rdx], dil
    inc   rdx
    jmp   .Lem_copy
.Lem_copied:
    lea   rdi, [rax + rcx]
    STS   ST_code_cur, rdi
    ret
.Lem_full:
    mov   edi, REG_CODE
    jmp   prim_fail_region                # never returns

# prim_emit_u8 : DIL = byte.  prim_emit_u16 : DI = word.  prim_emit_u32 : EDI.  prim_emit_u64 : RDI.  (little endian)
#   -> RAX = address of the first emitted byte.  Errors: code buffer full -> ERR_BOOT_002.
prim_emit_u8:
    push  rdi
    mov   rsi, rsp
    mov   ecx, 1
    call  prim_emit_bytes
    pop   rdi
    ret
prim_emit_u16:
    push  rdi
    mov   rsi, rsp
    mov   ecx, 2
    call  prim_emit_bytes
    pop   rdi
    ret
prim_emit_u32:
    push  rdi
    mov   rsi, rsp
    mov   ecx, 4
    call  prim_emit_bytes
    pop   rdi
    ret
prim_emit_u64:
    push  rdi
    mov   rsi, rsp
    mov   ecx, 8
    call  prim_emit_bytes
    pop   rdi
    ret

# ---- fixed byte sequences: CE name, bytes  ->  prim_e_<name>: emit the constant sequence (RAX = first byte) ------
.macro CE name, bytes:vararg
    .pushsection .rodata
.Lec_\name:  .byte \bytes
.Lec_\name\()_end:
    .popsection
prim_e_\name:
    lea   rsi, [rip + .Lec_\name]
    mov   ecx, .Lec_\name\()_end - .Lec_\name
    jmp   prim_emit_bytes
.endm

# Each of the following: purpose = emit the instruction(s) in the comment; no inputs; output RAX = first byte;
# error = code buffer full (ERR_BOOT_002).
CE add_rax_rbx,    0x48, 0x01, 0xD8                                 # add rax, rbx
CE sub_rax_rbx,    0x48, 0x29, 0xD8                                 # sub rax, rbx
CE imul_rax_rbx,   0x48, 0x0F, 0xAF, 0xC3                           # imul rax, rbx
CE and_rax_rbx,    0x48, 0x21, 0xD8                                 # and rax, rbx
CE or_rax_rbx,     0x48, 0x09, 0xD8                                 # or rax, rbx
CE xor_rax_rbx,    0x48, 0x31, 0xD8                                 # xor rax, rbx
CE shl_rax_cl,     0x48, 0xD3, 0xE0                                 # shl rax, cl
CE shr_rax_cl,     0x48, 0xD3, 0xE8                                 # shr rax, cl
CE sar_rax_cl,     0x48, 0xD3, 0xF8                                 # sar rax, cl
CE neg_rax,        0x48, 0xF7, 0xD8                                 # neg rax
CE not_rax,        0x48, 0xF7, 0xD0                                 # not rax
CE cmp_rax_rbx,    0x48, 0x39, 0xD8                                 # cmp rax, rbx
CE test_rax_rax,   0x48, 0x85, 0xC0                                 # test rax, rax
CE cqo_idiv_rbx,   0x48, 0x99, 0x48, 0xF7, 0xFB                     # cqo ; idiv rbx
CE mov_rbx_rax,    0x48, 0x89, 0xC3                                 # mov rbx, rax
CE push_rax,       0x50                                             # push rax
CE pop_rax,        0x58                                             # pop rax
CE pop_rcx,        0x59                                             # pop rcx
CE pop_rdx,        0x5A                                             # pop rdx
CE pop_rsi,        0x5E                                             # pop rsi
CE pop_rdi,        0x5F                                             # pop rdi
CE pop_r8,         0x41, 0x58                                       # pop r8
CE pop_r9,         0x41, 0x59                                       # pop r9
CE load_u8_idx,    0x0F, 0xB6, 0x04, 0x08                           # movzx eax, byte ptr [rax+rcx]
CE store_u8_idx,   0x88, 0x14, 0x08                                 # mov byte ptr [rax+rcx], dl
CE load_i64_ptr,   0x48, 0x8B, 0x00                                 # mov rax, qword ptr [rax]
CE store_i64_ptr,  0x48, 0x89, 0x10                                 # mov qword ptr [rax], rdx
CE epilogue_ret,   0xC9, 0xC3                                       # leave ; ret
CE syscall,        0x0F, 0x05                                       # syscall
CE floor_sign_test,0x48, 0x85, 0xD2, 0x48, 0x89, 0xD1, 0x48, 0x31, 0xD9   # test rdx,rdx ; mov rcx,rdx ; xor rcx,rbx
CE floor_adjust,   0x48, 0xFF, 0xC8, 0x48, 0x01, 0xDA               # dec rax ; add rdx, rbx
CE lea_buf_elem,   0x49, 0x8D, 0x44, 0x0D, 0x00                     # lea rax, [r13+rcx]
CE sys_read,       0xB8, 0x00, 0x00, 0x00, 0x00, 0x0F, 0x05         # mov eax, 0 ; syscall
CE sys_write,      0xB8, 0x01, 0x00, 0x00, 0x00, 0x0F, 0x05         # mov eax, 1 ; syscall
CE sys_close,      0xB8, 0x03, 0x00, 0x00, 0x00, 0x0F, 0x05         # mov eax, 3 ; syscall
CE sys_mmap,       0xB8, 0x09, 0x00, 0x00, 0x00, 0x31, 0xFF, 0xBA, 0x03, 0x00, 0x00, 0x00, 0x41, 0xBA, 0x22, 0x00, 0x00, 0x00, 0x49, 0xC7, 0xC0, 0xFF, 0xFF, 0xFF, 0xFF, 0x45, 0x31, 0xC9, 0x0F, 0x05
                                                                    # mov eax,9; xor edi,edi; mov edx,3; mov r10d,0x22; mov r8,-1; xor r9d,r9d; syscall (RSI = length preloaded)
CE sys_open,       0x48, 0xC7, 0xC7, 0x9C, 0xFF, 0xFF, 0xFF, 0xB8, 0x01, 0x01, 0x00, 0x00, 0x0F, 0x05   # mov rdi,-100 ; mov eax,257 ; syscall
CE sys_exit,       0xB8, 0xE7, 0x00, 0x00, 0x00, 0x0F, 0x05         # mov eax, 231 ; syscall

# ---- immediates --------------------------------------------------------------------------------------------------
# prim_e_mov_rax_imm64 : RDI = value.  Emits  48 B8 <imm64>   (mov rax, imm64).
prim_e_mov_rax_imm64:
    sub   rsp, 16
    mov   word ptr [rsp], 0xB848
    mov   qword ptr [rsp + 2], rdi
    mov   rsi, rsp
    mov   ecx, 10
    call  prim_emit_bytes
    add   rsp, 16
    ret

# prim_e_mov_eax_imm32 : EDI = value (zero-extended into RAX).  Emits  B8 <imm32>.
prim_e_mov_eax_imm32:
    sub   rsp, 16
    mov   byte ptr [rsp], 0xB8
    mov   dword ptr [rsp + 1], edi
    mov   rsi, rsp
    mov   ecx, 5
    call  prim_emit_bytes
    add   rsp, 16
    ret

# prim_e_mov_rax_simm32 : EDI = value, sign-extended into RAX.  Emits  48 C7 C0 <imm32>.
prim_e_mov_rax_simm32:
    sub   rsp, 16
    mov   dword ptr [rsp], 0x00C0C748   # 48 C7 C0 + placeholder byte (overwritten by imm32)
    mov   dword ptr [rsp + 3], edi
    mov   rsi, rsp
    mov   ecx, 7
    call  prim_emit_bytes
    add   rsp, 16
    ret

# prim_e_setcc_movzx : EDI = condition code (4 e, 5 ne, 0xC l, 0xD ge, 0xE le, 0xF g, 2 b, 3 ae, 6 be, 7 a; only the
#   low 4 bits are used).  Emits  0F 90+cc C0 ; 0F B6 C0   (setcc al ; movzx eax, al).
prim_e_setcc_movzx:
    sub   rsp, 16
    and   edi, 15
    or    edi, 0x90
    mov   byte ptr [rsp], 0x0F
    mov   byte ptr [rsp + 1], dil
    mov   byte ptr [rsp + 2], 0xC0
    mov   byte ptr [rsp + 3], 0x0F
    mov   byte ptr [rsp + 4], 0xB6
    mov   byte ptr [rsp + 5], 0xC0
    mov   rsi, rsp
    mov   ecx, 6
    call  prim_emit_bytes
    add   rsp, 16
    ret

# ---- frame slots: disp = -8*(1+slot); disp8 form when disp >= -128 (slot <= 15), else disp32 ----------------------
# .Lem_rbp_op : EDI = slot, EDX = opcode byte, R8D = REX byte, R9D = ModRM reg field already shifted (reg << 3).
#   Emits  REX op ModRM(0x45|reg disp8 | 0x85|reg disp32) disp.   slot > 0x0FFFFFFF => ERR_BOOT_002 "frame too large".
.Lem_rbp_op:
    cmp   edi, 0x0FFFFFFF
    ja    .Lem_frame_big
    sub   rsp, 16
    mov   byte ptr [rsp], r8b
    mov   byte ptr [rsp + 1], dl
    lea   eax, [rdi + 1]
    shl   eax, 3
    neg   eax                           # signed 32-bit displacement
    cmp   eax, -128
    jl    .Lem_rbp32
    mov   edx, r9d
    or    edx, 0x45
    mov   byte ptr [rsp + 2], dl
    mov   byte ptr [rsp + 3], al
    mov   ecx, 4
    jmp   .Lem_rbp_go
.Lem_rbp32:
    mov   edx, r9d
    or    edx, 0x85
    mov   byte ptr [rsp + 2], dl
    mov   dword ptr [rsp + 3], eax
    mov   ecx, 7
.Lem_rbp_go:
    mov   rsi, rsp
    call  prim_emit_bytes
    add   rsp, 16
    ret
.Lem_frame_big:
    FAIL  ERR_BOOT_002, "function frame too large"

# prim_e_load_local : EDI = slot.  mov rax, qword ptr [rbp-8*(1+slot)]   (48 8B 45 d8 | 48 8B 85 d32)
prim_e_load_local:
    mov   edx, 0x8B
    mov   r8d, 0x48
    xor   r9d, r9d
    jmp   .Lem_rbp_op
# prim_e_store_local : EDI = slot.  mov qword ptr [rbp-8*(1+slot)], rax   (48 89 ...)
prim_e_store_local:
    mov   edx, 0x89
    mov   r8d, 0x48
    xor   r9d, r9d
    jmp   .Lem_rbp_op
# prim_e_lea_local : EDI = slot.  lea rax, [rbp-8*(1+slot)]   (48 8D ...)
prim_e_lea_local:
    mov   edx, 0x8D
    mov   r8d, 0x48
    xor   r9d, r9d
    jmp   .Lem_rbp_op

# prim_e_spill_param : EDI = SysV argument number 0..5 (rdi rsi rdx rcx r8 r9), ESI = frame slot.
#   Emits  mov qword ptr [rbp-8*(1+slot)], <argreg>   (48|4C 89 ModRM disp8|disp32).  EDI > 5 => ERR_BOOT_001.
prim_e_spill_param:
    cmp   edi, 5
    ja    .Lem_spill_bad
    lea   rcx, [rip + .Lem_spill_rex]
    movzx r8d, byte ptr [rcx + rdi]
    lea   rcx, [rip + .Lem_spill_reg]
    movzx r9d, byte ptr [rcx + rdi]
    shl   r9d, 3
    mov   edi, esi
    mov   edx, 0x89
    jmp   .Lem_rbp_op
.Lem_spill_bad:
    FAIL  ERR_BOOT_001, "more than 6 parameters"
.section .rodata
.Lem_spill_rex: .byte 0x48, 0x48, 0x48, 0x48, 0x4C, 0x4C
.Lem_spill_reg: .byte 7, 6, 2, 1, 0, 1
.text

# ---- struct fields: offset = 8*index; the struct pointer is in RAX, a stored value in RCX ------------------------
# .Lem_field_op : EDI = field index, EDX = opcode, ESI = ModRM for disp8 (disp32 form = +0x40).
.Lem_field_op:
    cmp   edi, 0x0FFFFFFF
    ja    .Lem_field_big
    sub   rsp, 16
    shl   edi, 3                        # byte offset
    mov   byte ptr [rsp], 0x48
    mov   byte ptr [rsp + 1], dl
    cmp   edi, 127
    ja    .Lem_fld32
    mov   byte ptr [rsp + 2], sil
    mov   byte ptr [rsp + 3], dil
    mov   ecx, 4
    jmp   .Lem_fld_go
.Lem_fld32:
    add   esi, 0x40
    mov   byte ptr [rsp + 2], sil
    mov   dword ptr [rsp + 3], edi
    mov   ecx, 7
.Lem_fld_go:
    mov   rsi, rsp
    call  prim_emit_bytes
    add   rsp, 16
    ret
.Lem_field_big:
    FAIL  ERR_BOOT_002, "struct field index too large"

# prim_e_load_field : EDI = field index.  mov rax, [rax + 8*index]   (48 8B 40 dd | 48 8B 80 d32)
prim_e_load_field:
    mov   edx, 0x8B
    mov   esi, 0x40
    jmp   .Lem_field_op
# prim_e_store_field : EDI = field index.  mov [rax + 8*index], rcx   (48 89 48 dd | 48 89 88 d32)
prim_e_store_field:
    mov   edx, 0x89
    mov   esi, 0x48
    jmp   .Lem_field_op

# ---- prologue / frame ------------------------------------------------------------------------------------------------
# prim_e_prologue : emits  55 48 89 E5 48 81 EC 00 00 00 00  (push rbp ; mov rbp,rsp ; sub rsp, imm32=0);
#   stores the address of the imm32 in ST_frame_fix; RAX = that address.
prim_e_prologue:
    sub   rsp, 16
    mov   dword ptr [rsp], 0xE5894855   # 55 48 89 E5
    mov   dword ptr [rsp + 4], 0x00EC8148 # 48 81 EC (+ byte 7 overwritten below)
    mov   dword ptr [rsp + 7], 0
    mov   rsi, rsp
    mov   ecx, 11
    call  prim_emit_bytes
    add   rsp, 16
    lea   rax, [rax + 7]
    STS   ST_frame_fix, rax
    ret

# prim_frame_patch : RDI = number of 8-byte slots (params + locals).  Writes the frame size round_up(8*slots, 16)
#   into the imm32 at ST_frame_fix  -> RAX = frame size.  Checks the field lies inside the emitted code.
#   Errors: slots > 0x0FFFFFF0 -> ERR_BOOT_002; ST_frame_fix outside the code buffer -> ERR_BOOT_004.
prim_frame_patch:
    cmp   rdi, 0x0FFFFFF0
    ja    .Lem_frame_big
    LDS   rdx, ST_frame_fix
    LDS   rax, ST_code_base
    cmp   rdx, rax
    jb    .Lfx_corrupt
    LDS   rax, ST_code_cur
    sub   rax, 4
    jb    .Lfx_corrupt
    cmp   rdx, rax
    ja    .Lfx_corrupt
    lea   eax, [rdi*8 + 15]
    and   eax, -16
    mov   dword ptr [rdx], eax
    ret

# ---- rel32 branches (placeholder 0; RAX = address of the rel32 field) --------------------------------------------------
# prim_e_call_rel32 : emits E8 00 00 00 00.   prim_e_jmp_rel32 : E9 00 00 00 00.
prim_e_call_rel32:
    sub   rsp, 16
    mov   byte ptr [rsp], 0xE8
    jmp   .Lem_rel_common
prim_e_jmp_rel32:
    sub   rsp, 16
    mov   byte ptr [rsp], 0xE9
.Lem_rel_common:
    mov   dword ptr [rsp + 1], 0
    mov   rsi, rsp
    mov   ecx, 5
    call  prim_emit_bytes
    add   rsp, 16
    inc   rax
    ret

# prim_e_jcc_rel32 : EDI = condition code (low 4 bits).  Emits 0F 80+cc 00 00 00 00 (near form forced).
prim_e_jcc_rel32:
    sub   rsp, 16
    and   edi, 15
    or    edi, 0x80
    mov   byte ptr [rsp], 0x0F
    mov   byte ptr [rsp + 1], dil
    mov   dword ptr [rsp + 2], 0
    mov   rsi, rsp
    mov   ecx, 6
    call  prim_emit_bytes
    add   rsp, 16
    add   rax, 2
    ret

# ---- patching ------------------------------------------------------------------------------------------------------------
# prim_patch_rel32_try : RDI = site (address of a rel32 field inside the emitted code), RSI = target address
#   -> EAX = 0 patched, 4 (= ERR_BOOT_004) when the displacement target-(site+4) does not fit int32 or the site is not
#   inside [ST_code_base, ST_code_cur-4].  On a nonzero result nothing is written.  Never exits.  Clobbers RSI.
prim_patch_rel32_try:
    LDS   rax, ST_code_base
    cmp   rdi, rax
    jb    .Lfx_try_bad
    LDS   rax, ST_code_cur
    sub   rax, 4
    jb    .Lfx_try_bad
    cmp   rdi, rax
    ja    .Lfx_try_bad
    lea   rax, [rdi + 4]
    sub   rsi, rax
    movsxd rax, esi
    cmp   rax, rsi                      # sign-extension round trip must be exact
    jne   .Lfx_try_bad
    mov   dword ptr [rdi], esi
    xor   eax, eax
    ret
.Lfx_try_bad:
    mov   eax, 4
    ret

# prim_patch_rel32 : as prim_patch_rel32_try but FAILs: ERR_BOOT_004 "rel32 displacement out of range".  RAX = 0 on success.
prim_patch_rel32:
    call  prim_patch_rel32_try
    test  eax, eax
    jnz   .Lfx_ovf
    ret
.Lfx_ovf:
    FAIL  ERR_BOOT_004, "rel32 displacement out of range"
.Lfx_corrupt:
    FAIL  ERR_BOOT_004, "corrupt fix-up record"

# prim_fix_add : RDI = site pointer (rel32 field, or imm64 field for FIX_RODATA/FIX_BSS ids), RSI = label id
#   -> RAX = address of the new record.  Errors: ST_patch_count == ST_patch_cap -> ERR_BOOT_002 (REG_PATCH), nothing stored.
prim_fix_add:
    LDS   rax, ST_patch_count
    LDS   rcx, ST_patch_cap
    cmp   rax, rcx
    jae   .Lfx_full
    LDS   rdx, ST_patch_base
    mov   rcx, rax
    shl   rcx, 4
    add   rcx, rdx                      # record address
    mov   qword ptr [rcx + FIX_SITE], rdi
    mov   qword ptr [rcx + FIX_LABEL], rsi
    inc   rax
    STS   ST_patch_count, rax
    mov   rax, rcx
    ret
.Lfx_full:
    mov   edi, REG_PATCH
    jmp   prim_fail_region

# prim_fix_resolve_label : RDI = label id, RSI = target = ABSOLUTE pointer into the code buffer.
#   Patches (prim_patch_rel32) every pending record whose label id equals RDI and removes them (the other records keep
#   their relative order).  RAX = number of records resolved.  Errors: ERR_BOOT_004 on overflow / corrupt site.
prim_fix_resolve_label:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    push  rbp
    mov   r12, rdi                      # label
    mov   r13, rsi                      # target
    LDS   rbx, ST_patch_base
    LDS   r14, ST_patch_count
    xor   r15d, r15d                    # read index
    xor   ebp, ebp                      # write index
.Lfx_rl_loop:
    cmp   r15, r14
    jae   .Lfx_rl_done
    mov   rax, r15
    shl   rax, 4
    add   rax, rbx                      # read record
    mov   rdi, qword ptr [rax + FIX_SITE]
    mov   rdx, qword ptr [rax + FIX_LABEL]
    inc   r15
    cmp   rdx, r12
    je    .Lfx_rl_hit
    mov   rcx, rbp
    shl   rcx, 4
    add   rcx, rbx                      # write record (keep)
    mov   qword ptr [rcx + FIX_SITE], rdi
    mov   qword ptr [rcx + FIX_LABEL], rdx
    inc   rbp
    jmp   .Lfx_rl_loop
.Lfx_rl_hit:
    mov   rsi, r13
    call  prim_patch_rel32
    jmp   .Lfx_rl_loop
.Lfx_rl_done:
    STS   ST_patch_count, rbp
    mov   rax, r14
    sub   rax, rbp
    pop   rbp
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# prim_fix_resolve_all : resolves every remaining record, then empties the table (ST_patch_count = 0).
#   FIX_RODATA (bit 63): the qword at the site holds a data-region OFFSET; ST_rodata_vaddr is added in place.
#   FIX_BSS    (bit 62): the qword at the site holds a bss OFFSET; ST_bss_vaddr is added in place.
#   LABEL_MAIN: still pending => ERR_BOOT_004 "function main is not defined".
#   Function label (symbol id): the symbol is looked up; SYM_ADDR == -1 (undefined) => ERR_BOOT_004
#   "function <name> is not defined" (name copied from the source text); a defined one (defensive) is patched to
#   ST_code_base + SYM_ADDR.  Sites are checked to lie inside the emitted code; bad record => ERR_BOOT_004.
#   Call after prim_elf_layout (which sets the two vaddrs).  RAX = 0.
prim_fix_resolve_all:
    push  rbx
    push  r12
    push  r13
    xor   r12d, r12d                    # read index
.Lfx_ra_loop:
    LDS   rax, ST_patch_count
    cmp   r12, rax
    jae   .Lfx_ra_done
    LDS   rbx, ST_patch_base
    mov   rcx, r12
    shl   rcx, 4
    add   rbx, rcx                      # record
    inc   r12
    mov   rdi, qword ptr [rbx + FIX_SITE]
    mov   r13, qword ptr [rbx + FIX_LABEL]
    bt    r13, 63
    jc    .Lfx_ra_rodata
    bt    r13, 62
    jc    .Lfx_ra_bss
    mov   rax, LABEL_MAIN
    cmp   r13, rax
    je    .Lfx_ra_nomain
    # function label: symbol id -> record
    mov   rdi, r13
    call  prim_sym_rec_at
    test  rax, rax
    jz    .Lfx_corrupt
    cmp   qword ptr [rax + SYM_KIND], SYM_FN
    jne   .Lfx_corrupt
    mov   rcx, qword ptr [rax + SYM_ADDR]
    cmp   rcx, -1
    je    .Lfx_ra_undef
    LDS   rsi, ST_code_base
    add   rsi, rcx                      # target
    mov   rdi, qword ptr [rbx + FIX_SITE]
    call  prim_patch_rel32
    jmp   .Lfx_ra_loop
.Lfx_ra_rodata:
    call  .Lfx_site8_check
    LDS   rax, ST_rodata_vaddr
    add   qword ptr [rdi], rax
    jmp   .Lfx_ra_loop
.Lfx_ra_bss:
    call  .Lfx_site8_check
    LDS   rax, ST_bss_vaddr
    add   qword ptr [rdi], rax
    jmp   .Lfx_ra_loop
.Lfx_ra_done:
    xor   eax, eax
    STS   ST_patch_count, rax
    pop   r13
    pop   r12
    pop   rbx
    ret
.Lfx_ra_nomain:
    FAIL  ERR_BOOT_004, "function main is not defined"
.Lfx_ra_undef:
    # build "function <name> is not defined" in .Lfx_msg (name clamped to MAX_IDENT)
    lea   rdi, [rip + .Lfx_msg]
    lea   rsi, [rip + .Lfx_s_fn]
    call  .Lfx_cat
    mov   rcx, qword ptr [rax + SYM_NAMELEN]
    cmp   rcx, MAX_IDENT
    jbe   .Lfx_ra_nl
    mov   ecx, MAX_IDENT
.Lfx_ra_nl:
    LDS   rsi, ST_src_base
    add   rsi, qword ptr [rax + SYM_NAMEOFF]
    xor   edx, edx
.Lfx_ra_nc:
    cmp   rdx, rcx
    jae   .Lfx_ra_nd
    movzx r8d, byte ptr [rsi + rdx]
    mov   byte ptr [rdi + rdx], r8b
    inc   rdx
    jmp   .Lfx_ra_nc
.Lfx_ra_nd:
    add   rdi, rdx
    lea   rsi, [rip + .Lfx_s_undef]
    call  .Lfx_cat
    mov   byte ptr [rdi], 0
    mov   edi, ERR_BOOT_004
    lea   rsi, [rip + .Lfx_msg]
    jmp   prim_fatal

# .Lfx_site8_check : RDI = site; the 8 bytes at the site must lie inside [ST_code_base, ST_code_cur] else ERR_BOOT_004.
#   Preserves RDI.  Clobbers RAX.
.Lfx_site8_check:
    LDS   rax, ST_code_base
    cmp   rdi, rax
    jb    .Lfx_corrupt
    LDS   rax, ST_code_cur
    sub   rax, 8
    jb    .Lfx_corrupt
    cmp   rdi, rax
    ja    .Lfx_corrupt
    ret

# .Lfx_cat : RSI = NUL-terminated source string, RDI = destination -> RDI advanced; RAX preserved.  Clobbers RSI, R8.
.Lfx_cat:
    movzx r8d, byte ptr [rsi]
    test  r8d, r8d
    jz    .Lfx_cat_end
    mov   byte ptr [rdi], r8b
    inc   rdi
    inc   rsi
    jmp   .Lfx_cat
.Lfx_cat_end:
    ret

.section .rodata
.Lfx_s_fn:    .asciz "function "
.Lfx_s_undef: .asciz " is not defined"
.bss
.Lfx_msg:     .skip 128                 # "function " (9) + name (<= 60) + " is not defined" (15) + NUL
.text

# =============================================================================
# prim_st_emit : in-binary self-test of 08/09 (SELFTEST only). EAX = number of failed tests; prints one line per test
#   ("emit:<name>" byte goldens, "fix:<name>", "sym:<name>").  Saves and restores the whole STATE block; uses a private
#   scratch code buffer, patch table and the symbol scratch of symbols.inc.  Fatal paths (buffer full, table full,
#   rel32 overflow through prim_patch_rel32, unresolved functions) are run by tests/platform/vdk/seed/symtab/run.sh (driver).
# =============================================================================
.ifdef SELFTEST
.include "../../../../tests/platform/vdk/seed/bytes/expect.inc"
.set EMT_CODE,  (1 << 20)               # scratch code buffer bytes
.set EMT_PATCH, 65536                   # fix-up records

# .Lemt_check : EDI = 1 pass / 0 fail, RSI = name.  Prints and counts (counter in memory).
.Lemt_check:
    push  rbx
    mov   ebx, edi
    mov   rdi, rsi
    mov   esi, ebx
    call  prim_st_report
    test  ebx, ebx
    jnz   .Lemt_ck_ok
    inc   qword ptr [rip + .Lemt_fails]
.Lemt_ck_ok:
    pop   rbx
    ret

# .Lemt_cmp : RDI = name, RSI = expected bytes, EDX = length -> compares ST_code_base..ST_code_cur with the expected
#   bytes (length must match exactly), reports, then rewinds ST_code_cur to ST_code_base.
.Lemt_cmp:
    LDS   rax, ST_code_base
    LDS   rcx, ST_code_cur
    sub   rcx, rax                      # emitted length
    cmp   rcx, rdx
    jne   .Lemt_cmp_bad
    xor   ecx, ecx
.Lemt_cmp_l:
    cmp   ecx, edx
    jae   .Lemt_cmp_ok
    movzx r8d, byte ptr [rax + rcx]
    cmp   r8b, byte ptr [rsi + rcx]
    jne   .Lemt_cmp_bad
    inc   ecx
    jmp   .Lemt_cmp_l
.Lemt_cmp_ok:
    mov   esi, 1
    jmp   .Lemt_cmp_rep
.Lemt_cmp_bad:
    xor   esi, esi
.Lemt_cmp_rep:
    mov   edx, esi
    mov   rsi, rdi
    mov   edi, edx
    call  .Lemt_check
    LDS   rax, ST_code_base
    STS   ST_code_cur, rax
    ret

# CMPX name : compare what was emitted so far with the golden .Lbx_<name> (see tests/platform/vdk/seed/bytes/expect.inc)
.macro CMPX name
    lea   rdi, [rip + .Lemt_n_\name]
    lea   rsi, [rip + .Lbx_\name]
    mov   edx, BXL_\name
    call  .Lemt_cmp
    .pushsection .rodata
.Lemt_n_\name: .asciz "emit:\name"
    .popsection
.endm
.macro BXC name, fn
    call  \fn
    CMPX  \name
.endm
.macro BXA name, fn, val
    mov   rdi, \val
    call  \fn
    CMPX  \name
.endm
# BXS name, fn : emit twice-argument form (rdi = a, rsi = b)
.macro BXB name, fn, a, b
    mov   rdi, \a
    mov   rsi, \b
    call  \fn
    CMPX  \name
.endm
# FX name : report "fix:<name>" with ZF set by the preceding compare (equal = pass)
.macro FX name
    sete  dil
    movzx edi, dil
    lea   rsi, [rip + .Lemt_f_\@]
    call  .Lemt_check
    .pushsection .rodata
.Lemt_f_\@: .asciz "fix:\name"
    .popsection
.endm
.macro FXR name                         # result already in EDI
    lea   rsi, [rip + .Lemt_f_\@]
    call  .Lemt_check
    .pushsection .rodata
.Lemt_f_\@: .asciz "fix:\name"
    .popsection
.endm

# .Lemt_rewind : ST_code_cur := ST_code_base
.Lemt_rewind:
    LDS   rax, ST_code_base
    STS   ST_code_cur, rax
    ret

prim_st_emit:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    # ---- save the STATE block, set up scratch regions --------------------------------------------------------
    lea   rsi, [rip + STATE]
    lea   rdi, [rip + .Lemt_s0save]
    mov   ecx, ST_SIZE / 8
.Lemt_sv:
    mov   rax, qword ptr [rsi]
    mov   qword ptr [rdi], rax
    add   rsi, 8
    add   rdi, 8
    dec   ecx
    jnz   .Lemt_sv
    mov   qword ptr [rip + .Lemt_fails], 0
    lea   rax, [rip + .Lemt_code]
    STS   ST_code_base, rax
    STS   ST_code_cur, rax
    add   rax, EMT_CODE
    STS   ST_code_end, rax
    lea   rax, [rip + .Lemt_patch]
    STS   ST_patch_base, rax
    mov   eax, EMT_PATCH
    STS   ST_patch_cap, rax
    xor   eax, eax
    STS   ST_patch_count, rax

    # ================= byte goldens: seed contract rows (section A, B) =================================
    BXA   mov_rax_imm64, prim_e_mov_rax_imm64, 0x1122334455667788
    BXA   mov_eax_imm32, prim_e_mov_eax_imm32, 0x12345678
    BXA   mov_rax_simm32, prim_e_mov_rax_simm32, -5
    BXC   add, prim_e_add_rax_rbx
    BXC   sub, prim_e_sub_rax_rbx
    BXC   imul, prim_e_imul_rax_rbx
    BXC   and, prim_e_and_rax_rbx
    BXC   or, prim_e_or_rax_rbx
    BXC   xor, prim_e_xor_rax_rbx
    BXC   shl, prim_e_shl_rax_cl
    BXC   shr, prim_e_shr_rax_cl
    BXC   sar, prim_e_sar_rax_cl
    BXC   neg, prim_e_neg_rax
    BXC   not, prim_e_not_rax
    BXC   cmp, prim_e_cmp_rax_rbx
    BXA   sete, prim_e_setcc_movzx, 4
    BXA   setne, prim_e_setcc_movzx, 5
    BXA   setl, prim_e_setcc_movzx, 0xC
    BXA   setle, prim_e_setcc_movzx, 0xE
    BXA   setg, prim_e_setcc_movzx, 0xF
    BXA   setge, prim_e_setcc_movzx, 0xD
    BXA   setb, prim_e_setcc_movzx, 2
    BXA   setae, prim_e_setcc_movzx, 3
    BXA   setcc_be, prim_e_setcc_movzx, 6
    BXA   setcc_a, prim_e_setcc_movzx, 7
    call  prim_e_test_rax_rax
    mov   edi, 4
    call  prim_e_setcc_movzx
    CMPX  not_logical
    BXC   test, prim_e_test_rax_rax
    BXC   cqo_idiv, prim_e_cqo_idiv_rbx
    BXC   floor_sign, prim_e_floor_sign_test
    BXC   floor_adjust, prim_e_floor_adjust
    BXC   load_u8_idx, prim_e_load_u8_idx
    BXC   store_u8_idx, prim_e_store_u8_idx
    BXC   load_i64_ptr, prim_e_load_i64_ptr
    BXC   store_i64_ptr, prim_e_store_i64_ptr
    BXA   lea_local_disp8, prim_e_lea_local, 1
    BXA   load_local_disp8, prim_e_load_local, 0
    BXA   store_local_disp8, prim_e_store_local, 0
    BXA   load_local_disp32, prim_e_load_local, 24
    BXC   lea_buf_elem, prim_e_lea_buf_elem
    BXA   load_field, prim_e_load_field, 3
    # spill row: three parameters -> slots 0..2
    xor   edi, edi
    xor   esi, esi
    call  prim_e_spill_param
    mov   edi, 1
    mov   esi, 1
    call  prim_e_spill_param
    mov   edi, 2
    mov   esi, 2
    call  prim_e_spill_param
    CMPX  spill_params
    BXC   epilogue, prim_e_epilogue_ret
    call  prim_e_push_rax
    call  prim_e_pop_rcx
    CMPX  push_pop
    BXC   sys_read, prim_e_sys_read
    BXC   sys_write, prim_e_sys_write
    BXC   sys_close, prim_e_sys_close
    BXC   sys_mmap, prim_e_sys_mmap
    BXC   sys_open, prim_e_sys_open
    BXC   sys_exit, prim_e_sys_exit
    # prologue row of the seed table is the imm8 example `sub rsp, 64`; the emitted form is the imm32 placeholder
    # (docs/.vetra/platform/vdk/seed/INTERFACES.md): prologue_imm32, then prim_frame_patch(8 slots) must give the `sub rsp, 64` frame (imm32 form).
    call  prim_e_prologue
    CMPX  prologue_imm32
    call  prim_e_prologue
    mov   edi, 8
    call  prim_frame_patch
    cmp   eax, 64
    FX    frame_patch_returns_64
    CMPX  prologue_patched_64
    call  prim_e_prologue
    mov   edi, 5                            # 5 slots = 40 bytes -> rounded to 48
    call  prim_frame_patch
    cmp   eax, 48
    FX    frame_patch_round16
    call  .Lemt_rewind
    call  prim_e_prologue
    mov   rcx, rax
    LDS   rax, ST_frame_fix
    cmp   rax, rcx
    FX    prologue_frame_fix_recorded
    LDS   rax, ST_frame_fix
    LDS   rdx, ST_code_base
    add   rdx, 7
    cmp   rax, rdx
    FX    prologue_fix_addr_is_base_plus_7
    call  .Lemt_rewind

    # ================= byte goldens: boundary and extra forms (tests/platform/vdk/seed/bytes/extra.spec) =============
    BXC   mov_rbx_rax, prim_e_mov_rbx_rax
    BXC   push_rax, prim_e_push_rax
    BXC   pop_rax, prim_e_pop_rax
    BXC   pop_rcx, prim_e_pop_rcx
    BXC   pop_rdx, prim_e_pop_rdx
    BXC   pop_rsi, prim_e_pop_rsi
    BXC   pop_rdi, prim_e_pop_rdi
    BXC   pop_r8, prim_e_pop_r8
    BXC   pop_r9, prim_e_pop_r9
    BXC   syscall, prim_e_syscall
    BXA   mov_eax_imm32_max, prim_e_mov_eax_imm32, 0xFFFFFFFF
    BXA   mov_eax_imm32_zero, prim_e_mov_eax_imm32, 0
    BXA   mov_rax_simm32_min, prim_e_mov_rax_simm32, 0x80000000
    BXA   mov_rax_simm32_m1, prim_e_mov_rax_simm32, 0xFFFFFFFF
    BXA   mov_rax_imm64_m1, prim_e_mov_rax_imm64, -1
    BXA   mov_rax_imm64_0, prim_e_mov_rax_imm64, 0
    BXA   mov_rax_imm64_hi, prim_e_mov_rax_imm64, 0x8000000000000000
    BXA   load_local_s15, prim_e_load_local, 15
    BXA   load_local_s16, prim_e_load_local, 16
    BXA   store_local_s15, prim_e_store_local, 15
    BXA   store_local_s16, prim_e_store_local, 16
    BXA   store_local_s24, prim_e_store_local, 24
    BXA   lea_local_s0, prim_e_lea_local, 0
    BXA   lea_local_s15, prim_e_lea_local, 15
    BXA   lea_local_s16, prim_e_lea_local, 16
    BXA   lea_local_s24, prim_e_lea_local, 24
    BXA   load_field_i0, prim_e_load_field, 0
    BXA   load_field_i15, prim_e_load_field, 15
    BXA   load_field_i16, prim_e_load_field, 16
    BXA   store_field_i0, prim_e_store_field, 0
    BXA   store_field_i3, prim_e_store_field, 3
    BXA   store_field_i15, prim_e_store_field, 15
    BXA   store_field_i16, prim_e_store_field, 16
    BXB   spill_rcx_s3, prim_e_spill_param, 3, 3
    BXB   spill_r8_s4, prim_e_spill_param, 4, 4
    BXB   spill_r9_s5, prim_e_spill_param, 5, 5
    BXB   spill_rdi_s16, prim_e_spill_param, 0, 16
    BXB   spill_r8_s20, prim_e_spill_param, 4, 20
    BXC   call_ph, prim_e_call_rel32
    BXA   jcc_ph_ne, prim_e_jcc_rel32, 5
    BXA   jcc_ph_l, prim_e_jcc_rel32, 0xC
    BXC   jmp_ph, prim_e_jmp_rel32

    # ================= returned addresses (rel32 field / first byte) ======================================
    call  prim_e_call_rel32
    mov   rcx, rax
    LDS   rax, ST_code_base
    inc   rax
    cmp   rax, rcx
    FX    call_returns_rel32_field_addr
    call  .Lemt_rewind
    mov   edi, 5
    call  prim_e_jcc_rel32
    mov   rcx, rax
    LDS   rax, ST_code_base
    add   rax, 2
    cmp   rax, rcx
    FX    jcc_returns_rel32_field_addr
    call  .Lemt_rewind
    mov   edi, 0xAB
    call  prim_emit_u8
    mov   rcx, rax
    LDS   rax, ST_code_base
    cmp   rax, rcx
    FX    emit_u8_returns_first_addr
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_base
    inc   rcx
    cmp   rax, rcx
    FX    emit_u8_advances_by_1

    # ================= raw emitters: little-endian order, widths ==========================================
    call  .Lemt_rewind
    mov   edi, 0xAB
    call  prim_emit_u8
    mov   edi, 0xBEEF
    call  prim_emit_u16
    mov   edi, 0x01020304
    call  prim_emit_u32
    mov   rdi, 0x1122334455667788
    call  prim_emit_u64
    lea   rsi, [rip + .Lemt_raw_src]
    mov   ecx, 3
    call  prim_emit_bytes
    lea   rdi, [rip + .Lemt_n_raw]
    lea   rsi, [rip + .Lemt_raw_exp]
    mov   edx, 18
    call  .Lemt_cmp
    # zero-length emit_bytes: no change
    call  .Lemt_rewind
    lea   rsi, [rip + .Lemt_raw_src]
    xor   ecx, ecx
    call  prim_emit_bytes
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_base
    cmp   rax, rcx
    FX    emit_bytes_zero_length

    # ================= buffer bound: filling to the last byte is fine ======================================
    LDS   rax, ST_code_end
    mov   qword ptr [rip + .Lemt_saved_end], rax
    LDS   rax, ST_code_base
    add   rax, 3
    STS   ST_code_end, rax
    call  prim_e_add_rax_rbx                  # exactly 3 bytes into 3 bytes of room
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_end
    cmp   rax, rcx
    FX    code_exact_fill_ok
    xor   ecx, ecx
    lea   rsi, [rip + .Lemt_raw_src]
    call  prim_emit_bytes                     # 0 bytes at the very end: still fine
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_end
    cmp   rax, rcx
    FX    code_zero_emit_at_end_ok
    mov   rax, qword ptr [rip + .Lemt_saved_end]
    STS   ST_code_end, rax
    call  .Lemt_rewind

    # ================= patch_rel32: forward and backward, exact bytes ======================================
    call  prim_e_call_rel32
    mov   r12, rax                          # site
    lea   rsi, [r12 + 4 + 0x12C]
    mov   rdi, r12
    call  prim_patch_rel32
    test  eax, eax
    FX    patch_returns_0
    CMPX  call
    call  prim_e_jmp_rel32
    mov   r12, rax
    lea   rsi, [r12 + 4 + 0x12C]
    mov   rdi, r12
    call  prim_patch_rel32
    CMPX  jmp
    mov   edi, 4
    call  prim_e_jcc_rel32
    mov   r12, rax
    lea   rsi, [r12 + 4 + 0x12C]
    mov   rdi, r12
    call  prim_patch_rel32
    CMPX  jcc
    call  prim_e_call_rel32                   # backward: target = the call instruction itself
    mov   r12, rax
    lea   rsi, [r12 - 1]
    mov   rdi, r12
    call  prim_patch_rel32
    CMPX  call_back
    # forward over 10 bytes of code: disp = 10
    call  prim_e_call_rel32
    mov   r12, rax
    mov   rdi, 0x1122334455667788
    call  prim_emit_u64
    mov   edi, 0x9090
    call  prim_emit_u16
    mov   rdi, r12
    LDS   rsi, ST_code_cur
    call  prim_patch_rel32
    cmp   dword ptr [r12], 10
    FX    patch_forward_disp_10
    call  .Lemt_rewind
    # int32 range edges through the non-fatal variant
    call  prim_e_call_rel32
    mov   r12, rax
    mov   rdi, r12
    mov   rax, 0x7FFFFFFF
    lea   rsi, [r12 + 4]
    add   rsi, rax
    call  prim_patch_rel32_try
    test  eax, eax
    FX    try_max_pos_ok
    cmp   dword ptr [r12], 0x7FFFFFFF
    FX    try_max_pos_bytes
    mov   rdi, r12
    mov   rax, 0x80000000
    lea   rsi, [r12 + 4]
    add   rsi, rax
    call  prim_patch_rel32_try
    cmp   eax, 4
    FX    try_over_pos_is_4
    cmp   dword ptr [r12], 0x7FFFFFFF       # untouched on failure
    FX    try_over_pos_no_write
    mov   rdi, r12
    mov   rax, -0x80000000
    lea   rsi, [r12 + 4]
    add   rsi, rax
    call  prim_patch_rel32_try
    test  eax, eax
    FX    try_min_neg_ok
    cmp   dword ptr [r12], 0x80000000
    FX    try_min_neg_bytes
    mov   rdi, r12
    mov   rax, -0x80000000
    lea   rsi, [r12 + 3]
    add   rsi, rax
    call  prim_patch_rel32_try
    cmp   eax, 4
    FX    try_under_neg_is_4
    # site outside the emitted code is rejected (4), never written
    LDS   rdi, ST_code_base
    sub   rdi, 8
    mov   rsi, rdi
    call  prim_patch_rel32_try
    cmp   eax, 4
    FX    try_site_below_base
    LDS   rdi, ST_code_cur
    sub   rdi, 3
    LDS   rsi, ST_code_base
    call  prim_patch_rel32_try
    cmp   eax, 4
    FX    try_site_past_cur_minus_4
    LDS   rdi, ST_code_cur
    sub   rdi, 4
    LDS   rsi, ST_code_base
    call  prim_patch_rel32_try
    test  eax, eax
    FX    try_site_last_field_ok
    call  .Lemt_rewind

    # ================= fix-up table: 65,536 records, resolve_label, order, removal =========================
    LDS   rdi, ST_code_base                 # zero the region the sites point into
    mov   ecx, (4 * 65536 + 16) / 8
.Lemt_zero:
    mov   qword ptr [rdi], 0
    add   rdi, 8
    dec   ecx
    jnz   .Lemt_zero
    LDS   rax, ST_code_base
    add   rax, 4 * 65536 + 16
    STS   ST_code_cur, rax                  # pretend that much code exists so the sites are valid
    xor   r12d, r12d
.Lemt_fa:
    LDS   rdi, ST_code_base
    lea   rdi, [rdi + r12*4]
    mov   esi, 7
    mov   eax, r12d
    xor   edx, edx
    mov   ecx, 1000
    div   ecx
    test  edx, edx
    jnz   .Lemt_fa_l
    mov   esi, 9                            # every 1000th record gets label 9
.Lemt_fa_l:
    call  prim_fix_add
    inc   r12d
    cmp   r12d, 65536
    jb    .Lemt_fa
    LDS   rax, ST_patch_count
    cmp   rax, 65536
    FX    fix_add_65536_ok
    LDS   rdi, ST_patch_base
    mov   rax, qword ptr [rdi + 16*65535 + FIX_SITE]
    LDS   rcx, ST_code_base
    add   rcx, 4 * 65535
    cmp   rax, rcx
    FX    fix_last_record_site
    LDS   rdi, ST_code_base
    mov   esi, 7
    LDS   rax, ST_code_base
    lea   rsi, [rax + 300000]
    mov   edi, 7
    call  prim_fix_resolve_label
    cmp   rax, 65536 - 66
    FX    resolve_label_count
    LDS   rax, ST_patch_count
    cmp   rax, 66
    FX    resolve_label_removed
    LDS   rax, ST_code_base
    cmp   dword ptr [rax + 4], 299992       # site base+4: 300000 - 8
    FX    resolve_label_patched_first
    LDS   rax, ST_code_base
    cmp   dword ptr [rax + 4 * 65535], 37856    # 300000 - (4*65535 + 4)
    FX    resolve_label_patched_last
    LDS   rax, ST_code_base
    cmp   dword ptr [rax], 0                # label 9 sites stay unpatched
    FX    resolve_label_other_untouched
    LDS   rdi, ST_patch_base
    mov   rcx, qword ptr [rdi + 16*2 + FIX_SITE]
    LDS   rax, ST_code_base
    add   rax, 8000
    cmp   rcx, rax
    FX    resolve_label_keeps_order
    LDS   rax, ST_code_base
    lea   rsi, [rax + 300000]
    mov   edi, 9
    call  prim_fix_resolve_label
    cmp   rax, 66
    FX    resolve_label_second
    LDS   rax, ST_patch_count
    test  rax, rax
    FX    resolve_label_all_removed
    xor   edi, edi
    mov   esi, 5
    call  prim_fix_resolve_label              # no such label: 0 resolved
    test  eax, eax
    FX    resolve_label_none

    # ================= resolve_all: rodata / bss / defined function ======================================
    call  .Lsyt_reset                       # symbol scratch for the function label
    LDS   rax, ST_code_base
    mov   qword ptr [rax + 64], 0x10
    mov   qword ptr [rax + 80], 0x20
    mov   rcx, 0x500000
    STS   ST_rodata_vaddr, rcx
    mov   rcx, 0x600000
    STS   ST_bss_vaddr, rcx
    lea   rdi, [rax + 64]
    mov   rsi, FIX_RODATA
    call  prim_fix_add
    LDS   rax, ST_code_base
    lea   rdi, [rax + 80]
    mov   rsi, FIX_BSS
    call  prim_fix_add
    lea   r13, [rip + .Lsyt_src]
    mov   byte ptr [r13], 'f'
    mov   rdi, r13
    mov   esi, 1
    call  prim_fnv1a64
    mov   rsi, rax
    mov   edi, SYM_FN
    xor   edx, edx
    mov   rcx, r13
    mov   r8d, 1
    call  prim_sym_insert
    mov   qword ptr [rax + SYM_ADDR], 100
    mov   rdi, rax
    call  prim_sym_index_of
    mov   rsi, rax                          # label id = symbol id
    LDS   rdi, ST_code_base
    add   rdi, 40
    call  prim_fix_add
    call  prim_fix_resolve_all
    LDS   rax, ST_code_base
    cmp   qword ptr [rax + 64], 0x500010
    FX    resolve_all_rodata_added
    LDS   rax, ST_code_base
    cmp   qword ptr [rax + 80], 0x600020
    FX    resolve_all_bss_added
    LDS   rax, ST_code_base
    cmp   dword ptr [rax + 40], 56          # (base+100) - (base+40+4)
    FX    resolve_all_defined_fn_patched
    LDS   rax, ST_patch_count
    test  rax, rax
    FX    resolve_all_empties_table

    # ================= symbol table ======================================================================
    call  prim_st_symtab_part
    add   qword ptr [rip + .Lemt_fails], rax

    # ---- restore STATE, return the failure count ----------------------------------------------------------------
    lea   rdi, [rip + STATE]
    lea   rsi, [rip + .Lemt_s0save]
    mov   ecx, ST_SIZE / 8
.Lemt_rs:
    mov   rax, qword ptr [rsi]
    mov   qword ptr [rdi], rax
    add   rsi, 8
    add   rdi, 8
    dec   ecx
    jnz   .Lemt_rs
    mov   rax, qword ptr [rip + .Lemt_fails]
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

.section .rodata
.Lemt_raw_src: .byte 0xC1, 0xC2, 0xC3
.Lemt_raw_exp: .byte 0xAB, 0xEF, 0xBE, 0x04, 0x03, 0x02, 0x01, 0x88, 0x77, 0x66, 0x55, 0x44, 0x33, 0x22, 0x11, 0xC1, 0xC2, 0xC3
.Lemt_n_raw:   .asciz "emit:raw_u8_u16_u32_u64_bytes"
.bss
.balign 4096
.Lemt_s0save:   .skip ST_SIZE
.balign 4096
.Lemt_code:     .skip EMT_CODE
.balign 16
.Lemt_patch:    .skip EMT_PATCH * 16
.balign 8
.Lemt_fails:    .skip 8
.Lemt_saved_end: .skip 8
.text
.endif
