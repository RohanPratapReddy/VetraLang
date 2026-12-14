// ============================================================================
// STATEMENTS (part of seed.s)
// ============================================================================
parse_block:
    ENTER
    EXPECT '{'
.Lpb_lp:
    LDG x10, cur_tok
    cmp x10, #'}'
    b.eq .Lpb_done
    bl parse_stmt
    b .Lpb_lp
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
    // a label, an assignment, a field assignment, a method call or a call
    LDG x10, cur_tok
    cmp x10, #TOK_IDENT
    b.ne fail_syntax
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
.ltorg

// assign(x0 = name): "<- expression" has been read up to the expression; stores into the local of that name
st_assign:
    ENTER
    sub sp, sp, #64
    mov x1, x0
    mov x0, sp
    bl str_copy
    bl parse_expr
    mov x0, sp
    bl local_named
    ldr x0, [x0, #64]
    bl emit_store_local
    add sp, sp, #64
    LEAVE

st_name:
    ENTER
    LA x0, tmp_name
    LA x1, tok_str
    bl str_copy
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lsn_not_label
    bl next_tok
    LA x0, tmp_name
    bl get_or_add_label
    LDG x10, code_pos
    str x10, [x0, #64]
    LEAVE
.Lsn_not_label:
    cmp x10, #'.'
    b.eq .Lsn_dot
    cmp x10, #TOK_ASSIGN
    b.eq .Lsn_assign
    cmp x10, #'('
    b.ne fail_syntax
    bl emit_fn_call
    EXPECT ';'
    LEAVE
.Lsn_assign:
    bl next_tok
    LA x0, tmp_name
    bl st_assign
    EXPECT ';'
    LEAVE
.Lsn_dot:
    bl next_tok
    LA x0, tmp_cls_name         // the member
    LA x1, tok_str
    bl str_copy
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #'('
    b.ne .Lsn_field
    bl emit_method_call
    EXPECT ';'
    LEAVE
.Lsn_field:
    EXPECT TOK_ASSIGN
    sub sp, sp, #128
    mov x0, sp
    LA x1, tmp_name
    bl str_copy
    add x0, sp, #64
    LA x1, tmp_cls_name
    bl str_copy
    bl parse_expr
    OUT 0xF81F0FE0              // push the value
    mov x0, sp
    bl local_named
    ldr x19, [x0, #64]          // frame offset
    ldr x20, [x0, #88]          // struct
    mov x0, sp
    LA x1, kw_cslf
    bl str_eq
    cbz x0, .Lsn_local
    mov x0, x19
    bl emit_load_local          // x0 = the object $cslf points to
    b .Lsn_offset
.Lsn_local:
    mov x0, x19
    bl emit_addr_local
.Lsn_offset:
    mov x0, x20
    add x1, sp, #64
    bl find_field
    tbnz x0, #63, fail_boot_004
    mov x21, x0
    add sp, sp, #128
    OUT 0xF84107E1              // pop x1
    lsr x0, x21, #3
    lsl x0, x0, #10
    ldr x10, =0xF9000001        // str x1, [x0, #offset]
    orr x0, x0, x10
    bl emit_u32
    EXPECT ';'
    LEAVE

st_var:
    ENTER
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lsv_type
    bl next_tok
.Lsv_type:
    bl parse_type
    LA x0, tmp_name
    LA x1, tok_str
    bl str_copy
    bl next_tok
    mov x20, #1                 // slots
    LDG x21, tmp_type_st
    tbnz x21, #63, .Lsv_add
    mov x0, x21
    bl struct_rec
    ldr x10, [x0, #64]
    cmp x10, #0
    b.le .Lsv_add
    mov x20, x10
.Lsv_add:
    LA x0, tmp_name
    mov x1, x20
    LDG x2, tmp_type_w
    LDG x3, tmp_type_s
    mov x4, x21
    bl add_local
    mov x19, x0                 // frame offset
    LDG x10, cur_tok
    cmp x10, #TOK_ASSIGN
    b.ne .Lsv_end
    bl next_tok
    bl parse_expr
    mov x0, x19
    bl emit_store_local
.Lsv_end:
    EXPECT ';'
    LEAVE

st_ret:
    ENTER
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #';'
    b.eq .Lsr_emit
    bl parse_expr
.Lsr_emit:
    bl emit_epilogue
    EXPECT ';'
    LEAVE

// "( expression )" and a branch taken when it is zero; the answer is the position of that branch
parse_condition:
    ENTER
    EXPECT '('
    bl parse_expr
    EXPECT ')'
    LDG x19, code_pos
    OUT 0xB4000000              // cbz x0
    mov x0, x19
    LEAVE

st_if:
    ENTER
    bl next_tok
    bl parse_condition
    mov x19, x0
    bl parse_block
    LA x0, kw_else
    bl tok_is
    cbnz x0, .Lsi_else
    mov x0, x19
    bl branch_here
    LEAVE
.Lsi_else:
    LDG x20, code_pos
    OUT 0x14000000
    mov x0, x19
    bl branch_here
    bl next_tok
    LA x0, kw_if
    bl tok_is
    cbz x0, .Lsi_block
    bl st_if
    b .Lsi_end
.Lsi_block:
    bl parse_block
.Lsi_end:
    mov x0, x20
    bl branch_here
    LEAVE

// ---- loops -----------------------------------------------------------------
// push_loop; leaf
push_loop:
    LDG x10, loop_depth
    cmp x10, #MAX_LOOPS
    b.ge fail_arena
    LA x11, loop_brk_cnt
    str xzr, [x11, x10, lsl #3]
    LA x11, loop_cont_cnt
    str xzr, [x11, x10, lsl #3]
    add x10, x10, #1
    STG x10, loop_depth
    ret

// add_exit(x0 = count table, x1 = offset table): a branch of the innermost loop, patched when the loop ends
add_exit:
    ENTER
    mov x19, x0
    mov x20, x1
    LDG x21, loop_depth
    subs x21, x21, #1
    b.mi fail_syntax
    ldr x22, [x19, x21, lsl #3]
    cmp x22, #MAX_EXITS
    b.ge fail_arena
    add x10, x22, #1
    str x10, [x19, x21, lsl #3]
    add x22, x22, x21, lsl #5   // MAX_EXITS entries per level
    LDG x10, code_pos
    str x10, [x20, x22, lsl #3]
    OUT 0x14000000
    LEAVE

// patch_exits(x0 = count table, x1 = offset table, x2 = level, x3 = target)
patch_exits:
    ENTER
    ldr x19, [x0, x2, lsl #3]   // count
    lsl x10, x2, #8             // MAX_EXITS * 8 bytes per level
    add x20, x1, x10
    mov x21, x3
    mov x22, #0
.Lpe_lp:
    cmp x22, x19
    b.ge .Lpe_done
    ldr x0, [x20, x22, lsl #3]
    mov x1, x21
    bl patch_branch
    add x22, x22, #1
    b .Lpe_lp
.Lpe_done:
    LEAVE

// pop_loop(x0 = target of $break, x1 = target of $continue)
pop_loop:
    ENTER
    mov x19, x0
    mov x20, x1
    LDG x21, loop_depth
    sub x21, x21, #1
    STG x21, loop_depth
    LA x0, loop_brk_cnt
    LA x1, loop_brk_offs
    mov x2, x21
    mov x3, x19
    bl patch_exits
    LA x0, loop_cont_cnt
    LA x1, loop_cont_offs
    mov x2, x21
    mov x3, x20
    bl patch_exits
    LEAVE

st_while:
    ENTER
    bl next_tok
    LDG x19, code_pos           // condition
    bl parse_condition
    mov x20, x0                 // exit
    bl push_loop
    bl parse_block
    mov x0, x19
    bl emit_branch_to
    mov x0, x20
    bl branch_here
    LDG x0, code_pos
    mov x1, x19
    bl pop_loop
    LEAVE

// $for (<init>; <condition>; <step>) { body }
st_for:
    ENTER
    bl next_tok
    EXPECT '('
    LDG x10, cur_tok
    cmp x10, #';'
    b.eq .Lsf_no_init
    bl parse_stmt
    b .Lsf_condition
.Lsf_no_init:
    bl next_tok
.Lsf_condition:
    LDG x19, code_pos           // condition
    LDG x10, cur_tok
    cmp x10, #';'
    b.eq .Lsf_always
    bl parse_expr
    b .Lsf_check
.Lsf_always:
    OUT 0xD2800020              // mov x0, #1
.Lsf_check:
    EXPECT ';'
    LDG x20, code_pos           // exit
    OUT 0xB4000000
    LDG x21, code_pos           // over the step to the body
    OUT 0x14000000
    LDG x22, code_pos           // step
    LDG x10, cur_tok
    cmp x10, #')'
    b.eq .Lsf_step_done
    sub sp, sp, #64
    mov x0, sp
    LA x1, tok_str
    bl str_copy
    bl next_tok
    EXPECT TOK_ASSIGN
    mov x0, sp
    bl st_assign
    add sp, sp, #64
.Lsf_step_done:
    EXPECT ')'
    mov x0, x19
    bl emit_branch_to
    mov x0, x21
    bl branch_here
    bl push_loop
    bl parse_block
    mov x0, x22
    bl emit_branch_to
    mov x0, x20
    bl branch_here
    LDG x0, code_pos
    mov x1, x22
    bl pop_loop
    LEAVE

st_loop:
    ENTER
    bl next_tok
    LDG x19, code_pos
    bl push_loop
    bl parse_block
    mov x0, x19
    bl emit_branch_to
    LDG x0, code_pos
    mov x1, x19
    bl pop_loop
    LEAVE

st_break:
    ENTER
    bl next_tok
    EXPECT ';'
    LA x0, loop_brk_cnt
    LA x1, loop_brk_offs
    bl add_exit
    LEAVE

st_continue:
    ENTER
    bl next_tok
    EXPECT ';'
    LA x0, loop_cont_cnt
    LA x1, loop_cont_offs
    bl add_exit
    LEAVE

st_label:
    ENTER
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lsl_name
    bl next_tok
.Lsl_name:
    LA x0, tok_str
    bl get_or_add_label
    LDG x10, code_pos
    str x10, [x0, #64]
    bl next_tok
    EXPECT ';'
    LEAVE

st_jmp:
    ENTER
    bl next_tok
    LA x0, tok_str
    bl get_or_add_label
    mov x19, x0
    LDG x20, code_pos
    OUT 0x14000000
    mov x0, x20
    mov x1, x19
    bl add_lbl_patch
    bl next_tok
    EXPECT ';'
    LEAVE

// store(x0 = the store instruction "x0 to the address in x1")
st_store:
    ENTER
    mov x19, x0
    bl next_tok
    EXPECT '('
    bl parse_expr
    OUT 0xF81F0FE0              // push the address
    EXPECT ','
    bl parse_expr
    OUT 0xF84107E1              // pop x1
    mov x0, x19
    bl emit_u32
    EXPECT ')'
    EXPECT ';'
    LEAVE

st_store_u8:
    ldr x0, =0x39000020         // strb w0, [x1]
    b st_store

st_store_i64:
    ldr x0, =0xF9000020         // str x0, [x1]
    b st_store

st_sys_exit:
    ENTER
    bl next_tok
    EXPECT '('
    bl parse_expr
    OUT 0xD2800BC8              // mov x8, #94
    OUT 0xD4000001              // svc #0
    EXPECT ')'
    EXPECT ';'
    LEAVE

st_sys_expr:
    ENTER
    bl parse_primary
    EXPECT ';'
    LEAVE
.ltorg
