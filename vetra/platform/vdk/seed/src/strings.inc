# =============================================================================
# strings.inc : string/memory primitives and decimal conversion (contract: docs/.vetra/platform/vdk/seed/INTERFACES.md strings)
# Reused/tested source: docs/vetra/x86_64/4-std-core-file-others.md snippet 3 (vt_strlen, vt_mem_*, vt_utoa, vt_parse_u64).
# Deviation from the snippet: strlen/mem_eq are plain loops (no `repne scasb`/`repe cmpsb`, contract rule 7); `rep` string
# instructions appear only in prim_mem_copy / prim_mem_move / prim_mem_set. Direction flag is always clear on entry and exit.
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# prim_strlen: RDI = NUL-terminated string  ->  RAX = length (without the NUL).  Clobbers nothing else.
# ---------------------------------------------------------------------------------------------
prim_strlen:
    xor   eax, eax
.Lstr_len_loop:
    cmp   byte ptr [rdi + rax], 0
    je    .Lstr_len_done
    inc   rax
    jmp   .Lstr_len_loop
.Lstr_len_done:
    ret

# ---------------------------------------------------------------------------------------------
# prim_mem_copy: RDI = dst, RSI = src, RDX = n (regions must not overlap)  ->  RAX = dst.  Clobbers RCX, RSI, RDI.
# The caller guarantees dst..dst+n lies inside a region (callers check region bounds before copying).
# ---------------------------------------------------------------------------------------------
prim_mem_copy:
    mov   rax, rdi
    mov   rcx, rdx
    rep movsb
    ret

# ---------------------------------------------------------------------------------------------
# prim_mem_move: RDI = dst, RSI = src, RDX = n (overlap allowed)  ->  RAX = dst. Copies backwards (std/cld) only when
# dst lies inside (src, src+n). Clobbers RCX, RSI, RDI, R8. DF is cleared again before return.
# ---------------------------------------------------------------------------------------------
prim_mem_move:
    mov   rax, rdi
    mov   rcx, rdx
    cmp   rdi, rsi
    jbe   .Lstr_mv_fwd
    lea   r8, [rsi + rdx]
    cmp   rdi, r8
    jae   .Lstr_mv_fwd
    test  rdx, rdx
    jz    .Lstr_mv_ret
    lea   rdi, [rdi + rdx - 1]
    lea   rsi, [rsi + rdx - 1]
    std
    rep movsb
    cld
.Lstr_mv_ret:
    ret
.Lstr_mv_fwd:
    rep movsb
    ret

# ---------------------------------------------------------------------------------------------
# prim_mem_set: RDI = dst, ESI = byte (low 8 bits used), RDX = n  ->  RAX = dst.  Clobbers RCX, RDI, R8.
# ---------------------------------------------------------------------------------------------
prim_mem_set:
    mov   r8, rdi
    mov   eax, esi
    mov   rcx, rdx
    rep stosb
    mov   rax, r8
    ret

# ---------------------------------------------------------------------------------------------
# prim_mem_eq: RDI = a, RSI = b, RDX = n  ->  EAX = 1 when the n bytes are equal, else 0 (stops at the first difference,
# so it never reads past a mismatching NUL). n = 0 gives 1. Clobbers RCX, RDX only.
# ---------------------------------------------------------------------------------------------
prim_mem_eq:
    xor   ecx, ecx
.Lstr_eq_loop:
    cmp   rcx, rdx
    jae   .Lstr_eq_yes
    movzx eax, byte ptr [rdi + rcx]
    cmp   al, byte ptr [rsi + rcx]
    jne   .Lstr_eq_no
    inc   rcx
    jmp   .Lstr_eq_loop
.Lstr_eq_yes:
    mov   eax, 1
    ret
.Lstr_eq_no:
    xor   eax, eax
    ret

# ---------------------------------------------------------------------------------------------
# prim_utoa: RDI = unsigned value, RSI = out buffer (>= 20 bytes)  ->  RAX = digits written (decimal, no sign, no NUL).
# Counts the digits first, then fills from the end (no temporary buffer). Clobbers RCX, RDX, R8, R9, R10.
# ---------------------------------------------------------------------------------------------
prim_utoa:
    mov   rax, rdi
    mov   ecx, 1
    mov   r8d, 10
.Lstr_u_count:
    cmp   rax, 10
    jb    .Lstr_u_have
    xor   edx, edx
    div   r8
    inc   ecx
    jmp   .Lstr_u_count
.Lstr_u_have:
    mov   r10, rcx
    lea   r9, [rsi + rcx]
    mov   rax, rdi
.Lstr_u_fill:
    xor   edx, edx
    div   r8
    add   dl, '0'
    dec   r9
    mov   byte ptr [r9], dl
    test  rax, rax
    jnz   .Lstr_u_fill
    mov   rax, r10
    ret

# ---------------------------------------------------------------------------------------------
# prim_itoa: RDI = signed value, RSI = out buffer (>= 21 bytes)  ->  RAX = bytes written ('-' for negatives, no NUL).
# INT64_MIN works (negation wraps to 2^63, printed as unsigned). Clobbers as prim_utoa.
# ---------------------------------------------------------------------------------------------
prim_itoa:
    test  rdi, rdi
    jns   prim_utoa
    mov   byte ptr [rsi], '-'
    neg   rdi
    inc   rsi
    call  prim_utoa
    inc   rax
    ret

# ---------------------------------------------------------------------------------------------
# prim_parse_decimal: RDI = ptr, RSI = len  ->  RAX = value, RDX = status: 0 ok, 1 invalid, 2 overflow of 64 bits.
# Only the digits 0-9 are accepted (no sign, no blanks, no underscores); leading zeros allowed; empty input is invalid.
# An invalid byte anywhere gives status 1 even if an earlier prefix already overflowed. RAX = 0 unless status 0.
# Clobbers RCX, RDX, R8-R11.
# ---------------------------------------------------------------------------------------------
prim_parse_decimal:
    xor   eax, eax
    xor   r8d, r8d                      # overflow seen
    test  rsi, rsi
    jz    .Lstr_pd_invalid
    xor   ecx, ecx
    mov   r11d, 10
.Lstr_pd_next:
    movzx r10d, byte ptr [rdi + rcx]
    sub   r10d, '0'
    cmp   r10d, 9
    ja    .Lstr_pd_invalid
    mul   r11                           # RDX:RAX = RAX * 10 ; CF/OF set when RDX != 0
    jno   .Lstr_pd_mul_ok
    mov   r8d, 1
.Lstr_pd_mul_ok:
    add   rax, r10
    jnc   .Lstr_pd_add_ok
    mov   r8d, 1
.Lstr_pd_add_ok:
    inc   rcx
    cmp   rcx, rsi
    jb    .Lstr_pd_next
    test  r8d, r8d
    jnz   .Lstr_pd_overflow
    xor   edx, edx
    ret
.Lstr_pd_invalid:
    xor   eax, eax
    mov   edx, 1
    ret
.Lstr_pd_overflow:
    xor   eax, eax
    mov   edx, 2
    ret

.ifdef SELFTEST
# STB_BUF "name", "text": passes when the buffer at [RSP] begins with the literal text.
.macro STB_BUF name, text
    .pushsection .rodata
.Lstbs\@: .ascii "\text"
.Lstbe\@:
    .popsection
    mov   rdi, rsp
    lea   rsi, [rip + .Lstbs\@]
    mov   edx, .Lstbe\@ - .Lstbs\@
    call  prim_mem_eq
    cmp   eax, 1
    STB_ZF "\name"
.endm
# STB_PD "name", "digits", expect_value, expect_status
.macro STB_PD name, text, val, st
    .pushsection .rodata
.Lstbp\@: .ascii "\text"
.Lstbpe\@:
    .popsection
    lea   rdi, [rip + .Lstbp\@]
    mov   esi, .Lstbpe\@ - .Lstbp\@
    call  prim_parse_decimal
    mov   r13, rdx
    STB_EQ rax, \val, "\name\().value"
    cmp   r13, \st
    STB_ZF "\name\().status"
.endm

# prim_stb_strings: known-answer tests for strlen, mem_*, utoa, itoa, parse_decimal. Returns EAX = failures.
prim_stb_strings:
    push  rbx
    push  r12
    push  r13
    sub   rsp, 128
    xor   r12d, r12d
    # strlen
    lea   rdi, [rip + .Lstb_hello]
    call  prim_strlen
    cmp   rax, 5
    STB_ZF "str.strlen.hello"
    lea   rdi, [rip + .Lstb_empty]
    call  prim_strlen
    test  rax, rax
    STB_ZF "str.strlen.empty"
    # mem_set / mem_copy / mem_eq
    mov   rdi, rsp
    mov   esi, 0x41
    mov   edx, 8
    call  prim_mem_set
    mov   byte ptr [rsp + 8], 0x7E      # canary past the set range
    mov   rdi, rsp
    mov   esi, 0x42
    mov   edx, 8
    call  prim_mem_set
    cmp   byte ptr [rsp + 8], 0x7E
    STB_ZF "str.mem_set.bounds"
    STB_BUF "str.mem_set.fill", "BBBBBBBB"
    lea   rdi, [rsp + 16]
    lea   rsi, [rip + .Lstb_hello]
    mov   edx, 6
    call  prim_mem_copy
    lea   rdi, [rsp + 16]
    lea   rsi, [rip + .Lstb_hello]
    mov   edx, 6
    call  prim_mem_eq
    cmp   eax, 1
    STB_ZF "str.mem_copy.eq"
    lea   rdi, [rsp + 16]
    lea   rsi, [rip + .Lstb_hellp]
    mov   edx, 5
    call  prim_mem_eq
    cmp   eax, 0
    STB_ZF "str.mem_eq.differs_last"
    lea   rdi, [rsp + 16]
    lea   rsi, [rip + .Lstb_hellp]
    mov   edx, 4
    call  prim_mem_eq
    cmp   eax, 1
    STB_ZF "str.mem_eq.prefix_equal"
    lea   rdi, [rsp + 16]
    lea   rsi, [rip + .Lstb_hellp]
    xor   edx, edx
    call  prim_mem_eq
    cmp   eax, 1
    STB_ZF "str.mem_eq.zero_len"
    # mem_move forward overlap (dst < src) and backward overlap (dst > src)
    lea   rdi, [rsp + 32]
    lea   rsi, [rip + .Lstb_alpha]
    mov   edx, 9
    call  prim_mem_copy                   # [rsp+32] = "ABCDEFGH\0"
    lea   rdi, [rsp + 32]
    lea   rsi, [rsp + 34]
    mov   edx, 6
    call  prim_mem_move                   # -> "CDEFGHGH"
    lea   rdi, [rsp + 32]
    lea   rsi, [rip + .Lstb_mv1]
    mov   edx, 8
    call  prim_mem_eq
    cmp   eax, 1
    STB_ZF "str.mem_move.forward"
    lea   rdi, [rsp + 48]
    lea   rsi, [rip + .Lstb_alpha]
    mov   edx, 9
    call  prim_mem_copy
    lea   rdi, [rsp + 50]
    lea   rsi, [rsp + 48]
    mov   edx, 6
    call  prim_mem_move                   # -> "ABABCDEF"
    lea   rdi, [rsp + 48]
    lea   rsi, [rip + .Lstb_mv2]
    mov   edx, 8
    call  prim_mem_eq
    cmp   eax, 1
    STB_ZF "str.mem_move.backward"
    pushfq
    pop   rax
    test  eax, 0x400                    # DF must be clear
    STB_ZF "str.mem_move.df_clear"
    # utoa
    xor   edi, edi
    mov   rsi, rsp
    call  prim_utoa
    STB_EQ rax, 1, "str.utoa.0.count"
    STB_BUF "str.utoa.0", "0"
    mov   edi, 10
    mov   rsi, rsp
    call  prim_utoa
    STB_EQ rax, 2, "str.utoa.10.count"
    STB_BUF "str.utoa.10", "10"
    mov   rdi, 1234567890
    mov   rsi, rsp
    call  prim_utoa
    STB_EQ rax, 10, "str.utoa.1234567890.count"
    STB_BUF "str.utoa.1234567890", "1234567890"
    mov   rdi, -1
    mov   rsi, rsp
    call  prim_utoa
    STB_EQ rax, 20, "str.utoa.u64max.count"
    STB_BUF "str.utoa.u64max", "18446744073709551615"
    # itoa
    mov   rdi, -1
    mov   rsi, rsp
    call  prim_itoa
    STB_EQ rax, 2, "str.itoa.-1.count"
    STB_BUF "str.itoa.-1", "-1"
    mov   rdi, 0x8000000000000000
    mov   rsi, rsp
    call  prim_itoa
    STB_EQ rax, 20, "str.itoa.min.count"
    STB_BUF "str.itoa.min", "-9223372036854775808"
    mov   rdi, 0x7FFFFFFFFFFFFFFF
    mov   rsi, rsp
    call  prim_itoa
    STB_EQ rax, 19, "str.itoa.max.count"
    STB_BUF "str.itoa.max", "9223372036854775807"
    xor   edi, edi
    mov   rsi, rsp
    call  prim_itoa
    STB_EQ rax, 1, "str.itoa.0.count"
    STB_BUF "str.itoa.0", "0"
    # parse_decimal
    STB_PD "str.parse.0", "0", 0, 0
    STB_PD "str.parse.17", "17", 17, 0
    STB_PD "str.parse.lead0", "000000000000000000000000007", 7, 0
    STB_PD "str.parse.u64max", "18446744073709551615", -1, 0
    STB_PD "str.parse.u64max+1", "18446744073709551616", 0, 2
    STB_PD "str.parse.99999999999999999999", "99999999999999999999", 0, 2
    STB_PD "str.parse.2^64*10", "184467440737095516150", 0, 2
    STB_PD "str.parse.empty", "", 0, 1
    STB_PD "str.parse.alpha", "12a", 0, 1
    STB_PD "str.parse.minus", "-1", 0, 1
    STB_PD "str.parse.plus", "+1", 0, 1
    STB_PD "str.parse.blank", " 1", 0, 1
    STB_PD "str.parse.invalid_after_overflow", "99999999999999999999x", 0, 1
    mov   eax, r12d
    add   rsp, 128
    pop   r13
    pop   r12
    pop   rbx
    ret
.section .rodata
.Lstb_hello: .asciz "hello"
.Lstb_hellp: .asciz "hellp"
.Lstb_empty: .asciz ""
.Lstb_alpha: .asciz "ABCDEFGH"
.Lstb_mv1:   .ascii "CDEFGHGH"
.Lstb_mv2:   .ascii "ABABCDEF"
.text
.endif
