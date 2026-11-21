# =============================================================================
# arena.inc : the single mmap arena and its five regions (contract: docs/.vetra/platform/vdk/seed/INTERFACES.md arena; master 3.1)
# Reused/tested source: docs/vetra/x86_64/4-std-core-file-others.md snippet 2 (vt_arena_init mmap call).
# The regions are carved by constant arithmetic (no bump allocator is needed). Never PROT_EXEC.
# DEBUG guard pages (optional in the contract) are NOT implemented: they would need a gap between the regions and thus
# change the layout; no mprotect is ever issued.
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# prim_arena_init: RDI = arena_mb (must be in [ARENA_MB_DEFAULT .. ARENA_MB_MAX] = [17 .. 64], else prim_usage / exit 2)  ->  RAX = 0.
# size[i] = round_up_4096(default[i] * arena_mb / 17) (integer division) for REG_SRC, SYM, CODE, PATCH, DATA in that order;
# regions are contiguous in index order starting at the mmap base; ONE mmap of the total (anonymous, private, RW).
# Fills ST_arena_mb/base/len, ST_reg_base[i], ST_reg_size[i] and the convenience fields:
#   ST_src_base, ST_sym_base, ST_sym_cap (largest power of two <= sym_size/64), ST_patch_base,
#   ST_patch_cap (= patch_size/16), ST_code_base/cur(=base)/end, ST_data_base/cur(=base)/end.
# The mapping is zero-filled by the kernel. Errors: mmap failure -> ERR_BOOT_002 if errno = ENOMEM (arena cannot be mapped,
# e.g. ulimit -v), ERR_BOOT_006 otherwise; message "cannot map arena: errno N". Clobbers all scratch registers.
# ---------------------------------------------------------------------------------------------
prim_arena_init:
    cmp   rdi, ARENA_MB_DEFAULT
    jb    prim_usage
    cmp   rdi, ARENA_MB_MAX
    ja    prim_usage
    push  rbx
    push  r12
    push  r13
    mov   r12, rdi                      # arena_mb
    STS   ST_arena_mb, rdi
    xor   ebx, ebx                      # running total
    xor   r13d, r13d                    # region index
    lea   r9, [rip + .Larena_defaults]
    lea   r10, [rip + STATE]
.Larena_size_loop:
    mov   rax, qword ptr [r9 + r13*8]
    mul   r12
    mov   ecx, ARENA_MB_DEFAULT
    xor   edx, edx
    div   rcx
    add   rax, 4095
    and   rax, -4096
    mov   qword ptr [r10 + ST_reg_size + r13*8], rax
    mov   qword ptr [r10 + ST_reg_base + r13*8], rbx    # temporarily: offset inside the arena
    add   rbx, rax
    inc   r13
    cmp   r13, NREGIONS
    jb    .Larena_size_loop
    mov   rdi, rbx
    STS   ST_arena_len, rbx
    call  prim_sys_mmap
    cmp   rax, -4095
    jae   .Larena_mapfail
    STS   ST_arena_base, rax
    lea   r10, [rip + STATE]
    xor   r13d, r13d
.Larena_base_loop:
    add   qword ptr [r10 + ST_reg_base + r13*8], rax
    inc   r13
    cmp   r13, NREGIONS
    jb    .Larena_base_loop
    # convenience fields
    mov   rax, qword ptr [r10 + ST_reg_base + REG_SRC*8]
    STS   ST_src_base, rax
    mov   rax, qword ptr [r10 + ST_reg_base + REG_SYM*8]
    STS   ST_sym_base, rax
    mov   rcx, qword ptr [r10 + ST_reg_size + REG_SYM*8]
    shr   rcx, 6
    bsr   rcx, rcx                      # size >= 4096 so the value is never 0
    mov   eax, 1
    shl   rax, cl
    STS   ST_sym_cap, rax
    mov   rax, qword ptr [r10 + ST_reg_base + REG_PATCH*8]
    STS   ST_patch_base, rax
    mov   rax, qword ptr [r10 + ST_reg_size + REG_PATCH*8]
    shr   rax, 4
    STS   ST_patch_cap, rax
    mov   rax, qword ptr [r10 + ST_reg_base + REG_CODE*8]
    STS   ST_code_base, rax
    STS   ST_code_cur, rax
    add   rax, qword ptr [r10 + ST_reg_size + REG_CODE*8]
    STS   ST_code_end, rax
    mov   rax, qword ptr [r10 + ST_reg_base + REG_DATA*8]
    STS   ST_data_base, rax
    STS   ST_data_cur, rax
    add   rax, qword ptr [r10 + ST_reg_size + REG_DATA*8]
    STS   ST_data_end, rax
    pop   r13
    pop   r12
    pop   rbx
    xor   eax, eax
    ret
.Larena_mapfail:
    neg   rax
    mov   rdx, rax
    lea   rsi, [rip + .Larena_msg]
    mov   edi, ERR_BOOT_006
    cmp   rdx, 12                       # ENOMEM
    jne   prim_fatal_errno
    mov   edi, ERR_BOOT_002
    jmp   prim_fatal_errno

.section .rodata
.balign 8
.Larena_defaults: .quad SZ_SRC, SZ_SYM, SZ_CODE, SZ_PATCH, SZ_DATA
.Larena_msg:      .asciz "cannot map arena"
.text

.ifdef SELFTEST
# prim_stb_arena: arena sizing for 17 / 32 / 64 MiB (known answers computed independently with exact integer arithmetic),
# contiguity, caps, cur/end, usage-free range. Each case maps a fresh (lazily committed) arena. Returns EAX = failures.
prim_stb_arena:
    push  rbx
    push  r12
    push  r13
    xor   r12d, r12d
    mov   edi, 17
    call  prim_arena_init
    test  rax, rax
    STB_ZF "arena.17.rc"
    lea   rbx, [rip + .Lstb_arena17]
    call  .Lstb_arena_check
    mov   edi, 32
    call  prim_arena_init
    lea   rbx, [rip + .Lstb_arena32]
    call  .Lstb_arena_check
    mov   edi, 64
    call  prim_arena_init
    lea   rbx, [rip + .Lstb_arena64]
    call  .Lstb_arena_check
    mov   eax, r12d
    pop   r13
    pop   r12
    pop   rbx
    ret

# .Lstb_arena_check: RBX = expected {size[5], sym_cap, patch_cap, total}; compares against STATE after prim_arena_init.
.Lstb_arena_check:
    push  r13
    lea   r10, [rip + STATE]
    xor   r13d, r13d
.Lstb_arena_cmp:
    mov   rax, qword ptr [r10 + ST_reg_size + r13*8]
    cmp   rax, qword ptr [rbx + r13*8]
    STB_ZF "arena.region_size"
    lea   r10, [rip + STATE]
    inc   r13
    cmp   r13, NREGIONS
    jb    .Lstb_arena_cmp
    # contiguity: base[i+1] = base[i] + size[i]; base[0] = arena_base
    LDS   rax, ST_arena_base
    cmp   rax, qword ptr [r10 + ST_reg_base]
    STB_ZF "arena.base0"
    lea   r10, [rip + STATE]
    xor   r13d, r13d
.Lstb_arena_contig:
    mov   rax, qword ptr [r10 + ST_reg_base + r13*8]
    add   rax, qword ptr [r10 + ST_reg_size + r13*8]
    mov   rcx, qword ptr [r10 + ST_reg_base + r13*8 + 8]
    cmp   r13, NREGIONS - 1
    jb    .Lstb_arena_ctg_cmp
    LDS   rcx, ST_arena_base
    add   rcx, qword ptr [rbx + 7*8]     # the last region ends at base + total
.Lstb_arena_ctg_cmp:
    cmp   rax, rcx
    STB_ZF "arena.contiguous"
    lea   r10, [rip + STATE]
    inc   r13
    cmp   r13, NREGIONS
    jb    .Lstb_arena_contig
    LDS   rax, ST_sym_cap
    cmp   rax, qword ptr [rbx + 5*8]
    STB_ZF "arena.sym_cap"
    LDS   rax, ST_patch_cap
    cmp   rax, qword ptr [rbx + 6*8]
    STB_ZF "arena.patch_cap"
    LDS   rax, ST_arena_len
    cmp   rax, qword ptr [rbx + 7*8]
    STB_ZF "arena.len"
    LDS   rax, ST_code_end
    LDS   rcx, ST_code_base
    sub   rax, rcx
    cmp   rax, qword ptr [rbx + 2*8]
    STB_ZF "arena.code_span"
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_base
    cmp   rax, rcx
    STB_ZF "arena.code_cur_at_base"
    LDS   rax, ST_data_end
    LDS   rcx, ST_data_base
    sub   rax, rcx
    cmp   rax, qword ptr [rbx + 4*8]
    STB_ZF "arena.data_span"
    LDS   rax, ST_data_cur
    LDS   rcx, ST_data_base
    cmp   rax, rcx
    STB_ZF "arena.data_cur_at_base"
    LDS   rax, ST_src_base
    LDS   rcx, ST_arena_base
    cmp   rax, rcx
    STB_ZF "arena.src_base"
    # the last byte of the whole arena is writable (the mapping really is that large)
    LDS   rax, ST_arena_base
    add   rax, qword ptr [rbx + 7*8]
    mov   byte ptr [rax - 1], 0x5A
    cmp   byte ptr [rax - 1], 0x5A
    STB_ZF "arena.last_byte_writable"
    pop   r13
    ret

.section .rodata
.balign 8
# region sizes (src, sym, code, patch, data), sym_cap, patch_cap, total
.Lstb_arena17: .quad 4194304, 2097152, 8388608, 1048576, 2097152, 32768, 65536, 17825792
.Lstb_arena32: .quad 7897088, 3948544, 15794176, 1974272, 3948544, 32768, 123392, 33562624
.Lstb_arena64: .quad 15794176, 7897088, 31584256, 3948544, 7897088, 65536, 246784, 67121152
.text
.endif
