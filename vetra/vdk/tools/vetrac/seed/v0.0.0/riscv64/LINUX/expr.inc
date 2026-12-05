# ============================================================================
# EXPRESSIONS (part of seed.s): precedence by descent, the result in a0 of the emitted code,
# width and signedness of the last operand tracked in expr_width and expr_signed
# ============================================================================
# set_type(a0 = width, a1 = signed); leaf
set_type:
    STG a0, expr_width
    STG a1, expr_signed
    ret

# pop_then(a0 = instruction): the left operand into a1, then the instruction
pop_then:
    ENTER
    mv s1, a0
    li a0, 11
    call emit_pop
    mv a0, s1
    call emit_u32
    LEAVE

# swap_pop: the right operand into a1, the left one into a0
swap_pop:
    ENTER
    OUT 0x00050593              # mv a1, a0
    li a0, 10
    call emit_pop
    LEAVE

# next_and_push: consumes the operator and pushes the left operand
next_and_push:
    ENTER
    call next_tok
    call emit_push
    LEAVE

parse_expr:
    j parse_or

parse_or:
    ENTER
    call parse_and
.Lpo_lp:
    LDG t0, cur_tok
    BNEI t0, TOK_OR, .Lpo_done
    call next_and_push
    call parse_and
    li a0, 0x00B56533           # or a0, a0, a1
    call pop_then
    OUT 0x00A03533              # snez a0, a0
    j .Lpo_lp
.Lpo_done:
    LEAVE

parse_and:
    ENTER
    call parse_bitor
.Lpa_lp:
    LDG t0, cur_tok
    BNEI t0, TOK_AND, .Lpa_done
    call next_and_push
    call parse_bitor
    li a0, 0x00B035B3           # snez a1, a1
    call pop_then
    OUT 0x00A03533              # snez a0, a0
    OUT 0x00B57533              # and a0, a0, a1
    j .Lpa_lp
.Lpa_done:
    LEAVE

parse_bitor:
    ENTER
    call parse_bitxor
.Lpbo_lp:
    LDG t0, cur_tok
    BNEI t0, 124, .Lpbo_done    # '|'
    call next_and_push
    call parse_bitxor
    li a0, 0x00B56533
    call pop_then
    j .Lpbo_lp
.Lpbo_done:
    LEAVE

parse_bitxor:
    ENTER
    call parse_bitand
.Lpbx_lp:
    LDG t0, cur_tok
    BNEI t0, 94, .Lpbx_done     # '^'
    call next_and_push
    call parse_bitand
    li a0, 0x00B54533           # xor
    call pop_then
    j .Lpbx_lp
.Lpbx_done:
    LEAVE

parse_bitand:
    ENTER
    call parse_cmp
.Lpba_lp:
    LDG t0, cur_tok
    BNEI t0, 38, .Lpba_done     # '&'
    call next_and_push
    call parse_cmp
    li a0, 0x00B57533           # and
    call pop_then
    j .Lpba_lp
.Lpba_done:
    LEAVE

parse_cmp:
    ENTER
    call parse_shift_rot
.Lpc_lp:
    LDG s1, cur_tok
    BEQI s1, TOK_EQ, .Lpc_op
    BEQI s1, TOK_NE, .Lpc_op
    BEQI s1, 60, .Lpc_op        # '<'
    BEQI s1, TOK_LE, .Lpc_op
    BEQI s1, 62, .Lpc_op        # '>'
    BEQI s1, TOK_GE, .Lpc_op
    LEAVE
.Lpc_op:
    call next_and_push
    call parse_shift_rot
    call swap_pop
    BEQI s1, TOK_EQ, .Lpc_eq
    BEQI s1, TOK_NE, .Lpc_ne
    LDG s2, expr_signed
    BEQI s1, 62, .Lpc_greater
    BEQI s1, TOK_LE, .Lpc_greater
    # less, and its opposite greater or equal
    li a0, 0x00B52533           # slt a0, a0, a1
    bnez s2, .Lpc_less_out
    li a0, 0x00B53533           # sltu
.Lpc_less_out:
    call emit_u32
    BEQI s1, TOK_GE, .Lpc_invert
    j .Lpc_typed
.Lpc_greater:
    li a0, 0x00A5A533           # slt a0, a1, a0
    bnez s2, .Lpc_greater_out
    li a0, 0x00A5B533           # sltu
.Lpc_greater_out:
    call emit_u32
    BEQI s1, TOK_LE, .Lpc_invert
    j .Lpc_typed
.Lpc_invert:
    OUT 0x00154513              # xori a0, a0, 1
    j .Lpc_typed
.Lpc_eq:
    OUT 0x00B54533              # xor a0, a0, a1
    OUT 0x00153513              # seqz a0, a0
    j .Lpc_typed
.Lpc_ne:
    OUT 0x00B54533
    OUT 0x00A03533              # snez a0, a0
.Lpc_typed:
    li a0, 8
    li a1, 0
    call set_type
    j .Lpc_lp

parse_shift_rot:
    ENTER
    call parse_add
.Lpsr_lp:
    LDG s1, cur_tok
    BEQI s1, TOK_SHL, .Lpsr_do
    BEQI s1, TOK_SHR, .Lpsr_do
    BEQI s1, TOK_ROL, .Lpsr_do
    BEQI s1, TOK_ROR, .Lpsr_do
    LEAVE
.Lpsr_do:
    LDG s2, expr_width          # of the left operand
    LDG s3, expr_signed
    call next_and_push
    call parse_add
    call swap_pop
    mv a0, s2
    mv a1, s3
    call set_type
    BEQI s1, TOK_SHL, .Lpsr_shl
    BEQI s1, TOK_SHR, .Lpsr_shr
    mv a0, s2
    mv a1, s1
    call emit_rotate
    j .Lpsr_lp
.Lpsr_shl:
    OUT 0x00B51533              # sll a0, a0, a1
    j .Lpsr_lp
.Lpsr_shr:
    beqz s3, .Lpsr_logical
    OUT 0x40B55533              # sra a0, a0, a1
    j .Lpsr_lp
.Lpsr_logical:
    OUT 0x00B55533              # srl a0, a0, a1
    j .Lpsr_lp

# emit_rotate(a0 = width of the left operand 8, 16, 32 or 64, a1 = operator): a0 rotated by a1 inside that width, from
# the base shifts (the bit manipulation extension is not assumed). Narrow results are zero extended.
emit_rotate:
    ENTER
    mv s1, a0                   # width
    mv s2, a1                   # operator
    addi s3, s1, -1
    slli s3, s3, 20             # the count mask as an immediate
    li a0, 0x0005F593           # andi a1, a1, mask
    or a0, a0, s3
    call emit_u32
    BNEI s2, TOK_ROR, .Ler_value
    OUT 0x40B005B3              # neg a1, a1
    li a0, 0x0005F593
    or a0, a0, s3
    call emit_u32
.Ler_value:
    mv a0, s1
    call emit_zero_extend
    OUT 0x00B512B3              # sll t0, a0, a1
    OUT 0x40B00333              # neg t1, a1
    li a0, 0x00037313           # andi t1, t1, mask
    or a0, a0, s3
    call emit_u32
    OUT 0x00655533              # srl a0, a0, t1
    OUT 0x00556533              # or a0, a0, t0
    mv a0, s1
    call emit_zero_extend
    LEAVE

# emit_zero_extend(a0 = width): keeps the low bits of a0, nothing for 64
emit_zero_extend:
    ENTER
    li t0, 64
    sub s1, t0, a0
    beqz s1, .Leze_done
    slli s1, s1, 20
    li a0, 0x00051513           # slli a0, a0, 64 - width
    or a0, a0, s1
    call emit_u32
    li a0, 0x00055513           # srli a0, a0, 64 - width
    or a0, a0, s1
    call emit_u32
.Leze_done:
    LEAVE

parse_add:
    ENTER
    call parse_mul
.Lpadd_lp:
    LDG s1, cur_tok
    BEQI s1, 43, .Lpadd_plus    # '+'
    BEQI s1, 45, .Lpadd_minus   # '-'
    LEAVE
.Lpadd_plus:
    call next_and_push
    call parse_mul
    li a0, 0x00B50533           # add a0, a0, a1
    call pop_then
    j .Lpadd_lp
.Lpadd_minus:
    call next_and_push
    call parse_mul
    call swap_pop
    OUT 0x40B50533              # sub a0, a0, a1
    j .Lpadd_lp

parse_mul:
    ENTER
    call parse_unary
.Lpm_lp:
    LDG s1, cur_tok
    BEQI s1, 42, .Lpm_mul       # '*'
    BEQI s1, TOK_FDIV, .Lpm_divide
    BEQI s1, 37, .Lpm_divide    # '%'
    LEAVE
.Lpm_mul:
    call next_and_push
    call parse_unary
    li a0, 0x02B50533           # mul a0, a0, a1
    call pop_then
    j .Lpm_lp
.Lpm_divide:
    call next_and_push
    call parse_unary
    call swap_pop
    OUT 0x00059463              # bnez a1, over the trap: a division by zero stops the program
    OUT 0x00100073              # ebreak
    BEQI s1, 37, .Lpm_mod
    OUT 0x02B54533              # div a0, a0, a1
    j .Lpm_lp
.Lpm_mod:
    OUT 0x02B56533              # rem a0, a0, a1
    j .Lpm_lp

parse_unary:
    ENTER
    LDG s1, cur_tok
    BEQI s1, 45, .Lpu_operator  # '-'
    BEQI s1, 126, .Lpu_operator # '~'
    BEQI s1, 33, .Lpu_operator  # '!'
    TAIL parse_primary
.Lpu_operator:
    call next_tok
    call parse_unary
    BNEI s1, 45, .Lpu_not
    OUT 0x40A00533              # neg a0, a0
    LEAVE
.Lpu_not:
    BNEI s1, 126, .Lpu_logical
    OUT 0xFFF54513              # not a0, a0
    LEAVE
.Lpu_logical:
    OUT 0x00153513              # seqz a0, a0
    LEAVE

parse_primary:
    ENTER
    LDG t0, cur_tok
    BEQI t0, TOK_NUM, .Lpp_num
    li t5, TOK_STR
    JEQ t0, t5, .Lpp_str
    BEQI t0, 40, .Lpp_paren     # '('
    li t1, TOK_IDENT
    JNE t0, t1, fail_syntax
    ISKW kw_true, .Lpp_true
    ISKW kw_false, .Lpp_false
    ISKW kw_addr_of, .Lpp_addr_of
    ISKW kw_load_u8, .Lpp_load_u8
    ISKW kw_load_i64, .Lpp_load_i64
    ISKW kw_sys_open, .Lpp_open
    ISKW kw_sys_read, .Lpp_read
    ISKW kw_sys_write, .Lpp_write
    ISKW kw_sys_close, .Lpp_close
    ISKW kw_sys_mmap, .Lpp_mmap
    ISKW kw_sys_fchmod, .Lpp_fchmod
    LA a0, tmp_name
    LA a1, tok_str
    call str_copy
    call next_tok
    LDG t0, cur_tok
    BEQI t0, 40, .Lpp_call      # '('
    BEQI t0, 46, .Lpp_dot       # '.'
    # a local variable
    LA a0, tmp_name
    call local_named
    mv s1, a0
    ld a0, 72(s1)
    ld a1, 80(s1)
    call set_type
    ld a0, 64(s1)
    call emit_load_local
    LEAVE
.Lpp_call:
    TAIL emit_fn_call
.Lpp_dot:
    call next_tok
    LA a0, tmp_cls_name
    LA a1, tok_str
    call str_copy
    call next_tok
    LDG t0, cur_tok
    BNEI t0, 40, .Lpp_field     # '('
    TAIL emit_method_call
.Lpp_field:
    LA a0, tmp_name
    call local_named
    ld s1, 64(a0)
    ld s2, 88(a0)
    LA a0, tmp_name
    LA a1, kw_cslf
    call str_eq
    beqz a0, .Lpp_field_local
    mv a0, s1
    call emit_load_local
    j .Lpp_field_offset
.Lpp_field_local:
    mv a0, s1
    call emit_addr_local
.Lpp_field_offset:
    mv a0, s2
    LA a1, tmp_cls_name
    call find_field
    JLT a0, zero, fail_boot_004
    li t0, MAX_FIELD_OFF
    JLT t0, a0, fail_arena
    slli a0, a0, 20
    li t0, 0x00053503           # ld a0, offset(a0)
    or a0, a0, t0
    call emit_u32
    li a0, 64
    li a1, 1
    call set_type
    LEAVE

.Lpp_num:
    li a0, 10
    LDG a1, tok_val
    call emit_imm
    li a0, 64
    li a1, 1
    call set_type
    TAIL next_tok
.Lpp_true:
    OUT 0x00100513              # li a0, 1
    j .Lpp_boolean
.Lpp_false:
    OUT 0x00000513              # li a0, 0
.Lpp_boolean:
    li a0, 8
    li a1, 0
    call set_type
    TAIL next_tok
.Lpp_paren:
    call next_tok
    call parse_expr
    EXPECT 41
    LEAVE
.Lpp_addr_of:
    call next_tok
    EXPECT 40
    LA a0, tok_str
    call local_named
    ld a0, 64(a0)
    call emit_addr_local
    call next_tok
    EXPECT 41
    LEAVE
.Lpp_load_u8:
    li s1, 0x00054503           # lbu a0, 0(a0)
    j .Lpp_load
.Lpp_load_i64:
    li s1, 0x00053503           # ld a0, 0(a0)
.Lpp_load:
    call next_tok
    EXPECT 40
    call parse_expr
    mv a0, s1
    call emit_u32
    EXPECT 41
    LEAVE

.Lpp_str:
    LDG s1, tok_len
    LDG s2, rodata_pos
    add s3, s2, s1
    addi s3, s3, 1              # position behind the terminating zero
    li t0, RODATA_LIMIT
    JGE s3, t0, fail_arena
    LDG t0, rodata_buf
    add t0, t0, s2
    LA t1, tok_str
    li t2, 0
.Lpps_copy:
    bge t2, s1, .Lpps_end
    add t3, t1, t2
    lbu t4, 0(t3)
    add t3, t0, t2
    sb t4, 0(t3)
    addi t2, t2, 1
    j .Lpps_copy
.Lpps_end:
    add t3, t0, s1
    sb zero, 0(t3)
    STG s3, rodata_pos
    LDG a0, code_pos
    mv a1, s2
    call add_str_patch
    OUT 0x00000537              # lui a0
    OUT 0x0005051B              # addiw a0, a0
    li a0, 64
    li a1, 0
    call set_type
    TAIL next_tok

# ---- system calls ----------------------------------------------------------
.Lpp_open:
    li a0, 3
    call sys_arguments
    OUT 0x00050693              # mv a3, a0 (mode)
    li a0, 12
    call emit_pop               # a2 (flags)
    li a0, 11
    call emit_pop               # a1 (path)
    OUT 0xF9C00513              # li a0, -100
    OUT 0x03800893              # li a7, 56
    li s1, 1
    j .Lpp_syscall
.Lpp_read:
    li a0, 3
    call sys_arguments
    OUT 0x00050613              # mv a2, a0
    li a0, 11
    call emit_pop
    li a0, 10
    call emit_pop
    OUT 0x03F00893              # li a7, 63
    li s1, 1
    j .Lpp_syscall
.Lpp_write:
    li a0, 3
    call sys_arguments
    OUT 0x00050613
    li a0, 11
    call emit_pop
    li a0, 10
    call emit_pop
    OUT 0x04000893              # li a7, 64
    li s1, 1
    j .Lpp_syscall
.Lpp_close:
    li a0, 1
    call sys_arguments
    OUT 0x03900893              # li a7, 57
    li s1, 1
    j .Lpp_syscall
.Lpp_mmap:
    li a0, 1
    call sys_arguments
    OUT 0x00050593              # mv a1, a0 (length)
    OUT 0x00000513              # li a0, 0
    OUT 0x00300613              # li a2, 3
    OUT 0x02200693              # li a3, 0x22
    OUT 0xFFF00713              # li a4, -1
    OUT 0x00000793              # li a5, 0
    OUT 0x0DE00893              # li a7, 222
    li s1, 0                    # an address: unsigned
    j .Lpp_syscall
.Lpp_fchmod:
    li a0, 2
    call sys_arguments
    OUT 0x00050593              # mv a1, a0
    li a0, 10
    call emit_pop
    OUT 0x03400893              # li a7, 52
    li s1, 1
.Lpp_syscall:
    OUT 0x00000073              # ecall
    li a0, 64
    mv a1, s1
    call set_type
    EXPECT 41
    LEAVE

# sys_arguments(a0 = number): "$sys_x(" and the expressions; all but the last are pushed, the closing parenthesis stays
sys_arguments:
    ENTER
    mv s1, a0
    call next_tok
    EXPECT 40
.Lsa_lp:
    call parse_expr
    addi s1, s1, -1
    beqz s1, .Lsa_done
    call emit_push
    EXPECT 44
    j .Lsa_lp
.Lsa_done:
    LEAVE

# ---- calls -----------------------------------------------------------------
# call_rest(a0 = arguments already pushed, a1 = name, kept in memory of the caller):
# the "(" has been consumed; reads the other arguments, pops them into a0..a5 and calls
call_rest:
    ENTER
    mv s1, a0
    mv s2, a1
.Lcr_arguments:
    LDG t0, cur_tok
    BEQI t0, 41, .Lcr_pop       # ')'
    call parse_expr
    call emit_push
    addi s1, s1, 1
    LDG t0, cur_tok
    BNEI t0, 44, .Lcr_arguments # ','
    call next_tok
    j .Lcr_arguments
.Lcr_pop:
    call next_tok
    li t0, 6
    JLT t0, s1, fail_boot_001
.Lcr_pop_lp:
    addi s1, s1, -1
    bltz s1, .Lcr_call
    addi a0, s1, 10
    call emit_pop
    j .Lcr_pop_lp
.Lcr_call:
    LDG s3, code_pos
    call emit_call_words
    mv a0, s3
    mv a1, s2
    call add_call_patch
    li a0, 64
    li a1, 1
    call set_type
    LEAVE

# emit_fn_call: the name is in tmp_name, the current token is "("
emit_fn_call:
    ENTER
    addi sp, sp, -64
    mv a0, sp
    LA a1, tmp_name
    call str_copy
    EXPECT 40
    li a0, 0
    mv a1, sp
    call call_rest
    addi sp, sp, 64
    LEAVE

# emit_method_call: object in tmp_name, method in tmp_cls_name, the current token is "("
emit_method_call:
    ENTER
    LA a0, tmp_name
    call local_named
    ld s2, 64(a0)               # the object's frame offset
    ld s3, 88(a0)               # its class
    JLT s3, zero, fail_boot_004
    mv a0, s3
    call struct_rec
    LA a1, tmp_cls_name
    call mangle_method          # into tmp_name
    addi sp, sp, -64
    mv a0, sp
    LA a1, tmp_name
    call str_copy
    mv a0, s2
    call emit_addr_local        # $cslf
    call emit_push
    EXPECT 40
    li a0, 1
    mv a1, sp
    call call_rest
    addi sp, sp, 64
    LEAVE
