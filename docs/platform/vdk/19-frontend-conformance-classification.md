# 19. Front End Conformance Classification, Limits and Independent Checks

Scope: `vetra/platform/vdk/frontend/{lexer,parser}` (syntax-only front end), harness `vetra/tests/platform/vdk/frontend/{corpus.sh,run.sh,marks.table,mark_docs.sh,parse_file.vtra,parse_file_eol.vtra,tokens_file.vtra,token_roundtrip.sh,diff_tokens.sh,mutate.sh,mutate.awk,gen_negative.sh,negative/}`. Add-only: later runs append a new section instead of rewriting counts.

## 19.1 Classification rules (explicit markers only, never a name pattern)

| class | marker | meaning |
| :--- | :--- | :--- |
| accepted | none | the syntax-only run prints `ok` |
| marked intentional negative | sibling `.err`, `.rej`, `.exp`, `.rc` nonzero, `.expect` with an error line, a row of the directory table `diag.tbl`, a first line `# EXPECT-REJECT`, or a row `reject` of `marks.table` | the file is invalid on purpose; it must fail |
| marked fragment | sibling `.tok` (token level test input), a first line `# EXPECT-FRAGMENT`, or a row `fragment` of `marks.table` | not a complete unit in the default mode |
| residue | anything else that fails | a real gap or an unmarked file; fails `run.sh` |

Doc code blocks (column one fences `vetra` and `vtra`): plain = must be accepted; `vetra fragment` = statements, parsed inside a function body (the harness wraps the text in `$fn:"fragment_wrapper"() {` on the first line, so line numbers stay); `vetra eol` = parsed with the end-of-line statement terminator rule of `conventions/constants,notations-and-operators.md` section 9.3 (semicolons omitted at line ends); `vetra eol fragment` = both; `vetra invalid` = a deliberately invalid or inconsistent example, which must be rejected (a block marked invalid that parses is reported). The marks were applied by `mark_docs.sh` from the measured behaviour; only fence info strings changed in the docs.

## 19.2 Counts (corpus run of 2026-11-21, after the fixes of this round)

| item | before | after |
| :--- | :--- | :--- |
| tree files (without generated negative cases) | 14,827 files: accepted 14,111, expected reject or fragment 681 (by name patterns), residue 34 | accepted 14,229, marked fragment 293, marked negative 388, residue 0 |
| generated mutation negative cases (negative/mut_*) | 0 | 520, all rejected with a pinned message and line |
| doc blocks | 4,733: accepted 4,125, rejected 608 | accepted 4,571, marked fragment 116 (fragment, eol, eol fragment), marked invalid 35, rejected (residue) 59 |
| negative cases | 10/10 | 530/530 |

The 59 doc blocks that are still rejected are listed in 19.5 with the parser message; they are the work left open (constructs the parser does not yet accept, see 19.4).

## 19.3 Gaps fixed in this round (by construct)

- Lexer operators of `constants,notations-and-operators.md`: `===` `!==` `>>>` `<<<` `>==` `<==` `<=>` `<-=>` `<=->` `<==>` `<&->` `<-&>` `<--` `<---` `-->` `--->` `->>` `++` `--` `~>` `*@` `@*` `:=` `*/` `^^` `-:` `-?` `<&r` `>&r` `<<&s` `>>&s` `<<&r` `>>&r`.
- Expressions: `await`/`$await` prefix, `$obj`/`$ins` in both spellings (`$obj::"name"`, `$obj name`), `$lambda(params): expr`, `$lambda(params) -> T { }`, `($ref x) => { }`, named arguments `f(name: v)` and `f(name <- v)`, ternary `c ? a : b` (the try mark `?` only when no operand follows), turbofish `::<T>`, postfix `++`/`--`, `&mut`, brace literal groups `{ k: v }` / `{ k <- v }` / `{}` / `$dict { }`, `...` placeholder, `if(1)` (bare `if`, `match`, `fn` are keywords only when a block follows their group, so `if(1)` is a call), `*const`/`*mut` in types, new operators with their precedence.
- Statements: declarations without keyword (`Type name <- v;`, `Type name = v;`, `$own Buffer[uint8] x <- ...`), right assignment (`20 -> int32 b;`), group assignment operators, tuple declarations in a group (`(int32 x, int32 y) <-- ...`), `@name: "x".add{ }` annotation chains and `$@ Decorator(args)`, `at $env:... get "x" alias y` import lines (ended by `;` or by the line end), command statements (`$select {`, `$pl: (...) {`, `$unsafe {`, `$try {`, `} $catch (E e) {`, `$yld x;`, `$intr_cycle: name {`), `for (x in e)`, `$for (a, b) in e {`, `$elif $comptime (...)`, `$default` in `$switch`, `case P: stmt` arms in `$match`, `$var x = v` (header stops at `=`), `~>` routine spawn.
- End-of-line semicolon mode (`fl_opt[0]`, driver `parse_file_eol`): a zero width virtual `;` at a line end when `(` `[` are balanced and the last token does not continue the statement (rule of section 9.3, same decision as `lx_eol_decide` of the L1 compiler lexer).
- Packs (`$var *name`, `$callable *name`, `$var **name`, splat, lockstep `for`, `pop($idx:n)`, `$var x = v`): the sources parse (they did before through the skipped headers); the structured grammar productions and the move of `packs/expand` after parsing are NOT done in this round (see 19.7).

## 19.4 Limits (hostile input, `docs/engines/memory-safety.md` section 18.11)

| limit | value | diagnostic |
| :--- | :--- | :--- |
| source size | under 4,194,304 bytes in the drivers (lexer constant `FL_MAX_SOURCE` 16,777,216) | `source too large` (`ERR_FE_PERR_SOURCE_TOO_LARGE`) |
| identifier, number, dollar word, label length | 4,096 bytes | `token too long` (`ERR_FE_PERR_TOKEN_TOO_LONG`) |
| string or char literal length | 1,048,576 bytes | `token too long` |
| tokens per unit | 1,048,576 | `token table overflow` |
| trivia | 65,536 entries (extra entries are dropped silently: to be registered) | none yet |
| nesting depth (expressions, blocks, groups; one count per recursive production) | 16,384 | `nesting too deep` (`ERR_FE_PERR_NESTING_TOO_DEEP`); the cursor jumps to the end so no further descent happens |
| diagnostics stored | 64 | the count keeps counting |
| diagnostic message | 63 bytes | cut |

No trailing garbage is accepted: after an item the cursor must be at the end of the token stream, every byte of the source belongs to a token, trivia or a bad token (`invalid character or unterminated literal`).

## 19.5 Items that are not accepted

The full per item list is produced by `corpus.sh` into its CLASS_REPORT file (`class|path or doc:line|reason|message`); `run.sh` writes it to `$RUN/classes.tsv` and honours `CLASS_REPORT`. Below the residue (doc blocks still rejected) and the families of marked items.

Marked tree items by directory: token level inputs (`.tok`): `tests/platform/vdk/seed/lex` (block, string and operator cases), `tests/platform/vdk/compiler/ladder_levels/cases/*` (`.tok` files); intentional negatives: `tests/platform/vdk/seed/diag` (rows of `diag.tbl`), `tests/platform/vdk/compiler/frontend/cases`, `.../ladder_levels/cases` (`.rej`), `tests/platform/vdk/compiler/core/cases/diag` and the 8 rows of `marks.table`, `tests/platform/vdk/frontend/negative` (hand written 10 and generated 520).

Doc blocks still rejected (residue, 59): document:line of the first body line, parser message.

- adv-math-calc/calculus/integral/integral-tree-container.md:407: err 2 4 expected ;
- conventions/conditional,control-and-loops.md:984: err 4 3 expected an expression
- conventions/conditional,control-and-loops.md:1109: err 1 27 expected {
- conventions/conditional,control-and-loops.md:1218: err 1 7 expected {
- conventions/conditional,control-and-loops.md:1317: err 1 4 expected ;
- conventions/constants,notations-and-operators.md:486: err 2 10 expected an expression
- conventions/constants,notations-and-operators.md:711: err 2 2 expected a declaration
- conventions/constants,notations-and-operators.md:1194: err 2 18 expected an expression
- conventions/containers-and-constants.md:778: err 2 10 expected a declaration
- conventions/containers-and-constants.md:1107: err 1 11 expected ;
- conventions/containers-vector,matrix,tensor-and-polynomials.md:1082: err 2 18 expected an expression
- conventions/datatypes,buffers,registers-and-containers.md:1384: err 1 45 expected ;
- conventions/language-keywords-and-state-machines-reference.md:286: err 2 17 expected ;
- conventions/language-keywords-and-state-machines-reference.md:934: err 1 25 expected ;
- conventions/oop-and-meta-programming.md:357: err 1 3 expected ;
- conventions/oop-and-meta-programming.md:691: err 1 31 expected ;
- conventions/struct,classes-and-functions.md:236: err 7 13 expected a declaration
- conventions/struct,classes-and-functions.md:338: err 1 5 expected ;
- conventions/struct,classes-and-functions.md:695: err 3 4 expected a declaration
- conventions/struct,classes-and-functions.md:1077: err 14 13 expected a declaration
- conventions/struct,classes-and-functions.md:1098: err 2 3 expected a declaration
- conventions/struct,classes-and-functions.md:2130: err 2 1 expected a declaration
- conventions/struct,classes-and-functions.md:2348: err 1 33 expected ;
- engines/execution-engine.md:1528: err 1 19 expected ;
- engines/execution-engine.md:1574: err 4 8 expected ;
- engines/memory-safety.md:1149: err 1 2 expected ;
- engines/process-and-hardware-control.md:145: err 2 11 expected ;
- engines/process-and-hardware-control.md:392: err 1 2 expected ;
- engines/process-and-hardware-control.md:715: err 1 5 expected ;
- engines/translational-engine.md:896: err 1 19 missing ;
- non-std/virt/lib-virt-virtio-library.md:712: err 3 13 expected ;
- std/backend/std-backend-api-library.md:676: err 1 7 expected )
- std/backend/std-backend-api-library.md:736: err 1 2 expected an expression
- std/backend/std-backend-desktop-library.md:562: err 7 18 expected an expression
- std/backend/std-backend-library.md:442: err 7 23 expected an expression
- std/core/std-errors-library.md:1058: err 1 4 expected ;
- std/core/std-errors-library.md:1813: err 1 17 expected ;
- std/core/std-errors-library.md:1882: err 1 2 expected ;
- std/core/std-errors-library.md:2595: err 4 3 expected }
- std/core/std-flowchart-library.md:330: err 10 10 expected a declaration
- std/core/std-flowchart-library.md:355: err 2 2 expected a declaration
- std/core/std-mail-protocols-library.md:288: err 18 22 expected a declaration
- std/core/std-native-ffi-library.md:88: err 3 7 expected a declaration
- std/core/std-routines-library.md:1096: err 1 5 expected ;
- std/db/std-dataframe-library.md:1611: err 1 16 expected an expression
- std/devtools/std-devtools-tui-library.md:906: err 1 40 expected an expression
- std/file/std-file-external-store-formats-library.md:443: err 2 4 expected ;
- std/file/std-file-external-store-formats-library.md:539: err 1 5 expected ;
- std/graphics-flow/std-disp-library.md:1009: err 6 3 expected an expression
- std/ml-dl/std-deep-learning-library.md:2509: err 2 7 expected an expression
- std/ml-dl/std-deep-learning-library.md:8755: err 8 72 expected }
- std/ml-dl/std-deep-learning-library.md:28762: err 2 1 expected a declaration
- std/ml-dl/std-deep-learning-library.md:42148: err 4 54 expected }
- std/ml-dl/std-deep-learning-library.md:44784: err 6 15 expected )
- std/ml-dl/std-machine-learning-library.md:3737: err 2 11 expected an expression
- std/systems/std-daemon-library.md:475: err 1 8 expected )
- std/systems/std-driver-library.md:802: err 1 18 expected )
- std/systems/std-interrupts-library.md:670: err 1 27 expected )
- std/systems/std-interrupts-library.md:712: err 3 6 expected }

Doc blocks marked `vetra invalid` (35): prose or non-Vetra comments inside the fence (`//` comments, markdown quotes), C style casts `(float32)x`, `/* ... */` placeholders, a Python `from x import y` line, and 19 blocks whose `$match` arms use `->` where `conditional,control-and-loops.md` spells `=>`.

## 19.6 Independent checks

- Token round trip (`token_roundtrip.sh`): 14,910 files, 14,861 equal, 49 skipped (a file with a bad token has no canonical text), 0 different.
- Differential token test (`diff_tokens.sh`, against `--dump-tokens` of the L1 compiler, 400 files of `seed` and `core`): 327 equal, 66 skipped (the compiler rejects them), 7 different and 2 inconsistent mappings. Differences found: the front end reads `**`, `<<`, `^^`, `++` as one token where the level-0 compiler lexer reads single character tokens (the spelled language has them as operators, front end is right for the conventions; compiler-side report); float literals and `true`/`false` (front end `IDENT`, compiler `KW_TRUE`/`KW_FALSE`) are level dependent and not front end defects.
- Mutation testing (`mutate.sh`, kinds in `mutate.awk`): 19 kinds (delete, duplicate or swap a character, stray bytes, NUL, invalid UTF-8, delimiter deletion or insertion, truncation, unterminated string and comment, bad literals, huge numbers, long identifiers and lines, 40,000 deep nesting, line deletion, duplication and swapping). Every mutant must be accepted or rejected with a message and a line inside the file; no crash, no hang (10 s limit). `run.sh` runs 600; `MUTANTS=5000 sh mutate.sh PARSER SEEDS OUT 5000 SEED` is the on demand batch.
- Parse tree round trip through a printer: not available in this round (see 19.7).

## 19.7 Open work

1. The 59 residue doc blocks above (families: `if let`, `$select`, struct update `..expr`, `-:`/`-?` state machine edges, `*kvs` unpack targets, `{ ... }` bodies in class bodies, `@@` operator, `<&>`, `$method:` lists, `$use:`, `$class:` bodies, `intr` command words `dis-en`).
2. Structured grammar productions for packs and the move of `packs/expand` after parsing.
3. Parse tree printer and tree round trip.
4. `grammar.table` rows for the productions added in 19.3 (the generator `gen_grammar.sh` keeps the previous production list).

## 19.8 Second round (2026-11-21): residue closed

Counts after this round (`run.sh`, residue 0, doc rejected 0): tree files 15,453 (generated negatives included): accepted 14,251, marked fragment 293, marked intentional negative 909, residue 0. Doc blocks 4,781: accepted 4,643, marked fragment 124 (`fragment`, `eol`, `eol fragment`), marked invalid 14, rejected 0. Negative cases 530/530. Token round trip and parse tree round trip equal on every file that parses.

Constructs the conventions define and the parser now accepts (structured productions listed in `grammar.table`, rows `stmt_while_do`, `stmt_if_let`, `stmt_case_arm`, `stmt_edge`, `stmt_hw`, `pack_param`, `stmt_for_lockstep_parse`, `expr_group_update`): `if let` and `while let ... [do { }]` (`conditional,control-and-loops.md` 14.3), `case P:` arms in `$match` and `$select` (statements until the next arm), state machine edge chains `-:`, `-?`, `-!>`, `->>`, struct update `..expr` inside a literal group, `*kvs` unpack targets, `@@`, `<&>`, `%*`, `||>`, `<<&s=` family, `$break 'label value`, labeled loop expressions, hardware and process words (`start`, `pause`, `restart`, `trigger`, `hlt`, `cmp`, `ack`, `count`, `en`, `dis-en`), `$set x <- v`, `$unsafe { }` and `$async { }` as expressions, foreign bodies (`$lang_block`, `$asm`, `$ptx`: skipped balanced), `$std:$file:name::fn(...)` paths, `$if: cond { }`, `...` as an elision placeholder, `$ret`/`$break`/`$continue` as match arm bodies, `$method:`/`$fn:` items several per line.

Packs: pack parameters are checked in the grammar (`fixed parameter after a pack parameter`, `$callable **` refused), the lockstep `for` over packs is a production (`malformed lockstep for over packs`), brace group arguments, splats, indexing and `pop($idx:n)` were already expressions. The instantiation step (`packs/expand`) now runs after parsing: `cv_convert` of a unit with packs first parses the unit as written (`cv_syntax_gate`) and reports a syntax error with the real line from the parse; the expansion text is only produced for a unit that parses.

Docs corrected: 19 `$match` blocks (the conventions spell the arm arrow `=>`; no text defines `->` as an alternative) were edited to `=>` and are plain `vetra` blocks again; `/* ... */` placeholders became `...` (the placeholder the parser accepts) or a `#` comment; `{ # comment }` stage lines of `std-deep-learning-library.md` put the closing brace before the comment; the two older `$ins` statements (`oop-and-meta-programming.md` receiver rule, `struct,classes-and-functions.md` 4.5) carry an add-only note that Section 30.4 supersedes the removed keyword statement and that `E0815` keeps its meaning for the old receiver use only.

Fragment explanations (`fragment` marks): statements that are not a complete unit are shown in the docs as examples of one construct (assignment forms `10 -> a;`, `(*values) = out;`, `&x;`, state machine edge lines, `~>` spawns, `a <&> b;`); the harness parses them as the body of a function. `eol` marks: blocks written with the optional end-of-line terminator rule of `constants,notations-and-operators.md` section 9.3. `invalid` marks (14): prose or `//` comments inside the fence, C style casts, a Python import line, undefined region markers (`$_ ... _$`), a placeholder template (`$cls:{Class_Name}`), a line ended by the prose word `or`.

Hashing and limits: token identity is exact. `fp_isp`, `fp_isi`, `fp_isd` compare the token text after a hash hit (`fp_text_eq`, the parser keeps a copy of the source for it), so a hash collision with a keyword cannot change a parse. The construct code lookup by hash only labels nodes. Trivia beyond 65,536 entries is the registered error `trivia table overflow` (`ERR_FE_PERR_TRIVIA_OVERFLOW`). New registered parser codes: `ERR_FE_PERR_NESTING_TOO_DEEP` (13), `TOKEN_TOO_LONG` (14), `SOURCE_TOO_LARGE` (15), `EXPECTED_COLON` (16), `EXPECTED_CLOSE_ANGLE` (17), `TRIVIA_OVERFLOW` (18), `MALFORMED_LOCKSTEP` (19), `FIXED_PARAM_AFTER_PACK` (20).

Parse tree round trip: `tree_roundtrip.sh` with `tree_file.vtra` (preorder node dump, kind, first token, end): the canonical text (token texts joined by one space) parses to the identical tree.

## 19.9 Third round (2026-11-21): structured productions, independent oracle, census

Counts (`corpus.sh`): tree files 15,920 (accepted 14,512, marked fragment 295, marked intentional negative 1,113, residue 0); doc blocks 4,809 (accepted 4,671, marked fragment 124, marked invalid 14, rejected 0); hand written negative cases 10 and generated mutants 520 (pinned, regenerated by `gen_negative.sh` because the messages and positions became more precise); 177 rule negative cases (below).

Structured productions now in the parser and in `grammar.table` (rows `type`, `type_arg`, `generic_params`, `bound`, `where_clause`, `param`, `signature`, `pattern`, `pattern_alt`, `operator_decl`, `trait_impl_header`, `lambda_capture`, `keyword_literal`, `number_literal`): types (array, slice, pointer, tuple, function, never, lifetime, generic arguments with bounds and const arguments, associated paths, `Fn(A) -> B` sugar, `$obj::"name"`), generic parameter lists, `where` clauses, parameter lists (value, `name: type`, defaults, packs, variadic dots, untyped `$var`), return types, patterns (identifier, literal, range, tuple, struct, slice, or, guard, binding `x @ P`, wildcard, variant, generic path) in `$match`, `case` arms, `if let` and `while let`, `$operator:` declarations, `$trait` and `$impl` headers, closure capture lists, `$else` without `$if`. Messages added (registered as `ERR_FE_PERR_*`): `$else without a matching $if`, `expected <- after the pattern`, `expected a name after the object reference word`, `expected a captured name`, `expected } after the capture list`, `a keyword is not a name`, `expected : before the function name`, `expected an operator name string`, `expected { or ; after the header`, `expected : in a where clause`, `expected a pattern`.

Position rule: a missing `;` and any fault found at the end of the file are reported at the line of the last token before it (the place where the text stops), an unterminated block comment at the line where it starts.

Still lenient (parsed as balanced skips or loose directives; each is an owner decision because the conventions give no closed grammar, or the construct is not yet needed): `$stmac` definitions and invocations (the conventions show examples, `state-machines.md`, without a grammar rule); the headers of `$class`, `$extern`, `$struct`, `$enum` and the field lists of aggregates (tokens up to `,` or `;`); the name part of a `$fn` that is not a plain string or name (`$fn: $micro_routine:$name <- "x"(...)`); index and slice groups after an expression (`a[...]` is skipped balanced); the header of `$var`, `$let`, `$const` declarations; the headers of command statements (`$select`, `$pl`, `$ppl`, `$intr_cycle`, `$par_for`); foreign bodies (`$lang_block`, `$asm`); a top level line that starts with a plain name is read as a directive (`a + b;` is accepted at top level); the set of numeric suffixes (`ms`, `us`, `j`, `m`, `KB`, `u8`, ... are accepted, no closed list); the `true` and `false` keywords are marked in the lexer but a declaration named by a keyword is only refused where it is used as a call, index or assignment target.

Independent oracle: (a) `diff_accept.sh` compares accept and reject with the L1 compiler (see 20): 1,200 files, no case where the compiler accepts and the front end rejects after the fix of `$obj::"Name"` types; the compiler syntax rejects that the front end accepts are the level gated and semantic families of 20.2. (b) `rules_negative.table`, `gen_rules_negative.sh`, `rules_negative.sh`: 177 cases whose expectation (rule with doc section, message, line) was written from the conventions before the parser was consulted; the first run disagreed on 39 cases, which gave the fixes `$else` without `$if`, a missing body after a signature swallowed by trailing clauses, `if let` without the arrow, `$obj` without a name, lockstep `for` detection, the error line rules above, the `fn_missing_body` case, and corrections of 6 table rows that were wrong. (c) `mutate.sh` with `BOOT_COMPILER`: an accepted mutant is compiled by the L1 compiler; the findings (accepted by the front end, rejected by the compiler with a syntax message) of a 600 mutant run were 19: postfix `?` before `<-` (level gated), a misplaced quote in `$fn":name"` (now rejected: colon required), `0x` without digits (now rejected), and level dependent literals.

Doc census: `tests/tools/doc_examples.sh` and `doc_examples_check.sh` understand the fence marks (`vetra`, `vtra`, `fragment`, `eol`, `eol fragment`, `invalid`); marked blocks are counted (class `invalid` for invalid blocks, the mark in the reason column) and `doc_examples_check.sh` parses every block with `PARSER` and `PARSER_EOL` when given (plain must parse, fragment inside a function body, eol in the end-of-line mode, invalid must be rejected). The manifest `tests/stdlib/doc_examples.manifest` was regenerated: 3,530 old rows, 4,108 new rows (the five document families); 3,484 rows kept (same block sha256 and class), 599 rows added (blocks that had no row, among them the marked blocks that the old extraction skipped and the `vtra` blocks), 19 rows changed because the block text changed (fixed examples), 6 rows changed class, 21 stale rows removed (blocks that no longer exist).

Manifest regeneration, second pass at the end of the round: 4,138 rows; against the first regenerated manifest 3,977 rows kept, 131 rows changed (the `//` comments of 16 documents became `#` comments and other fixed examples, so the block sha256 changed), 27 rows added (blocks added to the documents meanwhile). `doc_examples_check.sh` with the front end drivers: 4,135 blocks, 0 violations.

## 19.10 Fourth round (2026-11-21): closed grammar of owner item 11

Rules of `docs/conventions/constants,notations-and-operators.md` section 15 are enforced by the lexer and the parser; the lenient items of 19.9 that became closed: numeric suffixes (closed table of 585 spellings, `lexer/suffix_spec.table`), `true` and `false` as declared names, the 20 compound assignment operators and the statement forms `x++;` `x--;`, field and variant separators, the `$stmac` / `$pl` / `$ppl` / `$par_for` / `$tc` header lists, the opaque `$lang_block` and `$asm` bodies (one RAW token; brace form and `$fence "TAG"` form), empty index groups, a top level plain name followed by an operator. Still lenient: see `docs/.vetra/platform/vdk/frontend/GAPS.md` (owner questions OQ-F1..F5 and the not-done list).

Corpus after the round (`corpus.sh`): tree files 16,088 (accepted 14,623, marked fragment 296, marked intentional negative 1,169, residue 0); doc blocks 4,810 (accepted 4,664, marked fragment 135, marked invalid 11, rejected 0); 530 pinned negative cases (the 520 generated mutants regenerated by `gen_negative.sh` because the diagnostics changed, 10 hand written); rule negative cases 222 (177 before, 45 new rows of `rules_negative.table`: reserved words, every suffix rule, increment and compound forms, separators, closed forms); `compound_equal.sh`: 18 pairs (every compound operator the converter lowers, the three bool operators, `++`, `--`, precedence of the right side) give the same listing as the written out `x <- x OP e;`.

Documents changed by the round (only fenced examples and fence marks): the signed suffix spelling `i8 i16 i32 i64 i128 isize` became `I8 ... Isize` in the fenced examples of the documents and in the test and tool sources (also after `0x`/`0b` bodies and `..`); `//` trailing comments in the examples (130 loom blocks failed on it) became `#` (the `//` token is floor division); five `$stmac` model names were quoted; `30min` is `30Min`; `2.0_f64`, `1_u64`, `42_I64` lost the underscore before the suffix; a space separated enum member list got commas; prefix `++counter;` and `--counter;` of `operations.md` became `counter += 1;` and `counter -= 1;`; `$field: [uint8; 32] name` is `Arr[uint8:32]`; three blocks marked `invalid` now parse and lost the mark. Manifest `tests/stdlib/doc_examples.manifest` regenerated: 4,136 rows, `doc_examples_check.sh` with the front end drivers: 4,136 blocks, 0 violations.
