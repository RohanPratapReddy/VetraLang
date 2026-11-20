# =============================================================================
# symbols.inc : symbol table (open addressing), scopes, struct/field records (master 15.3, D-3)
#
# Table: ST_sym_base, ST_sym_cap 64-byte slots (cap is a power of two), linear probing, never deletes.
# A slot is EMPTY iff its SYM_KIND qword is 0 (the arena is zero-filled); every inserted record therefore has a
# non-zero kind (SYM_FN..SYM_FIELD).  Load factor is capped at 50%: inserting when ST_sym_count >= cap/2 is
# ERR_BOOT_002 (region message with the --arena-mb hint), so a probe always meets an empty slot.
#
# Key of a symbol = prim_hash_mix(name hash, scope) (hash ^ scope*golden; scope 0 = globals keeps the hash).  The KEY
# is what SYM_HASH holds.  Two names are the same symbol iff key AND length AND the identifier TEXT are equal; the
# text is compared against the source region (SYM_NAMEOFF is an offset from ST_src_base), never the hash alone.
# Same name + same key implies same scope (the mix multiplier is odd, so scope -> mix is injective).
#
# Scope ids: 0 = global; function ordinal (small, from 1) for locals/params; STRUCT scope for the fields of a struct
# = 2^32 + (slot index of the struct record) (prim_scope_of_struct), so the two id spaces can never collide.
# The "symbol id" of a record is its slot index (prim_sym_index_of); it is stable (no deletion, no rehash) and
# deterministic (FNV is fixed), and it is what SYM_TYPE's high 32 bits / fix-up function label ids refer to.
#
# Local labels: .Lsy_*   Tests: prim_st_symtab_part (SELFTEST, called by prim_st_emit in emitter.inc).
# =============================================================================
.text

# prim_sym_find : RDI = name hash (FNV-1a64), RSI = scope id, RDX = name ptr (source text), RCX = name length
#   -> RAX = record address, or 0 when absent.
#   Probes from prim_sym_index(key, cap) linearly; stops at the first empty slot.  Name text compared bytewise.
#   Clobbers RCX RDX RSI RDI R8-R11 (callee-saved registers preserved).  Errors: none.
prim_sym_find:
    push  rbx
    push  r12
    push  r13
    mov   r12, rdx                      # name ptr
    mov   r9, rcx                       # name len (prim_hash_mix / prim_sym_index do not touch R9)
    call  prim_hash_mix                   # RAX = key
    mov   rbx, rax
    LDS   rsi, ST_sym_cap
    test  rsi, rsi
    jz    .Lsy_f_none
    mov   r13, rsi                      # probe budget = cap
    mov   rdi, rbx
    call  prim_sym_index                  # RAX = initial slot
    LDS   r10, ST_sym_base
    LDS   r11, ST_sym_cap
    dec   r11                           # slot mask
    LDS   r8, ST_src_base
.Lsy_f_probe:
    mov   rdx, rax
    shl   rdx, 6
    add   rdx, r10                      # RDX = record
    cmp   qword ptr [rdx + SYM_KIND], 0
    je    .Lsy_f_none                   # empty slot ends the chain
    cmp   qword ptr [rdx + SYM_HASH], rbx
    jne   .Lsy_f_next
    cmp   qword ptr [rdx + SYM_NAMELEN], r9
    jne   .Lsy_f_next
    mov   rdi, qword ptr [rdx + SYM_NAMEOFF]
    add   rdi, r8                       # stored name text
    xor   ecx, ecx
.Lsy_f_cmp:
    cmp   rcx, r9
    jae   .Lsy_f_hit
    movzx esi, byte ptr [rdi + rcx]
    cmp   sil, byte ptr [r12 + rcx]
    jne   .Lsy_f_next
    inc   rcx
    jmp   .Lsy_f_cmp
.Lsy_f_hit:
    mov   rax, rdx
    jmp   .Lsy_f_ret
.Lsy_f_next:
    inc   rax
    and   rax, r11
    dec   r13
    jnz   .Lsy_f_probe
.Lsy_f_none:
    xor   eax, eax
.Lsy_f_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# prim_sym_insert : RDI = kind (SYM_FN..SYM_FIELD, must be non-zero), RSI = name hash, RDX = scope id,
#   RCX = name ptr (pointer INTO the source region), R8 = name length
#   -> RAX = the new record: all qwords zero except SYM_HASH (= key), SYM_KIND, SYM_NAMEOFF (= ptr - ST_src_base),
#   SYM_NAMELEN.  ST_sym_count is incremented.  The caller checks for redefinition with prim_sym_find first.
#   Errors: ST_sym_count >= ST_sym_cap/2 (50% load) -> ERR_BOOT_002 (region SYM full, --arena-mb hint), before any store.
#   Clobbers RCX RDX RSI RDI R8-R11.
prim_sym_insert:
    push  rbx
    push  r12
    push  r13
    push  r14
    LDS   rax, ST_sym_cap
    shr   rax, 1
    LDS   r9, ST_sym_count
    cmp   r9, rax
    jae   .Lsy_i_full
    mov   r12, rdi                      # kind
    mov   r13, rcx                      # name ptr
    mov   r14, r8                       # name len
    mov   rdi, rsi                      # hash
    mov   rsi, rdx                      # scope
    call  prim_hash_mix
    mov   rbx, rax                      # key
    LDS   rsi, ST_sym_cap
    mov   rdi, rbx
    call  prim_sym_index                  # RAX = initial slot
    LDS   r10, ST_sym_base
    LDS   r11, ST_sym_cap
    dec   r11
.Lsy_i_probe:
    mov   rdx, rax
    shl   rdx, 6
    add   rdx, r10
    cmp   qword ptr [rdx + SYM_KIND], 0
    je    .Lsy_i_slot
    inc   rax
    and   rax, r11
    jmp   .Lsy_i_probe                  # terminates: at most 50% of the slots are in use
.Lsy_i_slot:
    xor   eax, eax
    mov   qword ptr [rdx + SYM_ADDR], rax
    mov   qword ptr [rdx + SYM_SIZE], rax
    mov   qword ptr [rdx + SYM_NPARAM], rax
    mov   qword ptr [rdx + SYM_TYPE], rax
    mov   qword ptr [rdx + SYM_HASH], rbx
    mov   qword ptr [rdx + SYM_KIND], r12
    LDS   rax, ST_src_base
    sub   r13, rax
    mov   qword ptr [rdx + SYM_NAMEOFF], r13
    mov   qword ptr [rdx + SYM_NAMELEN], r14
    LDS   rax, ST_sym_count
    inc   rax
    STS   ST_sym_count, rax
    mov   rax, rdx
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.Lsy_i_full:
    mov   edi, REG_SYM
    jmp   prim_fail_region                # never returns

# prim_sym_lookup : RDI = name hash, RSI = name ptr, RDX = name length
#   -> RAX = record found in scope ST_scope, else in scope 0 (globals), else 0.
#   Clobbers RCX RDX RSI RDI R8-R11.  Errors: none.
prim_sym_lookup:
    push  r12
    push  r13
    push  r14
    mov   r12, rdi
    mov   r13, rsi
    mov   r14, rdx
    LDS   rsi, ST_scope
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
    test  rax, rax
    jnz   .Lsy_l_ret
    LDS   rsi, ST_scope
    test  rsi, rsi
    jz    .Lsy_l_ret                    # already searched scope 0
    mov   rdi, r12
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
.Lsy_l_ret:
    pop   r14
    pop   r13
    pop   r12
    ret

# prim_sym_index_of : RDI = record -> RAX = symbol id (slot index of the record).  Clobbers RAX only.
prim_sym_index_of:
    mov   rax, rdi
    LDS   rdx, ST_sym_base
    sub   rax, rdx
    shr   rax, 6
    ret

# prim_sym_rec_at : RDI = symbol id (slot index) -> RAX = record address, or 0 if id >= ST_sym_cap.
#   The record may be empty (kind 0); callers use ids obtained from prim_sym_index_of.  Clobbers RDX.
prim_sym_rec_at:
    xor   eax, eax
    LDS   rdx, ST_sym_cap
    cmp   rdi, rdx
    jae   .Lsy_r_ret
    mov   rax, rdi
    shl   rax, 6
    LDS   rdx, ST_sym_base
    add   rax, rdx
.Lsy_r_ret:
    ret

# prim_scope_of_struct : RDI = struct record -> RAX = scope id of its fields = 2^32 + symbol id (never equals a
#   function ordinal).  Clobbers RDX.
prim_scope_of_struct:
    call  prim_sym_index_of
    mov   rdx, 0x100000000
    or    rax, rdx
    ret

# prim_struct_add_field : RDI = struct record, RSI = field name hash, RDX = name ptr, RCX = name length
#   -> RAX = new SYM_FIELD record (in the struct's scope), or 0 when the struct already has a field of that name.
#   The field gets SYM_ADDR = byte offset = struct SYM_SIZE before the call (8 * field index; fields are 8 bytes,
#   master 2.1); struct SYM_SIZE += 8 and SYM_NPARAM (field count) += 1.  SYM_TYPE of the field is left 0 for the caller.
#   Errors: table full -> ERR_BOOT_002.  Clobbers RCX RDX RSI RDI R8-R11.
prim_struct_add_field:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   rbx, rdi
    mov   r12, rsi
    mov   r13, rdx
    mov   r14, rcx
    call  prim_scope_of_struct
    mov   r15, rax                      # field scope
    mov   rdi, r12
    mov   rsi, r15
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
    test  rax, rax
    jnz   .Lsy_a_dup
    mov   edi, SYM_FIELD
    mov   rsi, r12
    mov   rdx, r15
    mov   rcx, r13
    mov   r8, r14
    call  prim_sym_insert
    mov   rcx, qword ptr [rbx + SYM_SIZE]
    mov   qword ptr [rax + SYM_ADDR], rcx
    add   rcx, 8
    mov   qword ptr [rbx + SYM_SIZE], rcx
    inc   qword ptr [rbx + SYM_NPARAM]
    jmp   .Lsy_a_ret
.Lsy_a_dup:
    xor   eax, eax
.Lsy_a_ret:
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# prim_struct_find_field : RDI = struct record, RSI = field name hash, RDX = name ptr, RCX = name length
#   -> RAX = field record or 0.  Clobbers RCX RDX RSI RDI R8-R11.
prim_struct_find_field:
    push  r12
    push  r13
    push  r14
    mov   r12, rsi
    mov   r13, rdx
    mov   r14, rcx
    call  prim_scope_of_struct
    mov   rdi, r12
    mov   rsi, rax
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
    pop   r14
    pop   r13
    pop   r12
    ret

.ifndef RELEASE
# prim_dump_symbols : debug dump to fd 1 of every live symbol, in SLOT order (deterministic: fixed hash), one line:
#   <kind> <name> key=0x<16 hex> addr=<signed dec> size=<dec> np=<dec> type=<dec>\n
#   kind is fn|struct|buf|local|param|field (or k<number>).  Used by --dump-symbols (the integrator wires it).
#   Clobbers everything caller-saved.  Errors: none (a failed write ends the dump).
prim_dump_symbols:
    push  rbx
    push  r12
    push  r13
    push  r14
    sub   rsp, 320
    xor   r12d, r12d                    # slot index
.Lsy_d_slot:
    LDS   rax, ST_sym_cap
    cmp   r12, rax
    jae   .Lsy_d_done
    mov   rbx, r12
    shl   rbx, 6
    LDS   rax, ST_sym_base
    add   rbx, rax                      # record
    inc   r12
    mov   rax, qword ptr [rbx + SYM_KIND]
    test  rax, rax
    jz    .Lsy_d_slot
    mov   r13, rsp                      # r13 = write pointer
    # kind word
    cmp   rax, SYM_FIELD
    ja    .Lsy_d_kn
    lea   rcx, [rip + .Lsy_kind_tab]
    mov   rsi, qword ptr [rcx + rax*8 - 8]
    mov   rdi, r13
    call  .Lsy_d_cstr                   # RDI advanced
    mov   r13, rdi
    jmp   .Lsy_d_kd
.Lsy_d_kn:
    mov   byte ptr [r13], 'k'
    inc   r13
    mov   rdi, rax
    mov   rsi, r13
    call  .Lsy_d_dec
    add   r13, rax
.Lsy_d_kd:
    mov   byte ptr [r13], ' '
    inc   r13
    # name text (clamped to 96 bytes for the buffer)
    mov   rcx, qword ptr [rbx + SYM_NAMELEN]
    cmp   rcx, 96
    jbe   .Lsy_d_nl
    mov   ecx, 96
.Lsy_d_nl:
    LDS   rsi, ST_src_base
    add   rsi, qword ptr [rbx + SYM_NAMEOFF]
    xor   edx, edx
.Lsy_d_nc:
    cmp   rdx, rcx
    jae   .Lsy_d_nd
    movzx eax, byte ptr [rsi + rdx]
    mov   byte ptr [r13 + rdx], al
    inc   rdx
    jmp   .Lsy_d_nc
.Lsy_d_nd:
    add   r13, rdx
    lea   rsi, [rip + .Lsy_s_key]
    mov   rdi, r13
    call  .Lsy_d_cstr
    mov   r13, rdi
    # key, 16 hex digits
    mov   rax, qword ptr [rbx + SYM_HASH]
    mov   ecx, 16
.Lsy_d_hx:
    rol   rax, 4
    mov   edx, eax
    and   edx, 15
    cmp   edx, 10
    jb    .Lsy_d_hd
    add   edx, 'a' - '0' - 10
.Lsy_d_hd:
    add   edx, '0'
    mov   byte ptr [r13], dl
    inc   r13
    dec   ecx
    jnz   .Lsy_d_hx
    lea   rsi, [rip + .Lsy_s_addr]
    mov   rdi, r13
    call  .Lsy_d_cstr
    mov   r13, rdi
    mov   rdi, qword ptr [rbx + SYM_ADDR]
    test  rdi, rdi
    jns   .Lsy_d_pos
    mov   byte ptr [r13], '-'
    inc   r13
    neg   rdi
.Lsy_d_pos:
    mov   rsi, r13
    call  .Lsy_d_dec
    add   r13, rax
    lea   rsi, [rip + .Lsy_s_size]
    mov   rdi, r13
    call  .Lsy_d_cstr
    mov   r13, rdi
    mov   rdi, qword ptr [rbx + SYM_SIZE]
    mov   rsi, r13
    call  .Lsy_d_dec
    add   r13, rax
    lea   rsi, [rip + .Lsy_s_np]
    mov   rdi, r13
    call  .Lsy_d_cstr
    mov   r13, rdi
    mov   rdi, qword ptr [rbx + SYM_NPARAM]
    mov   rsi, r13
    call  .Lsy_d_dec
    add   r13, rax
    lea   rsi, [rip + .Lsy_s_type]
    mov   rdi, r13
    call  .Lsy_d_cstr
    mov   r13, rdi
    mov   rdi, qword ptr [rbx + SYM_TYPE]
    mov   rsi, r13
    call  .Lsy_d_dec
    add   r13, rax
    mov   byte ptr [r13], 10
    inc   r13
    # write(1, rsp, r13 - rsp), looping on short writes
    mov   r14, rsp
.Lsy_d_wr:
    cmp   r14, r13
    jae   .Lsy_d_slot
    mov   edi, 1
    mov   rsi, r14
    mov   rdx, r13
    sub   rdx, r14
    mov   eax, SYS_write
    syscall
    test  rax, rax
    jle   .Lsy_d_done
    add   r14, rax
    jmp   .Lsy_d_wr
.Lsy_d_done:
    add   rsp, 320
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    xor   eax, eax
    ret

# .Lsy_d_cstr : RSI = NUL-terminated string, RDI = destination -> RDI advanced past the copied bytes. Clobbers RAX RSI.
.Lsy_d_cstr:
    movzx eax, byte ptr [rsi]
    test  eax, eax
    jz    .Lsy_d_cs_end
    mov   byte ptr [rdi], al
    inc   rdi
    inc   rsi
    jmp   .Lsy_d_cstr
.Lsy_d_cs_end:
    ret

# .Lsy_d_dec : RDI = unsigned value, RSI = destination -> RAX = number of digits written (decimal, no NUL).
#   Clobbers RCX RDX RDI R8.
.Lsy_d_dec:
    sub   rsp, 24
    mov   rax, rdi
    xor   r8d, r8d                      # digit count
    mov   ecx, 10
.Lsy_d_dl:
    xor   edx, edx
    div   rcx
    add   dl, '0'
    mov   byte ptr [rsp + r8], dl
    inc   r8
    test  rax, rax
    jnz   .Lsy_d_dl
    xor   ecx, ecx
.Lsy_d_dr:
    lea   rdx, [r8 - 1]
    sub   rdx, rcx
    movzx eax, byte ptr [rsp + rdx]
    mov   byte ptr [rsi + rcx], al
    inc   rcx
    cmp   rcx, r8
    jb    .Lsy_d_dr
    mov   rax, r8
    add   rsp, 24
    ret

.section .rodata
.Lsy_kind_tab: .quad .Lsy_k1, .Lsy_k2, .Lsy_k3, .Lsy_k4, .Lsy_k5, .Lsy_k6
.Lsy_k1: .asciz "fn"
.Lsy_k2: .asciz "struct"
.Lsy_k3: .asciz "buf"
.Lsy_k4: .asciz "local"
.Lsy_k5: .asciz "param"
.Lsy_k6: .asciz "field"
.Lsy_s_key:  .asciz " key=0x"
.Lsy_s_addr: .asciz " addr="
.Lsy_s_size: .asciz " size="
.Lsy_s_np:   .asciz " np="
.Lsy_s_type: .asciz " type="
.text
.endif

# -----------------------------------------------------------------------------
# Self-test of the symbol table (SELFTEST only).  prim_st_symtab_part -> EAX = number of failed tests.
# Uses a private scratch table and scratch source buffer (.bss at the end of this file) and points ST_sym_*,
# ST_src_base, ST_scope at them; prim_st_emit (emitter.inc) saves/restores the whole STATE block around the call.
# The fatal cases (table full, 16,385th insert) are exercised by tests/platform/vdk/seed/symtab/run.sh through the driver.
# -----------------------------------------------------------------------------
.ifdef SELFTEST
.set SYT_CAP, 32768                       # slots (2 MiB) = default symbol region at --arena-mb 17

# RPT_E text : report test "sym:<text>" with result = ZF of the preceding compare (equal = pass)
.macro RPT_E text
    sete  dil
    movzx edi, dil
    lea   rsi, [rip + .Lsyt_nm\@]
    call  .Lsyt_check
    .pushsection .rodata
.Lsyt_nm\@: .asciz "sym:\text"
    .popsection
.endm
# RPT_R text : report test with result in EDI (1 = pass)
.macro RPT_R text
    lea   rsi, [rip + .Lsyt_nm\@]
    call  .Lsyt_check
    .pushsection .rodata
.Lsyt_nm\@: .asciz "sym:\text"
    .popsection
.endm

# .Lsyt_check : EDI = 1 pass / 0 fail, RSI = test name -> prints via prim_st_report, counts failures. Preserves RBX R12-R15.
.Lsyt_check:
    push  rbx
    mov   ebx, edi
    mov   rdi, rsi
    mov   esi, ebx
    call  prim_st_report
    test  ebx, ebx
    jnz   .Lsyt_c_ok
    inc   qword ptr [rip + .Lsyt_fails]
.Lsyt_c_ok:
    pop   rbx
    ret

# .Lsyt_reset : zero the scratch table and point STATE at it (empty table, scope 0, scratch source).
.Lsyt_reset:
    lea   rdi, [rip + .Lsyt_table]
    mov   ecx, SYT_CAP * 8
.Lsyt_z:
    mov   qword ptr [rdi], 0
    add   rdi, 8
    dec   ecx
    jnz   .Lsyt_z
    lea   rax, [rip + .Lsyt_table]
    STS   ST_sym_base, rax
    mov   eax, SYT_CAP
    STS   ST_sym_cap, rax
    xor   eax, eax
    STS   ST_sym_count, rax
    STS   ST_scope, rax
    lea   rax, [rip + .Lsyt_src]
    STS   ST_src_base, rax
    ret

# .Lsyt_name : RDI = index, RSI = destination -> RAX = length of the text "n<decimal index>" written there.
.Lsyt_name:
    sub   rsp, 32
    mov   byte ptr [rsi], 'n'
    mov   rax, rdi
    xor   r9d, r9d
    mov   ecx, 10
.Lsyt_n_d:
    xor   edx, edx
    div   rcx
    add   dl, '0'
    mov   byte ptr [rsp + r9], dl
    inc   r9
    test  rax, rax
    jnz   .Lsyt_n_d
    xor   ecx, ecx
.Lsyt_n_r:
    lea   rdx, [r9 - 1]
    sub   rdx, rcx
    movzx eax, byte ptr [rsp + rdx]
    mov   byte ptr [rsi + rcx + 1], al
    inc   rcx
    cmp   rcx, r9
    jb    .Lsyt_n_r
    lea   rax, [r9 + 1]
    add   rsp, 32
    ret

# .Lsyt_ins_forced : insert symbol "n<R12>" (text stored at src + R14, 16-byte slots) with a FORCED hash.
#   RDI = kind, RSI = forced hash (scope 0) -> RAX = record.  Uses R12 (index), R13 (src base), R14 (src offset).
.Lsyt_ins_forced:
    push  rdi
    push  rsi
    mov   rdi, r12
    lea   rsi, [r13 + r14]
    call  .Lsyt_name
    mov   r8, rax
    pop   rsi
    pop   rdi
    xor   edx, edx
    lea   rcx, [r13 + r14]
    jmp   prim_sym_insert

# .Lsyt_find_forced : find "n<R12>" at src + R14 with forced hash RSI (scope 0) -> RAX.
.Lsyt_find_forced:
    push  rsi
    mov   rdi, r12
    lea   rsi, [r13 + r14]
    call  .Lsyt_name
    mov   rcx, rax
    pop   rdi
    xor   esi, esi
    lea   rdx, [r13 + r14]
    jmp   prim_sym_find

prim_st_symtab_part:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   qword ptr [rip + .Lsyt_fails], 0
    call  .Lsyt_reset
    lea   r13, [rip + .Lsyt_src]

    # ---- basic insert / find / record fields ------------------------------------------------------------
    mov   dword ptr [r13], 0x78706d65         # "empx"
    mov   word ptr [r13 + 4], 0x7a79          # "yz"
    mov   rdi, r13
    mov   esi, 4
    call  prim_fnv1a64
    mov   r14, rax                            # hash("empx")
    mov   edi, SYM_FN
    mov   rsi, r14
    xor   edx, edx
    mov   rcx, r13
    mov   r8d, 4
    call  prim_sym_insert
    mov   r15, rax                            # record "empx" (global)
    LDS   rax, ST_sym_count
    cmp   rax, 1
    RPT_E count1
    xor   edi, edi
    cmp   qword ptr [r15 + SYM_KIND], SYM_FN
    jne   .Lsyt_b1
    cmp   qword ptr [r15 + SYM_NAMELEN], 4
    jne   .Lsyt_b1
    cmp   qword ptr [r15 + SYM_NAMEOFF], 0
    jne   .Lsyt_b1
    cmp   qword ptr [r15 + SYM_ADDR], 0
    jne   .Lsyt_b1
    cmp   qword ptr [r15 + SYM_SIZE], 0
    jne   .Lsyt_b1
    cmp   qword ptr [r15 + SYM_HASH], r14     # scope 0: key == hash
    jne   .Lsyt_b1
    mov   edi, 1
.Lsyt_b1:
    RPT_R record_fields
    mov   rdi, r14
    xor   esi, esi
    mov   rdx, r13
    mov   ecx, 4
    call  prim_sym_find
    cmp   rax, r15
    RPT_E find_hit
    mov   rdi, r14                            # same hash, other text and length
    xor   esi, esi
    lea   rdx, [r13 + 4]
    mov   ecx, 2
    call  prim_sym_find
    test  rax, rax
    RPT_E find_absent_len
    # same length, same hash, different text
    mov   dword ptr [r13 + 16], 0x7a706d65    # "empz"
    mov   rdi, r14
    xor   esi, esi
    lea   rdx, [r13 + 16]
    mov   ecx, 4
    call  prim_sym_find
    test  rax, rax
    RPT_E find_absent_text
    # two names with an IDENTICAL hash value are both stored and found by text
    mov   edi, SYM_BUF
    mov   rsi, r14
    xor   edx, edx
    lea   rcx, [r13 + 4]
    mov   r8d, 2
    call  prim_sym_insert
    mov   r12, rax                            # "yz" with the hash of "empx"
    xor   edi, edi
    cmp   r12, r15
    setne dil
    RPT_R samehash_distinct_rec
    mov   rdi, r14
    xor   esi, esi
    lea   rdx, [r13 + 4]
    mov   ecx, 2
    call  prim_sym_find
    cmp   rax, r12
    RPT_E samehash_find_second
    mov   rdi, r14
    xor   esi, esi
    mov   rdx, r13
    mov   ecx, 4
    call  prim_sym_find
    cmp   rax, r15
    RPT_E samehash_find_first
    # ---- scope mixing --------------------------------------------------------------------------------------
    mov   edi, SYM_LOCAL
    mov   rsi, r14
    mov   edx, 3
    mov   rcx, r13
    mov   r8d, 4
    call  prim_sym_insert
    mov   r12, rax                            # "empx" in scope 3
    cmp   r12, r15
    setne al
    cmp   al, 1
    RPT_E scope_distinct_rec
    mov   rdi, r14
    mov   esi, 3
    mov   rdx, r13
    mov   ecx, 4
    call  prim_sym_find
    cmp   rax, r12
    RPT_E scope3_find
    mov   rdi, r14
    mov   esi, 5
    mov   rdx, r13
    mov   ecx, 4
    call  prim_sym_find
    test  rax, rax
    RPT_E scope5_find_none
    mov   eax, 3
    STS   ST_scope, rax
    mov   rdi, r14
    mov   rsi, r13
    mov   edx, 4
    call  prim_sym_lookup
    cmp   rax, r12
    RPT_E lookup_local_first
    mov   eax, 4
    STS   ST_scope, rax
    mov   rdi, r14
    mov   rsi, r13
    mov   edx, 4
    call  prim_sym_lookup
    cmp   rax, r15
    RPT_E lookup_falls_to_global
    xor   eax, eax
    STS   ST_scope, rax
    mov   rdi, r14
    mov   rsi, r13
    mov   edx, 4
    call  prim_sym_lookup
    cmp   rax, r15
    RPT_E lookup_scope0
    mov   edi, 0x1234
    mov   rsi, r13
    mov   edx, 4
    call  prim_sym_lookup
    test  rax, rax
    RPT_E lookup_miss
    mov   rdi, r15
    call  prim_sym_index_of
    mov   rdi, rax
    call  prim_sym_rec_at
    cmp   rax, r15
    RPT_E index_rec_roundtrip
    mov   edi, SYT_CAP
    call  prim_sym_rec_at
    test  rax, rax
    RPT_E rec_at_out_of_range

    # ---- struct and field records ---------------------------------------------------------------------------
    call  .Lsyt_reset
    lea   r13, [rip + .Lsyt_src]
    mov   dword ptr [r13], 0x7a797850         # "Pxyz" : P at 0, x at 1, y at 2, z at 3
    mov   byte ptr [r13 + 4], 'Q'
    lea   rdi, [r13]
    mov   esi, 1
    call  prim_fnv1a64
    mov   edi, SYM_STRUCT
    mov   rsi, rax
    xor   edx, edx
    mov   rcx, r13
    mov   r8d, 1
    call  prim_sym_insert
    mov   r15, rax                            # struct P
    lea   rdi, [r13 + 4]
    mov   esi, 1
    call  prim_fnv1a64
    mov   edi, SYM_STRUCT
    mov   rsi, rax
    xor   edx, edx
    lea   rcx, [r13 + 4]
    mov   r8d, 1
    call  prim_sym_insert
    mov   r12, rax                            # struct Q
    lea   rdi, [r13 + 1]
    mov   esi, 1
    call  prim_fnv1a64
    mov   qword ptr [rip + .Lsyt_hx], rax
    lea   rdi, [r13 + 2]
    mov   esi, 1
    call  prim_fnv1a64
    mov   qword ptr [rip + .Lsyt_hy], rax
    lea   rdi, [r13 + 3]
    mov   esi, 1
    call  prim_fnv1a64
    mov   qword ptr [rip + .Lsyt_hz], rax
    mov   rdi, r15
    mov   rsi, qword ptr [rip + .Lsyt_hx]
    lea   rdx, [r13 + 1]
    mov   ecx, 1
    call  prim_struct_add_field
    xor   edi, edi
    test  rax, rax
    jz    .Lsyt_s1
    cmp   qword ptr [rax + SYM_ADDR], 0
    jne   .Lsyt_s1
    cmp   qword ptr [rax + SYM_KIND], SYM_FIELD
    jne   .Lsyt_s1
    mov   edi, 1
.Lsyt_s1:
    RPT_R field_x_off0
    mov   rdi, r15
    mov   rsi, qword ptr [rip + .Lsyt_hy]
    lea   rdx, [r13 + 2]
    mov   ecx, 1
    call  prim_struct_add_field
    xor   edi, edi
    test  rax, rax
    jz    .Lsyt_s2
    cmp   qword ptr [rax + SYM_ADDR], 8
    jne   .Lsyt_s2
    mov   edi, 1
.Lsyt_s2:
    RPT_R field_y_off8
    mov   rdi, r15
    mov   rsi, qword ptr [rip + .Lsyt_hz]
    lea   rdx, [r13 + 3]
    mov   ecx, 1
    call  prim_struct_add_field
    xor   edi, edi
    test  rax, rax
    jz    .Lsyt_s3
    cmp   qword ptr [rax + SYM_ADDR], 16
    jne   .Lsyt_s3
    mov   edi, 1
.Lsyt_s3:
    RPT_R field_z_off16
    xor   edi, edi
    cmp   qword ptr [r15 + SYM_SIZE], 24
    jne   .Lsyt_s4
    cmp   qword ptr [r15 + SYM_NPARAM], 3
    jne   .Lsyt_s4
    mov   edi, 1
.Lsyt_s4:
    RPT_R struct_size_nfields
    mov   rdi, r15                            # duplicate field
    mov   rsi, qword ptr [rip + .Lsyt_hy]
    lea   rdx, [r13 + 2]
    mov   ecx, 1
    call  prim_struct_add_field
    xor   edi, edi
    test  rax, rax
    jnz   .Lsyt_s5
    cmp   qword ptr [r15 + SYM_SIZE], 24
    jne   .Lsyt_s5
    mov   edi, 1
.Lsyt_s5:
    RPT_R field_duplicate_rejected
    mov   rdi, r12                            # Q.y : independent field scope, offset 0
    mov   rsi, qword ptr [rip + .Lsyt_hy]
    lea   rdx, [r13 + 2]
    mov   ecx, 1
    call  prim_struct_add_field
    xor   edi, edi
    test  rax, rax
    jz    .Lsyt_s6
    cmp   qword ptr [rax + SYM_ADDR], 0
    jne   .Lsyt_s6
    mov   edi, 1
.Lsyt_s6:
    RPT_R field_other_struct_off0
    mov   rdi, r15
    mov   rsi, qword ptr [rip + .Lsyt_hy]
    lea   rdx, [r13 + 2]
    mov   ecx, 1
    call  prim_struct_find_field
    xor   edi, edi
    test  rax, rax
    jz    .Lsyt_s7
    cmp   qword ptr [rax + SYM_ADDR], 8
    jne   .Lsyt_s7
    mov   edi, 1
.Lsyt_s7:
    RPT_R field_find_P_y
    mov   rdi, qword ptr [rip + .Lsyt_hx]     # fields are not visible in the global scope
    xor   esi, esi
    lea   rdx, [r13 + 1]
    mov   ecx, 1
    call  prim_sym_find
    test  rax, rax
    RPT_E field_not_global
    mov   rdi, r12                            # Q has no x
    mov   rsi, qword ptr [rip + .Lsyt_hx]
    lea   rdx, [r13 + 1]
    mov   ecx, 1
    call  prim_struct_find_field
    test  rax, rax
    RPT_E field_absent_in_other
    mov   rdi, r15
    call  prim_scope_of_struct
    mov   r14, rax
    mov   rdi, r12
    call  prim_scope_of_struct
    xor   edi, edi
    cmp   rax, r14
    je    .Lsyt_s8
    mov   rdx, 0x100000000
    cmp   rax, rdx
    jb    .Lsyt_s8
    cmp   r14, rdx
    jb    .Lsyt_s8
    mov   edi, 1
.Lsyt_s8:
    RPT_R struct_scope_ids

    # ---- 16,384-symbol fill at 50% load; every symbol found afterwards ------------------------------------
    call  .Lsyt_reset
    lea   r13, [rip + .Lsyt_src]
    xor   r12d, r12d
    xor   r14d, r14d
.Lsyt_fill:
    mov   rdi, r12
    lea   rsi, [r13 + r14]
    call  .Lsyt_name
    mov   r15, rax
    lea   rdi, [r13 + r14]
    mov   rsi, r15
    call  prim_fnv1a64
    mov   rsi, rax
    mov   edi, SYM_BUF
    xor   edx, edx
    lea   rcx, [r13 + r14]
    mov   r8, r15
    call  prim_sym_insert
    add   r14, 16
    inc   r12
    cmp   r12, 16384
    jb    .Lsyt_fill
    LDS   rax, ST_sym_count
    cmp   rax, 16384
    RPT_E fill_16384_count
    xor   r12d, r12d
    xor   r14d, r14d
    xor   r15d, r15d                          # misses
.Lsyt_fa:
    mov   rdi, r12
    lea   rsi, [r13 + r14]
    call  .Lsyt_name
    mov   rbx, rax
    lea   rdi, [r13 + r14]
    mov   rsi, rbx
    call  prim_fnv1a64
    mov   rdi, rax
    xor   esi, esi
    lea   rdx, [r13 + r14]
    mov   rcx, rbx
    call  prim_sym_find
    test  rax, rax
    jnz   .Lsyt_fa_hit
    inc   r15
    jmp   .Lsyt_fa_nx
.Lsyt_fa_hit:
    mov   rcx, qword ptr [rax + SYM_NAMEOFF]  # the record must point at exactly this name
    lea   rdx, [r14]
    cmp   rcx, rdx
    je    .Lsyt_fa_nx
    inc   r15
.Lsyt_fa_nx:
    add   r14, 16
    inc   r12
    cmp   r12, 16384
    jb    .Lsyt_fa
    test  r15, r15
    RPT_E fill_16384_find_all
    # absent names (never inserted) are not found after the fill (table half full, long chains)
    mov   edi, 20000
    mov   rsi, r13
    call  .Lsyt_name
    mov   rbx, rax
    mov   rdi, r13
    mov   rsi, rbx
    call  prim_fnv1a64
    mov   rdi, rax
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, rbx
    call  prim_sym_find
    test  rax, rax
    RPT_E fill_absent_not_found

    # ---- collision torture 1: 8,000 symbols whose KEYS all start probing at the same slot ------------------
    #      key = (i << 32) | (i ^ 0x123)  ->  prim_sym_index folds to 0x123 for every i
    call  .Lsyt_reset
    lea   r13, [rip + .Lsyt_src]
    xor   r12d, r12d
    xor   r14d, r14d
.Lsyt_t1:
    mov   rsi, r12
    shl   rsi, 32
    mov   rax, r12
    xor   rax, 0x123
    or    rsi, rax
    mov   edi, SYM_BUF
    call  .Lsyt_ins_forced
    add   r14, 16
    inc   r12
    cmp   r12, 8000
    jb    .Lsyt_t1
    xor   r12d, r12d
    xor   r14d, r14d
    xor   r15d, r15d
.Lsyt_t1f:
    mov   rsi, r12
    shl   rsi, 32
    mov   rax, r12
    xor   rax, 0x123
    or    rsi, rax
    call  .Lsyt_find_forced
    test  rax, rax
    jnz   .Lsyt_t1h
    inc   r15
    jmp   .Lsyt_t1n
.Lsyt_t1h:
    cmp   qword ptr [rax + SYM_NAMEOFF], r14
    je    .Lsyt_t1n
    inc   r15
.Lsyt_t1n:
    add   r14, 16
    inc   r12
    cmp   r12, 8000
    jb    .Lsyt_t1f
    test  r15, r15
    RPT_E torture_same_slot_8000
    # an absent key in the same cluster walks the whole chain and ends at the empty slot
    mov   r12d, 9000
    xor   r14d, r14d
    mov   rsi, r12
    shl   rsi, 32
    mov   rax, r12
    xor   rax, 0x123
    or    rsi, rax
    call  .Lsyt_find_forced
    test  rax, rax
    RPT_E torture_absent_in_cluster
    # same key, same length, different text: not found
    xor   r12d, r12d
    xor   r14d, r14d
    mov   rsi, r12
    shl   rsi, 32
    mov   rax, r12
    xor   rax, 0x123
    or    rsi, rax                            # key of "n0"
    mov   edi, 5
    lea   rsi, [r13 + 8000*16 + 64]
    call  .Lsyt_name                          # text "n5" elsewhere (different text, len 2 = len of "n0")
    mov   rdi, r12
    shl   rdi, 32
    mov   rax, r12
    xor   rax, 0x123
    or    rdi, rax                            # hash of "n0" but text "n5"
    xor   esi, esi
    lea   rdx, [r13 + 8000*16 + 64]
    mov   ecx, 2
    call  prim_sym_find
    test  rax, rax
    RPT_E torture_same_key_other_text

    # ---- collision torture 2: low 15 hash bits identical (0x5A5A), high bits differ ---------------------------
    call  .Lsyt_reset
    lea   r13, [rip + .Lsyt_src]
    xor   r12d, r12d
    xor   r14d, r14d
.Lsyt_t2:
    mov   rsi, r12
    shl   rsi, 20
    or    rsi, 0x5A5A
    mov   edi, SYM_BUF
    call  .Lsyt_ins_forced
    add   r14, 16
    inc   r12
    cmp   r12, 4000
    jb    .Lsyt_t2
    xor   r12d, r12d
    xor   r14d, r14d
    xor   r15d, r15d
.Lsyt_t2f:
    mov   rsi, r12
    shl   rsi, 20
    or    rsi, 0x5A5A
    call  .Lsyt_find_forced
    test  rax, rax
    jnz   .Lsyt_t2h
    inc   r15
    jmp   .Lsyt_t2n
.Lsyt_t2h:
    cmp   qword ptr [rax + SYM_NAMEOFF], r14
    je    .Lsyt_t2n
    inc   r15
.Lsyt_t2n:
    add   r14, 16
    inc   r12
    cmp   r12, 4000
    jb    .Lsyt_t2f
    test  r15, r15
    RPT_E torture_low_bits_equal_4000

    # ---- same name hash in 64 different scopes: all distinct, all found ---------------------------------------
    call  .Lsyt_reset
    lea   r13, [rip + .Lsyt_src]
    mov   byte ptr [r13], 'v'
    mov   rdi, r13
    mov   esi, 1
    call  prim_fnv1a64
    mov   r14, rax
    xor   r12d, r12d                          # scope
    xor   r15d, r15d                          # failures
.Lsyt_sc:
    mov   edi, SYM_LOCAL
    mov   rsi, r14
    mov   rdx, r12
    mov   rcx, r13
    mov   r8d, 1
    call  prim_sym_insert
    mov   rbx, rax
    mov   rdi, r14
    mov   rsi, r12
    mov   rdx, r13
    mov   ecx, 1
    call  prim_sym_find
    cmp   rax, rbx
    je    .Lsyt_sc_ok
    inc   r15
.Lsyt_sc_ok:
    inc   r12
    cmp   r12, 64
    jb    .Lsyt_sc
    LDS   rax, ST_sym_count
    cmp   rax, 64
    jne   .Lsyt_sc_bad
    test  r15, r15
    RPT_E same_name_64_scopes
    jmp   .Lsyt_done
.Lsyt_sc_bad:
    xor   edi, edi
    RPT_R same_name_64_scopes
.Lsyt_done:
    mov   rax, qword ptr [rip + .Lsyt_fails]
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

.bss
.balign 4096
.Lsyt_table: .skip SYT_CAP * 64
.balign 16
.Lsyt_src:   .skip 16384 * 16 + 4096
.balign 8
.Lsyt_fails: .skip 8
.Lsyt_hx:    .skip 8
.Lsyt_hy:    .skip 8
.Lsyt_hz:    .skip 8
.text
.endif
