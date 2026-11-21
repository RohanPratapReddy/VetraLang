# =============================================================================
# entry.inc : entry point, pipeline driver, argument parsing, source loading (contract: docs/.vetra/platform/vdk/seed/INTERFACES.md pipeline order)
# Reused/tested source: docs/vetra/x86_64/3-engines-non-std.md snippet 3 (_start), 2-conventions-cli.md snippet 8 (prim_parse_args).
# Command line: primitive <source> -o <output> [--arena-mb N] [--eol-semicolons] [--dump-tokens] [--dump-symbols] [--dump-code]
#               [--dump-source-len] [--write-source]       (the last five are accepted by non-RELEASE builds only)
# Later-stage routines (lexer, parser, emitter, ELF writer, dumps) may not exist yet; prim_main calls them through CALL_IF,
# which declares the symbol weak and skips the call when it resolves to 0. (`.ifdef sym` cannot be used here: this file is
# assembled before the later modules, and GAS evaluates .ifdef at the point of use, so a later label would read as undefined.)
# =============================================================================

# FLAG_DUMP_SRCLEN / FLAG_WRITE_SRC: module-private test flags (debug builds only). Not in definitions.inc; guarded so that a
# later definition there does not clash.
.ifndef FLAG_DUMP_SRCLEN
.equ FLAG_DUMP_SRCLEN, 16           # --dump-source-len: print the source byte count (decimal + LF) to stdout, exit 0
.endif
.ifndef FLAG_WRITE_SRC
.equ FLAG_WRITE_SRC, 32             # --write-source: write the source bytes to the output file via prim_out_file, exit 0
.endif

# CALL_IF fn : call fn when it is linked in (weak reference resolves to 0 otherwise). Clobbers RAX plus whatever fn clobbers.
.macro CALL_IF fn
    .weak \fn
    lea   rax, [rip + \fn]
    test  rax, rax
    jz    .Lstart_skip\@
    call  \fn
.Lstart_skip\@:
.endm

.text
.globl _start
# ---------------------------------------------------------------------------------------------
# _start: kernel entry (stack: argc, argv[0..], NULL, envp...). Clears RBP, aligns RSP to 16, calls prim_main(RDI=argc, RSI=argv).
# Never returns (prim_main ends in exit_group). Environment variables are never read (determinism).
# ---------------------------------------------------------------------------------------------
_start:
    xor   ebp, ebp
    mov   rdi, qword ptr [rsp]
    lea   rsi, [rsp + 8]
    and   rsp, -16
    call  prim_main
    mov   edi, EXIT_OK
    jmp   prim_sys_exit

# ---------------------------------------------------------------------------------------------
# prim_main: RDI = argc, RSI = argv  ->  never returns. Pipeline (docs/.vetra/platform/vdk/seed/INTERFACES.md):
#   prim_parse_args -> prim_arena_init -> prim_read_source -> [--dump-source-len / --write-source test paths, debug builds]
#   -> [--dump-tokens: prim_dump_tokens, exit 0] -> prim_lex_init -> prim_parse_program -> prim_elf_layout -> prim_fix_resolve_all
#   -> [--dump-symbols: prim_dump_symbols] [--dump-code: prim_dump_code] -> prim_elf_write -> (if it returned an image pointer in
#   RAX != 0 with the length in RDX: prim_out_file(RAX, RDX); the current elf_writer writes the file itself and returns 0) -> exit 0.
# Under -defsym SELFTEST=1 the whole pipeline is replaced by prim_selftest_main (arguments are ignored).
# ---------------------------------------------------------------------------------------------
prim_main:
.ifdef ENCTEST
    jmp   prim_enc_driver_main
.endif
.ifdef SELFTEST
    jmp   prim_selftest_main
.else
    call  prim_parse_args
    LDS   rdi, ST_arena_mb
    call  prim_arena_init
    call  prim_read_source
.ifndef RELEASE
    LDS   rax, ST_flags
    test  eax, FLAG_DUMP_SRCLEN | FLAG_WRITE_SRC
    jz    .Lstart_no_srctest
    test  eax, FLAG_DUMP_SRCLEN
    jz    .Lstart_no_dumplen
    call  .Lstart_print_srclen
    LDS   rax, ST_flags
.Lstart_no_dumplen:
    test  eax, FLAG_WRITE_SRC
    jz    .Lstart_srctest_done
    LDS   rdi, ST_src_base
    LDS   rsi, ST_src_len
    call  prim_out_file
.Lstart_srctest_done:
    xor   edi, edi
    jmp   prim_sys_exit
.Lstart_no_srctest:
    test  eax, FLAG_DUMP_TOKENS
    jz    .Lstart_no_tokens
    CALL_IF prim_dump_tokens
    xor   edi, edi
    jmp   prim_sys_exit
.Lstart_no_tokens:
.endif
    CALL_IF prim_lex_init
    CALL_IF prim_parse_program
    CALL_IF prim_elf_layout
    CALL_IF prim_fix_resolve_all
.ifndef RELEASE
    LDS   rax, ST_flags
    test  eax, FLAG_DUMP_SYMBOLS
    jz    .Lstart_no_dsym
    CALL_IF prim_dump_symbols
    LDS   rax, ST_flags
.Lstart_no_dsym:
    test  eax, FLAG_DUMP_BYTES
    jz    .Lstart_no_dcode
    CALL_IF prim_dump_code
.Lstart_no_dcode:
.endif
    .weak prim_elf_write
    lea   rax, [rip + prim_elf_write]
    test  rax, rax
    jz    .Lstart_finish
    call  prim_elf_write
    test  rax, rax
    jz    .Lstart_finish
    mov   rdi, rax
    mov   rsi, rdx
    call  prim_out_file
.Lstart_finish:
    xor   edi, edi
    jmp   prim_sys_exit
.endif

.ifndef SELFTEST
.ifndef RELEASE
# .Lstart_print_srclen (private): writes "<ST_src_len>\n" to fd 1. Clobbers scratch registers.
.Lstart_print_srclen:
    sub   rsp, 40
    LDS   rdi, ST_src_len
    mov   rsi, rsp
    call  prim_utoa
    mov   byte ptr [rsp + rax], 10
    lea   rdx, [rax + 1]
    mov   rsi, rsp
    mov   edi, 1
    call  prim_write_all
    add   rsp, 40
    ret
.endif
.endif

# ---------------------------------------------------------------------------------------------
# prim_parse_args: RDI = argc, RSI = argv  ->  RAX = 0, fills STATE (ST_srcname = argv[1], ST_outname = argv[3], ST_arena_mb,
# ST_flags). Any violation is a usage error (prim_usage, exit 2): argc < 4, argv[2] != "-o", an unknown option, a duplicate-free
# check is NOT made (repeating a flag is harmless; the last --arena-mb wins), --arena-mb without a value, a value that is not a
# decimal number or lies outside 17..64. Options start at argv[4]. Clobbers all scratch registers.
# ---------------------------------------------------------------------------------------------
prim_parse_args:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   rbx, rsi                      # argv
    mov   r12, rdi                      # argc
    mov   qword ptr [rip + STATE + ST_arena_mb], ARENA_MB_DEFAULT
    mov   qword ptr [rip + STATE + ST_flags], 0
    cmp   r12, 4
    jl    .Lstart_usage
    mov   rcx, qword ptr [rbx + 16]
    cmp   word ptr [rcx], 0x6F2D        # '-' 'o'
    jne   .Lstart_usage
    cmp   byte ptr [rcx + 2], 0
    jne   .Lstart_usage
    mov   rax, qword ptr [rbx + 8]
    STS   ST_srcname, rax
    mov   rax, qword ptr [rbx + 24]
    STS   ST_outname, rax
    mov   r13d, 4                       # next argv index
.Lstart_opt_loop:
    cmp   r13, r12
    jge   .Lstart_args_done
    mov   r14, qword ptr [rbx + r13*8]  # current option string
    inc   r13
    mov   rdi, r14
    lea   rsi, [rip + .Lstart_opt_arena]
    call  .Lstart_streq
    test  eax, eax
    jnz   .Lstart_arena_opt
    lea   r9, [rip + .Lstart_opt_table]
.Lstart_tab_loop:
    mov   rsi, qword ptr [r9]
    test  rsi, rsi
    jz    .Lstart_usage                 # unknown option
    push  r9
    mov   rdi, r14
    call  .Lstart_streq
    pop   r9
    test  eax, eax
    jnz   .Lstart_tab_hit
    add   r9, 16
    jmp   .Lstart_tab_loop
.Lstart_tab_hit:
    mov   rax, qword ptr [r9 + 8]
    or    qword ptr [rip + STATE + ST_flags], rax
    jmp   .Lstart_opt_loop
.Lstart_arena_opt:
    cmp   r13, r12
    jge   .Lstart_usage                 # missing value
    mov   rdi, qword ptr [rbx + r13*8]
    inc   r13
    mov   r14, rdi
    call  prim_strlen
    mov   rsi, rax
    mov   rdi, r14
    call  prim_parse_decimal
    test  edx, edx
    jnz   .Lstart_usage
    cmp   rax, ARENA_MB_DEFAULT
    jb    .Lstart_usage
    cmp   rax, ARENA_MB_MAX
    ja    .Lstart_usage
    STS   ST_arena_mb, rax
    jmp   .Lstart_opt_loop
.Lstart_args_done:
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    xor   eax, eax
    ret
.Lstart_usage:
    jmp   prim_usage

# .Lstart_streq (private): RDI = a (NUL-terminated), RSI = b (NUL-terminated)  ->  EAX = 1 when identical. Clobbers RCX, RDX, RSI, RDI.
.Lstart_streq:
    push  rdi
    push  rsi
    mov   rdi, rsi
    call  prim_strlen
    lea   rdx, [rax + 1]                # compare including the NUL
    pop   rsi
    pop   rdi
    jmp   prim_mem_eq

# ---------------------------------------------------------------------------------------------
# prim_read_source: no inputs  ->  RAX = source length; sets ST_src_len. Opens ST_srcname read-only (EINTR retried), reads it
# whole into the source region with prim_read_all (EINTR/short reads handled), closes it.
# Errors: cannot open / cannot read -> ERR_BOOT_006 "cannot open source file: errno N" / "cannot read source file: errno N";
# file larger than the source region -> ERR_BOOT_002 via prim_fail_region_need(REG_SRC, total size) (exact hint: smallest --arena-mb whose source region holds the whole file).
# A source of exactly the region size is accepted. A source that fills the region has no spare NUL after it
# (lexers must stop at ST_src_len). Clobbers all scratch registers.
# ---------------------------------------------------------------------------------------------
prim_read_source:
    push  rbx
    push  r12
    push  r13
    LDS   rdi, ST_srcname
    mov   esi, O_RDONLY
    xor   edx, edx
    call  prim_open_file
    test  rax, rax
    js    .Lstart_rs_open_fail
    mov   ebx, eax
    mov   edi, ebx
    LDS   rsi, ST_src_base
    mov   rdx, qword ptr [rip + STATE + ST_reg_size + REG_SRC*8]
    call  prim_read_all
    mov   r12, rax
    cmp   r12, -4096
    jne   .Lstart_rs_closed
    # source does not fit: drain the rest of the input to learn its total size (for an exact --arena-mb hint)
    mov   edi, ebx
    call  .Lstart_drain
    mov   r13, rax                      # total size, or -errno
    mov   edi, ebx
    call  prim_sys_close
    test  r13, r13
    js    .Lstart_rs_drain_fail
    mov   edi, REG_SRC
    mov   rsi, r13
    jmp   prim_fail_region_need
.Lstart_rs_drain_fail:
    mov   r12, r13
    jmp   .Lstart_rs_read_fail
.Lstart_rs_closed:
    mov   edi, ebx
    call  prim_sys_close                  # read-only descriptor: a close failure cannot lose data
    test  r12, r12
    js    .Lstart_rs_read_fail
    STS   ST_src_len, r12
    mov   rax, r12
    pop   r13
    pop   r12
    pop   rbx
    ret
.Lstart_rs_open_fail:
    neg   rax
    mov   rdx, rax
    lea   rsi, [rip + .Lstart_m_open]
    mov   edi, ERR_BOOT_006
    jmp   prim_fatal_errno
.Lstart_rs_read_fail:
    neg   r12
    mov   rdx, r12
    lea   rsi, [rip + .Lstart_m_read]
    mov   edi, ERR_BOOT_006
    jmp   prim_fatal_errno

# .Lstart_drain (private): EDI = fd (source already read up to the region size plus the one probe byte)
#   ->  RAX = total input size in bytes (region size + 1 + the rest), or -errno. The rest is read into the (still unused)
#   code region as scratch and discarded; EINTR retried; the scratch length never exceeds the code region size.
.Lstart_drain:
    push  rbx
    push  r12
    push  r13
    mov   ebx, edi
    mov   r12, qword ptr [rip + STATE + ST_reg_size + REG_SRC*8]
    inc   r12                           # bytes consumed so far (region + probe byte)
.Lstart_drain_loop:
    mov   edi, ebx
    LDS   rsi, ST_code_base
    mov   rdx, qword ptr [rip + STATE + ST_reg_size + REG_CODE*8]
    call  prim_sys_read
    cmp   rax, -EINTR
    je    .Lstart_drain_loop
    cmp   rax, -4095
    jae   .Lstart_drain_ret
    test  rax, rax
    jz    .Lstart_drain_eof
    add   r12, rax
    jmp   .Lstart_drain_loop
.Lstart_drain_eof:
    mov   rax, r12
.Lstart_drain_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret

.section .rodata
.Lstart_opt_arena:  .asciz "--arena-mb"
.Lstart_opt_eol:    .asciz "--eol-semicolons"
.ifndef RELEASE
.Lstart_opt_dtok:   .asciz "--dump-tokens"
.Lstart_opt_dsym:   .asciz "--dump-symbols"
.Lstart_opt_dcode:  .asciz "--dump-code"
.Lstart_opt_dlen:   .asciz "--dump-source-len"
.Lstart_opt_wsrc:   .asciz "--write-source"
.endif
.Lstart_m_open:     .asciz "cannot open source file"
.Lstart_m_read:     .asciz "cannot read source file"
.balign 8
.Lstart_opt_table:
    .quad .Lstart_opt_eol, FLAG_EOL_SEMI
.ifndef RELEASE
    .quad .Lstart_opt_dtok, FLAG_DUMP_TOKENS
    .quad .Lstart_opt_dsym, FLAG_DUMP_SYMBOLS
    .quad .Lstart_opt_dcode, FLAG_DUMP_BYTES
    .quad .Lstart_opt_dlen, FLAG_DUMP_SRCLEN
    .quad .Lstart_opt_wsrc, FLAG_WRITE_SRC
.endif
    .quad 0, 0
.text
