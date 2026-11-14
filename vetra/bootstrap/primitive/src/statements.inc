# =============================================================================
# statements.inc : statements and blocks (master 15.2)
#
#   $var: T x <- e;   x <- e;   s.f <- e;   $if (c) {..} [$else {..} | $else $if ...]   $while (c) {..}
#   $break;   $continue;   $ret [e];   e;
#
# Control flow (all rel32, near forms):
#   $if    : cond ; test rax,rax ; jz Lelse|Lend ; block [ ; jmp Lend ; Lelse: block|$if ] ; Lend:
#   $while : Lhead: cond ; test ; jz Lexit ; block ; jmp Lhead ; Lexit:     ($continue = jmp Lhead, patched at once)
#   $break : jmp rel32 threaded into the loop context's chain (the 4-byte field holds the CODE OFFSET of the next
#            pending site, 0 = end of chain), resolved at the loop exit.
#   $ret   : [value in RAX] jmp rel32 threaded into ST_ret_chain, resolved at the closing brace to the epilogue.
# Loop contexts: ST_loop_stack, LOOP_CTX_SIZE (24) bytes each: +0 break chain head (code offset), +8 continue target
#   (absolute code pointer), +16 unused.  Depth limit MAX_LOOP_DEPTH (64) -> ERR_BOOT_002.
# Locals: slot = ST_local_count++ (parameters are slots 0..n-1); slots are never reused (frame = total slots).
# Block scoping: the function body (with the parameters) is scope F = ST_scope (the function ordinal); every nested
#   `{ }` block (if/else/while bodies) opens a scope F | (k << 33), k = running block number of the function.  The active
#   scopes form a stack (.Lstmt_bstack, depth limit = the shared nesting limit).  Locals are inserted in the innermost
#   scope; prim_lookup_var searches the active scopes innermost first, then the globals.  A `$var` whose name is visible in ANY
#   active scope of the function is a redefinition (no shadowing); after the block ends the name is gone and sibling
#   blocks may reuse it.
# Narrowing (prim_narrow): `$var`, assignment to a local/parameter/field and `$ret` convert the value to the target type:
#   uint8 -> low 8 bits (movzx eax,al), bool -> (value != 0); other types unchanged.
# `.Lstmt_last_ret` is 1 when the most recently completed statement was a `$ret` (missing-return check, declarations).
# Local labels .Lstmt_*.
# =============================================================================
.text

# ---------------------------------------------------------------------------------------------
# prim_parse_block : the current token must be '{'.  Parses statements up to the matching '}' and consumes it
#   (see prim_parse_stmts).  Errors: missing '{', EOF before '}' -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
prim_parse_block:
    NEST_ENTER
    mov   edi, T_OP_LBRACE
    call  prim_expect
    call  prim_block_open
    call  prim_parse_stmts
    call  prim_block_close
    NEST_LEAVE
    jmp   prim_lex_next                   # consume '}'

# ---------------------------------------------------------------------------------------------
# prim_block_open : pushes a new scope id F | (++block counter << 33) on the active-scope stack.
#   Errors: stack depth >= 2000 -> ERR_BOOT_002 "nesting too deep".  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
prim_block_open:
    mov   rax, qword ptr [rip + .Lstmt_bsp]
    cmp   rax, NEST_LIMIT
    jae   prim_fail_nesting
    mov   rcx, qword ptr [rip + .Lstmt_bctr]
    inc   rcx
    mov   qword ptr [rip + .Lstmt_bctr], rcx
    shl   rcx, 33
    LDS   rdx, ST_scope
    or    rcx, rdx
    lea   rdx, [rip + .Lstmt_bstack]
    mov   qword ptr [rdx + rax*8], rcx
    inc   rax
    mov   qword ptr [rip + .Lstmt_bsp], rax
    ret

# prim_block_close : pops the innermost scope.
prim_block_close:
    dec   qword ptr [rip + .Lstmt_bsp]
    ret

# prim_fn_scopes_reset : start of a function: active stack = [F], block counter 0.  Clobbers RAX RDX.
prim_fn_scopes_reset:
    LDS   rax, ST_scope
    mov   qword ptr [rip + .Lstmt_bstack], rax
    mov   qword ptr [rip + .Lstmt_bsp], 1
    mov   qword ptr [rip + .Lstmt_bctr], 0
    ret

# ---------------------------------------------------------------------------------------------
# .Lstmt_find_active : RDI = name hash, RSI = name ptr, RDX = name len  ->  RAX = record of that name in the innermost
#   ACTIVE function scope that declares it, or 0.  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
.Lstmt_find_active:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   r12, rdi
    mov   r13, rsi
    mov   r14, rdx
    mov   rbx, qword ptr [rip + .Lstmt_bsp]
.Lstmt_fa_loop:
    test  rbx, rbx
    jz    .Lstmt_fa_none
    dec   rbx
    lea   rax, [rip + .Lstmt_bstack]
    mov   rsi, qword ptr [rax + rbx*8]
    mov   rdi, r12
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
    test  rax, rax
    jz    .Lstmt_fa_loop
    jmp   .Lstmt_fa_ret
.Lstmt_fa_none:
    xor   eax, eax
.Lstmt_fa_ret:
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# prim_lookup_var : RDI = name hash, RSI = name ptr, RDX = name len  ->  RAX = record (local/param of an active scope,
#   else a global: fn/struct/buf), or 0.  Clobbers scratch registers.
# ---------------------------------------------------------------------------------------------
prim_lookup_var:
    push  r12
    push  r13
    push  r14
    mov   r12, rdi
    mov   r13, rsi
    mov   r14, rdx
    call  .Lstmt_find_active
    test  rax, rax
    jnz   .Lstmt_lv_ret
    mov   rdi, r12
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
.Lstmt_lv_ret:
    pop   r14
    pop   r13
    pop   r12
    ret

# ---------------------------------------------------------------------------------------------
# prim_parse_stmts : parses statements until the current token is '}' (NOT consumed).  Sets .Lstmt_last_ret to 0 at entry.
#   Errors: EOF before '}' -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
prim_parse_stmts:
    mov   qword ptr [rip + .Lstmt_last_ret], 0
.Lstmt_blk_loop:
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RBRACE
    je    .Lstmt_blk_end
    test  eax, eax
    jz    .Lstmt_blk_eof
    call  prim_parse_stmt
    jmp   .Lstmt_blk_loop
.Lstmt_blk_end:
    ret
.Lstmt_blk_eof:
    SYNTAX "unexpected end of file inside a block (missing })"

# ---------------------------------------------------------------------------------------------
# prim_parse_stmt : parses one statement; afterwards .Lstmt_last_ret = (statement was $ret).
# ---------------------------------------------------------------------------------------------
prim_parse_stmt:
    push  rbx
    NEST_ENTER
    LDS   rbx, ST_tok_kind
    mov   eax, ebx
    cmp   eax, T_KW_VAR
    je    .Lstmt_s_var
    cmp   eax, T_KW_IF
    je    .Lstmt_s_if
    cmp   eax, T_KW_WHILE
    je    .Lstmt_s_while
    cmp   eax, T_KW_BREAK
    je    .Lstmt_s_break
    cmp   eax, T_KW_CONTINUE
    je    .Lstmt_s_continue
    cmp   eax, T_KW_RET
    je    .Lstmt_s_ret
    cmp   eax, T_IDENT
    je    .Lstmt_s_ident
    cmp   eax, T_KW_ELSE
    je    .Lstmt_s_else
    cmp   eax, T_KW_FN
    je    .Lstmt_s_decl
    cmp   eax, T_KW_STRUCT
    je    .Lstmt_s_decl
    cmp   eax, T_KW_BUF
    je    .Lstmt_s_decl
    cmp   eax, T_OP_LBRACE
    je    .Lstmt_s_brace
    jmp   .Lstmt_s_expr
.Lstmt_s_var:
    call  .Lstmt_var
    jmp   .Lstmt_s_done
.Lstmt_s_if:
    call  .Lstmt_if
    jmp   .Lstmt_s_done
.Lstmt_s_while:
    call  .Lstmt_while
    jmp   .Lstmt_s_done
.Lstmt_s_break:
    call  .Lstmt_break
    jmp   .Lstmt_s_done
.Lstmt_s_continue:
    call  .Lstmt_continue
    jmp   .Lstmt_s_done
.Lstmt_s_ret:
    call  .Lstmt_ret
    jmp   .Lstmt_s_done
.Lstmt_s_ident:
    call  .Lstmt_ident_stmt
    jmp   .Lstmt_s_done
.Lstmt_s_expr:
    call  .Lstmt_expr_stmt
.Lstmt_s_done:
    xor   eax, eax
    cmp   ebx, T_KW_RET
    sete  al
    mov   qword ptr [rip + .Lstmt_last_ret], rax
    NEST_LEAVE
    pop   rbx
    ret
.Lstmt_s_else:
    SYNTAX "$else without a matching $if"
.Lstmt_s_decl:
    SYNTAX "declarations are not allowed inside a function body"
.Lstmt_s_brace:
    SYNTAX "a bare block is not a statement"

# .Lstmt_expr_stmt : expression ';'   (value discarded)
.Lstmt_expr_stmt:
    call  prim_parse_expr
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_ASSIGN
    je    .Lstmt_es_notlv
    mov   edi, T_OP_SEMI
    jmp   prim_expect
.Lstmt_es_notlv:
    SYNTAX "the left side of <- must be a variable or a struct field"

# ---------------------------------------------------------------------------------------------
# .Lstmt_var : $var ':' type IDENT '<-' expr ';'.  The initializer is evaluated before the name is declared.
#   Errors: void type, redefinition (the name is visible in an active scope of the function), unknown type.
#   The initializer is narrowed to the declared type (prim_narrow); the local is inserted in the innermost active scope.
# ---------------------------------------------------------------------------------------------
.Lstmt_var:
    push  rbx
    push  r12
    push  r13
    push  r14
    call  prim_lex_next
    mov   edi, T_OP_COLON
    call  prim_expect
    call  prim_parse_type
    mov   r12, rax
    cmp   eax, TY_VOID
    je    .Lstmt_var_void
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Lstmt_var_noname
    LDS   rbx, ST_tok_value
    LDS   r13, ST_tok_ptr
    LDS   r14, ST_tok_len
    mov   rdi, rbx
    mov   rsi, r13
    mov   rdx, r14
    call  .Lstmt_find_active
    test  rax, rax
    jnz   .Lstmt_var_redef
    call  prim_lex_next
    mov   edi, T_OP_ASSIGN
    call  prim_expect
    call  prim_parse_expr
    mov   edi, r12d
    call  prim_narrow
    mov   rax, qword ptr [rip + .Lstmt_bsp]
    lea   rdx, [rip + .Lstmt_bstack]
    mov   rdx, qword ptr [rdx + rax*8 - 8]      # innermost active scope
    mov   edi, SYM_LOCAL
    mov   rsi, rbx
    mov   rcx, r13
    mov   r8, r14
    call  prim_sym_insert
    LDS   rcx, ST_local_count
    mov   qword ptr [rax + SYM_ADDR], rcx
    mov   qword ptr [rax + SYM_TYPE], r12
    inc   rcx
    STS   ST_local_count, rcx
    lea   rdi, [rcx - 1]
    call  prim_e_store_local
    mov   edi, T_OP_SEMI
    call  prim_expect
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.Lstmt_var_void:
    SYNTAX "void is not a valid variable type"
.Lstmt_var_noname:
    mov   edi, T_IDENT
    jmp   prim_expect
.Lstmt_var_redef:
    SYNTAX "redefinition of a parameter or local variable in the same function"

# ---------------------------------------------------------------------------------------------
# .Lstmt_if : $if '(' expr ')' block { $else $if '(' expr ')' block } [ $else block ]   (ITERATIVE: a long else-if chain
#   does not recurse).  Code: cond ; test ; jz Lnext ; block ; [ jmp Lend (chained) ; Lnext: ... ] ; Lend:
#   RBX = pending jz site, R12 = head of the chain of jmp-to-end sites (code offsets threaded through the rel32 fields).
# ---------------------------------------------------------------------------------------------
.Lstmt_if:
    push  rbx
    push  r12
    xor   r12d, r12d
.Lstmt_if_cond:
    call  prim_lex_next                   # consume $if
    mov   edi, T_OP_LPAREN
    call  prim_expect
    call  prim_parse_expr
    mov   edi, T_OP_RPAREN
    call  prim_expect
    call  prim_e_test_rax_rax
    mov   edi, 4
    call  prim_e_jcc_rel32
    mov   rbx, rax                      # jz site
    call  prim_parse_block
    LDS   rax, ST_tok_kind
    cmp   eax, T_KW_ELSE
    je    .Lstmt_if_else
    mov   rdi, rbx
    call  .Lstmt_patch_here
    jmp   .Lstmt_if_end
.Lstmt_if_else:
    call  prim_lex_next                   # consume $else
    call  prim_e_jmp_rel32                # jump over the else part to the end
    mov   rcx, r12
    mov   dword ptr [rax], ecx
    LDS   rdx, ST_code_base
    sub   rax, rdx
    mov   r12, rax
    mov   rdi, rbx
    call  .Lstmt_patch_here               # the failed condition lands here
    LDS   rax, ST_tok_kind
    cmp   eax, T_KW_IF
    je    .Lstmt_if_cond
    cmp   eax, T_OP_LBRACE
    jne   .Lstmt_if_bad
    call  prim_parse_block
.Lstmt_if_end:
    mov   rdi, r12
    LDS   rsi, ST_code_cur
    call  .Lstmt_resolve_chain
    pop   r12
    pop   rbx
    ret
.Lstmt_if_bad:
    SYNTAX "expected { or $if after $else"

# .Lstmt_patch_here : RDI = rel32 field -> jump to ST_code_cur.
.Lstmt_patch_here:
    LDS   rsi, ST_code_cur
    jmp   prim_patch_rel32

# ---------------------------------------------------------------------------------------------
# .Lstmt_ctx_top : -> RAX = address of the innermost loop context (ST_loop_depth must be > 0).
# ---------------------------------------------------------------------------------------------
.Lstmt_ctx_top:
    LDS   rax, ST_loop_depth
    dec   rax
    imul  rax, rax, LOOP_CTX_SIZE
    lea   rcx, [rip + STATE + ST_loop_stack]
    add   rax, rcx
    ret

# ---------------------------------------------------------------------------------------------
# .Lstmt_resolve_chain : RDI = head (code offset, 0 = empty), RSI = target (absolute code pointer).  Patches every site
#   of the chain (each rel32 field holds the offset of the next site) to jump to the target.
# ---------------------------------------------------------------------------------------------
.Lstmt_resolve_chain:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi
    mov   r12, rsi
.Lstmt_rc_loop:
    test  rbx, rbx
    jz    .Lstmt_rc_done
    LDS   r13, ST_code_base
    add   r13, rbx                      # site
    mov   ebx, dword ptr [r13]          # next offset
    mov   rdi, r13
    mov   rsi, r12
    call  prim_patch_rel32
    jmp   .Lstmt_rc_loop
.Lstmt_rc_done:
    pop   r13
    pop   r12
    pop   rbx
    ret

# .Lstmt_chain_add : RAX = rel32 site just emitted, RDI = address of the chain head variable (qword holding the code
#   offset).  Stores the old head into the field and the site's offset into the head.
.Lstmt_chain_add:
    mov   rcx, qword ptr [rdi]
    mov   dword ptr [rax], ecx
    LDS   rdx, ST_code_base
    sub   rax, rdx
    mov   qword ptr [rdi], rax
    ret

# ---------------------------------------------------------------------------------------------
# .Lstmt_while : $while '(' expr ')' block
# ---------------------------------------------------------------------------------------------
.Lstmt_while:
    push  rbx
    push  r12
    LDS   rax, ST_loop_depth
    cmp   rax, MAX_LOOP_DEPTH
    jae   .Lstmt_w_deep
    call  prim_lex_next
    LDS   rbx, ST_code_cur              # loop head
    inc   qword ptr [rip + STATE + ST_loop_depth]
    call  .Lstmt_ctx_top
    mov   qword ptr [rax], 0
    mov   qword ptr [rax + 8], rbx
    mov   qword ptr [rax + 16], 0
    mov   edi, T_OP_LPAREN
    call  prim_expect
    call  prim_parse_expr
    mov   edi, T_OP_RPAREN
    call  prim_expect
    call  prim_e_test_rax_rax
    mov   edi, 4
    call  prim_e_jcc_rel32
    mov   r12, rax                      # exit site
    call  prim_parse_block
    call  prim_e_jmp_rel32
    mov   rdi, rax
    mov   rsi, rbx
    call  prim_patch_rel32
    mov   rdi, r12
    call  .Lstmt_patch_here
    call  .Lstmt_ctx_top
    mov   rdi, qword ptr [rax]
    LDS   rsi, ST_code_cur
    call  .Lstmt_resolve_chain
    dec   qword ptr [rip + STATE + ST_loop_depth]
    pop   r12
    pop   rbx
    ret
.Lstmt_w_deep:
    FAIL  ERR_BOOT_002, "loops nested deeper than 64 levels"

# .Lstmt_break : $break ';'
.Lstmt_break:
    LDS   rax, ST_loop_depth
    test  rax, rax
    jz    .Lstmt_b_outside
    call  prim_lex_next
    mov   edi, T_OP_SEMI
    call  prim_expect
    call  prim_e_jmp_rel32
    mov   rdi, rax
    call  .Lstmt_ctx_top
    xchg  rax, rdi                      # RAX = site, RDI = ctx (= address of the break chain head, offset 0)
    jmp   .Lstmt_chain_add
.Lstmt_b_outside:
    SYNTAX "$break outside of a loop"

# .Lstmt_continue : $continue ';'
.Lstmt_continue:
    LDS   rax, ST_loop_depth
    test  rax, rax
    jz    .Lstmt_c_outside
    call  prim_lex_next
    mov   edi, T_OP_SEMI
    call  prim_expect
    call  prim_e_jmp_rel32
    mov   rdi, rax
    call  .Lstmt_ctx_top
    mov   rsi, qword ptr [rax + 8]
    jmp   prim_patch_rel32
.Lstmt_c_outside:
    SYNTAX "$continue outside of a loop"

# ---------------------------------------------------------------------------------------------
# .Lstmt_ret : $ret [expr] ';'  -> value in RAX, then jmp rel32 into the per-function epilogue chain.
#   Errors: value in a void function, missing value in a non-void function.
# ---------------------------------------------------------------------------------------------
.Lstmt_ret:
    call  prim_lex_next
    LDS   rax, ST_cur_fn
    mov   eax, dword ptr [rax + SYM_TYPE]
    LDS   rcx, ST_tok_kind
    cmp   ecx, T_OP_SEMI
    je    .Lstmt_r_novalue
    cmp   eax, TY_VOID
    je    .Lstmt_r_voidval
    call  prim_parse_expr
    LDS   rax, ST_cur_fn
    mov   edi, dword ptr [rax + SYM_TYPE]
    call  prim_narrow                     # -> uint8 / -> bool functions convert the returned value
    jmp   .Lstmt_r_semi
.Lstmt_r_novalue:
    cmp   eax, TY_VOID
    jne   .Lstmt_r_needval
.Lstmt_r_semi:
    mov   edi, T_OP_SEMI
    call  prim_expect
    call  prim_e_jmp_rel32
    lea   rdi, [rip + STATE + ST_ret_chain]
    jmp   .Lstmt_chain_add
.Lstmt_r_voidval:
    SYNTAX "a void function cannot return a value"
.Lstmt_r_needval:
    SYNTAX "a non-void function must return a value"

# ---------------------------------------------------------------------------------------------
# .Lstmt_ident_stmt : statement starting with an IDENT: assignment  x <- e ;  /  s.f <- e ;  or an expression statement.
#   Decided with a cursor snapshot (prim_lex_save / prim_lex_restore): IDENT '<-' => 1, IDENT '.' IDENT '<-' => 2, else 0.
# ---------------------------------------------------------------------------------------------
.Lstmt_ident_stmt:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    lea   rdi, [rip + .Lstmt_savebuf]
    call  prim_lex_save
    LDS   r13, ST_data_cur              # the lookahead may lex a string literal: its pool bytes are given back below
    xor   r12d, r12d
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_ASSIGN
    je    .Lstmt_is_m1
    cmp   eax, T_OP_DOT
    jne   .Lstmt_is_restore
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Lstmt_is_restore
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_ASSIGN
    jne   .Lstmt_is_restore
    mov   r12d, 2
    jmp   .Lstmt_is_restore
.Lstmt_is_m1:
    mov   r12d, 1
.Lstmt_is_restore:
    lea   rdi, [rip + .Lstmt_savebuf]
    call  prim_lex_restore
    STS   ST_data_cur, r13
    test  r12d, r12d
    jnz   .Lstmt_is_assign
    call  .Lstmt_expr_stmt
    jmp   .Lstmt_is_ret
.Lstmt_is_assign:
    LDS   rbx, ST_tok_value             # variable name
    LDS   r13, ST_tok_ptr
    LDS   r14, ST_tok_len
    mov   rdi, rbx
    mov   rsi, r13
    mov   rdx, r14
    call  prim_lookup_var
    test  rax, rax
    jz    .Lstmt_is_unknown
    mov   r15, rax                      # variable record
    mov   rcx, qword ptr [r15 + SYM_KIND]
    cmp   rcx, SYM_LOCAL
    je    .Lstmt_is_isvar
    cmp   rcx, SYM_PARAM
    jne   .Lstmt_is_notvar
.Lstmt_is_isvar:
    call  prim_lex_next                   # consume the IDENT
    cmp   r12d, 2
    je    .Lstmt_is_field
    mov   edi, T_OP_ASSIGN
    call  prim_expect
    call  prim_parse_expr
    mov   edi, dword ptr [r15 + SYM_TYPE]
    call  prim_narrow
    mov   rdi, qword ptr [r15 + SYM_ADDR]
    call  prim_e_store_local
    mov   edi, T_OP_SEMI
    call  prim_expect
    jmp   .Lstmt_is_ret
.Lstmt_is_field:                          # s '.' f '<-' expr ';'
    mov   rdi, qword ptr [r15 + SYM_TYPE]
    call  prim_unpack_type
    cmp   eax, TY_STRUCT
    jne   .Lstmt_is_nonstruct
    mov   r14, rdx                      # struct record
    call  prim_lex_next                   # consume '.'
    LDS   rsi, ST_tok_value
    LDS   rdx, ST_tok_ptr
    LDS   rcx, ST_tok_len
    mov   rdi, r14
    call  prim_struct_find_field
    test  rax, rax
    jz    .Lstmt_is_nofield
    mov   r14, rax                      # field record
    call  prim_lex_next                   # consume the field name
    mov   edi, T_OP_ASSIGN
    call  prim_expect
    call  prim_parse_expr
    mov   edi, dword ptr [r14 + SYM_TYPE]
    call  prim_narrow
    lea   rsi, [rip + .Lstmt_b_mov_rcx_rax]
    mov   ecx, 3
    call  prim_emit_bytes
    mov   rdi, qword ptr [r15 + SYM_ADDR]
    call  prim_e_load_local
    mov   rdi, qword ptr [r14 + SYM_ADDR]
    shr   rdi, 3
    call  prim_e_store_field
    mov   edi, T_OP_SEMI
    call  prim_expect
.Lstmt_is_ret:
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.Lstmt_is_unknown:
    SYNTAX "unknown name"
.Lstmt_is_notvar:
    SYNTAX "the left side of <- must be a variable or a struct field"
.Lstmt_is_nonstruct:
    SYNTAX "field assignment on a value that is not a struct"
.Lstmt_is_nofield:
    SYNTAX "unknown struct field"

.section .rodata
.Lstmt_b_mov_rcx_rax: .byte 0x48, 0x89, 0xC1
.bss
.balign 16
.Lstmt_bsp:      .skip 8
.Lstmt_bctr:     .skip 8
.Lstmt_bstack:   .skip NEST_LIMIT * 8
.Lstmt_last_ret: .skip 8
.Lstmt_savebuf:  .skip 128
.text
