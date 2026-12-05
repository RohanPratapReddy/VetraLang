# ============================================================================
# TYPES AND TOP-LEVEL DECLARATIONS (part of seed.s)
# ============================================================================
# parse_type: sets tmp_type_w, tmp_type_s, tmp_type_st and consumes the type name
parse_type:
    ENTER
    li t0, 64
    STG t0, tmp_type_w
    li t0, 1
    STG t0, tmp_type_s
    li t0, -1
    STG t0, tmp_type_st
    LDG t0, cur_tok
    li t1, TOK_IDENT
    JNE t0, t1, fail_syntax
    LA s1, type_table
.Lpt_lp:
    ld a0, 0(s1)
    beqz a0, .Lpt_struct
    call tok_is
    bnez a0, .Lpt_known
    addi s1, s1, 24
    j .Lpt_lp
.Lpt_known:
    ld t0, 8(s1)
    STG t0, tmp_type_w
    ld t0, 16(s1)
    STG t0, tmp_type_s
    TAIL next_tok
.Lpt_struct:
    LA a0, tok_str
    call find_struct
    STG a0, tmp_type_st
    TAIL next_tok

# parse_top_decl: $lang, $const, $struct, $cls, $fn
parse_top_decl:
    ENTER
    ISKW kw_lang, .Ltd_skip
    ISKW kw_const, .Ltd_skip
    ISKW kw_struct, .Ltd_struct
    ISKW kw_cls, .Ltd_cls
    ISKW kw_fn, .Ltd_fn
    j fail_syntax
.Ltd_struct:
    TAIL parse_struct_decl
.Ltd_cls:
    TAIL parse_cls_decl
.Ltd_fn:
    TAIL parse_fn_decl
.Ltd_skip:
    call next_tok
    LDG t0, cur_tok
    JEQ t0, zero, fail_syntax
    BNEI t0, 59, .Ltd_skip      # ';'
    TAIL next_tok

# an optional ':', then either $name <- "x" or a bare name or string: into tmp_name
parse_decl_name:
    ENTER
    LDG t0, cur_tok
    BNEI t0, 58, .Lpdn_check    # ':'
    call next_tok
.Lpdn_check:
    LA a0, kw_name
    call tok_is
    beqz a0, .Lpdn_direct
    call next_tok
    EXPECT TOK_ASSIGN
.Lpdn_direct:
    LA a0, tmp_name
    LA a1, tok_str
    call str_copy
    TAIL next_tok

# parse_member(a0 = struct index, a1 = member number): "type name;" and adds the field
parse_member:
    ENTER
    mv s1, a0
    mv s2, a1
    call parse_type
    LA a0, tmp_name
    LA a1, tok_str
    call str_copy
    call next_tok
    EXPECT 59                   # ';'
    mv a0, s1
    LA a1, tmp_name
    slli a2, s2, 3
    call add_field
    LEAVE

parse_struct_decl:
    ENTER
    call next_tok
    call parse_decl_name
    LA a0, tmp_name
    call add_struct
    mv s1, a0                   # struct index
    EXPECT 123                  # '{'
    li s2, 0                    # members
.Lps_lp:
    LDG t0, cur_tok
    BEQI t0, 125, .Lps_done     # '}'
    mv a0, s1
    mv a1, s2
    call parse_member
    addi s2, s2, 1
    j .Lps_lp
.Lps_done:
    mv a0, s1
    call struct_rec
    sd s2, 64(a0)
    TAIL next_tok

parse_cls_decl:
    ENTER
    call next_tok
    call parse_decl_name
    LA a0, tmp_cls_name
    LA a1, tmp_name
    call str_copy
    LA a0, tmp_cls_name
    call add_struct
    mv s1, a0                   # class index
    call struct_rec
    li t0, 1
    sd t0, 72(a0)
    STG s1, cur_cls_idx
    EXPECT 123                  # '{'
    li s2, 0
.Lclass_lp:
    LDG t0, cur_tok
    BEQI t0, 125, .Lclass_done  # '}'
    LA a0, kw_var
    call tok_is
    beqz a0, .Lclass_method
    call next_tok
    LDG t0, cur_tok
    BNEI t0, 58, .Lclass_member # ':'
    call next_tok
.Lclass_member:
    mv a0, s1
    mv a1, s2
    call parse_member
    addi s2, s2, 1
    mv a0, s1
    call struct_rec
    sd s2, 64(a0)
    j .Lclass_lp
.Lclass_method:
    LA a0, kw_mtd
    call tok_is
    JEQ a0, zero, fail_syntax
    call parse_mtd_decl
    j .Lclass_lp
.Lclass_done:
    li t0, -1
    STG t0, cur_cls_idx
    TAIL next_tok

# mangle_method(a0 = class name, a1 = method name): "Class__method" into tmp_name; a1 may be tmp_name
mangle_method:
    ENTER
    addi sp, sp, -64
    mv s1, a0
    mv a0, sp
    call str_copy
    LA t0, tmp_name
    li t1, 0                    # length
    mv t2, s1
.Lmm_class:
    lbu t3, 0(t2)
    beqz t3, .Lmm_sep
    add t4, t0, t1
    sb t3, 0(t4)
    addi t1, t1, 1
    addi t2, t2, 1
    j .Lmm_class
.Lmm_sep:
    li t3, '_'
    add t4, t0, t1
    sb t3, 0(t4)
    sb t3, 1(t4)
    addi t1, t1, 2
    mv t2, sp
.Lmm_method:
    lbu t3, 0(t2)
    add t4, t0, t1
    sb t3, 0(t4)
    beqz t3, .Lmm_done
    addi t1, t1, 1
    addi t2, t2, 1
    j .Lmm_method
.Lmm_done:
    addi sp, sp, 64
    LEAVE

parse_mtd_decl:
    ENTER
    call next_tok
    call parse_decl_name
    LDG a0, cur_cls_idx
    call struct_rec
    LA a1, tmp_name
    call mangle_method
    li a0, 1                    # a method: $cslf is the first argument
    call parse_fn_body
    LEAVE

parse_fn_decl:
    ENTER
    call next_tok
    call parse_decl_name
    li a0, 0
    call parse_fn_body
    LEAVE

# emit_spill(a0 = frame offset, a1 = argument number 0..5): sd a_n, 0(t6)
emit_spill:
    ENTER
    mv s1, a1
    li t0, 5
    JGTU s1, t0, fail_boot_001
    call emit_ea
    addi t0, s1, 10
    slli t0, t0, 20
    li a0, 0x000FB023
    or a0, a0, t0
    call emit_u32
    LEAVE

# parse_fn_body(a0 = 1 for a method); the name is in tmp_name
parse_fn_body:
    ENTER
    mv s3, a0
    LA a0, tmp_name
    call add_fn
    STG zero, local_count
    STG zero, stack_slots
    STG zero, label_count
    STG zero, lbl_patch_cnt
    STG zero, loop_depth
    OUT 0xFF010113              # addi sp, sp, -16
    OUT 0x00113423              # sd ra, 8(sp)
    OUT 0x00813023              # sd s0, 0(sp)
    OUT 0x00010413              # mv s0, sp
    LDG s1, code_pos            # the two words of the frame size
    OUT 0x00000FB7              # lui t6
    OUT 0x000F8F9B              # addiw t6, t6
    OUT 0x41F10133              # sub sp, sp, t6
    li s2, 0                    # argument number
    beqz s3, .Lpfb_params
    LA a0, kw_cslf
    li a1, 1
    li a2, 64
    li a3, 0
    LDG a4, cur_cls_idx
    call add_local
    li a1, 0
    call emit_spill
    li s2, 1
.Lpfb_params:
    EXPECT 40                   # '('
.Lpp_lp:
    LDG t0, cur_tok
    BEQI t0, 41, .Lpp_done      # ')'
    call parse_type
    LA a0, tok_str
    li a1, 1
    LDG a2, tmp_type_w
    LDG a3, tmp_type_s
    LDG a4, tmp_type_st
    call add_local
    mv a1, s2
    call emit_spill
    addi s2, s2, 1
    call next_tok
    LDG t0, cur_tok
    BNEI t0, 44, .Lpp_lp        # ','
    call next_tok
    j .Lpp_lp
.Lpp_done:
    call next_tok
    LDG t0, cur_tok
    BNEI t0, TOK_ARROW, .Lpfb_body
    call next_tok
    call parse_type
.Lpfb_body:
    EXPECT 123                  # '{'
.Lpfb_stmts:
    LDG t0, cur_tok
    BEQI t0, 125, .Lpfb_end     # '}'
    call parse_stmt
    j .Lpfb_stmts
.Lpfb_end:
    call next_tok
    # the frame size, rounded to sixteen bytes
    LDG s2, stack_slots
    slli s2, s2, 3
    addi s2, s2, 15
    andi s2, s2, -16
    mv a0, s1
    mv a1, s2
    call patch_li32
    call emit_epilogue
    call resolve_fn_labels
    LEAVE
