// ============================================================================
// LEXER (part of seed.s)
// ============================================================================
// tok_is(x0 = text) -> x0 = 1 when the current token is that identifier
tok_is:
    LDG x10, cur_tok
    cmp x10, #TOK_IDENT
    b.ne .Ltis_no
    LA x1, tok_str
    b str_eq
.Ltis_no:
    mov x0, #0
    ret

// expect_char(x0 = token): the current token must be it, and is consumed
expect_char:
    LDG x10, cur_tok
    cmp x10, x0
    b.ne fail_syntax
    b next_tok

// x10 = source position, w11 = current byte
next_tok:
    LDG x10, src_ptr
.Lskip_ws:
    ldrb w11, [x10]
    cbz w11, .Ltok_eof
    cmp w11, #' '
    b.eq .Lws_inc
    cmp w11, #9
    b.eq .Lws_inc
    cmp w11, #10
    b.eq .Lws_inc
    cmp w11, #13
    b.eq .Lws_inc
    cmp w11, #'#'
    b.eq .Lskip_comment
    b .Lgot_char
.Lws_inc:
    add x10, x10, #1
    b .Lskip_ws
.Lskip_comment:
    add x10, x10, #1
    ldrb w11, [x10]
    cbz w11, .Ltok_eof
    cmp w11, #10
    b.ne .Lskip_comment
    add x10, x10, #1
    b .Lskip_ws
.Ltok_eof:
    mov x12, #TOK_EOF
    b .Ltok_done
// x10 = position after the token, x12 = token
.Ltok_done:
    STG x10, src_ptr
    STG x12, cur_tok
    ret

.Lgot_char:
    cmp w11, #'"'
    b.ne .Lchk_num
    // string literal: at most 120 bytes are kept
    add x10, x10, #1
    mov x13, #0
    LA x14, tok_str
.Lstr_lp:
    ldrb w11, [x10]
    cbz w11, fail_syntax
    cmp w11, #'"'
    b.eq .Lstr_end
    cmp w11, #92
    b.ne .Lstr_store
    add x10, x10, #1
    ldrb w11, [x10]
    cbz w11, fail_syntax
    cmp w11, #'n'
    b.ne .Lse_r
    mov w11, #10
    b .Lstr_store
.Lse_r:
    cmp w11, #'r'
    b.ne .Lse_t
    mov w11, #13
    b .Lstr_store
.Lse_t:
    cmp w11, #'t'
    b.ne .Lse_zero
    mov w11, #9
    b .Lstr_store
.Lse_zero:
    cmp w11, #'0'
    b.ne .Lstr_store
    mov w11, #0
.Lstr_store:
    cmp x13, #120
    b.ge .Lstr_skip
    strb w11, [x14, x13]
    add x13, x13, #1
.Lstr_skip:
    add x10, x10, #1
    b .Lstr_lp
.Lstr_end:
    add x10, x10, #1
    strb wzr, [x14, x13]
    STG x13, tok_len
    mov x12, #TOK_STR
    b .Ltok_done

.Lchk_num:
    sub w12, w11, #'0'
    cmp w12, #9
    b.hi .Lchk_ident
    mov x13, #0                 // value
    cmp w11, #'0'
    b.ne .Ldec_lp
    ldrb w12, [x10, #1]
    orr w12, w12, #32
    cmp w12, #'x'
    b.ne .Ldec_lp
    add x10, x10, #2
.Lhex_lp:
    ldrb w11, [x10]
    cmp w11, #'_'
    b.eq .Lhex_skip
    sub w12, w11, #'0'
    cmp w12, #9
    b.ls .Lhex_acc
    sub w12, w11, #'a'
    cmp w12, #5
    b.hi .Lhex_upper
    add w12, w12, #10
    b .Lhex_acc
.Lhex_upper:
    sub w12, w11, #'A'
    cmp w12, #5
    b.hi .Lnum_done
    add w12, w12, #10
.Lhex_acc:
    lsl x13, x13, #4
    add x13, x13, x12
.Lhex_skip:
    add x10, x10, #1
    b .Lhex_lp
.Ldec_lp:
    ldrb w11, [x10]
    cmp w11, #'_'
    b.eq .Ldec_skip
    sub w12, w11, #'0'
    cmp w12, #9
    b.hi .Lnum_done
    mov x14, #10
    mul x13, x13, x14
    add x13, x13, x12
.Ldec_skip:
    add x10, x10, #1
    b .Ldec_lp
.Lnum_done:
    STG x13, tok_val
    mov x12, #TOK_NUM
    b .Ltok_done

.Lchk_ident:
    cmp w11, #'$'
    b.eq .Lid_start
    cmp w11, #'_'
    b.eq .Lid_start
    orr w12, w11, #32
    sub w12, w12, #'a'
    cmp w12, #25
    b.hi .Lchk_ops
.Lid_start:
    LA x14, tok_str
    strb w11, [x14]
    mov x13, #1
    add x10, x10, #1
.Lid_lp:
    ldrb w11, [x10]
    cmp w11, #'_'
    b.eq .Lid_add
    sub w12, w11, #'0'
    cmp w12, #9
    b.ls .Lid_add
    orr w12, w11, #32
    sub w12, w12, #'a'
    cmp w12, #25
    b.hi .Lid_end
.Lid_add:
    cmp x13, #62
    b.ge .Lid_skip
    strb w11, [x14, x13]
    add x13, x13, #1
.Lid_skip:
    add x10, x10, #1
    b .Lid_lp
.Lid_end:
    strb wzr, [x14, x13]
    STG x13, tok_len
    mov x12, #TOK_IDENT
    STG x10, src_ptr
    STG x12, cur_tok
    // names of the form __x__ and the forbidden Language-1 words
    cmp x13, #5
    b.lt .Lchk_forbidden
    ldrb w11, [x14]
    cmp w11, #'_'
    b.ne .Lchk_forbidden
    ldrb w11, [x14, #1]
    cmp w11, #'_'
    b.ne .Lchk_forbidden
    sub x15, x13, #1
    ldrb w11, [x14, x15]
    cmp w11, #'_'
    b.ne .Lchk_forbidden
    sub x15, x13, #2
    ldrb w11, [x14, x15]
    cmp w11, #'_'
    b.eq fail_boot_001
.Lchk_forbidden:
    ENTER
    LA x0, kw_vmem
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_async
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_routine
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_stmac
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_gc
    bl tok_is
    cbnz x0, fail_boot_001
    LEAVE

// operators: w11 = first byte, w13 = second, w14 = third (read only while the bytes before are not zero)
.Lchk_ops:
    ldrb w13, [x10, #1]
    mov w14, #0
    cbz w13, .Lops_table
    ldrb w14, [x10, #2]
.Lops_table:
    cmp w11, #'<'
    b.ne .Lchk_gt
    cmp w13, #'-'
    mov x12, #TOK_ASSIGN
    b.eq .Ltake_two
    cmp w13, #'&'
    b.ne .Lchk_le
    cmp w14, #'s'
    mov x12, #TOK_SHL
    b.eq .Ltake_three
    cmp w14, #'r'
    mov x12, #TOK_ROL
    b.eq .Ltake_three
.Lchk_le:
    cmp w13, #'='
    mov x12, #TOK_LE
    b.eq .Ltake_two
    b .Lsingle
.Lchk_gt:
    cmp w11, #'>'
    b.ne .Lchk_minus
    cmp w13, #'&'
    b.ne .Lchk_ge
    cmp w14, #'s'
    mov x12, #TOK_SHR
    b.eq .Ltake_three
    cmp w14, #'r'
    mov x12, #TOK_ROR
    b.eq .Ltake_three
.Lchk_ge:
    cmp w13, #'='
    mov x12, #TOK_GE
    b.eq .Ltake_two
    b .Lsingle
.Lchk_minus:
    cmp w11, #'-'
    b.ne .Lchk_eq
    cmp w13, #'>'
    mov x12, #TOK_ARROW
    b.eq .Ltake_two
    b .Lsingle
.Lchk_eq:
    cmp w11, #'='
    b.ne .Lchk_ne
    cmp w13, #'='
    mov x12, #TOK_EQ
    b.eq .Ltake_two
    b .Lsingle
.Lchk_ne:
    cmp w11, #'!'
    b.ne .Lchk_amp
    cmp w13, #'='
    mov x12, #TOK_NE
    b.eq .Ltake_two
    b .Lsingle
.Lchk_amp:
    cmp w11, #'&'
    b.ne .Lchk_bar
    cmp w13, #'&'
    mov x12, #TOK_AND
    b.eq .Ltake_two
    b .Lsingle
.Lchk_bar:
    cmp w11, #'|'
    b.ne .Lchk_slash
    cmp w13, #'|'
    mov x12, #TOK_OR
    b.eq .Ltake_two
    b .Lsingle
.Lchk_slash:
    cmp w11, #'/'
    b.ne .Lchk_dot
    cmp w13, #'/'
    mov x12, #TOK_FDIV
    b.eq .Ltake_two
    b .Lsingle
.Lchk_dot:
    cmp w11, #'.'
    b.ne .Lsingle
    cmp w13, #'.'
    mov x12, #TOK_RANGE
    b.eq .Ltake_two
.Lsingle:
    uxtb x12, w11
    add x10, x10, #1
    b .Ltok_done
.Ltake_two:
    add x10, x10, #2
    b .Ltok_done
.Ltake_three:
    add x10, x10, #3
    b .Ltok_done
.ltorg
