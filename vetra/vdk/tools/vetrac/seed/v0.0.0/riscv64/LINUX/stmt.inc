# ============================================================================
# STATEMENTS (part of seed.s)
# ============================================================================
parse_block:
    ENTER
    EXPECT 123                  # '{'
.Lpb_lp:
    LDG t0, cur_tok
    BEQI t0, 125, .Lpb_done     # '}'
    call parse_stmt
    j .Lpb_lp
.Lpb_done:
    TAIL next_tok

parse_stmt:
    ENTER
    ISKW kw_var, .Lgo_var
    ISKW kw_const, .Lgo_var
    ISKW kw_ret, .Lgo_ret
    ISKW kw_if, .Lgo_if
    ISKW kw_while, .Lgo_while
    ISKW kw_for, .Lgo_for
    ISKW kw_loop, .Lgo_loop
    ISKW kw_break, .Lgo_break
    ISKW kw_continue, .Lgo_continue
    ISKW kw_label, .Lgo_label
    ISKW kw_jmp, .Lgo_jmp
    ISKW kw_goto, .Lgo_jmp
    ISKW kw_store_u8, .Lgo_store_u8
    ISKW kw_store_i64, .Lgo_store_i64
    ISKW kw_sys_exit, .Lgo_sys_exit
    ISKW kw_sys_open, .Lgo_sys_expr
    ISKW kw_sys_read, .Lgo_sys_expr
    ISKW kw_sys_write, .Lgo_sys_expr
    ISKW kw_sys_close, .Lgo_sys_expr
    ISKW kw_sys_mmap, .Lgo_sys_expr
    ISKW kw_sys_fchmod, .Lgo_sys_expr
    # a label, an assignment, a field assignment, a method call or a call
    LDG t0, cur_tok
    li t1, TOK_IDENT
    JNE t0, t1, fail_syntax
    TAIL st_name
.Lgo_var:
    TAIL st_var
.Lgo_ret:
    TAIL st_ret
.Lgo_if:
    TAIL st_if
.Lgo_while:
    TAIL st_while
.Lgo_for:
    TAIL st_for
.Lgo_loop:
    TAIL st_loop
.Lgo_break:
    TAIL st_break
.Lgo_continue:
    TAIL st_continue
.Lgo_label:
    TAIL st_label
.Lgo_jmp:
    TAIL st_jmp
.Lgo_store_u8:
    TAIL st_store_u8
.Lgo_store_i64:
    TAIL st_store_i64
.Lgo_sys_exit:
    TAIL st_sys_exit
.Lgo_sys_expr:
    TAIL st_sys_expr

# assign(a0 = name): "<- expression" has been read up to the expression; stores into the local of that name
st_assign:
    ENTER
    addi sp, sp, -64
    mv a1, a0
    mv a0, sp
    call str_copy
    call parse_expr
    mv a0, sp
    call local_named
    ld a0, 64(a0)
    call emit_store_local
    addi sp, sp, 64
    LEAVE

st_name:
    ENTER
    LA a0, tmp_name
    LA a1, tok_str
    call str_copy
    call next_tok
    LDG t0, cur_tok
    BNEI t0, 58, .Lsn_not_label # ':'
    call next_tok
    LA a0, tmp_name
    call get_or_add_label
    LDG t0, code_pos
    sd t0, 64(a0)
    LEAVE
.Lsn_not_label:
    BEQI t0, 46, .Lsn_dot       # '.'
    BEQI t0, TOK_ASSIGN, .Lsn_assign
    li t1, 40                   # '('
    JNE t0, t1, fail_syntax
    call emit_fn_call
    EXPECT 59                   # ';'
    LEAVE
.Lsn_assign:
    call next_tok
    LA a0, tmp_name
    call st_assign
    EXPECT 59
    LEAVE
.Lsn_dot:
    call next_tok
    LA a0, tmp_cls_name         # the member
    LA a1, tok_str
    call str_copy
    call next_tok
    LDG t0, cur_tok
    BNEI t0, 40, .Lsn_field     # '('
    call emit_method_call
    EXPECT 59
    LEAVE
.Lsn_field:
    EXPECT TOK_ASSIGN
    addi sp, sp, -128
    mv a0, sp
    LA a1, tmp_name
    call str_copy
    addi a0, sp, 64
    LA a1, tmp_cls_name
    call str_copy
    call parse_expr
    call emit_push              # the value
    mv a0, sp
    call local_named
    ld s1, 64(a0)               # frame offset
    ld s2, 88(a0)               # struct
    mv a0, sp
    LA a1, kw_cslf
    call str_eq
    beqz a0, .Lsn_local
    mv a0, s1
    call emit_load_local        # a0 = the object $cslf points to
    j .Lsn_offset
.Lsn_local:
    mv a0, s1
    call emit_addr_local
.Lsn_offset:
    mv a0, s2
    addi a1, sp, 64
    call find_field
    JLT a0, zero, fail_boot_004
    li t0, MAX_FIELD_OFF
    JLT t0, a0, fail_arena
    mv s3, a0
    addi sp, sp, 128
    li a0, 11
    call emit_pop               # a1 = the value
    srli a0, s3, 5
    slli a0, a0, 25
    andi t0, s3, 31
    slli t0, t0, 7
    or a0, a0, t0
    li t0, 0x00B53023           # sd a1, offset(a0)
    or a0, a0, t0
    call emit_u32
    EXPECT 59
    LEAVE

st_var:
    ENTER
    call next_tok
    LDG t0, cur_tok
    BNEI t0, 58, .Lsv_type      # ':'
    call next_tok
.Lsv_type:
    call parse_type
    LA a0, tmp_name
    LA a1, tok_str
    call str_copy
    call next_tok
    li s2, 1                    # slots
    LDG s3, tmp_type_st
    bltz s3, .Lsv_add
    mv a0, s3
    call struct_rec
    ld t0, 64(a0)
    blez t0, .Lsv_add
    mv s2, t0
.Lsv_add:
    LA a0, tmp_name
    mv a1, s2
    LDG a2, tmp_type_w
    LDG a3, tmp_type_s
    mv a4, s3
    call add_local
    mv s1, a0                   # frame offset
    LDG t0, cur_tok
    BNEI t0, TOK_ASSIGN, .Lsv_end
    call next_tok
    call parse_expr
    mv a0, s1
    call emit_store_local
.Lsv_end:
    EXPECT 59
    LEAVE

st_ret:
    ENTER
    call next_tok
    LDG t0, cur_tok
    BEQI t0, 59, .Lsr_emit
    call parse_expr
.Lsr_emit:
    call emit_epilogue
    EXPECT 59
    LEAVE

# "( expression )" and a jump taken when it is zero; the answer is the position of that jump
parse_condition:
    ENTER
    EXPECT 40
    call parse_expr
    EXPECT 41
    OUT 0x00051463              # bnez a0, over the jump
    LDG s1, code_pos
    OUT 0x0000006F
    mv a0, s1
    LEAVE

st_if:
    ENTER
    call next_tok
    call parse_condition
    mv s1, a0
    call parse_block
    LA a0, kw_else
    call tok_is
    bnez a0, .Lsi_else
    mv a0, s1
    call branch_here
    LEAVE
.Lsi_else:
    LDG s2, code_pos
    OUT 0x0000006F
    mv a0, s1
    call branch_here
    call next_tok
    LA a0, kw_if
    call tok_is
    beqz a0, .Lsi_block
    call st_if
    j .Lsi_end
.Lsi_block:
    call parse_block
.Lsi_end:
    mv a0, s2
    call branch_here
    LEAVE

# ---- loops -----------------------------------------------------------------
# push_loop; leaf
push_loop:
    LDG t0, loop_depth
    li t1, MAX_LOOPS
    JGE t0, t1, fail_arena
    slli t2, t0, 3
    LA t1, loop_brk_cnt
    add t1, t1, t2
    sd zero, 0(t1)
    LA t1, loop_cont_cnt
    add t1, t1, t2
    sd zero, 0(t1)
    addi t0, t0, 1
    STG t0, loop_depth
    ret

# add_exit(a0 = count table, a1 = offset table): a jump out of the innermost loop, patched when the loop ends
add_exit:
    ENTER
    mv s1, a0
    mv s2, a1
    LDG s3, loop_depth
    addi s3, s3, -1
    JLT s3, zero, fail_syntax
    slli t0, s3, 3
    add t0, t0, s1
    ld s4, 0(t0)
    li t1, MAX_EXITS
    JGE s4, t1, fail_arena
    addi t1, s4, 1
    sd t1, 0(t0)
    slli t0, s3, 5              # MAX_EXITS entries per level
    add s4, s4, t0
    slli s4, s4, 3
    add s4, s4, s2
    LDG t0, code_pos
    sd t0, 0(s4)
    OUT 0x0000006F
    LEAVE

# patch_exits(a0 = count table, a1 = offset table, a2 = level, a3 = target)
patch_exits:
    ENTER
    slli t0, a2, 3
    add t0, t0, a0
    ld s1, 0(t0)                # count
    slli t0, a2, 8              # MAX_EXITS * 8 bytes per level
    add s2, a1, t0
    mv s3, a3
    li s4, 0
.Lpe_lp:
    bge s4, s1, .Lpe_done
    slli t0, s4, 3
    add t0, t0, s2
    ld a0, 0(t0)
    mv a1, s3
    call patch_branch
    addi s4, s4, 1
    j .Lpe_lp
.Lpe_done:
    LEAVE

# pop_loop(a0 = target of $break, a1 = target of $continue)
pop_loop:
    ENTER
    mv s1, a0
    mv s2, a1
    LDG s3, loop_depth
    addi s3, s3, -1
    STG s3, loop_depth
    LA a0, loop_brk_cnt
    LA a1, loop_brk_offs
    mv a2, s3
    mv a3, s1
    call patch_exits
    LA a0, loop_cont_cnt
    LA a1, loop_cont_offs
    mv a2, s3
    mv a3, s2
    call patch_exits
    LEAVE

st_while:
    ENTER
    call next_tok
    LDG s1, code_pos            # condition
    call parse_condition
    mv s2, a0                   # exit
    call push_loop
    call parse_block
    mv a0, s1
    call emit_branch_to
    mv a0, s2
    call branch_here
    LDG a0, code_pos
    mv a1, s1
    call pop_loop
    LEAVE

# $for (<init>; <condition>; <step>) { body }
st_for:
    ENTER
    call next_tok
    EXPECT 40
    LDG t0, cur_tok
    BEQI t0, 59, .Lsf_no_init
    call parse_stmt
    j .Lsf_condition
.Lsf_no_init:
    call next_tok
.Lsf_condition:
    LDG s1, code_pos            # condition
    LDG t0, cur_tok
    BEQI t0, 59, .Lsf_always
    call parse_expr
    j .Lsf_check
.Lsf_always:
    OUT 0x00100513              # li a0, 1
.Lsf_check:
    EXPECT 59
    OUT 0x00051463              # bnez a0, over the exit
    LDG s2, code_pos            # exit
    OUT 0x0000006F
    LDG s3, code_pos            # over the step to the body
    OUT 0x0000006F
    LDG s4, code_pos            # step
    LDG t0, cur_tok
    BEQI t0, 41, .Lsf_step_done
    addi sp, sp, -64
    mv a0, sp
    LA a1, tok_str
    call str_copy
    call next_tok
    EXPECT TOK_ASSIGN
    mv a0, sp
    call st_assign
    addi sp, sp, 64
.Lsf_step_done:
    EXPECT 41
    mv a0, s1
    call emit_branch_to
    mv a0, s3
    call branch_here
    call push_loop
    call parse_block
    mv a0, s4
    call emit_branch_to
    mv a0, s2
    call branch_here
    LDG a0, code_pos
    mv a1, s4
    call pop_loop
    LEAVE

st_loop:
    ENTER
    call next_tok
    LDG s1, code_pos
    call push_loop
    call parse_block
    mv a0, s1
    call emit_branch_to
    LDG a0, code_pos
    mv a1, s1
    call pop_loop
    LEAVE

st_break:
    ENTER
    call next_tok
    EXPECT 59
    LA a0, loop_brk_cnt
    LA a1, loop_brk_offs
    call add_exit
    LEAVE

st_continue:
    ENTER
    call next_tok
    EXPECT 59
    LA a0, loop_cont_cnt
    LA a1, loop_cont_offs
    call add_exit
    LEAVE

st_label:
    ENTER
    call next_tok
    LDG t0, cur_tok
    BNEI t0, 58, .Lsl_name      # ':'
    call next_tok
.Lsl_name:
    LA a0, tok_str
    call get_or_add_label
    LDG t0, code_pos
    sd t0, 64(a0)
    call next_tok
    EXPECT 59
    LEAVE

st_jmp:
    ENTER
    call next_tok
    LA a0, tok_str
    call get_or_add_label
    mv s1, a0
    LDG s2, code_pos
    OUT 0x0000006F
    mv a0, s2
    mv a1, s1
    call add_lbl_patch
    call next_tok
    EXPECT 59
    LEAVE

# store(a0 = the store instruction "a0 to the address in a1")
st_store:
    ENTER
    mv s1, a0
    call next_tok
    EXPECT 40
    call parse_expr
    call emit_push              # the address
    EXPECT 44
    call parse_expr
    li a0, 11
    call emit_pop
    mv a0, s1
    call emit_u32
    EXPECT 41
    EXPECT 59
    LEAVE

st_store_u8:
    li a0, 0x00A58023           # sb a0, 0(a1)
    j st_store

st_store_i64:
    li a0, 0x00A5B023           # sd a0, 0(a1)
    j st_store

st_sys_exit:
    ENTER
    call next_tok
    EXPECT 40
    call parse_expr
    OUT 0x05E00893              # li a7, 94
    OUT 0x00000073              # ecall
    EXPECT 41
    EXPECT 59
    LEAVE

st_sys_expr:
    ENTER
    call parse_primary
    EXPECT 59
    LEAVE
