// ============================================================================
// Vetra v0.0.0 Minimal Bootstrapping Seed Compiler (Linux AArch64)
// Location: vetra/vdk/tools/vetrac/seed/v_0_0_0/aarch64/LINUX/seed.s
// Run: the chain of build.sh reached its fixpoint on a native ARM64 Linux runner of GitHub (2026-12-05); nothing beyond that is tested.
// Zero libc. Compiles Vetra-0 -> native AArch64 ELF64 directly. It accepts the language of the x86-64 seed
// (seed/v_0_0_0/x86_64/LINUX/seed.s) and follows its structure: lexer, tables, single pass parser that emits machine code.
// Supports: basic dtypes, $var/$const, $fn, $struct, $cls/$mtd/$cslf, $if/$else, $while/$for/$loop/$break/$continue,
//           $label/$jmp/$goto, arithmetic, bitwise, comparisons and bit rotations (<&r, >&r).
// Rejects:  $vmem, $async, $routine, $stmac, $gc, __xxx__ (ERR_BOOT_001); more than six arguments (ERR_BOOT_001).
// Parts: seed.s (entry, errors, strings), lexer.inc, tables.inc, decl.inc, stmt.inc, expr.inc.
//
// Convention inside this file: arguments in x0..x4, result in x0; x9..x17 are scratch (x9 holds addresses of globals);
// a function that calls others opens a frame with ENTER, which also saves x19..x22 for its own use.
// Emitted code: the accumulator is x0, a push takes sixteen bytes of stack, arguments travel in x0..x5, x16 holds
// frame addresses, x29 is the frame pointer.
// ============================================================================

.equ SYS_FCHMOD,     52
.equ SYS_OPENAT,     56
.equ SYS_CLOSE,      57
.equ SYS_READ,       63
.equ SYS_WRITE,      64
.equ SYS_EXIT_GROUP, 94
.equ SYS_MMAP,       222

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
elf_hdr_buf:    .skip 128
tmp_name:       .skip 128
tmp_cls_name:   .skip 128

.section .text
.global _start

// ============================================================================
// ENTRY
// ============================================================================
_start:
    mov x29, #0
    ldr x19, [sp]               // argc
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

    // mmap 32 MiB, read and write, private anonymous
    mov x0, #0
    mov x1, #0x2000000
    mov x2, #3
    mov x3, #0x22
    mov x4, #-1
    mov x5, #0
    mov x8, #SYS_MMAP
    svc #0
    cmn x0, #4095
    b.hs fail_arena
    STG x0, arena_base
    STG x0, src_ptr
    add x1, x0, #0x400000
    STG x1, code_buf
    add x1, x0, #0xE00000
    STG x1, rodata_buf

    // openat(AT_FDCWD, in_path, O_RDONLY, 0)
    mov x0, #-100
    LDG x1, in_path
    mov x2, #0
    mov x3, #0
    mov x8, #SYS_OPENAT
    svc #0
    tbnz x0, #63, fail_usage
    mov x19, x0
    LDG x1, arena_base
    ldr x2, =0x3FFFFF
    mov x8, #SYS_READ
    svc #0
    tbnz x0, #63, fail_usage
    LDG x1, arena_base
    strb wzr, [x1, x0]
    mov x0, x19
    mov x8, #SYS_CLOSE
    svc #0

    // the start stub of the generated program:
    //   ldr x0, [sp]; add x1, sp, #8; bl main; mov x8, #94; svc #0
    OUT 0xF94003E0
    OUT 0x910023E1
    LDG x0, code_pos
    LA x1, kw_main
    bl add_call_patch
    OUT 0x94000000
    OUT 0xD2800BC8
    OUT 0xD4000001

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
    mov x8, #SYS_EXIT_GROUP
    svc #0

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
    svc #0
    mov x0, #1
    mov x8, #SYS_EXIT_GROUP
    svc #0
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

.include "lexer.inc"
.include "tables.inc"
.include "decl.inc"
.include "stmt.inc"
.include "expr.inc"
