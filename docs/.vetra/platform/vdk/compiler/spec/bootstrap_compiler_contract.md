# Contract between the primitive compiler and the bootstrap compiler

The primitive compiler (`platform/vdk/seed`, written in x86-64 assembly) is the first link of the bootstrap chain. The bootstrap compiler is the next link: a compiler for the same base language written in that language and compiled by the primitive compiler, later compiling itself. This document says what the bootstrap compiler (the "replacement") must reproduce exactly, which differences are explicitly permitted (waivers), which unusual behaviours of the primitive compiler it must copy on purpose, and what it may do differently.

Sources of truth, in this order: the tests under `tests/platform/vdk/seed` (all green), then `primitive_language.md` (the accepted language, typing, limits and diagnostics) and `primitive_code_layout.md` (the output bytes), then the generated tables `primitive_templates.table` (the bytes the primitive compiler emits for each construct) and `primitive_messages.table` (every diagnostic text). Where those disagree the tests win and the disagreement is a documented discrepancy, not a licence to choose.

The primitive compiler is frozen except for bug fixes. A bug fix needs a test that fails first, and changes this document, the language and layout documents, the tables and the replacement together. Until such a fix exists, the primitive compiler's behaviour is the specification, quirks included.

## 1. What the replacement must reproduce

Let `P` be the primitive compiler and `B` the replacement, both run on the same source `s` with the same options, in the same directory, with an empty environment.

| Id | Obligation | Verified by |
| :--- | :--- | :--- |
| `con.accept` | `B` accepts `s` if and only if `P` accepts it (language of `primitive_language.md`, including every limit of its section 9 that is a language limit: identifier length 60, at most 6 parameters and 6 call arguments, loop depth 64, buffer sizes below 4 GiB, string and literal forms). | the differential of section 6 over the corpus |
| `con.bytes` | For every accepted program the output file of `B` is byte-identical to the output file of `P`: header, code, padding, data, size (`primitive_code_layout.md` sections 1 to 8). No section of the file may differ, including padding bytes, the 176-byte header and the 93-byte prelude. | `cmp` of the two files |
| `con.status` | Exit status 0 on success, 1 on a diagnostic, 2 on a usage error. | exit status comparison |
| `con.nofile` | When the exit status is 1 or 2, no output file is created, truncated or modified. The output is written only after the whole program compiled. | `test -e` / content check |
| `con.diag.shape` | On exit 1, standard error holds exactly one line `[ERR_BOOT_0nn] <message> (<source name>:<line>)` and nothing else; the source name is `argv[1]` verbatim. | stderr comparison |
| `con.diag.tag` | The tag (`ERR_BOOT_001`, `002`, `004`, `006`) equals `P`'s. | parsed stderr |
| `con.diag.line` | The line equals `P`'s, following the line rules `diag.line.*` of `primitive_language.md` (the line of the token examined, the identifier line for name errors, the token after `)` for argument-count errors, the end-of-input line for end-of-input errors, line 0 for host errors). | parsed stderr |
| `con.diag.text` | The message text equals `P`'s for every message of `primitive_messages.table`, except the capacity messages of waiver W2. Template messages (`expected <spelling>`, `function <name> is not defined`, `unsupported Language-1 type: <name>`) are instantiated exactly as `P` does (token spellings as in section 10.3 of `primitive_language.md`, identifiers cut at 60 bytes). | stderr comparison; the `diag` goldens |
| `con.diag.order` | When a program contains several faults, `B` reports the one `P` reports first: lexical errors of the whole file before any other, then the errors of the main pass in file order (a call of a never-declared function at the call), then `function main is not defined` last. | the differential, `parse/r_lex_bad_int`, `diag/p_*` |
| `con.usage` | The usage conditions of `cli.usage` give exit status 2 and the same usage text on standard error, and create nothing. | usage cases of `diag/run` |
| `con.options` | `--arena-mb N` (17..64 validated, default 17) and `--eol-semicolons` behave as in `primitive_language.md` section 1 and section 2.9; every other option is a usage error. | the `lex/eol-*` cases, usage cases |
| `con.dump.tokens` | `--dump-tokens` (if `B` offers debug dumps) prints exactly the format of `lex/FORMAT` for every file of the lexical layer (`lex/*.tok`, `lex/*.err`). | `lex` layer run against `B` |
| `con.dump.code` | `--dump-code` prints the code buffer in the hexadecimal format of `primitive_code_layout.md` section 9, byte-identical to `P`'s for every program of the `codegen` and `disasm` layers; it is the tool that localizes a byte difference to a function. | `codegen`, `disasm` layers run against `B` |
| `con.source.read` | The source is read to its end, whatever its size up to the language's capacity (W6); embedded NUL, CR, high bytes behave as in section 2 of `primitive_language.md`. | `lex` layer, `base` layer |
| `con.deterministic` | The output file and every diagnostic are a pure function of the source bytes and the options; none of the 29 scenarios of `determinism/run` may change a byte. | `determinism` layer |
| `con.run` | The compiled programs behave as `P`'s: identical exit status and output for the `end_to_end` programs and the 30 generated categories of `arith` (implied by `con.bytes`, checked independently to guard the comparison itself). | `end_to_end`, `arith` layers |

A rule that cannot hold, for a reason other than one of the waivers below, is a defect of `B` unless the owner records a new waiver with a reason.

## 2. Waivers

The waivers are the only places where `B` may differ from `P` in an observable way for a program in the shared language. Each is a row of the machine-checked waiver list used by the differential; a difference that is not listed is a failure.

| Id | Difference permitted | Reason | What stays the same |
| :--- | :--- | :--- | :--- |
| `W1` output mode | `B` may create the output with the mode the process creation mask allows (the requested 0755 reduced by the umask) instead of forcing 0755 with `fchmod` when the output is a regular file. The build driver sets the mode with `chmod`. | The base language has exactly six system call forms (open, read, write, close, mmap, exit); there is no way to change a file mode or to ask whether a file is a regular file. | the bytes of the file |
| `W2` capacity | The texts and thresholds of the capacity diagnostics may differ: symbol table full, patch (fix-up) table full, source, code and data buffer full, function-name pool full, frame too large, the `--arena-mb <k>` hints, and the nesting counter of 2000 units (`nesting too deep`). `B` has its own capacities. `B` must still fail with `ERR_BOOT_002` and a one-line diagnostic (never crash, loop or truncate output) when it runs out of room, and it must accept every program that `P` accepts at `--arena-mb 64` and every program of the shared corpus. | `B` is not a program with five fixed regions in one 17 MiB mapping. | every *language* limit stays identical: identifier length 60, at most 6 parameters and 6 call arguments, loop depth 64 (`loops nested deeper than 64 levels` at 65, `ERR_BOOT_002`), string and number literal forms and ranges, `$buf` sizes (`total $buf size exceeds 4 GiB`), the 60-byte bound after the `$` of a keyword lexeme |
| `W3` symbol dump | `--dump-symbols` may use `B`'s own order (for example definition order) instead of `P`'s symbol-table slot order. `--dump-tokens` and `--dump-code` may not differ. | slot order is an artifact of `P`'s hash table | the other two dumps |
| `W4` error races | When a capacity error raised while emitting a function and a later grammar error could both be reported, `B` reports whichever it detects first in its own pipeline order. | emission is per declaration in both compilers, but the pipelines differ; no committed test reaches such a case | all cases without a capacity error |
| `W5` arena option | `--arena-mb N` is validated (17..64, otherwise a usage error) and scales only `B`'s soft capacities; it never changes the bytes. | parity of the command line | the validation, the usage text |
| `W6` input source | The source may be read from a pipe or FIFO only after end of input (as `P` does); no other input source exists. | same as `P` | nothing |

## 3. Known behaviours that the replacement must copy on purpose

Each item below is either listed as a quirk in `primitive_language.md` section 13 or follows from a rule that a re-implementer would be tempted to "improve". `B` must reproduce them. Each has a pointer to the rule and to evidence. They are grouped by where `B` would otherwise deviate.

### 3.1 Typing and code selection

| Id | Behaviour | Reference |
| :--- | :--- | :--- |
| `cp.lit.adopt` | Integer literals have a flexible type that adopts the other operand's type; the effective type of a binary operation is the left operand's type unless the left operand is a literal; two literals give a literal that behaves as `int64` wherever a decision is needed. A negative literal (`-1`, the unary minus of a literal) is still a literal. | `typ.lit.*`; `parse/a_literal_adoption`, `codegen/lit_adopts_unsigned_compare` |
| `cp.lit.shift` | A shift with a literal left operand has type literal (not `int64`), which then adopts the next operand's type (Q1). | `typ.shift.result` |
| `cp.cmp.signed` | Relational operators are signed only for effective type `int64`; `//`, `%` use the signed floor block only for effective type `int64` (others the unsigned block); `>&s` is arithmetic only when the *left operand's own* type is `int64` or a literal. These three decisions use different operands (effective type, effective type, left type). | `typ.cmp.signedness`, `typ.div.signedness`, `typ.shift.right` |
| `cp.ptr.types` | `ptr + int` and `int + ptr` give `ptr`; `ptr + ptr` gives `ptr`; `ptr - ptr` and `struct - ptr` combinations give `int64`; `int - ptr` takes the left operand's type; `struct + int` is a struct while `int + struct` is an `int64` (Q2, Q3); struct values and pointers compare unsigned. | `ptr.*`, `struct.arith` |
| `cp.unary.types` | Unary `-` and `~` on `bool`/`uint8` give `int64`; on a literal they stay literals. `!` gives `bool`. | `nar.unary` |
| `cp.narrow.sites` | Narrowing happens exactly at: `$var` initialization, assignment to a local, parameter or field, `$ret` in a `uint8`/`bool` function, and the callee's spill of `uint8`/`bool` parameters; never at intermediate results, intrinsic arguments, `store_u8` or `$sys_*` arguments. `uint8` is `movzx eax, al`; `bool` is `test rax,rax; setne al; movzx eax,al`. | `nar.*` |
| `cp.void.values` | A void call yields 0 and is accepted as a value; `store_u8` and `store_i64` yield the pointer operand and have type void; nothing rejects arithmetic on a void value (Q5). | `decl.fn.void`, `eval.store` |
| `cp.struct.pointer` | Struct-typed variables hold pointers; there is no copying, no allocation, no size, no nested field access; fields are 8 bytes at offset 8k; field access is allowed only on a local variable or parameter. | `struct.*` |
| `cp.arith.nofold` | No constant folding, no immediate operand forms, no strength reduction: every binary operator is `push rax / mov rbx,rax / pop rax / op`; `-1` is `mov eax,1; neg rax`. | `lay.expr.binary`, `typ.lit.nofold` |
| `cp.arith.shifts` | Shift counts are not masked or checked by the compiler; the hardware masks them to 6 bits. | `typ.shift.left` |
| `cp.args.order` | Arguments are evaluated left to right and popped in reverse order into `rdi, rsi, rdx, rcx, r8, r9`. | `eval.args`, `lay.call.args` |
| `cp.align.pad` | The 16-byte alignment pad is emitted exactly when the number of pending temporaries is odd at the call; the temporaries counted are those of enclosing binary operators, enclosing call arguments already pushed, and `store_*` pointer operands; the call's own arguments are not counted. | `lay.call.depth` |
| `cp.frame` | One 8-byte slot per parameter and per `$var`, never reused, frame `round_up(8*slots,16)`, `sub rsp, imm32` always 7 bytes; slot access `disp8` below slot 16, `disp32` from slot 16; field access `disp8` below field 16. | `lay.frame.*` |
| `cp.jumps` | All jumps and calls are near rel32; `$ret` always emits `E9 rel32` to the single epilogue, even as the last statement; code after a `$ret` is still compiled; void functions end in `xor eax,eax; leave; ret`. | `lay.fn.*`, `lay.stmt.*` |
| `cp.logic` | `&&` and `\|\|` use the exact short-circuit sequences of `lay.expr.shortcircuit` (including `mov eax,1` for the `\|\|` true path and the 0/1 normalization of the right operand). | `lay.expr.shortcircuit` |
| `cp.trap` | A zero divisor, and `INT64_MIN` by `-1` (signed forms), jump to a stub that writes `vetra: runtime trap (arithmetic)` and LF to descriptor 2 and exits with status 1; the unsigned form checks only for zero. | `run.trap`, `lay.code.prelude` |

### 3.2 Names, declarations and pre-scan

| Id | Behaviour | Reference |
| :--- | :--- | :--- |
| `cp.prescan.order` | Declarations may appear in any order for functions, structs and buffers (token-only pre-scan); the pre-scan lexes the whole file, so a lexical error anywhere precedes an earlier grammar error. | `decl.prescan.lexfirst` |
| `cp.prescan.lenient` | A declaration the pre-scan cannot read is not registered; a call that precedes its definition then reports `ERR_BOOT_004 function <name> is not defined` at the call (Q8). | `decl.prescan.lenient` |
| `cp.scope.rules` | Block-scoped locals with no shadowing (a name visible in any enclosing scope of the function is a redefinition), sibling reuse allowed, initializer evaluated before the name is declared, locals may share names with globals and with type names, `name(` always means the global function. | `scope.*`, `name.*` |
| `cp.names.true` | A function may be named `true` or `false` and then cannot be called (Q4). | `name.fn.string` |
| `cp.return.rule` | A non-void function must end textually with a `$ret` statement (Q6). | `decl.fn.return` |
| `cp.main` | `main` is found by exact name at the end of its definition; no signature check (0 to 6 parameters, any return type); the entry stub passes `argc` and `argv` in `rdi`, `rsi`. | `name.main`, `run.entry` |
| `cp.buf.layout` | Buffers in declaration order, offset `round_up(previous end, 16)`, reserved in the pre-scan so use-before-declaration gives the same offsets; the segment is at least 4096 bytes. | `lay.bss.order`, `lay.elf.bss.memsz` |
| `cp.data.layout` | String data in main-pass lexing order, no merging, one NUL each, function-name literals excluded, the whole pool sized as in `lex.string.size` (the capacity is W2, the order is not). | `lay.data.strings` |

### 3.3 Lexical details

| Id | Behaviour | Reference |
| :--- | :--- | :--- |
| `cp.lex.tokens` | Lowercase-only `0x`, `0b`; underscores only between digits; literal followed by an identifier character is malformed; range 0..2^64-1; `$` lexemes up to 60 bytes after the `$`; dunder rule (length >= 5, `__` prefix and suffix, third byte not `_`); `true`/`false` keywords; `<&s`/`>&s` decided by three bytes (`a <&sb` is a shift); `<<`, `>>` are two comparison tokens; `a<-1` is an assignment. | section 2 of `primitive_language.md` |
| `cp.lex.comments` | `#` comments and non-nesting `/? ... ?/` comments (`/?/` is not closed); NUL anywhere is an error; bytes >= 0x80 only inside strings and comments; CR is whitespace, lines count LF only. | `lex.comment.*`, `lex.bytes.*` |
| `cp.lex.eol` | The `--eol-semicolons` mode with its exact continuation set `\|\| && + - * <- -> , .` and the exceptions for `;`, `{`, `}` and parenthesis/bracket depth (braces do not count). | `lex.eol` (section 2.9) |
| `cp.lex.names` | The two messages for names: `identifier longer than 60 bytes` for identifiers and `$` lexemes, and for a function name string `function name is not a valid identifier` (including dunder and over-length names written as strings). | `lex.ident.*`, `name.fn.string` |

### 3.4 Diagnostics

| Id | Behaviour | Reference |
| :--- | :--- | :--- |
| `cp.diag.lines` | The line conventions of `diag.line.*`, including the argument-count error at the token after the call's `)` (Q10) and the missing-return error at the closing brace. | `diag.line.*` |
| `cp.diag.first` | The compilers are single-error: the first error ends the run. | `prog.order.errors` |
| `cp.diag.expected` | `expected <spelling>` with the spelling table of `primitive_language.md` section 10.3 (`end of file`, `identifier`, `integer literal`, `string literal`, quoted keyword or operator). | section 10.3 |
| `cp.diag.messages` | Every fixed message exactly as in `primitive_messages.table`; no extra context, no multi-line output, no warnings. | `diag` goldens |

## 4. What the replacement may do differently

Internal organisation and anything not observable through the obligations of section 1:

* Architecture: syntax tree, several passes, different symbol tables, different memory management, a different order of internal work, a different way of computing the 16-byte alignment (as long as the bytes are identical).
* Speed and memory use, as long as the capacities of waiver W2 are respected.
* The binary's own layout, size, and the language it is written in.
* The set of debug options beyond `--dump-tokens`, `--dump-code` (their formats are fixed when offered); `--dump-symbols` format (W3); options that select a different language level or profile, provided that without them the default is exactly the language of `primitive_language.md` and every unknown option of the primitive compiler is still a usage error unless the option is documented as an extension.
* Extra diagnostics for constructs that `P` also rejects only if the tag, line and text are exactly those of `P`; the replacement may not add new rejections or acceptances at the default level.
* Reading the source in chunks or all at once; opening the output earlier is not allowed (`con.nofile`).
* The way a fix-up or patch is stored (the table of `P` is an implementation detail), provided the final bytes are identical.
* Performance-oriented changes of representation of values at run time of the *compiler* only.

## 5. Things that do not need to be reproduced

* The text of internal-error and defensive messages that no input reaches: `internal error: buffer differs from the declaration pre-scan`, `internal error: function signature differs from the declaration pre-scan`, `corrupt fix-up record`, `rel32 displacement out of range` (the latter only arises beyond the 8 MiB code capacity).
* The unreachable sections of `P`: the debug-only options `--dump-source-len` and `--write-source`, the selftest build.

## 6. How conformance is checked

The check is a differential run of `P` and `B` over a corpus, with exact comparison rules. It uses only POSIX `sh`, coreutils and `awk`.

1. **Corpus.** Every `*.vtra` file under `tests/platform/vdk/seed/{end_to_end,codegen,disasm,parse,diag,lex,selfhost}` and any program saved in `fuzz/crashers` (1,030 files at the time of writing: 156, 103, 50, 192, 226, 300 and 3), every program generated by `tests/platform/vdk/seed/arith/gen.sh` with its default seed and two others (30 categories, about 62,000 cases), the small programs of `tests/platform/vdk/seed/limits` (below 64 KiB), and the programs of the fuzz layer for a stated seed and iteration count (`FUZZ_ITER`, `FUZZ_SEED`). A flag file next to a source (`NAME.flags`) supplies extra options.
2. **Per file.** Run `P file -o a0 [flags]` and `B file -o a1 [flags]` with the working directory set to the file's directory (so the source name in diagnostics is the same bare name) and an empty environment (`env -i`).
3. **Compare.**
   * Exit statuses must be equal.
   * Status 0: `cmp a0 a1` must succeed (`con.bytes`); the file mode comparison is waived by W1.
   * Status 1: both standard-error outputs are parsed into `(tag, line, message)`; tag and line must be equal; the message must be equal unless the case is on the waiver list (W2 messages); neither compiler may have created the output file.
   * Status 2: standard-error text must be equal.
4. **Dump corpora.** `--dump-tokens` outputs are compared with `cmp` for the lexical layer; `--dump-code` outputs are compared with `cmp` for the `codegen` and `disasm` programs.
5. **Execution.** Every `end_to_end` binary produced by `B` is run and compared with the committed expected status and output, so a faulty `cmp` oracle cannot hide a defect.
6. **Fuzz differential.** The fuzz generators (`fuzz/*.awk`) feed both compilers for the same seeds; any divergence is saved with its input and replayed first on later runs.
7. **Exit rule.** Zero unexplained divergences. A divergence is explained only by a waiver of section 2 or by a recorded primitive-compiler bug fix (section 7).
8. **Self-checks of the harness.** The harness must pass when `B` is `P` itself (trivially green) and must fail when `B` is a program that changes one byte of the output or one character of one message.
9. **Reproducibility chain.** For the replacement, the output of `B` compiled by `P` and of `B` compiled by `B` must be byte-identical (the fixed point), checked with `sha256` and `cmp`, on top of the differential.

## 7. Change control

* A discrepancy found between `P` and `B` is first checked against the language and layout documents. If the document agrees with `P`, `B` is wrong.
* If a behaviour of `P` looks wrong (see `primitive_language.md` section 13), the fix order is: a failing test in `tests/platform/vdk/seed`; the fix in `P`; the update of this document set and the generated tables; the same change in `B`. Until the fix lands, `B` copies `P`.
* A new waiver needs a reason, an owner decision, and a row on the waiver list.
* A change to the replacement's capacities is not a waiver change as long as W2 is respected.

## 8. Open items for the owner

| Item | State |
| :--- | :--- |
| Candidate defects Q1 (shift of a literal stays literal), Q2 and Q3 (`int + struct`, `int - ptr` typing), Q5 (void values accepted), Q6 (return only as last statement) | copied as they are; the owner may decide to change `P` first (section 7). |
| The README of the primitive compiler (deviation 5, deviation 3) and the interface file (keyword count) are out of date in places listed under "Discrepancies" in `primitive_language.md`. | documentation only; no behaviour change. |
| `primitive_messages.table` lists a message of the unused output path instead of the two reachable output-writer messages (`cannot stat output file`, `cannot set output file mode`). | the table's generator should read `elf_writer.inc`; no behaviour change. |
| Whether `B` should keep `--dump-symbols` at all. | free choice (W3). |
