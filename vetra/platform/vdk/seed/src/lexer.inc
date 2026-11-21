# =============================================================================
# lexer.inc : primitive lexer (master 15.1; docs/.vetra/platform/vdk/seed/INTERFACES.md "lexer.inc")
#
# Public API (all described again in the routine headers):
#   prim_lex_init     prim_lex_next     prim_lex_peek     prim_lex_save     prim_lex_restore
#   prim_tok_name     prim_dump_tokens (.ifndef RELEASE)     prim_st_lex (.ifdef SELFTEST)
#
# Design notes
#   * The lexer state is ST_src_cur / ST_line (cursor) + ST_tok_* (current token) + ST_peek_*
#     (one token of lookahead).  Private extra state (EOL rule depth / last token kind, keyword table,
#     dump buffer) lives in this file's own .bss; prim_lex_save snapshots all of it (16 qwords).
#   * Every read of the source is bounds-checked against ST_src_base + ST_src_len.  The source is
#     never assumed to be NUL terminated.
#   * String literals are decoded into the data region at ST_data_cur (bounds-checked against
#     ST_data_end, region-full => prim_fail_region(REG_DATA)); the token value is the byte offset from
#     ST_data_base, ptr/len are the address / decoded length.  prim_lex_restore does NOT give string-pool
#     bytes back (a re-scanned literal is simply appended again; tokens already handed out stay valid).
#   * Lexical errors set ST_tok_line to the offending line first and then FAIL ERR_BOOT_001.
#   * Rules decided here where master 15.1 is silent (also in docs/.vetra/tests/platform/vdk/seed/lex/FORMAT.md):
#       - NUL bytes are rejected everywhere (also inside comments and strings).
#       - Control bytes other than \t \n \r are rejected outside strings/comments; inside a string every
#         byte except NUL, CR, LF, `"` and `\` is literal (bytes >= 0x80 are literal there).
#       - A raw CR or LF inside a string literal is an error (strings do not span lines).
#       - `_` in a numeric literal must sit between two digits of the literal's base (no leading,
#         trailing or doubled `_`).  A literal directly followed by an identifier character
#         (`12ab`, `0b12`, `0xZ`) is malformed.  Prefixes are lowercase `0x` / `0b` only.
#       - Dunder = length >= 5, starts with `__`, ends with `__`, third char is not `_` (snippet 7).
#       - Lines are counted by LF only (CR is whitespace), so CRLF and LF sources give identical streams.
#       - `true` / `false` (no `$`) are keyword tokens T_KW_TRUE / T_KW_FALSE.
#   * EOL rule (FLAG_EOL_SEMI, `--eol-semicolons`): at a physical line end (LF, or a block comment that
#     contains a LF, or EOF) a virtual T_OP_SEMI (value 0, line = the ended line) is produced when the
#     line holds a token, paren/bracket depth is 0 and the last token is not a continuation operator
#     (mask 0x1FFCE003 of snippet 2 over the doc's operator numbering; our kinds are translated by
#     .Llex_eoltab).  Deviation: depth counts ( ) [ ] only (not braces), and a last token of `;`, `{`
#     or `}` never gets a terminator (otherwise statements inside a `{ }` body could never end).
# =============================================================================

.equ LEX_NKW,        18         # 16 $-keywords + true + false
.equ LEX_DBUF_SIZE,  4096

# ---- private state (bss) -------------------------------------------------------------------------------------
.bss
.balign 16
.Llex_priv:
    .skip 64
.equ LP_depth,   0              # paren/bracket depth (EOL rule)
.equ LP_last,    8              # kind of the last token scanned on the current physical line (0 = none)
.equ LP_kind,    16             # scratch token written by .Llex_scan
.equ LP_line,    24
.equ LP_value,   32
.equ LP_ptr,     40
.equ LP_len,     48
.Llex_kwtab:                    # LEX_NKW entries of 32 bytes: u64 hash, u64 kind, u64 len, u64 ptr
    .skip LEX_NKW * 32
.ifndef RELEASE
.Llex_dbuf:  .skip LEX_DBUF_SIZE
.Llex_dn:    .skip 8
.endif

# ---- read-only tables -----------------------------------------------------------------------------------------
.section .rodata
# keyword list for the startup hash table: .byte kind ; .asciz text ; terminated by kind 0
.macro KW kind, text
    .byte \kind
    .asciz "\text"
.endm
.Llex_kwsrc:
    KW T_KW_STRUCT,   "$struct"
    KW T_KW_FN,       "$fn"
    KW T_KW_VAR,      "$var"
    KW T_KW_BUF,      "$buf"
    KW T_KW_IF,       "$if"
    KW T_KW_ELSE,     "$else"
    KW T_KW_WHILE,    "$while"
    KW T_KW_BREAK,    "$break"
    KW T_KW_CONTINUE, "$continue"
    KW T_KW_RET,      "$ret"
    KW T_KW_SYS_OPEN, "$sys_open"
    KW T_KW_SYS_READ, "$sys_read"
    KW T_KW_SYS_WRITE,"$sys_write"
    KW T_KW_SYS_CLOSE,"$sys_close"
    KW T_KW_SYS_MMAP, "$sys_mmap"
    KW T_KW_SYS_EXIT, "$sys_exit"
    KW T_KW_TRUE,     "true"
    KW T_KW_FALSE,    "false"
    .byte 0

# our operator kind (64..95) -> operator index of the continuation mask's numbering (snippet 2), 0xFF = none
.Llex_eoltab:
    .byte 13, 14, 15, 16, 17        # + - * // %
    .byte 4, 2, 3, 30               # & | ^ ~
    .byte 11, 12                    # <&s >&s
    .byte 5, 6, 7, 8, 9, 10         # == != < <= > >=
    .byte 1, 0, 29                  # && || !
    .byte 18, 19                    # <- ->
    .byte 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF   # ( ) { } [ ]
    .byte 20, 0xFF, 0xFF, 21        # , ; : .

# token-kind name table: 16 bytes per kind, index = kind (unused kinds read "?")
.macro TNAME s
    .asciz "\s"
    .balign 16
.endm
.balign 16
.Llex_names:
    TNAME "EOF"
    TNAME "IDENT"
    TNAME "INT"
    TNAME "STR"
    .rept 12
    TNAME "?"
    .endr
    TNAME "KW_STRUCT"
    TNAME "KW_FN"
    TNAME "KW_VAR"
    TNAME "KW_BUF"
    TNAME "KW_IF"
    TNAME "KW_ELSE"
    TNAME "KW_WHILE"
    TNAME "KW_BREAK"
    TNAME "KW_CONTINUE"
    TNAME "KW_RET"
    TNAME "KW_TRUE"
    TNAME "KW_FALSE"
    .rept 4
    TNAME "?"
    .endr
    TNAME "KW_SYS_OPEN"
    TNAME "KW_SYS_READ"
    TNAME "KW_SYS_WRITE"
    TNAME "KW_SYS_CLOSE"
    TNAME "KW_SYS_MMAP"
    TNAME "KW_SYS_EXIT"
    .rept 26
    TNAME "?"
    .endr
    TNAME "OP_PLUS"
    TNAME "OP_MINUS"
    TNAME "OP_STAR"
    TNAME "OP_FLOORDIV"
    TNAME "OP_PERCENT"
    TNAME "OP_AMP"
    TNAME "OP_PIPE"
    TNAME "OP_CARET"
    TNAME "OP_TILDE"
    TNAME "OP_SHL"
    TNAME "OP_SHR"
    TNAME "OP_EQ"
    TNAME "OP_NE"
    TNAME "OP_LT"
    TNAME "OP_LE"
    TNAME "OP_GT"
    TNAME "OP_GE"
    TNAME "OP_ANDAND"
    TNAME "OP_OROR"
    TNAME "OP_BANG"
    TNAME "OP_ASSIGN"
    TNAME "OP_ARROW"
    TNAME "OP_LPAREN"
    TNAME "OP_RPAREN"
    TNAME "OP_LBRACE"
    TNAME "OP_RBRACE"
    TNAME "OP_LBRACK"
    TNAME "OP_RBRACK"
    TNAME "OP_COMMA"
    TNAME "OP_SEMI"
    TNAME "OP_COLON"
    TNAME "OP_DOT"

.text

# ---------------------------------------------------------------------------------------------------------------
# prim_lex_init
#   purpose : reset the lexer: cursor = ST_src_base, line = 1, peek invalid, current token = EOF line 1,
#             EOL state cleared, keyword table (18 entries) built by hashing the literal strings.
#   inputs  : ST_src_base / ST_src_len already set (by prim_read_source). Idempotent.
#   outputs : none.   clobbers: RAX RCX RDX RSI RDI R8-R11.   errors: none.
# ---------------------------------------------------------------------------------------------------------------
prim_lex_init:
    push  rbx
    push  r12
    push  r13
    LDS   rax, ST_src_base
    STS   ST_src_cur, rax
    mov   eax, 1
    STS   ST_line, rax
    xor   eax, eax
    STS   ST_peek_valid, rax
    STS   ST_peek_kind, rax
    STS   ST_peek_line, rax
    STS   ST_peek_value, rax
    STS   ST_peek_ptr, rax
    STS   ST_peek_len, rax
    STS   ST_tok_kind, rax
    STS   ST_tok_value, rax
    STS   ST_tok_ptr, rax
    STS   ST_tok_len, rax
    mov   eax, 1
    STS   ST_tok_line, rax
    mov   qword ptr [rip + .Llex_priv + LP_depth], 0
    mov   qword ptr [rip + .Llex_priv + LP_last], 0
    lea   rbx, [rip + .Llex_kwsrc]
    lea   r12, [rip + .Llex_kwtab]
.Llex_init_kw:
    movzx r13d, byte ptr [rbx]          # kind (0 = end of list)
    test  r13d, r13d
    jz    .Llex_init_done
    inc   rbx                           # text start
    mov   rdi, rbx
    xor   esi, esi
.Llex_init_len:
    cmp   byte ptr [rbx + rsi], 0
    je    .Llex_init_have
    inc   rsi
    jmp   .Llex_init_len
.Llex_init_have:
    mov   [r12 + 16], rsi               # len
    mov   [r12 + 24], rdi               # ptr
    mov   [r12 + 8], r13                # kind
    lea   rbx, [rbx + rsi + 1]          # next record
    call  prim_fnv1a64                    # RDI = ptr, RSI = len
    mov   [r12], rax
    add   r12, 32
    jmp   .Llex_init_kw
.Llex_init_done:
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------------------------
# .Llex_kwlook (internal): RDI = hash, RSI = ptr, RDX = len  ->  EAX = keyword kind or 0.
#   Hash match is confirmed by length and byte comparison. Clobbers RCX R8-R11.
# ---------------------------------------------------------------------------------------------------------------
.Llex_kwlook:
    lea   r8, [rip + .Llex_kwtab]
    mov   ecx, LEX_NKW
.Llex_kwl_loop:
    cmp   rdi, [r8]
    jne   .Llex_kwl_next
    cmp   rdx, [r8 + 16]
    jne   .Llex_kwl_next
    mov   r9, [r8 + 24]
    xor   r10d, r10d
.Llex_kwl_cmp:
    cmp   r10, rdx
    jae   .Llex_kwl_hit
    movzx eax, byte ptr [r9 + r10]
    cmp   al, byte ptr [rsi + r10]
    jne   .Llex_kwl_next
    inc   r10
    jmp   .Llex_kwl_cmp
.Llex_kwl_hit:
    mov   eax, [r8 + 8]
    ret
.Llex_kwl_next:
    add   r8, 32
    dec   ecx
    jnz   .Llex_kwl_loop
    xor   eax, eax
    ret

# ---------------------------------------------------------------------------------------------------------------
# .Llex_idch (internal): EAX = byte (zero-extended)  ->  CF = 1 if [A-Za-z0-9_].  Clobbers ECX.
# ---------------------------------------------------------------------------------------------------------------
.Llex_idch:
    lea   ecx, [rax - 0x30]
    cmp   ecx, 9
    jbe   .Llex_idch_y
    cmp   eax, 0x5F
    je    .Llex_idch_y
    mov   ecx, eax
    or    ecx, 0x20
    sub   ecx, 0x61
    cmp   ecx, 25
    jbe   .Llex_idch_y
    clc
    ret
.Llex_idch_y:
    stc
    ret

# ---------------------------------------------------------------------------------------------------------------
# .Llex_dval (internal): EAX = byte -> EAX = digit value 0..15 for [0-9A-Fa-f], else 0xFF. Clobbers ECX.
# ---------------------------------------------------------------------------------------------------------------
.Llex_dval:
    lea   ecx, [rax - 0x30]
    cmp   ecx, 9
    jbe   .Llex_dval_ok
    mov   ecx, eax
    or    ecx, 0x20
    sub   ecx, 0x61
    cmp   ecx, 5
    ja    .Llex_dval_no
    lea   eax, [rcx + 10]
    ret
.Llex_dval_ok:
    mov   eax, ecx
    ret
.Llex_dval_no:
    mov   eax, 0xFF
    ret

# ---------------------------------------------------------------------------------------------------------------
# .Llex_eol_decide (internal): RDI = depth, RSI = kind of the last token on the line
#   -> EAX = 1 emit the virtual ';', 0 the statement continues.  Port of snippet 2 (eol_decide) with the kind
#   translation table and the ; { } exception (see file header).  Clobbers RSI RAX.
# ---------------------------------------------------------------------------------------------------------------
.Llex_eol_decide:
    cmp   esi, T_OP_SEMI
    je    .Llex_eold_cont
    cmp   esi, T_OP_LBRACE
    je    .Llex_eold_cont
    cmp   esi, T_OP_RBRACE
    je    .Llex_eold_cont
    test  rdi, rdi
    jnz   .Llex_eold_cont               # inside ( ) or [ ]: never terminate
    sub   esi, 64
    cmp   esi, 31
    ja    .Llex_eold_term               # not an operator kind (identifier, literal, keyword, ...)
    lea   rax, [rip + .Llex_eoltab]
    movzx esi, byte ptr [rax + rsi]
    cmp   esi, 63
    ja    .Llex_eold_term
    mov   eax, 0x1FFCE003
    bt    eax, esi
    jc    .Llex_eold_cont
.Llex_eold_term:
    mov   eax, 1
    ret
.Llex_eold_cont:
    xor   eax, eax
    ret

# ---------------------------------------------------------------------------------------------------------------
# .Llex_scan (internal): scan the next token starting at ST_src_cur.
#   outputs : scratch token in .Llex_priv (LP_kind/line/value/ptr/len), RAX = kind; ST_src_cur, ST_line and the
#             EOL state advanced.
#   errors  : ERR_BOOT_001 (lexical), ERR_BOOT_002 (string pool full).
#   regs    : RBX cursor, R12 source end, R13 current line, R14 token line, R15 scratch (value / string out ptr)
#   frame   : [rbp-48] = token length / string start, [rbp-56] = hash
# ---------------------------------------------------------------------------------------------------------------
.Llex_scan:
    push  rbp
    mov   rbp, rsp
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    sub   rsp, 16
    LDS   rbx, ST_src_cur
    LDS   r12, ST_src_base
    LDS   rax, ST_src_len
    add   r12, rax
    LDS   r13, ST_line

.Llex_skip:
    cmp   rbx, r12
    jae   .Llex_at_eof
    movzx eax, byte ptr [rbx]
    cmp   eax, 0x0A
    je    .Llex_nl
    cmp   eax, 0x20
    je    .Llex_ws
    cmp   eax, 0x09
    je    .Llex_ws
    cmp   eax, 0x0D
    je    .Llex_ws
    cmp   eax, 0x23
    je    .Llex_lcom
    cmp   eax, 0x2F
    jne   .Llex_tok
    lea   rcx, [rbx + 1]
    cmp   rcx, r12
    jae   .Llex_tok
    cmp   byte ptr [rcx], 0x3F
    je    .Llex_bcom
    jmp   .Llex_tok
.Llex_ws:
    inc   rbx
    jmp   .Llex_skip

# '#' comment: runs to (not including) the LF
.Llex_lcom:
    inc   rbx
.Llex_lcom_l:
    cmp   rbx, r12
    jae   .Llex_skip
    movzx eax, byte ptr [rbx]
    cmp   eax, 0x0A
    je    .Llex_skip
    test  eax, eax
    jz    .Llex_nul
    inc   rbx
    jmp   .Llex_lcom_l

# physical line end (LF at RBX)
.Llex_nl:
    inc   rbx
    mov   r14, r13                      # line that just ended
    inc   r13
.Llex_eolchk:                           # R14 = line to give a virtual terminator
    LDS   rax, ST_flags
    test  al, FLAG_EOL_SEMI
    jz    .Llex_skip
    mov   rsi, [rip + .Llex_priv + LP_last]
    test  rsi, rsi
    jz    .Llex_skip
    mov   qword ptr [rip + .Llex_priv + LP_last], 0
    mov   rdi, [rip + .Llex_priv + LP_depth]
    call  .Llex_eol_decide
    test  eax, eax
    jz    .Llex_skip
    jmp   .Llex_ret_virt

# '/?' ... '?/' block comment (RBX at '/')
.Llex_bcom:
    mov   r14, r13                      # start line
    lea   rdi, [rbx + 2]
    xor   esi, esi                      # LFs crossed
.Llex_bc_l:
    lea   rax, [rdi + 1]
    cmp   rax, r12
    jae   .Llex_bc_unterm
    movzx eax, byte ptr [rdi]
    test  eax, eax
    jz    .Llex_bc_nul
    cmp   eax, 0x0A
    jne   .Llex_bc_nonl
    inc   rsi
.Llex_bc_nonl:
    cmp   eax, 0x3F
    jne   .Llex_bc_adv
    cmp   byte ptr [rdi + 1], 0x2F
    je    .Llex_bc_closed
.Llex_bc_adv:
    inc   rdi
    jmp   .Llex_bc_l
.Llex_bc_closed:
    lea   rbx, [rdi + 2]
    add   r13, rsi
    test  rsi, rsi
    jz    .Llex_skip
    jmp   .Llex_eolchk                  # a block comment holding a LF counts as a line break
.Llex_bc_nul:
    lea   rcx, [r14 + rsi]
    STS   ST_tok_line, rcx
    FAIL  ERR_BOOT_001, "NUL byte in source"
.Llex_bc_unterm:
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "unterminated block comment"
.Llex_nul:
    STS   ST_tok_line, r13
    FAIL  ERR_BOOT_001, "NUL byte in source"

# end of input: the last physical line may need its terminator, then EOF (repeatable)
.Llex_at_eof:
    mov   r14, r13
    LDS   rax, ST_flags
    test  al, FLAG_EOL_SEMI
    jz    .Llex_eof_tok
    mov   rsi, [rip + .Llex_priv + LP_last]
    test  rsi, rsi
    jz    .Llex_eof_tok
    mov   qword ptr [rip + .Llex_priv + LP_last], 0
    mov   rdi, [rip + .Llex_priv + LP_depth]
    call  .Llex_eol_decide
    test  eax, eax
    jnz   .Llex_ret_virt
.Llex_eof_tok:
    mov   esi, T_EOF
    xor   edi, edi
    xor   edx, edx
    xor   r8d, r8d
    jmp   .Llex_ret_tok

# ---- token dispatch ------------------------------------------------------------------------------------
.Llex_tok:
    mov   r14, r13
    lea   ecx, [rax - 0x30]
    cmp   ecx, 9
    jbe   .Llex_number
    cmp   eax, 0x5F
    je    .Llex_ident
    mov   ecx, eax
    or    ecx, 0x20
    sub   ecx, 0x61
    cmp   ecx, 25
    jbe   .Llex_ident
    cmp   eax, 0x24
    je    .Llex_dollar
    cmp   eax, 0x22
    je    .Llex_string
    jmp   .Llex_oper

# ---- identifiers / true / false ---------------------------------------------------------------------------
.Llex_ident:
    mov   r15, rbx
.Llex_id_l:
    inc   rbx
    cmp   rbx, r12
    jae   .Llex_id_end
    movzx eax, byte ptr [rbx]
    call  .Llex_idch
    jc    .Llex_id_l
.Llex_id_end:
    mov   rax, rbx
    sub   rax, r15
    mov   [rbp - 48], rax
    cmp   rax, MAX_IDENT
    ja    .Llex_id_long
    cmp   rax, 5
    jb    .Llex_id_ok
    cmp   word ptr [r15], 0x5F5F
    jne   .Llex_id_ok
    cmp   word ptr [rbx - 2], 0x5F5F
    jne   .Llex_id_ok
    cmp   byte ptr [r15 + 2], 0x5F
    jne   .Llex_id_dunder               # "__x__" (snippet 7); "___..." is not a dunder
.Llex_id_ok:
    mov   rdi, r15
    mov   rsi, [rbp - 48]
    call  prim_fnv1a64
    mov   [rbp - 56], rax
    mov   rdi, rax
    mov   rsi, r15
    mov   rdx, [rbp - 48]
    call  .Llex_kwlook
    test  eax, eax
    jnz   .Llex_id_kw
    mov   esi, T_IDENT
    mov   rdi, [rbp - 56]
    mov   rdx, r15
    mov   r8, [rbp - 48]
    jmp   .Llex_ret_tok
.Llex_id_kw:
    mov   esi, eax
    xor   edi, edi
    mov   rdx, r15
    mov   r8, [rbp - 48]
    jmp   .Llex_ret_tok
.Llex_id_long:
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "identifier longer than 60 bytes"
.Llex_id_dunder:
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "dunder identifier (__x__) is not allowed in Vetra-0"

# ---- $keyword ------------------------------------------------------------------------------------------------
.Llex_dollar:
    mov   r15, rbx
    inc   rbx
    cmp   rbx, r12
    jae   .Llex_dl_bad
    movzx eax, byte ptr [rbx]
    cmp   eax, 0x5F
    je    .Llex_dl_l
    mov   ecx, eax
    or    ecx, 0x20
    sub   ecx, 0x61
    cmp   ecx, 25
    ja    .Llex_dl_bad
.Llex_dl_l:
    inc   rbx
    cmp   rbx, r12
    jae   .Llex_dl_end
    movzx eax, byte ptr [rbx]
    call  .Llex_idch
    jc    .Llex_dl_l
.Llex_dl_end:
    mov   rax, rbx
    sub   rax, r15                      # lexeme length including '$'
    mov   [rbp - 48], rax
    cmp   rax, MAX_IDENT + 1
    ja    .Llex_id_long
    mov   rdi, r15
    mov   rsi, rax
    call  prim_fnv1a64
    mov   rdi, rax
    mov   rsi, r15
    mov   rdx, [rbp - 48]
    call  .Llex_kwlook
    test  eax, eax
    jnz   .Llex_id_kw
.Llex_dl_bad:
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "unknown $-keyword"

# ---- integer literals ---------------------------------------------------------------------------------------
# R15 value, R9 base, R10 digit count, R11 previous char was a digit
.Llex_number:
    xor   r15d, r15d
    mov   r9d, 10
    xor   r10d, r10d
    xor   r11d, r11d
    cmp   eax, 0x30
    jne   .Llex_num_loop
    lea   rcx, [rbx + 1]
    cmp   rcx, r12
    jae   .Llex_num_loop
    movzx edx, byte ptr [rcx]
    cmp   edx, 0x78                     # 'x'
    je    .Llex_num_hex
    cmp   edx, 0x62                     # 'b'
    jne   .Llex_num_loop
    mov   r9d, 2
    add   rbx, 2
    jmp   .Llex_num_loop
.Llex_num_hex:
    mov   r9d, 16
    add   rbx, 2
.Llex_num_loop:
    cmp   rbx, r12
    jae   .Llex_num_end
    movzx eax, byte ptr [rbx]
    cmp   eax, 0x5F
    je    .Llex_num_us
    call  .Llex_dval
    cmp   eax, r9d
    jae   .Llex_num_end
    mov   ecx, eax                      # digit
    cmp   r9d, 10
    jne   .Llex_num_pow2
    mov   rax, r15
    mov   r8d, 10
    mul   r8
    jc    .Llex_num_ovf
    add   rax, rcx
    jc    .Llex_num_ovf
    mov   r15, rax
    jmp   .Llex_num_acc
.Llex_num_pow2:
    cmp   r9d, 16
    jne   .Llex_num_bin
    mov   rax, r15
    shr   rax, 60
    jnz   .Llex_num_ovf
    shl   r15, 4
    or    r15, rcx
    jmp   .Llex_num_acc
.Llex_num_bin:
    mov   rax, r15
    shr   rax, 63
    jnz   .Llex_num_ovf
    shl   r15, 1
    or    r15, rcx
.Llex_num_acc:
    inc   r10
    mov   r11d, 1
    inc   rbx
    jmp   .Llex_num_loop
.Llex_num_us:
    test  r11d, r11d
    jz    .Llex_num_bad
    lea   rcx, [rbx + 1]
    cmp   rcx, r12
    jae   .Llex_num_bad
    movzx eax, byte ptr [rcx]
    call  .Llex_dval
    cmp   eax, r9d
    jae   .Llex_num_bad
    xor   r11d, r11d
    inc   rbx
    jmp   .Llex_num_loop
.Llex_num_end:
    test  r10, r10
    jz    .Llex_num_bad                 # "0x", "0b" without digits
    cmp   rbx, r12
    jae   .Llex_num_done
    movzx eax, byte ptr [rbx]
    call  .Llex_idch
    jc    .Llex_num_bad                 # "12ab", "0b12", "0xZ"
.Llex_num_done:
    mov   esi, T_INT
    mov   rdi, r15
    xor   edx, edx
    xor   r8d, r8d
    jmp   .Llex_ret_tok
.Llex_num_bad:
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "malformed integer literal"
.Llex_num_ovf:
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "integer literal does not fit in 64 bits"

# ---- string literals ----------------------------------------------------------------------------------------
# R15 = next output byte in the data region, [rbp-48] = start of the decoded string
.Llex_string:
    LDS   r15, ST_data_cur
    mov   [rbp - 48], r15
    inc   rbx
.Llex_str_loop:
    cmp   rbx, r12
    jae   .Llex_str_unterm
    movzx eax, byte ptr [rbx]
    cmp   eax, 0x22
    je    .Llex_str_close
    cmp   eax, 0x5C
    je    .Llex_str_esc
    cmp   eax, 0x0A
    je    .Llex_str_nl
    cmp   eax, 0x0D
    je    .Llex_str_nl
    test  eax, eax
    jz    .Llex_str_nul
    inc   rbx
.Llex_str_put:                          # AL = byte to append (room for it and the final NUL is required)
    LDS   rcx, ST_data_end
    lea   rdx, [r15 + 1]
    cmp   rdx, rcx
    jae   .Llex_str_full
    mov   [r15], al
    inc   r15
    jmp   .Llex_str_loop
.Llex_str_esc:
    lea   rcx, [rbx + 1]
    cmp   rcx, r12
    jae   .Llex_str_unterm
    movzx edx, byte ptr [rcx]
    add   rbx, 2
    cmp   edx, 0x6E                     # n
    mov   eax, 0x0A
    je    .Llex_str_put
    cmp   edx, 0x74                     # t
    mov   eax, 0x09
    je    .Llex_str_put
    cmp   edx, 0x72                     # r
    mov   eax, 0x0D
    je    .Llex_str_put
    cmp   edx, 0x5C                     # backslash
    mov   eax, 0x5C
    je    .Llex_str_put
    cmp   edx, 0x22                     # double quote
    mov   eax, 0x22
    je    .Llex_str_put
    cmp   edx, 0x30                     # 0
    mov   eax, 0
    je    .Llex_str_put
    cmp   edx, 0x78                     # x HH
    jne   .Llex_str_badesc
    lea   rcx, [rbx + 1]
    cmp   rcx, r12
    jae   .Llex_str_badesc
    movzx eax, byte ptr [rbx]
    call  .Llex_dval
    cmp   eax, 16
    jae   .Llex_str_badesc
    mov   r8d, eax
    movzx eax, byte ptr [rbx + 1]
    call  .Llex_dval
    cmp   eax, 16
    jae   .Llex_str_badesc
    shl   r8d, 4
    or    eax, r8d
    add   rbx, 2
    jmp   .Llex_str_put
.Llex_str_close:
    inc   rbx
    LDS   rcx, ST_data_end
    cmp   r15, rcx
    jae   .Llex_str_full
    mov   byte ptr [r15], 0
    lea   rdx, [r15 + 1]
    STS   ST_data_cur, rdx
    mov   rdx, [rbp - 48]               # ptr
    mov   r8, r15
    sub   r8, rdx                       # decoded length
    mov   rdi, rdx
    LDS   rax, ST_data_base
    sub   rdi, rax                      # value = offset in the data region
    mov   esi, T_STR
    jmp   .Llex_ret_tok
.Llex_str_unterm:
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "unterminated string literal"
.Llex_str_nl:
    STS   ST_tok_line, r13
    FAIL  ERR_BOOT_001, "newline in string literal"
.Llex_str_nul:
    STS   ST_tok_line, r13
    FAIL  ERR_BOOT_001, "NUL byte in source"
.Llex_str_badesc:
    STS   ST_tok_line, r13
    FAIL  ERR_BOOT_001, "invalid escape sequence in string literal"
.Llex_str_full:
    STS   ST_tok_line, r14
    mov   edi, REG_DATA
    jmp   prim_fail_region

# ---- operators and punctuation (longest match) ----------------------------------------------------------------
# EAX = first byte, EDX = second byte (0 at end of input), R8D = third byte
.Llex_oper:
    xor   edx, edx
    xor   r8d, r8d
    lea   rcx, [rbx + 1]
    cmp   rcx, r12
    jae   .Llex_op_have
    movzx edx, byte ptr [rcx]
    inc   rcx
    cmp   rcx, r12
    jae   .Llex_op_have
    movzx r8d, byte ptr [rcx]
.Llex_op_have:
    cmp   eax, 0x2D                     # -
    jne   .Llex_op_nminus
    cmp   edx, 0x3E
    mov   esi, T_OP_ARROW
    je    .Llex_op2
    mov   esi, T_OP_MINUS
    jmp   .Llex_op1
.Llex_op_nminus:
    cmp   eax, 0x3C                     # <
    jne   .Llex_op_nlt
    cmp   edx, 0x26                     # <&s
    jne   .Llex_op_lt2
    cmp   r8d, 0x73
    mov   esi, T_OP_SHL
    je    .Llex_op3
.Llex_op_lt2:
    cmp   edx, 0x2D                     # <-
    mov   esi, T_OP_ASSIGN
    je    .Llex_op2
    cmp   edx, 0x3D                     # <=
    mov   esi, T_OP_LE
    je    .Llex_op2
    mov   esi, T_OP_LT
    jmp   .Llex_op1
.Llex_op_nlt:
    cmp   eax, 0x3E                     # >
    jne   .Llex_op_ngt
    cmp   edx, 0x26                     # >&s
    jne   .Llex_op_gt2
    cmp   r8d, 0x73
    mov   esi, T_OP_SHR
    je    .Llex_op3
.Llex_op_gt2:
    cmp   edx, 0x3D                     # >=
    mov   esi, T_OP_GE
    je    .Llex_op2
    mov   esi, T_OP_GT
    jmp   .Llex_op1
.Llex_op_ngt:
    cmp   eax, 0x2F                     # / : "/?" never reaches here
    jne   .Llex_op_nslash
    cmp   edx, 0x2F
    mov   esi, T_OP_FLOORDIV
    je    .Llex_op2
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "'/' is not an operator in Vetra-0; use // for floor division"
.Llex_op_nslash:
    cmp   eax, 0x3D                     # =
    jne   .Llex_op_neq
    cmp   edx, 0x3D
    mov   esi, T_OP_EQ
    je    .Llex_op2
    STS   ST_tok_line, r14
    FAIL  ERR_BOOT_001, "'=' is not an operator in Vetra-0; use <- to assign and == to compare"
.Llex_op_neq:
    cmp   eax, 0x21                     # !
    jne   .Llex_op_nbang
    cmp   edx, 0x3D
    mov   esi, T_OP_NE
    je    .Llex_op2
    mov   esi, T_OP_BANG
    jmp   .Llex_op1
.Llex_op_nbang:
    cmp   eax, 0x26                     # &
    jne   .Llex_op_namp
    cmp   edx, 0x26
    mov   esi, T_OP_ANDAND
    je    .Llex_op2
    mov   esi, T_OP_AMP
    jmp   .Llex_op1
.Llex_op_namp:
    cmp   eax, 0x7C                     # |
    jne   .Llex_op_npipe
    cmp   edx, 0x7C
    mov   esi, T_OP_OROR
    je    .Llex_op2
    mov   esi, T_OP_PIPE
    jmp   .Llex_op1
.Llex_op_npipe:
    cmp   eax, 0x2B
    mov   esi, T_OP_PLUS
    je    .Llex_op1
    cmp   eax, 0x2A
    mov   esi, T_OP_STAR
    je    .Llex_op1
    cmp   eax, 0x25
    mov   esi, T_OP_PERCENT
    je    .Llex_op1
    cmp   eax, 0x5E
    mov   esi, T_OP_CARET
    je    .Llex_op1
    cmp   eax, 0x7E
    mov   esi, T_OP_TILDE
    je    .Llex_op1
    cmp   eax, 0x28
    mov   esi, T_OP_LPAREN
    je    .Llex_op1
    cmp   eax, 0x29
    mov   esi, T_OP_RPAREN
    je    .Llex_op1
    cmp   eax, 0x7B
    mov   esi, T_OP_LBRACE
    je    .Llex_op1
    cmp   eax, 0x7D
    mov   esi, T_OP_RBRACE
    je    .Llex_op1
    cmp   eax, 0x5B
    mov   esi, T_OP_LBRACK
    je    .Llex_op1
    cmp   eax, 0x5D
    mov   esi, T_OP_RBRACK
    je    .Llex_op1
    cmp   eax, 0x2C
    mov   esi, T_OP_COMMA
    je    .Llex_op1
    cmp   eax, 0x3B
    mov   esi, T_OP_SEMI
    je    .Llex_op1
    cmp   eax, 0x3A
    mov   esi, T_OP_COLON
    je    .Llex_op1
    cmp   eax, 0x2E
    mov   esi, T_OP_DOT
    je    .Llex_op1
    STS   ST_tok_line, r14
    test  eax, eax
    jz    .Llex_op_nul
    cmp   eax, 0x80
    jae   .Llex_op_hi
    FAIL  ERR_BOOT_001, "invalid character in source"
.Llex_op_hi:
    FAIL  ERR_BOOT_001, "non-ASCII byte outside a string literal or comment"
.Llex_op_nul:
    FAIL  ERR_BOOT_001, "NUL byte in source"
.Llex_op3:
    inc   rbx
.Llex_op2:
    inc   rbx
.Llex_op1:
    inc   rbx
    xor   edi, edi
    xor   edx, edx
    xor   r8d, r8d
    jmp   .Llex_ret_tok

# ---- exits ----------------------------------------------------------------------------------------------------
# virtual terminator: line R14, cursor/line as they stand, EOL state already updated
.Llex_ret_virt:
    mov   esi, T_OP_SEMI
    xor   edi, edi
    xor   edx, edx
    xor   r8d, r8d
    lea   r9, [rip + .Llex_priv]
    jmp   .Llex_ret_store
# real token: ESI kind, RDI value, RDX ptr, R8 len, R14 line
.Llex_ret_tok:
    lea   r9, [rip + .Llex_priv]
    mov   [r9 + LP_last], rsi           # last token of this physical line (EOF stores 0)
    cmp   esi, T_OP_LPAREN
    je    .Llex_ret_open
    cmp   esi, T_OP_LBRACK
    je    .Llex_ret_open
    cmp   esi, T_OP_RPAREN
    je    .Llex_ret_close
    cmp   esi, T_OP_RBRACK
    jne   .Llex_ret_store
.Llex_ret_close:
    cmp   qword ptr [r9 + LP_depth], 0
    je    .Llex_ret_store
    dec   qword ptr [r9 + LP_depth]
    jmp   .Llex_ret_store
.Llex_ret_open:
    inc   qword ptr [r9 + LP_depth]
.Llex_ret_store:
    mov   [r9 + LP_kind], rsi
    mov   [r9 + LP_line], r14
    mov   [r9 + LP_value], rdi
    mov   [r9 + LP_ptr], rdx
    mov   [r9 + LP_len], r8
    STS   ST_src_cur, rbx
    STS   ST_line, r13
    mov   eax, esi
    add   rsp, 16
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    pop   rbp
    ret

# ---------------------------------------------------------------------------------------------------------------
# prim_lex_next
#   purpose : advance: the current token (ST_tok_kind/line/value/ptr/len) becomes the lookahead token if one is
#             pending, else the next scanned token.
#   outputs : RAX = kind of the new current token (T_EOF repeatedly at the end).
#   clobbers: RCX RDX RSI RDI R8-R11.   errors: lexical errors (ERR_BOOT_001), string pool full (ERR_BOOT_002).
# ---------------------------------------------------------------------------------------------------------------
prim_lex_next:
    LDS   rax, ST_peek_valid
    test  rax, rax
    jz    .Llex_next_scan
    LDS   rax, ST_peek_kind
    STS   ST_tok_kind, rax
    LDS   rcx, ST_peek_line
    STS   ST_tok_line, rcx
    LDS   rcx, ST_peek_value
    STS   ST_tok_value, rcx
    LDS   rcx, ST_peek_ptr
    STS   ST_tok_ptr, rcx
    LDS   rcx, ST_peek_len
    STS   ST_tok_len, rcx
    xor   ecx, ecx
    STS   ST_peek_valid, rcx
    ret
.Llex_next_scan:
    call  .Llex_scan
    lea   r9, [rip + .Llex_priv]
    mov   rax, [r9 + LP_kind]
    STS   ST_tok_kind, rax
    mov   rcx, [r9 + LP_line]
    STS   ST_tok_line, rcx
    mov   rcx, [r9 + LP_value]
    STS   ST_tok_value, rcx
    mov   rcx, [r9 + LP_ptr]
    STS   ST_tok_ptr, rcx
    mov   rcx, [r9 + LP_len]
    STS   ST_tok_len, rcx
    ret

# ---------------------------------------------------------------------------------------------------------------
# prim_lex_peek
#   purpose : look at the next token without consuming it (scans into ST_peek_* once; repeated calls are free).
#   outputs : RAX = kind of the next token.   clobbers/errors: as prim_lex_next.
# ---------------------------------------------------------------------------------------------------------------
prim_lex_peek:
    LDS   rax, ST_peek_valid
    test  rax, rax
    jz    .Llex_peek_scan
    LDS   rax, ST_peek_kind
    ret
.Llex_peek_scan:
    call  .Llex_scan
    lea   r9, [rip + .Llex_priv]
    mov   rax, [r9 + LP_kind]
    STS   ST_peek_kind, rax
    mov   rcx, [r9 + LP_line]
    STS   ST_peek_line, rcx
    mov   rcx, [r9 + LP_value]
    STS   ST_peek_value, rcx
    mov   rcx, [r9 + LP_ptr]
    STS   ST_peek_ptr, rcx
    mov   rcx, [r9 + LP_len]
    STS   ST_peek_len, rcx
    mov   ecx, 1
    STS   ST_peek_valid, rcx
    ret

# ---------------------------------------------------------------------------------------------------------------
# prim_lex_save / prim_lex_restore
#   RDI = buffer of 16 qwords: [0] cursor [1] line [2..6] current kind,line,value,ptr,len [7] peek_valid
#   [8..12] peek kind,line,value,ptr,len [13] EOL depth [14] EOL last-kind [15] reserved (0).
#   restore reinstates exactly that state (string-pool bytes appended meanwhile are not released).
#   clobbers: RAX.  errors: none.
# ---------------------------------------------------------------------------------------------------------------
prim_lex_save:
    LDS   rax, ST_src_cur
    mov   [rdi], rax
    LDS   rax, ST_line
    mov   [rdi + 8], rax
    LDS   rax, ST_tok_kind
    mov   [rdi + 16], rax
    LDS   rax, ST_tok_line
    mov   [rdi + 24], rax
    LDS   rax, ST_tok_value
    mov   [rdi + 32], rax
    LDS   rax, ST_tok_ptr
    mov   [rdi + 40], rax
    LDS   rax, ST_tok_len
    mov   [rdi + 48], rax
    LDS   rax, ST_peek_valid
    mov   [rdi + 56], rax
    LDS   rax, ST_peek_kind
    mov   [rdi + 64], rax
    LDS   rax, ST_peek_line
    mov   [rdi + 72], rax
    LDS   rax, ST_peek_value
    mov   [rdi + 80], rax
    LDS   rax, ST_peek_ptr
    mov   [rdi + 88], rax
    LDS   rax, ST_peek_len
    mov   [rdi + 96], rax
    mov   rax, [rip + .Llex_priv + LP_depth]
    mov   [rdi + 104], rax
    mov   rax, [rip + .Llex_priv + LP_last]
    mov   [rdi + 112], rax
    mov   qword ptr [rdi + 120], 0
    ret

prim_lex_restore:
    mov   rax, [rdi]
    STS   ST_src_cur, rax
    mov   rax, [rdi + 8]
    STS   ST_line, rax
    mov   rax, [rdi + 16]
    STS   ST_tok_kind, rax
    mov   rax, [rdi + 24]
    STS   ST_tok_line, rax
    mov   rax, [rdi + 32]
    STS   ST_tok_value, rax
    mov   rax, [rdi + 40]
    STS   ST_tok_ptr, rax
    mov   rax, [rdi + 48]
    STS   ST_tok_len, rax
    mov   rax, [rdi + 56]
    STS   ST_peek_valid, rax
    mov   rax, [rdi + 64]
    STS   ST_peek_kind, rax
    mov   rax, [rdi + 72]
    STS   ST_peek_line, rax
    mov   rax, [rdi + 80]
    STS   ST_peek_value, rax
    mov   rax, [rdi + 88]
    STS   ST_peek_ptr, rax
    mov   rax, [rdi + 96]
    STS   ST_peek_len, rax
    mov   rax, [rdi + 104]
    mov   [rip + .Llex_priv + LP_depth], rax
    mov   rax, [rdi + 112]
    mov   [rip + .Llex_priv + LP_last], rax
    ret

# ---------------------------------------------------------------------------------------------------------------
# prim_tok_name
#   purpose : name of a token kind for dumps/diagnostics ("EOF" "IDENT" "INT" "STR" "KW_FN" "OP_PLUS" ...,
#             the T_* constant names without the T_ prefix; unknown kinds give "?").
#   inputs  : RDI = kind.   outputs: RAX = pointer to a NUL-terminated string (read-only).   clobbers: RDI.
# ---------------------------------------------------------------------------------------------------------------
prim_tok_name:
    cmp   rdi, T_MAX
    jb    .Llex_tn_ok
    mov   edi, 4                        # a "?" slot
.Llex_tn_ok:
    shl   rdi, 4
    lea   rax, [rip + .Llex_names]
    add   rax, rdi
    ret

.ifndef RELEASE
# ---------------------------------------------------------------------------------------------------------------
# dump helpers (debug builds).  Output is buffered in .Llex_dbuf and flushed through prim_write_all(1, ...).
# ---------------------------------------------------------------------------------------------------------------
# .Llex_dflush: write the buffer to fd 1 and empty it. Failure => ERR_BOOT_006.
.Llex_dflush:
    mov   rdx, [rip + .Llex_dn]
    test  rdx, rdx
    jz    .Llex_dfl_done
    mov   qword ptr [rip + .Llex_dn], 0
    mov   edi, 1
    lea   rsi, [rip + .Llex_dbuf]
    call  prim_write_all
    test  rax, rax
    jnz   .Llex_dfl_fail
.Llex_dfl_done:
    ret
.Llex_dfl_fail:
    FAIL  ERR_BOOT_006, "cannot write the token dump to stdout"

# .Llex_dputb: DIL = byte to append. Preserves every register except RAX RCX and flags.
.Llex_dputb:
    mov   rcx, [rip + .Llex_dn]
    lea   rax, [rip + .Llex_dbuf]
    mov   [rax + rcx], dil
    inc   rcx
    mov   [rip + .Llex_dn], rcx
    cmp   rcx, LEX_DBUF_SIZE
    jb    .Llex_dputb_ret
    push  rdi
    push  rsi
    push  rdx
    push  r8
    push  r9
    push  r10
    push  r11
    call  .Llex_dflush
    pop   r11
    pop   r10
    pop   r9
    pop   r8
    pop   rdx
    pop   rsi
    pop   rdi
.Llex_dputb_ret:
    ret

# .Llex_dcstr: RDI = NUL-terminated string
.Llex_dcstr:
    push  rbx
    mov   rbx, rdi
.Llex_dcs_l:
    movzx edi, byte ptr [rbx]
    test  edi, edi
    jz    .Llex_dcs_done
    call  .Llex_dputb
    inc   rbx
    jmp   .Llex_dcs_l
.Llex_dcs_done:
    pop   rbx
    ret

# .Llex_ddec: RDI = unsigned value, printed in decimal
.Llex_ddec:
    push  rbx
    push  r12
    sub   rsp, 32
    mov   rax, rdi
    xor   r12d, r12d                    # digit count
    mov   ebx, 10
.Llex_dd_l:
    xor   edx, edx
    div   rbx
    add   dl, 0x30
    mov   [rsp + r12], dl
    inc   r12
    test  rax, rax
    jnz   .Llex_dd_l
.Llex_dd_out:
    dec   r12
    movzx edi, byte ptr [rsp + r12]
    call  .Llex_dputb
    test  r12, r12
    jnz   .Llex_dd_out
    add   rsp, 32
    pop   r12
    pop   rbx
    ret

# .Llex_dhex16: RDI = value printed as 16 lowercase hex digits
.Llex_dhex16:
    push  rbx
    push  r12
    mov   rbx, rdi
    mov   r12d, 16
.Llex_dh_l:
    rol   rbx, 4
    mov   edi, ebx
    and   edi, 15
    cmp   edi, 10
    jb    .Llex_dh_dig
    add   edi, 0x27                     # 'a' - '0' - 10
.Llex_dh_dig:
    add   edi, 0x30
    call  .Llex_dputb
    dec   r12d
    jnz   .Llex_dh_l
    pop   r12
    pop   rbx
    ret

# .Llex_draw: RDI = ptr, RSI = len : raw bytes
.Llex_draw:
    push  rbx
    push  r12
    mov   rbx, rdi
    mov   r12, rsi
.Llex_dr_l:
    test  r12, r12
    jz    .Llex_dr_done
    movzx edi, byte ptr [rbx]
    call  .Llex_dputb
    inc   rbx
    dec   r12
    jmp   .Llex_dr_l
.Llex_dr_done:
    pop   r12
    pop   rbx
    ret

# .Llex_desc: RDI = ptr, RSI = len : escaped text (\n \t \r \\ \" \0, other bytes < 0x20, 0x7F and >= 0x80 as \xHH)
.Llex_desc:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi
    mov   r12, rsi
.Llex_de_l:
    test  r12, r12
    jz    .Llex_de_done
    movzx r13d, byte ptr [rbx]
    inc   rbx
    dec   r12
    mov   edi, 0x5C
    cmp   r13d, 0x0A
    mov   esi, 0x6E
    je    .Llex_de_two
    cmp   r13d, 0x09
    mov   esi, 0x74
    je    .Llex_de_two
    cmp   r13d, 0x0D
    mov   esi, 0x72
    je    .Llex_de_two
    cmp   r13d, 0x5C
    mov   esi, 0x5C
    je    .Llex_de_two
    cmp   r13d, 0x22
    mov   esi, 0x22
    je    .Llex_de_two
    test  r13d, r13d
    mov   esi, 0x30
    jz    .Llex_de_two
    cmp   r13d, 0x20
    jb    .Llex_de_hex
    cmp   r13d, 0x7E
    ja    .Llex_de_hex
    mov   edi, r13d
    call  .Llex_dputb
    jmp   .Llex_de_l
.Llex_de_two:
    push  rsi
    call  .Llex_dputb
    pop   rdi
    call  .Llex_dputb
    jmp   .Llex_de_l
.Llex_de_hex:
    mov   edi, 0x5C
    call  .Llex_dputb
    mov   edi, 0x78
    call  .Llex_dputb
    mov   edi, r13d
    shr   edi, 4
    cmp   edi, 10
    jb    .Llex_de_h1
    add   edi, 0x07
.Llex_de_h1:
    add   edi, 0x30
    call  .Llex_dputb
    mov   edi, r13d
    and   edi, 15
    cmp   edi, 10
    jb    .Llex_de_h2
    add   edi, 0x07
.Llex_de_h2:
    add   edi, 0x30
    call  .Llex_dputb
    jmp   .Llex_de_l
.Llex_de_done:
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------------------------
# prim_dump_tokens (debug builds, --dump-tokens)
#   purpose : initialise the lexer (prim_lex_init) and print every token, one per line, to fd 1, then the final EOF
#             line (format: docs/.vetra/tests/platform/vdk/seed/lex/FORMAT.md).  Lexical errors exit through prim_fatal as usual; the
#             diagnostic goes to stderr, the exit status is 1 and tokens still buffered are not written.
#   outputs : none (returns after the EOF line).   clobbers: caller-saved registers.
# ---------------------------------------------------------------------------------------------------------------
prim_dump_tokens:
    push  rbx
    push  r12
    mov   qword ptr [rip + .Llex_dn], 0
    call  prim_lex_init
.Llex_dt_loop:
    call  prim_lex_next
    mov   ebx, eax
    mov   edi, ebx
    call  prim_tok_name
    mov   rdi, rax
    call  .Llex_dcstr
    mov   edi, 0x20
    call  .Llex_dputb
    LDS   rdi, ST_tok_line
    call  .Llex_ddec
    cmp   ebx, T_IDENT
    je    .Llex_dt_ident
    cmp   ebx, T_INT
    je    .Llex_dt_int
    cmp   ebx, T_STR
    je    .Llex_dt_str
.Llex_dt_eol:
    mov   edi, 0x0A
    call  .Llex_dputb
    test  ebx, ebx
    jnz   .Llex_dt_loop
    call  .Llex_dflush
    pop   r12
    pop   rbx
    ret
.Llex_dt_ident:
    mov   edi, 0x20
    call  .Llex_dputb
    mov   edi, 0x30
    call  .Llex_dputb
    mov   edi, 0x78
    call  .Llex_dputb
    LDS   rdi, ST_tok_value
    call  .Llex_dhex16
    mov   edi, 0x20
    call  .Llex_dputb
    LDS   rdi, ST_tok_ptr
    LDS   rsi, ST_tok_len
    call  .Llex_draw
    jmp   .Llex_dt_eol
.Llex_dt_int:
    mov   edi, 0x20
    call  .Llex_dputb
    LDS   rdi, ST_tok_value
    call  .Llex_ddec
    jmp   .Llex_dt_eol
.Llex_dt_str:
    mov   edi, 0x20
    call  .Llex_dputb
    LDS   rdi, ST_tok_len
    call  .Llex_ddec
    mov   edi, 0x20
    call  .Llex_dputb
    mov   edi, 0x22
    call  .Llex_dputb
    LDS   rdi, ST_tok_ptr
    LDS   rsi, ST_tok_len
    call  .Llex_desc
    mov   edi, 0x22
    call  .Llex_dputb
    jmp   .Llex_dt_eol
.endif

.ifdef SELFTEST
# =============================================================================================================
# prim_st_lex : lexer known-answer tests (run by prim_selftest_main).  Returns EAX = number of failed tests.
# The tests drive the lexer on in-memory sources (STATE src fields and a private 4 KiB data pool are set up by
# .Lst_setup); failing inputs cannot be tested in-process (prim_fatal exits) and are covered by tests/platform/vdk/seed/lex.
# =============================================================================================================
.bss
.balign 16
.Lstlx_pool:   .skip 4096
.Lstlx_save:   .skip 128
.Lstlx_save2:  .skip 128
.section .rodata
# sources written out directly (GAS string escapes) for the cases that need quotes or backslashes
.Lstx_a:    .ascii "a"
.set .Lstx_a_n, . - .Lstx_a
.Lstx_i:    .ascii "0xFFFF_FFFF_FFFF_FFFF 0b1010_1010 9223372036854775808 18446744073709551615 007 0"
.set .Lstx_i_n, . - .Lstx_i
# source text:  "a\n\t\r\\\"\0\x41\xfF" "" "z"
.Lstx_s:    .ascii "\"a\\n\\t\\r\\\\\\\"\\0\\x41\\xfF\" \"\" \"z\""
.set .Lstx_s_n, . - .Lstx_s
.Lstx_s_exp: .byte 0x61, 0x0A, 0x09, 0x0D, 0x5C, 0x22, 0x00, 0x41, 0xFF, 0x00
.Lstx_lf:   .ascii "$fn:\"f\"()\n{\n  # c\n  /? x\n y ?/ a <- 1;\n}\n"
.set .Lstx_lf_n, . - .Lstx_lf
.Lstx_crlf: .ascii "$fn:\"f\"()\r\n{\r\n  # c\r\n  /? x\r\n y ?/ a <- 1;\r\n}\r\n"
.set .Lstx_crlf_n, . - .Lstx_crlf
.Lstx_ln:   .ascii "\n# c\n/? a\nb ?/\nx\n"
.set .Lstx_ln_n, . - .Lstx_ln
.Lstx_p:    .ascii "a <- b\n;"
.set .Lstx_p_n, . - .Lstx_p
.Lstx_nm_fn: .asciz "KW_FN"
.text

# .Lst_setup: RDI = source ptr, RSI = length, RDX = flags -> lexer initialised on that source
.Lst_setup:
    STS   ST_src_base, rdi
    STS   ST_src_len, rsi
    STS   ST_flags, rdx
    lea   rax, [rip + .Lstlx_pool]
    STS   ST_data_base, rax
    STS   ST_data_cur, rax
    add   rax, 4096
    STS   ST_data_end, rax
    jmp   prim_lex_init

# .Lst_expect: RDI = src, RSI = len, RDX = flags, RCX = kind list (bytes, 0-terminated; the 0 is the EOF kind)
#   -> EAX = 1 when the token kinds match one by one (and the stream ends with EOF)
.Lst_expect:
    push  rbx
    mov   rbx, rcx
    call  .Lst_setup
.Lst_ex_l:
    call  prim_lex_next
    movzx ecx, byte ptr [rbx]
    inc   rbx
    cmp   eax, ecx
    jne   .Lst_ex_bad
    test  ecx, ecx
    jnz   .Lst_ex_l
    mov   eax, 1
    pop   rbx
    ret
.Lst_ex_bad:
    xor   eax, eax
    pop   rbx
    ret

# .Lst_sig: lex the current source to EOF and fold (kind, line, value) into RAX (FNV-style)
.Lst_sig:
    push  rbx
    mov   rbx, 0xCBF29CE484222325
.Lst_sig_l:
    call  prim_lex_next
    mov   rcx, rax
    xor   rbx, rax
    imul  rbx, rbx, 0x1B3
    LDS   rax, ST_tok_line
    xor   rbx, rax
    imul  rbx, rbx, 0x1B3
    LDS   rax, ST_tok_value
    xor   rbx, rax
    imul  rbx, rbx, 0x1B3
    test  rcx, rcx
    jnz   .Lst_sig_l
    mov   rax, rbx
    pop   rbx
    ret

# .Lst_rec: EAX = 1 pass / 0 fail, RDI = name -> report, count failures in R12
.Lst_rec:
    mov   esi, eax
    xor   eax, 1
    add   r12d, eax
    jmp   prim_st_report

# LEXT name, flags, "source" (GAS string escapes), kind, kind, ... : lex and compare the kind stream
.macro LEXT tname, flags, src, kinds:vararg
    .pushsection .rodata
.Lstn\@: .asciz "\tname"
.Lsts\@: .ascii "\src"
.set .Lstl\@, . - .Lsts\@
.Lstk\@: .byte \kinds
    .byte 0
    .popsection
    lea   rdi, [rip + .Lsts\@]
    mov   esi, offset .Lstl\@
    mov   edx, \flags
    lea   rcx, [rip + .Lstk\@]
    call  .Lst_expect
    lea   rdi, [rip + .Lstn\@]
    call  .Lst_rec
.endm

# NM "name", label : define a rodata name and load RDI with it
.macro NM txt, label
    .pushsection .rodata
\label: .asciz "\txt"
    .popsection
    lea   rdi, [rip + \label]
.endm

# SETUP label, flags : lex-init on a rodata source defined above
.macro SETUP label, flags
    lea   rdi, [rip + \label]
    mov   esi, offset \label\()_n
    mov   edx, \flags
    call  .Lst_setup
.endm

prim_st_lex:
    push  rbx
    push  r12
    push  r13
    xor   r12d, r12d

    LEXT "lex-fn-header", 0, "$fn:\"main\"(){}", T_KW_FN, T_OP_COLON, T_STR, T_OP_LPAREN, T_OP_RPAREN, T_OP_LBRACE, T_OP_RBRACE
    LEXT "lex-keywords", 0, "$struct $fn $var $buf $if $else $while $break $continue $ret true false", T_KW_STRUCT, T_KW_FN, T_KW_VAR, T_KW_BUF, T_KW_IF, T_KW_ELSE, T_KW_WHILE, T_KW_BREAK, T_KW_CONTINUE, T_KW_RET, T_KW_TRUE, T_KW_FALSE
    LEXT "lex-intrinsics", 0, "$sys_open $sys_read $sys_write $sys_close $sys_mmap $sys_exit", T_KW_SYS_OPEN, T_KW_SYS_READ, T_KW_SYS_WRITE, T_KW_SYS_CLOSE, T_KW_SYS_MMAP, T_KW_SYS_EXIT
    LEXT "lex-operators-longest-match", 0, "<&s >&s <= >= == != && || <- -> // + - * % & | ^ ~ < > ! ( ) { } [ ] , ; : .", T_OP_SHL, T_OP_SHR, T_OP_LE, T_OP_GE, T_OP_EQ, T_OP_NE, T_OP_ANDAND, T_OP_OROR, T_OP_ASSIGN, T_OP_ARROW, T_OP_FLOORDIV, T_OP_PLUS, T_OP_MINUS, T_OP_STAR, T_OP_PERCENT, T_OP_AMP, T_OP_PIPE, T_OP_CARET, T_OP_TILDE, T_OP_LT, T_OP_GT, T_OP_BANG, T_OP_LPAREN, T_OP_RPAREN, T_OP_LBRACE, T_OP_RBRACE, T_OP_LBRACK, T_OP_RBRACK, T_OP_COMMA, T_OP_SEMI, T_OP_COLON, T_OP_DOT
    LEXT "lex-shifts-are-two-compares", 0, "a << b >> c", T_IDENT, T_OP_LT, T_OP_LT, T_IDENT, T_OP_GT, T_OP_GT, T_IDENT
    LEXT "lex-unspaced-ops", 0, "a<-b->c<=d>=e<&sf>&sg//h", T_IDENT, T_OP_ASSIGN, T_IDENT, T_OP_ARROW, T_IDENT, T_OP_LE, T_IDENT, T_OP_GE, T_IDENT, T_OP_SHL, T_IDENT, T_OP_SHR, T_IDENT, T_OP_FLOORDIV, T_IDENT
    LEXT "lex-comments-only", 0, "# one\n/? two\nthree ?/ # four\n"
    LEXT "lex-hash-comment-at-eof", 0, "a # no newline", T_IDENT
    LEXT "lex-block-comment-no-nest", 0, "/? /? ?/ x", T_IDENT
    LEXT "lex-empty", 0, ""

    # IDENT value == FNV-1a64 of the name; known answer FNV("a") = 0xAF63DC4C8601EC8C
    SETUP .Lstx_a, 0
    call  prim_lex_next
    cmp   eax, T_IDENT
    jne   .Lstx_h_bad
    LDS   rax, ST_tok_value
    mov   rcx, 0xAF63DC4C8601EC8C
    cmp   rax, rcx
    jne   .Lstx_h_bad
    LDS   rax, ST_tok_len
    cmp   rax, 1
    jne   .Lstx_h_bad
    mov   eax, 1
    jmp   .Lstx_h_rec
.Lstx_h_bad:
    xor   eax, eax
.Lstx_h_rec:
    NM "lex-ident-hash-known-answer", .Lstn_h
    call  .Lst_rec

    # integer values: 0xFFFF_FFFF_FFFF_FFFF, 0b1010_1010, 2^63, 2^64-1, 007, 0
    SETUP .Lstx_i, 0
    call  prim_lex_next
    LDS   rax, ST_tok_value
    cmp   rax, -1
    jne   .Lstx_i_bad
    call  prim_lex_next
    LDS   rax, ST_tok_value
    cmp   rax, 170
    jne   .Lstx_i_bad
    call  prim_lex_next
    LDS   rax, ST_tok_value
    mov   rcx, 0x8000000000000000
    cmp   rax, rcx
    jne   .Lstx_i_bad
    call  prim_lex_next
    LDS   rax, ST_tok_value
    cmp   rax, -1
    jne   .Lstx_i_bad
    call  prim_lex_next
    LDS   rax, ST_tok_value
    cmp   rax, 7
    jne   .Lstx_i_bad
    call  prim_lex_next
    LDS   rax, ST_tok_value
    test  rax, rax
    jnz   .Lstx_i_bad
    call  prim_lex_next
    test  eax, eax
    jnz   .Lstx_i_bad
    mov   eax, 1
    jmp   .Lstx_i_rec
.Lstx_i_bad:
    xor   eax, eax
.Lstx_i_rec:
    NM "lex-int-values-wrap", .Lstn_i
    call  .Lst_rec

    # string decoding, NUL termination, pool offsets
    SETUP .Lstx_s, 0
    call  prim_lex_next
    cmp   eax, T_STR
    jne   .Lstx_s_bad
    LDS   rax, ST_tok_len
    cmp   rax, 9
    jne   .Lstx_s_bad
    LDS   rsi, ST_tok_ptr
    LDS   rax, ST_tok_value
    LDS   rdx, ST_data_base
    add   rdx, rax
    cmp   rsi, rdx
    jne   .Lstx_s_bad
    lea   rdi, [rip + .Lstx_s_exp]
    xor   ecx, ecx
.Lstx_s_cmp:
    mov   al, [rsi + rcx]
    cmp   al, [rdi + rcx]
    jne   .Lstx_s_bad
    inc   rcx
    cmp   rcx, 10                        # 9 bytes + NUL
    jb    .Lstx_s_cmp
    call  prim_lex_next                    # ""
    cmp   eax, T_STR
    jne   .Lstx_s_bad
    LDS   rax, ST_tok_len
    test  rax, rax
    jnz   .Lstx_s_bad
    LDS   rax, ST_tok_value
    cmp   rax, 10                        # right after the first string + its NUL
    jne   .Lstx_s_bad
    call  prim_lex_next                    # "z"
    LDS   rax, ST_tok_value
    cmp   rax, 11
    jne   .Lstx_s_bad
    mov   eax, 1
    jmp   .Lstx_s_rec
.Lstx_s_bad:
    xor   eax, eax
.Lstx_s_rec:
    NM "lex-string-escapes-and-pool", .Lstn_s
    call  .Lst_rec

    # CRLF and LF give identical (kind, line, value) streams
    SETUP .Lstx_lf, 0
    call  .Lst_sig
    mov   r13, rax
    SETUP .Lstx_crlf, 0
    call  .Lst_sig
    xor   ecx, ecx
    cmp   rax, r13
    sete  cl
    mov   eax, ecx
    NM "lex-crlf-equals-lf", .Lstn_c
    call  .Lst_rec

    # line numbers across comments: ident on line 5, EOF on line 6
    SETUP .Lstx_ln, 0
    call  prim_lex_next
    LDS   rax, ST_tok_line
    cmp   rax, 5
    jne   .Lstx_ln_bad
    call  prim_lex_next
    LDS   rax, ST_tok_line
    cmp   rax, 6
    jne   .Lstx_ln_bad
    mov   eax, 1
    jmp   .Lstx_ln_rec
.Lstx_ln_bad:
    xor   eax, eax
.Lstx_ln_rec:
    NM "lex-line-numbers-across-comments", .Lstn_ln
    call  .Lst_rec

    # peek / next / save / restore consistency on "a <- b\n;"
    SETUP .Lstx_p, 0
    call  prim_lex_peek
    cmp   eax, T_IDENT
    jne   .Lstx_p_bad
    call  prim_lex_peek                    # idempotent
    cmp   eax, T_IDENT
    jne   .Lstx_p_bad
    call  prim_lex_next                    # consumes the peeked IDENT
    cmp   eax, T_IDENT
    jne   .Lstx_p_bad
    LDS   rax, ST_peek_valid
    test  rax, rax
    jnz   .Lstx_p_bad
    lea   rdi, [rip + .Lstlx_save]
    call  prim_lex_save                    # state: current = a, nothing peeked
    call  prim_lex_peek                    # peek "<-"
    cmp   eax, T_OP_ASSIGN
    jne   .Lstx_p_bad
    lea   rdi, [rip + .Lstlx_save2]
    call  prim_lex_save                    # state: current = a, peek = <-
    call  prim_lex_next                    # <-
    call  prim_lex_next                    # b
    LDS   rax, ST_tok_len
    cmp   rax, 1
    jne   .Lstx_p_bad
    lea   rdi, [rip + .Lstlx_save2]
    call  prim_lex_restore
    call  prim_lex_next
    cmp   eax, T_OP_ASSIGN
    jne   .Lstx_p_bad
    call  prim_lex_next
    cmp   eax, T_IDENT
    jne   .Lstx_p_bad
    lea   rdi, [rip + .Lstlx_save]
    call  prim_lex_restore                 # back to "current = a, no peek"
    LDS   rax, ST_tok_kind
    cmp   rax, T_IDENT
    jne   .Lstx_p_bad
    call  prim_lex_next
    cmp   eax, T_OP_ASSIGN
    jne   .Lstx_p_bad
    call  prim_lex_next
    cmp   eax, T_IDENT
    jne   .Lstx_p_bad
    call  prim_lex_next
    cmp   eax, T_OP_SEMI
    jne   .Lstx_p_bad
    LDS   rax, ST_tok_line
    cmp   rax, 2
    jne   .Lstx_p_bad
    call  prim_lex_next
    test  eax, eax
    jnz   .Lstx_p_bad
    call  prim_lex_next                    # EOF repeats
    test  eax, eax
    jnz   .Lstx_p_bad
    mov   eax, 1
    jmp   .Lstx_p_rec
.Lstx_p_bad:
    xor   eax, eax
.Lstx_p_rec:
    NM "lex-peek-next-save-restore", .Lstn_p
    call  .Lst_rec

    # EOL rule
    LEXT "lex-eol-basic", FLAG_EOL_SEMI, "a <- 1\nb <- 2 +\n3\nc\n", T_IDENT, T_OP_ASSIGN, T_INT, T_OP_SEMI, T_IDENT, T_OP_ASSIGN, T_INT, T_OP_PLUS, T_INT, T_OP_SEMI, T_IDENT, T_OP_SEMI
    LEXT "lex-eol-parens-and-eof", FLAG_EOL_SEMI, "f(a,\nb)\ng", T_IDENT, T_OP_LPAREN, T_IDENT, T_OP_COMMA, T_IDENT, T_OP_RPAREN, T_OP_SEMI, T_IDENT, T_OP_SEMI
    LEXT "lex-eol-braces-semi-suppressed", FLAG_EOL_SEMI, "$fn f() {\n  x <- 1;\n  y\n}\n", T_KW_FN, T_IDENT, T_OP_LPAREN, T_OP_RPAREN, T_OP_LBRACE, T_IDENT, T_OP_ASSIGN, T_INT, T_OP_SEMI, T_IDENT, T_OP_SEMI, T_OP_RBRACE
    LEXT "lex-eol-comment-and-blank-lines", FLAG_EOL_SEMI, "a # c\n\n/? x ?/\nb /? p\nq ?/\nc", T_IDENT, T_OP_SEMI, T_IDENT, T_OP_SEMI, T_IDENT, T_OP_SEMI
    LEXT "lex-eol-off-by-default", 0, "a\nb\n", T_IDENT, T_IDENT

    # token names
    mov   edi, T_KW_FN
    call  prim_tok_name
    lea   rdi, [rip + .Lstx_nm_fn]
    mov   rsi, rax
    xor   ecx, ecx
.Lstx_nm_l:
    mov   al, [rsi + rcx]
    cmp   al, [rdi + rcx]
    jne   .Lstx_nm_bad
    inc   rcx
    test  al, al
    jnz   .Lstx_nm_l
    mov   eax, 1
    jmp   .Lstx_nm_rec
.Lstx_nm_bad:
    xor   eax, eax
.Lstx_nm_rec:
    NM "lex-tok-name", .Lstn_nm
    call  .Lst_rec

    LEXT "lex-ident-60-ok", 0, "abcdefghij0123456789abcdefghij0123456789abcdefghij012345678z", T_IDENT
    LEXT "lex-ident-underscores", 0, "_ __ ___x__ _x_ x__ __x_", T_IDENT, T_IDENT, T_IDENT, T_IDENT, T_IDENT, T_IDENT
    LEXT "lex-ident-keyword-like", 0, "fn struct truex true1 False", T_IDENT, T_IDENT, T_IDENT, T_IDENT, T_IDENT
    LEXT "lex-bytes-above-7f-in-comments-and-strings", 0, "# \xC3\xA9\n/? \xFF ?/ \"\xE2\x82\xAC\" x", T_STR, T_IDENT

    mov   eax, r12d
    pop   r13
    pop   r12
    pop   rbx
    ret
.endif
