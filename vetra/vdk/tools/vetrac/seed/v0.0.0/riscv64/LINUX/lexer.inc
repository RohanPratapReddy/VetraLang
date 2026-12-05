# ============================================================================
# LEXER (part of seed.s)
# ============================================================================
# tok_is(a0 = text) -> a0 = 1 when the current token is that identifier; changes a0, a1, t0, t1
tok_is:
    LDG t0, cur_tok
    li t1, TOK_IDENT
    bne t0, t1, .Ltis_no
    LA a1, tok_str
    j str_eq
.Ltis_no:
    li a0, 0
    ret

# expect_char(a0 = token): the current token must be it, and is consumed
expect_char:
    LDG t0, cur_tok
    JNE t0, a0, fail_syntax
    j next_tok

# t0 = source position, t1 = current byte, t2 and t3 temporaries, a4 = the token, a5 = value or length, a6 = tok_str
next_tok:
    LDG t0, src_ptr
.Lskip_ws:
    lbu t1, 0(t0)
    beqz t1, .Ltok_eof
    BEQI t1, 32, .Lws_inc
    BEQI t1, 9, .Lws_inc
    BEQI t1, 10, .Lws_inc
    BEQI t1, 13, .Lws_inc
    BEQI t1, 35, .Lskip_comment     # the comment sign
    j .Lgot_char
.Lws_inc:
    addi t0, t0, 1
    j .Lskip_ws
.Lskip_comment:
    addi t0, t0, 1
    lbu t1, 0(t0)
    beqz t1, .Ltok_eof
    BNEI t1, 10, .Lskip_comment
    addi t0, t0, 1
    j .Lskip_ws
.Ltok_eof:
    li a4, TOK_EOF
# t0 = position after the token, a4 = token
.Ltok_done:
    STG t0, src_ptr
    STG a4, cur_tok
    ret

.Lgot_char:
    BNEI t1, 34, .Lchk_num          # the double quote
    # string literal: at most 120 bytes are kept
    addi t0, t0, 1
    li a5, 0
    LA a6, tok_str
.Lstr_lp:
    lbu t1, 0(t0)
    JEQ t1, zero, fail_syntax
    BEQI t1, 34, .Lstr_end
    BNEI t1, 92, .Lstr_store
    addi t0, t0, 1
    lbu t1, 0(t0)
    JEQ t1, zero, fail_syntax
    BNEI t1, 'n', .Lse_r
    li t1, 10
    j .Lstr_store
.Lse_r:
    BNEI t1, 'r', .Lse_t
    li t1, 13
    j .Lstr_store
.Lse_t:
    BNEI t1, 't', .Lse_zero
    li t1, 9
    j .Lstr_store
.Lse_zero:
    BNEI t1, '0', .Lstr_store
    li t1, 0
.Lstr_store:
    li t2, 120
    bge a5, t2, .Lstr_skip
    add t2, a6, a5
    sb t1, 0(t2)
    addi a5, a5, 1
.Lstr_skip:
    addi t0, t0, 1
    j .Lstr_lp
.Lstr_end:
    addi t0, t0, 1
    add t2, a6, a5
    sb zero, 0(t2)
    STG a5, tok_len
    li a4, TOK_STR
    j .Ltok_done

.Lchk_num:
    addi t2, t1, -'0'
    li t3, 9
    bgtu t2, t3, .Lchk_ident
    li a5, 0                    # value
    BNEI t1, '0', .Ldec_lp
    lbu t2, 1(t0)
    ori t2, t2, 32
    BNEI t2, 'x', .Ldec_lp
    addi t0, t0, 2
.Lhex_lp:
    lbu t1, 0(t0)
    BEQI t1, '_', .Lhex_skip
    addi t2, t1, -'0'
    li t3, 9
    bleu t2, t3, .Lhex_acc
    addi t2, t1, -'a'
    li t3, 5
    bgtu t2, t3, .Lhex_upper
    addi t2, t2, 10
    j .Lhex_acc
.Lhex_upper:
    addi t2, t1, -'A'
    li t3, 5
    bgtu t2, t3, .Lnum_done
    addi t2, t2, 10
.Lhex_acc:
    slli a5, a5, 4
    add a5, a5, t2
.Lhex_skip:
    addi t0, t0, 1
    j .Lhex_lp
.Ldec_lp:
    lbu t1, 0(t0)
    BEQI t1, '_', .Ldec_skip
    addi t2, t1, -'0'
    li t3, 9
    bgtu t2, t3, .Lnum_done
    li t3, 10
    mul a5, a5, t3
    add a5, a5, t2
.Ldec_skip:
    addi t0, t0, 1
    j .Ldec_lp
.Lnum_done:
    STG a5, tok_val
    li a4, TOK_NUM
    j .Ltok_done

.Lchk_ident:
    BEQI t1, '$', .Lid_start
    BEQI t1, '_', .Lid_start
    ori t2, t1, 32
    addi t2, t2, -'a'
    li t3, 25
    bgtu t2, t3, .Lchk_ops
.Lid_start:
    LA a6, tok_str
    sb t1, 0(a6)
    li a5, 1
    addi t0, t0, 1
.Lid_lp:
    lbu t1, 0(t0)
    BEQI t1, '_', .Lid_add
    addi t2, t1, -'0'
    li t3, 9
    bleu t2, t3, .Lid_add
    ori t2, t1, 32
    addi t2, t2, -'a'
    li t3, 25
    bgtu t2, t3, .Lid_end
.Lid_add:
    li t2, 62
    bge a5, t2, .Lid_skip
    add t2, a6, a5
    sb t1, 0(t2)
    addi a5, a5, 1
.Lid_skip:
    addi t0, t0, 1
    j .Lid_lp
.Lid_end:
    add t2, a6, a5
    sb zero, 0(t2)
    STG a5, tok_len
    li a4, TOK_IDENT
    STG t0, src_ptr
    STG a4, cur_tok
    # names of the form __x__ and the forbidden Language-1 words
    li t2, 5
    blt a5, t2, .Lchk_forbidden
    lbu t1, 0(a6)
    BNEI t1, '_', .Lchk_forbidden
    lbu t1, 1(a6)
    BNEI t1, '_', .Lchk_forbidden
    add t2, a6, a5
    lbu t1, -1(t2)
    BNEI t1, '_', .Lchk_forbidden
    lbu t1, -2(t2)
    li t3, '_'
    JEQ t1, t3, fail_boot_001
.Lchk_forbidden:
    ENTER
    ISKW kw_vmem, fail_boot_001
    ISKW kw_async, fail_boot_001
    ISKW kw_routine, fail_boot_001
    ISKW kw_stmac, fail_boot_001
    ISKW kw_gc, fail_boot_001
    LEAVE

# operators: t1 = first byte, t2 = second, t3 = third (read only while the bytes before are not zero)
.Lchk_ops:
    lbu t2, 1(t0)
    li t3, 0
    beqz t2, .Lops_table
    lbu t3, 2(t0)
.Lops_table:
    BNEI t1, '<', .Lchk_gt
    li a4, TOK_ASSIGN
    BEQI t2, '-', .Ltake_two
    BNEI t2, '&', .Lchk_le
    li a4, TOK_SHL
    BEQI t3, 's', .Ltake_three
    li a4, TOK_ROL
    BEQI t3, 'r', .Ltake_three
.Lchk_le:
    li a4, TOK_LE
    BEQI t2, '=', .Ltake_two
    j .Lsingle
.Lchk_gt:
    BNEI t1, '>', .Lchk_minus
    BNEI t2, '&', .Lchk_ge
    li a4, TOK_SHR
    BEQI t3, 's', .Ltake_three
    li a4, TOK_ROR
    BEQI t3, 'r', .Ltake_three
.Lchk_ge:
    li a4, TOK_GE
    BEQI t2, '=', .Ltake_two
    j .Lsingle
.Lchk_minus:
    BNEI t1, '-', .Lchk_eq
    li a4, TOK_ARROW
    BEQI t2, '>', .Ltake_two
    j .Lsingle
.Lchk_eq:
    BNEI t1, '=', .Lchk_ne
    li a4, TOK_EQ
    BEQI t2, '=', .Ltake_two
    j .Lsingle
.Lchk_ne:
    BNEI t1, '!', .Lchk_amp
    li a4, TOK_NE
    BEQI t2, '=', .Ltake_two
    j .Lsingle
.Lchk_amp:
    BNEI t1, '&', .Lchk_bar
    li a4, TOK_AND
    BEQI t2, '&', .Ltake_two
    j .Lsingle
.Lchk_bar:
    BNEI t1, '|', .Lchk_slash
    li a4, TOK_OR
    BEQI t2, '|', .Ltake_two
    j .Lsingle
.Lchk_slash:
    BNEI t1, '/', .Lchk_dot
    li a4, TOK_FDIV
    BEQI t2, '/', .Ltake_two
    j .Lsingle
.Lchk_dot:
    BNEI t1, '.', .Lsingle
    li a4, TOK_RANGE
    BEQI t2, '.', .Ltake_two
.Lsingle:
    mv a4, t1
    addi t0, t0, 1
    j .Ltok_done
.Ltake_two:
    addi t0, t0, 2
    j .Ltok_done
.Ltake_three:
    addi t0, t0, 3
    j .Ltok_done
