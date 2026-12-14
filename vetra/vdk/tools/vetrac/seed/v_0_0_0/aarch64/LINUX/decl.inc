// ============================================================================
// TYPES AND TOP-LEVEL DECLARATIONS (part of seed.s)
// ============================================================================
// parse_type: sets tmp_type_w, tmp_type_s, tmp_type_st and consumes the type name
parse_type:
    ENTER
    mov x10, #64
    STG x10, tmp_type_w
    mov x10, #1
    STG x10, tmp_type_s
    mov x10, #-1
    STG x10, tmp_type_st
    LDG x10, cur_tok
    cmp x10, #TOK_IDENT
    b.ne fail_syntax
    LA x19, type_table
.Lpt_lp:
    ldr x0, [x19]
    cbz x0, .Lpt_struct
    bl tok_is
    cbnz x0, .Lpt_known
    add x19, x19, #24
    b .Lpt_lp
.Lpt_known:
    ldr x10, [x19, #8]
    STG x10, tmp_type_w
    ldr x10, [x19, #16]
    STG x10, tmp_type_s
    TAIL next_tok
.Lpt_struct:
    LA x0, tok_str
    bl find_struct
    STG x0, tmp_type_st
    TAIL next_tok

// parse_top_decl: $lang, $const, $struct, $cls, $fn
parse_top_decl:
    ENTER
    ISKW kw_lang, .Ltd_skip
    ISKW kw_const, .Ltd_skip
    ISKW kw_struct, .Ltd_struct
    ISKW kw_cls, .Ltd_cls
    ISKW kw_fn, .Ltd_fn
    b fail_syntax
.Ltd_struct:
    TAIL parse_struct_decl
.Ltd_cls:
    TAIL parse_cls_decl
.Ltd_fn:
    TAIL parse_fn_decl
.Ltd_skip:
    bl next_tok
    LDG x10, cur_tok
    cbz x10, fail_syntax
    cmp x10, #';'
    b.ne .Ltd_skip
    TAIL next_tok

// an optional ':', then either $name <- "x" or a bare name or string: into tmp_name
parse_decl_name:
    ENTER
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lpdn_check
    bl next_tok
.Lpdn_check:
    LA x0, kw_name
    bl tok_is
    cbz x0, .Lpdn_direct
    bl next_tok
    EXPECT TOK_ASSIGN
.Lpdn_direct:
    LA x0, tmp_name
    LA x1, tok_str
    bl str_copy
    TAIL next_tok

// parse_member(x0 = struct index, x1 = member number): "type name;" and adds the field
parse_member:
    ENTER
    mov x19, x0
    mov x20, x1
    bl parse_type
    LA x0, tmp_name
    LA x1, tok_str
    bl str_copy
    bl next_tok
    EXPECT ';'
    mov x0, x19
    LA x1, tmp_name
    lsl x2, x20, #3
    bl add_field
    LEAVE

parse_struct_decl:
    ENTER
    bl next_tok
    bl parse_decl_name
    LA x0, tmp_name
    bl add_struct
    mov x19, x0                 // struct index
    EXPECT '{'
    mov x20, #0                 // members
.Lps_lp:
    LDG x10, cur_tok
    cmp x10, #'}'
    b.eq .Lps_done
    mov x0, x19
    mov x1, x20
    bl parse_member
    add x20, x20, #1
    b .Lps_lp
.Lps_done:
    mov x0, x19
    bl struct_rec
    str x20, [x0, #64]
    TAIL next_tok

parse_cls_decl:
    ENTER
    bl next_tok
    bl parse_decl_name
    LA x0, tmp_cls_name
    LA x1, tmp_name
    bl str_copy
    LA x0, tmp_cls_name
    bl add_struct
    mov x19, x0                 // class index
    bl struct_rec
    mov x10, #1
    str x10, [x0, #72]
    STG x19, cur_cls_idx
    EXPECT '{'
    mov x20, #0
.Lclass_lp:
    LDG x10, cur_tok
    cmp x10, #'}'
    b.eq .Lclass_done
    LA x0, kw_var
    bl tok_is
    cbz x0, .Lclass_method
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lclass_member
    bl next_tok
.Lclass_member:
    mov x0, x19
    mov x1, x20
    bl parse_member
    add x20, x20, #1
    mov x0, x19
    bl struct_rec
    str x20, [x0, #64]
    b .Lclass_lp
.Lclass_method:
    LA x0, kw_mtd
    bl tok_is
    cbz x0, fail_syntax
    bl parse_mtd_decl
    b .Lclass_lp
.Lclass_done:
    mov x10, #-1
    STG x10, cur_cls_idx
    TAIL next_tok

// mangle_method(x0 = class name, x1 = method name): "Class__method" into tmp_name; x1 may be tmp_name
mangle_method:
    ENTER
    sub sp, sp, #64
    mov x19, x0
    mov x0, sp
    bl str_copy
    LA x10, tmp_name
    mov x11, #0
.Lmm_class:
    ldrb w12, [x19, x11]
    cbz w12, .Lmm_sep
    strb w12, [x10, x11]
    add x11, x11, #1
    b .Lmm_class
.Lmm_sep:
    mov w12, #'_'
    strb w12, [x10, x11]
    add x11, x11, #1
    strb w12, [x10, x11]
    add x11, x11, #1
    mov x13, #0
.Lmm_method:
    ldrb w12, [sp, x13]
    strb w12, [x10, x11]
    cbz w12, .Lmm_done
    add x11, x11, #1
    add x13, x13, #1
    b .Lmm_method
.Lmm_done:
    add sp, sp, #64
    LEAVE

parse_mtd_decl:
    ENTER
    bl next_tok
    bl parse_decl_name
    LDG x0, cur_cls_idx
    bl struct_rec
    LA x1, tmp_name
    bl mangle_method
    mov x0, #1                  // a method: $cslf is the first argument
    bl parse_fn_body
    LEAVE

parse_fn_decl:
    ENTER
    bl next_tok
    bl parse_decl_name
    mov x0, #0
    bl parse_fn_body
    LEAVE

// emit_spill(x0 = frame offset, x1 = argument number 0..5): str x_n, [x16]
emit_spill:
    ENTER
    mov x19, x1
    cmp x19, #5
    b.hi fail_boot_001
    bl emit_ea
    ldr w0, =0xF9000200
    orr w0, w0, w19
    bl emit_u32
    LEAVE

// parse_fn_body(x0 = 1 for a method); the name is in tmp_name
parse_fn_body:
    ENTER
    mov x21, x0
    LA x0, tmp_name
    bl add_fn
    STG xzr, local_count
    STG xzr, stack_slots
    STG xzr, label_count
    STG xzr, lbl_patch_cnt
    STG xzr, loop_depth
    OUT 0xA9BF7BFD              // stp x29, x30, [sp, #-16]!
    OUT 0x910003FD              // mov x29, sp
    LDG x19, code_pos           // the two words of the frame size
    OUT 0xD2800010              // movz x16
    OUT 0xF2A00010              // movk x16, lsl 16
    OUT 0xCB3063FF              // sub sp, sp, x16
    mov x20, #0                 // argument number
    cbz x21, .Lpfb_params
    LA x0, kw_cslf
    mov x1, #1
    mov x2, #64
    mov x3, #0
    LDG x4, cur_cls_idx
    bl add_local
    mov x1, #0
    bl emit_spill
    mov x20, #1
.Lpfb_params:
    EXPECT '('
.Lpp_lp:
    LDG x10, cur_tok
    cmp x10, #')'
    b.eq .Lpp_done
    bl parse_type
    LA x0, tok_str
    mov x1, #1
    LDG x2, tmp_type_w
    LDG x3, tmp_type_s
    LDG x4, tmp_type_st
    bl add_local
    mov x1, x20
    bl emit_spill
    add x20, x20, #1
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #','
    b.ne .Lpp_lp
    bl next_tok
    b .Lpp_lp
.Lpp_done:
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #TOK_ARROW
    b.ne .Lpfb_body
    bl next_tok
    bl parse_type
.Lpfb_body:
    EXPECT '{'
.Lpfb_stmts:
    LDG x10, cur_tok
    cmp x10, #'}'
    b.eq .Lpfb_end
    bl parse_stmt
    b .Lpfb_stmts
.Lpfb_end:
    bl next_tok
    // the frame size, rounded to sixteen bytes
    LDG x20, stack_slots
    lsl x20, x20, #3
    add x20, x20, #15
    and x20, x20, #-16
    mov x0, x19
    mov x1, x20
    bl patch_imm16
    add x0, x19, #4
    lsr x1, x20, #16
    bl patch_imm16
    bl emit_epilogue
    bl resolve_fn_labels
    LEAVE
.ltorg
