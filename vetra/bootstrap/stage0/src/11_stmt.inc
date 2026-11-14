# =============================================================================
# 11_stmt.inc : statements and blocks (plan 5.6, 8.1, 8.3; master 15.2)
#
#   $var: T x <- e;   x <- e;   s.f <- e;   $if (c) {..} [$else {..} | $else $if ...]   $while (c) {..}
#   $break;   $continue;   $ret [e];   e;
#
# Control flow (all rel32, near forms):
#   $if    : cond ; test rax,rax ; jz Lelse|Lend ; block [ ; jmp Lend ; Lelse: block|$if ] ; Lend:
#   $while : Lhead: cond ; test ; jz Lexit ; block ; jmp Lhead ; Lexit:     ($continue = jmp Lhead, patched at once)
#   $break : jmp rel32 threaded into the loop context's chain (the 4-byte field holds the CODE OFFSET of the next
#            pending site, 0 = end of chain), resolved at the loop exit.
#   $ret   : [value in RAX] jmp rel32 threaded into S0_ret_chain, resolved at the closing brace to the epilogue.
# Loop contexts: S0_loop_stack, LOOP_CTX_SIZE (24) bytes each: +0 break chain head (code offset), +8 continue target
#   (absolute code pointer), +16 unused.  Depth limit MAX_LOOP_DEPTH (64) -> ERR_BOOT_002.
# Locals: slot = S0_local_count++ (parameters are slots 0..n-1); slots are never reused (frame = total slots).
# Block scoping: the function body (with the parameters) is scope F = S0_scope (the function ordinal); every nested
#   `{ }` block (if/else/while bodies) opens a scope F | (k << 33), k = running block number of the function.  The active
#   scopes form a stack (.L11_bstack, depth limit = the shared nesting limit 2000).  Locals are inserted in the innermost
#   scope; s0_lookup_var searches the active scopes innermost first, then the globals.  A `$var` whose name is visible in ANY
#   active scope of the function is a redefinition (no shadowing); after the block ends the name is gone and sibling
#   blocks may reuse it.
# Narrowing (s0_narrow): `$var`, assignment to a local/parameter/field and `$ret` convert the value to the target type:
#   uint8 -> low 8 bits (movzx eax,al), bool -> (value != 0); other types unchanged.
# `.L11_last_ret` is 1 when the most recently completed statement was a `$ret` (missing-return check, 12_decl).
# Local labels .L11_*.
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# s0_parse_block : the current token must be '{'.  Parses statements up to the matching '}' and consumes it
#   (see s0_parse_stmts).  Errors: missing '{', EOF before '}' -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
s0_parse_block:
    NEST_ENTER
    mov   edi, T_OP_LBRACE
    call  s0_expect
    call  s0_block_open
    call  s0_parse_stmts
    call  s0_block_close
    NEST_LEAVE
    jmp   s0_lex_next                   # consume '}'

# ---------------------------------------------------------------------------------------------
# s0_block_open : pushes a new scope id F | (++block counter << 33) on the active-scope stack.
#   Errors: stack depth >= 2000 -> ERR_BOOT_002 "nesting too deep".  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
s0_block_open:
    mov   rax, qword ptr [rip + .L11_bsp]
    cmp   rax, NEST_LIMIT
    jae   s0_fail_nesting
    mov   rcx, qword ptr [rip + .L11_bctr]
    inc   rcx
    mov   qword ptr [rip + .L11_bctr], rcx
    shl   rcx, 33
    LDS   rdx, S0_scope
    or    rcx, rdx
    lea   rdx, [rip + .L11_bstack]
    mov   qword ptr [rdx + rax*8], rcx
    inc   rax
    mov   qword ptr [rip + .L11_bsp], rax
    ret

# s0_block_close : pops the innermost scope.
s0_block_close:
    dec   qword ptr [rip + .L11_bsp]
    ret

# s0_fn_scopes_reset : start of a function: active stack = [F], block counter 0.  Clobbers RAX RDX.
s0_fn_scopes_reset:
    LDS   rax, S0_scope
    mov   qword ptr [rip + .L11_bstack], rax
    mov   qword ptr [rip + .L11_bsp], 1
    mov   qword ptr [rip + .L11_bctr], 0
    ret

# ---------------------------------------------------------------------------------------------
# .L11_find_active : RDI = name hash, RSI = name ptr, RDX = name len  ->  RAX = record of that name in the innermost
#   ACTIVE function scope that declares it, or 0.  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
.L11_find_active:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   r12, rdi
    mov   r13, rsi
    mov   r14, rdx
    mov   rbx, qword ptr [rip + .L11_bsp]
.L11_fa_loop:
    test  rbx, rbx
    jz    .L11_fa_none
    dec   rbx
    lea   rax, [rip + .L11_bstack]
    mov   rsi, qword ptr [rax + rbx*8]
    mov   rdi, r12
    mov   rdx, r13
    mov   rcx, r14
    call  s0_sym_find
    test  rax, rax
    jz    .L11_fa_loop
    jmp   .L11_fa_ret
.L11_fa_none:
    xor   eax, eax
.L11_fa_ret:
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# s0_lookup_var : RDI = name hash, RSI = name ptr, RDX = name len  ->  RAX = record (local/param of an active scope,
#   else a global: fn/struct/buf), or 0.  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
s0_lookup_var:
    push  r12
    push  r13
    push  r14
    mov   r12, rdi
    mov   r13, rsi
    mov   r14, rdx
    call  .L11_find_active
    test  rax, rax
    jnz   .L11_lv_ret
    mov   rdi, r12
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  s0_sym_find
.L11_lv_ret:
    pop   r14
    pop   r13
    pop   r12
    ret

# ---------------------------------------------------------------------------------------------
# s0_parse_stmts : parses statements until the current token is '}' (NOT consumed).  Sets .L11_last_ret to 0 at entry.
#   Errors: EOF before '}' -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
s0_parse_stmts:
    mov   qword ptr [rip + .L11_last_ret], 0
.L11_blk_loop:
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RBRACE
    je    .L11_blk_end
    test  eax, eax
    jz    .L11_blk_eof
    call  s0_parse_stmt
    jmp   .L11_blk_loop
.L11_blk_end:
    ret
.L11_blk_eof:
    SYNTAX "unexpected end of file inside a block (missing })"

# ---------------------------------------------------------------------------------------------
# s0_parse_stmt : parses one statement; afterwards .L11_last_ret = (statement was $ret).
# ---------------------------------------------------------------------------------------------
s0_parse_stmt:
    push  rbx
    NEST_ENTER
    LDS   rbx, S0_tok_kind
    mov   eax, ebx
    cmp   eax, T_KW_VAR
    je    .L11_s_var
    cmp   eax, T_KW_IF
    je    .L11_s_if
    cmp   eax, T_KW_WHILE
    je    .L11_s_while
    cmp   eax, T_KW_BREAK
    je    .L11_s_break
    cmp   eax, T_KW_CONTINUE
    je    .L11_s_continue
    cmp   eax, T_KW_RET
    je    .L11_s_ret
    cmp   eax, T_IDENT
    je    .L11_s_ident
    cmp   eax, T_KW_ELSE
    je    .L11_s_else
    cmp   eax, T_KW_FN
    je    .L11_s_decl
    cmp   eax, T_KW_STRUCT
    je    .L11_s_decl
    cmp   eax, T_KW_BUF
    je    .L11_s_decl
    cmp   eax, T_OP_LBRACE
    je    .L11_s_brace
    jmp   .L11_s_expr
.L11_s_var:
    call  .L11_var
    jmp   .L11_s_done
.L11_s_if:
    call  .L11_if
    jmp   .L11_s_done
.L11_s_while:
    call  .L11_while
    jmp   .L11_s_done
.L11_s_break:
    call  .L11_break
    jmp   .L11_s_done
.L11_s_continue:
    call  .L11_continue
    jmp   .L11_s_done
.L11_s_ret:
    call  .L11_ret
    jmp   .L11_s_done
.L11_s_ident:
    call  .L11_ident_stmt
    jmp   .L11_s_done
.L11_s_expr:
    call  .L11_expr_stmt
.L11_s_done:
    xor   eax, eax
    cmp   ebx, T_KW_RET
    sete  al
    mov   qword ptr [rip + .L11_last_ret], rax
    NEST_LEAVE
    pop   rbx
    ret
.L11_s_else:
    SYNTAX "$else without a matching $if"
.L11_s_decl:
    SYNTAX "declarations are not allowed inside a function body"
.L11_s_brace:
    SYNTAX "a bare block is not a statement"

# .L11_expr_stmt : expression ';'   (value discarded)
.L11_expr_stmt:
    call  s0_parse_expr
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_ASSIGN
    je    .L11_es_notlv
    mov   edi, T_OP_SEMI
    jmp   s0_expect
.L11_es_notlv:
    SYNTAX "the left side of <- must be a variable or a struct field"

# ---------------------------------------------------------------------------------------------
# .L11_var : $var ':' type IDENT '<-' expr ';'.  The initializer is evaluated before the name is declared.
#   Errors: void type, redefinition (the name is visible in an active scope of the function), unknown type.
#   The initializer is narrowed to the declared type (s0_narrow); the local is inserted in the innermost active scope.
# ---------------------------------------------------------------------------------------------
.L11_var:
    push  rbx
    push  r12
    push  r13
    push  r14
    call  s0_lex_next
    mov   edi, T_OP_COLON
    call  s0_expect
    call  s0_parse_type
    mov   r12, rax
    cmp   eax, TY_VOID
    je    .L11_var_void
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L11_var_noname
    LDS   rbx, S0_tok_value
    LDS   r13, S0_tok_ptr
    LDS   r14, S0_tok_len
    mov   rdi, rbx
    mov   rsi, r13
    mov   rdx, r14
    call  .L11_find_active
    test  rax, rax
    jnz   .L11_var_redef
    call  s0_lex_next
    mov   edi, T_OP_ASSIGN
    call  s0_expect
    call  s0_parse_expr
    mov   edi, r12d
    call  s0_narrow
    mov   rax, qword ptr [rip + .L11_bsp]
    lea   rdx, [rip + .L11_bstack]
    mov   rdx, qword ptr [rdx + rax*8 - 8]      # innermost active scope
    mov   edi, SYM_LOCAL
    mov   rsi, rbx
    mov   rcx, r13
    mov   r8, r14
    call  s0_sym_insert
    LDS   rcx, S0_local_count
    mov   qword ptr [rax + SYM_ADDR], rcx
    mov   qword ptr [rax + SYM_TYPE], r12
    inc   rcx
    STS   S0_local_count, rcx
    lea   rdi, [rcx - 1]
    call  s0_e_store_local
    mov   edi, T_OP_SEMI
    call  s0_expect
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.L11_var_void:
    SYNTAX "void is not a valid variable type"
.L11_var_noname:
    mov   edi, T_IDENT
    jmp   s0_expect
.L11_var_redef:
    SYNTAX "redefinition of a parameter or local variable in the same function"

# ---------------------------------------------------------------------------------------------
# .L11_if : $if '(' expr ')' block { $else $if '(' expr ')' block } [ $else block ]   (ITERATIVE: a long else-if chain
#   does not recurse).  Code: cond ; test ; jz Lnext ; block ; [ jmp Lend (chained) ; Lnext: ... ] ; Lend:
#   RBX = pending jz site, R12 = head of the chain of jmp-to-end sites (code offsets threaded through the rel32 fields).
# ---------------------------------------------------------------------------------------------
.L11_if:
    push  rbx
    push  r12
    xor   r12d, r12d
.L11_if_cond:
    call  s0_lex_next                   # consume $if
    mov   edi, T_OP_LPAREN
    call  s0_expect
    call  s0_parse_expr
    mov   edi, T_OP_RPAREN
    call  s0_expect
    call  s0_e_test_rax_rax
    mov   edi, 4
    call  s0_e_jcc_rel32
    mov   rbx, rax                      # jz site
    call  s0_parse_block
    LDS   rax, S0_tok_kind
    cmp   eax, T_KW_ELSE
    je    .L11_if_else
    mov   rdi, rbx
    call  .L11_patch_here
    jmp   .L11_if_end
.L11_if_else:
    call  s0_lex_next                   # consume $else
    call  s0_e_jmp_rel32                # jump over the else part to the end
    mov   rcx, r12
    mov   dword ptr [rax], ecx
    LDS   rdx, S0_code_base
    sub   rax, rdx
    mov   r12, rax
    mov   rdi, rbx
    call  .L11_patch_here               # the failed condition lands here
    LDS   rax, S0_tok_kind
    cmp   eax, T_KW_IF
    je    .L11_if_cond
    cmp   eax, T_OP_LBRACE
    jne   .L11_if_bad
    call  s0_parse_block
.L11_if_end:
    mov   rdi, r12
    LDS   rsi, S0_code_cur
    call  .L11_resolve_chain
    pop   r12
    pop   rbx
    ret
.L11_if_bad:
    SYNTAX "expected { or $if after $else"

# .L11_patch_here : RDI = rel32 field -> jump to S0_code_cur.
.L11_patch_here:
    LDS   rsi, S0_code_cur
    jmp   s0_patch_rel32

# ---------------------------------------------------------------------------------------------
# .L11_ctx_top : -> RAX = address of the innermost loop context (S0_loop_depth must be > 0).
# ---------------------------------------------------------------------------------------------
.L11_ctx_top:
    LDS   rax, S0_loop_depth
    dec   rax
    imul  rax, rax, LOOP_CTX_SIZE
    lea   rcx, [rip + S0 + S0_loop_stack]
    add   rax, rcx
    ret

# ---------------------------------------------------------------------------------------------
# .L11_resolve_chain : RDI = head (code offset, 0 = empty), RSI = target (absolute code pointer).  Patches every site
#   of the chain (each rel32 field holds the offset of the next site) to jump to the target.
# ---------------------------------------------------------------------------------------------
.L11_resolve_chain:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi
    mov   r12, rsi
.L11_rc_loop:
    test  rbx, rbx
    jz    .L11_rc_done
    LDS   r13, S0_code_base
    add   r13, rbx                      # site
    mov   ebx, dword ptr [r13]          # next offset
    mov   rdi, r13
    mov   rsi, r12
    call  s0_patch_rel32
    jmp   .L11_rc_loop
.L11_rc_done:
    pop   r13
    pop   r12
    pop   rbx
    ret

# .L11_chain_add : RAX = rel32 site just emitted, RDI = address of the chain head variable (qword holding the code
#   offset).  Stores the old head into the field and the site's offset into the head.
.L11_chain_add:
    mov   rcx, qword ptr [rdi]
    mov   dword ptr [rax], ecx
    LDS   rdx, S0_code_base
    sub   rax, rdx
    mov   qword ptr [rdi], rax
    ret

# ---------------------------------------------------------------------------------------------
# .L11_while : $while '(' expr ')' block
# ---------------------------------------------------------------------------------------------
.L11_while:
    push  rbx
    push  r12
    LDS   rax, S0_loop_depth
    cmp   rax, MAX_LOOP_DEPTH
    jae   .L11_w_deep
    call  s0_lex_next
    LDS   rbx, S0_code_cur              # loop head
    inc   qword ptr [rip + S0 + S0_loop_depth]
    call  .L11_ctx_top
    mov   qword ptr [rax], 0
    mov   qword ptr [rax + 8], rbx
    mov   qword ptr [rax + 16], 0
    mov   edi, T_OP_LPAREN
    call  s0_expect
    call  s0_parse_expr
    mov   edi, T_OP_RPAREN
    call  s0_expect
    call  s0_e_test_rax_rax
    mov   edi, 4
    call  s0_e_jcc_rel32
    mov   r12, rax                      # exit site
    call  s0_parse_block
    call  s0_e_jmp_rel32
    mov   rdi, rax
    mov   rsi, rbx
    call  s0_patch_rel32
    mov   rdi, r12
    call  .L11_patch_here
    call  .L11_ctx_top
    mov   rdi, qword ptr [rax]
    LDS   rsi, S0_code_cur
    call  .L11_resolve_chain
    dec   qword ptr [rip + S0 + S0_loop_depth]
    pop   r12
    pop   rbx
    ret
.L11_w_deep:
    FAIL  ERR_BOOT_002, "loops nested deeper than 64 levels"

# .L11_break : $break ';'
.L11_break:
    LDS   rax, S0_loop_depth
    test  rax, rax
    jz    .L11_b_outside
    call  s0_lex_next
    mov   edi, T_OP_SEMI
    call  s0_expect
    call  s0_e_jmp_rel32
    mov   rdi, rax
    call  .L11_ctx_top
    xchg  rax, rdi                      # RAX = site, RDI = ctx (= address of the break chain head, offset 0)
    jmp   .L11_chain_add
.L11_b_outside:
    SYNTAX "$break outside of a loop"

# .L11_continue : $continue ';'
.L11_continue:
    LDS   rax, S0_loop_depth
    test  rax, rax
    jz    .L11_c_outside
    call  s0_lex_next
    mov   edi, T_OP_SEMI
    call  s0_expect
    call  s0_e_jmp_rel32
    mov   rdi, rax
    call  .L11_ctx_top
    mov   rsi, qword ptr [rax + 8]
    jmp   s0_patch_rel32
.L11_c_outside:
    SYNTAX "$continue outside of a loop"

# ---------------------------------------------------------------------------------------------
# .L11_ret : $ret [expr] ';'  -> value in RAX, then jmp rel32 into the per-function epilogue chain.
#   Errors: value in a void function, missing value in a non-void function.
# ---------------------------------------------------------------------------------------------
.L11_ret:
    call  s0_lex_next
    LDS   rax, S0_cur_fn
    mov   eax, dword ptr [rax + SYM_TYPE]
    LDS   rcx, S0_tok_kind
    cmp   ecx, T_OP_SEMI
    je    .L11_r_novalue
    cmp   eax, TY_VOID
    je    .L11_r_voidval
    call  s0_parse_expr
    LDS   rax, S0_cur_fn
    mov   edi, dword ptr [rax + SYM_TYPE]
    call  s0_narrow                     # -> uint8 / -> bool functions convert the returned value
    jmp   .L11_r_semi
.L11_r_novalue:
    cmp   eax, TY_VOID
    jne   .L11_r_needval
.L11_r_semi:
    mov   edi, T_OP_SEMI
    call  s0_expect
    call  s0_e_jmp_rel32
    lea   rdi, [rip + S0 + S0_ret_chain]
    jmp   .L11_chain_add
.L11_r_voidval:
    SYNTAX "a void function cannot return a value"
.L11_r_needval:
    SYNTAX "a non-void function must return a value"

# ---------------------------------------------------------------------------------------------
# .L11_ident_stmt : statement starting with an IDENT: assignment  x <- e ;  /  s.f <- e ;  or an expression statement.
#   Decided with a cursor snapshot (s0_lex_save / s0_lex_restore): IDENT '<-' => 1, IDENT '.' IDENT '<-' => 2, else 0.
# ---------------------------------------------------------------------------------------------
.L11_ident_stmt:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    lea   rdi, [rip + .L11_savebuf]
    call  s0_lex_save
    LDS   r13, S0_data_cur              # the lookahead may lex a string literal: its pool bytes are given back below
    xor   r12d, r12d
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_ASSIGN
    je    .L11_is_m1
    cmp   eax, T_OP_DOT
    jne   .L11_is_restore
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L11_is_restore
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_ASSIGN
    jne   .L11_is_restore
    mov   r12d, 2
    jmp   .L11_is_restore
.L11_is_m1:
    mov   r12d, 1
.L11_is_restore:
    lea   rdi, [rip + .L11_savebuf]
    call  s0_lex_restore
    STS   S0_data_cur, r13
    test  r12d, r12d
    jnz   .L11_is_assign
    call  .L11_expr_stmt
    jmp   .L11_is_ret
.L11_is_assign:
    LDS   rbx, S0_tok_value             # variable name
    LDS   r13, S0_tok_ptr
    LDS   r14, S0_tok_len
    mov   rdi, rbx
    mov   rsi, r13
    mov   rdx, r14
    call  s0_lookup_var
    test  rax, rax
    jz    .L11_is_unknown
    mov   r15, rax                      # variable record
    mov   rcx, qword ptr [r15 + SYM_KIND]
    cmp   rcx, SYM_LOCAL
    je    .L11_is_isvar
    cmp   rcx, SYM_PARAM
    jne   .L11_is_notvar
.L11_is_isvar:
    call  s0_lex_next                   # consume the IDENT
    cmp   r12d, 2
    je    .L11_is_field
    mov   edi, T_OP_ASSIGN
    call  s0_expect
    call  s0_parse_expr
    mov   edi, dword ptr [r15 + SYM_TYPE]
    call  s0_narrow
    mov   rdi, qword ptr [r15 + SYM_ADDR]
    call  s0_e_store_local
    mov   edi, T_OP_SEMI
    call  s0_expect
    jmp   .L11_is_ret
.L11_is_field:                          # s '.' f '<-' expr ';'
    mov   rdi, qword ptr [r15 + SYM_TYPE]
    call  s0_unpack_type
    cmp   eax, TY_STRUCT
    jne   .L11_is_nonstruct
    mov   r14, rdx                      # struct record
    call  s0_lex_next                   # consume '.'
    LDS   rsi, S0_tok_value
    LDS   rdx, S0_tok_ptr
    LDS   rcx, S0_tok_len
    mov   rdi, r14
    call  s0_struct_find_field
    test  rax, rax
    jz    .L11_is_nofield
    mov   r14, rax                      # field record
    call  s0_lex_next                   # consume the field name
    mov   edi, T_OP_ASSIGN
    call  s0_expect
    call  s0_parse_expr
    mov   edi, dword ptr [r14 + SYM_TYPE]
    call  s0_narrow
    lea   rsi, [rip + .L11_b_mov_rcx_rax]
    mov   ecx, 3
    call  s0_emit_bytes
    mov   rdi, qword ptr [r15 + SYM_ADDR]
    call  s0_e_load_local
    mov   rdi, qword ptr [r14 + SYM_ADDR]
    shr   rdi, 3
    call  s0_e_store_field
    mov   edi, T_OP_SEMI
    call  s0_expect
.L11_is_ret:
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.L11_is_unknown:
    SYNTAX "unknown name"
.L11_is_notvar:
    SYNTAX "the left side of <- must be a variable or a struct field"
.L11_is_nonstruct:
    SYNTAX "field assignment on a value that is not a struct"
.L11_is_nofield:
    SYNTAX "unknown struct field"

.section .rodata
.L11_b_mov_rcx_rax: .byte 0x48, 0x89, 0xC1
.bss
.balign 16
.L11_bsp:      .skip 8
.L11_bctr:     .skip 8
.L11_bstack:   .skip NEST_LIMIT * 8
.L11_last_ret: .skip 8
.L11_savebuf:  .skip 128
.text
