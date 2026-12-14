.intel_syntax noprefix
.globl _start

# ============================================================================
# Vetra v0.0.0 Minimal Bootstrapping Seed Compiler (OpenBSD x86_64)
# Location: vetra/vdk/tools/vetrac/seed/v_0_0_0/x86_64/OPENBSD/seed.s
# Zero libc, pure GNU as --64 + ld. Compiles Vetra-0 -> native OpenBSD ELF64 directly.
# Supports: basic dtypes, $var/$const, $fn, $struct, $cls/$mtd/$cslf,
#           $if/$else, $while/$for/$loop/$break/$continue, $label/$jmp/$goto,
#           arithmetic/bitwise/comparisons + bit rotations (<&r, >&r).
# Rejects:  $vmem, $async, $routine, $stmac, $gc, __xxx__ (ERR_BOOT_001).
# ============================================================================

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
.align 4
    .long 8
    .long 4
    .long 1
    .asciz "OpenBSD"
    .long 0


.equ TOK_EOF,    0
.equ TOK_IDENT,  1
.equ TOK_NUM,    2
.equ TOK_STR,    3
.equ TOK_ASSIGN, 128   # <-
.equ TOK_ARROW,  129   # ->
.equ TOK_EQ,     130   # ==
.equ TOK_NE,     131   # !=
.equ TOK_LE,     132   # <=
.equ TOK_GE,     133   # >=
.equ TOK_AND,    134   # &&
.equ TOK_OR,     135   # ||
.equ TOK_SHL,    136   # <&s
.equ TOK_SHR,    137   # >&s
.equ TOK_ROL,    138   # <&r
.equ TOK_ROR,    139   # >&r
.equ TOK_FDIV,   140   # //
.equ TOK_RANGE,  141   # ..

.section .rodata
err_usage:     .ascii "[ERR_BOOT_006] usage: seed <input.vtra> -o <output>\n"
err_usage_len = . - err_usage
err_boot_001:  .ascii "[ERR_BOOT_001] forbidden Language-1 construct in v0.0.0\n"
err_boot_001_len = . - err_boot_001
err_boot_002:  .ascii "[ERR_BOOT_002] arena exhausted\n"
err_boot_002_len = . - err_boot_002
err_boot_004:  .ascii "[ERR_BOOT_004] unresolved symbol or label\n"
err_boot_004_len = . - err_boot_004
err_syntax:    .ascii "[ERR_BOOT_001] syntax error\n"
err_syntax_len = . - err_syntax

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
kw_in:         .asciz "in"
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

.section .data
.align 8
expr_width:     .quad 64
expr_signed:    .quad 1
cur_cls_idx:    .quad -1
tmp_type_w:     .quad 64
tmp_type_s:     .quad 1
tmp_type_st:    .quad -1

.section .bss
.align 8
arena_base:     .quad 0
src_ptr:        .quad 0
src_end:        .quad 0
in_path:        .quad 0
out_path:       .quad 0

cur_tok:        .quad 0
tok_val:        .quad 0
tok_len:        .quad 0
tok_str:        .skip 128

ast_buf:        .quad 0
ast_count:      .quad 0
code_buf:       .quad 0
code_pos:       .quad 0
rodata_buf:     .quad 0
rodata_pos:     .quad 0

fn_count:       .quad 0
struct_count:   .quad 0
field_count:    .quad 0
local_count:    .quad 0
stack_slots:    .quad 0
label_count:    .quad 0
call_patch_cnt: .quad 0
lbl_patch_cnt:  .quad 0
str_patch_cnt:  .quad 0

# Tables:
# fns[512] * 80 bytes: name[64], code_off(8), num_params(8)
fns_tbl:        .skip 40960
# structs[64] * 80 bytes: name[64], field_count(8), is_cls(8)
structs_tbl:    .skip 5120
# fields[512] * 80 bytes: struct_idx(8), offset(8), name[64]
fields_tbl:     .skip 40960
# locals[256] * 96 bytes: name[64], rbp_off(8), width(8), signed(8), struct_idx(8)
locals_tbl:     .skip 24576
# labels[128] * 72 bytes: name[64], code_off(8)
labels_tbl:     .skip 9216
# call_patches[4096] * 72 bytes: code_off(8), name[64]
call_patches:   .skip 294912
# lbl_patches[1024] * 16 bytes: code_off(8), lbl_idx(8)
lbl_patches:    .skip 16384
# str_patches[1024] * 16 bytes: code_off(8), rodata_off(8)
str_patches:    .skip 16384

# Loop break/continue stacks (max depth 16, max 32 breaks/conts per loop)
loop_depth:     .quad 0
loop_cont_pos:  .skip 128
loop_brk_cnt:   .skip 128
loop_cont_cnt:  .skip 128
loop_brk_offs:  .skip 4096
loop_cont_offs: .skip 4096

elf_hdr_buf:    .skip 512
ob_pin_cnt:     .quad 0
ob_pin_tbl:     .skip 4096
ob_zero_page:   .skip 4096
tmp_name:       .skip 128
tmp_cls_name:   .skip 128

.section .text

# ============================================================================
# ENTRY POINT & SYSCALL HELPERS
# ============================================================================
_start:
    xor ebp, ebp
    mov r12, [rsp]              # argc
    lea r13, [rsp + 8]          # argv
    and rsp, -16

    mov rbx, 1
.arg_loop:
    cmp rbx, r12
    jge .args_done
    mov rdi, [r13 + rbx*8]
    lea rsi, [rip + flag_o]
    call str_eq
    test rax, rax
    jz .not_o
    inc rbx
    cmp rbx, r12
    jge .fail_usage
    mov rax, [r13 + rbx*8]
    mov [rip + out_path], rax
    jmp .arg_next
.not_o:
    mov rax, [r13 + rbx*8]
    mov [rip + in_path], rax
.arg_next:
    inc rbx
    jmp .arg_loop

.args_done:
    cmp qword ptr [rip + in_path], 0
    je .fail_usage
    cmp qword ptr [rip + out_path], 0
    je .fail_usage

    # mmap 32 MiB PROT_READ|PROT_WRITE
    xor edi, edi
    mov esi, 0x2000000
    mov edx, 3
    mov r10d, BSD_MAP_FLAGS
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_MMAP
.Lsys_mmap:
    syscall
    jc .fail_arena
    mov [rip + arena_base], rax
    mov [rip + src_ptr], rax
    mov rdx, rax
    add rdx, 0x400000
    mov [rip + ast_buf], rdx
    mov rdx, rax
    add rdx, 0x800000
    mov [rip + code_buf], rdx
    add rax, 0xE00000
    mov [rip + rodata_buf], rax

    # open(in_path, O_RDONLY, 0)
    mov rdi, [rip + in_path]
    xor esi, esi
    xor edx, edx
    mov eax, SYS_OPEN
.Lsys_open_in:
    syscall
    jc .fail_usage
    mov r14, rax                # fd

    mov rdi, r14
    mov rsi, [rip + arena_base]
    mov edx, 0x3FFFFF
    mov eax, SYS_READ
.Lsys_read:
    syscall
    jc .fail_usage
    mov r15, rax                # bytes read

    mov rdi, r14
    mov eax, SYS_CLOSE
.Lsys_close_in:
    syscall

    mov rax, [rip + arena_base]
    add rax, r15
    mov byte ptr [rax], 0
    mov [rip + src_end], rax

    # Emit _start stub in generated OpenBSD binary:
    mov al, 0x48; call emit_u8; mov al, 0x8B; call emit_u8; mov al, 0x3C; call emit_u8; mov al, 0x24; call emit_u8  # mov rdi, [rsp]
    mov al, 0x48; call emit_u8; mov al, 0x8D; call emit_u8; mov al, 0x74; call emit_u8; mov al, 0x24; call emit_u8; mov al, 0x08; call emit_u8  # lea rsi, [rsp + 8]
    mov al, 0x48; call emit_u8; mov al, 0x83; call emit_u8; mov al, 0xE4; call emit_u8; mov al, 0xF0; call emit_u8  # and rsp, -16
    mov al, 0xE8
    call emit_u8
    mov rax, [rip + code_pos]
    lea rdi, [rip + kw_main]
    call add_call_patch
    xor eax, eax
    call emit_u32
    mov al, 0x48; call emit_u8
    mov al, 0x89; call emit_u8
    mov al, 0xC7; call emit_u8
    mov al, 0xB8; call emit_u8
    mov eax, SYS_EXIT
    call emit_u32
    mov rdi, SYS_EXIT; call ob_pin_add
    mov al, 0x0F; call emit_u8
    mov al, 0x05; call emit_u8

    # Lex first token and parse top-level declarations
    call next_tok
.top_loop:
    mov rax, [rip + cur_tok]
    cmp rax, TOK_EOF
    je .top_done
    call parse_top_decl
    jmp .top_loop

.top_done:
    call resolve_all_calls
    call resolve_all_strings
    call write_elf64_output

    xor edi, edi
    mov eax, SYS_EXIT
.Lsys_exit0:
    syscall

.fail_usage:
    lea rsi, [rip + err_usage]
    mov edx, err_usage_len
    jmp .die_msg
.fail_boot_001:
    lea rsi, [rip + err_boot_001]
    mov edx, err_boot_001_len
    jmp .die_msg
.fail_arena:
    lea rsi, [rip + err_boot_002]
    mov edx, err_boot_002_len
    jmp .die_msg
.fail_boot_004:
    lea rsi, [rip + err_boot_004]
    mov edx, err_boot_004_len
    jmp .die_msg
.fail_syntax:
    lea rsi, [rip + err_syntax]
    mov edx, err_syntax_len
.die_msg:
    mov edi, 2
    mov eax, SYS_WRITE
.Lsys_wrerr:
    syscall
    mov edi, 1
    mov eax, SYS_EXIT
.Lsys_exit1:
    syscall

# ============================================================================
# STRING & MEMORY UTILITIES
# ============================================================================
# str_eq(rdi, rsi) -> rax (1 if equal, 0 else)
str_eq:
    xor ecx, ecx
.seq_lp:
    mov al, [rdi + rcx]
    mov dl, [rsi + rcx]
    cmp al, dl
    jne .seq_no
    test al, al
    jz .seq_yes
    inc rcx
    jmp .seq_lp
.seq_yes:
    mov eax, 1
    ret
.seq_no:
    xor eax, eax
    ret

# str_copy(rdi=dst, rsi=src)
str_copy:
    xor ecx, ecx
.scp_lp:
    mov al, [rsi + rcx]
    mov [rdi + rcx], al
    test al, al
    jz .scp_done
    inc rcx
    cmp rcx, 63
    jl .scp_lp
    mov byte ptr [rdi + 63], 0
.scp_done:
    ret

# tok_is(rdi=str) -> rax (1 if cur_tok==IDENT and tok_str==rdi)
tok_is:
    cmp qword ptr [rip + cur_tok], TOK_IDENT
    jne .tis_no
    lea rsi, [rip + tok_str]
    jmp str_eq
.tis_no:
    xor eax, eax
    ret

# ============================================================================
# LEXER
# ============================================================================
next_tok:
    mov r11, [rip + src_ptr]
.skip_ws:
    movzx eax, byte ptr [r11]
    test al, al
    jz .tok_eof
    cmp al, ' '
    je .ws_inc
    cmp al, 9
    je .ws_inc
    cmp al, 10
    je .ws_inc
    cmp al, 13
    je .ws_inc
    cmp al, '#'
    je .skip_comment
    jmp .got_char
.ws_inc:
    inc r11
    jmp .skip_ws
.skip_comment:
    inc r11
    movzx eax, byte ptr [r11]
    test al, al
    jz .tok_eof
    cmp al, 10
    jne .skip_comment
    inc r11
    jmp .skip_ws

.tok_eof:
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_EOF
    ret

.got_char:
    # String literal "..."
    cmp al, '"'
    jne .chk_num
    inc r11
    xor ecx, ecx
.str_lp:
    movzx eax, byte ptr [r11]
    test al, al
    jz .fail_syntax
    cmp al, '"'
    je .str_end
    cmp al, '\\'
    jne .str_store
    inc r11
    movzx eax, byte ptr [r11]
    test al, al
    jz .fail_syntax
    cmp al, 'n';  jne .se_r; mov al, 10; jmp .str_store
.se_r:
    cmp al, 'r';  jne .se_t; mov al, 13; jmp .str_store
.se_t:
    cmp al, 't';  jne .se_0; mov al, 9;  jmp .str_store
.se_0:
    cmp al, '0';  jne .str_store; xor eax, eax
.str_store:
    cmp ecx, 120
    jge .str_skip
    lea rdx, [rip + tok_str]
    mov [rdx + rcx], al
    inc rcx
.str_skip:
    inc r11
    jmp .str_lp
.str_end:
    inc r11
    lea rdx, [rip + tok_str]
    mov byte ptr [rdx + rcx], 0
    mov [rip + tok_len], rcx
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_STR
    ret

.chk_num:
    cmp al, '0'
    jl .chk_ident
    cmp al, '9'
    jg .chk_ident
    xor rbx, rbx
    # Check 0x hex
    cmp al, '0'
    jne .dec_lp
    movzx edx, byte ptr [r11 + 1]
    cmp dl, 'x'
    je .hex_start
    cmp dl, 'X'
    jne .dec_lp
.hex_start:
    add r11, 2
.hex_lp:
    movzx eax, byte ptr [r11]
    cmp al, '_'
    je .hex_skip
    cmp al, '0'
    jl .hex_chk_a
    cmp al, '9'
    jle .hex_d
.hex_chk_a:
    cmp al, 'a'
    jl .hex_chk_A
    cmp al, 'f'
    jle .hex_la
.hex_chk_A:
    cmp al, 'A'
    jl .num_done
    cmp al, 'F'
    jg .num_done
    sub al, 'A' - 10
    jmp .hex_acc
.hex_la:
    sub al, 'a' - 10
    jmp .hex_acc
.hex_d:
    sub al, '0'
.hex_acc:
    shl rbx, 4
    movzx eax, al
    add rbx, rax
.hex_skip:
    inc r11
    jmp .hex_lp

.dec_lp:
    movzx eax, byte ptr [r11]
    cmp al, '_'
    je .dec_skip
    cmp al, '0'
    jl .num_done
    cmp al, '9'
    jg .num_done
    sub al, '0'
    imul rbx, rbx, 10
    movzx eax, al
    add rbx, rax
.dec_skip:
    inc r11
    jmp .dec_lp

.num_done:
    mov [rip + tok_val], rbx
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_NUM
    ret

.chk_ident:
    cmp al, '$'
    je .id_start
    cmp al, '_'
    je .id_start
    cmp al, 'a'
    jl .chk_upper
    cmp al, 'z'
    jle .id_start
.chk_upper:
    cmp al, 'A'
    jl .chk_ops
    cmp al, 'Z'
    jg .chk_ops

.id_start:
    xor ecx, ecx
    lea rdx, [rip + tok_str]
    mov [rdx + rcx], al
    inc rcx
    inc r11
.id_lp:
    movzx eax, byte ptr [r11]
    cmp al, '_'
    je .id_add
    cmp al, '0'
    jl .id_chk_az
    cmp al, '9'
    jle .id_add
.id_chk_az:
    cmp al, 'a'
    jl .id_chk_AZ
    cmp al, 'z'
    jle .id_add
.id_chk_AZ:
    cmp al, 'A'
    jl .id_end
    cmp al, 'Z'
    jg .id_end
.id_add:
    cmp ecx, 62
    jge .id_skip
    mov [rdx + rcx], al
    inc rcx
.id_skip:
    inc r11
    jmp .id_lp
.id_end:
    mov byte ptr [rdx + rcx], 0
    mov [rip + tok_len], rcx
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_IDENT

    # Check forbidden Language-1 / dunder tokens -> ERR_BOOT_001
    cmp rcx, 5
    jl .chk_lang1_kws
    cmp byte ptr [rdx], '_'
    jne .chk_lang1_kws
    cmp byte ptr [rdx + 1], '_'
    jne .chk_lang1_kws
    cmp byte ptr [rdx + rcx - 1], '_'
    jne .chk_lang1_kws
    cmp byte ptr [rdx + rcx - 2], '_'
    je .fail_boot_001
.chk_lang1_kws:
    lea rdi, [rip + kw_vmem];    call tok_is; test rax, rax; jnz .fail_boot_001
    lea rdi, [rip + kw_async];   call tok_is; test rax, rax; jnz .fail_boot_001
    lea rdi, [rip + kw_routine]; call tok_is; test rax, rax; jnz .fail_boot_001
    lea rdi, [rip + kw_stmac];   call tok_is; test rax, rax; jnz .fail_boot_001
    lea rdi, [rip + kw_gc];      call tok_is; test rax, rax; jnz .fail_boot_001
    ret

.chk_ops:
    # Multi-character operators
    cmp al, '<'
    jne .chk_gt
    cmp byte ptr [r11 + 1], '-'
    jne .chk_lt_amp
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_ASSIGN
    ret
.chk_lt_amp:
    cmp byte ptr [r11 + 1], '&'
    jne .chk_le
    cmp byte ptr [r11 + 2], 's'
    jne .chk_rol
    add r11, 3
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_SHL
    ret
.chk_rol:
    cmp byte ptr [r11 + 2], 'r'
    jne .chk_le
    add r11, 3
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_ROL
    ret
.chk_le:
    cmp byte ptr [r11 + 1], '='
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_LE
    ret

.chk_gt:
    cmp al, '>'
    jne .chk_minus
    cmp byte ptr [r11 + 1], '&'
    jne .chk_ge
    cmp byte ptr [r11 + 2], 's'
    jne .chk_ror
    add r11, 3
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_SHR
    ret
.chk_ror:
    cmp byte ptr [r11 + 2], 'r'
    jne .chk_ge
    add r11, 3
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_ROR
    ret
.chk_ge:
    cmp byte ptr [r11 + 1], '='
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_GE
    ret

.chk_minus:
    cmp al, '-'
    jne .chk_eq
    cmp byte ptr [r11 + 1], '>'
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_ARROW
    ret
.chk_eq:
    cmp al, '='
    jne .chk_ne
    cmp byte ptr [r11 + 1], '='
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_EQ
    ret
.chk_ne:
    cmp al, '!'
    jne .chk_amp
    cmp byte ptr [r11 + 1], '='
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_NE
    ret
.chk_amp:
    cmp al, '&'
    jne .chk_bar
    cmp byte ptr [r11 + 1], '&'
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_AND
    ret
.chk_bar:
    cmp al, '|'
    jne .chk_slash
    cmp byte ptr [r11 + 1], '|'
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_OR
    ret
.chk_slash:
    cmp al, '/'
    jne .chk_dot
    cmp byte ptr [r11 + 1], '/'
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_FDIV
    ret
.chk_dot:
    cmp al, '.'
    jne .single_char
    cmp byte ptr [r11 + 1], '.'
    jne .single_char
    add r11, 2
    mov [rip + src_ptr], r11
    mov qword ptr [rip + cur_tok], TOK_RANGE
    ret

.single_char:
    movzx eax, al
    inc r11
    mov [rip + src_ptr], r11
    mov [rip + cur_tok], rax
    ret

expect_char:
    cmp [rip + cur_tok], rdi
    jne .fail_syntax
    jmp next_tok

# ============================================================================
# CODEGEN BYTE EMITTERS
# ============================================================================
emit_u8:
    mov rcx, [rip + code_pos]
    cmp rcx, 0x7FFFF0
    jge .fail_arena
    mov rdx, [rip + code_buf]
    mov [rdx + rcx], al
    inc rcx
    mov [rip + code_pos], rcx
    ret

emit_u32:
    mov rcx, [rip + code_pos]
    cmp rcx, 0x7FFFF0
    jge .fail_arena
    mov rdx, [rip + code_buf]
    mov [rdx + rcx], eax
    add rcx, 4
    mov [rip + code_pos], rcx
    ret

emit_u64:
    mov rcx, [rip + code_pos]
    cmp rcx, 0x7FFFF0
    jge .fail_arena
    mov rdx, [rip + code_buf]
    mov [rdx + rcx], rax
    add rcx, 8
    mov [rip + code_pos], rcx
    ret

patch_rel32:
    # rdi = patch_off, rsi = target_off
    mov rax, rsi
    sub rax, rdi
    sub rax, 4
    mov rdx, [rip + code_buf]
    mov [rdx + rdi], eax
    ret

# ============================================================================
# SYMBOL, STRUCT, CLASS, LOCAL & LABEL TABLES
# ============================================================================
# add_fn(rdi=name) -> rax = fn_idx
add_fn:
    mov rbx, [rip + fn_count]
    imul rcx, rbx, 80
    lea rdx, [rip + fns_tbl]
    add rdx, rcx
    push rdi
    mov rsi, rdi
    mov rdi, rdx
    call str_copy
    pop rdi
    mov rax, [rip + code_pos]
    mov [rdx + 64], rax
    mov qword ptr [rdx + 72], 0
    mov rax, rbx
    inc rbx
    mov [rip + fn_count], rbx
    ret

find_fn:
    xor ebx, ebx
.ff_lp:
    cmp rbx, [rip + fn_count]
    jge .ff_none
    imul rcx, rbx, 80
    lea rsi, [rip + fns_tbl]
    add rsi, rcx
    push rdi
    push rbx
    call str_eq
    pop rbx
    pop rdi
    test rax, rax
    jnz .ff_found
    inc rbx
    jmp .ff_lp
.ff_found:
    mov rax, rbx
    ret
.ff_none:
    mov rax, -1
    ret

add_call_patch:
    # rax = code_off, rdi = name
    mov rbx, [rip + call_patch_cnt]
    imul rcx, rbx, 72
    lea rdx, [rip + call_patches]
    add rdx, rcx
    mov [rdx], rax
    lea r8, [rdx + 8]
    mov rsi, rdi
    mov rdi, r8
    call str_copy
    inc rbx
    mov [rip + call_patch_cnt], rbx
    ret

resolve_all_calls:
    xor ebx, ebx
.rc_lp:
    cmp rbx, [rip + call_patch_cnt]
    jge .rc_done
    imul rcx, rbx, 72
    lea rdx, [rip + call_patches]
    add rdx, rcx
    lea rdi, [rdx + 8]
    push rbx
    push rdx
    call find_fn
    pop rdx
    pop rbx
    cmp rax, 0
    jl .fail_boot_004
    imul r8, rax, 80
    lea r9, [rip + fns_tbl]
    mov rsi, [r9 + r8 + 64]      # target code_off
    mov rdi, [rdx]               # patch code_off
    push rbx
    call patch_rel32
    pop rbx
    inc rbx
    jmp .rc_lp
.rc_done:
    ret

# Flat Arena AST Node Pool (48-byte AstNode: kind, aux1, aux2, aux3, code_off, next)
# ast_emit_node(rdi=kind, rsi=aux1, rdx=aux2, rcx=aux3) -> rax=node_idx
ast_emit_node:
    mov rax, [rip + ast_count]
    cmp rax, 87380
    jge .fail_arena
    imul r8, rax, 48
    add r8, [rip + ast_buf]
    mov [r8 + 0], rdi
    mov [r8 + 8], rsi
    mov [r8 + 16], rdx
    mov [r8 + 24], rcx
    mov r9, [rip + code_pos]
    mov [r8 + 32], r9
    mov qword ptr [r8 + 40], -1
    inc qword ptr [rip + ast_count]
    ret

add_str_patch:
    # rdi = code_off, rsi = rodata_off
    mov rbx, [rip + str_patch_cnt]
    cmp rbx, 1024
    jge .fail_arena
    shl rbx, 4
    lea rdx, [rip + str_patches]
    add rdx, rbx
    mov [rdx + 0], rdi
    mov [rdx + 8], rsi
    inc qword ptr [rip + str_patch_cnt]
    ret

resolve_all_strings:
    xor ebx, ebx
.rs_lp:
    cmp rbx, [rip + str_patch_cnt]
    jge .rs_done
    mov rcx, rbx
    shl rcx, 4
    lea rdx, [rip + str_patches]
    add rdx, rcx
    mov r8, [rdx + 0]            # code_off
    mov r9, [rdx + 8]            # rodata_off
    mov rax, 424
    add rax, [rip + code_pos]
    add rax, 4095
    and rax, -4096
    add rax, 0x400000
    add rax, r9
    mov r10, [rip + code_buf]
    mov [r10 + r8], rax
    inc rbx
    jmp .rs_lp
.rs_done:
    ret

# Struct / Class table
find_struct:
    xor ebx, ebx
.fs_lp:
    cmp rbx, [rip + struct_count]
    jge .fs_none
    imul rcx, rbx, 80
    lea rsi, [rip + structs_tbl]
    add rsi, rcx
    push rdi
    push rbx
    call str_eq
    pop rbx
    pop rdi
    test rax, rax
    jnz .fs_hit
    inc rbx
    jmp .fs_lp
.fs_hit:
    mov rax, rbx
    ret
.fs_none:
    mov rax, -1
    ret

add_struct:
    mov rbx, [rip + struct_count]
    imul rcx, rbx, 80
    lea rdx, [rip + structs_tbl]
    add rdx, rcx
    mov rsi, rdi
    mov rdi, rdx
    call str_copy
    mov qword ptr [rdx + 64], 0
    mov qword ptr [rdx + 72], 0
    mov rax, rbx
    inc rbx
    mov [rip + struct_count], rbx
    ret

add_field:
    # rdi = struct_idx, rsi = field_name, rdx = field_offset
    mov rbx, [rip + field_count]
    imul rcx, rbx, 80
    lea r8, [rip + fields_tbl]
    add r8, rcx
    mov [r8], rdi
    mov [r8 + 8], rdx
    lea rdi, [r8 + 16]
    call str_copy
    inc rbx
    mov [rip + field_count], rbx
    ret

find_field:
    # rdi = struct_idx, rsi = field_name -> rax = offset or -1
    xor ebx, ebx
.ffld_lp:
    cmp rbx, [rip + field_count]
    jge .ffld_none
    imul rcx, rbx, 80
    lea r8, [rip + fields_tbl]
    add r8, rcx
    cmp [r8], rdi
    jne .ffld_next
    push rdi
    push rsi
    push rbx
    push r8
    lea rdi, [r8 + 16]
    call str_eq
    pop r8
    pop rbx
    pop rsi
    pop rdi
    test rax, rax
    jnz .ffld_hit
.ffld_next:
    inc rbx
    jmp .ffld_lp
.ffld_hit:
    mov rax, [r8 + 8]
    ret
.ffld_none:
    mov rax, -1
    ret

# Locals table: locals[256] * 96: name[64], rbp_off(8), width(8), signed(8), struct_idx(8)
find_local:
    mov rbx, [rip + local_count]
    dec rbx
.fl_lp:
    cmp rbx, 0
    jl .fl_none
    imul rcx, rbx, 96
    lea rsi, [rip + locals_tbl]
    add rsi, rcx
    push rdi
    push rbx
    call str_eq
    pop rbx
    pop rdi
    test rax, rax
    jnz .fl_hit
    dec rbx
    jmp .fl_lp
.fl_hit:
    mov rax, rbx
    ret
.fl_none:
    mov rax, -1
    ret

add_local:
    # rdi=name, rsi=num_slots, rdx=width, rcx=signed, r8=struct_idx -> rax=rbp_off
    mov rbx, [rip + local_count]
    imul r9, rbx, 96
    lea r10, [rip + locals_tbl]
    add r10, r9
    push rsi
    push rdx
    push rcx
    push r8
    push r10
    mov rsi, rdi
    mov rdi, r10
    call str_copy
    pop r10
    pop r8
    pop rcx
    pop rdx
    pop rsi

    mov rax, [rip + stack_slots]
    add rax, rsi
    mov [rip + stack_slots], rax
    shl rax, 3                  # rbp_off = stack_slots * 8 (lowest slot of struct/var)
    mov [r10 + 64], rax
    mov [r10 + 72], rdx
    mov [r10 + 80], rcx
    mov [r10 + 88], r8
    inc rbx
    mov [rip + local_count], rbx
    ret

# Labels table: labels[128] * 72: name[64], code_off(8)
get_or_add_label:
    xor ebx, ebx
.gl_lp:
    cmp rbx, [rip + label_count]
    jge .gl_new
    imul rcx, rbx, 72
    lea rsi, [rip + labels_tbl]
    add rsi, rcx
    push rdi
    push rbx
    call str_eq
    pop rbx
    pop rdi
    test rax, rax
    jnz .gl_hit
    inc rbx
    jmp .gl_lp
.gl_hit:
    mov rax, rbx
    ret
.gl_new:
    mov rbx, [rip + label_count]
    imul rcx, rbx, 72
    lea rdx, [rip + labels_tbl]
    add rdx, rcx
    mov rsi, rdi
    mov rdi, rdx
    call str_copy
    mov qword ptr [rdx + 64], -1
    mov rax, rbx
    inc rbx
    mov [rip + label_count], rbx
    ret

add_lbl_patch:
    # rax = patch_off, rdi = lbl_idx
    mov rbx, [rip + lbl_patch_cnt]
    shl rbx, 4
    lea rdx, [rip + lbl_patches]
    mov [rdx + rbx], rax
    mov [rdx + rbx + 8], rdi
    inc qword ptr [rip + lbl_patch_cnt]
    ret

resolve_fn_labels:
    xor ebx, ebx
.rfl_lp:
    cmp rbx, [rip + lbl_patch_cnt]
    jge .rfl_done
    mov rcx, rbx
    shl rcx, 4
    lea rdx, [rip + lbl_patches]
    mov rdi, [rdx + rcx]        # patch_off
    mov rax, [rdx + rcx + 8]    # lbl_idx
    imul r8, rax, 72
    lea r9, [rip + labels_tbl]
    mov rsi, [r9 + r8 + 64]
    cmp rsi, 0
    jl .fail_boot_004
    push rbx
    call patch_rel32
    pop rbx
    inc rbx
    jmp .rfl_lp
.rfl_done:
    ret

# ============================================================================
# TYPE PARSER: sets tmp_type_w, tmp_type_s, tmp_type_st
# ============================================================================
parse_type:
    mov qword ptr [rip + tmp_type_w], 64
    mov qword ptr [rip + tmp_type_s], 1
    mov qword ptr [rip + tmp_type_st], -1
    cmp qword ptr [rip + cur_tok], TOK_IDENT
    jne .fail_syntax

    lea rdi, [rip + ty_int8];   call tok_is; test rax, rax; jnz .pt_i8
    lea rdi, [rip + ty_i8];     call tok_is; test rax, rax; jnz .pt_i8
    lea rdi, [rip + ty_int16];  call tok_is; test rax, rax; jnz .pt_i16
    lea rdi, [rip + ty_i16];    call tok_is; test rax, rax; jnz .pt_i16
    lea rdi, [rip + ty_int32];  call tok_is; test rax, rax; jnz .pt_i32
    lea rdi, [rip + ty_int];    call tok_is; test rax, rax; jnz .pt_i32
    lea rdi, [rip + ty_i32];    call tok_is; test rax, rax; jnz .pt_i32
    lea rdi, [rip + ty_int64];  call tok_is; test rax, rax; jnz .pt_i64
    lea rdi, [rip + ty_long];   call tok_is; test rax, rax; jnz .pt_i64
    lea rdi, [rip + ty_i64];    call tok_is; test rax, rax; jnz .pt_i64

    lea rdi, [rip + ty_uint8];  call tok_is; test rax, rax; jnz .pt_u8
    lea rdi, [rip + ty_u8];     call tok_is; test rax, rax; jnz .pt_u8
    lea rdi, [rip + ty_byte];   call tok_is; test rax, rax; jnz .pt_u8
    lea rdi, [rip + ty_char8];  call tok_is; test rax, rax; jnz .pt_u8
    lea rdi, [rip + ty_bool];   call tok_is; test rax, rax; jnz .pt_u8
    lea rdi, [rip + ty_uint16]; call tok_is; test rax, rax; jnz .pt_u16
    lea rdi, [rip + ty_u16];    call tok_is; test rax, rax; jnz .pt_u16
    lea rdi, [rip + ty_uint32]; call tok_is; test rax, rax; jnz .pt_u32
    lea rdi, [rip + ty_uint];   call tok_is; test rax, rax; jnz .pt_u32
    lea rdi, [rip + ty_u32];    call tok_is; test rax, rax; jnz .pt_u32
    lea rdi, [rip + ty_uint64]; call tok_is; test rax, rax; jnz .pt_u64
    lea rdi, [rip + ty_ulong];  call tok_is; test rax, rax; jnz .pt_u64
    lea rdi, [rip + ty_u64];    call tok_is; test rax, rax; jnz .pt_u64
    lea rdi, [rip + ty_ptr];    call tok_is; test rax, rax; jnz .pt_u64
    lea rdi, [rip + ty_void];   call tok_is; test rax, rax; jnz .pt_u64

    lea rdi, [rip + tok_str]
    call find_struct
    mov [rip + tmp_type_st], rax
    jmp next_tok
.pt_i8:
    mov qword ptr [rip + tmp_type_w], 8;  mov qword ptr [rip + tmp_type_s], 1; jmp next_tok
.pt_i16:
    mov qword ptr [rip + tmp_type_w], 16; mov qword ptr [rip + tmp_type_s], 1; jmp next_tok
.pt_i32:
    mov qword ptr [rip + tmp_type_w], 32; mov qword ptr [rip + tmp_type_s], 1; jmp next_tok
.pt_i64:
    mov qword ptr [rip + tmp_type_w], 64; mov qword ptr [rip + tmp_type_s], 1; jmp next_tok
.pt_u8:
    mov qword ptr [rip + tmp_type_w], 8;  mov qword ptr [rip + tmp_type_s], 0; jmp next_tok
.pt_u16:
    mov qword ptr [rip + tmp_type_w], 16; mov qword ptr [rip + tmp_type_s], 0; jmp next_tok
.pt_u32:
    mov qword ptr [rip + tmp_type_w], 32; mov qword ptr [rip + tmp_type_s], 0; jmp next_tok
.pt_u64:
    mov qword ptr [rip + tmp_type_w], 64; mov qword ptr [rip + tmp_type_s], 0; jmp next_tok

# ============================================================================
# TOP-LEVEL DECLARATIONS: $lang, $const, $struct, $cls, $fn
# ============================================================================
parse_top_decl:
    lea rdi, [rip + kw_lang]; call tok_is; test rax, rax; jnz .td_lang
    lea rdi, [rip + kw_const]; call tok_is; test rax, rax; jnz .td_skip_semi
    lea rdi, [rip + kw_struct]; call tok_is; test rax, rax; jnz parse_struct_decl
    lea rdi, [rip + kw_cls]; call tok_is; test rax, rax; jnz parse_cls_decl
    lea rdi, [rip + kw_fn]; call tok_is; test rax, rax; jnz parse_fn_decl
    jmp .fail_syntax
.td_lang:
.td_skip_semi:
    call next_tok
    cmp qword ptr [rip + cur_tok], TOK_EOF
    je .fail_syntax
    cmp qword ptr [rip + cur_tok], ';'
    jne .td_skip_semi
    jmp next_tok

# Helper: parse optional ':' then either $name <- "X" or bare ident / "str" into tmp_name
parse_decl_name:
    cmp qword ptr [rip + cur_tok], ':'
    jne .pdn_chk
    call next_tok
.pdn_chk:
    lea rdi, [rip + kw_name]
    call tok_is
    test rax, rax
    jz .pdn_direct
    call next_tok
    mov rdi, TOK_ASSIGN
    call expect_char
.pdn_direct:
    lea rdi, [rip + tmp_name]
    lea rsi, [rip + tok_str]
    call str_copy
    jmp next_tok

parse_struct_decl:
    call next_tok
    call parse_decl_name
    lea rdi, [rip + tmp_name]
    call add_struct
    mov r13, rax                # struct_idx
    mov rdi, '{'
    call expect_char
    xor r14d, r14d              # field_idx
.ps_lp:
    cmp qword ptr [rip + cur_tok], '}'
    je .ps_done
    call parse_type
    lea rdi, [rip + tmp_name]
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok
    mov rdi, ';'
    call expect_char
    mov rdi, r13
    lea rsi, [rip + tmp_name]
    mov rdx, r14
    shl rdx, 3
    call add_field
    inc r14
    jmp .ps_lp
.ps_done:
    imul rcx, r13, 80
    lea rdx, [rip + structs_tbl]
    mov [rdx + rcx + 64], r14
    jmp next_tok

parse_cls_decl:
    call next_tok
    call parse_decl_name
    lea rdi, [rip + tmp_cls_name]
    lea rsi, [rip + tmp_name]
    call str_copy
    lea rdi, [rip + tmp_cls_name]
    call add_struct
    mov r13, rax                # cls_idx
    imul rcx, r13, 80
    lea rdx, [rip + structs_tbl]
    mov qword ptr [rdx + rcx + 72], 1   # is_cls = 1
    mov [rip + cur_cls_idx], r13
    mov rdi, '{'
    call expect_char
    xor r14d, r14d              # field count
.pc_lp:
    cmp qword ptr [rip + cur_tok], '}'
    je .pc_done
    lea rdi, [rip + kw_var]
    call tok_is
    test rax, rax
    jz .pc_chk_mtd
    call next_tok
    cmp qword ptr [rip + cur_tok], ':'
    jne .pc_var_ty
    call next_tok
.pc_var_ty:
    call parse_type
    lea rdi, [rip + tmp_name]
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok
    mov rdi, ';'
    call expect_char
    mov rdi, r13
    lea rsi, [rip + tmp_name]
    mov rdx, r14
    shl rdx, 3
    call add_field
    inc r14
    imul rcx, r13, 80
    lea rdx, [rip + structs_tbl]
    mov [rdx + rcx + 64], r14
    jmp .pc_lp
.pc_chk_mtd:
    lea rdi, [rip + kw_mtd]
    call tok_is
    test rax, rax
    jz .fail_syntax
    push r13
    push r14
    call parse_mtd_decl
    pop r14
    pop r13
    jmp .pc_lp
.pc_done:
    mov qword ptr [rip + cur_cls_idx], -1
    jmp next_tok

# Build mangled "ClassName__MethodName" in tmp_name (safe even if rsi == tmp_name)
mangle_method:
    sub rsp, 64
    push rdi
    mov rdi, rsp
    add rdi, 8
    call str_copy
    pop rdi
    lea rdx, [rip + tmp_name]
    xor ecx, ecx
.mm_c:
    mov al, [rdi + rcx]
    test al, al
    jz .mm_sep
    mov [rdx + rcx], al
    inc rcx
    jmp .mm_c
.mm_sep:
    mov byte ptr [rdx + rcx], '_'
    inc rcx
    mov byte ptr [rdx + rcx], '_'
    inc rcx
    xor r8d, r8d
.mm_m:
    mov al, [rsp + r8]
    mov [rdx + rcx], al
    test al, al
    jz .mm_done
    inc rcx
    inc r8
    jmp .mm_m
.mm_done:
    add rsp, 64
    ret

parse_mtd_decl:
    call next_tok
    call parse_decl_name
    mov rax, [rip + cur_cls_idx]
    imul rcx, rax, 80
    lea rdi, [rip + structs_tbl]
    add rdi, rcx
    lea rsi, [rip + tmp_name]
    call mangle_method
    mov rdi, 1                  # is_method = 1 (implicit $cslf in RDI)
    jmp parse_fn_body_common

parse_fn_decl:
    call next_tok
    call parse_decl_name
    xor edi, edi                # is_method = 0
    jmp parse_fn_body_common

# parse_fn_body_common(rdi = is_method; name in tmp_name)
parse_fn_body_common:
    push rdi                    # save is_method
    lea rdi, [rip + tmp_name]
    call add_fn
    mov r13, rax                # fn_idx

    mov qword ptr [rip + local_count], 0
    mov qword ptr [rip + stack_slots], 0
    mov qword ptr [rip + label_count], 0
    mov qword ptr [rip + lbl_patch_cnt], 0
    mov qword ptr [rip + loop_depth], 0

    # Prologue: push rbp; mov rbp, rsp; sub rsp, imm32 (55 48 89 E5 48 81 EC <imm32>)
    mov al, 0x55; call emit_u8
    mov al, 0x48; call emit_u8
    mov al, 0x89; call emit_u8
    mov al, 0xE5; call emit_u8
    mov al, 0x48; call emit_u8
    mov al, 0x81; call emit_u8
    mov al, 0xEC; call emit_u8
    mov r14, [rip + code_pos]   # frame_size_patch_off
    xor eax, eax
    call emit_u32

    xor r15d, r15d              # arg_idx = 0
    pop rdi                     # is_method
    test rdi, rdi
    jz .pfb_params
    # Add implicit $cslf as arg 0 (RDI) with struct_idx = cur_cls_idx
    lea rdi, [rip + kw_cslf]
    mov rsi, 1
    mov rdx, 64
    xor ecx, ecx
    mov r8, [rip + cur_cls_idx]
    call add_local
    mov rdi, rax                # rbp_off
    mov rsi, 0
    call emit_spill_arg_reg
    mov r15d, 1

.pfb_params:
    mov rdi, '('
    call expect_char
.pp_lp:
    cmp qword ptr [rip + cur_tok], ')'
    je .pp_done
    call parse_type
    lea rdi, [rip + tok_str]
    mov rsi, 1
    mov rdx, [rip + tmp_type_w]
    mov rcx, [rip + tmp_type_s]
    mov r8, [rip + tmp_type_st]
    call add_local
    mov rdi, rax
    mov rsi, r15
    call emit_spill_arg_reg
    inc r15
    call next_tok
    cmp qword ptr [rip + cur_tok], ','
    jne .pp_lp
    call next_tok
    jmp .pp_lp
.pp_done:
    call next_tok               # skip ')'
    cmp qword ptr [rip + cur_tok], TOK_ARROW
    jne .pfb_body
    call next_tok
    call parse_type
.pfb_body:
    mov rdi, '{'
    call expect_char
.pfb_stmts:
    cmp qword ptr [rip + cur_tok], '}'
    je .pfb_end
    call parse_stmt
    jmp .pfb_stmts
.pfb_end:
    call next_tok               # skip '}'
    # Patch frame size: ((stack_slots*8 + 15) & ~15)
    mov rax, [rip + stack_slots]
    shl rax, 3
    add rax, 15
    and rax, -16
    mov rdx, [rip + code_buf]
    mov [rdx + r14], eax
    # Fallback epilogue (leave; ret)
    mov al, 0xC9; call emit_u8
    mov al, 0xC3; call emit_u8
    jmp resolve_fn_labels

# emit_spill_arg_reg(rdi=rbp_off, rsi=arg_idx 0..5)
emit_spill_arg_reg:
    cmp rsi, 0; je .sa0
    cmp rsi, 1; je .sa1
    cmp rsi, 2; je .sa2
    cmp rsi, 3; je .sa3
    cmp rsi, 4; je .sa4
    cmp rsi, 5; je .sa5
    ret
.sa0: mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xBD; call emit_u8; jmp .sa_off
.sa1: mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xB5; call emit_u8; jmp .sa_off
.sa2: mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0x95; call emit_u8; jmp .sa_off
.sa3: mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0x8D; call emit_u8; jmp .sa_off
.sa4: mov al, 0x4C; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0x85; call emit_u8; jmp .sa_off
.sa5: mov al, 0x4C; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0x8D; call emit_u8
.sa_off:
    mov eax, 0
    sub eax, edi
    jmp emit_u32

# mov rax, [rbp - rbp_off] -> 48 8B 85 <disp32>
emit_load_rbp:
    mov al, 0x48; call emit_u8
    mov al, 0x8B; call emit_u8
    mov al, 0x85; call emit_u8
    xor eax, eax; sub eax, edi
    jmp emit_u32

# mov [rbp - rbp_off], rax -> 48 89 85 <disp32>
emit_store_rbp:
    mov al, 0x48; call emit_u8
    mov al, 0x89; call emit_u8
    mov al, 0x85; call emit_u8
    xor eax, eax; sub eax, edi
    jmp emit_u32

# lea rax, [rbp - rbp_off] -> 48 8D 85 <disp32>
emit_lea_rbp:
    mov al, 0x48; call emit_u8
    mov al, 0x8D; call emit_u8
    mov al, 0x85; call emit_u8
    xor eax, eax; sub eax, edi
    jmp emit_u32

# ============================================================================
# STATEMENTS
# ============================================================================
parse_block:
    mov rdi, '{'
    call expect_char
.pb_lp:
    cmp qword ptr [rip + cur_tok], '}'
    je .pb_done
    call parse_stmt
    jmp .pb_lp
.pb_done:
    jmp next_tok

parse_stmt:
    lea rdi, [rip + kw_var];      call tok_is; test rax, rax; jnz .st_var
    lea rdi, [rip + kw_const];    call tok_is; test rax, rax; jnz .st_var
    lea rdi, [rip + kw_ret];      call tok_is; test rax, rax; jnz .st_ret
    lea rdi, [rip + kw_if];       call tok_is; test rax, rax; jnz .st_if
    lea rdi, [rip + kw_while];    call tok_is; test rax, rax; jnz .st_while
    lea rdi, [rip + kw_for];      call tok_is; test rax, rax; jnz .st_for
    lea rdi, [rip + kw_loop];     call tok_is; test rax, rax; jnz .st_loop
    lea rdi, [rip + kw_break];    call tok_is; test rax, rax; jnz .st_break
    lea rdi, [rip + kw_continue]; call tok_is; test rax, rax; jnz .st_continue
    lea rdi, [rip + kw_label];    call tok_is; test rax, rax; jnz .st_label
    lea rdi, [rip + kw_jmp];      call tok_is; test rax, rax; jnz .st_jmp
    lea rdi, [rip + kw_goto];     call tok_is; test rax, rax; jnz .st_jmp
    lea rdi, [rip + kw_store_u8]; call tok_is; test rax, rax; jnz .st_store_u8
    lea rdi, [rip + kw_store_i64];call tok_is; test rax, rax; jnz .st_store_i64
    lea rdi, [rip + kw_sys_exit]; call tok_is; test rax, rax; jnz .st_sys_exit
    lea rdi, [rip + kw_sys_open];  call tok_is; test rax, rax; jnz .st_sys_expr_stmt
    lea rdi, [rip + kw_sys_read];  call tok_is; test rax, rax; jnz .st_sys_expr_stmt
    lea rdi, [rip + kw_sys_write]; call tok_is; test rax, rax; jnz .st_sys_expr_stmt
    lea rdi, [rip + kw_sys_close]; call tok_is; test rax, rax; jnz .st_sys_expr_stmt
    lea rdi, [rip + kw_sys_mmap];  call tok_is; test rax, rax; jnz .st_sys_expr_stmt
    lea rdi, [rip + kw_sys_fchmod];call tok_is; test rax, rax; jnz .st_sys_expr_stmt

    # Assignment, struct field assignment, method call, or function call
    cmp qword ptr [rip + cur_tok], TOK_IDENT
    jne .fail_syntax
    lea rdi, [rip + tmp_name]
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok

    # Check label_name:
    cmp qword ptr [rip + cur_tok], ':'
    jne .st_id_dot
    call next_tok
    lea rdi, [rip + tmp_name]
    call get_or_add_label
    imul rcx, rax, 72
    lea rdx, [rip + labels_tbl]
    mov r8, [rip + code_pos]
    mov [rdx + rcx + 64], r8
    ret

.st_id_dot:
    cmp qword ptr [rip + cur_tok], '.'
    je .st_dot_stmt
    cmp qword ptr [rip + cur_tok], TOK_ASSIGN
    je .st_var_assign
    cmp qword ptr [rip + cur_tok], '('
    je .st_fn_call_stmt
    jmp .fail_syntax

.st_var_assign:
    sub rsp, 64
    mov rdi, rsp
    lea rsi, [rip + tmp_name]
    call str_copy
    call next_tok
    call parse_expr
    mov rdi, rsp
    call find_local
    add rsp, 64
    cmp rax, 0
    jl .fail_boot_004
    imul rcx, rax, 96
    lea rdx, [rip + locals_tbl]
    mov rdi, [rdx + rcx + 64]
    call emit_store_rbp
    mov rdi, ';'
    jmp expect_char

.st_dot_stmt:
    push r12
    push r13
    push r14
    call next_tok
    lea rdi, [rip + tmp_cls_name] # member name
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok
    cmp qword ptr [rip + cur_tok], '('
    je .sds_mtd_call
    mov rdi, TOK_ASSIGN
    call expect_char
    sub rsp, 128
    mov rdi, rsp
    lea rsi, [rip + tmp_name]
    call str_copy
    lea rdi, [rsp + 64]
    lea rsi, [rip + tmp_cls_name]
    call str_copy
    call parse_expr               # value in RAX
    mov al, 0x50; call emit_u8    # push rax
    mov rdi, rsp
    call find_local
    cmp rax, 0
    jl .fail_boot_004
    imul rcx, rax, 96
    lea rdx, [rip + locals_tbl]
    mov r12, [rdx + rcx + 64]     # rbp_off
    mov r13, [rdx + rcx + 88]     # struct_idx
    # Check if var is $cslf (ptr) or local struct
    mov rdi, rsp
    lea rsi, [rip + kw_cslf]
    call str_eq
    test rax, rax
    jz .sds_local
    mov rdi, r12
    call emit_load_rbp            # rax = self ptr
    jmp .sds_off
.sds_local:
    mov rdi, r12
    call emit_lea_rbp             # rax = &struct
.sds_off:
    mov rdi, r13
    lea rsi, [rsp + 64]
    call find_field
    add rsp, 128
    cmp rax, 0
    jl .fail_boot_004
    mov r14, rax                  # field_off
    mov al, 0x5B; call emit_u8    # pop rbx (value)
    # mov [rax + r14], rbx -> 48 89 98 <disp32>
    mov al, 0x48; call emit_u8
    mov al, 0x89; call emit_u8
    mov al, 0x98; call emit_u8
    mov eax, r14d
    call emit_u32
    pop r14
    pop r13
    pop r12
    mov rdi, ';'
    jmp expect_char

.sds_mtd_call:
    pop r14
    pop r13
    pop r12
    call emit_method_call
    mov rdi, ';'
    jmp expect_char

.st_fn_call_stmt:
    call emit_fn_call
    mov rdi, ';'
    jmp expect_char

.st_var:
    call next_tok
    cmp qword ptr [rip + cur_tok], ':'
    jne .sv_ty
    call next_tok
.sv_ty:
    call parse_type
    lea rdi, [rip + tmp_name]
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok
    mov rsi, 1
    mov r8, [rip + tmp_type_st]
    cmp r8, 0
    jl .sv_add
    imul rcx, r8, 80
    lea rdx, [rip + structs_tbl]
    mov rsi, [rdx + rcx + 64]
    cmp rsi, 0
    jg .sv_add
    mov rsi, 1
.sv_add:
    lea rdi, [rip + tmp_name]
    mov rdx, [rip + tmp_type_w]
    mov rcx, [rip + tmp_type_s]
    call add_local
    mov r13, rax                  # rbp_off
    cmp qword ptr [rip + cur_tok], TOK_ASSIGN
    jne .sv_semi
    call next_tok
    call parse_expr
    mov rdi, r13
    call emit_store_rbp
.sv_semi:
    mov rdi, ';'
    jmp expect_char

.st_ret:
    call next_tok
    cmp qword ptr [rip + cur_tok], ';'
    je .sr_emit
    call parse_expr
.sr_emit:
    mov al, 0xC9; call emit_u8    # leave
    mov al, 0xC3; call emit_u8    # ret
    mov rdi, ';'
    jmp expect_char

.st_if:
    call next_tok
    mov rdi, '('; call expect_char
    call parse_expr
    mov rdi, ')'; call expect_char
    # test rax, rax; jz rel32 (48 85 C0 0F 84 <rel32>)
    mov al, 0x48; call emit_u8; mov al, 0x85; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0x84; call emit_u8
    mov r12, [rip + code_pos]
    xor eax, eax; call emit_u32
    push r12
    call parse_block
    pop r12
    lea rdi, [rip + kw_else]; call tok_is
    test rax, rax
    jnz .si_else
    mov rdi, r12
    mov rsi, [rip + code_pos]
    jmp patch_rel32
.si_else:
    mov al, 0xE9; call emit_u8
    mov r13, [rip + code_pos]
    xor eax, eax; call emit_u32
    mov rdi, r12
    mov rsi, [rip + code_pos]
    call patch_rel32
    push r13
    call next_tok
    lea rdi, [rip + kw_if]; call tok_is
    test rax, rax
    jz .si_else_blk
    call .st_if
    jmp .si_end
.si_else_blk:
    call parse_block
.si_end:
    pop r13
    mov rdi, r13
    mov rsi, [rip + code_pos]
    jmp patch_rel32

# Loop stack helpers
push_loop:
    # rdi = cont_target_off
    mov rax, [rip + loop_depth]
    lea rdx, [rip + loop_cont_pos]
    mov [rdx + rax*8], rdi
    lea rdx, [rip + loop_brk_cnt]
    mov qword ptr [rdx + rax*8], 0
    lea rdx, [rip + loop_cont_cnt]
    mov qword ptr [rdx + rax*8], 0
    inc rax
    mov [rip + loop_depth], rax
    ret

pop_loop_patch_all:
    # rdi = break_target_off, rsi = cont_target_off (or -1 if already fixed)
    mov rax, [rip + loop_depth]
    dec rax
    mov [rip + loop_depth], rax
    # Patch breaks
    lea r8, [rip + loop_brk_cnt]
    mov r12, [r8 + rax*8]
    xor ebx, ebx
    imul r9, rax, 256
    lea r10, [rip + loop_brk_offs]
    add r10, r9
.plb_lp:
    cmp rbx, r12
    jge .pl_cont
    push rdi; push rsi; push rax; push rbx; push r10; push r12
    mov rdi, [r10 + rbx*8]
    mov rsi, [rsp + 40]         # break_target_off (saved rdi)
    call patch_rel32
    pop r12; pop r10; pop rbx; pop rax; pop rsi; pop rdi
    inc rbx
    jmp .plb_lp
.pl_cont:
    cmp rsi, 0
    jl .pl_done
    lea r8, [rip + loop_cont_cnt]
    mov r12, [r8 + rax*8]
    xor ebx, ebx
    imul r9, rax, 256
    lea r10, [rip + loop_cont_offs]
    add r10, r9
.plc_lp:
    cmp rbx, r12
    jge .pl_done
    push rdi; push rsi; push rax; push rbx; push r10; push r12
    mov rdi, [r10 + rbx*8]
    mov rsi, [rsp + 32]         # cont_target_off (saved rsi)
    call patch_rel32
    pop r12; pop r10; pop rbx; pop rax; pop rsi; pop rdi
    inc rbx
    jmp .plc_lp
.pl_done:
    ret

.st_while:
    call next_tok
    mov r12, [rip + code_pos]     # cond_off
    mov rdi, '('; call expect_char
    call parse_expr
    mov rdi, ')'; call expect_char
    mov al, 0x48; call emit_u8; mov al, 0x85; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0x84; call emit_u8
    mov r13, [rip + code_pos]     # exit_patch
    xor eax, eax; call emit_u32
    mov rdi, r12
    push r12; push r13
    call push_loop
    call parse_block
    pop r13; pop r12
    mov al, 0xE9; call emit_u8
    mov rdi, [rip + code_pos]
    xor eax, eax; call emit_u32
    push r12; push r13
    mov rsi, r12
    call patch_rel32
    pop r13; pop r12
    mov rdi, r13
    mov rsi, [rip + code_pos]
    push r12
    call patch_rel32
    pop r12
    mov rdi, [rip + code_pos]
    mov rsi, r12
    jmp pop_loop_patch_all

# $for (<init>; <cond>; <step>) { body }
.st_for:
    push r12; push r13; push r14; push r15
    call next_tok
    mov rdi, '('; call expect_char
    # init statement (e.g. $var: int64 i <- 0; or i <- 0;)
    cmp qword ptr [rip + cur_tok], ';'
    je .sf_no_init
    call parse_stmt
    jmp .sf_cond
.sf_no_init:
    call next_tok
.sf_cond:
    mov r12, [rip + code_pos]     # cond_off
    cmp qword ptr [rip + cur_tok], ';'
    je .sf_always_true
    call parse_expr
    jmp .sf_cond_chk
.sf_always_true:
    mov al, 0xB8; call emit_u8; mov eax, 1; call emit_u32
.sf_cond_chk:
    mov rdi, ';'; call expect_char
    mov al, 0x48; call emit_u8; mov al, 0x85; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0x84; call emit_u8
    mov r13, [rip + code_pos]     # exit_patch
    xor eax, eax; call emit_u32
    # jmp body_patch
    mov al, 0xE9; call emit_u8
    mov r14, [rip + code_pos]
    xor eax, eax; call emit_u32
    # step_off
    mov r15, [rip + code_pos]
    cmp qword ptr [rip + cur_tok], ')'
    je .sf_step_done
    sub rsp, 64
    mov rdi, rsp
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok
    mov rdi, TOK_ASSIGN; call expect_char
    call parse_expr
    mov rdi, rsp
    call find_local
    add rsp, 64
    cmp rax, 0; jl .fail_boot_004
    imul rcx, rax, 96
    lea rdx, [rip + locals_tbl]
    mov rdi, [rdx + rcx + 64]
    call emit_store_rbp
.sf_step_done:
    mov rdi, ')'; call expect_char
    mov al, 0xE9; call emit_u8
    mov rdi, [rip + code_pos]
    xor eax, eax; call emit_u32
    mov rsi, r12                  # cond_off
    call patch_rel32
    # patch body_patch -> code_pos
    mov rdi, r14
    mov rsi, [rip + code_pos]
    call patch_rel32
    mov rdi, r15                  # step_off
    push r13; push r15
    call push_loop
    call parse_block
    pop r15; pop r13
    # jmp step_off
    mov al, 0xE9; call emit_u8
    mov rdi, [rip + code_pos]
    xor eax, eax; call emit_u32
    push r13; push r15
    mov rsi, r15
    call patch_rel32
    pop r15; pop r13
    mov rdi, r13
    mov rsi, [rip + code_pos]
    push r15
    call patch_rel32
    pop r15
    mov rdi, [rip + code_pos]
    mov rsi, r15
    call pop_loop_patch_all
    pop r15; pop r14; pop r13; pop r12
    ret

.st_loop:
    call next_tok
    mov r12, [rip + code_pos]
    mov rdi, r12
    push r12
    call push_loop
    call parse_block
    pop r12
    mov al, 0xE9; call emit_u8
    mov rdi, [rip + code_pos]
    xor eax, eax; call emit_u32
    push r12
    mov rsi, r12
    call patch_rel32
    pop r12
    mov rdi, [rip + code_pos]
    mov rsi, r12
    jmp pop_loop_patch_all

.st_break:
    call next_tok
    mov rdi, ';'; call expect_char
    mov al, 0xE9; call emit_u8
    mov rdi, [rip + code_pos]
    xor eax, eax; call emit_u32
    mov rax, [rip + loop_depth]
    dec rax
    lea r8, [rip + loop_brk_cnt]
    mov rcx, [r8 + rax*8]
    inc qword ptr [r8 + rax*8]
    imul r9, rax, 256
    lea r10, [rip + loop_brk_offs]
    add r10, r9
    mov [r10 + rcx*8], rdi
    ret

.st_continue:
    call next_tok
    mov rdi, ';'; call expect_char
    mov al, 0xE9; call emit_u8
    mov rdi, [rip + code_pos]
    xor eax, eax; call emit_u32
    mov rax, [rip + loop_depth]
    dec rax
    lea r8, [rip + loop_cont_cnt]
    mov rcx, [r8 + rax*8]
    inc qword ptr [r8 + rax*8]
    imul r9, rax, 256
    lea r10, [rip + loop_cont_offs]
    add r10, r9
    mov [r10 + rcx*8], rdi
    ret

.st_label:
    call next_tok
    cmp qword ptr [rip + cur_tok], ':'
    jne .sl_id
    call next_tok
.sl_id:
    lea rdi, [rip + tok_str]
    call get_or_add_label
    imul rcx, rax, 72
    lea rdx, [rip + labels_tbl]
    mov r8, [rip + code_pos]
    mov [rdx + rcx + 64], r8
    call next_tok
    mov rdi, ';'; jmp expect_char

.st_jmp:
    call next_tok
    lea rdi, [rip + tok_str]
    call get_or_add_label
    push rax
    mov al, 0xE9; call emit_u8
    mov rax, [rip + code_pos]
    pop rdi
    push rax
    call add_lbl_patch
    pop rax
    xor eax, eax; call emit_u32
    call next_tok
    mov rdi, ';'; jmp expect_char

.st_store_u8:
    call next_tok
    mov rdi, '('; call expect_char
    call parse_expr
    mov al, 0x50; call emit_u8    # push ptr
    mov rdi, ','; call expect_char
    call parse_expr
    mov al, 0x5B; call emit_u8    # pop rbx (ptr)
    mov al, 0x88; call emit_u8; mov al, 0x03; call emit_u8  # mov [rbx], al
    mov rdi, ')'; call expect_char
    mov rdi, ';'; jmp expect_char

.st_store_i64:
    call next_tok
    mov rdi, '('; call expect_char
    call parse_expr
    mov al, 0x50; call emit_u8
    mov rdi, ','; call expect_char
    call parse_expr
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0x03; call emit_u8
    mov rdi, ')'; call expect_char
    mov rdi, ';'; jmp expect_char

.st_sys_exit:
    call next_tok
    mov rdi, '('; call expect_char
    call parse_expr
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC7; call emit_u8
    mov al, 0xB8; call emit_u8; mov eax, SYS_EXIT; call emit_u32
    mov rdi, SYS_EXIT; call ob_pin_add
    mov al, 0x0F; call emit_u8; mov al, 0x05; call emit_u8
    mov rdi, ')'; call expect_char
    mov rdi, ';'; jmp expect_char

.st_sys_expr_stmt:
    call parse_primary
    mov rdi, ';'; jmp expect_char

# ============================================================================
# EXPRESSIONS (PRECEDENCE CLIMBING -> RESULT IN RAX, WIDTH/SIGN TRACKED)
# ============================================================================
parse_expr:
    jmp parse_or

parse_or:
    call parse_and
.po_lp:
    cmp qword ptr [rip + cur_tok], TOK_OR
    jne .po_done
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_and
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x09; call emit_u8; mov al, 0xD8; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x85; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0x95; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB6; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .po_lp
.po_done:
    ret

parse_and:
    call parse_bitor
.pa_lp:
    cmp qword ptr [rip + cur_tok], TOK_AND
    jne .pa_done
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_bitor
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x85; call emit_u8; mov al, 0xDB; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0x95; call emit_u8; mov al, 0xC3; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x85; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0x95; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x20; call emit_u8; mov al, 0xD8; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB6; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .pa_lp
.pa_done:
    ret

parse_bitor:
    call parse_bitxor
.pbo_lp:
    cmp qword ptr [rip + cur_tok], '|'
    jne .pbo_done
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_bitxor
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x09; call emit_u8; mov al, 0xD8; call emit_u8
    jmp .pbo_lp
.pbo_done:
    ret

parse_bitxor:
    call parse_bitand
.pbx_lp:
    cmp qword ptr [rip + cur_tok], '^'
    jne .pbx_done
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_bitand
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x31; call emit_u8; mov al, 0xD8; call emit_u8
    jmp .pbx_lp
.pbx_done:
    ret

parse_bitand:
    call parse_cmp
.pba_lp:
    cmp qword ptr [rip + cur_tok], '&'
    jne .pba_done
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_cmp
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x21; call emit_u8; mov al, 0xD8; call emit_u8
    jmp .pba_lp
.pba_done:
    ret

parse_cmp:
    call parse_shift_rot
.pc_loop:
    mov rax, [rip + cur_tok]
    cmp rax, TOK_EQ; je .pc_op
    cmp rax, TOK_NE; je .pc_op
    cmp rax, '<';    je .pc_op
    cmp rax, TOK_LE; je .pc_op
    cmp rax, '>';    je .pc_op
    cmp rax, TOK_GE; je .pc_op
    ret
.pc_op:
    push rax
    call next_tok
    mov al, 0x50; call emit_u8    # push left
    call parse_shift_rot
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC3; call emit_u8 # mov rbx, rax (right)
    mov al, 0x58; call emit_u8    # pop rax (left)
    mov al, 0x48; call emit_u8; mov al, 0x39; call emit_u8; mov al, 0xD8; call emit_u8 # cmp rax, rbx
    pop rax
    mov rcx, [rip + expr_signed]
    cmp rax, TOK_EQ; je .set_e
    cmp rax, TOK_NE; je .set_ne
    test rcx, rcx
    jz .unsigned_cmp
    cmp rax, '<';    je .set_l
    cmp rax, TOK_LE; je .set_le
    cmp rax, '>';    je .set_g
    jmp .set_ge
.unsigned_cmp:
    cmp rax, '<';    je .set_b
    cmp rax, TOK_LE; je .set_be
    cmp rax, '>';    je .set_a
    jmp .set_ae
.set_e:  mov r8b, 0x94; jmp .emit_setcc
.set_ne: mov r8b, 0x95; jmp .emit_setcc
.set_l:  mov r8b, 0x9C; jmp .emit_setcc
.set_le: mov r8b, 0x9E; jmp .emit_setcc
.set_g:  mov r8b, 0x9F; jmp .emit_setcc
.set_ge: mov r8b, 0x9D; jmp .emit_setcc
.set_b:  mov r8b, 0x92; jmp .emit_setcc
.set_be: mov r8b, 0x96; jmp .emit_setcc
.set_a:  mov r8b, 0x97; jmp .emit_setcc
.set_ae: mov r8b, 0x93
.emit_setcc:
    mov al, 0x0F; call emit_u8; mov al, r8b; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB6; call emit_u8; mov al, 0xC0; call emit_u8
    mov qword ptr [rip + expr_width], 8
    mov qword ptr [rip + expr_signed], 0
    jmp .pc_loop

parse_shift_rot:
    call parse_add
.psr_lp:
    mov rax, [rip + cur_tok]
    cmp rax, TOK_SHL; je .psr_do
    cmp rax, TOK_SHR; je .psr_do
    cmp rax, TOK_ROL; je .psr_do
    cmp rax, TOK_ROR; je .psr_do
    ret
.psr_do:
    push rax
    push qword ptr [rip + expr_width]
    push qword ptr [rip + expr_signed]
    call next_tok
    mov al, 0x50; call emit_u8    # push lhs
    call parse_add
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC1; call emit_u8 # mov rcx, rax (count)
    mov al, 0x58; call emit_u8    # pop rax (lhs)
    pop r9                        # lhs_signed
    pop r8                        # lhs_width
    mov [rip + expr_width], r8
    mov [rip + expr_signed], r9
    pop rdx                       # op
    cmp rdx, TOK_SHL; je .do_shl
    cmp rdx, TOK_SHR; je .do_shr
    cmp rdx, TOK_ROL; je .do_rol
    # TOK_ROR: width-exact ror
    cmp r8, 8;  je .ror8
    cmp r8, 16; je .ror16
    cmp r8, 32; je .ror32
    mov al, 0x48; call emit_u8; mov al, 0xD3; call emit_u8; mov al, 0xC8; call emit_u8
    jmp .psr_lp
.ror32:
    mov al, 0xD3; call emit_u8; mov al, 0xC8; call emit_u8
    jmp .psr_lp
.ror16:
    mov al, 0x66; call emit_u8; mov al, 0xD3; call emit_u8; mov al, 0xC8; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB7; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .psr_lp
.ror8:
    mov al, 0xD2; call emit_u8; mov al, 0xC8; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB6; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .psr_lp

.do_rol:
    cmp r8, 8;  je .rol8
    cmp r8, 16; je .rol16
    cmp r8, 32; je .rol32
    mov al, 0x48; call emit_u8; mov al, 0xD3; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .psr_lp
.rol32:
    mov al, 0xD3; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .psr_lp
.rol16:
    mov al, 0x66; call emit_u8; mov al, 0xD3; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB7; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .psr_lp
.rol8:
    mov al, 0xD2; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB6; call emit_u8; mov al, 0xC0; call emit_u8
    jmp .psr_lp

.do_shl:
    mov al, 0x48; call emit_u8; mov al, 0xD3; call emit_u8; mov al, 0xE0; call emit_u8
    jmp .psr_lp
.do_shr:
    mov al, 0x48; call emit_u8; mov al, 0xD3; call emit_u8
    test r9, r9
    jz .shr_u
    mov al, 0xF8; call emit_u8
    jmp .psr_lp
.shr_u:
    mov al, 0xE8; call emit_u8
    jmp .psr_lp

parse_add:
    call parse_mul
.padd_lp:
    mov rax, [rip + cur_tok]
    cmp rax, '+'; je .padd_plus
    cmp rax, '-'; je .padd_minus
    ret
.padd_plus:
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_mul
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x01; call emit_u8; mov al, 0xD8; call emit_u8
    jmp .padd_lp
.padd_minus:
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_mul
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC3; call emit_u8
    mov al, 0x58; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x29; call emit_u8; mov al, 0xD8; call emit_u8
    jmp .padd_lp

parse_mul:
    call parse_unary
.pmul_lp:
    mov rax, [rip + cur_tok]
    cmp rax, '*';      je .pm_mul
    cmp rax, TOK_FDIV; je .pm_div
    cmp rax, '%';      je .pm_mod
    ret
.pm_mul:
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_unary
    mov al, 0x5B; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x0F; call emit_u8; mov al, 0xAF; call emit_u8; mov al, 0xC3; call emit_u8
    jmp .pmul_lp
.pm_div:
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_unary
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC3; call emit_u8
    mov al, 0x58; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x99; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xFB; call emit_u8
    jmp .pmul_lp
.pm_mod:
    call next_tok
    mov al, 0x50; call emit_u8
    call parse_unary
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC3; call emit_u8
    mov al, 0x58; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x99; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xFB; call emit_u8
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xD0; call emit_u8
    jmp .pmul_lp

parse_unary:
    mov rax, [rip + cur_tok]
    cmp rax, '-'; je .pu_neg
    cmp rax, '~'; je .pu_not
    cmp rax, '!'; je .pu_lnot
    jmp parse_primary
.pu_neg:
    call next_tok; call parse_unary
    mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD8; call emit_u8
    ret
.pu_not:
    call next_tok; call parse_unary
    mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD0; call emit_u8
    ret
.pu_lnot:
    call next_tok; call parse_unary
    mov al, 0x48; call emit_u8; mov al, 0x85; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0x94; call emit_u8; mov al, 0xC0; call emit_u8
    mov al, 0x0F; call emit_u8; mov al, 0xB6; call emit_u8; mov al, 0xC0; call emit_u8
    ret

parse_primary:
    mov rax, [rip + cur_tok]
    cmp rax, TOK_NUM; je .pp_num
    cmp rax, TOK_STR; je .pp_str
    cmp rax, '(';     je .pp_paren
    cmp rax, TOK_IDENT; jne .fail_syntax

    lea rdi, [rip + kw_true];  call tok_is; test rax, rax; jnz .pp_true
    lea rdi, [rip + kw_false]; call tok_is; test rax, rax; jnz .pp_false
    lea rdi, [rip + kw_addr_of]; call tok_is; test rax, rax; jnz .pp_addr_of
    lea rdi, [rip + kw_load_u8]; call tok_is; test rax, rax; jnz .pp_load_u8
    lea rdi, [rip + kw_load_i64]; call tok_is; test rax, rax; jnz .pp_load_i64
    lea rdi, [rip + kw_sys_open];  call tok_is; test rax, rax; jnz .pp_sys_open
    lea rdi, [rip + kw_sys_read];  call tok_is; test rax, rax; jnz .pp_sys_read
    lea rdi, [rip + kw_sys_write]; call tok_is; test rax, rax; jnz .pp_sys_write
    lea rdi, [rip + kw_sys_close]; call tok_is; test rax, rax; jnz .pp_sys_close
    lea rdi, [rip + kw_sys_mmap];  call tok_is; test rax, rax; jnz .pp_sys_mmap
    lea rdi, [rip + kw_sys_fchmod];call tok_is; test rax, rax; jnz .pp_sys_fchmod

    lea rdi, [rip + tmp_name]
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok
    cmp qword ptr [rip + cur_tok], '('
    je emit_fn_call
    cmp qword ptr [rip + cur_tok], '.'
    je .pp_dot

    # Local variable read
    lea rdi, [rip + tmp_name]
    call find_local
    cmp rax, 0; jl .fail_boot_004
    imul rcx, rax, 96
    lea rdx, [rip + locals_tbl]
    mov rdi, [rdx + rcx + 64]
    mov r8,  [rdx + rcx + 72]
    mov r9,  [rdx + rcx + 80]
    mov [rip + expr_width], r8
    mov [rip + expr_signed], r9
    jmp emit_load_rbp

.pp_dot:
    call next_tok
    lea rdi, [rip + tmp_cls_name]
    lea rsi, [rip + tok_str]
    call str_copy
    call next_tok
    cmp qword ptr [rip + cur_tok], '('
    je emit_method_call

    # Field read: obj.field or $cslf.field
    push r12; push r13; push r14
    lea rdi, [rip + tmp_name]
    call find_local
    cmp rax, 0; jl .fail_boot_004
    imul rcx, rax, 96
    lea rdx, [rip + locals_tbl]
    mov r12, [rdx + rcx + 64]
    mov r13, [rdx + rcx + 88]
    lea rdi, [rip + tmp_name]
    lea rsi, [rip + kw_cslf]
    call str_eq
    test rax, rax
    jz .ppd_loc
    mov rdi, r12; call emit_load_rbp
    jmp .ppd_off
.ppd_loc:
    mov rdi, r12; call emit_lea_rbp
.ppd_off:
    mov rdi, r13
    lea rsi, [rip + tmp_cls_name]
    call find_field
    cmp rax, 0; jl .fail_boot_004
    mov r14, rax
    # mov rax, [rax + r14] -> 48 8B 80 <disp32>
    mov al, 0x48; call emit_u8; mov al, 0x8B; call emit_u8; mov al, 0x80; call emit_u8
    mov eax, r14d
    call emit_u32
    pop r14; pop r13; pop r12
    mov qword ptr [rip + expr_width], 64
    mov qword ptr [rip + expr_signed], 1
    ret

.pp_num:
    mov al, 0x48; call emit_u8; mov al, 0xB8; call emit_u8
    mov rax, [rip + tok_val]
    call emit_u64
    mov qword ptr [rip + expr_width], 64
    mov qword ptr [rip + expr_signed], 1
    jmp next_tok
.pp_true:
    mov al, 0xB8; call emit_u8; mov eax, 1; call emit_u32
    mov qword ptr [rip + expr_width], 8; mov qword ptr [rip + expr_signed], 0
    jmp next_tok
.pp_false:
    mov al, 0x31; call emit_u8; mov al, 0xC0; call emit_u8
    mov qword ptr [rip + expr_width], 8; mov qword ptr [rip + expr_signed], 0
    jmp next_tok
.pp_paren:
    call next_tok; call parse_expr
    mov rdi, ')'; jmp expect_char
.pp_addr_of:
    call next_tok; mov rdi, '('; call expect_char
    lea rdi, [rip + tok_str]; call find_local
    cmp rax, 0; jl .fail_boot_004
    imul rcx, rax, 96
    lea rdx, [rip + locals_tbl]
    mov rdi, [rdx + rcx + 64]
    call emit_lea_rbp
    call next_tok; mov rdi, ')'; jmp expect_char
.pp_load_u8:
    call next_tok; mov rdi, '('; call expect_char; call parse_expr
    mov al, 0x0F; call emit_u8; mov al, 0xB6; call emit_u8; mov al, 0x00; call emit_u8
    mov rdi, ')'; jmp expect_char
.pp_load_i64:
    call next_tok; mov rdi, '('; call expect_char; call parse_expr
    mov al, 0x48; call emit_u8; mov al, 0x8B; call emit_u8; mov al, 0x00; call emit_u8
    mov rdi, ')'; jmp expect_char

.pp_str:
    mov rdi, 101                  # AST_STR
    mov rsi, [rip + tok_len]
    mov rdx, [rip + rodata_pos]
    xor ecx, ecx
    call ast_emit_node
    mov rcx, [rip + tok_len]
    mov r8, [rip + rodata_pos]
    mov r9, r8
    add r9, rcx
    inc r9
    cmp r9, 0x200000
    jge .fail_arena
    mov r10, [rip + rodata_buf]
    add r10, r8
    lea rsi, [rip + tok_str]
    xor rbx, rbx
.pps_cp:
    cmp rbx, rcx
    jge .pps_nul
    mov al, [rsi + rbx]
    mov [r10 + rbx], al
    inc rbx
    jmp .pps_cp
.pps_nul:
    mov byte ptr [r10 + rcx], 0
    mov [rip + rodata_pos], r9
    # movabs rax, imm64 (48 B8 <8 bytes>)
    mov al, 0x48; call emit_u8; mov al, 0xB8; call emit_u8
    mov rdi, [rip + code_pos]
    mov rsi, r8
    call add_str_patch
    xor eax, eax; call emit_u64
    mov qword ptr [rip + expr_width], 64
    mov qword ptr [rip + expr_signed], 0
    jmp next_tok

.pp_sys_open:
    call next_tok; mov rdi, '('; call expect_char
    call parse_expr; mov al, 0x50; call emit_u8   # push path
    mov rdi, ','; call expect_char
    call parse_expr; mov al, 0x50; call emit_u8   # push flags
    mov rdi, ','; call expect_char
    call parse_expr                               # mode in rax
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC2; call emit_u8 # mov rdx, rax
    mov al, 0x5E; call emit_u8; mov al, 0x5F; call emit_u8 # pop rsi; pop rdi
    # Translate Linux open flags (esi) -> BSD open flags (esi)
    mov al, 0x89; call emit_u8; mov al, 0xF0; call emit_u8; mov al, 0x83; call emit_u8; mov al, 0xE0; call emit_u8; mov al, 0x03; call emit_u8  # mov eax, esi; and eax, 3
    mov al, 0xF7; call emit_u8; mov al, 0xC6; call emit_u8; mov al, 0x40; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x74; call emit_u8; mov al, 0x05; call emit_u8; mov al, 0x0D; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x02; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8  # O_CREAT
    mov al, 0xF7; call emit_u8; mov al, 0xC6; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x02; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x74; call emit_u8; mov al, 0x05; call emit_u8; mov al, 0x0D; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x04; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8  # O_TRUNC
    mov al, 0xF7; call emit_u8; mov al, 0xC6; call emit_u8; mov al, 0x80; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x74; call emit_u8; mov al, 0x05; call emit_u8; mov al, 0x0D; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x08; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8  # O_EXCL
    mov al, 0xF7; call emit_u8; mov al, 0xC6; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x04; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x74; call emit_u8; mov al, 0x05; call emit_u8; mov al, 0x0D; call emit_u8; mov al, 0x08; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8; mov al, 0x00; call emit_u8  # O_APPEND
    mov al, 0x89; call emit_u8; mov al, 0xC6; call emit_u8  # mov esi, eax
    mov al, 0xB8; call emit_u8; mov eax, SYS_OPEN; call emit_u32
    mov rdi, SYS_OPEN; call ob_pin_add
    mov al, 0x0F; call emit_u8; mov al, 0x05; call emit_u8
    mov al, 0x73; call emit_u8; mov al, 0x03; call emit_u8; mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD8; call emit_u8  # jnc +3; neg rax
    mov qword ptr [rip + expr_width], 64; mov qword ptr [rip + expr_signed], 1
    mov rdi, ')'; jmp expect_char

.pp_sys_read:
    call next_tok; mov rdi, '('; call expect_char
    call parse_expr; mov al, 0x50; call emit_u8
    mov rdi, ','; call expect_char
    call parse_expr; mov al, 0x50; call emit_u8
    mov rdi, ','; call expect_char
    call parse_expr
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC2; call emit_u8 # mov rdx, rax
    mov al, 0x5E; call emit_u8; mov al, 0x5F; call emit_u8 # pop rsi; pop rdi
    mov al, 0xB8; call emit_u8; mov eax, SYS_READ; call emit_u32
    mov rdi, SYS_READ; call ob_pin_add
    mov al, 0x0F; call emit_u8; mov al, 0x05; call emit_u8
    mov al, 0x73; call emit_u8; mov al, 0x03; call emit_u8; mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD8; call emit_u8  # jnc +3; neg rax
    mov qword ptr [rip + expr_width], 64; mov qword ptr [rip + expr_signed], 1
    mov rdi, ')'; jmp expect_char

.pp_sys_write:
    call next_tok; mov rdi, '('; call expect_char
    call parse_expr; mov al, 0x50; call emit_u8
    mov rdi, ','; call expect_char
    call parse_expr; mov al, 0x50; call emit_u8
    mov rdi, ','; call expect_char
    call parse_expr
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC2; call emit_u8 # mov rdx, rax
    mov al, 0x5E; call emit_u8; mov al, 0x5F; call emit_u8 # pop rsi; pop rdi
    mov al, 0xB8; call emit_u8; mov eax, SYS_WRITE; call emit_u32
    mov rdi, SYS_WRITE; call ob_pin_add
    mov al, 0x0F; call emit_u8; mov al, 0x05; call emit_u8
    mov al, 0x73; call emit_u8; mov al, 0x03; call emit_u8; mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD8; call emit_u8  # jnc +3; neg rax
    mov qword ptr [rip + expr_width], 64; mov qword ptr [rip + expr_signed], 1
    mov rdi, ')'; jmp expect_char

.pp_sys_close:
    call next_tok; mov rdi, '('; call expect_char
    call parse_expr
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC7; call emit_u8 # mov rdi, rax
    mov al, 0xB8; call emit_u8; mov eax, SYS_CLOSE; call emit_u32
    mov rdi, SYS_CLOSE; call ob_pin_add
    mov al, 0x0F; call emit_u8; mov al, 0x05; call emit_u8
    mov al, 0x73; call emit_u8; mov al, 0x03; call emit_u8; mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD8; call emit_u8  # jnc +3; neg rax
    mov qword ptr [rip + expr_width], 64; mov qword ptr [rip + expr_signed], 1
    mov rdi, ')'; jmp expect_char

.pp_sys_mmap:
    call next_tok; mov rdi, '('; call expect_char
    call parse_expr
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC6; call emit_u8 # mov rsi, rax
    mov al, 0x31; call emit_u8; mov al, 0xFF; call emit_u8 # xor edi, edi
    mov al, 0xBA; call emit_u8; mov eax, 3; call emit_u32    # mov edx, 3
    mov al, 0x41; call emit_u8; mov al, 0xBA; call emit_u8; mov eax, BSD_MAP_FLAGS; call emit_u32 # mov r10d, 0x1002
    mov al, 0x49; call emit_u8; mov al, 0xC7; call emit_u8; mov al, 0xC0; call emit_u8; mov eax, -1; call emit_u32 # mov r8, -1
    mov al, 0x45; call emit_u8; mov al, 0x31; call emit_u8; mov al, 0xC9; call emit_u8 # xor r9d, r9d
    mov al, 0xB8; call emit_u8; mov eax, SYS_MMAP; call emit_u32
    mov rdi, SYS_MMAP; call ob_pin_add
    mov al, 0x0F; call emit_u8; mov al, 0x05; call emit_u8
    mov al, 0x73; call emit_u8; mov al, 0x03; call emit_u8; mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD8; call emit_u8  # jnc +3; neg rax
    mov qword ptr [rip + expr_width], 64; mov qword ptr [rip + expr_signed], 0
    mov rdi, ')'; jmp expect_char

.pp_sys_fchmod:
    call next_tok; mov rdi, '('; call expect_char
    call parse_expr; mov al, 0x50; call emit_u8
    mov rdi, ','; call expect_char
    call parse_expr
    mov al, 0x48; call emit_u8; mov al, 0x89; call emit_u8; mov al, 0xC6; call emit_u8 # mov rsi, rax
    mov al, 0x5F; call emit_u8 # pop rdi
    mov al, 0xB8; call emit_u8; mov eax, SYS_FCHMOD; call emit_u32
    mov rdi, SYS_FCHMOD; call ob_pin_add
    mov al, 0x0F; call emit_u8; mov al, 0x05; call emit_u8
    mov al, 0x73; call emit_u8; mov al, 0x03; call emit_u8; mov al, 0x48; call emit_u8; mov al, 0xF7; call emit_u8; mov al, 0xD8; call emit_u8  # jnc +3; neg rax
    mov qword ptr [rip + expr_width], 64; mov qword ptr [rip + expr_signed], 1
    mov rdi, ')'; jmp expect_char

# emit_fn_call (fn name in tmp_name)
emit_fn_call:
    push r12
    sub rsp, 72
    mov rdi, rsp
    lea rsi, [rip + tmp_name]
    call str_copy
    mov rdi, '('; call expect_char
    xor r12d, r12d
.efc_args:
    cmp qword ptr [rip + cur_tok], ')'
    je .efc_pop
    call parse_expr
    mov al, 0x50; call emit_u8
    inc r12
    cmp qword ptr [rip + cur_tok], ','
    jne .efc_args
    call next_tok
    jmp .efc_args
.efc_pop:
    call next_tok
    mov rbx, r12
.efc_poplp:
    test rbx, rbx
    jz .efc_call
    dec rbx
    mov rsi, rbx
    call emit_pop_arg_reg
    jmp .efc_poplp
.efc_call:
    mov al, 0xE8; call emit_u8
    mov rax, [rip + code_pos]
    mov rdi, rsp
    call add_call_patch
    xor eax, eax; call emit_u32
    add rsp, 72
    pop r12
    mov qword ptr [rip + expr_width], 64
    mov qword ptr [rip + expr_signed], 1
    ret

# emit_method_call (obj name in tmp_name, method name in tmp_cls_name)
emit_method_call:
    push r12
    push r13
    push r14
    lea rdi, [rip + tmp_name]
    call find_local
    cmp rax, 0; jl .fail_boot_004
    imul rcx, rax, 96
    lea rdx, [rip + locals_tbl]
    mov r13, [rdx + rcx + 64]     # obj rbp_off
    mov r14, [rdx + rcx + 88]     # struct_idx
    imul rcx, r14, 80
    lea rdx, [rip + structs_tbl]
    add rdx, rcx                  # cls_name ptr
    sub rsp, 72
    mov rdi, rdx
    lea rsi, [rip + tmp_cls_name]
    push r13
    call mangle_method            # -> tmp_name
    mov rdi, rsp; add rdi, 8
    lea rsi, [rip + tmp_name]
    call str_copy
    pop r13
    # Push $cslf (arg 0)
    mov rdi, r13; call emit_lea_rbp
    mov al, 0x50; call emit_u8
    mov rdi, '('; call expect_char
    mov r12, 1
.emc_args:
    cmp qword ptr [rip + cur_tok], ')'
    je .emc_pop
    call parse_expr
    mov al, 0x50; call emit_u8
    inc r12
    cmp qword ptr [rip + cur_tok], ','
    jne .emc_args
    call next_tok
    jmp .emc_args
.emc_pop:
    call next_tok
    mov rbx, r12
.emc_poplp:
    test rbx, rbx
    jz .emc_call
    dec rbx
    mov rsi, rbx
    call emit_pop_arg_reg
    jmp .emc_poplp
.emc_call:
    mov al, 0xE8; call emit_u8
    mov rax, [rip + code_pos]
    mov rdi, rsp
    call add_call_patch
    xor eax, eax; call emit_u32
    add rsp, 72
    pop r14
    pop r13
    pop r12
    mov qword ptr [rip + expr_width], 64
    mov qword ptr [rip + expr_signed], 1
    ret

emit_pop_arg_reg:
    cmp rsi, 0; je .pa0
    cmp rsi, 1; je .pa1
    cmp rsi, 2; je .pa2
    cmp rsi, 3; je .pa3
    cmp rsi, 4; je .pa4
    mov al, 0x41; call emit_u8; mov al, 0x59; call emit_u8; ret # pop r9
.pa0: mov al, 0x5F; jmp emit_u8   # pop rdi
.pa1: mov al, 0x5E; jmp emit_u8   # pop rsi
.pa2: mov al, 0x5A; jmp emit_u8   # pop rdx
.pa3: mov al, 0x59; jmp emit_u8   # pop rcx
.pa4: mov al, 0x41; call emit_u8; mov al, 0x58; jmp emit_u8   # pop r8

# ============================================================================
# OPENBSD SYSCALL PIN RECORDER & DETERMINISTIC ELF64 EXECUTABLE WRITER
# ============================================================================
# ob_pin_add(rdi = openbsd_sysno): records (vaddr32, sysno32) in ob_pin_tbl.
# A syscall number listed twice is permitted at any address by OpenBSD's pin_check.
ob_pin_add:
    push rbx
    push rcx
    push rdx
    mov rbx, [rip + ob_pin_cnt]
    xor ecx, ecx
    xor edx, edx
    lea r8, [rip + ob_pin_tbl]
.obp_scan:
    cmp rcx, rbx
    jge .obp_chk
    mov eax, dword ptr [r8 + rcx*8 + 4]
    cmp eax, edi
    jne .obp_nxt
    inc edx
.obp_nxt:
    inc rcx
    jmp .obp_scan
.obp_chk:
    cmp edx, 2
    jge .obp_done
    cmp rbx, 512
    jge .fail_arena
    mov rax, [rip + code_pos]
    add rax, 0x4001A8
    mov dword ptr [r8 + rbx*8 + 0], eax
    mov dword ptr [r8 + rbx*8 + 4], edi
    inc rbx
    mov [rip + ob_pin_cnt], rbx
.obp_done:
    pop rdx
    pop rcx
    pop rbx
    ret

write_elf64_output:
    lea rdi, [rip + elf_hdr_buf]
    xor eax, eax
    mov ecx, 63
.z_lp:
    mov qword ptr [rdi + rcx*8], rax
    dec ecx
    jns .z_lp

    # Compute layout:
    #   0..423   : Ehdr(64) + 6 Phdrs(336) + OpenBSD PT_NOTE(24) = 424 (0x1A8)
    #   424..    : code (cpos bytes), PF_R|PF_X
    #   ro_off.. : page-aligned rodata (ro_sz = max(rpos, 16)), PF_R only (non-exec)
    #   pin_off..: 8-byte aligned PT_OPENBSD_SYSCALLS pin table
    mov r12, [rip + code_pos]
    add r12, 424                        # code_end = 424 + cpos
    mov r13, r12
    add r13, 4095
    and r13, -4096                      # ro_off (page aligned)
    mov r15, [rip + rodata_pos]
    cmp r15, 16
    jae .ob_ro_ok
    mov r15, 16                         # OpenBSD refuses 0-size PT_LOAD
.ob_ro_ok:
    mov rbx, r13
    add rbx, r15                        # ro_end
    mov rcx, rbx
    add rcx, 7
    and rcx, -8                         # pin_off (8-byte aligned)

    # Elf64_Ehdr (64 bytes)
    mov byte ptr [rdi + 0],  0x7F
    mov byte ptr [rdi + 1],  'E'
    mov byte ptr [rdi + 2],  'L'
    mov byte ptr [rdi + 3],  'F'
    mov byte ptr [rdi + 4],  2          # ELFCLASS64
    mov byte ptr [rdi + 5],  1          # ELFDATA2LSB
    mov byte ptr [rdi + 6],  1          # EV_CURRENT
    mov word ptr [rdi + 16], 2          # ET_EXEC
    mov word ptr [rdi + 18], 0x3E       # EM_X86_64
    mov dword ptr [rdi + 20], 1
    mov rax, 0x4001A8
    mov qword ptr [rdi + 24], rax       # e_entry
    mov qword ptr [rdi + 32], 64        # e_phoff
    mov word ptr [rdi + 52], 64         # e_ehsize
    mov word ptr [rdi + 54], 56         # e_phentsize
    mov word ptr [rdi + 56], 6          # e_phnum

    # Phdr[0] (+64): PT_LOAD code (PF_R | PF_X)
    mov dword ptr [rdi + 64], 1
    mov dword ptr [rdi + 68], 5
    mov qword ptr [rdi + 72], 0
    mov rax, 0x400000
    mov qword ptr [rdi + 80], rax
    mov qword ptr [rdi + 88], rax
    mov qword ptr [rdi + 96], r12
    mov qword ptr [rdi + 104], r12
    mov qword ptr [rdi + 112], 4096

    # Phdr[1] (+120): PT_LOAD rodata (PF_R only, non-executable)
    mov dword ptr [rdi + 120], 1
    mov dword ptr [rdi + 124], 4
    mov qword ptr [rdi + 128], r13
    mov rax, 0x400000
    add rax, r13
    mov qword ptr [rdi + 136], rax
    mov qword ptr [rdi + 144], rax
    mov qword ptr [rdi + 152], r15
    mov qword ptr [rdi + 160], r15
    mov qword ptr [rdi + 168], 4096

    # Phdr[2] (+176): PT_GNU_STACK (PF_R | PF_W)
    mov dword ptr [rdi + 176], 0x6474E551
    mov dword ptr [rdi + 180], 6
    mov qword ptr [rdi + 224], 16

    # Phdr[3] (+232): PT_NOTE (OpenBSD identity note at +400)
    mov dword ptr [rdi + 232], 4
    mov dword ptr [rdi + 236], 4
    mov qword ptr [rdi + 240], 400
    mov rax, 0x400190
    mov qword ptr [rdi + 248], rax
    mov qword ptr [rdi + 256], rax
    mov qword ptr [rdi + 264], 24
    mov qword ptr [rdi + 272], 24
    mov qword ptr [rdi + 280], 4

    # Phdr[4] (+288): PT_OPENBSD_SYSCALLS (0x65A3DBE9)
    mov dword ptr [rdi + 288], 0x65A3DBE9
    mov dword ptr [rdi + 292], 4
    mov qword ptr [rdi + 296], rcx      # p_offset = pin_off
    mov rax, [rip + ob_pin_cnt]
    shl rax, 3                          # p_filesz = ob_pin_cnt * 8
    mov qword ptr [rdi + 320], rax
    mov qword ptr [rdi + 336], 4

    # Phdr[5] (+344): PT_OPENBSD_NOBTCFI (0x65A3DBE8)
    mov dword ptr [rdi + 344], 0x65A3DBE8

    # OpenBSD identity note at +400 (24 bytes): "OpenBSD\0", type 1, desc 0
    mov dword ptr [rdi + 400], 8
    mov dword ptr [rdi + 404], 4
    mov dword ptr [rdi + 408], 1
    mov dword ptr [rdi + 412], 0x6E65704F
    mov dword ptr [rdi + 416], 0x00445342
    mov dword ptr [rdi + 420], 0

    # Save layout registers across syscalls: r12=code_end, r13=ro_off, r15=ro_sz, rbx=ro_end, rcx=pin_off
    push rcx
    push rbx

    # open(out_path, O_WRONLY|O_CREAT|O_TRUNC (0x601), 0755)
    mov rdi, [rip + out_path]
    mov esi, BSD_O_OUT
    mov edx, 0755
    mov eax, SYS_OPEN
.Lsys_open_out:
    syscall
    jc .fail_usage
    mov r14, rax

    # write 424-byte ELF64 header + phdrs + note
    mov rdi, r14
    lea rsi, [rip + elf_hdr_buf]
    mov edx, 424
    mov eax, SYS_WRITE
.Lsys_wr_hdr:
    syscall

    # write machine code
    mov rdi, r14
    mov rsi, [rip + code_buf]
    mov rdx, [rip + code_pos]
    mov eax, SYS_WRITE
.Lsys_wr_code:
    syscall

    # write zero padding up to ro_off
    mov rdx, r13
    sub rdx, r12
    test rdx, rdx
    jz .ob_wr_ro
    mov rdi, r14
    lea rsi, [rip + ob_zero_page]
    mov eax, SYS_WRITE
.Lsys_wr_pad1:
    syscall

.ob_wr_ro:
    # write .rodata (and pad to 16 bytes if rpos < 16)
    mov rdx, [rip + rodata_pos]
    test rdx, rdx
    jz .ob_ro_pad
    mov rdi, r14
    mov rsi, [rip + rodata_buf]
    mov eax, SYS_WRITE
.Lsys_wr_ro:
    syscall
.ob_ro_pad:
    mov rdx, r15
    sub rdx, [rip + rodata_pos]
    test rdx, rdx
    jz .ob_wr_pad2
    mov rdi, r14
    lea rsi, [rip + ob_zero_page]
    mov eax, SYS_WRITE
.Lsys_wr_ropad:
    syscall

.ob_wr_pad2:
    pop rbx                             # ro_end
    pop rcx                             # pin_off
    mov rdx, rcx
    sub rdx, rbx
    test rdx, rdx
    jz .ob_wr_pins
    mov rdi, r14
    lea rsi, [rip + ob_zero_page]
    mov eax, SYS_WRITE
.Lsys_wr_pad2:
    syscall

.ob_wr_pins:
    mov rdx, [rip + ob_pin_cnt]
    shl rdx, 3
    test rdx, rdx
    jz .we_chmod
    mov rdi, r14
    lea rsi, [rip + ob_pin_tbl]
    mov eax, SYS_WRITE
.Lsys_wr_pins:
    syscall

.we_chmod:
    mov rdi, r14
    mov esi, 0755
    mov eax, SYS_FCHMOD
.Lsys_fchmod:
    syscall

    mov rdi, r14
    mov eax, SYS_CLOSE
.Lsys_close_out:
    syscall
    ret

.section .openbsd.syscalls, "a", @progbits
.align 4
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
