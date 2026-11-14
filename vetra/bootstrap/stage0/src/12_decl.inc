# =============================================================================
# 12_decl.inc : program, declaration pre-scan, types, $struct, $buf and $fn declarations (plan 5.6, 8.1, 8.2, 8.6)
#
# s0_parse_program (the only entry the pipeline calls): s0_emit_runtime_prelude once, then the declaration PRE-SCAN,
# then the main pass over the declarations until T_EOF.
#
# Pre-scan (s0_prescan): a token-only walk over the whole file, run twice, rewinding the lexer with s0_lex_save /
#   s0_lex_restore and giving back the string literals the lexer appended (S0_data_cur is restored after each pass).
#   Pass B also registers every `$buf` (name, size, bss offset = running S0_bss_size aligned to 16, in declaration order, so
#   offsets are identical to the in-order case; SYM_NPARAM bit 0 of a buf = defined by the main pass), hence a function may
#   use a buffer declared later in the file.
#   Pass A registers every `$struct` name (SYM_STRUCT); pass B registers the field layouts of the structs
#   (s0_struct_add_field) and the signature of every `$fn` (SYM_FN, SYM_ADDR = -1, SYM_NPARAM, SYM_TYPE = packed return
#   type, SYM_SIZE bit 1 = signature known).  Function bodies are skipped by brace matching.  The pre-scan is lenient:
#   it never reports a grammar error (it just stops registering the declaration it cannot read); the main pass reports
#   all errors in file order.  Consequences: structs may be used before their definition and may refer to each other
#   (every field is an 8-byte slot, a struct-typed field is pointer sized), `$fn` parameters may name later structs,
#   calls to later-defined functions know their real arity and result type.
# Main pass: finds the pre-registered records and fills in bodies and offsets.  SYM_SIZE bit 0 of a function / bit 0 of
#   SYM_TYPE of a struct = "defined by the main pass": a second definition is the redefinition error.  The definition
#   must agree with the pre-scan (parameter count, return type); a disagreement is an internal-error diagnostic.
# Function names live in a private name pool (.L12_pool, 1 MiB): the string literal of `$fn:"name"` is copied there and
#   given back to the data region (D15: no function name text in the output rodata).
# Per function: scope id F = ++S0_fn_count; slots 0..n-1 = parameters (spilled, and narrowed for uint8/bool parameters,
#   in the prologue), then locals; frame size patched at the closing brace; the $ret chain is resolved to the single
#   epilogue, which is `leave ; ret` for a non-void function and `xor eax,eax ; leave ; ret` for a void one (void
#   functions, main included, return 0).
# Unsupported Language-1 constructs: the lexer rejects unknown $-keywords and dunders; here unsupported TYPES
#   (float32, int32, generic `T<...>` ...) report "unsupported Language-1 ..." and any unexpected top-level token is
#   reported as such.
# Local labels .L12_*.
# =============================================================================
.text

.equ POOL_SIZE, (1 << 20)

# ---------------------------------------------------------------------------------------------
# s0_parse_program : no inputs; parses the whole token stream (see the file header).  Returns when T_EOF is reached.
# ---------------------------------------------------------------------------------------------
s0_parse_program:
    call  s0_emit_runtime_prelude
    call  s0_prescan
    call  s0_lex_next                   # load the first token
.L12_top:
    LDS   rax, S0_tok_kind
    test  eax, eax
    jz    .L12_top_done
    cmp   eax, T_KW_STRUCT
    je    .L12_top_struct
    cmp   eax, T_KW_BUF
    je    .L12_top_buf
    cmp   eax, T_KW_FN
    je    .L12_top_fn
    SYNTAX "expected a declaration ($struct, $buf or $fn) at the top level"
.L12_top_struct:
    call  .L12_struct
    jmp   .L12_top
.L12_top_buf:
    call  .L12_buf
    jmp   .L12_top
.L12_top_fn:
    call  .L12_fn
    jmp   .L12_top
.L12_top_done:
    ret

# ---------------------------------------------------------------------------------------------
# s0_prescan : declaration pre-scan (see the file header).  Leaves the lexer exactly as it was found (before the first
#   token) and S0_data_cur unchanged.  Errors: only lexical errors and ERR_BOOT_002 (symbol table / name pool full).
# ---------------------------------------------------------------------------------------------
s0_prescan:
    push  rbx
    push  r12
    lea   rdi, [rip + .L12_savebuf]
    call  s0_lex_save
    LDS   r12, S0_data_cur
    xor   ebx, ebx                      # pass 0 = A (struct names), 1 = B (layouts, signatures)
.L12_ps_pass:
    call  s0_lex_next
    mov   edi, ebx
    call  .L12_ps_scan
    lea   rdi, [rip + .L12_savebuf]
    call  s0_lex_restore
    STS   S0_data_cur, r12
    inc   ebx
    cmp   ebx, 2
    jb    .L12_ps_pass
    pop   r12
    pop   rbx
    ret

# .L12_ps_scan : EDI = pass; walks the tokens to EOF.  Declarations are only recognized at brace depth 0.
.L12_ps_scan:
    push  rbx
    push  r12
    push  r13
    mov   r12d, edi
    xor   r13d, r13d                    # brace depth
.L12_ps_loop:
    LDS   rax, S0_tok_kind
    test  eax, eax
    jz    .L12_ps_done
    test  r13, r13
    jnz   .L12_ps_generic
    cmp   eax, T_KW_STRUCT
    je    .L12_ps_dostruct
    cmp   eax, T_KW_FN
    je    .L12_ps_dofn
    cmp   eax, T_KW_BUF
    je    .L12_ps_dobuf
.L12_ps_generic:
    cmp   eax, T_OP_LBRACE
    jne   .L12_ps_g1
    inc   r13
    jmp   .L12_ps_adv
.L12_ps_g1:
    cmp   eax, T_OP_RBRACE
    jne   .L12_ps_adv
    test  r13, r13
    jz    .L12_ps_adv
    dec   r13
.L12_ps_adv:
    call  s0_lex_next
    jmp   .L12_ps_loop
.L12_ps_dostruct:
    mov   edi, r12d
    call  .L12_ps_struct
    mov   r13, rax
    jmp   .L12_ps_loop
.L12_ps_dofn:
    mov   edi, r12d
    call  .L12_ps_fn
    mov   r13, rax
    jmp   .L12_ps_loop
.L12_ps_dobuf:
    mov   edi, r12d
    call  .L12_ps_buf
    mov   r13, rax
    jmp   .L12_ps_loop
.L12_ps_done:
    pop   r13
    pop   r12
    pop   rbx
    ret

# .L12_ps_struct : EDI = pass; current token = $struct.  Pass A registers the name; pass B registers the fields.
#   -> RAX = brace depth after the handled tokens (1 = inside the body, the caller skips to the matching `}`).
.L12_ps_struct:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   ebx, edi
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_COLON
    jne   .L12_pss_c
    call  s0_lex_next
.L12_pss_c:
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_pss_ret0
    LDS   r12, S0_tok_value
    LDS   r13, S0_tok_ptr
    LDS   r14, S0_tok_len
    mov   rdi, r13
    mov   rsi, r14
    call  .L12_is_typename
    test  eax, eax
    jz    .L12_pss_ok
    xor   r15d, r15d                    # reserved type name: register nothing (the main pass reports it)
    jmp   .L12_pss_skip
.L12_pss_ok:
    mov   rdi, r12
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  s0_sym_find
    mov   r15, rax
    test  ebx, ebx
    jnz   .L12_pss_b
    test  r15, r15                      # pass A
    jnz   .L12_pss_skip
    mov   edi, SYM_STRUCT
    mov   rsi, r12
    xor   edx, edx
    mov   rcx, r13
    mov   r8, r14
    call  s0_sym_insert
    jmp   .L12_pss_skip
.L12_pss_b:
    test  r15, r15
    jz    .L12_pss_skip
    cmp   qword ptr [r15 + SYM_KIND], SYM_STRUCT
    je    .L12_pss_skip
    xor   r15d, r15d
.L12_pss_skip:
    call  s0_lex_next                   # past the name
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_LBRACE
    jne   .L12_pss_ret0
    call  s0_lex_next                   # past `{`
    test  ebx, ebx
    jz    .L12_pss_ret1
    test  r15, r15
    jz    .L12_pss_ret1
.L12_pss_field:
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RBRACE
    je    .L12_pss_close
    call  .L12_lenient_type
    test  rax, rax
    jz    .L12_pss_ret1
    mov   rbx, rax
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_pss_ret1
    mov   rdi, r15
    LDS   rsi, S0_tok_value
    LDS   rdx, S0_tok_ptr
    LDS   rcx, S0_tok_len
    call  s0_struct_add_field
    test  rax, rax
    jz    .L12_pss_ret1                 # duplicate field: the main pass reports it
    mov   qword ptr [rax + SYM_TYPE], rbx
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_SEMI
    jne   .L12_pss_ret1
    call  s0_lex_next
    jmp   .L12_pss_field
.L12_pss_close:
    call  s0_lex_next
.L12_pss_ret0:
    xor   eax, eax
    jmp   .L12_pss_out
.L12_pss_ret1:
    mov   eax, 1
.L12_pss_out:
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# .L12_ps_buf : EDI = pass; current token = $buf.  Pass B registers `$buf[uint8:N] name;` (lenient: anything unusual
#   leaves the declaration to the main pass).  -> RAX = 0.
.L12_ps_buf:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   ebx, edi
    call  s0_lex_next
    test  ebx, ebx
    jz    .L12_psb_ret
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_LBRACK
    jne   .L12_psb_ret
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_psb_ret
    lea   rdi, [rip + .L12_s_uint8]
    LDS   rsi, S0_tok_ptr
    LDS   rdx, S0_tok_len
    call  s0_str_is
    test  eax, eax
    jz    .L12_psb_ret
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_COLON
    jne   .L12_psb_ret
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_INT
    jne   .L12_psb_ret
    LDS   r12, S0_tok_value             # N
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RBRACK
    jne   .L12_psb_ret
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_psb_ret
    LDS   rbx, S0_tok_value
    LDS   r13, S0_tok_ptr
    LDS   r14, S0_tok_len
    mov   rdi, r13
    mov   rsi, r14
    call  .L12_is_typename
    test  eax, eax
    jnz   .L12_psb_ret
    mov   rdi, rbx
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  s0_sym_find
    test  rax, rax
    jnz   .L12_psb_ret                  # duplicate: the main pass reports it
    test  r12, r12
    jz    .L12_psb_ret
    mov   rax, 0xFFFFFFFF
    cmp   r12, rax
    ja    .L12_psb_ret
    LDS   rcx, S0_bss_size
    add   rcx, 15
    and   rcx, -16
    lea   rdx, [rcx + r12]
    cmp   rdx, rax
    ja    .L12_psb_ret                  # too big: the main pass reports it
    push  rcx
    push  rdx
    mov   edi, SYM_BUF
    mov   rsi, rbx
    xor   edx, edx
    mov   rcx, r13
    mov   r8, r14
    call  s0_sym_insert
    pop   rdx
    pop   rcx
    mov   qword ptr [rax + SYM_ADDR], rcx
    mov   qword ptr [rax + SYM_SIZE], r12
    mov   qword ptr [rax + SYM_TYPE], TY_PTR
    mov   qword ptr [rax + SYM_NPARAM], 0
    STS   S0_bss_size, rdx
.L12_psb_ret:
    xor   eax, eax
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .L12_is_typename : RDI = name pointer, RSI = length  ->  EAX = 1 if the name is a builtin type name
#   (int64 uint64 uint8 bool ptr void): such names cannot be declared as struct / buf / function.
# ---------------------------------------------------------------------------------------------
.L12_is_typename:
    push  rbx
    push  r12
    push  r13
    mov   r12, rdi
    mov   r13, rsi
    lea   rbx, [rip + .L12_types]
.L12_itn_loop:
    cmp   byte ptr [rbx], 0xFF
    je    .L12_itn_no
    lea   rdi, [rbx + 1]
    mov   rsi, r12
    mov   rdx, r13
    call  s0_str_is
    test  eax, eax
    jnz   .L12_itn_ret
    lea   rdi, [rbx + 1]
    call  s0_strlen
    lea   rbx, [rbx + rax + 2]
    jmp   .L12_itn_loop
.L12_itn_no:
    xor   eax, eax
.L12_itn_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# .L12_ps_fn : EDI = pass; current token = $fn.  Pass B registers the signature (name, parameter count, return type).
#   -> RAX = 0 (the body, if any, is skipped by the caller's brace matching).
.L12_ps_fn:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   ebx, edi
    call  s0_lex_next
    test  ebx, ebx
    jz    .L12_psf_ret
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_COLON
    jne   .L12_psf_c
    call  s0_lex_next
.L12_psf_c:
    LDS   rax, S0_tok_kind
    cmp   eax, T_STR
    jne   .L12_psf_ret
    LDS   r12, S0_tok_ptr
    LDS   r13, S0_tok_len
    mov   rdi, r12
    mov   rsi, r13
    call  .L12_valid_fname
    test  eax, eax
    jz    .L12_psf_ret
    mov   rdi, r12
    mov   rsi, r13
    call  .L12_is_typename
    test  eax, eax
    jnz   .L12_psf_ret                  # reserved type name: the main pass reports it
    mov   rdi, r12
    mov   rsi, r13
    call  .L12_pool_add
    mov   r12, rax                      # stable name pointer
    mov   rdi, r12
    mov   rsi, r13
    call  s0_fnv1a64
    mov   r14, rax                      # hash
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_LPAREN
    jne   .L12_psf_ret
    call  s0_lex_next
    xor   r15d, r15d                    # parameter count
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RPAREN
    jne   .L12_psf_param
    call  s0_lex_next
    jmp   .L12_psf_rettype
.L12_psf_param:
    call  .L12_lenient_type
    test  rax, rax
    jz    .L12_psf_ret
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_psf_ret
    call  s0_lex_next
    inc   r15d
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_COMMA
    jne   .L12_psf_close
    call  s0_lex_next
    jmp   .L12_psf_param
.L12_psf_close:
    cmp   eax, T_OP_RPAREN
    jne   .L12_psf_ret
    call  s0_lex_next
.L12_psf_rettype:
    mov   edi, TY_VOID
    xor   esi, esi
    call  s0_pack_type
    mov   rbx, rax
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_ARROW
    jne   .L12_psf_brace
    call  s0_lex_next
    call  .L12_lenient_type
    test  rax, rax
    jz    .L12_psf_ret
    mov   rbx, rax
.L12_psf_brace:
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_LBRACE
    jne   .L12_psf_ret
    mov   rdi, r14
    xor   esi, esi
    mov   rdx, r12
    mov   rcx, r13
    call  s0_sym_find
    test  rax, rax
    jnz   .L12_psf_ret                  # already registered (a second definition is the main pass's error)
    mov   edi, SYM_FN
    mov   rsi, r14
    xor   edx, edx
    mov   rcx, r12
    mov   r8, r13
    call  s0_sym_insert
    mov   qword ptr [rax + SYM_ADDR], -1
    mov   qword ptr [rax + SYM_NPARAM], r15
    mov   qword ptr [rax + SYM_TYPE], rbx
    mov   qword ptr [rax + SYM_SIZE], 2
.L12_psf_ret:
    xor   eax, eax
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .L12_lenient_type : pre-scan type reader.  If the current token is an IDENT it is consumed and the result is its type
#   word, or 0 when the name is not a type (unknown, never an error here).  Not an IDENT: nothing consumed, RAX = 0.
# ---------------------------------------------------------------------------------------------
.L12_lenient_type:
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_lt_no
    push  rbx
    push  r12
    push  r13
    LDS   rbx, S0_tok_value
    LDS   r12, S0_tok_ptr
    LDS   r13, S0_tok_len
    call  s0_lex_next
    mov   rdi, rbx
    mov   rsi, r12
    mov   rdx, r13
    call  .L12_resolve_type
    pop   r13
    pop   r12
    pop   rbx
    ret
.L12_lt_no:
    xor   eax, eax
    ret

# ---------------------------------------------------------------------------------------------
# .L12_resolve_type : RDI = name hash, RSI = name ptr, RDX = name len  ->  RAX = type word of the builtin type or the
#   declared struct of that name, or 0 when there is none.
# ---------------------------------------------------------------------------------------------
.L12_resolve_type:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi
    mov   r12, rsi
    mov   r13, rdx
    lea   r8, [rip + .L12_types]
.L12_rt_loop:
    cmp   byte ptr [r8], 0xFF
    je    .L12_rt_struct
    lea   rdi, [r8 + 1]
    mov   rsi, r12
    mov   rdx, r13
    push  r8
    call  s0_str_is
    pop   r8
    test  eax, eax
    jnz   .L12_rt_hit
    lea   rdi, [r8 + 1]
    push  r8
    call  s0_strlen
    pop   r8
    lea   r8, [r8 + rax + 2]
    jmp   .L12_rt_loop
.L12_rt_hit:
    movzx edi, byte ptr [r8]
    xor   esi, esi
    call  s0_pack_type
    jmp   .L12_rt_ret
.L12_rt_struct:
    mov   rdi, rbx
    xor   esi, esi
    mov   rdx, r12
    mov   rcx, r13
    call  s0_sym_find
    test  rax, rax
    jz    .L12_rt_ret
    cmp   qword ptr [rax + SYM_KIND], SYM_STRUCT
    jne   .L12_rt_none
    mov   rsi, rax
    mov   edi, TY_STRUCT
    call  s0_pack_type
    jmp   .L12_rt_ret
.L12_rt_none:
    xor   eax, eax
.L12_rt_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

# ---------------------------------------------------------------------------------------------
# .L12_pool_add : RDI = pointer, RSI = length  ->  RAX = pointer to a NUL-terminated copy in the name pool.
#   Errors: pool full -> ERR_BOOT_002.
# ---------------------------------------------------------------------------------------------
.L12_pool_add:
    mov   rax, qword ptr [rip + .L12_poolcur]
    lea   rdx, [rax + rsi + 1]
    cmp   rdx, POOL_SIZE
    ja    .L12_pool_full
    mov   qword ptr [rip + .L12_poolcur], rdx
    lea   rcx, [rip + .L12_pool]
    add   rax, rcx
    xor   edx, edx
.L12_pool_cp:
    cmp   rdx, rsi
    jae   .L12_pool_end
    movzx ecx, byte ptr [rdi + rdx]
    mov   byte ptr [rax + rdx], cl
    inc   rdx
    jmp   .L12_pool_cp
.L12_pool_end:
    mov   byte ptr [rax + rdx], 0
    ret
.L12_pool_full:
    FAIL  ERR_BOOT_002, "function name pool full (fixed 1 MiB; split the program)"

# ---------------------------------------------------------------------------------------------
# s0_parse_type : the current token must be a type name; consumes it  ->  RAX = type word (see 10_expr), including
#   TY_VOID.  Struct names may be declared anywhere in the file (pre-scan).  Errors: unsupported scalar type names,
#   generic arguments, unknown type -> ERR_BOOT_001.
# ---------------------------------------------------------------------------------------------
s0_parse_type:
    push  rbx
    push  r12
    push  r13
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_ty_noident
    LDS   rbx, S0_tok_value
    LDS   r12, S0_tok_ptr
    LDS   r13, S0_tok_len
    mov   rdi, rbx
    mov   rsi, r12
    mov   rdx, r13
    call  .L12_resolve_type
    test  rax, rax
    jz    .L12_ty_unknown
    push  rax
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_LT
    je    .L12_ty_generic
    pop   rax
    pop   r13
    pop   r12
    pop   rbx
    ret
.L12_ty_generic:
    SYNTAX "unsupported Language-1 construct: generic type arguments"
.L12_ty_noident:
    mov   edi, T_IDENT
    jmp   s0_expect
.L12_ty_unknown:
    call  s0_lex_peek
    cmp   eax, T_OP_LT
    je    .L12_ty_generic_u
    lea   r8, [rip + .L12_unsup_types]
.L12_ty_ul:
    cmp   byte ptr [r8], 0
    je    .L12_ty_unk_plain
    mov   rdi, r8
    mov   rsi, r12
    mov   rdx, r13
    push  r8
    call  s0_str_is
    pop   r8
    test  eax, eax
    jnz   .L12_ty_unsup
    mov   rdi, r8
    push  r8
    call  s0_strlen
    pop   r8
    lea   r8, [r8 + rax + 1]
    jmp   .L12_ty_ul
.L12_ty_unsup:
    lea   rdi, [rip + .L12_s_unsup_type]
    mov   rsi, r12
    mov   rdx, r13
    mov   ecx, ERR_BOOT_001
    xor   r8d, r8d
    jmp   .L10_fail_name
.L12_ty_generic_u:
    SYNTAX "unsupported Language-1 construct: generic type arguments"
.L12_ty_unk_plain:
    SYNTAX "unknown type name"

# ---------------------------------------------------------------------------------------------
# .L12_struct : $struct ':' IDENT '{' { type IDENT ';' } '}'   (POD, 8-byte fields, offset = 8 x index)
#   The struct record and its fields normally exist already (pre-scan); the main pass validates the syntax and the types,
#   marks the struct defined and checks that field k has offset 8*k (a repeated name finds the earlier field => error).
#   Errors: name declared by something else / defined twice, duplicate field, void field type, unknown field type.
# ---------------------------------------------------------------------------------------------
.L12_struct:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    call  s0_lex_next
    mov   edi, T_OP_COLON
    call  s0_expect
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_st_noname
    LDS   rdi, S0_tok_ptr
    LDS   rsi, S0_tok_len
    call  .L12_is_typename
    test  eax, eax
    jnz   .L12_reserved
    LDS   rdi, S0_tok_value
    xor   esi, esi
    LDS   rdx, S0_tok_ptr
    LDS   rcx, S0_tok_len
    call  s0_sym_find
    test  rax, rax
    jnz   .L12_st_have
    mov   edi, SYM_STRUCT               # (not pre-registered: robustness)
    LDS   rsi, S0_tok_value
    xor   edx, edx
    LDS   rcx, S0_tok_ptr
    LDS   r8, S0_tok_len
    call  s0_sym_insert
    jmp   .L12_st_mark
.L12_st_have:
    cmp   qword ptr [rax + SYM_KIND], SYM_STRUCT
    jne   .L12_st_dup
    test  byte ptr [rax + SYM_TYPE], 3
    jnz   .L12_st_dup
.L12_st_mark:
    or    qword ptr [rax + SYM_TYPE], 1
    mov   r15, rax
    xor   r14d, r14d                    # field index
    call  s0_lex_next
    mov   edi, T_OP_LBRACE
    call  s0_expect
.L12_st_loop:
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RBRACE
    je    .L12_st_end
    call  s0_parse_type
    mov   r12, rax
    cmp   eax, TY_VOID
    je    .L12_st_void
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_st_noname
    mov   rdi, r15
    LDS   rsi, S0_tok_value
    LDS   rdx, S0_tok_ptr
    LDS   rcx, S0_tok_len
    call  s0_struct_find_field
    test  rax, rax
    jnz   .L12_st_known
    mov   rdi, r15
    LDS   rsi, S0_tok_value
    LDS   rdx, S0_tok_ptr
    LDS   rcx, S0_tok_len
    call  s0_struct_add_field
    test  rax, rax
    jz    .L12_st_dupfield
.L12_st_known:
    lea   rcx, [r14*8]
    cmp   qword ptr [rax + SYM_ADDR], rcx
    jne   .L12_st_dupfield
    mov   qword ptr [rax + SYM_TYPE], r12
    inc   r14
    call  s0_lex_next
    mov   edi, T_OP_SEMI
    call  s0_expect
    jmp   .L12_st_loop
.L12_st_end:
    call  s0_lex_next
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.L12_st_noname:
    mov   edi, T_IDENT
    jmp   s0_expect
.L12_reserved:
    SYNTAX "name is a reserved type name"
.L12_st_dup:
    SYNTAX "name is already declared"
.L12_st_dupfield:
    SYNTAX "duplicate struct field"
.L12_st_void:
    SYNTAX "void is not a valid field type"

# ---------------------------------------------------------------------------------------------
# .L12_buf : $buf '[' uint8 ':' INT ']' IDENT ';'.  Offset = S0_bss_size aligned to 16; S0_bss_size = offset + N.
#   Errors: element type is not uint8, size 0, name already declared, total bss >= 2^32 (ERR_BOOT_002).
# ---------------------------------------------------------------------------------------------
.L12_buf:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   qword ptr [rip + .L12_bf_noreg], 0
    call  s0_lex_next
    mov   edi, T_OP_LBRACK
    call  s0_expect
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_bf_badelem
    lea   rdi, [rip + .L12_s_uint8]
    LDS   rsi, S0_tok_ptr
    LDS   rdx, S0_tok_len
    call  s0_str_is
    test  eax, eax
    jz    .L12_bf_badelem
    call  s0_lex_next
    mov   edi, T_OP_COLON
    call  s0_expect
    LDS   rax, S0_tok_kind
    cmp   eax, T_INT
    jne   .L12_bf_noint
    LDS   r12, S0_tok_value             # N
    call  s0_lex_next
    mov   edi, T_OP_RBRACK
    call  s0_expect
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_bf_noname
    LDS   rbx, S0_tok_value
    LDS   r13, S0_tok_ptr
    LDS   r14, S0_tok_len
    mov   rdi, r13
    mov   rsi, r14
    call  .L12_is_typename
    test  eax, eax
    jnz   .L12_reserved
    mov   rdi, rbx
    xor   esi, esi
    mov   rdx, r13
    mov   rcx, r14
    call  s0_sym_find
    test  rax, rax
    jnz   .L12_bf_exists
.L12_bf_checked:
    test  r12, r12
    jz    .L12_bf_zero
    mov   rax, 0xFFFFFFFF
    cmp   r12, rax
    ja    .L12_bf_big
    LDS   rcx, S0_bss_size
    add   rcx, 15
    and   rcx, -16
    lea   rdx, [rcx + r12]
    cmp   rdx, rax
    ja    .L12_bf_big
    push  rcx
    push  rdx
    cmp   qword ptr [rip + .L12_bf_noreg], 0
    jne   .L12_bf_skipins               # the name belongs to a function/struct declared later: it reports the clash
    mov   edi, SYM_BUF
    mov   rsi, rbx
    xor   edx, edx
    mov   rcx, r13
    mov   r8, r14
    call  s0_sym_insert
    jmp   .L12_bf_ins_done
.L12_bf_skipins:
    lea   rax, [rip + .L12_bf_dummy]
.L12_bf_ins_done:
    pop   rdx
    pop   rcx
    mov   qword ptr [rax + SYM_ADDR], rcx
    mov   qword ptr [rax + SYM_SIZE], r12
    mov   qword ptr [rax + SYM_TYPE], TY_PTR
    mov   qword ptr [rax + SYM_NPARAM], 1
    STS   S0_bss_size, rdx
    call  s0_lex_next
    mov   edi, T_OP_SEMI
    call  s0_expect
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.L12_bf_exists:
    mov   rcx, qword ptr [rax + SYM_KIND]
    cmp   rcx, SYM_BUF
    jne   .L12_bf_ex_fn
    test  byte ptr [rax + SYM_NPARAM], 1    # registered by the pre-scan, defined here now (offset already assigned)
    jnz   .L12_bf_dup
    cmp   qword ptr [rax + SYM_SIZE], r12
    jne   .L12_bf_mismatch
    or    qword ptr [rax + SYM_NPARAM], 1
    call  s0_lex_next
    mov   edi, T_OP_SEMI
    call  s0_expect
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.L12_bf_mismatch:
    SYNTAX "internal error: buffer differs from the declaration pre-scan"
.L12_bf_ex_fn:                          # a pre-registered, not yet defined fn/struct is a LATER declaration
    cmp   rcx, SYM_FN
    jne   .L12_bf_ex_st
    test  byte ptr [rax + SYM_SIZE], 5
    jnz   .L12_bf_dup
    or    qword ptr [rax + SYM_SIZE], 4
    jmp   .L12_bf_mark
.L12_bf_ex_st:
    cmp   rcx, SYM_STRUCT
    jne   .L12_bf_dup
    test  byte ptr [rax + SYM_TYPE], 3
    jnz   .L12_bf_dup
    or    qword ptr [rax + SYM_TYPE], 2
.L12_bf_mark:
    mov   qword ptr [rip + .L12_bf_noreg], 1
    jmp   .L12_bf_checked
.L12_bf_noint:
    mov   edi, T_INT
    jmp   s0_expect
.L12_bf_noname:
    mov   edi, T_IDENT
    jmp   s0_expect
.L12_bf_badelem:
    SYNTAX "buffer element type must be uint8"
.L12_bf_dup:
    SYNTAX "name is already declared"
.L12_bf_zero:
    SYNTAX "buffer size must be at least 1"
.L12_bf_big:
    FAIL  ERR_BOOT_002, "total $buf size exceeds 4 GiB"

# ---------------------------------------------------------------------------------------------
# .L12_valid_fname : RDI = pointer, RSI = length  ->  EAX = 1 if the string is a valid function name:
#   identifier [A-Za-z_][A-Za-z0-9_]{0,59}, not of the dunder form __x__.
# ---------------------------------------------------------------------------------------------
.L12_valid_fname:
    test  rsi, rsi
    jz    .L12_vf_bad
    cmp   rsi, MAX_IDENT
    ja    .L12_vf_bad
    xor   ecx, ecx
.L12_vf_loop:
    cmp   rcx, rsi
    jae   .L12_vf_dunder
    movzx eax, byte ptr [rdi + rcx]
    cmp   eax, 0x5F
    je    .L12_vf_ok
    mov   edx, eax
    or    edx, 0x20
    sub   edx, 0x61
    cmp   edx, 25
    jbe   .L12_vf_ok
    test  rcx, rcx
    jz    .L12_vf_bad
    sub   eax, 0x30
    cmp   eax, 9
    ja    .L12_vf_bad
.L12_vf_ok:
    inc   rcx
    jmp   .L12_vf_loop
.L12_vf_dunder:
    cmp   rsi, 5
    jb    .L12_vf_good
    cmp   word ptr [rdi], 0x5F5F
    jne   .L12_vf_good
    cmp   word ptr [rdi + rsi - 2], 0x5F5F
    jne   .L12_vf_good
    cmp   byte ptr [rdi + 2], 0x5F
    je    .L12_vf_good
.L12_vf_bad:
    xor   eax, eax
    ret
.L12_vf_good:
    mov   eax, 1
    ret

# ---------------------------------------------------------------------------------------------
# .L12_fn : $fn ':' STRING '(' [params] ')' [ '->' type ] block
#   Registers: RBX = name hash, R12 = stable name pointer (name pool; only used when the function was not
#   pre-registered), R13 = name len, R14 = parameter count, R15 = function record.  Stack: [rsp] = return type word.
#   Errors: invalid name, intrinsic name, redefinition, parameter errors (more than 6, void, duplicate), a definition that
#   disagrees with the pre-scan (internal error), missing return in a non-void function, any body error.
# ---------------------------------------------------------------------------------------------
.L12_fn:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    push  rax                           # return type slot
    call  s0_lex_next
    mov   edi, T_OP_COLON
    call  s0_expect
    LDS   rax, S0_tok_kind
    cmp   eax, T_STR
    jne   .L12_fn_nostr
    LDS   r12, S0_tok_ptr
    LDS   r13, S0_tok_len
    mov   rdi, r12
    mov   rsi, r13
    call  .L12_valid_fname
    test  eax, eax
    jz    .L12_fn_badname
    mov   rdi, r12
    mov   rsi, r13
    call  s0_intrinsic_lookup
    test  eax, eax
    jnz   .L12_fn_intr
    mov   rdi, r12
    mov   rsi, r13
    call  .L12_is_typename
    test  eax, eax
    jnz   .L12_reserved
    mov   rdi, r12
    mov   rsi, r13
    call  s0_fnv1a64
    mov   rbx, rax
    mov   rdi, rbx                      # pre-registered record?
    xor   esi, esi
    mov   rdx, r12
    mov   rcx, r13
    call  s0_sym_find
    mov   r15, rax
    test  rax, rax
    jz    .L12_fn_copy
    cmp   qword ptr [rax + SYM_KIND], SYM_FN
    je    .L12_fn_named
.L12_fn_copy:
    mov   rdi, r12                      # (no function record of that name yet: keep a stable copy of the name)
    mov   rsi, r13
    call  .L12_pool_add
    mov   r12, rax
.L12_fn_named:
    LDS   rax, S0_data_cur              # D15: the name literal was the last string appended -> give its bytes back
    LDS   rcx, S0_tok_ptr
    lea   rdx, [rcx + r13 + 1]
    cmp   rax, rdx
    jne   .L12_fn_keep
    STS   S0_data_cur, rcx
.L12_fn_keep:
    call  s0_lex_next
    # ---- new function scope
    LDS   rax, S0_fn_count
    inc   rax
    STS   S0_fn_count, rax
    STS   S0_scope, rax
    xor   eax, eax
    STS   S0_local_count, rax
    STS   S0_ret_chain, rax
    STS   S0_push_depth, rax
    STS   S0_loop_depth, rax
    call  s0_fn_scopes_reset
    mov   edi, T_OP_LPAREN
    call  s0_expect
    xor   r14d, r14d
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_RPAREN
    je    .L12_fn_params_done
.L12_fn_param:
    cmp   r14d, MAX_PARAMS
    jae   .L12_fn_manyparams
    call  s0_parse_type
    lea   rcx, [rip + .L12_ptypes]
    mov   qword ptr [rcx + r14*8], rax
    cmp   eax, TY_VOID
    je    .L12_fn_voidparam
    LDS   rax, S0_tok_kind
    cmp   eax, T_IDENT
    jne   .L12_fn_noparamname
    LDS   rdi, S0_tok_value
    LDS   rsi, S0_tok_ptr
    LDS   rdx, S0_tok_len
    call  .L11_find_active
    test  rax, rax
    jnz   .L12_fn_dupparam
    mov   edi, SYM_PARAM
    LDS   rsi, S0_tok_value
    LDS   rdx, S0_scope
    LDS   rcx, S0_tok_ptr
    LDS   r8, S0_tok_len
    call  s0_sym_insert
    mov   qword ptr [rax + SYM_ADDR], r14
    lea   rcx, [rip + .L12_ptypes]
    mov   rcx, qword ptr [rcx + r14*8]
    mov   qword ptr [rax + SYM_TYPE], rcx
    inc   r14d
    call  s0_lex_next
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_COMMA
    jne   .L12_fn_params_done
    call  s0_lex_next
    jmp   .L12_fn_param
.L12_fn_params_done:
    mov   edi, T_OP_RPAREN
    call  s0_expect
    mov   edi, TY_VOID
    xor   esi, esi
    call  s0_pack_type
    mov   qword ptr [rsp], rax
    LDS   rax, S0_tok_kind
    cmp   eax, T_OP_ARROW
    jne   .L12_fn_lookup
    call  s0_lex_next
    call  s0_parse_type
    mov   qword ptr [rsp], rax
.L12_fn_lookup:
    test  r15, r15
    jnz   .L12_fn_exists
    mov   edi, SYM_FN                   # not pre-registered (cannot happen after a successful pre-scan): create it
    mov   rsi, rbx
    xor   edx, edx
    mov   rcx, r12
    mov   r8, r13
    call  s0_sym_insert
    mov   qword ptr [rax + SYM_NPARAM], r14
    mov   rcx, qword ptr [rsp]
    mov   qword ptr [rax + SYM_TYPE], rcx
    mov   qword ptr [rax + SYM_ADDR], -1
    mov   r15, rax
    jmp   .L12_fn_have
.L12_fn_exists:
    mov   rax, r15
    cmp   qword ptr [rax + SYM_KIND], SYM_FN
    je    .L12_fn_isfn
    cmp   qword ptr [rax + SYM_KIND], SYM_STRUCT
    jne   .L12_fn_clash
    test  byte ptr [rax + SYM_TYPE], 1
    jnz   .L12_fn_clash                 # the struct came first: this function is the clash
    or    qword ptr [rax + SYM_TYPE], 2 # a struct of that name comes LATER: it will report the clash
    xor   r15d, r15d
    jmp   .L12_fn_lookup
.L12_fn_isfn:
    test  byte ptr [rax + SYM_SIZE], 4
    jnz   .L12_fn_clash                 # an earlier $buf took the name
    test  byte ptr [rax + SYM_SIZE], 1
    jnz   .L12_fn_twice
    cmp   qword ptr [rax + SYM_NPARAM], r14
    jne   .L12_fn_mismatch
    mov   rcx, qword ptr [rsp]
    cmp   qword ptr [rax + SYM_TYPE], rcx
    jne   .L12_fn_mismatch
.L12_fn_have:
    mov   qword ptr [r15 + SYM_SIZE], 3
    LDS   rax, S0_code_cur
    LDS   rcx, S0_code_base
    sub   rax, rcx
    mov   qword ptr [r15 + SYM_ADDR], rax
    STS   S0_cur_fn, r15
    mov   rdi, r15
    call  s0_sym_index_of
    mov   rdi, rax
    LDS   rsi, S0_code_cur
    call  s0_fix_resolve_label          # earlier forward calls now reach this entry
    call  s0_e_prologue
    xor   ebx, ebx
.L12_fn_spill:
    cmp   ebx, r14d
    jae   .L12_fn_spilled
    mov   edi, ebx
    mov   esi, ebx
    call  s0_e_spill_param
    lea   rcx, [rip + .L12_ptypes]
    mov   edi, dword ptr [rcx + rbx*8]  # uint8 / bool parameters are converted by the callee
    cmp   edi, TY_UINT8
    je    .L12_fn_narrow
    cmp   edi, TY_BOOL
    jne   .L12_fn_nextp
.L12_fn_narrow:
    push  rdi
    mov   edi, ebx
    call  s0_e_load_local
    pop   rdi
    call  s0_narrow
    mov   edi, ebx
    call  s0_e_store_local
.L12_fn_nextp:
    inc   ebx
    jmp   .L12_fn_spill
.L12_fn_spilled:
    STS   S0_local_count, r14
    mov   edi, T_OP_LBRACE
    call  s0_expect
    call  s0_parse_stmts
    mov   rax, qword ptr [r15 + SYM_TYPE]
    cmp   eax, TY_VOID
    je    .L12_fn_close
    cmp   qword ptr [rip + .L11_last_ret], 0
    je    .L12_fn_noret
.L12_fn_close:
    LDS   rdi, S0_local_count
    call  s0_frame_patch
    LDS   rdi, S0_ret_chain
    LDS   rsi, S0_code_cur
    call  .L11_resolve_chain
    mov   rax, qword ptr [r15 + SYM_TYPE]
    cmp   eax, TY_VOID
    jne   .L12_fn_epi
    lea   rsi, [rip + .L12_b_xor_eax]   # void functions return 0
    mov   ecx, 2
    call  s0_emit_bytes
.L12_fn_epi:
    call  s0_e_epilogue_ret
    mov   rdi, r15
    call  s0_note_fn_defined
    xor   eax, eax
    STS   S0_scope, rax
    STS   S0_cur_fn, rax
    STS   S0_local_count, rax
    STS   S0_ret_chain, rax
    mov   qword ptr [rip + .L11_bsp], 0
    call  s0_lex_next                   # consume '}'
    pop   rax
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret
.L12_fn_nostr:
    mov   edi, T_STR
    jmp   s0_expect
.L12_fn_badname:
    SYNTAX "function name is not a valid identifier"
.L12_fn_intr:
    SYNTAX "function name is reserved for an intrinsic"
.L12_fn_manyparams:
    SYNTAX "more than 6 parameters"
.L12_fn_voidparam:
    SYNTAX "void is not a valid parameter type"
.L12_fn_noparamname:
    mov   edi, T_IDENT
    jmp   s0_expect
.L12_fn_dupparam:
    SYNTAX "redefinition of a parameter or local variable in the same function"
.L12_fn_clash:
    SYNTAX "function name is already declared as something else"
.L12_fn_twice:
    SYNTAX "function is defined twice"
.L12_fn_mismatch:
    SYNTAX "internal error: function signature differs from the declaration pre-scan"
.L12_fn_noret:
    SYNTAX "missing return at the end of a non-void function"

.section .rodata
.L12_s_uint8:      .asciz "uint8"
.L12_s_unsup_type: .asciz "unsupported Language-1 type: "
.L12_b_xor_eax:    .byte 0x31, 0xC0               # xor eax, eax
# type names: .byte TY_* ; .asciz name ; terminated by 0xFF
.L12_types:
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
.L12_unsup_types:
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
.L12_bf_noreg: .skip 8
.L12_bf_dummy: .skip SYM_SIZEOF
.L12_poolcur:  .skip 8
.L12_savebuf:  .skip 128
.L12_ptypes:   .skip 8 * MAX_PARAMS
.L12_pool:     .skip POOL_SIZE
.text
