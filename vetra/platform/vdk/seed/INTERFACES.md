# primitive module contract (x86-64, GNU as Intel syntax)

Authoritative for the module authors. Specs: `docs/vetra/vetra-asm-self-hosting-bootstrap.md` (master 3, 15), `docs/vetra/vetra-bootstrap-arch-x86-64.md` (arch 2, 3), reusable tested snippets in `docs/vetra/x86_64/`, construct bytes in `docs/vetra/x86_64/1-seed-contract.md`.

## Rules
1. One owner per file. Never edit a file you do not own; ask the integrator via your final report.
2. Constants and STATE offsets: `src/definitions.inc` (read-only for module owners; request additions in your report - the integrator adds them. Exception: you may define module-private `.equ` constants inside your own file).
3. Routine ABI: arguments `RDI, RSI, RDX, RCX, R8, R9`, result `RAX` (`RDX` second). Callee-saved: `RBX RBP R12-R15` (a routine that uses them must save/restore). Scratch: `RAX RCX RDX RSI RDI R8-R11`. Every routine has a header comment: purpose, inputs, outputs, clobbers, errors.
4. Global state is the `STATE` block (field offsets `ST_*`), accessed with `LDS reg, ST_x` / `STS ST_x, reg` or `[rip + STATE + ST_x]`. Do not keep compiler state in registers across routine calls.
5. Errors: `FAIL ERR_BOOT_00n, "message"` (macro in definitions; jumps to `prim_fatal`, never returns). Only tags 001, 002, 004, 006 are used. Messages are fixed strings (golden-tested). Before a lexical/parse FAIL the diagnostic line is `ST_tok_line`; lexical errors must set `ST_tok_line` to the offending line first.
6. Every store into a region is bounds-checked first (limit => `ERR_BOOT_002` with the `--arena-mb` hint).
7. No SSE/AVX, no `rep` string ops except in the reviewed copy/set routines, no self-modifying code, no jump tables. Local labels `.L<module>_<name>` (unique per file; GAS local labels are file-global in a single translation unit, so prefix them!). Global labels `prim_*` (compiler) / `rt_*` (emitted runtime stubs).
8. Build: `sh build.sh release|debug|selftest [outdir]` (prints the binary path). Debug-only code is wrapped in `.ifndef RELEASE`; selftest code in `.ifdef SELFTEST` (see `selftest.inc`: define `prim_st_<module>` returning the number of failed tests in EAX and print through `prim_st_report(RDI=name, ESI=1/0)`).
9. Tests: each layer lives in `tests/primitive/<layer>/` with its own `run.sh` (invoked by `tests/primitive/run.sh` with env `PRIMITIVE=<path to release binary>`, `PRIMITIVE_DEBUG`, `PRIMITIVE_SELFTEST`, `TMPDIR`; exit 0 = all pass; print one line per failure). POSIX sh + coreutils + binutils + awk only.
10. Determinism: never use any value that depends on addresses, time, or the environment in anything that reaches the output file.

## Pipeline order (`prim_main` in entry.inc)
`prim_parse_args` -> `prim_arena_init` -> `prim_read_source` -> (`--dump-tokens`: `prim_dump_tokens`, exit 0) -> `prim_lex_init` -> `prim_parse_program` (10..13) -> `prim_fix_resolve_all` -> `prim_elf_write` (14) -> `prim_out_file` (15) -> exit 0. Command line: `primitive <source> -o <output> [--arena-mb N] [--eol-semicolons] [--dump-tokens] [--dump-symbols] [--dump-code]` (`argv[1]` source, `argv[2]` must be `-o`, `argv[3]` output, options after).

## Module APIs

### syscalls.inc
`prim_sys_read(fd,buf,n)`, `prim_sys_write(fd,buf,n)`, `prim_sys_openat(path,flags,mode)` (dirfd is fixed to AT_FDCWD by the wrapper), `prim_sys_close(fd)`, `prim_sys_mmap(len)` (anonymous private RW, returns address or -errno), `prim_sys_fchmod(fd,mode)`, `prim_sys_exit(code)` (exit_group, no return). All return RAX = result or `-errno`.
`prim_read_all(fd, buf, cap)` -> RAX = bytes read (loops to EOF, retries EINTR, handles short reads) or `-errno`; if the file does not fit in `cap` bytes returns `-4096` (caller reports ERR_BOOT_002). `prim_write_all(fd, buf, n)` -> RAX = 0 or `-errno` (EINTR retried, short writes continued).

### diagnostics.inc
`prim_fatal(EDI=tag number, RSI=message ptr)`: writes `[ERR_BOOT_00n] <message> (<srcname>:<ST_tok_line>)\n` to fd 2, `exit(1)`. Works before the source name is set (prints `<args>` as the name). `prim_usage`: prints the usage text to fd 2, `exit(2)`. Region-full errors use message `<region> full; --arena-mb <k> would suffice`-style text built by `prim_fail_region(RDI=region index REG_*)` (k = smallest N that would fit by doubling arithmetic; document the rule in the routine header).

### arena.inc
`prim_arena_init(RDI=arena_mb)`: sizes = default sizes * arena_mb / 17, each rounded up to 4096; ONE `mmap` for the total; fills `ST_arena_base/len`, `ST_reg_base[i]`, `ST_reg_size[i]` and the convenience fields: `ST_src_base`, `ST_sym_base`, `ST_sym_cap` (= largest power of two <= sym_size/64), `ST_patch_base`, `ST_patch_cap` (= patch_size/16), `ST_code_base/cur/end`, `ST_data_base/cur/end`. Range check arena_mb in [17,64] else usage error. DEBUG: guard pages between regions via mprotect (PROT_NONE) are optional and only under `.ifdef DEBUG`.

### strings.inc
`prim_strlen(ptr)`, `prim_mem_copy(dst,src,n)`, `prim_mem_move(dst,src,n)`, `prim_mem_set(dst,byte,n)`, `prim_mem_eq(a,b,n)` -> 1/0, `prim_utoa(value, buf)` -> RAX = digits written (decimal, no NUL), `prim_itoa(value signed, buf)`, `prim_parse_decimal(ptr,len)` -> RAX value, RDX status (0 ok, 1 invalid, 2 overflow of 64 bits).

### hash.inc (written by the integrator)
`prim_fnv1a64(ptr,len)`, `prim_fnv1a64_update(hash,ptr,len)`, `prim_hash_mix(hash, scope)` -> key, `prim_sym_index(key, cap)` -> initial slot.

### lexer.inc
Token state in STATE: `ST_tok_kind/line/value/ptr/len` (current) and `ST_peek_*` + `ST_peek_valid`. IDENT: value = FNV-1a64 of the name, ptr/len = name inside the source. INT: value = the 64-bit value (wraps for >= 2^63, > 64 bits is a FAIL). STR: value = byte offset of the decoded, NUL-terminated string inside the data region, ptr/len = its address/decoded length. Keyword and operator tokens: value 0.
`prim_lex_init`: cursor = src_base, line = 1, peek invalid, builds the keyword table (17 strings hashed at startup, no hard-coded hashes). `prim_lex_next`: current token := peek if valid else scan; returns RAX = kind. `prim_lex_peek`: scan into peek if needed; returns RAX = kind of the next token without consuming. `prim_lex_save(RDI=buf, 16 qwords)` / `prim_lex_restore(RDI=buf)`: snapshot/restore everything (cursor, line, current + peek incl. ptr/len, peek_valid). `prim_tok_name(RDI=kind)` -> RAX = pointer to NUL-terminated token-kind name (for dumps and diagnostics). `prim_dump_tokens` (under `.ifndef RELEASE`): prints one line per token `KIND line value` to fd 1 until EOF (format in `tests/primitive/lex/FORMAT.md`, written by the lexer owner). EOL rule: compiled in, enabled only when `FLAG_EOL_SEMI` (continuation mask per `docs/vetra/x86_64/2-conventions-cli.md` snippet 2).
Lexical rules: master 15.1 (ASCII identifiers <= 60, `__x__` rejected, `/` alone rejected, `<<` `>>` lex as two comparisons, `#` and non-nesting `/? ?/` comments, literal forms and escapes). Memory: string literals are appended to the data region (`ST_data_cur`).

### symbols.inc
`prim_sym_find(hash, scope, ptr, len)` -> RAX = record or 0 (key = `prim_hash_mix`, linear probing, name compare against source text); `prim_sym_insert(kind, hash, scope, ptr, len)` -> RAX = new zeroed record with HASH/KIND/NAMEOFF/NAMELEN set (`ST_sym_count` incremented; full => ERR_BOOT_002; the caller checks for redefinition with `prim_sym_find` first); `prim_sym_lookup(hash, ptr, len)` -> record found in scope `ST_scope`, else scope 0, else 0; `prim_scope_of_struct(rec)` -> scope id for its fields; `prim_sym_index_of(rec)` -> small integer id; `prim_dump_symbols` (debug).

### emitter.inc
`prim_emit_u8(DIL)`, `prim_emit_u16`, `prim_emit_u32(EDI)`, `prim_emit_u64(RDI)`, `prim_emit_bytes(RSI=ptr, RCX=n)` (all bounds-checked against `ST_code_end`). Construct emitters (names fixed, one per row of `docs/vetra/x86_64/1-seed-contract.md` sections A and B; bytes must equal that table): `prim_e_mov_rax_imm64(RDI)`, `prim_e_mov_eax_imm32(EDI)`, `prim_e_mov_rax_simm32(EDI)`, `prim_e_add/sub/imul/and/or/xor_rax_rbx`, `prim_e_shl/shr/sar_rax_cl`, `prim_e_neg_rax`, `prim_e_not_rax`, `prim_e_cmp_rax_rbx`, `prim_e_setcc_movzx(EDI=cc: 4 e,5 ne,0xC l,0xD ge,0xE le,0xF g,2 b,3 ae,6 be,7 a)`, `prim_e_test_rax_rax`, `prim_e_cqo_idiv_rbx`, `prim_e_mov_rbx_rax`, `prim_e_push_rax`, `prim_e_pop_rax`, `prim_e_pop_rcx`, `prim_e_pop_rdx`, `prim_e_pop_rsi`, `prim_e_pop_rdi`, `prim_e_pop_r8`, `prim_e_pop_r9`, `prim_e_load_local(EDI=slot)`, `prim_e_store_local(EDI=slot)`, `prim_e_lea_local(EDI=slot)` (slot disp = -8*(1+slot), disp8 when it fits else disp32), `prim_e_load_u8_idx`, `prim_e_store_u8_idx`, `prim_e_load_i64_ptr`, `prim_e_store_i64_ptr`, `prim_e_load_field(EDI=index)`, `prim_e_store_field(EDI=index)`, `prim_e_prologue` (emits `push rbp; mov rbp,rsp; sub rsp, imm32=0` and records the imm32 address in `ST_frame_fix`), `prim_e_epilogue_ret` (`leave; ret`), `prim_e_call_rel32` / `prim_e_jmp_rel32` / `prim_e_jcc_rel32(EDI=cc)` -> RAX = address of the rel32 field (placeholder 0), `prim_e_syscall`. Fix-ups: `prim_fix_add(site, label_id)`; `prim_patch_rel32(site, target)` -> RAX 0 ok, ERR_BOOT_004 on overflow; `prim_fix_resolve_label(label_id, target)` patches every pending record of that id and removes them; `prim_fix_resolve_all` resolves rodata/bss records (bit 63/62 of label_id, see definitions) and fails with ERR_BOOT_004 for unresolved function labels (message names the symbol).

### expressions.inc .. elf_writer.inc, output.inc
Specified by the expression, statement, declaration and output modules (see their header comments).
