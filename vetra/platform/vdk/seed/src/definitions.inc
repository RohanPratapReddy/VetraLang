# =============================================================================
# definitions.inc : constants for the primitive x86-64 Vetra-0 compiler (GNU as, Intel syntax)
# Spec: master 3, 15; arch 2, 3
# Conventions:
#   - Intel syntax, noprefix. `.equ` constants are absolute (assemble as immediates).
#   - Routine ABI: args RDI,RSI,RDX,RCX,R8,R9; result RAX (and RDX); callee-saved RBX,RBP,R12-R15.
#   - Global compiler state lives in the STATE block (.bss), NOT in registers.
#   - Every error exits through prim_fatal (single exit), via the FAIL macro below.
# =============================================================================

# ---- Linux x86-64 syscall numbers (arch 2.1.1) ------------------------------
.equ SYS_read,       0
.equ SYS_write,      1
.equ SYS_close,      3
.equ SYS_fstat,      5
.equ SYS_mmap,       9
.equ SYS_mprotect,   10
.equ SYS_fchmod,     91
.equ SYS_exit_group, 231
.equ SYS_openat,     257

.equ AT_FDCWD,       -100
.equ O_RDONLY,       0
.equ O_WRONLY_CREAT_TRUNC, 0x241
.equ PROT_RW,        3
.equ MAP_PRIVATE_ANON, 0x22
.equ EINTR,          4

# ---- exit statuses ------------------------------------------------------------
.equ EXIT_OK,        0
.equ EXIT_DIAG,      1
.equ EXIT_USAGE,     2

# ---- ERR_BOOT tags used by primitive (master 7) -----------------------------------
.equ ERR_BOOT_001,   1      # unsupported / malformed Vetra-0
.equ ERR_BOOT_002,   2      # arena / table / limit exhaustion
.equ ERR_BOOT_004,   4      # unresolved forward symbol, rel32 overflow
.equ ERR_BOOT_006,   6      # host / file I/O failure (decision D-8)

# ---- option flags (ST_flags) -----------------------------------------------------
.equ FLAG_EOL_SEMI,     1   # --eol-semicolons
.equ FLAG_DUMP_TOKENS,  2   # --dump-tokens   (debug builds)
.equ FLAG_DUMP_SYMBOLS, 4   # --dump-symbols  (debug builds)
.equ FLAG_DUMP_BYTES,   8   # --dump-code     (debug builds: hex of the code buffer to stdout)

# ---- arena regions (master 3.1); indices into ST_reg_base / ST_reg_size ------------
.equ REG_SRC,    0
.equ REG_SYM,    1
.equ REG_CODE,   2
.equ REG_PATCH,  3
.equ REG_DATA,   4
.equ NREGIONS,   5
# default sizes at 17 MiB (scaled by arena_mb/17)
.equ SZ_SRC,    (4 << 20)
.equ SZ_SYM,    (2 << 20)
.equ SZ_CODE,   (8 << 20)
.equ SZ_PATCH,  (1 << 20)
.equ SZ_DATA,   (2 << 20)
.equ ARENA_MB_DEFAULT, 17
.equ ARENA_MB_MAX,     64

# ---- token (16 bytes: u32 kind, u32 line, u64 value) ----------------------------------
.equ TOK_KIND,   0
.equ TOK_LINE,   4
.equ TOK_VALUE,  8
.equ TOK_SIZE,   16

# token kinds (Appendix B of the design; internal numbering)
.equ T_EOF,        0
.equ T_IDENT,      1
.equ T_INT,        2
.equ T_STR,        3
.equ T_KW_STRUCT,  16
.equ T_KW_FN,      17
.equ T_KW_VAR,     18
.equ T_KW_BUF,     19
.equ T_KW_IF,      20
.equ T_KW_ELSE,    21
.equ T_KW_WHILE,   22
.equ T_KW_BREAK,   23
.equ T_KW_CONTINUE,24
.equ T_KW_RET,     25
.equ T_KW_TRUE,    26
.equ T_KW_FALSE,   27
.equ T_KW_SYS_OPEN,  32
.equ T_KW_SYS_READ,  33
.equ T_KW_SYS_WRITE, 34
.equ T_KW_SYS_CLOSE, 35
.equ T_KW_SYS_MMAP,  36
.equ T_KW_SYS_EXIT,  37
.equ T_OP_PLUS,    64
.equ T_OP_MINUS,   65
.equ T_OP_STAR,    66
.equ T_OP_FLOORDIV,67
.equ T_OP_PERCENT, 68
.equ T_OP_AMP,     69
.equ T_OP_PIPE,    70
.equ T_OP_CARET,   71
.equ T_OP_TILDE,   72
.equ T_OP_SHL,     73      # <&s
.equ T_OP_SHR,     74      # >&s
.equ T_OP_EQ,      75
.equ T_OP_NE,      76
.equ T_OP_LT,      77
.equ T_OP_LE,      78
.equ T_OP_GT,      79
.equ T_OP_GE,      80
.equ T_OP_ANDAND,  81
.equ T_OP_OROR,    82
.equ T_OP_BANG,    83
.equ T_OP_ASSIGN,  84      # <-
.equ T_OP_ARROW,   85      # ->
.equ T_OP_LPAREN,  86
.equ T_OP_RPAREN,  87
.equ T_OP_LBRACE,  88
.equ T_OP_RBRACE,  89
.equ T_OP_LBRACK,  90
.equ T_OP_RBRACK,  91
.equ T_OP_COMMA,   92
.equ T_OP_SEMI,    93
.equ T_OP_COLON,   94
.equ T_OP_DOT,     95
.equ T_MAX,        96      # one past the largest kind (name table size)

# ---- symbol record (64 bytes; master 15.3) ----------------------------------------------
.equ SYM_HASH,    0
.equ SYM_KIND,    8
.equ SYM_ADDR,    16      # fn: code offset (-1 = not yet defined); buf: bss offset; local/param: slot index; field: byte offset
.equ SYM_SIZE,    24      # struct: size in bytes; buf: size in bytes
.equ SYM_NPARAM,  32      # fn: parameter count
.equ SYM_NAMEOFF, 40      # byte offset of the identifier text inside the SOURCE region (the source stays resident)
.equ SYM_NAMELEN, 48
.equ SYM_TYPE,    56      # type code (T_*); struct-typed: SYM id of struct is in the high 32 bits
.equ SYM_SIZEOF,  64
.equ SYM_FN,      1
.equ SYM_STRUCT,  2
.equ SYM_BUF,     3
.equ SYM_LOCAL,   4
.equ SYM_PARAM,   5
.equ SYM_FIELD,   6

# Vetra-0 type codes
.equ TY_NONE,   0
.equ TY_INT64,  1
.equ TY_UINT64, 2
.equ TY_UINT8,  3
.equ TY_BOOL,   4
.equ TY_PTR,    5
.equ TY_VOID,   6
.equ TY_STRUCT, 7

# ---- fix-up record (16 bytes: u64 site_ptr, u64 label_id) -----------------------------------------
.equ FIX_SITE,   0
.equ FIX_LABEL,  8
.equ FIX_SIZEOF, 16
.equ FIX_RODATA, (1 << 63)     # label_id bit 63: site holds an imm64 to receive 0x400000 + rodata offset
.equ FIX_BSS,    (1 << 62)     # label_id bit 62: site holds an imm64 to receive bss address

# label id of the runtime-entry call to `main` (resolved when the function named main is defined)
.equ LABEL_MAIN,   0xFFFFFFF0

# ---- limits -----------------------------------------------------------------------------------------------
.equ MAX_IDENT,       60
.equ MAX_PARAMS,      6
.equ MAX_LOOP_DEPTH,  64
.equ LOOP_CTX_SIZE,   24       # u64 break_fixup_head; u64 continue_target; u64 reserved

# ---- output image constants (arch 3.1) ----------------------------------------------------------------------
.equ ELF_BASE,        0x400000
.equ ELF_ENTRY,       0x4000B0   # base + 64 + 2*56 (code starts right after the headers)
.equ ELF_HDR_SIZE,    176

# ---- STATE global state block (every field 8 bytes; offsets are bytes) ------------------------------------------
.equ ST_src_base,      0
.equ ST_src_len,       8
.equ ST_src_cur,       16      # lexer cursor (absolute pointer into the source region)
.equ ST_line,          24      # current line (1-based) of the cursor
.equ ST_tok_kind,      32      # current token (see TOK_* layout, but stored as three qwords)
.equ ST_tok_line,      40
.equ ST_tok_value,     48
.equ ST_peek_valid,    56
.equ ST_peek_kind,     64
.equ ST_peek_line,     72
.equ ST_peek_value,    80
.equ ST_sym_base,      88
.equ ST_sym_cap,       96      # number of 64-byte slots (power of two)
.equ ST_sym_count,     104     # live symbols
.equ ST_patch_base,    112
.equ ST_patch_cap,     120     # records
.equ ST_patch_count,   128
.equ ST_code_base,     136
.equ ST_code_cur,      144     # codegen write pointer
.equ ST_code_end,      152
.equ ST_data_base,     160     # rodata/data region (string pool, identifier names)
.equ ST_data_cur,      168
.equ ST_data_end,      176
.equ ST_bss_size,      184     # bytes reserved so far by $buf declarations
.equ ST_scope,         192     # current scope id (0 = global, else function ordinal)
.equ ST_fn_count,      200     # functions defined so far (ordinal source)
.equ ST_local_count,   208     # slots allocated in the current function
.equ ST_frame_fix,     216     # code pointer of the imm32 of `sub rsp, imm32` of the current function
.equ ST_ret_chain,     224     # head of the pending-$ret fix-up chain of the current function
.equ ST_loop_depth,    232
.equ ST_push_depth,    240     # compile-time count of pushed temporaries (alignment)
.equ ST_cur_fn,        248     # symbol record of the function being compiled (0 outside)
.equ ST_arena_mb,      256
.equ ST_flags,         264
.equ ST_outfd,         272
.equ ST_srcname,       280     # pointer to NUL-terminated source file name (argv[1]) for diagnostics
.equ ST_outname,       288     # pointer to NUL-terminated output file name (argv[3])
.equ ST_arena_base,    296
.equ ST_arena_len,     304
.equ ST_reg_base,      312     # 5 qwords  (REG_*)
.equ ST_reg_size,      352     # 5 qwords
.equ ST_main_sym,      392     # symbol record of `main` (0 if none yet)
.equ ST_entry_off,     400
.equ ST_text_size,     408     # final code size
.equ ST_str_count,     416
.equ ST_err_num,       424
.equ ST_last_line,     432
.equ ST_tmp0,          440
.equ ST_tmp1,          448
.equ ST_tmp2,          456
.equ ST_tmp3,          464
.equ ST_tok_ptr,       472     # IDENT: pointer to the name in the source; STR: pointer to the decoded bytes in the data region
.equ ST_tok_len,       480     # IDENT/STR: length in bytes (STR: decoded length without the NUL)
.equ ST_peek_ptr,      488
.equ ST_peek_len,      496
.equ ST_rodata_vaddr,  504     # set by prim_elf_layout: virtual address of data-region offset 0
.equ ST_bss_vaddr,     512     # set by prim_elf_layout: virtual address of bss offset 0
.equ ST_trap_off,      520     # code offset of rt_trap (set by prim_emit_runtime_prelude)
.equ ST_rodata_off,    528     # file offset of the rodata in the output image
.equ ST_seg1_filesz,   536     # file size of segment 0 (code + rodata, multiple of 16)
.equ ST_loop_stack,    576     # MAX_LOOP_DEPTH * LOOP_CTX_SIZE bytes
.equ ST_SIZE,          (576 + MAX_LOOP_DEPTH * LOOP_CTX_SIZE)

# ---- helper macros -----------------------------------------------------------------------------------------------
# FAIL num, "message"  -> report [ERR_BOOT_nnn] message (srcname:line), exit(1). Never returns.
# Uses RSI/EDI; all other registers are irrelevant because the program ends.
.macro FAIL num, msg
    lea rsi, [rip + .Lfailmsg\@]
    mov edi, \num
    jmp prim_fatal
    .pushsection .rodata
.Lfailmsg\@: .asciz "\msg"
    .popsection
.endm

# STATE field access:  LDS reg, FIELD  /  STS FIELD, reg   (reg is a 64-bit register; clobbers nothing else)
.macro LDS reg, field
    mov \reg, qword ptr [rip + STATE + \field]
.endm
.macro STS field, reg
    mov qword ptr [rip + STATE + \field], \reg
.endm
