# =============================================================================
# expressions.inc : expression parser + code generator, syntax-error helpers (master 15.2)
#
# One pass, no AST: every expression leaves its value in RAX.  Binary operators: left, push rax, right,
# mov rbx,rax, pop rax, apply (ST_push_depth tracks the pushes at compile time).
# Result of the parse routines: RAX = compile-time type (TY_*, upper half zero), RDX = struct symbol record for
# struct-typed values (else 0).
#
# Packed type ("type word", stored in SYM_TYPE of locals/params/fields/functions): low 32 bits = TY_*,
# high 32 bits = 1 + symbol id of the struct record for TY_STRUCT (0 otherwise).  prim_pack_type / prim_unpack_type.
#
# Type rules (there is no type checker; types only select instructions and result types):
#   * Integer literals have the flexible type TY_LIT (private constant 8).  In a binary operation a literal operand
#     adopts the type of the OTHER operand (`5 < big` with big uint64 is an unsigned compare; `7 // big`, `7 % big`
#     follow big).  Two literals give a literal again (so `(2 + 3) < big` is unsigned), which behaves as int64
#     wherever a decision is needed.  Unary - and ~ keep a literal a literal.
#   * Otherwise the LEFT operand's type decides: a comparison is signed iff it is int64 (so int64 vs uint64 comparisons
#     are accepted), `>&s` is arithmetic iff the left operand is int64 (a literal left operand shifts as int64), `//` and
#     `%` are floor division / floored remainder for int64 and the plain unsigned div (xor edx,edx ; div rbx, only the
#     zero check) for every other type.  Arithmetic/bitwise results have the (adopted) operand type; comparisons and
#     && || ! yield bool.
#   * Pointers: ptr +/- int and int + ptr are ptr; ptr - ptr is int64 (signed distance); ptr comparisons are unsigned.
#     Struct-typed values are pointers too: for `-` a struct operand counts as a ptr (a - b, p - b, a - p are int64
#     distances); struct and ptr comparisons stay unsigned.
#   * Unary - and ~ on bool/uint8 give int64; on every other type they keep the type; ! gives bool.
#   * Narrowing stores (statements/declarations): see prim_narrow.
# Evaluation order: call arguments are evaluated in SOURCE ORDER (left to right; one pass cannot reorder emitted
#   code), pushed, then popped in reverse into RDI,RSI,RDX,RCX,R8,R9.  Programs must not rely on the order of
#   side effects between the arguments of one call.  `//` and `%` trap (rt_trap) on a zero divisor and on
#   INT64_MIN with divisor -1 (both operators).  The symbol table is never truncated (a function's locals stay
#   in the table, unreachable because their scope ids are never active again).
# Calls: `name(args)` always resolves `name` as a function in scope 0 (locals and parameters of the same name are
#   ignored).  Every function is registered by the declaration pre-scan (declarations) before code generation, so arity and
#   result type are known for calls to later-defined functions; a name that is not a function declared anywhere in the
#   file is ERR_BOOT_004 "function <name> is not defined" at the line of the first call.
# String literal = address of its NUL-terminated bytes (D-10).  Integer literal type TY_LIT; true/false bool.
#
# Nesting: expressions, unary chains, statements and blocks share one nesting counter (limit 2000, ERR_BOOT_002
#   "nesting too deep"), so no input can overflow the native stack.  The limit counts nesting units, not source levels:
#   a statement and its block each count one, an expression level (parenthesis, call argument, unary operator) one.
# Local labels .Lexpr_*.  All code-buffer writes go through the prim_emit* / prim_e_* routines.
# =============================================================================
.text

.equ TY_LIT,        8          # module-private: type of an integer literal (adopts the other operand's type)
.equ NEST_LIMIT,    2000       # combined nesting limit (expressions, unary chains, statements, blocks)

# SYNTAX "message" : report [ERR_BOOT_001] message (never returns).  Uses RSI/EDI (via prim_fail_syntax).
.macro SYNTAX msg
    lea   rsi, [rip + .Lsynmsg\@]
    jmp   prim_fail_syntax
    .pushsection .rodata
.Lsynmsg\@: .asciz "\msg"
    .popsection
.endm

# NAMEERR "message" : like SYNTAX but the diagnostic line is the line of the identifier saved at [rsp] (see
#   .Lexpr_primary_ident), because the current token is already the one after the name.
.macro NAMEERR msg
    mov   rax, qword ptr [rsp]
    STS   ST_tok_line, rax
    SYNTAX "\msg"
.endm

# NEST_ENTER / NEST_LEAVE : combined nesting counter; > NEST_LIMIT => ERR_BOOT_002.
.macro NEST_ENTER
    inc   qword ptr [rip + .Lexpr_nest]
    cmp   qword ptr [rip + .Lexpr_nest], NEST_LIMIT
    ja    prim_fail_nesting
.endm
.macro NEST_LEAVE
    dec   qword ptr [rip + .Lexpr_nest]
.endm

# ---------------------------------------------------------------------------------------------
# prim_fail_syntax : RSI = NUL-terminated message  ->  never returns.  [ERR_BOOT_001] <message> (<src>:<ST_tok_line>)
# ---------------------------------------------------------------------------------------------
prim_fail_syntax:
    mov   edi, ERR_BOOT_001
    jmp   prim_fatal

# prim_fail_nesting : never returns.  [ERR_BOOT_002] nesting too deep
prim_fail_nesting:
    FAIL  ERR_BOOT_002, "nesting too deep"

# ---------------------------------------------------------------------------------------------
# .Lexpr_fail_name : RDI = NUL-terminated prefix, RSI = name pointer, RDX = name length (cut to 60),
#   ECX = ERR_BOOT tag, R8 = NUL-terminated suffix or 0  ->  never returns.  Message "<prefix><name><suffix>".
# ---------------------------------------------------------------------------------------------
.Lexpr_fail_name:
    lea   r9, [rip + .Lexpr_msgbuf]
    mov   r10, r9
    mov   r11d, ecx
.Lexpr_fn_pre:
    movzx eax, byte ptr [rdi]
    test  eax, eax
    jz    .Lexpr_fn_pre_done
    mov   byte ptr [r9], al
    inc   r9
    inc   rdi
    jmp   .Lexpr_fn_pre
.Lexpr_fn_pre_done:
    cmp   rdx, MAX_IDENT
    jbe   .Lexpr_fn_len_ok
    mov   edx, MAX_IDENT
.Lexpr_fn_len_ok:
    test  rdx, rdx
    jz    .Lexpr_fn_suffix
    mov   al, byte ptr [rsi]
    mov   byte ptr [r9], al
    inc   r9
    inc   rsi
    dec   rdx
    jmp   .Lexpr_fn_len_ok
.Lexpr_fn_suffix:
    test  r8, r8
    jz    .Lexpr_fn_end
.Lexpr_fn_suf:
    movzx eax, byte ptr [r8]
    test  eax, eax
    jz    .Lexpr_fn_end
    mov   byte ptr [r9], al
    inc   r9
    inc   r8
    jmp   .Lexpr_fn_suf
.Lexpr_fn_end:
    mov   byte ptr [r9], 0
    mov   rsi, r10
    mov   edi, r11d
    jmp   prim_fatal

# .Lexpr_fail_cstr : RDI = prefix, RSI = NUL-terminated name -> never returns (ERR_BOOT_001, as .Lexpr_fail_name).
.Lexpr_fail_cstr:
    mov   r12, rdi
    mov   r13, rsi
    mov   rdi, rsi
    call  prim_strlen
    mov   rdx, rax
    mov   rsi, r13
    mov   rdi, r12
    mov   ecx, ERR_BOOT_001
    xor   r8d, r8d
    jmp   .Lexpr_fail_name

# ---------------------------------------------------------------------------------------------
# prim_tok_text : EDI = token kind  ->  RAX = pointer to the NUL-terminated SOURCE SPELLING used in diagnostics
#   ( `;` `{` `)` `$fn` ... as written, and the classes `identifier`, `integer literal`, `string literal`,
#   `end of file`).  Unknown kinds give "?".  Clobbers RCX RDX.
# ---------------------------------------------------------------------------------------------
prim_tok_text:
    lea   rax, [rip + .Lexpr_toktext]
.Lexpr_tt_loop:
    movzx ecx, byte ptr [rax]
    cmp   ecx, 0xFF
    je    .Lexpr_tt_none
    inc   rax
    cmp   ecx, edi
    je    .Lexpr_tt_done
.Lexpr_tt_skip:
    cmp   byte ptr [rax], 0
    lea   rax, [rax + 1]
    jne   .Lexpr_tt_skip
    jmp   .Lexpr_tt_loop
.Lexpr_tt_none:
    lea   rax, [rip + .Lexpr_s_unknown]
.Lexpr_tt_done:
    ret

# ---------------------------------------------------------------------------------------------
# prim_expect : EDI = token kind.  If the current token has that kind, consume it (prim_lex_next) and return;
#   otherwise ERR_BOOT_001 "expected <spelling>" (prim_tok_text).  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
prim_expect:
    LDS   rax, ST_tok_kind
    cmp   eax, edi
    jne   .Lexpr_expect_fail
    jmp   prim_lex_next
.Lexpr_expect_fail:
    call  prim_tok_text
    lea   rdi, [rip + .Lexpr_s_expected]
    mov   rsi, rax
    jmp   .Lexpr_fail_cstr

# ---------------------------------------------------------------------------------------------
# prim_pack_type : EDI = TY_*, RSI = struct record (0 = none)  ->  RAX = type word.  Clobbers RCX RDX RSI RDI R8.
# ---------------------------------------------------------------------------------------------
prim_pack_type:
    mov   eax, edi
    test  rsi, rsi
    jz    .Lexpr_pk_done
    mov   r8, rax
    mov   rdi, rsi
    call  prim_sym_index_of
    inc   rax
    shl   rax, 32
    or    rax, r8
.Lexpr_pk_done:
    ret

# ---------------------------------------------------------------------------------------------
# prim_unpack_type : RDI = type word  ->  RAX = TY_*, RDX = struct record (0 if none).  Clobbers RCX RSI RDI.
# ---------------------------------------------------------------------------------------------
prim_unpack_type:
    mov   eax, edi
    shr   rdi, 32
    jz    .Lexpr_up_none
    dec   rdi
    push  rax
    call  prim_sym_rec_at
    mov   rdx, rax
    pop   rax
    ret
.Lexpr_up_none:
    xor   edx, edx
    ret

# ---------------------------------------------------------------------------------------------
# prim_str_is : RDI = NUL-terminated string, RSI = text pointer, RDX = text length  ->  EAX = 1 if equal, else 0.
#   Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
prim_str_is:
    push  rbx
    mov   rbx, rdx
    push  rdi
    push  rsi
    call  prim_strlen
    pop   rsi
    pop   rdi
    cmp   rax, rbx
    jne   .Lexpr_si_no
    mov   rdx, rbx
    pop   rbx
    jmp   prim_mem_eq
.Lexpr_si_no:
    xor   eax, eax
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# prim_narrow : EDI = TY_* of a store/return target.  Emits the conversion of the value in RAX to that type:
#   uint8 -> movzx eax, al (value mod 256);  bool -> test rax,rax ; setne al ; movzx eax, al (value != 0);
#   every other type -> nothing.  Used for $var initializers, assignments (locals, parameters, fields), $ret, and
#   for parameter spills (the callee converts arguments).  store_u8 is not affected.  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
prim_narrow:
    cmp   edi, TY_UINT8
    je    .Lexpr_nw_u8
    cmp   edi, TY_BOOL
    jne   .Lexpr_nw_done
    call  prim_e_test_rax_rax
    mov   edi, 5
    jmp   prim_e_setcc_movzx
.Lexpr_nw_u8:
    lea   rsi, [rip + .Lexpr_b_movzx_al]
    mov   ecx, 3
    jmp   prim_emit_bytes
.Lexpr_nw_done:
    ret

# ---------------------------------------------------------------------------------------------
# prim_parse_expr : the current token starts an expression  ->  RAX = type, RDX = struct record.  Value in RAX at run time.
# Errors: ERR_BOOT_001 on any grammar error / unknown name / relational chain; ERR_BOOT_002 when nested too deep.
# ---------------------------------------------------------------------------------------------
prim_parse_expr:
    mov   edi, 1
    # fallthrough

# ---------------------------------------------------------------------------------------------
# .Lexpr_climb : EDI = minimum precedence (1..10)  ->  RAX = type, RDX = struct record.  Precedence climbing, left
#   associative; relational operators (precedence 7) are non-associative.  Precedence table: || 1, && 2, | 3, ^ 4,
#   & 5, == != 6, < <= > >= 7, <&s >&s 8, + - 9, * // % 10.
#   Registers: R12 = left type, R13 = left struct, R14 = min precedence, R15 = last operator was relational,
#   RBX = current operator.  Callee-saved registers are saved here.
# ---------------------------------------------------------------------------------------------
.Lexpr_climb:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    NEST_ENTER
    mov   r14d, edi
    call  .Lexpr_unary
    mov   r12, rax
    mov   r13, rdx
    xor   r15d, r15d
.Lexpr_cl_loop:
    LDS   rdi, ST_tok_kind
    mov   ebx, edi
    call  .Lexpr_prec_of                  # EAX = precedence, 0 = not a binary operator
    cmp   eax, r14d
    jb    .Lexpr_cl_done
    cmp   eax, 7
    jne   .Lexpr_cl_notrel
    test  r15d, r15d
    jnz   .Lexpr_cl_chain
    mov   r15d, 1
    jmp   .Lexpr_cl_op
.Lexpr_cl_notrel:
    xor   r15d, r15d
.Lexpr_cl_op:
    call  prim_lex_next                   # consume the operator (RBX keeps its kind)
    cmp   ebx, T_OP_ANDAND
    je    .Lexpr_cl_and
    cmp   ebx, T_OP_OROR
    je    .Lexpr_cl_or
    call  prim_e_push_rax
    inc   qword ptr [rip + STATE + ST_push_depth]
    mov   edi, ebx
    call  .Lexpr_prec_of
    lea   edi, [rax + 1]
    call  .Lexpr_climb                    # right operand: RAX = its type
    push  rax
    call  prim_e_mov_rbx_rax
    call  prim_e_pop_rax
    dec   qword ptr [rip + STATE + ST_push_depth]
    pop   rdx                           # right type
    mov   edi, ebx
    mov   esi, r12d
    call  .Lexpr_apply                    # EAX = result type
    mov   r12, rax
    cmp   eax, TY_STRUCT
    je    .Lexpr_cl_loop
    xor   r13d, r13d
    jmp   .Lexpr_cl_loop
.Lexpr_cl_and:                            # left; test; jz .end; right; test; setne; movzx; .end:
    call  prim_e_test_rax_rax
    mov   edi, 4
    call  prim_e_jcc_rel32
    push  rax
    mov   edi, 3
    call  .Lexpr_climb
    call  prim_e_test_rax_rax
    mov   edi, 5
    call  prim_e_setcc_movzx
    pop   rdi
    call  .Lexpr_patch_here
    jmp   .Lexpr_cl_bool
.Lexpr_cl_or:                             # left; test; jz .R; mov eax,1; jmp .end; .R: right; test; setne; movzx; .end:
    call  prim_e_test_rax_rax
    mov   edi, 4
    call  prim_e_jcc_rel32
    push  rax
    mov   edi, 1
    call  prim_e_mov_eax_imm32
    call  prim_e_jmp_rel32
    push  rax
    mov   rdi, qword ptr [rsp + 8]
    call  .Lexpr_patch_here
    mov   edi, 2
    call  .Lexpr_climb
    call  prim_e_test_rax_rax
    mov   edi, 5
    call  prim_e_setcc_movzx
    pop   rdi
    add   rsp, 8
    call  .Lexpr_patch_here
.Lexpr_cl_bool:
    mov   r12d, TY_BOOL
    xor   r13d, r13d
    jmp   .Lexpr_cl_loop
.Lexpr_cl_chain:
    SYNTAX "comparison operators cannot be chained"
.Lexpr_cl_done:
    NEST_LEAVE
    mov   rax, r12
    mov   rdx, r13
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# .Lexpr_patch_here : RDI = address of a rel32 field -> patched to jump to ST_code_cur.  Clobbers scratch.
.Lexpr_patch_here:
    LDS   rsi, ST_code_cur
    jmp   prim_patch_rel32

# .Lexpr_prec_of : EDI = token kind -> EAX = binary precedence (0 = none).  Clobbers RCX.
.Lexpr_prec_of:
    lea   ecx, [rdi - T_OP_PLUS]
    cmp   ecx, T_OP_OROR - T_OP_PLUS
    ja    .Lexpr_po_none
    lea   rax, [rip + .Lexpr_prec_tab]
    movzx eax, byte ptr [rax + rcx]
    ret
.Lexpr_po_none:
    xor   eax, eax
    ret

# ---------------------------------------------------------------------------------------------
# .Lexpr_apply : EDI = binary operator kind, ESI = left type, EDX = right type; operands in RAX (left), RBX (right)
#   -> emits the operation; RAX = result type.  (&& and || are handled by .Lexpr_climb.)
#   Registers: RBX = operator, R12 = effective operand type (literal adoption; literal-literal counts as int64),
#   R13 = right type, R14 = left type, R15 = 1 when both operands are literals.
# ---------------------------------------------------------------------------------------------
.Lexpr_apply:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   ebx, edi
    mov   r14d, esi
    mov   r13d, edx
    mov   r12d, esi
    xor   r15d, r15d
    cmp   esi, TY_LIT
    jne   .Lexpr_ap_eff
    mov   r12d, edx
    cmp   edx, TY_LIT
    jne   .Lexpr_ap_eff
    mov   r15d, 1
    mov   r12d, TY_INT64
.Lexpr_ap_eff:
    cmp   ebx, T_OP_PLUS
    jne   .Lexpr_ap1
    call  prim_e_add_rax_rbx
    cmp   r13d, TY_PTR
    jne   .Lexpr_ap_res
    mov   r12d, TY_PTR                  # int + ptr is a ptr
    jmp   .Lexpr_ap_res
.Lexpr_ap1:
    cmp   ebx, T_OP_MINUS
    jne   .Lexpr_ap2
    call  prim_e_sub_rax_rbx
    cmp   r14d, TY_PTR
    je    .Lexpr_ap_m1
    cmp   r14d, TY_STRUCT
    jne   .Lexpr_ap_res
.Lexpr_ap_m1:
    cmp   r13d, TY_PTR
    je    .Lexpr_ap_m2
    cmp   r13d, TY_STRUCT
    jne   .Lexpr_ap_res
.Lexpr_ap_m2:
    mov   r12d, TY_INT64                # ptr - ptr (struct values are pointers) is the signed distance
    jmp   .Lexpr_ap_res
.Lexpr_ap2:
    cmp   ebx, T_OP_STAR
    jne   .Lexpr_ap3
    call  prim_e_imul_rax_rbx
    jmp   .Lexpr_ap_res
.Lexpr_ap3:
    cmp   ebx, T_OP_AMP
    jne   .Lexpr_ap4
    call  prim_e_and_rax_rbx
    jmp   .Lexpr_ap_res
.Lexpr_ap4:
    cmp   ebx, T_OP_PIPE
    jne   .Lexpr_ap5
    call  prim_e_or_rax_rbx
    jmp   .Lexpr_ap_res
.Lexpr_ap5:
    cmp   ebx, T_OP_CARET
    jne   .Lexpr_ap6
    call  prim_e_xor_rax_rbx
    jmp   .Lexpr_ap_res
.Lexpr_ap6:
    cmp   ebx, T_OP_SHL
    jne   .Lexpr_ap7
    call  .Lexpr_mov_rcx_rbx
    call  prim_e_shl_rax_cl
    jmp   .Lexpr_ap_shres
.Lexpr_ap7:
    cmp   ebx, T_OP_SHR
    jne   .Lexpr_ap8
    call  .Lexpr_mov_rcx_rbx
    cmp   r14d, TY_INT64                # the LEFT type decides; a literal left operand shifts as int64
    je    .Lexpr_ap7_arith
    cmp   r14d, TY_LIT
    je    .Lexpr_ap7_arith
    call  prim_e_shr_rax_cl
    jmp   .Lexpr_ap_shres
.Lexpr_ap7_arith:
    call  prim_e_sar_rax_cl
    jmp   .Lexpr_ap_shres
.Lexpr_ap8:
    cmp   ebx, T_OP_EQ
    jne   .Lexpr_ap9
    mov   r8d, 4
    jmp   .Lexpr_ap_cmp
.Lexpr_ap9:
    cmp   ebx, T_OP_NE
    jne   .Lexpr_ap10
    mov   r8d, 5
    jmp   .Lexpr_ap_cmp
.Lexpr_ap10:
    lea   ecx, [rbx - T_OP_LT]
    cmp   ecx, 3
    ja    .Lexpr_ap_div
    lea   rax, [rip + .Lexpr_cc_unsigned]
    cmp   r12d, TY_INT64
    jne   .Lexpr_ap10_u
    lea   rax, [rip + .Lexpr_cc_signed]
.Lexpr_ap10_u:
    movzx r8d, byte ptr [rax + rcx]
.Lexpr_ap_cmp:
    push  r8
    call  prim_e_cmp_rax_rbx
    pop   rdi
    call  prim_e_setcc_movzx
    mov   eax, TY_BOOL
    jmp   .Lexpr_ap_ret
.Lexpr_ap_div:                            # // or %
    cmp   r12d, TY_INT64
    jne   .Lexpr_ap_udiv
    lea   rsi, [rip + .Lexpr_div_tmpl]
    mov   ecx, offset .Lexpr_DIV_LEN
    call  prim_emit_bytes
    lea   rdi, [rax + 5]
    call  .Lexpr_patch_trap
    LDS   rax, ST_code_cur
    lea   rdi, [rax - .Lexpr_DIV_LEN + 30]
    call  .Lexpr_patch_trap
    jmp   .Lexpr_ap_divdone
.Lexpr_ap_udiv:
    lea   rsi, [rip + .Lexpr_udiv_tmpl]
    mov   ecx, offset .Lexpr_UDIV_LEN
    call  prim_emit_bytes
    lea   rdi, [rax + 5]
    call  .Lexpr_patch_trap
.Lexpr_ap_divdone:
    cmp   ebx, T_OP_PERCENT
    jne   .Lexpr_ap_res
    lea   rsi, [rip + .Lexpr_mov_rax_rdx]
    mov   ecx, 3
    call  prim_emit_bytes
    jmp   .Lexpr_ap_res
.Lexpr_ap_shres:                          # shifts: the result has the LEFT operand's type
    mov   eax, r14d
    jmp   .Lexpr_ap_ret
.Lexpr_ap_res:                            # arithmetic: adopted type, literal-literal stays a literal
    mov   eax, r12d
    test  r15d, r15d
    jz    .Lexpr_ap_ret
    cmp   eax, TY_INT64
    jne   .Lexpr_ap_ret
    mov   eax, TY_LIT
.Lexpr_ap_ret:
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# .Lexpr_patch_trap : RDI = rel32 field of a jump to rt_trap  ->  patched to code_base + ST_trap_off.
.Lexpr_patch_trap:
    LDS   rsi, ST_code_base
    LDS   rax, ST_trap_off
    add   rsi, rax
    jmp   prim_patch_rel32

# .Lexpr_mov_rcx_rbx : emits  mov rcx, rbx  (48 89 D9).
.Lexpr_mov_rcx_rbx:
    lea   rsi, [rip + .Lexpr_mov_rcx_rbx_b]
    mov   ecx, 3
    jmp   prim_emit_bytes

# ---------------------------------------------------------------------------------------------
# .Lexpr_unary : parses  { - | ! | ~ } primary  ->  RAX = type, RDX = struct record.
#   `-` and `~` on bool/uint8 give int64 (literals stay literals); `!` gives bool.
# ---------------------------------------------------------------------------------------------
.Lexpr_unary:
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_MINUS
    je    .Lexpr_un_op
    cmp   eax, T_OP_BANG
    je    .Lexpr_un_op
    cmp   eax, T_OP_TILDE
    je    .Lexpr_un_op
    jmp   .Lexpr_primary
.Lexpr_un_op:
    push  rbx
    NEST_ENTER
    mov   ebx, eax
    call  prim_lex_next
    call  .Lexpr_unary
    cmp   ebx, T_OP_BANG
    je    .Lexpr_un_bang
    cmp   eax, TY_BOOL
    je    .Lexpr_un_toint
    cmp   eax, TY_UINT8
    jne   .Lexpr_un_keep
.Lexpr_un_toint:
    mov   eax, TY_INT64
    xor   edx, edx
.Lexpr_un_keep:
    push  rax
    push  rdx
    cmp   ebx, T_OP_MINUS
    jne   .Lexpr_un_not
    call  prim_e_neg_rax
    jmp   .Lexpr_un_restore
.Lexpr_un_not:
    call  prim_e_not_rax
.Lexpr_un_restore:
    pop   rdx
    pop   rax
    NEST_LEAVE
    pop   rbx
    ret
.Lexpr_un_bang:
    call  prim_e_test_rax_rax
    mov   edi, 4
    call  prim_e_setcc_movzx
    mov   eax, TY_BOOL
    xor   edx, edx
    NEST_LEAVE
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .Lexpr_primary : INT | STRING | true | false | ( expr ) | $sys_*(...) | IDENT | IDENT.IDENT | IDENT(args)
#   ->  RAX = type, RDX = struct record.
# ---------------------------------------------------------------------------------------------
.Lexpr_primary:
    LDS   rax, ST_tok_kind
    cmp   eax, T_INT
    je    .Lexpr_pr_int
    cmp   eax, T_STR
    je    .Lexpr_pr_str
    cmp   eax, T_IDENT
    je    .Lexpr_primary_ident
    cmp   eax, T_KW_TRUE
    je    .Lexpr_pr_true
    cmp   eax, T_KW_FALSE
    je    .Lexpr_pr_false
    cmp   eax, T_OP_LPAREN
    je    .Lexpr_pr_paren
    lea   ecx, [rax - T_KW_SYS_OPEN]
    cmp   ecx, T_KW_SYS_EXIT - T_KW_SYS_OPEN
    jbe   .Lexpr_pr_sys
    SYNTAX "expected an expression"
.Lexpr_pr_sys:
    mov   edi, eax
    jmp   prim_parse_sys_call
.Lexpr_pr_int:
    LDS   rdi, ST_tok_value
    push  rdi
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_DOT
    je    .Lexpr_pr_float
    pop   rdi
    call  prim_emit_int
    mov   eax, TY_LIT
    xor   edx, edx
    ret
.Lexpr_pr_float:
    SYNTAX "unsupported Language-1 construct: floating-point literal"
.Lexpr_pr_str:
    LDS   rdi, ST_tok_value
    push  rdi
    call  prim_lex_next
    pop   rdi
    call  prim_e_mov_rax_imm64
    lea   rdi, [rax + 2]
    mov   rsi, FIX_RODATA
    call  prim_fix_add
    mov   eax, TY_PTR
    xor   edx, edx
    ret
.Lexpr_pr_true:
    mov   edi, 1
    jmp   .Lexpr_pr_bool
.Lexpr_pr_false:
    xor   edi, edi
.Lexpr_pr_bool:
    push  rdi
    call  prim_lex_next
    pop   rdi
    call  prim_e_mov_eax_imm32
    mov   eax, TY_BOOL
    xor   edx, edx
    ret
.Lexpr_pr_paren:
    call  prim_lex_next
    call  prim_parse_expr
    push  rax
    push  rdx
    mov   edi, T_OP_RPAREN
    call  prim_expect
    pop   rdx
    pop   rax
    ret

# ---------------------------------------------------------------------------------------------
# prim_emit_int : RDI = 64-bit literal value.  Emits mov eax,imm32 (value < 2^32), mov rax,simm32 (value is a
#   sign-extended int32, i.e. a negative number >= -2^31) or mov rax,imm64.  Clobbers scratch.
# ---------------------------------------------------------------------------------------------
prim_emit_int:
    mov   rax, rdi
    shr   rax, 32
    jz    prim_e_mov_eax_imm32
    movsxd rax, edi
    cmp   rax, rdi
    je    prim_e_mov_rax_simm32
    jmp   prim_e_mov_rax_imm64

# ---------------------------------------------------------------------------------------------
# .Lexpr_primary_ident : IDENT at the current token: variable, field read s.f, function / intrinsic call.
#   ->  RAX = type, RDX = struct record.
#   Registers: RBX = name hash, R12 = name ptr, R13 = name len, R14 = symbol record, R15 = arg count / field record.
#   [rsp] = line of the name token (errors about the name report it; the current token is already the next one).
#   Variables are found with prim_lookup_var (block scopes, then globals); `name(` is resolved in scope 0 only.
# ---------------------------------------------------------------------------------------------
.Lexpr_primary_ident:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    LDS   rax, ST_tok_line
    push  rax
    LDS   rbx, ST_tok_value
    LDS   r12, ST_tok_ptr
    LDS   r13, ST_tok_len
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_LPAREN
    je    .Lexpr_id_call
    cmp   eax, T_OP_DOT
    je    .Lexpr_id_field
    mov   rdi, rbx
    mov   rsi, r12
    mov   rdx, r13
    call  prim_lookup_var
    test  rax, rax
    jz    .Lexpr_id_unknown
    mov   r14, rax
    mov   rcx, qword ptr [r14 + SYM_KIND]
    cmp   rcx, SYM_LOCAL
    je    .Lexpr_id_var
    cmp   rcx, SYM_PARAM
    je    .Lexpr_id_var
    cmp   rcx, SYM_BUF
    je    .Lexpr_id_buf
    cmp   rcx, SYM_FN
    je    .Lexpr_id_fnval
    NAMEERR "a struct name is not a value"
.Lexpr_id_fnval:
    NAMEERR "a function name is not a value (call it with arguments)"
.Lexpr_id_unknown:
    NAMEERR "unknown name"
.Lexpr_id_var:
    mov   rdi, qword ptr [r14 + SYM_ADDR]
    call  prim_e_load_local
    mov   rdi, qword ptr [r14 + SYM_TYPE]
    call  prim_unpack_type
    jmp   .Lexpr_id_ret
.Lexpr_id_buf:
    mov   rdi, qword ptr [r14 + SYM_ADDR]
    call  prim_e_mov_rax_imm64
    lea   rdi, [rax + 2]
    mov   rsi, FIX_BSS
    call  prim_fix_add
    mov   eax, TY_PTR
    xor   edx, edx
    jmp   .Lexpr_id_ret
.Lexpr_id_field:                          # IDENT '.' IDENT
    mov   rdi, rbx
    mov   rsi, r12
    mov   rdx, r13
    call  prim_lookup_var
    test  rax, rax
    jz    .Lexpr_id_unknown
    mov   r14, rax
    mov   rcx, qword ptr [r14 + SYM_KIND]
    cmp   rcx, SYM_LOCAL
    je    .Lexpr_idf_var
    cmp   rcx, SYM_PARAM
    jne   .Lexpr_idf_nonstruct
.Lexpr_idf_var:
    mov   rdi, qword ptr [r14 + SYM_TYPE]
    call  prim_unpack_type
    cmp   eax, TY_STRUCT
    jne   .Lexpr_idf_nonstruct
    mov   r15, rdx                      # struct record
    call  prim_lex_next                   # consume '.'
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Lexpr_idf_noname
    LDS   rsi, ST_tok_value
    LDS   rdx, ST_tok_ptr
    LDS   rcx, ST_tok_len
    mov   rdi, r15
    call  prim_struct_find_field
    test  rax, rax
    jz    .Lexpr_idf_nofield
    mov   r15, rax                      # field record
    call  prim_lex_next
    mov   rdi, qword ptr [r14 + SYM_ADDR]
    call  prim_e_load_local
    mov   rdi, qword ptr [r15 + SYM_ADDR]
    shr   rdi, 3
    call  prim_e_load_field
    mov   rdi, qword ptr [r15 + SYM_TYPE]
    call  prim_unpack_type
    jmp   .Lexpr_id_ret
.Lexpr_idf_noname:
    mov   edi, T_IDENT
    jmp   prim_expect                     # fails: expected identifier
.Lexpr_idf_nofield:
    SYNTAX "unknown struct field"
.Lexpr_idf_nonstruct:
    NAMEERR "field access on a value that is not a struct"
.Lexpr_id_call:
    mov   rdi, r12
    mov   rsi, r13
    call  prim_intrinsic_lookup
    test  eax, eax
    jz    .Lexpr_ic_user
    mov   edi, eax
    call  prim_parse_intrinsic
    jmp   .Lexpr_id_ret
.Lexpr_ic_user:
    mov   rdi, rbx                      # callee: a function in scope 0, locals/params of that name are ignored
    xor   esi, esi
    mov   rdx, r12
    mov   rcx, r13
    call  prim_sym_find
    test  rax, rax
    jz    .Lexpr_ic_unknown
    cmp   qword ptr [rax + SYM_KIND], SYM_FN
    jne   .Lexpr_ic_notfn
    mov   r14, rax
    call  prim_parse_call_args
    mov   r15d, eax
    cmp   qword ptr [r14 + SYM_NPARAM], r15
    jne   .Lexpr_ic_arity
    mov   edi, r15d
    call  prim_pop_args
    mov   rdi, r14
    call  .Lexpr_emit_call_to
    mov   rdi, qword ptr [r14 + SYM_TYPE]
    call  prim_unpack_type
    jmp   .Lexpr_id_ret
.Lexpr_ic_unknown:
    mov   rdi, rbx                      # a local/parameter of that name: "not a function"; else undefined function
    mov   rsi, r12
    mov   rdx, r13
    call  prim_lookup_var
    test  rax, rax
    jnz   .Lexpr_ic_notfn
    mov   rax, qword ptr [rsp]
    STS   ST_tok_line, rax
    lea   rdi, [rip + .Lexpr_s_function]
    mov   rsi, r12
    mov   rdx, r13
    mov   ecx, ERR_BOOT_004
    lea   r8, [rip + .Lexpr_s_undefined]
    jmp   .Lexpr_fail_name
.Lexpr_ic_notfn:
    NAMEERR "called name is not a function"
.Lexpr_ic_arity:
    SYNTAX "wrong number of arguments in call"
.Lexpr_id_ret:
    add   rsp, 8
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# prim_parse_call_args : current token must be '('.  Parses "( [expr {, expr}] )", emitting each argument value followed
#   by push rax (source order); ST_push_depth += count.  -> EAX = argument count.
#   Errors: more than 6 arguments -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
prim_parse_call_args:
    push  rbx
    xor   ebx, ebx
    mov   edi, T_OP_LPAREN
    call  prim_expect
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RPAREN
    je    .Lexpr_pa_done
.Lexpr_pa_loop:
    cmp   ebx, MAX_PARAMS
    jae   .Lexpr_pa_many
    call  prim_parse_expr
    call  prim_e_push_rax
    inc   qword ptr [rip + STATE + ST_push_depth]
    inc   ebx
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_COMMA
    jne   .Lexpr_pa_done
    call  prim_lex_next
    jmp   .Lexpr_pa_loop
.Lexpr_pa_done:
    mov   edi, T_OP_RPAREN
    call  prim_expect
    mov   eax, ebx
    pop   rbx
    ret
.Lexpr_pa_many:
    SYNTAX "more than 6 call arguments"

# ---------------------------------------------------------------------------------------------
# prim_pop_args : EDI = count (<= 6) of values pushed by prim_parse_call_args.  Emits the pops, last argument first, into
#   RDI,RSI,RDX,RCX,R8,R9 (argument i -> register i); ST_push_depth -= count.
# ---------------------------------------------------------------------------------------------
prim_pop_args:
    push  rbx
    push  r12
    mov   r12d, edi
    mov   ebx, edi
    sub   qword ptr [rip + STATE + ST_push_depth], r12
.Lexpr_po_loop:
    test  ebx, ebx
    jz    .Lexpr_po_done
    dec   ebx
    cmp   ebx, 0
    jne   .Lexpr_po1
    call  prim_e_pop_rdi
    jmp   .Lexpr_po_loop
.Lexpr_po1:
    cmp   ebx, 1
    jne   .Lexpr_po2
    call  prim_e_pop_rsi
    jmp   .Lexpr_po_loop
.Lexpr_po2:
    cmp   ebx, 2
    jne   .Lexpr_po3
    call  prim_e_pop_rdx
    jmp   .Lexpr_po_loop
.Lexpr_po3:
    cmp   ebx, 3
    jne   .Lexpr_po4
    call  prim_e_pop_rcx
    jmp   .Lexpr_po_loop
.Lexpr_po4:
    cmp   ebx, 4
    jne   .Lexpr_po5
    call  prim_e_pop_r8
    jmp   .Lexpr_po_loop
.Lexpr_po5:
    call  prim_e_pop_r9
    jmp   .Lexpr_po_loop
.Lexpr_po_done:
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .Lexpr_emit_call_to : RDI = function symbol record.  Emits [sub rsp,8] call rel32 [add rsp,8]; the pad is emitted when
#   ST_push_depth is odd (16-byte alignment at the call, D-4).  A defined function (SYM_ADDR != -1) is patched
#   directly, otherwise a fix-up with label = symbol id is recorded.
# ---------------------------------------------------------------------------------------------
.Lexpr_emit_call_to:
    push  rbx
    push  r12
    mov   rbx, rdi
    xor   r12d, r12d
    LDS   rax, ST_push_depth
    test  al, 1
    jz    .Lexpr_ec_nopad
    lea   rsi, [rip + .Lexpr_pad_sub]
    mov   ecx, 4
    call  prim_emit_bytes
    mov   r12d, 1
.Lexpr_ec_nopad:
    call  prim_e_call_rel32
    mov   rdi, rax
    cmp   qword ptr [rbx + SYM_ADDR], -1
    je    .Lexpr_ec_fwd
    LDS   rsi, ST_code_base
    add   rsi, qword ptr [rbx + SYM_ADDR]
    call  prim_patch_rel32
    jmp   .Lexpr_ec_after
.Lexpr_ec_fwd:
    push  rdi
    mov   rdi, rbx
    call  prim_sym_index_of
    mov   rsi, rax
    pop   rdi
    call  prim_fix_add
.Lexpr_ec_after:
    test  r12d, r12d
    jz    .Lexpr_ec_done
    lea   rsi, [rip + .Lexpr_pad_add]
    mov   ecx, 4
    call  prim_emit_bytes
.Lexpr_ec_done:
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# Read-only data and state of this module.
# ---------------------------------------------------------------------------------------------
.section .rodata
.Lexpr_s_expected: .asciz "expected "
.Lexpr_s_unknown:  .asciz "?"
.Lexpr_s_function: .asciz "function "
.Lexpr_s_undefined: .asciz " is not defined"
# token spellings for diagnostics: .byte kind ; .asciz text ; terminated by 0xFF
.macro TT kind, text
    .byte \kind
    .asciz "\text"
.endm
.Lexpr_toktext:
    TT T_EOF,          "end of file"
    TT T_IDENT,        "identifier"
    TT T_INT,          "integer literal"
    TT T_STR,          "string literal"
    TT T_KW_STRUCT,    "'$struct'"
    TT T_KW_FN,        "'$fn'"
    TT T_KW_VAR,       "'$var'"
    TT T_KW_BUF,       "'$buf'"
    TT T_KW_IF,        "'$if'"
    TT T_KW_ELSE,      "'$else'"
    TT T_KW_WHILE,     "'$while'"
    TT T_KW_BREAK,     "'$break'"
    TT T_KW_CONTINUE,  "'$continue'"
    TT T_KW_RET,       "'$ret'"
    TT T_KW_TRUE,      "'true'"
    TT T_KW_FALSE,     "'false'"
    TT T_KW_SYS_OPEN,  "'$sys_open'"
    TT T_KW_SYS_READ,  "'$sys_read'"
    TT T_KW_SYS_WRITE, "'$sys_write'"
    TT T_KW_SYS_CLOSE, "'$sys_close'"
    TT T_KW_SYS_MMAP,  "'$sys_mmap'"
    TT T_KW_SYS_EXIT,  "'$sys_exit'"
    TT T_OP_PLUS,      "'+'"
    TT T_OP_MINUS,     "'-'"
    TT T_OP_STAR,      "'*'"
    TT T_OP_FLOORDIV,  "'//'"
    TT T_OP_PERCENT,   "'%'"
    TT T_OP_AMP,       "'&'"
    TT T_OP_PIPE,      "'|'"
    TT T_OP_CARET,     "'^'"
    TT T_OP_TILDE,     "'~'"
    TT T_OP_SHL,       "'<&s'"
    TT T_OP_SHR,       "'>&s'"
    TT T_OP_EQ,        "'=='"
    TT T_OP_NE,        "'!='"
    TT T_OP_LT,        "'<'"
    TT T_OP_LE,        "'<='"
    TT T_OP_GT,        "'>'"
    TT T_OP_GE,        "'>='"
    TT T_OP_ANDAND,    "'&&'"
    TT T_OP_OROR,      "'||'"
    TT T_OP_BANG,      "'!'"
    TT T_OP_ASSIGN,    "'<-'"
    TT T_OP_ARROW,     "'->'"
    TT T_OP_LPAREN,    "'('"
    TT T_OP_RPAREN,    "')'"
    TT T_OP_LBRACE,    "'{'"
    TT T_OP_RBRACE,    "'}'"
    TT T_OP_LBRACK,    "'['"
    TT T_OP_RBRACK,    "']'"
    TT T_OP_COMMA,     "','"
    TT T_OP_SEMI,      "';'"
    TT T_OP_COLON,     "':'"
    TT T_OP_DOT,       "'.'"
    .byte 0xFF
# precedence by token kind T_OP_PLUS(64) .. T_OP_OROR(82)
.Lexpr_prec_tab:
    .byte 9, 9, 10, 10, 10         # + - * // %
    .byte 5, 3, 4, 0               # & | ^ ~
    .byte 8, 8                     # <&s >&s
    .byte 6, 6, 7, 7, 7, 7         # == != < <= > >=
    .byte 2, 1                     # && ||
.Lexpr_cc_signed:   .byte 0xC, 0xE, 0xF, 0xD       # < <= > >=  (l le g ge)
.Lexpr_cc_unsigned: .byte 2, 6, 7, 3               # < <= > >=  (b be a ae)
.Lexpr_mov_rcx_rbx_b: .byte 0x48, 0x89, 0xD9
.Lexpr_mov_rax_rdx:   .byte 0x48, 0x89, 0xD0
.Lexpr_b_movzx_al:    .byte 0x0F, 0xB6, 0xC0
.Lexpr_pad_sub:       .byte 0x48, 0x83, 0xEC, 0x08
.Lexpr_pad_add:       .byte 0x48, 0x83, 0xC4, 0x08
# signed floor division block ; jumps to rt_trap are patched at offsets 5 and 30
.Lexpr_div_tmpl:
    .byte 0x48, 0x85, 0xDB                                      # test rbx, rbx
    .byte 0x0F, 0x84, 0, 0, 0, 0                                # jz rt_trap
    .byte 0x48, 0x83, 0xFB, 0xFF                                # cmp rbx, -1
    .byte 0x75, 0x13                                            # jne .go
    .byte 0x48, 0xB9, 0, 0, 0, 0, 0, 0, 0, 0x80                 # mov rcx, 0x8000000000000000
    .byte 0x48, 0x39, 0xC8                                      # cmp rax, rcx
    .byte 0x0F, 0x84, 0, 0, 0, 0                                # je rt_trap
    .byte 0x48, 0x99, 0x48, 0xF7, 0xFB                          # .go: cqo ; idiv rbx
    .byte 0x48, 0x85, 0xD2                                      # test rdx, rdx
    .byte 0x74, 0x0E                                            # jz .done
    .byte 0x48, 0x89, 0xD1                                      # mov rcx, rdx
    .byte 0x48, 0x31, 0xD9                                      # xor rcx, rbx
    .byte 0x79, 0x06                                            # jns .done
    .byte 0x48, 0xFF, 0xC8                                      # dec rax
    .byte 0x48, 0x01, 0xDA                                      # add rdx, rbx
.Lexpr_div_end:
.equ .Lexpr_DIV_LEN, .Lexpr_div_end - .Lexpr_div_tmpl
# unsigned division block: zero check then xor edx,edx ; div rbx
.Lexpr_udiv_tmpl:
    .byte 0x48, 0x85, 0xDB
    .byte 0x0F, 0x84, 0, 0, 0, 0
    .byte 0x31, 0xD2
    .byte 0x48, 0xF7, 0xF3
.Lexpr_udiv_end:
.equ .Lexpr_UDIV_LEN, .Lexpr_udiv_end - .Lexpr_udiv_tmpl
.bss
.balign 8
.Lexpr_nest:   .skip 8
.Lexpr_msgbuf: .skip 192
.text
