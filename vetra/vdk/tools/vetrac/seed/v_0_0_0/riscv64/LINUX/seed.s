# ============================================================================
# Vetra v0.0.0 Minimal Bootstrapping Seed Compiler (Linux RISC-V 64)
# Location: vetra/vdk/tools/vetrac/seed/v_0_0_0/riscv64/LINUX/seed.s
# Run under emulation only (qemu-user, 2026-12-05): the chain of build.sh passed; it has not been run on RISC-V hardware.
# Zero libc. Compiles Vetra-0 -> native RISC-V 64 ELF64 directly. It accepts the language of the x86-64 seed
# (seed/v_0_0_0/x86_64/LINUX/seed.s) and follows the structure of the ARM64 seed: lexer, tables, single pass parser that
# emits machine code. Instruction sets: RV64I with M, no compressed forms.
# Supports: basic dtypes, $var/$const, $fn, $struct, $cls/$mtd/$cslf, $if/$else, $while/$for/$loop/$break/$continue,
#           $label/$jmp/$goto, arithmetic, bitwise, comparisons and bit rotations (<&r, >&r).
# Rejects:  $vmem, $async, $routine, $stmac, $gc, __xxx__ (ERR_BOOT_001); more than six arguments (ERR_BOOT_001).
# Parts: seed.s (entry, errors, strings), lexer.inc, tables.inc, decl.inc, stmt.inc, expr.inc.
#
# Convention inside this file: arguments in a0..a4, result in a0; t0..t5 and a5..a7 are scratch; t6 holds the address of
# a global being stored. A function that calls others opens a frame with ENTER, which also saves s1..s4 for its own use.
# Emitted code: the accumulator is a0, a push takes sixteen bytes of stack, arguments travel in a0..a5, t6 holds frame
# addresses, s0 is the frame pointer. A call is auipc and jalr; a jump inside a function is one jal (one megabyte); a
# condition is a bnez over such a jal.
# Link without relaxation (ld --no-relax): gp is not set.
# ============================================================================

.option norelax
.option norvc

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
.equ MAX_FIELD_OFF, 2040

# ---- macros ----------------------------------------------------------------
.macro LA reg, sym
    lla \reg, \sym
.endm
.macro LDG reg, sym
    ld \reg, \sym
.endm
.macro STG reg, sym
    sd \reg, \sym, t6
.endm
# a conditional jump that reaches the whole program: the inverse condition steps over a jump
.macro JEQ a, b, target
    bne \a, \b, 99f
    j \target
99:
.endm
.macro JNE a, b, target
    beq \a, \b, 99f
    j \target
99:
.endm
.macro JLT a, b, target
    bge \a, \b, 99f
    j \target
99:
.endm
.macro JGE a, b, target
    blt \a, \b, 99f
    j \target
99:
.endm
.macro JGEU a, b, target
    bltu \a, \b, 99f
    j \target
99:
.endm
.macro JGTU a, b, target
    bgeu \b, \a, 99f
    j \target
99:
.endm
# one instruction word into the output
.macro OUT word
    li a0, \word
    call emit_u32
.endm
.macro ENTER
    addi sp, sp, -48
    sd ra, 40(sp)
    sd s1, 0(sp)
    sd s2, 8(sp)
    sd s3, 16(sp)
    sd s4, 24(sp)
.endm
.macro UNFRAME
    ld s1, 0(sp)
    ld s2, 8(sp)
    ld s3, 16(sp)
    ld s4, 24(sp)
    ld ra, 40(sp)
    addi sp, sp, 48
.endm
.macro LEAVE
    UNFRAME
    ret
.endm
# leave the frame and continue in another function, which returns to the caller of this one
.macro TAIL target
    UNFRAME
    j \target
.endm
.macro EXPECT ch
    li a0, \ch
    call expect_char
.endm
# jump to "label" when the current token is the identifier "sym"
.macro ISKW sym, label
    LA a0, \sym
    call tok_is
    JNE a0, zero, \label
.endm
# compare a register with a small constant, using t5
.macro BEQI reg, value, target
    li t5, \value
    beq \reg, t5, \target
.endm
.macro BNEI reg, value, target
    li t5, \value
    bne \reg, t5, \target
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

# type names with width and signedness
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
# functions: name[64], code_off(8), reserved(8)
fns_tbl:        .skip MAX_FNS * 80
# structs: name[64], field_count(8), is_cls(8)
structs_tbl:    .skip MAX_STRUCTS * 80
# fields: struct_idx(8), offset(8), name[64]
fields_tbl:     .skip MAX_FIELDS * 80
# locals: name[64], frame_off(8), width(8), signed(8), struct_idx(8)
locals_tbl:     .skip MAX_LOCALS * 96
# labels: name[64], code_off(8)
labels_tbl:     .skip MAX_LABELS * 72
# call fixups: code_off(8), name[64]
call_patches:   .skip MAX_CALLS * 72
# label fixups: code_off(8), label_idx(8)
lbl_patches:    .skip MAX_LBLFIX * 16
# string fixups: code_off(8), rodata_off(8)
str_patches:    .skip MAX_STRFIX * 16
# loops
loop_brk_cnt:   .skip MAX_LOOPS * 8
loop_cont_cnt:  .skip MAX_LOOPS * 8
loop_brk_offs:  .skip MAX_LOOPS * MAX_EXITS * 8
loop_cont_offs: .skip MAX_LOOPS * MAX_EXITS * 8
elf_hdr_buf:    .skip 128
tmp_name:       .skip 128
tmp_cls_name:   .skip 128

.section .text
.global _start

# ============================================================================
# ENTRY
# ============================================================================
_start:
    ld s1, 0(sp)                # argc
    addi s2, sp, 8              # argv
    li s3, 1
.Larg_loop:
    bge s3, s1, .Largs_done
    slli t0, s3, 3
    add t0, t0, s2
    ld s4, 0(t0)
    mv a0, s4
    LA a1, flag_o
    call str_eq
    beqz a0, .Lnot_o
    addi s3, s3, 1
    JGE s3, s1, fail_usage
    slli t0, s3, 3
    add t0, t0, s2
    ld s4, 0(t0)
    STG s4, out_path
    j .Larg_next
.Lnot_o:
    STG s4, in_path
.Larg_next:
    addi s3, s3, 1
    j .Larg_loop
.Largs_done:
    LDG a0, in_path
    JEQ a0, zero, fail_usage
    LDG a0, out_path
    JEQ a0, zero, fail_usage

    # mmap 32 MiB, read and write, private anonymous
    li a0, 0
    li a1, 0x2000000
    li a2, 3
    li a3, 0x22
    li a4, -1
    li a5, 0
    li a7, SYS_MMAP
    ecall
    li t0, -4095
    JGEU a0, t0, fail_arena
    STG a0, arena_base
    STG a0, src_ptr
    li t0, 0x400000
    add a1, a0, t0
    STG a1, code_buf
    li t0, 0xE00000
    add a1, a0, t0
    STG a1, rodata_buf

    # openat(AT_FDCWD, in_path, O_RDONLY, 0)
    li a0, -100
    LDG a1, in_path
    li a2, 0
    li a3, 0
    li a7, SYS_OPENAT
    ecall
    JLT a0, zero, fail_usage
    mv s1, a0
    LDG a1, arena_base
    li a2, 0x3FFFFF
    li a7, SYS_READ
    ecall
    JLT a0, zero, fail_usage
    LDG a1, arena_base
    add a1, a1, a0
    sb zero, 0(a1)
    mv a0, s1
    li a7, SYS_CLOSE
    ecall

    # the start stub of the generated program:
    #   ld a0, 0(sp); addi a1, sp, 8; auipc and jalr to main; li a7, 94; ecall
    OUT 0x00013503
    OUT 0x00810593
    LDG s1, code_pos
    mv a0, s1
    LA a1, kw_main
    call add_call_patch
    call emit_call_words
    OUT 0x05E00893
    OUT 0x00000073

    call next_tok
.Ltop_loop:
    LDG a0, cur_tok
    beqz a0, .Ltop_done         # TOK_EOF
    call parse_top_decl
    j .Ltop_loop
.Ltop_done:
    call resolve_all_calls
    call resolve_all_strings
    call write_elf64_output
    li a0, 0
    li a7, SYS_EXIT_GROUP
    ecall

fail_usage:
    LA a1, err_usage
    li a2, err_usage_len
    j die_msg
fail_boot_001:
    LA a1, err_boot_001
    li a2, err_boot_001_len
    j die_msg
fail_arena:
    LA a1, err_boot_002
    li a2, err_boot_002_len
    j die_msg
fail_boot_004:
    LA a1, err_boot_004
    li a2, err_boot_004_len
    j die_msg
fail_syntax:
    LA a1, err_syntax
    li a2, err_syntax_len
die_msg:
    li a0, 2
    li a7, SYS_WRITE
    ecall
    li a0, 1
    li a7, SYS_EXIT_GROUP
    ecall

# ============================================================================
# STRINGS (leaf functions: a0..a2 and t0..t3 only)
# ============================================================================
# str_eq(a0, a1) -> a0 = 1 when the two strings are equal; changes a0, a1, t0, t1
str_eq:
.Lseq_lp:
    lbu t0, 0(a0)
    lbu t1, 0(a1)
    bne t0, t1, .Lseq_no
    beqz t0, .Lseq_yes
    addi a0, a0, 1
    addi a1, a1, 1
    j .Lseq_lp
.Lseq_yes:
    li a0, 1
    ret
.Lseq_no:
    li a0, 0
    ret

# str_copy(a0 = destination, a1 = source): at most 63 bytes and a terminating zero; changes t0..t3
str_copy:
    li t0, 0
    li t3, 63
.Lscp_lp:
    add t1, a1, t0
    lbu t2, 0(t1)
    add t1, a0, t0
    sb t2, 0(t1)
    beqz t2, .Lscp_done
    addi t0, t0, 1
    blt t0, t3, .Lscp_lp
    sb zero, 63(a0)
.Lscp_done:
    ret

.include "lexer.inc"
.include "tables.inc"
.include "decl.inc"
.include "stmt.inc"
.include "expr.inc"
