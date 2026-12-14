// ============================================================================
// EXPRESSIONS (part of seed.s): precedence by descent, the result in x0 of the emitted code,
// width and signedness of the last operand tracked in expr_width and expr_signed
// ============================================================================
// set_type(x0 = width, x1 = signed); leaf
set_type:
    STG x0, expr_width
    STG x1, expr_signed
    ret

// pop_then(x0 = instruction): the left operand into x1, then the instruction
pop_then:
    ENTER
    mov x19, x0
    OUT 0xF84107E1              // pop x1
    mov x0, x19
    bl emit_u32
    LEAVE

// swap_pop: the right operand into x1, the left one into x0
swap_pop:
    ENTER
    OUT 0xAA0003E1              // mov x1, x0
    OUT 0xF84107E0              // pop x0
    LEAVE

// next_and_push: consumes the operator and pushes the left operand
next_and_push:
    ENTER
    bl next_tok
    OUT 0xF81F0FE0
    LEAVE

parse_expr:
    b parse_or

parse_or:
    ENTER
    bl parse_and
.Lpo_lp:
    LDG x10, cur_tok
    cmp x10, #TOK_OR
    b.ne .Lpo_done
    bl next_and_push
    bl parse_and
    ldr x0, =0xAA010000         // orr x0, x0, x1
    bl pop_then
    OUT 0xF100001F              // cmp x0, #0
    OUT 0x9A9F07E0              // cset x0, ne
    b .Lpo_lp
.Lpo_done:
    LEAVE

parse_and:
    ENTER
    bl parse_bitor
.Lpa_lp:
    LDG x10, cur_tok
    cmp x10, #TOK_AND
    b.ne .Lpa_done
    bl next_and_push
    bl parse_bitor
    ldr x0, =0xF100003F         // cmp x1, #0
    bl pop_then
    OUT 0x9A9F07E1              // cset x1, ne
    OUT 0xF100001F              // cmp x0, #0
    OUT 0x9A9F07E0              // cset x0, ne
    OUT 0x8A010000              // and x0, x0, x1
    b .Lpa_lp
.Lpa_done:
    LEAVE

parse_bitor:
    ENTER
    bl parse_bitxor
.Lpbo_lp:
    LDG x10, cur_tok
    cmp x10, #'|'
    b.ne .Lpbo_done
    bl next_and_push
    bl parse_bitxor
    ldr x0, =0xAA010000
    bl pop_then
    b .Lpbo_lp
.Lpbo_done:
    LEAVE

parse_bitxor:
    ENTER
    bl parse_bitand
.Lpbx_lp:
    LDG x10, cur_tok
    cmp x10, #'^'
    b.ne .Lpbx_done
    bl next_and_push
    bl parse_bitand
    ldr x0, =0xCA010000         // eor
    bl pop_then
    b .Lpbx_lp
.Lpbx_done:
    LEAVE

parse_bitand:
    ENTER
    bl parse_cmp
.Lpba_lp:
    LDG x10, cur_tok
    cmp x10, #'&'
    b.ne .Lpba_done
    bl next_and_push
    bl parse_cmp
    ldr x0, =0x8A010000         // and
    bl pop_then
    b .Lpba_lp
.Lpba_done:
    LEAVE

parse_cmp:
    ENTER
    bl parse_shift_rot
.Lpc_lp:
    LDG x19, cur_tok
    cmp x19, #TOK_EQ
    b.eq .Lpc_op
    cmp x19, #TOK_NE
    b.eq .Lpc_op
    cmp x19, #'<'
    b.eq .Lpc_op
    cmp x19, #TOK_LE
    b.eq .Lpc_op
    cmp x19, #'>'
    b.eq .Lpc_op
    cmp x19, #TOK_GE
    b.eq .Lpc_op
    LEAVE
.Lpc_op:
    bl next_and_push
    bl parse_shift_rot
    bl swap_pop
    OUT 0xEB01001F              // cmp x0, x1
    // condition numbers: eq 0, ne 1, hs 2, lo 3, hi 8, ls 9, ge 10, lt 11, gt 12, le 13
    mov x20, #0
    cmp x19, #TOK_EQ
    b.eq .Lpc_set
    mov x20, #1
    cmp x19, #TOK_NE
    b.eq .Lpc_set
    LDG x10, expr_signed
    cbz x10, .Lpc_unsigned
    mov x20, #11
    cmp x19, #'<'
    b.eq .Lpc_set
    mov x20, #13
    cmp x19, #TOK_LE
    b.eq .Lpc_set
    mov x20, #12
    cmp x19, #'>'
    b.eq .Lpc_set
    mov x20, #10
    b .Lpc_set
.Lpc_unsigned:
    mov x20, #3
    cmp x19, #'<'
    b.eq .Lpc_set
    mov x20, #9
    cmp x19, #TOK_LE
    b.eq .Lpc_set
    mov x20, #8
    cmp x19, #'>'
    b.eq .Lpc_set
    mov x20, #2
.Lpc_set:
    eor x20, x20, #1
    ldr x0, =0x9A9F07E0         // cset x0
    orr x0, x0, x20, lsl #12
    bl emit_u32
    mov x0, #8
    mov x1, #0
    bl set_type
    b .Lpc_lp

parse_shift_rot:
    ENTER
    bl parse_add
.Lpsr_lp:
    LDG x19, cur_tok
    cmp x19, #TOK_SHL
    b.eq .Lpsr_do
    cmp x19, #TOK_SHR
    b.eq .Lpsr_do
    cmp x19, #TOK_ROL
    b.eq .Lpsr_do
    cmp x19, #TOK_ROR
    b.eq .Lpsr_do
    LEAVE
.Lpsr_do:
    LDG x20, expr_width         // of the left operand
    LDG x21, expr_signed
    bl next_and_push
    bl parse_add
    bl swap_pop
    mov x0, x20
    mov x1, x21
    bl set_type
    cmp x19, #TOK_SHL
    b.eq .Lpsr_shl
    cmp x19, #TOK_SHR
    b.eq .Lpsr_shr
    cmp x20, #8
    b.eq .Lrot_byte
    cmp x20, #16
    b.eq .Lrot_half
    cmp x20, #32
    b.eq .Lrot_word
    // sixty-four bits: a left rotation is a right rotation by the negated count
    cmp x19, #TOK_ROL
    b.ne .Lrot_long
    OUT 0xCB0103E1              // neg x1, x1
.Lrot_long:
    OUT 0x9AC12C00              // ror x0, x0, x1
    b .Lpsr_lp
.Lrot_byte:
    OUT 0x33181C00              // bfi w0, w0, #8, #8
    OUT 0x33103C00              // bfi w0, w0, #16, #16
    bl emit_word_rotate
    OUT 0x53001C00              // uxtb w0, w0
    b .Lpsr_lp
.Lrot_half:
    OUT 0x33103C00              // bfi w0, w0, #16, #16
    bl emit_word_rotate
    OUT 0x53003C00              // uxth w0, w0
    b .Lpsr_lp
.Lrot_word:
    bl emit_word_rotate
    b .Lpsr_lp
.Lpsr_shl:
    OUT 0x9AC12000              // lsl x0, x0, x1
    b .Lpsr_lp
.Lpsr_shr:
    cbz x21, .Lpsr_logical
    OUT 0x9AC12800              // asr x0, x0, x1
    b .Lpsr_lp
.Lpsr_logical:
    OUT 0x9AC12400              // lsr x0, x0, x1
    b .Lpsr_lp

// emit_word_rotate: a 32 bit rotation of w0 by w1; the operator is in x19 of the caller
emit_word_rotate:
    ENTER
    cmp x19, #TOK_ROL
    b.ne .Lewr_right
    OUT 0x4B0103E1              // neg w1, w1
.Lewr_right:
    OUT 0x1AC12C00              // ror w0, w0, w1
    LEAVE

parse_add:
    ENTER
    bl parse_mul
.Lpadd_lp:
    LDG x19, cur_tok
    cmp x19, #'+'
    b.eq .Lpadd_plus
    cmp x19, #'-'
    b.eq .Lpadd_minus
    LEAVE
.Lpadd_plus:
    bl next_and_push
    bl parse_mul
    ldr x0, =0x8B010000         // add x0, x0, x1
    bl pop_then
    b .Lpadd_lp
.Lpadd_minus:
    bl next_and_push
    bl parse_mul
    bl swap_pop
    OUT 0xCB010000              // sub x0, x0, x1
    b .Lpadd_lp

parse_mul:
    ENTER
    bl parse_unary
.Lpm_lp:
    LDG x19, cur_tok
    cmp x19, #'*'
    b.eq .Lpm_mul
    cmp x19, #TOK_FDIV
    b.eq .Lpm_divide
    cmp x19, #'%'
    b.eq .Lpm_divide
    LEAVE
.Lpm_mul:
    bl next_and_push
    bl parse_unary
    ldr x0, =0x9B017C00         // mul x0, x0, x1
    bl pop_then
    b .Lpm_lp
.Lpm_divide:
    bl next_and_push
    bl parse_unary
    bl swap_pop
    OUT 0xB5000041              // cbnz x1, over the trap: a division by zero stops the program
    OUT 0xD4200000              // brk #0
    cmp x19, #'%'
    b.eq .Lpm_mod
    OUT 0x9AC10C00              // sdiv x0, x0, x1
    b .Lpm_lp
.Lpm_mod:
    OUT 0x9AC10C02              // sdiv x2, x0, x1
    OUT 0x9B018040              // msub x0, x2, x1, x0
    b .Lpm_lp

parse_unary:
    ENTER
    LDG x19, cur_tok
    cmp x19, #'-'
    b.eq .Lpu_operator
    cmp x19, #'~'
    b.eq .Lpu_operator
    cmp x19, #'!'
    b.eq .Lpu_operator
    TAIL parse_primary
.Lpu_operator:
    bl next_tok
    bl parse_unary
    cmp x19, #'-'
    b.ne .Lpu_not
    OUT 0xCB0003E0              // neg x0, x0
    LEAVE
.Lpu_not:
    cmp x19, #'~'
    b.ne .Lpu_logical
    OUT 0xAA2003E0              // mvn x0, x0
    LEAVE
.Lpu_logical:
    OUT 0xF100001F              // cmp x0, #0
    OUT 0x9A9F17E0              // cset x0, eq
    LEAVE
.ltorg

parse_primary:
    ENTER
    LDG x10, cur_tok
    cmp x10, #TOK_NUM
    b.eq .Lpp_num
    cmp x10, #TOK_STR
    b.eq .Lpp_str
    cmp x10, #'('
    b.eq .Lpp_paren
    cmp x10, #TOK_IDENT
    b.ne fail_syntax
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
    LA x0, tmp_name
    LA x1, tok_str
    bl str_copy
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #'('
    b.eq .Lpp_call
    cmp x10, #'.'
    b.eq .Lpp_dot
    // a local variable
    LA x0, tmp_name
    bl local_named
    mov x19, x0
    ldr x0, [x19, #72]
    ldr x1, [x19, #80]
    bl set_type
    ldr x0, [x19, #64]
    bl emit_load_local
    LEAVE
.Lpp_call:
    TAIL emit_fn_call
.Lpp_dot:
    bl next_tok
    LA x0, tmp_cls_name
    LA x1, tok_str
    bl str_copy
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #'('
    b.ne .Lpp_field
    TAIL emit_method_call
.Lpp_field:
    LA x0, tmp_name
    bl local_named
    ldr x19, [x0, #64]
    ldr x20, [x0, #88]
    LA x0, tmp_name
    LA x1, kw_cslf
    bl str_eq
    cbz x0, .Lpp_field_local
    mov x0, x19
    bl emit_load_local
    b .Lpp_field_offset
.Lpp_field_local:
    mov x0, x19
    bl emit_addr_local
.Lpp_field_offset:
    mov x0, x20
    LA x1, tmp_cls_name
    bl find_field
    tbnz x0, #63, fail_boot_004
    lsr x0, x0, #3
    lsl x0, x0, #10
    ldr x10, =0xF9400000        // ldr x0, [x0, #offset]
    orr x0, x0, x10
    bl emit_u32
    mov x0, #64
    mov x1, #1
    bl set_type
    LEAVE

.Lpp_num:
    mov x0, #0
    LDG x1, tok_val
    bl emit_imm
    mov x0, #64
    mov x1, #1
    bl set_type
    TAIL next_tok
.Lpp_true:
    OUT 0xD2800020              // mov x0, #1
    b .Lpp_boolean
.Lpp_false:
    OUT 0xD2800000
.Lpp_boolean:
    mov x0, #8
    mov x1, #0
    bl set_type
    TAIL next_tok
.Lpp_paren:
    bl next_tok
    bl parse_expr
    EXPECT ')'
    LEAVE
.Lpp_addr_of:
    bl next_tok
    EXPECT '('
    LA x0, tok_str
    bl local_named
    ldr x0, [x0, #64]
    bl emit_addr_local
    bl next_tok
    EXPECT ')'
    LEAVE
.Lpp_load_u8:
    ldr x19, =0x39400000        // ldrb w0, [x0]
    b .Lpp_load
.Lpp_load_i64:
    ldr x19, =0xF9400000        // ldr x0, [x0]
.Lpp_load:
    bl next_tok
    EXPECT '('
    bl parse_expr
    mov x0, x19
    bl emit_u32
    EXPECT ')'
    LEAVE

.Lpp_str:
    LDG x19, tok_len
    LDG x20, rodata_pos
    add x21, x20, x19
    add x21, x21, #1            // position behind the terminating zero
    cmp x21, #RODATA_LIMIT
    b.ge fail_arena
    LDG x10, rodata_buf
    add x10, x10, x20
    LA x11, tok_str
    mov x12, #0
.Lpps_copy:
    cmp x12, x19
    b.ge .Lpps_end
    ldrb w13, [x11, x12]
    strb w13, [x10, x12]
    add x12, x12, #1
    b .Lpps_copy
.Lpps_end:
    strb wzr, [x10, x19]
    STG x21, rodata_pos
    LDG x0, code_pos
    mov x1, x20
    bl add_str_patch
    mov x0, #0
    mov x1, #0
    bl emit_imm
    mov x0, #64
    mov x1, #0
    bl set_type
    TAIL next_tok

// ---- system calls ----------------------------------------------------------
.Lpp_open:
    mov x0, #3
    bl sys_arguments
    OUT 0xAA0003E3              // mov x3, x0 (mode)
    OUT 0xF84107E2              // pop x2 (flags)
    OUT 0xF84107E1              // pop x1 (path)
    OUT 0x92800C60              // mov x0, #-100
    OUT 0xD2800708              // mov x8, #56
    mov x19, #1
    b .Lpp_syscall
.Lpp_read:
    mov x0, #3
    bl sys_arguments
    OUT 0xAA0003E2              // mov x2, x0
    OUT 0xF84107E1              // pop x1
    OUT 0xF84107E0              // pop x0
    OUT 0xD28007E8              // mov x8, #63
    mov x19, #1
    b .Lpp_syscall
.Lpp_write:
    mov x0, #3
    bl sys_arguments
    OUT 0xAA0003E2
    OUT 0xF84107E1
    OUT 0xF84107E0
    OUT 0xD2800808              // mov x8, #64
    mov x19, #1
    b .Lpp_syscall
.Lpp_close:
    mov x0, #1
    bl sys_arguments
    OUT 0xD2800728              // mov x8, #57
    mov x19, #1
    b .Lpp_syscall
.Lpp_mmap:
    mov x0, #1
    bl sys_arguments
    OUT 0xAA0003E1              // mov x1, x0 (length)
    OUT 0xD2800000              // mov x0, #0
    OUT 0xD2800062              // mov x2, #3
    OUT 0xD2800443              // mov x3, #0x22
    OUT 0x92800004              // mov x4, #-1
    OUT 0xD2800005              // mov x5, #0
    OUT 0xD2801BC8              // mov x8, #222
    mov x19, #0                 // an address: unsigned
    b .Lpp_syscall
.Lpp_fchmod:
    mov x0, #2
    bl sys_arguments
    OUT 0xAA0003E1              // mov x1, x0
    OUT 0xF84107E0              // pop x0
    OUT 0xD2800688              // mov x8, #52
    mov x19, #1
.Lpp_syscall:
    OUT 0xD4000001              // svc #0
    mov x0, #64
    mov x1, x19
    bl set_type
    EXPECT ')'
    LEAVE

// sys_arguments(x0 = number): "$sys_x(" and the expressions; all but the last are pushed, the closing parenthesis stays
sys_arguments:
    ENTER
    mov x19, x0
    bl next_tok
    EXPECT '('
.Lsa_lp:
    bl parse_expr
    subs x19, x19, #1
    b.eq .Lsa_done
    OUT 0xF81F0FE0
    EXPECT ','
    b .Lsa_lp
.Lsa_done:
    LEAVE

// ---- calls -----------------------------------------------------------------
// call_rest(x0 = arguments already pushed, x1 = name, kept in memory of the caller):
// the "(" has been consumed; reads the other arguments, pops them into x0..x5 and calls
call_rest:
    ENTER
    mov x19, x0
    mov x20, x1
.Lcr_arguments:
    LDG x10, cur_tok
    cmp x10, #')'
    b.eq .Lcr_pop
    bl parse_expr
    OUT 0xF81F0FE0
    add x19, x19, #1
    LDG x10, cur_tok
    cmp x10, #','
    b.ne .Lcr_arguments
    bl next_tok
    b .Lcr_arguments
.Lcr_pop:
    bl next_tok
    cmp x19, #6
    b.gt fail_boot_001
.Lcr_pop_lp:
    subs x19, x19, #1
    b.mi .Lcr_call
    ldr x0, =0xF84107E0         // pop x_n
    orr x0, x0, x19
    bl emit_u32
    b .Lcr_pop_lp
.Lcr_call:
    LDG x21, code_pos
    OUT 0x94000000              // bl
    mov x0, x21
    mov x1, x20
    bl add_call_patch
    mov x0, #64
    mov x1, #1
    bl set_type
    LEAVE

// emit_fn_call: the name is in tmp_name, the current token is "("
emit_fn_call:
    ENTER
    sub sp, sp, #64
    mov x0, sp
    LA x1, tmp_name
    bl str_copy
    EXPECT '('
    mov x0, #0
    mov x1, sp
    bl call_rest
    add sp, sp, #64
    LEAVE

// emit_method_call: object in tmp_name, method in tmp_cls_name, the current token is "("
emit_method_call:
    ENTER
    LA x0, tmp_name
    bl local_named
    ldr x20, [x0, #64]          // the object's frame offset
    ldr x21, [x0, #88]          // its class
    tbnz x21, #63, fail_boot_004
    mov x0, x21
    bl struct_rec
    LA x1, tmp_cls_name
    bl mangle_method            // into tmp_name
    sub sp, sp, #64
    mov x0, sp
    LA x1, tmp_name
    bl str_copy
    mov x0, x20
    bl emit_addr_local          // $cslf
    OUT 0xF81F0FE0
    EXPECT '('
    mov x0, #1
    mov x1, sp
    bl call_rest
    add sp, sp, #64
    LEAVE
.ltorg
