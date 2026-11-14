# Bootstrap compiler: part files

The bootstrap compiler is a compiler for the primitive language level written in that same level (so the primitive compiler can build it). The primitive compiler reads exactly one source file and has no import mechanism, so the compiler is written as small part files in this folder and `../../tools/amalgam.sh` joins them into the one generated unit `../bootstrap_compiler.vtra`, which is committed and never edited by hand.

## Build

```sh
sh ../../tools/amalgam.sh            # check the parts, substitute constants, write ../bootstrap_compiler.vtra, print the symbol budget
sh ../../tools/amalgam.sh --check    # verify the committed unit is current (used by the tests and CI)
sh ../../tools/amalgam.sh --budget   # checks and budget only
primitive_x86_64 ../bootstrap_compiler.vtra -o bootstrap_compiler --arena-mb 48
```

Only `state.vtra` exists today; it is a real part that compiles and runs with the primitive compiler (the tools test layer links it with a tiny `main` and runs it). The driver part will provide the compiler's `main`.

## Files

| File | Role |
| :--- | :--- |
| `order.txt` | The part names in dependency order, one per line: the only ordering authority. A part may only require parts listed above it. |
| `constants.tbl` | The ALL-CAPS constants used by the parts (`NAME VALUE [# comment]`, `@group NAME` ... `@end` for distinct-value groups, `@allow WORD`). Substituted textually by `../../tools/subst_consts.awk`; the primitive level has no constant declarations. |
| `<name>.vtra` | One part. Starts with a header: `# PART <name>`, `# LEVEL L0..L3` (optional), `# OWNER <id>` (optional), `# REQUIRES <part>,...` or `none`, `# PROVIDES <prefix>_*,...`. Part files are not valid primitive source on their own (they use constant names). |

## Style rules for part files (checked by `../../tools/lint_names.sh` and `amalgam.sh`)

1. Every function, struct and buffer name has a module prefix and an underscore (`lx_next`, `ar_alloc`, `Lx_args`) that matches the part's `PROVIDES` list. Every parameter and local is one lowercase word without underscore (`kind`, `cur`, `len`): the primitive compiler never reclaims a local, so a local named like a global would be an error, and disjoint spellings make collisions impossible.
2. Constants are ALL-CAPS words from `constants.tbl`; strings and comments are never rewritten.
3. At most 6 parameters per function; identifiers at most 60 characters; no dunder identifiers; no function longer than 120 lines.
4. State lives in `$buf` blocks of 8-byte slots reached through accessor functions; no other globals.
5. Descriptive file and identifier names only: no numbers or ordinal prefixes in names.

## Planned parts, in dependency order

Each part is added to `order.txt` when it is written. Prefixes are the module prefixes of rule 1.

| Part file | Prefix | Contents |
| :--- | :--- | :--- |
| `state` | `st_` | state block, region table, slot accessors, option flags (exists) |
| `syscalls` | `sy_` | syscall wrappers, read-all and write-all loops, file open helpers, exit |
| `strings` | `sr_` | length, copy, move, set, compare, decimal and hex conversion |
| `hashing` | `hs_` | FNV-1a 64-bit hash, resumable form, scope mixing, probe helpers |
| `regions` | `ar_` | region mapping, bump allocation, mark and rewind, usage report |
| `diagnostics` | `dg_` | message table access, fatal diagnostic line, usage text |
| `units` | `un_` | unit table, path normalisation, import discovery, post-order unit list |
| `lexer` | `lx_` | character classes, identifiers, keywords, literals, comments, end-of-line rule |
| `token_dump` | `td_` | the `--dump-tokens` output in the primitive compiler's format |
| `nodes` | `nd_` | syntax tree node kinds, constructors, accessors |
| `types` | `ty_` | type table, interning, layout, assignability, casts |
| `symbols` | `sm_` | symbol table, block visibility, overload chains |
| `prescan` | `ps_` | pre-scan of names, layouts, signatures and buffers |
| `const_eval` | `ce_` | constant evaluator, size and alignment queries |
| `expression_parser` | `pe_` | precedence-climbing expression parser with attribution calls |
| `statement_parser` | `pt_` | statements, blocks, conditionals and loops |
| `declaration_parser` | `pd_` | struct, function, buffer and later declaration forms |
| `attribution` | `at_` | per-node typing: names, types, conversions, calls, literals |
| `patterns` | `mt_` | patterns and exhaustiveness (later level) |
| `monomorphization` | `mo_` | generic instantiation (later level) |
| `overloads` | `uf_` | method-call and overload resolution (later level) |
| `emitter` | `em_` | template table access, byte emitters, label and fix-up table |
| `expression_codegen` | `cx_` | expression code generation |
| `statement_codegen` | `cs_` | statement code generation, frames, loops, return chain |
| `aggregate_codegen` | `ca_` | struct, array, slice, enum and match code generation (later level) |
| `call_codegen` | `cc_` | calls, intrinsics, runtime stubs |
| `elf_writer` | `ef_` | layout and ELF writer |
| `driver` | `dr_` | command line, pipeline driver, dumps; provides `main` |

The first parts to be written are `state`, `syscalls`, `strings`, `hashing`, `regions` and `diagnostics`; the symbol budget printed by `amalgam.sh` (ceiling 16,384 live symbols at the default arena, 32,768 from `--arena-mb 34`; the build uses `--arena-mb 48`) is watched after each part is added. Features of later language levels land in new part files named for the feature, with a one-line hook in the base part.
