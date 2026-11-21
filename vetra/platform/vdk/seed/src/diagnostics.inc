# =============================================================================
# diagnostics.inc : diagnostics, usage, region-full reporting (contract: docs/.vetra/platform/vdk/seed/INTERFACES.md diagnostics)
# Reused/tested source: docs/vetra/x86_64/4-std-core-file-others.md snippet 1 (vt_err_boot_line), 2-conventions-cli.md snippet 8 (prim_fail).
# Diagnostic line (stderr):  [ERR_BOOT_0nn] <message> (<srcname>:<ST_tok_line>)\n   then exit(1).
# With an errno:             [ERR_BOOT_0nn] <message>: errno <N> (<srcname>:<line>)\n
# srcname is ST_srcname, or "<args>" while it is still unset. The line is ST_tok_line (0 for file-level errors).
# All text is fixed or derived deterministically (no addresses, no time, no environment).
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# prim_fatal: EDI = ERR_BOOT number (1..99), RSI = NUL-terminated message  ->  never returns (exit 1).
# Target of the FAIL macro. Equivalent to prim_fatal_errno with errno 0. Messages longer than 300 bytes are cut.
# ---------------------------------------------------------------------------------------------
prim_fatal:
    xor   edx, edx
    # fallthrough

# ---------------------------------------------------------------------------------------------
# prim_fatal_errno: EDI = ERR_BOOT number, RSI = message, RDX = errno (positive; 0 = none; a negative value is negated)
#   ->  never returns (exit 1). Builds the whole line in a 1 KiB stack buffer (prefix 15 + message <= 300 + errno 28 +
#   source name <= 400 + line <= 20 + 4 fits), writes it to fd 2 with prim_write_all, then exit_group(1).
# ---------------------------------------------------------------------------------------------
prim_fatal_errno:
    sub   rsp, 1024
    mov   r13d, edi                     # tag
    mov   r14, rsi                      # message
    mov   r15, rdx                      # errno
    test  r15, r15
    jns   .Lerr_pos
    neg   r15
.Lerr_pos:
    mov   r12, rsp                      # write cursor
    lea   rsi, [rip + .Lerr_prefix]
    mov   rdi, r12
    mov   edx, 64
    call  .Lerr_put
    mov   r12, rax
    mov   eax, r13d                     # two decimal digits of the tag (tag < 100)
    xor   edx, edx
    mov   ecx, 10
    div   ecx
    add   al, '0'
    add   dl, '0'
    mov   byte ptr [r12], al
    mov   byte ptr [r12 + 1], dl
    mov   word ptr [r12 + 2], 0x205D    # "] "
    add   r12, 4
    mov   rdi, r12
    mov   rsi, r14
    mov   edx, 300
    call  .Lerr_put
    mov   r12, rax
    test  r15, r15
    jz    .Lerr_noerrno
    mov   rdi, r12
    lea   rsi, [rip + .Lerr_errno]
    mov   edx, 16
    call  .Lerr_put
    mov   rdi, rax
    mov   rsi, r15
    call  .Lerr_dec
    mov   r12, rax
.Lerr_noerrno:
    mov   rdi, r12
    lea   rsi, [rip + .Lerr_open]
    mov   edx, 4
    call  .Lerr_put
    mov   r12, rax
    LDS   rsi, ST_srcname
    test  rsi, rsi
    jnz   .Lerr_have_name
    lea   rsi, [rip + .Lerr_noname]
.Lerr_have_name:
    mov   rdi, r12
    mov   edx, 400
    call  .Lerr_put
    mov   byte ptr [rax], ':'
    lea   rdi, [rax + 1]
    LDS   rsi, ST_tok_line
    call  .Lerr_dec
    mov   word ptr [rax], 0x0A29        # ")\n"
    add   rax, 2
    mov   rdx, rax
    sub   rdx, rsp
    mov   rsi, rsp
    mov   edi, 2
    call  prim_write_all
    mov   edi, EXIT_DIAG
    jmp   prim_sys_exit

# .Lerr_put (private): RDI = dst, RSI = NUL-terminated src, RDX = max bytes  ->  RAX = dst + bytes copied (NUL not copied)
#   Control bytes (< 0x20 and 0x7F) are copied as '?' (no log-line injection through names). When the source is longer than
#   the maximum, the visible marker "..." is appended (3 extra bytes of room are required beyond RDX).
.Lerr_put:
    mov   rax, rdi
.Lerr_put_loop:
    movzx ecx, byte ptr [rsi]
    test  ecx, ecx
    jz    .Lerr_put_done
    test  rdx, rdx
    jz    .Lerr_put_trunc
    cmp   cl, 0x20
    jb    .Lerr_put_q
    cmp   cl, 0x7F
    jne   .Lerr_put_store
.Lerr_put_q:
    mov   cl, '?'
.Lerr_put_store:
    mov   byte ptr [rax], cl
    inc   rax
    inc   rsi
    dec   rdx
    jmp   .Lerr_put_loop
.Lerr_put_trunc:
    mov   word ptr [rax], 0x2E2E
    mov   byte ptr [rax + 2], '.'
    add   rax, 3
.Lerr_put_done:
    ret

# .Lerr_dec (private): RDI = dst (>= 20 bytes room), RSI = unsigned value  ->  RAX = dst + digits written
.Lerr_dec:
    push  rdi
    mov   rdi, rsi
    mov   rsi, qword ptr [rsp]
    call  prim_utoa
    pop   rdi
    add   rax, rdi
    ret

# ---------------------------------------------------------------------------------------------
# prim_usage: no inputs; prints the usage text to fd 2 and exit(2). Never returns.
# ---------------------------------------------------------------------------------------------
prim_usage:
    mov   edi, 2
    lea   rsi, [rip + .Lerr_usage_text]
    mov   edx, .Lerr_usage_end - .Lerr_usage_text
    call  prim_write_all
    mov   edi, EXIT_USAGE
    jmp   prim_sys_exit

# ---------------------------------------------------------------------------------------------
# prim_fail_region: RDI = region index (REG_*)  ->  never returns. Same as prim_fail_region_need with an unknown need (RSI = 0).
# ---------------------------------------------------------------------------------------------
prim_fail_region:
    xor   esi, esi
    # fallthrough

# ---------------------------------------------------------------------------------------------
# prim_fail_region_need: RDI = region index (REG_*), RSI = bytes needed (0 = unknown)  ->  never returns. ERR_BOOT_002.
#   N = current --arena-mb (ST_arena_mb, 17 if unset); size_i(M) = round_up_4096(default_i * M / 17) exactly as prim_arena_init.
#   The hint number is only printed when it is TRUE:
#   * source buffer, need known (the whole input was measured): smallest M in N+1..64 with size_src(M) >= need ->
#       "source buffer full; --arena-mb M would suffice"; none -> "source is S bytes; --arena-mb 64 is the maximum and is not enough"
#   * symbol table: need unknown (the program may simply have more symbols), so no sufficiency is claimed: K = smallest M in N+1..64
#     whose ST_sym_cap (largest power of two <= size/64) exceeds the current one, i.e. size_sym(M) >= 128 * current ST_sym_cap ->
#     "symbol table full; --arena-mb K enlarges it" (K = 34 for N < 34); none (N >= 34) -> "symbol table full (maximum 32768 live symbols)"
#   * any other region (code, patch, data) or unknown need: the need is not known at the point of overflow, so no sufficiency is
#     claimed: smallest M with size(M) >= 2*size(N), else 64 when N < 64 ->  "<name> full; --arena-mb M enlarges it"; N = 64 ->
#     "<name> full; --arena-mb 64 is the maximum"
#   Region names: source buffer, symbol table, code buffer, patch table, data buffer (index >= NREGIONS: "region").
# ---------------------------------------------------------------------------------------------
prim_fail_region_need:
    sub   rsp, 224
    mov   rbx, rdi                      # region index
    mov   r15, rsi                      # bytes needed
    lea   rsi, [rip + .Lerr_rname_bad]
    cmp   rdi, NREGIONS
    jae   .Lerr_fr_name
    lea   rax, [rip + .Lerr_rnames]
    mov   rsi, qword ptr [rax + rdi*8]
.Lerr_fr_name:
    mov   rdi, rsp
    mov   edx, 40
    call  .Lerr_put
    mov   r12, rax                      # write cursor (after the name)
    cmp   rbx, NREGIONS
    jb    .Lerr_fr_idx_ok
    xor   ebx, ebx
    xor   r15d, r15d
.Lerr_fr_idx_ok:
    LDS   r13, ST_arena_mb
    test  r13, r13
    jnz   .Lerr_fr_mb
    mov   r13d, ARENA_MB_DEFAULT
.Lerr_fr_mb:
    xor   r14d, r14d                    # 1 = exact (a printed number really suffices)
    lea   r10, [rip + STATE]
    cmp   rbx, REG_SYM
    jne   .Lerr_fr_notsym
    mov   r15, qword ptr [r10 + ST_sym_cap]
    shl   r15, 7                        # size needed for the next power-of-two capacity: 64 * 2 * cap
    jmp   .Lerr_fr_search               # not exact: more capacity does not guarantee the program fits
.Lerr_fr_notsym:
    test  r15, r15
    jz    .Lerr_fr_approx
    cmp   rbx, REG_SRC
    jne   .Lerr_fr_approx
    mov   r14d, 1
    jmp   .Lerr_fr_search
.Lerr_fr_approx:
    mov   r15, qword ptr [r10 + ST_reg_size + rbx*8]
    add   r15, r15                      # at least double the current region
.Lerr_fr_search:
    lea   r9, [rip + .Larena_defaults]
    lea   r8, [r13 + 1]                 # candidate M
.Lerr_fr_loop:
    cmp   r8, ARENA_MB_MAX
    ja    .Lerr_fr_none
    mov   rax, qword ptr [r9 + rbx*8]
    mul   r8
    mov   ecx, ARENA_MB_DEFAULT
    xor   edx, edx
    div   rcx
    add   rax, 4095
    and   rax, -4096
    cmp   rax, r15
    jae   .Lerr_fr_found
    inc   r8
    jmp   .Lerr_fr_loop
.Lerr_fr_found:
    jmp   .Lerr_fr_emit                 # R8 = M
.Lerr_fr_none:
    cmp   rbx, REG_SYM
    je    .Lerr_fr_symmax
    cmp   r13, ARENA_MB_MAX
    jae   .Lerr_fr_max
    test  r14d, r14d
    jnz   .Lerr_fr_max
    mov   r8d, ARENA_MB_MAX             # approximate regions: the largest arena is the only larger choice
.Lerr_fr_emit:
    mov   rdi, r12
    lea   rsi, [rip + .Lerr_full]
    mov   edx, 32
    call  .Lerr_put
    mov   rdi, rax
    mov   rsi, r8
    call  .Lerr_dec
    lea   rsi, [rip + .Lerr_suffice]
    lea   rcx, [rip + .Lerr_enlarges]
    test  r14d, r14d
    cmovz rsi, rcx
    mov   rdi, rax
    mov   edx, 40
    call  .Lerr_put
    jmp   .Lerr_fr_done
.Lerr_fr_max:
    # source with a known need that no arena can hold
    cmp   rbx, REG_SRC
    jne   .Lerr_fr_max_plain
    test  r15, r15
    jz    .Lerr_fr_max_plain
    cmp   r14d, 1
    jne   .Lerr_fr_max_plain
    mov   rdi, rsp
    lea   rsi, [rip + .Lerr_srcis]
    mov   edx, 20
    call  .Lerr_put
    mov   rdi, rax
    mov   rsi, r15
    call  .Lerr_dec
    mov   rdi, rax
    lea   rsi, [rip + .Lerr_notenough]
    mov   edx, 64
    call  .Lerr_put
    jmp   .Lerr_fr_done
.Lerr_fr_symmax:
    mov   rdi, r12
    lea   rsi, [rip + .Lerr_symmax]
    mov   edx, 60
    call  .Lerr_put
    jmp   .Lerr_fr_done
.Lerr_fr_max_plain:
    mov   rdi, r12
    lea   rsi, [rip + .Lerr_full]
    mov   edx, 32
    call  .Lerr_put
    mov   rdi, rax
    lea   rsi, [rip + .Lerr_max64]
    mov   edx, 40
    call  .Lerr_put
    jmp   .Lerr_fr_done
.Lerr_fr_done:
    mov   byte ptr [rax], 0
    mov   edi, ERR_BOOT_002
    mov   rsi, rsp
    jmp   prim_fatal

.section .rodata
.Lerr_prefix:   .asciz "[ERR_BOOT_0"
.Lerr_errno:    .asciz ": errno "
.Lerr_open:     .asciz " ("
.Lerr_noname:   .asciz "<args>"
.Lerr_full:     .asciz " full; --arena-mb "
.Lerr_suffice:  .asciz " would suffice"
.Lerr_enlarges: .asciz " enlarges it"
.Lerr_max64:    .asciz "64 is the maximum"
.Lerr_symmax:   .asciz " full (maximum 32768 live symbols)"
.Lerr_srcis:    .asciz "source is "
.Lerr_notenough: .asciz " bytes; --arena-mb 64 is the maximum and is not enough"
.Lerr_rname_bad: .asciz "region"
.Lerr_rname0:   .asciz "source buffer"
.Lerr_rname1:   .asciz "symbol table"
.Lerr_rname2:   .asciz "code buffer"
.Lerr_rname3:   .asciz "patch table"
.Lerr_rname4:   .asciz "data buffer"
.balign 8
.Lerr_rnames:   .quad .Lerr_rname0, .Lerr_rname1, .Lerr_rname2, .Lerr_rname3, .Lerr_rname4
.Lerr_usage_text:
    .ascii "usage: primitive_x86_64 <source> -o <output> [--arena-mb N] [--eol-semicolons]\n"
    .ascii "  <source> is argv[1]; -o must be argv[2]; <output> is argv[3]; options follow.\n"
    .ascii "  --arena-mb N : arena size in MiB, 17..64 (default 17)\n"
.Lerr_usage_end:
.text
