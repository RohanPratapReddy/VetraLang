// ============================================================================
// Vetra v0.0.0 Minimal Bootstrapping Seed Compiler (OpenBSD AArch64)
// Location: vetra/vdk/tools/vetrac/seed/v_0_0_0/aarch64/OPENBSD/seed.s
// Zero libc, self-contained AArch64 assembly. Compiles Vetra-0 -> native OpenBSD AArch64 ELF64 directly.
// Supports: basic dtypes, $var/$const, $fn, $struct, $cls/$mtd/$cslf, $if/$else, $while/$for/$loop/$break/$continue,
//           $label/$jmp/$goto, arithmetic, bitwise, comparisons and bit rotations (<&r, >&r).
// Rejects:  $vmem, $async, $routine, $stmac, $gc, __xxx__ (ERR_BOOT_001); more than six arguments (ERR_BOOT_001).
//
// Convention inside this file: arguments in x0..x4, result in x0; x9..x17 are scratch (x9 holds addresses of globals);
// a function that calls others opens a frame with ENTER, which also saves x19..x22 for its own use.
// Emitted code: the accumulator is x0, a push takes sixteen bytes of stack, arguments travel in x0..x5, x16 holds
// frame addresses, x29 is the frame pointer.
// ============================================================================

.equ SYS_EXIT,       1
.equ SYS_READ,       3
.equ SYS_WRITE,      4
.equ SYS_OPEN,       5
.equ SYS_CLOSE,      6
.equ SYS_FCHMOD,     124
.equ SYS_MMAP,       49
.equ BSD_MAP_FLAGS,  0x1002
.equ BSD_O_OUT,      0x601

.section .note.openbsd.ident, "a", @note
.balign 4
    .long 8
    .long 4
    .long 1
    .asciz "OpenBSD"
    .long 0

.equ TOK_EOF,    0
.equ TOK_IDENT,  1
.equ TOK_NUM,    2
.equ TOK_STR,    3
.equ TOK_ASSIGN, 128
.equ TOK_ARROW,  129
.equ TOK_EQ,     130
.equ TOK_NE,     131
.equ TOK_LE,     132
.equ TOK_GE,     133
.equ TOK_AND,    134
.equ TOK_OR,     135
.equ TOK_SHL,    136
.equ TOK_SHR,    137
.equ TOK_ROL,    138
.equ TOK_ROR,    139
.equ TOK_FDIV,   140
.equ TOK_RANGE,  141

.equ CODE_LIMIT,   0x9FFF00
.equ RODATA_LIMIT, 0x200000
.equ MAX_FNS,      512
.equ MAX_STRUCTS,  64
.equ MAX_FIELDS,   512
.equ MAX_LOCALS,   256
.equ MAX_LABELS,   128
.equ MAX_CALLS,    4096
.equ MAX_LBLFIX,   1024
.equ MAX_STRFIX,   1024
.equ MAX_LOOPS,    16
.equ MAX_EXITS,    32

// ---- macros ----------------------------------------------------------------
.macro LA reg, sym
    adrp \reg, \sym
    add \reg, \reg, :lo12:\sym
.endm
.macro LDG reg, sym
    adrp x9, \sym
    ldr \reg, [x9, :lo12:\sym]
.endm
.macro STG reg, sym
    adrp x9, \sym
    str \reg, [x9, :lo12:\sym]
.endm
// one instruction word into the output
.macro OUT word
    ldr w0, =\word
    bl emit_u32
.endm
.macro ENTER
    stp x29, x30, [sp, #-48]!
    mov x29, sp
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
.endm
.macro UNFRAME
    ldp x19, x20, [sp, #16]
    ldp x21, x22, [sp, #32]
    ldp x29, x30, [sp], #48
.endm
.macro LEAVE
    UNFRAME
    ret
.endm
// leave the frame and continue in another function, which returns to the caller of this one
.macro TAIL target
    UNFRAME
    b \target
.endm
.macro EXPECT ch
    mov x0, #\ch
    bl expect_char
.endm
// branch to "label" when the current token is the identifier "sym"
.macro ISKW sym, label
    LA x0, \sym
    bl tok_is
    cbnz x0, \label
.endm

.section .rodata
err_usage:     .ascii "[ERR_BOOT_006] usage: seed <input.vtra> -o <output>\n"
.equ err_usage_len, . - err_usage
err_boot_001:  .ascii "[ERR_BOOT_001] forbidden Language-1 construct in v0.0.0\n"
.equ err_boot_001_len, . - err_boot_001
err_boot_002:  .ascii "[ERR_BOOT_002] arena exhausted\n"
.equ err_boot_002_len, . - err_boot_002
err_boot_004:  .ascii "[ERR_BOOT_004] unresolved symbol or label\n"
.equ err_boot_004_len, . - err_boot_004
err_syntax:    .ascii "[ERR_BOOT_001] syntax error\n"
.equ err_syntax_len, . - err_syntax

flag_o:        .asciz "-o"
kw_lang:       .asciz "$lang"
kw_fn:         .asciz "$fn"
kw_var:        .asciz "$var"
kw_const:      .asciz "$const"
kw_struct:     .asciz "$struct"
kw_cls:        .asciz "$cls"
kw_mtd:        .asciz "$mtd"
kw_name:       .asciz "$name"
kw_cslf:       .asciz "$cslf"
kw_ret:        .asciz "$ret"
kw_if:         .asciz "$if"
kw_else:       .asciz "$else"
kw_while:      .asciz "$while"
kw_for:        .asciz "$for"
kw_loop:       .asciz "$loop"
kw_break:      .asciz "$break"
kw_continue:   .asciz "$continue"
kw_label:      .asciz "$label"
kw_jmp:        .asciz "$jmp"
kw_goto:       .asciz "$goto"
kw_true:       .asciz "true"
kw_false:      .asciz "false"
kw_main:       .asciz "main"
kw_vmem:       .asciz "$vmem"
kw_async:      .asciz "$async"
kw_routine:    .asciz "$routine"
kw_stmac:      .asciz "$stmac"
kw_gc:         .asciz "$gc"
kw_sys_exit:   .asciz "$sys_exit"
kw_sys_open:   .asciz "$sys_open"
kw_sys_read:   .asciz "$sys_read"
kw_sys_write:  .asciz "$sys_write"
kw_sys_close:  .asciz "$sys_close"
kw_sys_mmap:   .asciz "$sys_mmap"
kw_sys_fchmod: .asciz "$sys_fchmod"
kw_addr_of:    .asciz "addr_of"
kw_load_u8:    .asciz "load_u8"
kw_load_i64:   .asciz "load_i64"
kw_store_u8:   .asciz "store_u8"
kw_store_i64:  .asciz "store_i64"

ty_int8:       .asciz "int8"
ty_i8:         .asciz "i8"
ty_int16:      .asciz "int16"
ty_i16:        .asciz "i16"
ty_int32:      .asciz "int32"
ty_int:        .asciz "int"
ty_i32:        .asciz "i32"
ty_int64:      .asciz "int64"
ty_long:       .asciz "long"
ty_i64:        .asciz "i64"
ty_uint8:      .asciz "uint8"
ty_u8:         .asciz "u8"
ty_uint16:     .asciz "uint16"
ty_u16:        .asciz "u16"
ty_uint32:     .asciz "uint32"
ty_uint:       .asciz "uint"
ty_u32:        .asciz "u32"
ty_uint64:     .asciz "uint64"
ty_ulong:      .asciz "ulong"
ty_u64:        .asciz "u64"
ty_bool:       .asciz "bool"
ty_char8:      .asciz "char8"
ty_byte:       .asciz "byte"
ty_ptr:        .asciz "ptr"
ty_void:       .asciz "void"

// type names with width and signedness (2 means: not set here)
.section .data
.balign 8
type_table:
    .quad ty_int8, 8, 1,    ty_i8, 8, 1,      ty_int16, 16, 1,  ty_i16, 16, 1
    .quad ty_int32, 32, 1,  ty_int, 32, 1,    ty_i32, 32, 1,    ty_int64, 64, 1
    .quad ty_long, 64, 1,   ty_i64, 64, 1,    ty_uint8, 8, 0,   ty_u8, 8, 0
    .quad ty_byte, 8, 0,    ty_char8, 8, 0,   ty_bool, 8, 0,    ty_uint16, 16, 0
    .quad ty_u16, 16, 0,    ty_uint32, 32, 0, ty_uint, 32, 0,   ty_u32, 32, 0
    .quad ty_uint64, 64, 0, ty_ulong, 64, 0,  ty_u64, 64, 0,    ty_ptr, 64, 0
    .quad ty_void, 64, 0,   0, 0, 0

expr_width:     .quad 64
expr_signed:    .quad 1
cur_cls_idx:    .quad -1
tmp_type_w:     .quad 64
tmp_type_s:     .quad 1
tmp_type_st:    .quad -1

.section .bss
.balign 8
arena_base:     .skip 8
src_ptr:        .skip 8
in_path:        .skip 8
out_path:       .skip 8
cur_tok:        .skip 8
tok_val:        .skip 8
tok_len:        .skip 8
tok_str:        .skip 128
code_buf:       .skip 8
code_pos:       .skip 8
rodata_buf:     .skip 8
rodata_pos:     .skip 8
fn_count:       .skip 8
struct_count:   .skip 8
field_count:    .skip 8
local_count:    .skip 8
stack_slots:    .skip 8
label_count:    .skip 8
call_patch_cnt: .skip 8
lbl_patch_cnt:  .skip 8
str_patch_cnt:  .skip 8
loop_depth:     .skip 8
// functions: name[64], code_off(8), reserved(8)
fns_tbl:        .skip MAX_FNS * 80
// structs: name[64], field_count(8), is_cls(8)
structs_tbl:    .skip MAX_STRUCTS * 80
// fields: struct_idx(8), offset(8), name[64]
fields_tbl:     .skip MAX_FIELDS * 80
// locals: name[64], frame_off(8), width(8), signed(8), struct_idx(8)
locals_tbl:     .skip MAX_LOCALS * 96
// labels: name[64], code_off(8)
labels_tbl:     .skip MAX_LABELS * 72
// call fixups: code_off(8), name[64]
call_patches:   .skip MAX_CALLS * 72
// label fixups: code_off(8), label_idx(8)
lbl_patches:    .skip MAX_LBLFIX * 16
// string fixups: code_off(8), rodata_off(8)
str_patches:    .skip MAX_STRFIX * 16
// loops
loop_brk_cnt:   .skip MAX_LOOPS * 8
loop_cont_cnt:  .skip MAX_LOOPS * 8
loop_brk_offs:  .skip MAX_LOOPS * MAX_EXITS * 8
loop_cont_offs: .skip MAX_LOOPS * MAX_EXITS * 8
elf_hdr_buf:    .skip 424
ob_pin_cnt:     .skip 8
ob_pin_tbl:     .skip 4096
ob_zero_page:   .skip 4096
tmp_name:       .skip 128
tmp_cls_name:   .skip 128

.section .text
.global _start

// ============================================================================
// ENTRY
// ============================================================================
_start:
    mov x29, #0
    ldr x19, [sp]               // argc (OpenBSD matches Linux stack entry)
    add x20, sp, #8             // argv
    mov x21, #1
.Larg_loop:
    cmp x21, x19
    b.ge .Largs_done
    ldr x22, [x20, x21, lsl #3]
    mov x0, x22
    LA x1, flag_o
    bl str_eq
    cbz x0, .Lnot_o
    add x21, x21, #1
    cmp x21, x19
    b.ge fail_usage
    ldr x22, [x20, x21, lsl #3]
    STG x22, out_path
    b .Larg_next
.Lnot_o:
    STG x22, in_path
.Larg_next:
    add x21, x21, #1
    b .Larg_loop
.Largs_done:
    LDG x0, in_path
    cbz x0, fail_usage
    LDG x0, out_path
    cbz x0, fail_usage

    // mmap 32 MiB, read and write, private anonymous (BSD MAP_PRIVATE|MAP_ANON = 0x1002)
    mov x0, #0
    mov x1, #0x2000000
    mov x2, #3
    mov x3, #BSD_MAP_FLAGS
    mov x4, #-1
    mov x5, #0
    mov x8, #SYS_MMAP
.Lsys_mmap:
    svc #0
    dsb nsh
    isb
    b.cs fail_arena
    STG x0, arena_base
    STG x0, src_ptr
    add x1, x0, #0x400000
    STG x1, code_buf
    add x1, x0, #0xE00000
    STG x1, rodata_buf

    // open(in_path, O_RDONLY, 0)
    LDG x0, in_path
    mov x1, #0
    mov x2, #0
    mov x8, #SYS_OPEN
.Lsys_open_in:
    svc #0
    dsb nsh
    isb
    b.cs fail_usage
    mov x19, x0
    LDG x1, arena_base
    ldr x2, =0x3FFFFF
    mov x8, #SYS_READ
.Lsys_read:
    svc #0
    dsb nsh
    isb
    b.cs fail_usage
    LDG x1, arena_base
    strb wzr, [x1, x0]
    mov x0, x19
    mov x8, #SYS_CLOSE
.Lsys_close_in:
    svc #0
    dsb nsh
    isb

    // the start stub of the generated program (OpenBSD ARM64):
    //   ldr x0, [sp]; add x1, sp, #8; bl main; mov x8, #1; svc #0; dsb nsh; isb
    OUT 0xF94003E0
    OUT 0x910023E1
    LDG x0, code_pos
    LA x1, kw_main
    bl add_call_patch
    OUT 0x94000000
    OUT 0xD2800028
    mov x0, #1
    bl ob_pin_add
    OUT 0xD4000001
    OUT 0xD503379F
    OUT 0xD5033FDF

    bl next_tok
.Ltop_loop:
    LDG x0, cur_tok
    cbz x0, .Ltop_done          // TOK_EOF
    bl parse_top_decl
    b .Ltop_loop
.Ltop_done:
    bl resolve_all_calls
    bl resolve_all_strings
    bl write_elf64_output
    mov x0, #0
    mov x8, #SYS_EXIT
.Lsys_exit0:
    svc #0
    dsb nsh
    isb

fail_usage:
    LA x1, err_usage
    mov x2, #err_usage_len
    b die_msg
fail_boot_001:
    LA x1, err_boot_001
    mov x2, #err_boot_001_len
    b die_msg
fail_arena:
    LA x1, err_boot_002
    mov x2, #err_boot_002_len
    b die_msg
fail_boot_004:
    LA x1, err_boot_004
    mov x2, #err_boot_004_len
    b die_msg
fail_syntax:
    LA x1, err_syntax
    mov x2, #err_syntax_len
die_msg:
    mov x0, #2
    mov x8, #SYS_WRITE
.Lsys_wrerr:
    svc #0
    dsb nsh
    isb
    mov x0, #1
    mov x8, #SYS_EXIT
.Lsys_exit1:
    svc #0
    dsb nsh
    isb
.ltorg

// ============================================================================
// STRINGS (leaf functions: scratch registers only)
// ============================================================================
// str_eq(x0, x1) -> x0 = 1 when the two strings are equal
str_eq:
    mov x10, #0
.Lseq_lp:
    ldrb w11, [x0, x10]
    ldrb w12, [x1, x10]
    cmp w11, w12
    b.ne .Lseq_no
    cbz w11, .Lseq_yes
    add x10, x10, #1
    b .Lseq_lp
.Lseq_yes:
    mov x0, #1
    ret
.Lseq_no:
    mov x0, #0
    ret

// str_copy(x0 = destination, x1 = source): at most 63 bytes and a terminating zero
str_copy:
    mov x10, #0
.Lscp_lp:
    ldrb w11, [x1, x10]
    strb w11, [x0, x10]
    cbz w11, .Lscp_done
    add x10, x10, #1
    cmp x10, #63
    b.lt .Lscp_lp
    strb wzr, [x0, #63]
.Lscp_done:
    ret

// ============================================================================
// LEXER (part of seed.s)
// ============================================================================
// tok_is(x0 = text) -> x0 = 1 when the current token is that identifier
tok_is:
    LDG x10, cur_tok
    cmp x10, #TOK_IDENT
    b.ne .Ltis_no
    LA x1, tok_str
    b str_eq
.Ltis_no:
    mov x0, #0
    ret

// expect_char(x0 = token): the current token must be it, and is consumed
expect_char:
    LDG x10, cur_tok
    cmp x10, x0
    b.ne fail_syntax
    b next_tok

// x10 = source position, w11 = current byte
next_tok:
    LDG x10, src_ptr
.Lskip_ws:
    ldrb w11, [x10]
    cbz w11, .Ltok_eof
    cmp w11, #' '
    b.eq .Lws_inc
    cmp w11, #9
    b.eq .Lws_inc
    cmp w11, #10
    b.eq .Lws_inc
    cmp w11, #13
    b.eq .Lws_inc
    cmp w11, #'#'
    b.eq .Lskip_comment
    b .Lgot_char
.Lws_inc:
    add x10, x10, #1
    b .Lskip_ws
.Lskip_comment:
    add x10, x10, #1
    ldrb w11, [x10]
    cbz w11, .Ltok_eof
    cmp w11, #10
    b.ne .Lskip_comment
    add x10, x10, #1
    b .Lskip_ws
.Ltok_eof:
    mov x12, #TOK_EOF
    b .Ltok_done
// x10 = position after the token, x12 = token
.Ltok_done:
    STG x10, src_ptr
    STG x12, cur_tok
    ret

.Lgot_char:
    cmp w11, #'"'
    b.ne .Lchk_num
    // string literal: at most 120 bytes are kept
    add x10, x10, #1
    mov x13, #0
    LA x14, tok_str
.Lstr_lp:
    ldrb w11, [x10]
    cbz w11, fail_syntax
    cmp w11, #'"'
    b.eq .Lstr_end
    cmp w11, #92
    b.ne .Lstr_store
    add x10, x10, #1
    ldrb w11, [x10]
    cbz w11, fail_syntax
    cmp w11, #'n'
    b.ne .Lse_r
    mov w11, #10
    b .Lstr_store
.Lse_r:
    cmp w11, #'r'
    b.ne .Lse_t
    mov w11, #13
    b .Lstr_store
.Lse_t:
    cmp w11, #'t'
    b.ne .Lse_zero
    mov w11, #9
    b .Lstr_store
.Lse_zero:
    cmp w11, #'0'
    b.ne .Lstr_store
    mov w11, #0
.Lstr_store:
    cmp x13, #120
    b.ge .Lstr_skip
    strb w11, [x14, x13]
    add x13, x13, #1
.Lstr_skip:
    add x10, x10, #1
    b .Lstr_lp
.Lstr_end:
    add x10, x10, #1
    strb wzr, [x14, x13]
    STG x13, tok_len
    mov x12, #TOK_STR
    b .Ltok_done

.Lchk_num:
    sub w12, w11, #'0'
    cmp w12, #9
    b.hi .Lchk_ident
    mov x13, #0                 // value
    cmp w11, #'0'
    b.ne .Ldec_lp
    ldrb w12, [x10, #1]
    orr w12, w12, #32
    cmp w12, #'x'
    b.ne .Ldec_lp
    add x10, x10, #2
.Lhex_lp:
    ldrb w11, [x10]
    cmp w11, #'_'
    b.eq .Lhex_skip
    sub w12, w11, #'0'
    cmp w12, #9
    b.ls .Lhex_acc
    sub w12, w11, #'a'
    cmp w12, #5
    b.hi .Lhex_upper
    add w12, w12, #10
    b .Lhex_acc
.Lhex_upper:
    sub w12, w11, #'A'
    cmp w12, #5
    b.hi .Lnum_done
    add w12, w12, #10
.Lhex_acc:
    lsl x13, x13, #4
    add x13, x13, x12
.Lhex_skip:
    add x10, x10, #1
    b .Lhex_lp
.Ldec_lp:
    ldrb w11, [x10]
    cmp w11, #'_'
    b.eq .Ldec_skip
    sub w12, w11, #'0'
    cmp w12, #9
    b.hi .Lnum_done
    mov x14, #10
    mul x13, x13, x14
    add x13, x13, x12
.Ldec_skip:
    add x10, x10, #1
    b .Ldec_lp
.Lnum_done:
    STG x13, tok_val
    mov x12, #TOK_NUM
    b .Ltok_done

.Lchk_ident:
    cmp w11, #'$'
    b.eq .Lid_start
    cmp w11, #'_'
    b.eq .Lid_start
    orr w12, w11, #32
    sub w12, w12, #'a'
    cmp w12, #25
    b.hi .Lchk_ops
.Lid_start:
    LA x14, tok_str
    strb w11, [x14]
    mov x13, #1
    add x10, x10, #1
.Lid_lp:
    ldrb w11, [x10]
    cmp w11, #'_'
    b.eq .Lid_add
    sub w12, w11, #'0'
    cmp w12, #9
    b.ls .Lid_add
    orr w12, w11, #32
    sub w12, w12, #'a'
    cmp w12, #25
    b.hi .Lid_end
.Lid_add:
    cmp x13, #62
    b.ge .Lid_skip
    strb w11, [x14, x13]
    add x13, x13, #1
.Lid_skip:
    add x10, x10, #1
    b .Lid_lp
.Lid_end:
    strb wzr, [x14, x13]
    STG x13, tok_len
    mov x12, #TOK_IDENT
    STG x10, src_ptr
    STG x12, cur_tok
    // names of the form __x__ and the forbidden Language-1 words
    cmp x13, #5
    b.lt .Lchk_forbidden
    ldrb w11, [x14]
    cmp w11, #'_'
    b.ne .Lchk_forbidden
    ldrb w11, [x14, #1]
    cmp w11, #'_'
    b.ne .Lchk_forbidden
    sub x15, x13, #1
    ldrb w11, [x14, x15]
    cmp w11, #'_'
    b.ne .Lchk_forbidden
    sub x15, x13, #2
    ldrb w11, [x14, x15]
    cmp w11, #'_'
    b.eq fail_boot_001
.Lchk_forbidden:
    ENTER
    LA x0, kw_vmem
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_async
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_routine
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_stmac
    bl tok_is
    cbnz x0, fail_boot_001
    LA x0, kw_gc
    bl tok_is
    cbnz x0, fail_boot_001
    LEAVE

// operators: w11 = first byte, w13 = second, w14 = third (read only while the bytes before are not zero)
.Lchk_ops:
    ldrb w13, [x10, #1]
    mov w14, #0
    cbz w13, .Lops_table
    ldrb w14, [x10, #2]
.Lops_table:
    cmp w11, #'<'
    b.ne .Lchk_gt
    cmp w13, #'-'
    mov x12, #TOK_ASSIGN
    b.eq .Ltake_two
    cmp w13, #'&'
    b.ne .Lchk_le
    cmp w14, #'s'
    mov x12, #TOK_SHL
    b.eq .Ltake_three
    cmp w14, #'r'
    mov x12, #TOK_ROL
    b.eq .Ltake_three
.Lchk_le:
    cmp w13, #'='
    mov x12, #TOK_LE
    b.eq .Ltake_two
    b .Lsingle
.Lchk_gt:
    cmp w11, #'>'
    b.ne .Lchk_minus
    cmp w13, #'&'
    b.ne .Lchk_ge
    cmp w14, #'s'
    mov x12, #TOK_SHR
    b.eq .Ltake_three
    cmp w14, #'r'
    mov x12, #TOK_ROR
    b.eq .Ltake_three
.Lchk_ge:
    cmp w13, #'='
    mov x12, #TOK_GE
    b.eq .Ltake_two
    b .Lsingle
.Lchk_minus:
    cmp w11, #'-'
    b.ne .Lchk_eq
    cmp w13, #'>'
    mov x12, #TOK_ARROW
    b.eq .Ltake_two
    b .Lsingle
.Lchk_eq:
    cmp w11, #'='
    b.ne .Lchk_ne
    cmp w13, #'='
    mov x12, #TOK_EQ
    b.eq .Ltake_two
    b .Lsingle
.Lchk_ne:
    cmp w11, #'!'
    b.ne .Lchk_amp
    cmp w13, #'='
    mov x12, #TOK_NE
    b.eq .Ltake_two
    b .Lsingle
.Lchk_amp:
    cmp w11, #'&'
    b.ne .Lchk_bar
    cmp w13, #'&'
    mov x12, #TOK_AND
    b.eq .Ltake_two
    b .Lsingle
.Lchk_bar:
    cmp w11, #'|'
    b.ne .Lchk_slash
    cmp w13, #'|'
    mov x12, #TOK_OR
    b.eq .Ltake_two
    b .Lsingle
.Lchk_slash:
    cmp w11, #'/'
    b.ne .Lchk_dot
    cmp w13, #'/'
    mov x12, #TOK_FDIV
    b.eq .Ltake_two
    b .Lsingle
.Lchk_dot:
    cmp w11, #'.'
    b.ne .Lsingle
    cmp w13, #'.'
    mov x12, #TOK_RANGE
    b.eq .Ltake_two
.Lsingle:
    uxtb x12, w11
    add x10, x10, #1
    b .Ltok_done
.Ltake_two:
    add x10, x10, #2
    b .Ltok_done
.Ltake_three:
    add x10, x10, #3
    b .Ltok_done
.ltorg


// ============================================================================
// OUTPUT, PATCHES AND SYMBOL TABLES (part of seed.s)
// ============================================================================
// emit_u32(w0 = instruction word); leaf
emit_u32:
    LDG x10, code_pos
    ldr x11, =CODE_LIMIT
    cmp x10, x11
    b.ge fail_arena
    LDG x11, code_buf
    str w0, [x11, x10]
    add x10, x10, #4
    STG x10, code_pos
    ret

// emit_imm(x0 = register, x1 = value): movz and three movk, always four words
emit_imm:
    ENTER
    mov x19, x0
    mov x20, x1
    and x0, x20, #0xFFFF
    lsl x0, x0, #5
    ldr x10, =0xD2800000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    ubfx x0, x20, #16, #16
    lsl x0, x0, #5
    ldr x10, =0xF2A00000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    ubfx x0, x20, #32, #16
    lsl x0, x0, #5
    ldr x10, =0xF2C00000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    ubfx x0, x20, #48, #16
    lsl x0, x0, #5
    ldr x10, =0xF2E00000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    LEAVE

// patch_branch(x0 = position of a b, bl or cbz placeholder, x1 = target position); leaf
patch_branch:
    LDG x10, code_buf
    ldr w11, [x10, x0]
    sub x12, x1, x0
    asr x12, x12, #2
    lsr w13, w11, #24
    and w13, w13, #0x7F
    cmp w13, #0x14
    b.ne .Lpb_conditional
    and w12, w12, #0x3FFFFFF
    orr w11, w11, w12
    str w11, [x10, x0]
    ret
.Lpb_conditional:
    and w12, w12, #0x7FFFF
    orr w11, w11, w12, lsl #5
    str w11, [x10, x0]
    ret

// patch_imm16(x0 = position of a movz or movk with an empty field, x1 = value, its low sixteen bits are used); leaf
patch_imm16:
    LDG x10, code_buf
    ldr w11, [x10, x0]
    and w12, w1, #0xFFFF
    orr w11, w11, w12, lsl #5
    str w11, [x10, x0]
    ret

// branch_here(x0 = position of a placeholder): its target is the current position
branch_here:
    LDG x1, code_pos
    b patch_branch

// emit_branch_to(x0 = target position): an unconditional branch backwards
emit_branch_to:
    ENTER
    mov x19, x0
    LDG x20, code_pos
    OUT 0x14000000
    mov x0, x20
    mov x1, x19
    bl patch_branch
    LEAVE

// find_name(x0 = table, x1 = stride, x2 = offset of the name in a record, x3 = count, x4 = name) -> index or -1
find_name:
    ENTER
    add x19, x0, x2             // name of the first record
    mov x20, x1
    mov x21, x3
    mov x22, #0
    mov x15, x4
.Lfn_lp:
    cmp x22, x21
    b.ge .Lfn_none
    mul x0, x22, x20
    add x0, x0, x19
    mov x1, x15
    bl str_eq                   // leaves x15 alone
    cbnz x0, .Lfn_hit
    add x22, x22, #1
    b .Lfn_lp
.Lfn_hit:
    mov x0, x22
    LEAVE
.Lfn_none:
    mov x0, #-1
    LEAVE

// add_fn(x0 = name): records the function at the current position
add_fn:
    ENTER
    mov x1, x0
    LDG x19, fn_count
    cmp x19, #MAX_FNS
    b.ge fail_arena
    mov x10, #80
    mul x20, x19, x10
    LA x10, fns_tbl
    add x20, x20, x10
    mov x0, x20
    bl str_copy
    LDG x10, code_pos
    str x10, [x20, #64]
    add x19, x19, #1
    STG x19, fn_count
    LEAVE

// add_call_patch(x0 = position of a bl, x1 = name)
add_call_patch:
    ENTER
    mov x19, x0
    mov x20, x1
    LDG x21, call_patch_cnt
    cmp x21, #MAX_CALLS
    b.ge fail_arena
    mov x10, #72
    mul x22, x21, x10
    LA x10, call_patches
    add x22, x22, x10
    str x19, [x22]
    add x0, x22, #8
    mov x1, x20
    bl str_copy
    add x21, x21, #1
    STG x21, call_patch_cnt
    LEAVE

resolve_all_calls:
    ENTER
    mov x19, #0
.Lrc_lp:
    LDG x10, call_patch_cnt
    cmp x19, x10
    b.ge .Lrc_done
    mov x10, #72
    mul x20, x19, x10
    LA x10, call_patches
    add x20, x20, x10
    LA x0, fns_tbl
    mov x1, #80
    mov x2, #0
    LDG x3, fn_count
    add x4, x20, #8
    bl find_name
    tbnz x0, #63, fail_boot_004
    mov x10, #80
    mul x0, x0, x10
    LA x10, fns_tbl
    add x10, x10, x0
    ldr x1, [x10, #64]
    ldr x0, [x20]
    bl patch_branch
    add x19, x19, #1
    b .Lrc_lp
.Lrc_done:
    LEAVE

// add_str_patch(x0 = position of the four words, x1 = offset in the string data); leaf
add_str_patch:
    LDG x10, str_patch_cnt
    cmp x10, #MAX_STRFIX
    b.ge fail_arena
    LA x11, str_patches
    add x11, x11, x10, lsl #4
    stp x0, x1, [x11]
    add x10, x10, #1
    STG x10, str_patch_cnt
    ret

// OpenBSD: strings sit in a separate 64 KiB-aligned PF_R segment after the 424-byte header + code
resolve_all_strings:
    ENTER
    mov x19, #0
.Lrs_lp:
    LDG x10, str_patch_cnt
    cmp x19, x10
    b.ge .Lrs_done
    LA x10, str_patches
    add x10, x10, x19, lsl #4
    ldr x20, [x10]              // position
    ldr x21, [x10, #8]          // offset
    LDG x10, code_pos
    add x10, x10, #424
    ldr x11, =65535
    add x10, x10, x11
    bic x10, x10, x11
    ldr x11, =0x400000
    add x10, x10, x11
    add x21, x21, x10
    mov x0, x20
    mov x1, x21
    bl patch_imm16
    add x0, x20, #4
    lsr x1, x21, #16
    bl patch_imm16
    add x0, x20, #8
    lsr x1, x21, #32
    bl patch_imm16
    add x0, x20, #12
    lsr x1, x21, #48
    bl patch_imm16
    add x19, x19, #1
    b .Lrs_lp
.Lrs_done:
    LEAVE

// find_struct(x0 = name) -> index or -1
find_struct:
    mov x4, x0
    LA x0, structs_tbl
    mov x1, #80
    mov x2, #0
    LDG x3, struct_count
    b find_name

// struct_rec(x0 = index) -> address of the record; leaf
struct_rec:
    mov x10, #80
    mul x0, x0, x10
    LA x10, structs_tbl
    add x0, x0, x10
    ret

// add_struct(x0 = name) -> index
add_struct:
    ENTER
    mov x20, x0
    LDG x19, struct_count
    cmp x19, #MAX_STRUCTS
    b.ge fail_arena
    mov x0, x19
    bl struct_rec
    mov x21, x0
    mov x1, x20
    bl str_copy
    str xzr, [x21, #64]
    str xzr, [x21, #72]
    add x10, x19, #1
    STG x10, struct_count
    mov x0, x19
    LEAVE

// add_field(x0 = struct index, x1 = name, x2 = byte offset)
add_field:
    ENTER
    mov x19, x0
    mov x20, x1
    mov x21, x2
    LDG x22, field_count
    cmp x22, #MAX_FIELDS
    b.ge fail_arena
    mov x10, #80
    mul x0, x22, x10
    LA x10, fields_tbl
    add x0, x0, x10
    str x19, [x0]
    str x21, [x0, #8]
    add x0, x0, #16
    mov x1, x20
    bl str_copy
    add x22, x22, #1
    STG x22, field_count
    LEAVE

// find_field(x0 = struct index, x1 = name) -> byte offset or -1
find_field:
    ENTER
    mov x19, x0
    mov x20, x1
    mov x21, #0
.Lffld_lp:
    LDG x10, field_count
    cmp x21, x10
    b.ge .Lffld_none
    mov x10, #80
    mul x22, x21, x10
    LA x10, fields_tbl
    add x22, x22, x10
    ldr x10, [x22]
    cmp x10, x19
    b.ne .Lffld_next
    add x0, x22, #16
    mov x1, x20
    bl str_eq
    cbnz x0, .Lffld_hit
.Lffld_next:
    add x21, x21, #1
    b .Lffld_lp
.Lffld_hit:
    ldr x0, [x22, #8]
    LEAVE
.Lffld_none:
    mov x0, #-1
    LEAVE

// local_rec(x0 = index) -> address of the record; leaf
local_rec:
    mov x10, #96
    mul x0, x0, x10
    LA x10, locals_tbl
    add x0, x0, x10
    ret

// find_local(x0 = name) -> index or -1, the newest first
find_local:
    ENTER
    mov x20, x0
    LDG x19, local_count
.Lfl_lp:
    subs x19, x19, #1
    b.mi .Lfl_none
    mov x0, x19
    bl local_rec
    mov x1, x20
    bl str_eq
    cbz x0, .Lfl_lp
    mov x0, x19
    LEAVE
.Lfl_none:
    mov x0, #-1
    LEAVE

// local_named(x0 = name) -> address of the record of that local; the name must be known
local_named:
    ENTER
    bl find_local
    tbnz x0, #63, fail_boot_004
    bl local_rec
    LEAVE

// add_local(x0 = name, x1 = slots, x2 = width, x3 = signed, x4 = struct index) -> frame offset (the lowest slot)
add_local:
    ENTER
    mov x19, x1
    mov x20, x2
    mov x21, x3
    mov x22, x4
    mov x1, x0
    LDG x0, local_count
    cmp x0, #MAX_LOCALS
    b.ge fail_arena
    bl local_rec
    str x0, [sp, #-16]!
    bl str_copy
    ldr x11, [sp], #16
    LDG x10, stack_slots
    add x10, x10, x19
    STG x10, stack_slots
    lsl x10, x10, #3
    str x10, [x11, #64]
    str x20, [x11, #72]
    str x21, [x11, #80]
    str x22, [x11, #88]
    LDG x12, local_count
    add x12, x12, #1
    STG x12, local_count
    mov x0, x10
    LEAVE

// get_or_add_label(x0 = name) -> address of the record
get_or_add_label:
    ENTER
    mov x19, x0
    mov x4, x0
    LA x0, labels_tbl
    mov x1, #72
    mov x2, #0
    LDG x3, label_count
    bl find_name
    tbz x0, #63, .Lgl_known
    LDG x0, label_count
    cmp x0, #MAX_LABELS
    b.ge fail_arena
    add x10, x0, #1
    STG x10, label_count
    mov x10, #72
    mul x20, x0, x10
    LA x10, labels_tbl
    add x20, x20, x10
    mov x0, x20
    mov x1, x19
    bl str_copy
    mov x10, #-1
    str x10, [x20, #64]
    mov x0, x20
    LEAVE
.Lgl_known:
    mov x10, #72
    mul x0, x0, x10
    LA x10, labels_tbl
    add x0, x0, x10
    LEAVE

// add_lbl_patch(x0 = position of a b placeholder, x1 = address of the label record); leaf
add_lbl_patch:
    LDG x10, lbl_patch_cnt
    cmp x10, #MAX_LBLFIX
    b.ge fail_arena
    LA x11, lbl_patches
    add x11, x11, x10, lsl #4
    stp x0, x1, [x11]
    add x10, x10, #1
    STG x10, lbl_patch_cnt
    ret

resolve_fn_labels:
    ENTER
    mov x19, #0
.Lrfl_lp:
    LDG x10, lbl_patch_cnt
    cmp x19, x10
    b.ge .Lrfl_done
    LA x10, lbl_patches
    add x10, x10, x19, lsl #4
    ldr x0, [x10]
    ldr x11, [x10, #8]
    ldr x1, [x11, #64]
    tbnz x1, #63, fail_boot_004
    bl patch_branch
    add x19, x19, #1
    b .Lrfl_lp
.Lrfl_done:
    LEAVE
.ltorg

// ============================================================================
// FRAME ACCESS: x16 = x29 - offset, in four words for every offset
// ============================================================================
// emit_ea(x0 = frame offset)
emit_ea:
    ENTER
    mov x19, x0
    and x0, x19, #0xFFFF
    lsl x0, x0, #5
    ldr x10, =0xD2800010        // movz x16
    orr x0, x0, x10
    bl emit_u32
    ubfx x0, x19, #16, #16
    lsl x0, x0, #5
    ldr x10, =0xF2A00010        // movk x16, lsl 16
    orr x0, x0, x10
    bl emit_u32
    OUT 0xCB1003B0              // sub x16, x29, x16
    LEAVE

// emit_load_local(x0 = offset): ldr x0, [x16]
emit_load_local:
    ENTER
    bl emit_ea
    OUT 0xF9400200
    LEAVE

// emit_store_local(x0 = offset): str x0, [x16]
emit_store_local:
    ENTER
    bl emit_ea
    OUT 0xF9000200
    LEAVE

// emit_addr_local(x0 = offset): mov x0, x16
emit_addr_local:
    ENTER
    bl emit_ea
    OUT 0xAA1003E0
    LEAVE

// emit_epilogue: mov sp, x29; ldp x29, x30, [sp], #16; ret
emit_epilogue:
    ENTER
    OUT 0x910003BF
    OUT 0xA8C17BFD
    OUT 0xD65F03C0
    LEAVE

// ob_pin_add(x0 = sysno): record current emitted svc #0 address in OpenBSD pin table (at most 2 per sysno)
ob_pin_add:
    LDG x10, ob_pin_cnt
    LA x11, ob_pin_tbl
    mov x12, #0
    mov x13, #0
.Lopa_chk:
    cmp x12, x10
    b.ge .Lopa_add
    add x14, x11, x12, lsl #3
    ldr w15, [x14, #4]
    cmp w15, w0
    b.ne .Lopa_nxt
    add x13, x13, #1
.Lopa_nxt:
    add x12, x12, #1
    b .Lopa_chk
.Lopa_add:
    cmp x13, #2
    b.ge .Lopa_done
    cmp x10, #511
    b.ge .Lopa_done
    LDG x14, code_pos
    ldr x15, =0x4001A8
    add x14, x14, x15
    add x12, x11, x10, lsl #3
    str w14, [x12]
    str w0, [x12, #4]
    add x10, x10, #1
    STG x10, ob_pin_cnt
.Lopa_done:
    ret

// ob_write_zeros(x0 = fd, x1 = count): write count zero bytes in 4096-byte chunks
ob_write_zeros:
    ENTER
    mov x19, x0
    mov x20, x1
.Lowz_lp:
    cmp x20, #0
    b.le .Lowz_done
    mov x2, x20
    cmp x2, #4096
    b.le .Lowz_go
    mov x2, #4096
.Lowz_go:
    mov x0, x19
    LA x1, ob_zero_page
    mov x21, x2
    mov x8, #SYS_WRITE
    svc #0
    dsb nsh
    isb
    sub x20, x20, x21
    b .Lowz_lp
.Lowz_done:
    LEAVE

// ============================================================================
// DETERMINISTIC ELF64 EXECUTABLE WRITER (OpenBSD AArch64)
// ============================================================================
write_elf64_output:
    ENTER
    LA x19, elf_hdr_buf
    mov x10, #0
.Lz_lp:
    str xzr, [x19, x10, lsl #3]
    add x10, x10, #1
    cmp x10, #53
    b.lt .Lz_lp

    // Layout: 424-byte header + code -> 64 KiB aligned PF_R rodata (>=16 bytes) -> 8-byte aligned pin table
    LDG x21, code_pos
    add x21, x21, #424          // x21 = code_end
    ldr x10, =65535
    add x22, x21, x10
    bic x22, x22, x10           // x22 = ro_off
    LDG x11, rodata_pos
    cmp x11, #16
    b.ge .Lob_rosz
    mov x11, #16
.Lob_rosz:
    add x12, x22, x11           // x12 = ro_end
    add x13, x12, #7
    bic x13, x13, #7            // x13 = pin_off
    LDG x14, ob_pin_cnt
    lsl x14, x14, #3            // x14 = pin_sz
    stp x11, x12, [sp, #-32]!   // [sp]=ro_sz, [sp+8]=ro_end
    stp x13, x14, [sp, #16]     // [sp+16]=pin_off, [sp+24]=pin_sz

    ldr w10, =0x464C457F        // magic
    str w10, [x19]
    mov w10, #2                 // 64 bit
    strb w10, [x19, #4]
    mov w10, #1
    strb w10, [x19, #5]
    strb w10, [x19, #6]
    mov w10, #2                 // ET_EXEC
    strh w10, [x19, #16]
    mov w10, #0xB7              // EM_AARCH64
    strh w10, [x19, #18]
    mov w10, #1
    str w10, [x19, #20]
    ldr x10, =0x4001A8
    str x10, [x19, #24]         // e_entry
    mov x10, #64
    str x10, [x19, #32]         // e_phoff
    mov w10, #64
    strh w10, [x19, #52]
    mov w10, #56
    strh w10, [x19, #54]
    mov w10, #6                 // e_phnum = 6
    strh w10, [x19, #56]

    // Phdr[0]: PT_LOAD code (PF_R | PF_X)
    mov w10, #1
    str w10, [x19, #64]
    mov w10, #5
    str w10, [x19, #68]
    mov x10, #0x400000
    str x10, [x19, #80]
    str x10, [x19, #88]
    str x21, [x19, #96]
    str x21, [x19, #104]
    mov x10, #0x10000
    str x10, [x19, #112]

    // Phdr[1]: PT_LOAD rodata (PF_R only, non-executable, >= 16 bytes)
    mov w10, #1
    str w10, [x19, #120]
    mov w10, #4
    str w10, [x19, #124]
    str x22, [x19, #128]
    ldr x10, =0x400000
    add x10, x10, x22
    str x10, [x19, #136]
    str x10, [x19, #144]
    str x11, [x19, #152]
    str x11, [x19, #160]
    mov x10, #0x10000
    str x10, [x19, #168]

    // Phdr[2]: PT_GNU_STACK (PF_R | PF_W)
    ldr w10, =0x6474E551
    str w10, [x19, #176]
    mov w10, #6
    str w10, [x19, #180]
    mov x10, #16
    str x10, [x19, #224]

    // Phdr[3]: PT_NOTE (OpenBSD ident note at +400)
    mov w10, #4
    str w10, [x19, #232]
    mov w10, #4
    str w10, [x19, #236]
    mov x10, #400
    str x10, [x19, #240]
    ldr x10, =0x400190
    str x10, [x19, #248]
    str x10, [x19, #256]
    mov x10, #24
    str x10, [x19, #264]
    str x10, [x19, #272]
    mov x10, #4
    str x10, [x19, #280]

    // Phdr[4]: PT_OPENBSD_SYSCALLS (0x65A3DBE9)
    ldr w10, =0x65A3DBE9
    str w10, [x19, #288]
    mov w10, #4
    str w10, [x19, #292]
    str x13, [x19, #296]
    str x14, [x19, #320]
    mov x10, #4
    str x10, [x19, #336]

    // Phdr[5]: PT_OPENBSD_NOBTCFI (0x65A3DBE8)
    ldr w10, =0x65A3DBE8
    str w10, [x19, #344]

    // OpenBSD identity note at +400
    mov w10, #8
    str w10, [x19, #400]
    mov w10, #4
    str w10, [x19, #404]
    mov w10, #1
    str w10, [x19, #408]
    ldr w10, =0x6E65704F        // "Open"
    str w10, [x19, #412]
    ldr w10, =0x00445342        // "BSD\0"
    str w10, [x19, #416]
    str wzr, [x19, #420]

    LDG x0, out_path
    mov x1, #BSD_O_OUT
    mov x2, #0x1ED
    mov x8, #SYS_OPEN
.Lsys_open_out:
    svc #0
    dsb nsh
    isb
    b.cs fail_usage
    mov x20, x0

    // Write 424-byte header
    mov x1, x19
    mov x2, #424
    mov x8, #SYS_WRITE
.Lsys_wr_hdr:
    svc #0
    dsb nsh
    isb

    // Write code
    mov x0, x20
    LDG x1, code_buf
    LDG x2, code_pos
    mov x8, #SYS_WRITE
    svc #0
    dsb nsh
    isb

    // Write zero padding from code_end (x21) to ro_off (x22)
    mov x0, x20
    sub x1, x22, x21
    bl ob_write_zeros

    // Write rodata
    LDG x2, rodata_pos
    cbz x2, .Lob_ropad
    mov x0, x20
    LDG x1, rodata_buf
    mov x8, #SYS_WRITE
    svc #0
    dsb nsh
    isb
.Lob_ropad:
    ldp x11, x12, [sp]          // x11=ro_sz, x12=ro_end
    LDG x10, rodata_pos
    sub x1, x11, x10
    mov x0, x20
    bl ob_write_zeros

    // Write pad2 from ro_end to pin_off
    ldp x11, x12, [sp]
    ldp x13, x14, [sp, #16]
    mov x0, x20
    sub x1, x13, x12
    bl ob_write_zeros

    // Write pin table
    ldp x13, x14, [sp, #16]
    add sp, sp, #32
    cbz x14, .Lwe_mode
    mov x0, x20
    LA x1, ob_pin_tbl
    mov x2, x14
    mov x8, #SYS_WRITE
    svc #0
    dsb nsh
    isb
.Lwe_mode:
    mov x0, x20
    mov x1, #0x1ED
    mov x8, #SYS_FCHMOD
.Lsys_fchmod:
    svc #0
    dsb nsh
    isb
    mov x0, x20
    mov x8, #SYS_CLOSE
.Lsys_close_out:
    svc #0
    dsb nsh
    isb
    LEAVE
.ltorg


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


// ============================================================================
// STATEMENTS (part of seed.s)
// ============================================================================
parse_block:
    ENTER
    EXPECT '{'
.Lpb_lp:
    LDG x10, cur_tok
    cmp x10, #'}'
    b.eq .Lpb_done
    bl parse_stmt
    b .Lpb_lp
.Lpb_done:
    TAIL next_tok

parse_stmt:
    ENTER
    ISKW kw_var, .Lgo_var
    ISKW kw_const, .Lgo_var
    ISKW kw_ret, .Lgo_ret
    ISKW kw_if, .Lgo_if
    ISKW kw_while, .Lgo_while
    ISKW kw_for, .Lgo_for
    ISKW kw_loop, .Lgo_loop
    ISKW kw_break, .Lgo_break
    ISKW kw_continue, .Lgo_continue
    ISKW kw_label, .Lgo_label
    ISKW kw_jmp, .Lgo_jmp
    ISKW kw_goto, .Lgo_jmp
    ISKW kw_store_u8, .Lgo_store_u8
    ISKW kw_store_i64, .Lgo_store_i64
    ISKW kw_sys_exit, .Lgo_sys_exit
    ISKW kw_sys_open, .Lgo_sys_expr
    ISKW kw_sys_read, .Lgo_sys_expr
    ISKW kw_sys_write, .Lgo_sys_expr
    ISKW kw_sys_close, .Lgo_sys_expr
    ISKW kw_sys_mmap, .Lgo_sys_expr
    ISKW kw_sys_fchmod, .Lgo_sys_expr
    // a label, an assignment, a field assignment, a method call or a call
    LDG x10, cur_tok
    cmp x10, #TOK_IDENT
    b.ne fail_syntax
    TAIL st_name
.Lgo_var:
    TAIL st_var
.Lgo_ret:
    TAIL st_ret
.Lgo_if:
    TAIL st_if
.Lgo_while:
    TAIL st_while
.Lgo_for:
    TAIL st_for
.Lgo_loop:
    TAIL st_loop
.Lgo_break:
    TAIL st_break
.Lgo_continue:
    TAIL st_continue
.Lgo_label:
    TAIL st_label
.Lgo_jmp:
    TAIL st_jmp
.Lgo_store_u8:
    TAIL st_store_u8
.Lgo_store_i64:
    TAIL st_store_i64
.Lgo_sys_exit:
    TAIL st_sys_exit
.Lgo_sys_expr:
    TAIL st_sys_expr
.ltorg

// assign(x0 = name): "<- expression" has been read up to the expression; stores into the local of that name
st_assign:
    ENTER
    sub sp, sp, #64
    mov x1, x0
    mov x0, sp
    bl str_copy
    bl parse_expr
    mov x0, sp
    bl local_named
    ldr x0, [x0, #64]
    bl emit_store_local
    add sp, sp, #64
    LEAVE

st_name:
    ENTER
    LA x0, tmp_name
    LA x1, tok_str
    bl str_copy
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lsn_not_label
    bl next_tok
    LA x0, tmp_name
    bl get_or_add_label
    LDG x10, code_pos
    str x10, [x0, #64]
    LEAVE
.Lsn_not_label:
    cmp x10, #'.'
    b.eq .Lsn_dot
    cmp x10, #TOK_ASSIGN
    b.eq .Lsn_assign
    cmp x10, #'('
    b.ne fail_syntax
    bl emit_fn_call
    EXPECT ';'
    LEAVE
.Lsn_assign:
    bl next_tok
    LA x0, tmp_name
    bl st_assign
    EXPECT ';'
    LEAVE
.Lsn_dot:
    bl next_tok
    LA x0, tmp_cls_name         // the member
    LA x1, tok_str
    bl str_copy
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #'('
    b.ne .Lsn_field
    bl emit_method_call
    EXPECT ';'
    LEAVE
.Lsn_field:
    EXPECT TOK_ASSIGN
    sub sp, sp, #128
    mov x0, sp
    LA x1, tmp_name
    bl str_copy
    add x0, sp, #64
    LA x1, tmp_cls_name
    bl str_copy
    bl parse_expr
    OUT 0xF81F0FE0              // push the value
    mov x0, sp
    bl local_named
    ldr x19, [x0, #64]          // frame offset
    ldr x20, [x0, #88]          // struct
    mov x0, sp
    LA x1, kw_cslf
    bl str_eq
    cbz x0, .Lsn_local
    mov x0, x19
    bl emit_load_local          // x0 = the object $cslf points to
    b .Lsn_offset
.Lsn_local:
    mov x0, x19
    bl emit_addr_local
.Lsn_offset:
    mov x0, x20
    add x1, sp, #64
    bl find_field
    tbnz x0, #63, fail_boot_004
    mov x21, x0
    add sp, sp, #128
    OUT 0xF84107E1              // pop x1
    lsr x0, x21, #3
    lsl x0, x0, #10
    ldr x10, =0xF9000001        // str x1, [x0, #offset]
    orr x0, x0, x10
    bl emit_u32
    EXPECT ';'
    LEAVE

st_var:
    ENTER
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lsv_type
    bl next_tok
.Lsv_type:
    bl parse_type
    LA x0, tmp_name
    LA x1, tok_str
    bl str_copy
    bl next_tok
    mov x20, #1                 // slots
    LDG x21, tmp_type_st
    tbnz x21, #63, .Lsv_add
    mov x0, x21
    bl struct_rec
    ldr x10, [x0, #64]
    cmp x10, #0
    b.le .Lsv_add
    mov x20, x10
.Lsv_add:
    LA x0, tmp_name
    mov x1, x20
    LDG x2, tmp_type_w
    LDG x3, tmp_type_s
    mov x4, x21
    bl add_local
    mov x19, x0                 // frame offset
    LDG x10, cur_tok
    cmp x10, #TOK_ASSIGN
    b.ne .Lsv_end
    bl next_tok
    bl parse_expr
    mov x0, x19
    bl emit_store_local
.Lsv_end:
    EXPECT ';'
    LEAVE

st_ret:
    ENTER
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #';'
    b.eq .Lsr_emit
    bl parse_expr
.Lsr_emit:
    bl emit_epilogue
    EXPECT ';'
    LEAVE

// "( expression )" and a branch taken when it is zero; the answer is the position of that branch
parse_condition:
    ENTER
    EXPECT '('
    bl parse_expr
    EXPECT ')'
    LDG x19, code_pos
    OUT 0xB4000000              // cbz x0
    mov x0, x19
    LEAVE

st_if:
    ENTER
    bl next_tok
    bl parse_condition
    mov x19, x0
    bl parse_block
    LA x0, kw_else
    bl tok_is
    cbnz x0, .Lsi_else
    mov x0, x19
    bl branch_here
    LEAVE
.Lsi_else:
    LDG x20, code_pos
    OUT 0x14000000
    mov x0, x19
    bl branch_here
    bl next_tok
    LA x0, kw_if
    bl tok_is
    cbz x0, .Lsi_block
    bl st_if
    b .Lsi_end
.Lsi_block:
    bl parse_block
.Lsi_end:
    mov x0, x20
    bl branch_here
    LEAVE

// ---- loops -----------------------------------------------------------------
// push_loop; leaf
push_loop:
    LDG x10, loop_depth
    cmp x10, #MAX_LOOPS
    b.ge fail_arena
    LA x11, loop_brk_cnt
    str xzr, [x11, x10, lsl #3]
    LA x11, loop_cont_cnt
    str xzr, [x11, x10, lsl #3]
    add x10, x10, #1
    STG x10, loop_depth
    ret

// add_exit(x0 = count table, x1 = offset table): a branch of the innermost loop, patched when the loop ends
add_exit:
    ENTER
    mov x19, x0
    mov x20, x1
    LDG x21, loop_depth
    subs x21, x21, #1
    b.mi fail_syntax
    ldr x22, [x19, x21, lsl #3]
    cmp x22, #MAX_EXITS
    b.ge fail_arena
    add x10, x22, #1
    str x10, [x19, x21, lsl #3]
    add x22, x22, x21, lsl #5   // MAX_EXITS entries per level
    LDG x10, code_pos
    str x10, [x20, x22, lsl #3]
    OUT 0x14000000
    LEAVE

// patch_exits(x0 = count table, x1 = offset table, x2 = level, x3 = target)
patch_exits:
    ENTER
    ldr x19, [x0, x2, lsl #3]   // count
    lsl x10, x2, #8             // MAX_EXITS * 8 bytes per level
    add x20, x1, x10
    mov x21, x3
    mov x22, #0
.Lpe_lp:
    cmp x22, x19
    b.ge .Lpe_done
    ldr x0, [x20, x22, lsl #3]
    mov x1, x21
    bl patch_branch
    add x22, x22, #1
    b .Lpe_lp
.Lpe_done:
    LEAVE

// pop_loop(x0 = target of $break, x1 = target of $continue)
pop_loop:
    ENTER
    mov x19, x0
    mov x20, x1
    LDG x21, loop_depth
    sub x21, x21, #1
    STG x21, loop_depth
    LA x0, loop_brk_cnt
    LA x1, loop_brk_offs
    mov x2, x21
    mov x3, x19
    bl patch_exits
    LA x0, loop_cont_cnt
    LA x1, loop_cont_offs
    mov x2, x21
    mov x3, x20
    bl patch_exits
    LEAVE

st_while:
    ENTER
    bl next_tok
    LDG x19, code_pos           // condition
    bl parse_condition
    mov x20, x0                 // exit
    bl push_loop
    bl parse_block
    mov x0, x19
    bl emit_branch_to
    mov x0, x20
    bl branch_here
    LDG x0, code_pos
    mov x1, x19
    bl pop_loop
    LEAVE

// $for (<init>; <condition>; <step>) { body }
st_for:
    ENTER
    bl next_tok
    EXPECT '('
    LDG x10, cur_tok
    cmp x10, #';'
    b.eq .Lsf_no_init
    bl parse_stmt
    b .Lsf_condition
.Lsf_no_init:
    bl next_tok
.Lsf_condition:
    LDG x19, code_pos           // condition
    LDG x10, cur_tok
    cmp x10, #';'
    b.eq .Lsf_always
    bl parse_expr
    b .Lsf_check
.Lsf_always:
    OUT 0xD2800020              // mov x0, #1
.Lsf_check:
    EXPECT ';'
    LDG x20, code_pos           // exit
    OUT 0xB4000000
    LDG x21, code_pos           // over the step to the body
    OUT 0x14000000
    LDG x22, code_pos           // step
    LDG x10, cur_tok
    cmp x10, #')'
    b.eq .Lsf_step_done
    sub sp, sp, #64
    mov x0, sp
    LA x1, tok_str
    bl str_copy
    bl next_tok
    EXPECT TOK_ASSIGN
    mov x0, sp
    bl st_assign
    add sp, sp, #64
.Lsf_step_done:
    EXPECT ')'
    mov x0, x19
    bl emit_branch_to
    mov x0, x21
    bl branch_here
    bl push_loop
    bl parse_block
    mov x0, x22
    bl emit_branch_to
    mov x0, x20
    bl branch_here
    LDG x0, code_pos
    mov x1, x22
    bl pop_loop
    LEAVE

st_loop:
    ENTER
    bl next_tok
    LDG x19, code_pos
    bl push_loop
    bl parse_block
    mov x0, x19
    bl emit_branch_to
    LDG x0, code_pos
    mov x1, x19
    bl pop_loop
    LEAVE

st_break:
    ENTER
    bl next_tok
    EXPECT ';'
    LA x0, loop_brk_cnt
    LA x1, loop_brk_offs
    bl add_exit
    LEAVE

st_continue:
    ENTER
    bl next_tok
    EXPECT ';'
    LA x0, loop_cont_cnt
    LA x1, loop_cont_offs
    bl add_exit
    LEAVE

st_label:
    ENTER
    bl next_tok
    LDG x10, cur_tok
    cmp x10, #':'
    b.ne .Lsl_name
    bl next_tok
.Lsl_name:
    LA x0, tok_str
    bl get_or_add_label
    LDG x10, code_pos
    str x10, [x0, #64]
    bl next_tok
    EXPECT ';'
    LEAVE

st_jmp:
    ENTER
    bl next_tok
    LA x0, tok_str
    bl get_or_add_label
    mov x19, x0
    LDG x20, code_pos
    OUT 0x14000000
    mov x0, x20
    mov x1, x19
    bl add_lbl_patch
    bl next_tok
    EXPECT ';'
    LEAVE

// store(x0 = the store instruction "x0 to the address in x1")
st_store:
    ENTER
    mov x19, x0
    bl next_tok
    EXPECT '('
    bl parse_expr
    OUT 0xF81F0FE0              // push the address
    EXPECT ','
    bl parse_expr
    OUT 0xF84107E1              // pop x1
    mov x0, x19
    bl emit_u32
    EXPECT ')'
    EXPECT ';'
    LEAVE

st_store_u8:
    ldr x0, =0x39000020         // strb w0, [x1]
    b st_store

st_store_i64:
    ldr x0, =0xF9000020         // str x0, [x1]
    b st_store

st_sys_exit:
    ENTER
    bl next_tok
    EXPECT '('
    bl parse_expr
    OUT 0xD2800028              // mov x8, #1 (OpenBSD exit)
    mov x0, #1
    bl ob_pin_add
    OUT 0xD4000001              // svc #0
    OUT 0xD503379F              // dsb nsh
    OUT 0xD5033FDF              // isb
    EXPECT ')'
    EXPECT ';'
    LEAVE

st_sys_expr:
    ENTER
    bl parse_primary
    EXPECT ';'
    LEAVE
.ltorg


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

// ---- system calls (OpenBSD AArch64: x8 + pinned svc #0; dsb nsh; isb) ------
.Lpp_open:
    mov x0, #3
    bl sys_arguments
    OUT 0xAA0003E2              // mov x2, x0 (mode)
    OUT 0xF84107E1              // pop x1 (flags)
    OUT 0xF84107E0              // pop x0 (path)
    // Translate Linux open flags in x1 -> BSD open flags in x1 (uses x9, x10)
    OUT 0xAA0103E9              // mov x9, x1
    OUT 0x9240052A              // and x10, x9, #3
    OUT 0x36300049              // tbz w9, #6, +8
    OUT 0xB277014A              // orr x10, x10, #0x200
    OUT 0x36480049              // tbz w9, #9, +8
    OUT 0xB276014A              // orr x10, x10, #0x400
    OUT 0x36380049              // tbz w9, #7, +8
    OUT 0xB275014A              // orr x10, x10, #0x800
    OUT 0x36500049              // tbz w9, #10, +8
    OUT 0xB27D014A              // orr x10, x10, #0x8
    OUT 0xAA0A03E1              // mov x1, x10
    OUT 0xD28000A8              // mov x8, #5 (open)
    mov x20, #5
    mov x19, #1
    b .Lpp_syscall
.Lpp_read:
    mov x0, #3
    bl sys_arguments
    OUT 0xAA0003E2              // mov x2, x0
    OUT 0xF84107E1              // pop x1
    OUT 0xF84107E0              // pop x0
    OUT 0xD2800068              // mov x8, #3 (read)
    mov x20, #3
    mov x19, #1
    b .Lpp_syscall
.Lpp_write:
    mov x0, #3
    bl sys_arguments
    OUT 0xAA0003E2
    OUT 0xF84107E1
    OUT 0xF84107E0
    OUT 0xD2800088              // mov x8, #4 (write)
    mov x20, #4
    mov x19, #1
    b .Lpp_syscall
.Lpp_close:
    mov x0, #1
    bl sys_arguments
    OUT 0xD28000C8              // mov x8, #6 (close)
    mov x20, #6
    mov x19, #1
    b .Lpp_syscall
.Lpp_mmap:
    mov x0, #1
    bl sys_arguments
    OUT 0xAA0003E1              // mov x1, x0 (length)
    OUT 0xD2800000              // mov x0, #0
    OUT 0xD2800062              // mov x2, #3 (PROT_READ|PROT_WRITE)
    OUT 0xD2820043              // mov x3, #0x1002 (MAP_PRIVATE|MAP_ANON)
    OUT 0x92800004              // mov x4, #-1
    OUT 0xD2800005              // mov x5, #0
    OUT 0xD2800628              // mov x8, #49 (mmap)
    mov x20, #49
    mov x19, #0                 // an address: unsigned
    b .Lpp_syscall
.Lpp_fchmod:
    mov x0, #2
    bl sys_arguments
    OUT 0xAA0003E1              // mov x1, x0
    OUT 0xF84107E0              // pop x0
    OUT 0xD2800F88              // mov x8, #124 (fchmod)
    mov x20, #124
    mov x19, #1
.Lpp_syscall:
    mov x0, x20
    bl ob_pin_add
    OUT 0xD4000001              // svc #0
    OUT 0xD503379F              // dsb nsh
    OUT 0xD5033FDF              // isb
    OUT 0x54000043              // b.cc +8
    OUT 0xCB0003E0              // neg x0, x0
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



.section .openbsd.syscalls, "a", @progbits
.balign 4
    .long .Lsys_mmap,      SYS_MMAP
    .long .Lsys_open_in,   SYS_OPEN
    .long .Lsys_open_out,  SYS_OPEN
    .long .Lsys_read,      SYS_READ
    .long .Lsys_close_in,  SYS_CLOSE
    .long .Lsys_close_out, SYS_CLOSE
    .long .Lsys_exit0,     SYS_EXIT
    .long .Lsys_exit1,     SYS_EXIT
    .long .Lsys_wrerr,     SYS_WRITE
    .long .Lsys_wr_hdr,    SYS_WRITE
    .long .Lsys_fchmod,    SYS_FCHMOD
