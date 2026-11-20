# =============================================================================
# declarations.inc : program, declaration pre-scan, types, $struct, $buf and $fn declarations 
#
# prim_parse_program (the only entry the pipeline calls): prim_emit_runtime_prelude once, then the declaration PRE-SCAN,
# then the main pass over the declarations until T_EOF.
#
# Pre-scan (prim_prescan): a token-only walk over the whole file, run twice, rewinding the lexer with prim_lex_save /
#   prim_lex_restore and giving back the string literals the lexer appended (ST_data_cur is restored after each pass).
#   Pass B also registers every `$buf` (name, size, bss offset = running ST_bss_size aligned to 16, in declaration order, so
#   offsets are identical to the in-order case; SYM_NPARAM bit 0 of a buf = defined by the main pass), hence a function may
#   use a buffer declared later in the file.
#   Pass A registers every `$struct` name (SYM_STRUCT); pass B registers the field layouts of the structs
#   (prim_struct_add_field) and the signature of every `$fn` (SYM_FN, SYM_ADDR = -1, SYM_NPARAM, SYM_TYPE = packed return
#   type, SYM_SIZE bit 1 = signature known).  Function bodies are skipped by brace matching.  The pre-scan is lenient:
#   it never reports a grammar error (it just stops registering the declaration it cannot read); the main pass reports
#   all errors in file order.  Consequences: structs may be used before their definition and may refer to each other
#   (every field is an 8-byte slot, a struct-typed field is pointer sized), `$fn` parameters may name later structs,
#   calls to later-defined functions know their real arity and result type.
# Main pass: finds the pre-registered records and fills in bodies and offsets.  SYM_SIZE bit 0 of a function / bit 0 of
#   SYM_TYPE of a struct = "defined by the main pass": a second definition is the redefinition error.  The definition
#   must agree with the pre-scan (parameter count, return type); a disagreement is an internal-error diagnostic.
# Function names live in a private name pool (.Ldecl_pool, 1 MiB): the string literal of `$fn:"name"` is copied there and
#   given back to the data region (D15: no function name text in the output rodata).
# Per function: scope id F = ++ST_fn_count; slots 0..n-1 = parameters (spilled, and narrowed for uint8/bool parameters,
#   in the prologue), then locals; frame size patched at the closing brace; the $ret chain is resolved to the single
#   epilogue, which is `leave ; ret` for a non-void function and `xor eax,eax ; leave ; ret` for a void one (void
#   functions, main included, return 0).
# Unsupported Language-1 constructs: the lexer rejects unknown $-keywords and dunders; here unsupported TYPES
#   (float32, int32, generic `T<...>` ...) report "unsupported Language-1 ..." and any unexpected top-level token is
#   reported as such.
# Local labels .Ldecl_*.
# =============================================================================
.text

.equ POOL_SIZE, (1 << 20)

# ---------------------------------------------------------------------------------------------
# prim_parse_program : no inputs; parses the whole token stream (see the file header).  Returns when T_EOF is reached.
# ---------------------------------------------------------------------------------------------
prim_parse_program:
    call  prim_emit_runtime_prelude
    call  prim_prescan
    call  prim_lex_next                   # load the first token
.Ldecl_top:
    LDS   rax, ST_tok_kind
    test  eax, eax
    jz    .Ldecl_top_done
    cmp   eax, T_KW_STRUCT
    je    .Ldecl_top_struct
    cmp   eax, T_KW_BUF
    je    .Ldecl_top_buf
    cmp   eax, T_KW_FN
    je    .Ldecl_top_fn
    SYNTAX "expected a declaration ($struct, $buf or $fn) at the top level"
.Ldecl_top_struct:
    call  .Ldecl_struct
    jmp   .Ldecl_top
.Ldecl_top_buf:
    call  .Ldecl_buf
    jmp   .Ldecl_top
.Ldecl_top_fn:
    call  .Ldecl_fn
    jmp   .Ldecl_top
.Ldecl_top_done:
    ret

# ---------------------------------------------------------------------------------------------
# prim_prescan : declaration pre-scan (see the file header).  Leaves the lexer exactly as it was found (before the first
#   token) and ST_data_cur unchanged.  Errors: only lexical errors and ERR_BOOT_002 (symbol table / name pool full).
# ---------------------------------------------------------------------------------------------
prim_prescan:
    push  rbx
    push  r12
    lea   rdi, [rip + .Ldecl_savebuf]
    call  prim_lex_save
    LDS   r12, ST_data_cur
    xor   ebx, ebx                      # pass 0 = A (struct names), 1 = B (layouts, signatures)
.Ldecl_ps_pass:
    call  prim_lex_next
    mov   edi, ebx
    call  .Ldecl_ps_scan
    lea   rdi, [rip + .Ldecl_savebuf]
    call  prim_lex_restore
    STS   ST_data_cur, r12
    inc   ebx
    cmp   ebx, 2
    jb    .Ldecl_ps_pass
    pop   r12
    pop   rbx
    ret

# .Ldecl_ps_scan : EDI = pass; walks the tokens to EOF.  Declarations are only recognized at brace depth 0.
.Ldecl_ps_scan:
    push  rbx
    push  r12
    push  r13
    mov   r12d, edi
    xor   r13d, r13d                    # brace depth
.Ldecl_ps_loop:
    LDS   rax, ST_tok_kind
    test  eax, eax
    jz    .Ldecl_ps_done
    test  r13, r13
    jnz   .Ldecl_ps_generic
    cmp   eax, T_KW_STRUCT
    je    .Ldecl_ps_dostruct
    cmp   eax, T_KW_FN
    je    .Ldecl_ps_dofn
    cmp   eax, T_KW_BUF
    je    .Ldecl_ps_dobuf
.Ldecl_ps_generic:
    cmp   eax, T_OP_LBRACE
    jne   .Ldecl_ps_g1
    inc   r13
    jmp   .Ldecl_ps_adv
.Ldecl_ps_g1:
    cmp   eax, T_OP_RBRACE
    jne   .Ldecl_ps_adv
    test  r13, r13
    jz    .Ldecl_ps_adv
    dec   r13
.Ldecl_ps_adv:
    call  prim_lex_next
    jmp   .Ldecl_ps_loop
.Ldecl_ps_dostruct:
    mov   edi, r12d
    call  .Ldecl_ps_struct
    mov   r13, rax
    jmp   .Ldecl_ps_loop
.Ldecl_ps_dofn:
    mov   edi, r12d
    call  .Ldecl_ps_fn
    mov   r13, rax
    jmp   .Ldecl_ps_loop
.Ldecl_ps_dobuf:
    mov   edi, r12d
    call  .Ldecl_ps_buf
    mov   r13, rax
    jmp   .Ldecl_ps_loop
.Ldecl_ps_done:
    pop   r13
    pop   r12
    pop   rbx
    ret

# .Ldecl_ps_struct : EDI = pass; current token = $struct.  Pass A registers the name; pass B registers the fields.
#   -> RAX = brace depth after the handled tokens (1 = inside the body, the caller skips to the matching `}`).
.Ldecl_ps_struct:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   ebx, edi
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_COLON
    jne   .Ldecl_pss_c
    call  prim_lex_next
.Ldecl_pss_c:
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_pss_ret0
    LDS   r12, ST_tok_value
    LDS   r13, ST_tok_ptr
    LDS   r14, ST_tok_len
    mov   rdi, r13
    mov   rsi, r14
    call  .Ldecl_is_typename
    test  eax, eax
    jz    .Ldecl_pss_ok
    xor   r15d, r15d                    # reserved type name: register nothing (the main pass reports it)
    jmp   .Ldecl_pss_skip
.Ldecl_pss_ok:
    mov   rdi, r12
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
    mov   r15, rax
    test  ebx, ebx
    jnz   .Ldecl_pss_b
    test  r15, r15                      # pass A
    jnz   .Ldecl_pss_skip
    mov   edi, SYM_STRUCT
    mov   rsi, r12
    xor   edx, edx
    mov   rcx, r13
    mov   r8, r14
    call  prim_sym_insert
    jmp   .Ldecl_pss_skip
.Ldecl_pss_b:
    test  r15, r15
    jz    .Ldecl_pss_skip
    cmp   qword ptr [r15 + SYM_KIND], SYM_STRUCT
    je    .Ldecl_pss_skip
    xor   r15d, r15d
.Ldecl_pss_skip:
    call  prim_lex_next                   # past the name
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_LBRACE
    jne   .Ldecl_pss_ret0
    call  prim_lex_next                   # past `{`
    test  ebx, ebx
    jz    .Ldecl_pss_ret1
    test  r15, r15
    jz    .Ldecl_pss_ret1
.Ldecl_pss_field:
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RBRACE
    je    .Ldecl_pss_close
    call  .Ldecl_lenient_type
    test  rax, rax
    jz    .Ldecl_pss_ret1
    mov   rbx, rax
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_pss_ret1
    mov   rdi, r15
    LDS   rsi, ST_tok_value
    LDS   rdx, ST_tok_ptr
    LDS   rcx, ST_tok_len
    call  prim_struct_add_field
    test  rax, rax
    jz    .Ldecl_pss_ret1                 # duplicate field: the main pass reports it
    mov   qword ptr [rax + SYM_TYPE], rbx
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_SEMI
    jne   .Ldecl_pss_ret1
    call  prim_lex_next
    jmp   .Ldecl_pss_field
.Ldecl_pss_close:
    call  prim_lex_next
.Ldecl_pss_ret0:
    xor   eax, eax
    jmp   .Ldecl_pss_out
.Ldecl_pss_ret1:
    mov   eax, 1
.Ldecl_pss_out:
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# .Ldecl_ps_buf : EDI = pass; current token = $buf.  Pass B registers `$buf[uint8:N] name;` (lenient: anything unusual
#   leaves the declaration to the main pass).  -> RAX = 0.
.Ldecl_ps_buf:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   ebx, edi
    call  prim_lex_next
    test  ebx, ebx
    jz    .Ldecl_psb_ret
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_LBRACK
    jne   .Ldecl_psb_ret
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_psb_ret
    lea   rdi, [rip + .Ldecl_s_uint8]
    LDS   rsi, ST_tok_ptr
    LDS   rdx, ST_tok_len
    call  prim_str_is
    test  eax, eax
    jz    .Ldecl_psb_ret
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_COLON
    jne   .Ldecl_psb_ret
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_INT
    jne   .Ldecl_psb_ret
    LDS   r12, ST_tok_value             # N
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RBRACK
    jne   .Ldecl_psb_ret
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_psb_ret
    LDS   rbx, ST_tok_value
    LDS   r13, ST_tok_ptr
    LDS   r14, ST_tok_len
    mov   rdi, r13
    mov   rsi, r14
    call  .Ldecl_is_typename
    test  eax, eax
    jnz   .Ldecl_psb_ret
    mov   rdi, rbx
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
    test  rax, rax
    jnz   .Ldecl_psb_ret                  # duplicate: the main pass reports it
    test  r12, r12
    jz    .Ldecl_psb_ret
    mov   rax, 0xFFFFFFFF
    cmp   r12, rax
    ja    .Ldecl_psb_ret
    LDS   rcx, ST_bss_size
    add   rcx, 15
    and   rcx, -16
    lea   rdx, [rcx + r12]
    cmp   rdx, rax
    ja    .Ldecl_psb_ret                  # too big: the main pass reports it
    push  rcx
    push  rdx
    mov   edi, SYM_BUF
    mov   rsi, rbx
    xor   edx, edx
    mov   rcx, r13
    mov   r8, r14
    call  prim_sym_insert
    pop   rdx
    pop   rcx
    mov   qword ptr [rax + SYM_ADDR], rcx
    mov   qword ptr [rax + SYM_SIZE], r12
    mov   qword ptr [rax + SYM_TYPE], TY_PTR
    mov   qword ptr [rax + SYM_NPARAM], 0
    STS   ST_bss_size, rdx
.Ldecl_psb_ret:
    xor   eax, eax
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .Ldecl_is_typename : RDI = name pointer, RSI = length  ->  EAX = 1 if the name is a builtin type name
#   (int64 uint64 uint8 bool ptr void): such names cannot be declared as struct / buf / function.
# ---------------------------------------------------------------------------------------------
.Ldecl_is_typename:
    push  rbx
    push  r12
    push  r13
    mov   r12, rdi
    mov   r13, rsi
    lea   rbx, [rip + .Ldecl_types]
.Ldecl_itn_loop:
    cmp   byte ptr [rbx], 0xFF
    je    .Ldecl_itn_no
    lea   rdi, [rbx + 1]
    mov   rsi, r12
    mov   rdx, r13
    call  prim_str_is
    test  eax, eax
    jnz   .Ldecl_itn_ret
    lea   rdi, [rbx + 1]
    call  prim_strlen
    lea   rbx, [rbx + rax + 2]
    jmp   .Ldecl_itn_loop
.Ldecl_itn_no:
    xor   eax, eax
.Ldecl_itn_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# .Ldecl_ps_fn : EDI = pass; current token = $fn.  Pass B registers the signature (name, parameter count, return type).
#   -> RAX = 0 (the body, if any, is skipped by the caller's brace matching).
.Ldecl_ps_fn:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   ebx, edi
    call  prim_lex_next
    test  ebx, ebx
    jz    .Ldecl_psf_ret
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_COLON
    jne   .Ldecl_psf_c
    call  prim_lex_next
.Ldecl_psf_c:
    LDS   rax, ST_tok_kind
    cmp   eax, T_STR
    jne   .Ldecl_psf_ret
    LDS   r12, ST_tok_ptr
    LDS   r13, ST_tok_len
    mov   rdi, r12
    mov   rsi, r13
    call  .Ldecl_valid_fname
    test  eax, eax
    jz    .Ldecl_psf_ret
    mov   rdi, r12
    mov   rsi, r13
    call  .Ldecl_is_typename
    test  eax, eax
    jnz   .Ldecl_psf_ret                  # reserved type name: the main pass reports it
    mov   rdi, r12
    mov   rsi, r13
    call  .Ldecl_pool_add
    mov   r12, rax                      # stable name pointer
    mov   rdi, r12
    mov   rsi, r13
    call  prim_fnv1a64
    mov   r14, rax                      # hash
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_LPAREN
    jne   .Ldecl_psf_ret
    call  prim_lex_next
    xor   r15d, r15d                    # parameter count
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RPAREN
    jne   .Ldecl_psf_param
    call  prim_lex_next
    jmp   .Ldecl_psf_rettype
.Ldecl_psf_param:
    call  .Ldecl_lenient_type
    test  rax, rax
    jz    .Ldecl_psf_ret
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_psf_ret
    call  prim_lex_next
    inc   r15d
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_COMMA
    jne   .Ldecl_psf_close
    call  prim_lex_next
    jmp   .Ldecl_psf_param
.Ldecl_psf_close:
    cmp   eax, T_OP_RPAREN
    jne   .Ldecl_psf_ret
    call  prim_lex_next
.Ldecl_psf_rettype:
    mov   edi, TY_VOID
    xor   esi, esi
    call  prim_pack_type
    mov   rbx, rax
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_ARROW
    jne   .Ldecl_psf_brace
    call  prim_lex_next
    call  .Ldecl_lenient_type
    test  rax, rax
    jz    .Ldecl_psf_ret
    mov   rbx, rax
.Ldecl_psf_brace:
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_LBRACE
    jne   .Ldecl_psf_ret
    mov   rdi, r14
    xor   esi, esi
    mov   rdx, r12
    mov   rcx, r13
    call  prim_sym_find
    test  rax, rax
    jnz   .Ldecl_psf_ret                  # already registered (a second definition is the main pass's error)
    mov   edi, SYM_FN
    mov   rsi, r14
    xor   edx, edx
    mov   rcx, r12
    mov   r8, r13
    call  prim_sym_insert
    mov   qword ptr [rax + SYM_ADDR], -1
    mov   qword ptr [rax + SYM_NPARAM], r15
    mov   qword ptr [rax + SYM_TYPE], rbx
    mov   qword ptr [rax + SYM_SIZE], 2
.Ldecl_psf_ret:
    xor   eax, eax
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .Ldecl_lenient_type : pre-scan type reader.  If the current token is an IDENT it is consumed and the result is its type
#   word, or 0 when the name is not a type (unknown, never an error here).  Not an IDENT: nothing consumed, RAX = 0.
# ---------------------------------------------------------------------------------------------
.Ldecl_lenient_type:
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_lt_no
    push  rbx
    push  r12
    push  r13
    LDS   rbx, ST_tok_value
    LDS   r12, ST_tok_ptr
    LDS   r13, ST_tok_len
    call  prim_lex_next
    mov   rdi, rbx
    mov   rsi, r12
    mov   rdx, r13
    call  .Ldecl_resolve_type
    pop   r13
    pop   r12
    pop   rbx
    ret
.Ldecl_lt_no:
    xor   eax, eax
    ret

# ---------------------------------------------------------------------------------------------
# .Ldecl_resolve_type : RDI = name hash, RSI = name ptr, RDX = name len  ->  RAX = type word of the builtin type or the
#   declared struct of that name, or 0 when there is none.
# ---------------------------------------------------------------------------------------------
.Ldecl_resolve_type:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi
    mov   r12, rsi
    mov   r13, rdx
    lea   r8, [rip + .Ldecl_types]
.Ldecl_rt_loop:
    cmp   byte ptr [r8], 0xFF
    je    .Ldecl_rt_struct
    lea   rdi, [r8 + 1]
    mov   rsi, r12
    mov   rdx, r13
    push  r8
    call  prim_str_is
    pop   r8
    test  eax, eax
    jnz   .Ldecl_rt_hit
    lea   rdi, [r8 + 1]
    push  r8
    call  prim_strlen
    pop   r8
    lea   r8, [r8 + rax + 2]
    jmp   .Ldecl_rt_loop
.Ldecl_rt_hit:
    movzx edi, byte ptr [r8]
    xor   esi, esi
    call  prim_pack_type
    jmp   .Ldecl_rt_ret
.Ldecl_rt_struct:
    mov   rdi, rbx
    xor   esi, esi
    mov   rdx, r12
    mov   rcx, r13
    call  prim_sym_find
    test  rax, rax
    jz    .Ldecl_rt_ret
    cmp   qword ptr [rax + SYM_KIND], SYM_STRUCT
    jne   .Ldecl_rt_none
    mov   rsi, rax
    mov   edi, TY_STRUCT
    call  prim_pack_type
    jmp   .Ldecl_rt_ret
.Ldecl_rt_none:
    xor   eax, eax
.Ldecl_rt_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .Ldecl_pool_add : RDI = pointer, RSI = length  ->  RAX = pointer to a NUL-terminated copy in the name pool.
#   Errors: pool full -> ERR_BOOT_002.
# ---------------------------------------------------------------------------------------------
.Ldecl_pool_add:
    mov   rax, qword ptr [rip + .Ldecl_poolcur]
    lea   rdx, [rax + rsi + 1]
    cmp   rdx, POOL_SIZE
    ja    .Ldecl_pool_full
    mov   qword ptr [rip + .Ldecl_poolcur], rdx
    lea   rcx, [rip + .Ldecl_pool]
    add   rax, rcx
    xor   edx, edx
.Ldecl_pool_cp:
    cmp   rdx, rsi
    jae   .Ldecl_pool_end
    movzx ecx, byte ptr [rdi + rdx]
    mov   byte ptr [rax + rdx], cl
    inc   rdx
    jmp   .Ldecl_pool_cp
.Ldecl_pool_end:
    mov   byte ptr [rax + rdx], 0
    ret
.Ldecl_pool_full:
    FAIL  ERR_BOOT_002, "function name pool full (fixed 1 MiB; split the program)"

# ---------------------------------------------------------------------------------------------
# prim_parse_type : the current token must be a type name; consumes it  ->  RAX = type word (see expressions), including
#   TY_VOID.  Struct names may be declared anywhere in the file (pre-scan).  Errors: unsupported scalar type names,
#   generic arguments, unknown type -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
prim_parse_type:
    push  rbx
    push  r12
    push  r13
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_ty_noident
    LDS   rbx, ST_tok_value
    LDS   r12, ST_tok_ptr
    LDS   r13, ST_tok_len
    mov   rdi, rbx
    mov   rsi, r12
    mov   rdx, r13
    call  .Ldecl_resolve_type
    test  rax, rax
    jz    .Ldecl_ty_unknown
    push  rax
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_LT
    je    .Ldecl_ty_generic
    pop   rax
    pop   r13
    pop   r12
    pop   rbx
    ret
.Ldecl_ty_generic:
    SYNTAX "unsupported Language-1 construct: generic type arguments"
.Ldecl_ty_noident:
    mov   edi, T_IDENT
    jmp   prim_expect
.Ldecl_ty_unknown:
    call  prim_lex_peek
    cmp   eax, T_OP_LT
    je    .Ldecl_ty_generic_u
    lea   r8, [rip + .Ldecl_unsup_types]
.Ldecl_ty_ul:
    cmp   byte ptr [r8], 0
    je    .Ldecl_ty_unk_plain
    mov   rdi, r8
    mov   rsi, r12
    mov   rdx, r13
    push  r8
    call  prim_str_is
    pop   r8
    test  eax, eax
    jnz   .Ldecl_ty_unsup
    mov   rdi, r8
    push  r8
    call  prim_strlen
    pop   r8
    lea   r8, [r8 + rax + 1]
    jmp   .Ldecl_ty_ul
.Ldecl_ty_unsup:
    lea   rdi, [rip + .Ldecl_s_unsup_type]
    mov   rsi, r12
    mov   rdx, r13
    mov   ecx, ERR_BOOT_001
    xor   r8d, r8d
    jmp   .Lexpr_fail_name
.Ldecl_ty_generic_u:
    SYNTAX "unsupported Language-1 construct: generic type arguments"
.Ldecl_ty_unk_plain:
    SYNTAX "unknown type name"

# ---------------------------------------------------------------------------------------------
# .Ldecl_struct : $struct ':' IDENT '{' { type IDENT ';' } '}'   (POD, 8-byte fields, offset = 8 x index)
#   The struct record and its fields normally exist already (pre-scan); the main pass validates the syntax and the types,
#   marks the struct defined and checks that field k has offset 8*k (a repeated name finds the earlier field => error).
#   Errors: name declared by something else / defined twice, duplicate field, void field type, unknown field type.
# ---------------------------------------------------------------------------------------------
.Ldecl_struct:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    call  prim_lex_next
    mov   edi, T_OP_COLON
    call  prim_expect
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_st_noname
    LDS   rdi, ST_tok_ptr
    LDS   rsi, ST_tok_len
    call  .Ldecl_is_typename
    test  eax, eax
    jnz   .Ldecl_reserved
    LDS   rdi, ST_tok_value
    xor   esi, esi
    LDS   rdx, ST_tok_ptr
    LDS   rcx, ST_tok_len
    call  prim_sym_find
    test  rax, rax
    jnz   .Ldecl_st_have
    mov   edi, SYM_STRUCT               # (not pre-registered: robustness)
    LDS   rsi, ST_tok_value
    xor   edx, edx
    LDS   rcx, ST_tok_ptr
    LDS   r8, ST_tok_len
    call  prim_sym_insert
    jmp   .Ldecl_st_mark
.Ldecl_st_have:
    cmp   qword ptr [rax + SYM_KIND], SYM_STRUCT
    jne   .Ldecl_st_dup
    test  byte ptr [rax + SYM_TYPE], 3
    jnz   .Ldecl_st_dup
.Ldecl_st_mark:
    or    qword ptr [rax + SYM_TYPE], 1
    mov   r15, rax
    xor   r14d, r14d                    # field index
    call  prim_lex_next
    mov   edi, T_OP_LBRACE
    call  prim_expect
.Ldecl_st_loop:
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RBRACE
    je    .Ldecl_st_end
    call  prim_parse_type
    mov   r12, rax
    cmp   eax, TY_VOID
    je    .Ldecl_st_void
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_st_noname
    mov   rdi, r15
    LDS   rsi, ST_tok_value
    LDS   rdx, ST_tok_ptr
    LDS   rcx, ST_tok_len
    call  prim_struct_find_field
    test  rax, rax
    jnz   .Ldecl_st_known
    mov   rdi, r15
    LDS   rsi, ST_tok_value
    LDS   rdx, ST_tok_ptr
    LDS   rcx, ST_tok_len
    call  prim_struct_add_field
    test  rax, rax
    jz    .Ldecl_st_dupfield
.Ldecl_st_known:
    lea   rcx, [r14*8]
    cmp   qword ptr [rax + SYM_ADDR], rcx
    jne   .Ldecl_st_dupfield
    mov   qword ptr [rax + SYM_TYPE], r12
    inc   r14
    call  prim_lex_next
    mov   edi, T_OP_SEMI
    call  prim_expect
    jmp   .Ldecl_st_loop
.Ldecl_st_end:
    call  prim_lex_next
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.Ldecl_st_noname:
    mov   edi, T_IDENT
    jmp   prim_expect
.Ldecl_reserved:
    SYNTAX "name is a reserved type name"
.Ldecl_st_dup:
    SYNTAX "name is already declared"
.Ldecl_st_dupfield:
    SYNTAX "duplicate struct field"
.Ldecl_st_void:
    SYNTAX "void is not a valid field type"

# ---------------------------------------------------------------------------------------------
# .Ldecl_buf : $buf '[' uint8 ':' INT ']' IDENT ';'.  Offset = ST_bss_size aligned to 16; ST_bss_size = offset + N.
#   Errors: element type is not uint8, size 0, name already declared, total bss >= 2^32 (ERR_BOOT_002).
# ---------------------------------------------------------------------------------------------
.Ldecl_buf:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   qword ptr [rip + .Ldecl_bf_noreg], 0
    call  prim_lex_next
    mov   edi, T_OP_LBRACK
    call  prim_expect
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_bf_badelem
    lea   rdi, [rip + .Ldecl_s_uint8]
    LDS   rsi, ST_tok_ptr
    LDS   rdx, ST_tok_len
    call  prim_str_is
    test  eax, eax
    jz    .Ldecl_bf_badelem
    call  prim_lex_next
    mov   edi, T_OP_COLON
    call  prim_expect
    LDS   rax, ST_tok_kind
    cmp   eax, T_INT
    jne   .Ldecl_bf_noint
    LDS   r12, ST_tok_value             # N
    call  prim_lex_next
    mov   edi, T_OP_RBRACK
    call  prim_expect
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_bf_noname
    LDS   rbx, ST_tok_value
    LDS   r13, ST_tok_ptr
    LDS   r14, ST_tok_len
    mov   rdi, r13
    mov   rsi, r14
    call  .Ldecl_is_typename
    test  eax, eax
    jnz   .Ldecl_reserved
    mov   rdi, rbx
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  prim_sym_find
    test  rax, rax
    jnz   .Ldecl_bf_exists
.Ldecl_bf_checked:
    test  r12, r12
    jz    .Ldecl_bf_zero
    mov   rax, 0xFFFFFFFF
    cmp   r12, rax
    ja    .Ldecl_bf_big
    LDS   rcx, ST_bss_size
    add   rcx, 15
    and   rcx, -16
    lea   rdx, [rcx + r12]
    cmp   rdx, rax
    ja    .Ldecl_bf_big
    push  rcx
    push  rdx
    cmp   qword ptr [rip + .Ldecl_bf_noreg], 0
    jne   .Ldecl_bf_skipins               # the name belongs to a function/struct declared later: it reports the clash
    mov   edi, SYM_BUF
    mov   rsi, rbx
    xor   edx, edx
    mov   rcx, r13
    mov   r8, r14
    call  prim_sym_insert
    jmp   .Ldecl_bf_ins_done
.Ldecl_bf_skipins:
    lea   rax, [rip + .Ldecl_bf_dummy]
.Ldecl_bf_ins_done:
    pop   rdx
    pop   rcx
    mov   qword ptr [rax + SYM_ADDR], rcx
    mov   qword ptr [rax + SYM_SIZE], r12
    mov   qword ptr [rax + SYM_TYPE], TY_PTR
    mov   qword ptr [rax + SYM_NPARAM], 1
    STS   ST_bss_size, rdx
    call  prim_lex_next
    mov   edi, T_OP_SEMI
    call  prim_expect
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.Ldecl_bf_exists:
    mov   rcx, qword ptr [rax + SYM_KIND]
    cmp   rcx, SYM_BUF
    jne   .Ldecl_bf_ex_fn
    test  byte ptr [rax + SYM_NPARAM], 1    # registered by the pre-scan, defined here now (offset already assigned)
    jnz   .Ldecl_bf_dup
    cmp   qword ptr [rax + SYM_SIZE], r12
    jne   .Ldecl_bf_mismatch
    or    qword ptr [rax + SYM_NPARAM], 1
    call  prim_lex_next
    mov   edi, T_OP_SEMI
    call  prim_expect
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.Ldecl_bf_mismatch:
    SYNTAX "internal error: buffer differs from the declaration pre-scan"
.Ldecl_bf_ex_fn:                          # a pre-registered, not yet defined fn/struct is a LATER declaration
    cmp   rcx, SYM_FN
    jne   .Ldecl_bf_ex_st
    test  byte ptr [rax + SYM_SIZE], 5
    jnz   .Ldecl_bf_dup
    or    qword ptr [rax + SYM_SIZE], 4
    jmp   .Ldecl_bf_mark
.Ldecl_bf_ex_st:
    cmp   rcx, SYM_STRUCT
    jne   .Ldecl_bf_dup
    test  byte ptr [rax + SYM_TYPE], 3
    jnz   .Ldecl_bf_dup
    or    qword ptr [rax + SYM_TYPE], 2
.Ldecl_bf_mark:
    mov   qword ptr [rip + .Ldecl_bf_noreg], 1
    jmp   .Ldecl_bf_checked
.Ldecl_bf_noint:
    mov   edi, T_INT
    jmp   prim_expect
.Ldecl_bf_noname:
    mov   edi, T_IDENT
    jmp   prim_expect
.Ldecl_bf_badelem:
    SYNTAX "buffer element type must be uint8"
.Ldecl_bf_dup:
    SYNTAX "name is already declared"
.Ldecl_bf_zero:
    SYNTAX "buffer size must be at least 1"
.Ldecl_bf_big:
    FAIL  ERR_BOOT_002, "total $buf size exceeds 4 GiB"

# ---------------------------------------------------------------------------------------------
# .Ldecl_valid_fname : RDI = pointer, RSI = length  ->  EAX = 1 if the string is a valid function name:
#   identifier [A-Za-z_][A-Za-z0-9_]{0,59}, not of the dunder form __x__.
# ---------------------------------------------------------------------------------------------
.Ldecl_valid_fname:
    test  rsi, rsi
    jz    .Ldecl_vf_bad
    cmp   rsi, MAX_IDENT
    ja    .Ldecl_vf_bad
    xor   ecx, ecx
.Ldecl_vf_loop:
    cmp   rcx, rsi
    jae   .Ldecl_vf_dunder
    movzx eax, byte ptr [rdi + rcx]
    cmp   eax, 0x5F
    je    .Ldecl_vf_ok
    mov   edx, eax
    or    edx, 0x20
    sub   edx, 0x61
    cmp   edx, 25
    jbe   .Ldecl_vf_ok
    test  rcx, rcx
    jz    .Ldecl_vf_bad
    sub   eax, 0x30
    cmp   eax, 9
    ja    .Ldecl_vf_bad
.Ldecl_vf_ok:
    inc   rcx
    jmp   .Ldecl_vf_loop
.Ldecl_vf_dunder:
    cmp   rsi, 5
    jb    .Ldecl_vf_good
    cmp   word ptr [rdi], 0x5F5F
    jne   .Ldecl_vf_good
    cmp   word ptr [rdi + rsi - 2], 0x5F5F
    jne   .Ldecl_vf_good
    cmp   byte ptr [rdi + 2], 0x5F
    je    .Ldecl_vf_good
.Ldecl_vf_bad:
    xor   eax, eax
    ret
.Ldecl_vf_good:
    mov   eax, 1
    ret

# ---------------------------------------------------------------------------------------------
# .Ldecl_fn : $fn ':' STRING '(' [params] ')' [ '->' type ] block
#   Registers: RBX = name hash, R12 = stable name pointer (name pool; only used when the function was not
#   pre-registered), R13 = name len, R14 = parameter count, R15 = function record.  Stack: [rsp] = return type word.
#   Errors: invalid name, intrinsic name, redefinition, parameter errors (more than 6, void, duplicate), a definition that
#   disagrees with the pre-scan (internal error), missing return in a non-void function, any body error.
# ---------------------------------------------------------------------------------------------
.Ldecl_fn:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    push  rax                           # return type slot
    call  prim_lex_next
    mov   edi, T_OP_COLON
    call  prim_expect
    LDS   rax, ST_tok_kind
    cmp   eax, T_STR
    jne   .Ldecl_fn_nostr
    LDS   r12, ST_tok_ptr
    LDS   r13, ST_tok_len
    mov   rdi, r12
    mov   rsi, r13
    call  .Ldecl_valid_fname
    test  eax, eax
    jz    .Ldecl_fn_badname
    mov   rdi, r12
    mov   rsi, r13
    call  prim_intrinsic_lookup
    test  eax, eax
    jnz   .Ldecl_fn_intr
    mov   rdi, r12
    mov   rsi, r13
    call  .Ldecl_is_typename
    test  eax, eax
    jnz   .Ldecl_reserved
    mov   rdi, r12
    mov   rsi, r13
    call  prim_fnv1a64
    mov   rbx, rax
    mov   rdi, rbx                      # pre-registered record?
    xor   esi, esi
    mov   rdx, r12
    mov   rcx, r13
    call  prim_sym_find
    mov   r15, rax
    test  rax, rax
    jz    .Ldecl_fn_copy
    cmp   qword ptr [rax + SYM_KIND], SYM_FN
    je    .Ldecl_fn_named
.Ldecl_fn_copy:
    mov   rdi, r12                      # (no function record of that name yet: keep a stable copy of the name)
    mov   rsi, r13
    call  .Ldecl_pool_add
    mov   r12, rax
.Ldecl_fn_named:
    LDS   rax, ST_data_cur              # D15: the name literal was the last string appended -> give its bytes back
    LDS   rcx, ST_tok_ptr
    lea   rdx, [rcx + r13 + 1]
    cmp   rax, rdx
    jne   .Ldecl_fn_keep
    STS   ST_data_cur, rcx
.Ldecl_fn_keep:
    call  prim_lex_next
    # ---- new function scope
    LDS   rax, ST_fn_count
    inc   rax
    STS   ST_fn_count, rax
    STS   ST_scope, rax
    xor   eax, eax
    STS   ST_local_count, rax
    STS   ST_ret_chain, rax
    STS   ST_push_depth, rax
    STS   ST_loop_depth, rax
    call  prim_fn_scopes_reset
    mov   edi, T_OP_LPAREN
    call  prim_expect
    xor   r14d, r14d
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_RPAREN
    je    .Ldecl_fn_params_done
.Ldecl_fn_param:
    cmp   r14d, MAX_PARAMS
    jae   .Ldecl_fn_manyparams
    call  prim_parse_type
    lea   rcx, [rip + .Ldecl_ptypes]
    mov   qword ptr [rcx + r14*8], rax
    cmp   eax, TY_VOID
    je    .Ldecl_fn_voidparam
    LDS   rax, ST_tok_kind
    cmp   eax, T_IDENT
    jne   .Ldecl_fn_noparamname
    LDS   rdi, ST_tok_value
    LDS   rsi, ST_tok_ptr
    LDS   rdx, ST_tok_len
    call  .Lstmt_find_active
    test  rax, rax
    jnz   .Ldecl_fn_dupparam
    mov   edi, SYM_PARAM
    LDS   rsi, ST_tok_value
    LDS   rdx, ST_scope
    LDS   rcx, ST_tok_ptr
    LDS   r8, ST_tok_len
    call  prim_sym_insert
    mov   qword ptr [rax + SYM_ADDR], r14
    lea   rcx, [rip + .Ldecl_ptypes]
    mov   rcx, qword ptr [rcx + r14*8]
    mov   qword ptr [rax + SYM_TYPE], rcx
    inc   r14d
    call  prim_lex_next
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_COMMA
    jne   .Ldecl_fn_params_done
    call  prim_lex_next
    jmp   .Ldecl_fn_param
.Ldecl_fn_params_done:
    mov   edi, T_OP_RPAREN
    call  prim_expect
    mov   edi, TY_VOID
    xor   esi, esi
    call  prim_pack_type
    mov   qword ptr [rsp], rax
    LDS   rax, ST_tok_kind
    cmp   eax, T_OP_ARROW
    jne   .Ldecl_fn_lookup
    call  prim_lex_next
    call  prim_parse_type
    mov   qword ptr [rsp], rax
.Ldecl_fn_lookup:
    test  r15, r15
    jnz   .Ldecl_fn_exists
    mov   edi, SYM_FN                   # not pre-registered (cannot happen after a successful pre-scan): create it
    mov   rsi, rbx
    xor   edx, edx
    mov   rcx, r12
    mov   r8, r13
    call  prim_sym_insert
    mov   qword ptr [rax + SYM_NPARAM], r14
    mov   rcx, qword ptr [rsp]
    mov   qword ptr [rax + SYM_TYPE], rcx
    mov   qword ptr [rax + SYM_ADDR], -1
    mov   r15, rax
    jmp   .Ldecl_fn_have
.Ldecl_fn_exists:
    mov   rax, r15
    cmp   qword ptr [rax + SYM_KIND], SYM_FN
    je    .Ldecl_fn_isfn
    cmp   qword ptr [rax + SYM_KIND], SYM_STRUCT
    jne   .Ldecl_fn_clash
    test  byte ptr [rax + SYM_TYPE], 1
    jnz   .Ldecl_fn_clash                 # the struct came first: this function is the clash
    or    qword ptr [rax + SYM_TYPE], 2 # a struct of that name comes LATER: it will report the clash
    xor   r15d, r15d
    jmp   .Ldecl_fn_lookup
.Ldecl_fn_isfn:
    test  byte ptr [rax + SYM_SIZE], 4
    jnz   .Ldecl_fn_clash                 # an earlier $buf took the name
    test  byte ptr [rax + SYM_SIZE], 1
    jnz   .Ldecl_fn_twice
    cmp   qword ptr [rax + SYM_NPARAM], r14
    jne   .Ldecl_fn_mismatch
    mov   rcx, qword ptr [rsp]
    cmp   qword ptr [rax + SYM_TYPE], rcx
    jne   .Ldecl_fn_mismatch
.Ldecl_fn_have:
    mov   qword ptr [r15 + SYM_SIZE], 3
    LDS   rax, ST_code_cur
    LDS   rcx, ST_code_base
    sub   rax, rcx
    mov   qword ptr [r15 + SYM_ADDR], rax
    STS   ST_cur_fn, r15
    mov   rdi, r15
    call  prim_sym_index_of
    mov   rdi, rax
    LDS   rsi, ST_code_cur
    call  prim_fix_resolve_label          # earlier forward calls now reach this entry
    call  prim_e_prologue
    xor   ebx, ebx
.Ldecl_fn_spill:
    cmp   ebx, r14d
    jae   .Ldecl_fn_spilled
    mov   edi, ebx
    mov   esi, ebx
    call  prim_e_spill_param
    lea   rcx, [rip + .Ldecl_ptypes]
    mov   edi, dword ptr [rcx + rbx*8]  # uint8 / bool parameters are converted by the callee
    cmp   edi, TY_UINT8
    je    .Ldecl_fn_narrow
    cmp   edi, TY_BOOL
    jne   .Ldecl_fn_nextp
.Ldecl_fn_narrow:
    push  rdi
    mov   edi, ebx
    call  prim_e_load_local
    pop   rdi
    call  prim_narrow
    mov   edi, ebx
    call  prim_e_store_local
.Ldecl_fn_nextp:
    inc   ebx
    jmp   .Ldecl_fn_spill
.Ldecl_fn_spilled:
    STS   ST_local_count, r14
    mov   edi, T_OP_LBRACE
    call  prim_expect
    call  prim_parse_stmts
    mov   rax, qword ptr [r15 + SYM_TYPE]
    cmp   eax, TY_VOID
    je    .Ldecl_fn_close
    cmp   qword ptr [rip + .Lstmt_last_ret], 0
    je    .Ldecl_fn_noret
.Ldecl_fn_close:
    LDS   rdi, ST_local_count
    call  prim_frame_patch
    LDS   rdi, ST_ret_chain
    LDS   rsi, ST_code_cur
    call  .Lstmt_resolve_chain
    mov   rax, qword ptr [r15 + SYM_TYPE]
    cmp   eax, TY_VOID
    jne   .Ldecl_fn_epi
    lea   rsi, [rip + .Ldecl_b_xor_eax]   # void functions return 0
    mov   ecx, 2
    call  prim_emit_bytes
.Ldecl_fn_epi:
    call  prim_e_epilogue_ret
    mov   rdi, r15
    call  prim_note_fn_defined
    xor   eax, eax
    STS   ST_scope, rax
    STS   ST_cur_fn, rax
    STS   ST_local_count, rax
    STS   ST_ret_chain, rax
    mov   qword ptr [rip + .Lstmt_bsp], 0
    call  prim_lex_next                   # consume '}'
    pop   rax
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.Ldecl_fn_nostr:
    mov   edi, T_STR
    jmp   prim_expect
.Ldecl_fn_badname:
    SYNTAX "function name is not a valid identifier"
.Ldecl_fn_intr:
    SYNTAX "function name is reserved for an intrinsic"
.Ldecl_fn_manyparams:
    SYNTAX "more than 6 parameters"
.Ldecl_fn_voidparam:
    SYNTAX "void is not a valid parameter type"
.Ldecl_fn_noparamname:
    mov   edi, T_IDENT
    jmp   prim_expect
.Ldecl_fn_dupparam:
    SYNTAX "redefinition of a parameter or local variable in the same function"
.Ldecl_fn_clash:
    SYNTAX "function name is already declared as something else"
.Ldecl_fn_twice:
    SYNTAX "function is defined twice"
.Ldecl_fn_mismatch:
    SYNTAX "internal error: function signature differs from the declaration pre-scan"
.Ldecl_fn_noret:
    SYNTAX "missing return at the end of a non-void function"

.section .rodata
.Ldecl_s_uint8:      .asciz "uint8"
.Ldecl_s_unsup_type: .asciz "unsupported Language-1 type: "
.Ldecl_b_xor_eax:    .byte 0x31, 0xC0               # xor eax, eax
# type names: .byte TY_* ; .asciz name ; terminated by 0xFF
.Ldecl_types:
    .byte TY_INT64
    .asciz "int64"
    .byte TY_UINT64
    .asciz "uint64"
    .byte TY_UINT8
    .asciz "uint8"
    .byte TY_BOOL
    .asciz "bool"
    .byte TY_PTR
    .asciz "ptr"
    .byte TY_VOID
    .asciz "void"
    .byte 0xFF
# Language-1 scalar types that Vetra-0 does not have (for the diagnostic only)
.Ldecl_unsup_types:
    .asciz "float32"
    .asciz "float64"
    .asciz "float"
    .asciz "int8"
    .asciz "int16"
    .asciz "int32"
    .asciz "uint16"
    .asciz "uint32"
    .asciz "string"
    .byte 0
.bss
.balign 16
.Ldecl_bf_noreg: .skip 8
.Ldecl_bf_dummy: .skip SYM_SIZEOF
.Ldecl_poolcur:  .skip 8
.Ldecl_savebuf:  .skip 128
.Ldecl_ptypes:   .skip 8 * MAX_PARAMS
.Ldecl_pool:     .skip POOL_SIZE
.text
