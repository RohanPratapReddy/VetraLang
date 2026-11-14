# =============================================================================
# 01_start.inc : entry point, pipeline driver, argument parsing, source loading (contract: INTERFACES.md pipeline order)
# Reused/tested source: docs/vetra/x86_64/3-engines-non-std.md snippet 3 (_start), 2-conventions-cli.md snippet 8 (s0_parse_args).
# Command line: stage0 <source> -o <output> [--arena-mb N] [--eol-semicolons] [--dump-tokens] [--dump-symbols] [--dump-code]
#               [--dump-source-len] [--write-source]       (the last five are accepted by non-RELEASE builds only)
# Later-stage routines (lexer, parser, emitter, ELF writer, dumps) may not exist yet; s0_main calls them through CALL_IF,
# which declares the symbol weak and skips the call when it resolves to 0. (`.ifdef sym` cannot be used here: this file is
# assembled before the later modules, and GAS evaluates .ifdef at the point of use, so a later label would read as undefined.)
# =============================================================================

# FLAG_DUMP_SRCLEN / FLAG_WRITE_SRC: module-private test flags (debug builds only). Not in 00_defs.inc; guarded so that a
# later definition there does not clash.
.ifndef FLAG_DUMP_SRCLEN
.equ FLAG_DUMP_SRCLEN, 16           # --dump-source-len: print the source byte count (decimal + LF) to stdout, exit 0
.endif
.ifndef FLAG_WRITE_SRC
.equ FLAG_WRITE_SRC, 32             # --write-source: write the source bytes to the output file via s0_out_file, exit 0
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
# _start: kernel entry (stack: argc, argv[0..], NULL, envp...). Clears RBP, aligns RSP to 16, calls s0_main(RDI=argc, RSI=argv).
# Never returns (s0_main ends in exit_group). Environment variables are never read (determinism).
# ---------------------------------------------------------------------------------------------
_start:
    xor   ebp, ebp
    mov   rdi, qword ptr [rsp]
    lea   rsi, [rsp + 8]
    and   rsp, -16
    call  s0_main
    mov   edi, EXIT_OK
    jmp   s0_sys_exit

# ---------------------------------------------------------------------------------------------
# s0_main: RDI = argc, RSI = argv  ->  never returns. Pipeline (INTERFACES.md):
#   s0_parse_args -> s0_arena_init -> s0_read_source -> [--dump-source-len / --write-source test paths, debug builds]
#   -> [--dump-tokens: s0_dump_tokens, exit 0] -> s0_lex_init -> s0_parse_program -> s0_elf_layout -> s0_fix_resolve_all
#   -> [--dump-symbols: s0_dump_symbols] [--dump-code: s0_dump_code] -> s0_elf_write -> (if it returned an image pointer in
#   RAX != 0 with the length in RDX: s0_out_file(RAX, RDX); the current 14_elf writes the file itself and returns 0) -> exit 0.
# Under -defsym SELFTEST=1 the whole pipeline is replaced by s0_selftest_main (arguments are ignored).
# ---------------------------------------------------------------------------------------------
s0_main:
.ifdef SELFTEST
    jmp   s0_selftest_main
.else
    call  s0_parse_args
    LDS   rdi, S0_arena_mb
    call  s0_arena_init
    call  s0_read_source
.ifndef RELEASE
    LDS   rax, S0_flags
    test  eax, FLAG_DUMP_SRCLEN | FLAG_WRITE_SRC
    jz    .Lstart_no_srctest
    test  eax, FLAG_DUMP_SRCLEN
    jz    .Lstart_no_dumplen
    call  .Lstart_print_srclen
    LDS   rax, S0_flags
.Lstart_no_dumplen:
    test  eax, FLAG_WRITE_SRC
    jz    .Lstart_srctest_done
    LDS   rdi, S0_src_base
    LDS   rsi, S0_src_len
    call  s0_out_file
.Lstart_srctest_done:
    xor   edi, edi
    jmp   s0_sys_exit
.Lstart_no_srctest:
    test  eax, FLAG_DUMP_TOKENS
    jz    .Lstart_no_tokens
    CALL_IF s0_dump_tokens
    xor   edi, edi
    jmp   s0_sys_exit
.Lstart_no_tokens:
.endif
    CALL_IF s0_lex_init
    CALL_IF s0_parse_program
    CALL_IF s0_elf_layout
    CALL_IF s0_fix_resolve_all
.ifndef RELEASE
    LDS   rax, S0_flags
    test  eax, FLAG_DUMP_SYMBOLS
    jz    .Lstart_no_dsym
    CALL_IF s0_dump_symbols
    LDS   rax, S0_flags
.Lstart_no_dsym:
    test  eax, FLAG_DUMP_BYTES
    jz    .Lstart_no_dcode
    CALL_IF s0_dump_code
.Lstart_no_dcode:
.endif
    .weak s0_elf_write
    lea   rax, [rip + s0_elf_write]
    test  rax, rax
    jz    .Lstart_finish
    call  s0_elf_write
    test  rax, rax
    jz    .Lstart_finish
    mov   rdi, rax
    mov   rsi, rdx
    call  s0_out_file
.Lstart_finish:
    xor   edi, edi
    jmp   s0_sys_exit
.endif

.ifndef SELFTEST
.ifndef RELEASE
# .Lstart_print_srclen (private): writes "<S0_src_len>\n" to fd 1. Clobbers scratch registers.
.Lstart_print_srclen:
    sub   rsp, 40
    LDS   rdi, S0_src_len
    mov   rsi, rsp
    call  s0_utoa
    mov   byte ptr [rsp + rax], 10
    lea   rdx, [rax + 1]
    mov   rsi, rsp
    mov   edi, 1
    call  s0_write_all
    add   rsp, 40
    ret
.endif
.endif

# ---------------------------------------------------------------------------------------------
# s0_parse_args: RDI = argc, RSI = argv  ->  RAX = 0, fills S0 (S0_srcname = argv[1], S0_outname = argv[3], S0_arena_mb,
# S0_flags). Any violation is a usage error (s0_usage, exit 2): argc < 4, argv[2] != "-o", an unknown option, a duplicate-free
# check is NOT made (repeating a flag is harmless; the last --arena-mb wins), --arena-mb without a value, a value that is not a
# decimal number or lies outside 17..64. Options start at argv[4]. Clobbers all scratch registers.
# ---------------------------------------------------------------------------------------------
s0_parse_args:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   rbx, rsi                      # argv
    mov   r12, rdi                      # argc
    mov   qword ptr [rip + S0 + S0_arena_mb], ARENA_MB_DEFAULT
    mov   qword ptr [rip + S0 + S0_flags], 0
    cmp   r12, 4
    jl    .Lstart_usage
    mov   rcx, qword ptr [rbx + 16]
    cmp   word ptr [rcx], 0x6F2D        # '-' 'o'
    jne   .Lstart_usage
    cmp   byte ptr [rcx + 2], 0
    jne   .Lstart_usage
    mov   rax, qword ptr [rbx + 8]
    STS   S0_srcname, rax
    mov   rax, qword ptr [rbx + 24]
    STS   S0_outname, rax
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
    or    qword ptr [rip + S0 + S0_flags], rax
    jmp   .Lstart_opt_loop
.Lstart_arena_opt:
    cmp   r13, r12
    jge   .Lstart_usage                 # missing value
    mov   rdi, qword ptr [rbx + r13*8]
    inc   r13
    mov   r14, rdi
    call  s0_strlen
    mov   rsi, rax
    mov   rdi, r14
    call  s0_parse_decimal
    test  edx, edx
    jnz   .Lstart_usage
    cmp   rax, ARENA_MB_DEFAULT
    jb    .Lstart_usage
    cmp   rax, ARENA_MB_MAX
    ja    .Lstart_usage
    STS   S0_arena_mb, rax
    jmp   .Lstart_opt_loop
.Lstart_args_done:
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    xor   eax, eax
    ret
.Lstart_usage:
    jmp   s0_usage

# .Lstart_streq (private): RDI = a (NUL-terminated), RSI = b (NUL-terminated)  ->  EAX = 1 when identical. Clobbers RCX, RDX, RSI, RDI.
.Lstart_streq:
    push  rdi
    push  rsi
    mov   rdi, rsi
    call  s0_strlen
    lea   rdx, [rax + 1]                # compare including the NUL
    pop   rsi
    pop   rdi
    jmp   s0_mem_eq

# ---------------------------------------------------------------------------------------------
# s0_read_source: no inputs  ->  RAX = source length; sets S0_src_len. Opens S0_srcname read-only (EINTR retried), reads it
# whole into the source region with s0_read_all (EINTR/short reads handled), closes it.
# Errors: cannot open / cannot read -> ERR_BOOT_006 "cannot open source file: errno N" / "cannot read source file: errno N";
# file larger than the source region -> ERR_BOOT_002 via s0_fail_region_need(REG_SRC, total size) (exact hint: smallest --arena-mb whose source region holds the whole file).
# A source of exactly the region size is accepted. A source that fills the region has no spare NUL after it
# (lexers must stop at S0_src_len). Clobbers all scratch registers.
# ---------------------------------------------------------------------------------------------
s0_read_source:
    push  rbx
    push  r12
    push  r13
    LDS   rdi, S0_srcname
    mov   esi, O_RDONLY
    xor   edx, edx
    call  s0_open_file
    test  rax, rax
    js    .Lstart_rs_open_fail
    mov   ebx, eax
    mov   edi, ebx
    LDS   rsi, S0_src_base
    mov   rdx, qword ptr [rip + S0 + S0_reg_size + REG_SRC*8]
    call  s0_read_all
    mov   r12, rax
    cmp   r12, -4096
    jne   .Lstart_rs_closed
    # source does not fit: drain the rest of the input to learn its total size (for an exact --arena-mb hint)
    mov   edi, ebx
    call  .Lstart_drain
    mov   r13, rax                      # total size, or -errno
    mov   edi, ebx
    call  s0_sys_close
    test  r13, r13
    js    .Lstart_rs_drain_fail
    mov   edi, REG_SRC
    mov   rsi, r13
    jmp   s0_fail_region_need
.Lstart_rs_drain_fail:
    mov   r12, r13
    jmp   .Lstart_rs_read_fail
.Lstart_rs_closed:
    mov   edi, ebx
    call  s0_sys_close                  # read-only descriptor: a close failure cannot lose data
    test  r12, r12
    js    .Lstart_rs_read_fail
    STS   S0_src_len, r12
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
    jmp   s0_fatal_errno
.Lstart_rs_read_fail:
    neg   r12
    mov   rdx, r12
    lea   rsi, [rip + .Lstart_m_read]
    mov   edi, ERR_BOOT_006
    jmp   s0_fatal_errno

# .Lstart_drain (private): EDI = fd (source already read up to the region size plus the one probe byte)
#   ->  RAX = total input size in bytes (region size + 1 + the rest), or -errno. The rest is read into the (still unused)
#   code region as scratch and discarded; EINTR retried; the scratch length never exceeds the code region size.
.Lstart_drain:
    push  rbx
    push  r12
    push  r13
    mov   ebx, edi
    mov   r12, qword ptr [rip + S0 + S0_reg_size + REG_SRC*8]
    inc   r12                           # bytes consumed so far (region + probe byte)
.Lstart_drain_loop:
    mov   edi, ebx
    LDS   rsi, S0_code_base
    mov   rdx, qword ptr [rip + S0 + S0_reg_size + REG_CODE*8]
    call  s0_sys_read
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
