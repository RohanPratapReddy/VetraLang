# The language ladder: levels above the primitive level

The bootstrap compiler starts as an exact replacement of the primitive compiler (`bootstrap_compiler_contract.md`) and then grows the language in **levels**. A level is selected per compilation; level 0 is the primitive language and is never changed. This document holds the principles, the level table, the level selection rules, the conventions shared by all levels and the table of pinned spellings. The features of language level 1a are specified in `level_one_a_grammar.md` (syntax), `level_one_a_semantics.md` (typing, evaluation, lowering) and `level_one_a_diagnostics.md` (messages); those of language level 1b (typed memory) in `level_one_b_grammar.md`, `level_one_b_semantics.md` and `level_one_b_diagnostics.md`. Open questions for the owner are in `ladder_owner_decisions.md` (1a) and `ladder_owner_decisions_b.md` (1b); the implementation contracts between the compiler parts are `../src/compiler/LADDER_INTERFACES.md` and `../src/compiler/LADDER_INTERFACES_B.md`; the byte sequences are the tables `ladder_templates.table` and `ladder_templates_b.table`; the conformance corpus is `../../tests/bootstrap_compiler/ladder_levels/`.

Status: language level 5 (directory packages: the `pk.vtra` facade, `$module` children, the export surface of a facade; a feature rung of the import system, not the full compiler rungs) is implemented on top of level 4: its contract is `../src/compiler/LADDER_INTERFACES_G.md`, its specification `level_five_packages.md`, its decisions `ladder_owner_decisions_g.md`, its table `ladder_messages_g.table`, its tests the layer `../../tests/bootstrap_compiler/ladder_packages/`. Language level 4 (constant time and secrets, rung A1b of the compiler ladder) is implemented on top of level 3: its contract is `../src/compiler/LADDER_INTERFACES_F.md`, its specification `level_four_grammar.md`, `level_four_semantics.md` and `level_four_diagnostics.md`, its decisions `ladder_owner_decisions_f.md`, its tables `ladder_messages_f.table` and `ladder_templates_f.table`, its tests the layer `../../tests/bootstrap_compiler/ladder_secrets/`. Language level 3 (the intrinsics, rung A1 of the compiler ladder) is implemented on top of levels 1c and 2: its contract is `../src/compiler/LADDER_INTERFACES_E.md`, its specification `level_three_grammar.md`, `level_three_semantics.md` and `level_three_diagnostics.md`, its decisions `ladder_owner_decisions_e.md`, its tables `ladder_messages_e.table` and `ladder_templates_e.table`, its corpus the categories with `lang=3` of `../../tests/bootstrap_compiler/ladder_levels/` and the layer `../../tests/bootstrap_compiler/ladder_intrinsics/`. The rest of this paragraph was written for levels 1a and 1b: levels 1a and 1b are **implemented** in the bootstrap compiler (`../src/compiler/README.md` lists the parts), covered by the conformance corpus and the layers `ladder_levels`, `ladder_options`, `ladder_types` and `ladder_memory_front` of `../../tests/bootstrap_compiler/`, and part of the reproducibility chain (`../build_chain.sh`: the first, second and third generation are byte-identical). The next rung (aggregates) is not started. Everything marked `PENDING` is a spelling or rule the conventions (`docs/conventions`) do not define or define in conflict; the default taken is listed in `ladder_owner_decisions.md` (identifier `OD-nn`) and `ladder_owner_decisions_b.md` (identifier `OB-nn`).

## 1. Principles

| Id | Principle | Consequence |
| :--- | :--- | :--- |
| `lad.superset` | A level is a syntactic superset of the level below. Semantics change only where section 5 lists a deliberate change. | A program of level k compiles unchanged at every level >= k except the listed changes. |
| `lad.level0` | At level 0 (no pragma, no `--lang`, or `--lang 0`) the compiler behaves **byte for byte** as at present: accepted language, output bytes, exit status, diagnostic tag, line and text, dumps. | Every hook added for a higher level is a no-op at level 0; the differential layer runs unchanged. |
| `lad.rung` | A level is delivered in rungs (1a, 1b, 1c, 2, 3). A rung adds new part files and one-line hooks; it never changes the behaviour of an earlier rung's constructs. | Language level 1a is the first rung; `--lang 1` selects all rungs of level 1 that exist. |
| `lad.quadruple` | A feature ships with: a specification paragraph, a lowering to the back end hooks (templates), conformance cases, and an oracle that is independent of the compiler under test. | See the corpus rules in `../../tests/bootstrap_compiler/ladder_levels/FORMAT.md`. |
| `lad.flags` | Levels are selected by `--lang N` or by the pragma `$lang: N;`. During development a finer list `--feat NAME,NAME,...` enables single features of the selected level. | Section 3. |
| `lad.nofold` | Ordinary expressions are never folded at any level (the primitive rule `typ.lit.nofold`). Only the initializer of a `$const`, a `$case` label and a `$buf` size are evaluated by the compiler. | Back end byte identity with hand-written level-0 twins. |
| `lad.single` | The compiler is single-error at every level: the first error ends the run, tag and line as in the contract. | One diagnostic line `[ERR_BOOT_0nn] <message> (<source>:<line>)`. |

## 2. Levels

| Level | `$lang` | Name | Adds (summary) | State |
| :--- | :-: | :--- | :--- | :--- |
| 0 | 0 | primitive level | `primitive_language.md` exactly | built, frozen |
| 1a | 1 | structure and sized scalars | level pragma, `$import`/`$export`, `$const`, `int8 int16 int32 uint16 uint32 usize isize`, `as`, character/byte/c-string literals and integer suffixes, compound assignment, `$var: x <- e;`, `$loop`, `$for`, `$switch`, more than 6 parameters, `$panic`/`$assert`/`$unreachable` | implemented, features `F1.01` .. `F1.12` |
| 1b | 1 | typed memory | typed pointers `&T`, `$buf[T:N]` with any element type, arrays `Arr[T:N]`, slices `&[T]` with checked indexing and slicing, `str` with equality, `$slice`, `$sizeof`/`$alignof`, `$for` over collections, the run-time trap `vetra: runtime trap (bounds)` | implemented, features `F1.20` .. `F1.26` (`pointers buffers arrays slices strings sizeof foreach`) |
| 1c | 1 | aggregates | by-value structs, `$static`, function pointers, fieldless enums | later |
| 2 | 2 | sum types | payload enums, `$match`, UFCS | contract and corpus skeleton in place; `--lang 2`, `$lang: 2;` and the features `F2.01` .. `F2.07` (`payloadenums constructors matches exhaustiveness preludes methods overloads`) are selectable, none is implemented yet |
| 3 | 3 | intrinsics | the raw system call form `$sys_call`, atomic operations and fences, `cpu_pause`, `cpu_rdtsc`, narrow loads and stores, the address of narrow locals, the import root `$std::`, array literals as slice arguments (`level_three_grammar.md`, `level_three_semantics.md`, `level_three_diagnostics.md`) | implemented, features `F3.01` .. `F3.07` (`syscallform atomics cpuops narrowmemory narrowaddress stdroot arrayarguments`) |
| 4 | 4 | constant time and secrets | the qualifier `$secret`, the attribute `$const_time`, `$declassify(x)`, compile time checks (no secret dependent branch, loop bound, index, address, division, variable shift, call of an unchecked function), the branch free intrinsics `ct_select ct_mask_eq ct_mask_lt ct_mask_nonzero`, `secure_zero`, `compiler_barrier` (`level_four_grammar.md`, `level_four_semantics.md`, `level_four_diagnostics.md`) | implemented, features `F4.01` .. `F4.03` (`secrets ctintrinsics securezero`) |
| 5 | 5 | directory packages | the import system of `docs/conventions/modules-and-package-manager.md` section 10: `$import: dir` and the path form resolve `dir.vtra` or `dir/pk.vtra` (the forms `.` and `..` name a facade), `mod.vtra` and `index.vtra` as legacy facades with a warning, the reserved name `pk`, brace symbol tails, `$module` and `$pub $module` children, `$pkg`, `$reexport`, the facade rule and the export surface check, the initialisation order (`level_five_packages.md`) | implemented, features `F5.01` .. `F5.02` (`dirpackages modulesurface`) |
| 6 and above | 6 | the later rungs of the compiler ladder | floats, generics with `Option`/`Result`, traits and closures, async and pipelines (gates A2 to A5 of the build queue) | later, each by its own contract; the level numbers move up by one because level 5 is taken by the packages rung |

Level numbers above 5 belong to the full compiler written later in the language itself and are outside this document.

## 3. Level selection

| Rule | Statement |
| :--- | :--- |
| `lev.option` | `--lang N` is an option of the bootstrap compiler. `N` is a decimal integer from 0 to `LV_MAX` (the highest level implemented; 3 at this rung). Any other value, a missing value or a repeated option with an invalid value is a usage error (exit 2, the usage text of the primitive compiler, unchanged). The last `--lang` wins. The usage text is not extended: `--lang`, `--feat` and `--root` are not advertised. |
| `lev.pragma` | The pragma `$lang: N;` is the first statement of the root unit: before it only white space and comments may appear. `N` is a decimal integer literal without underscores, prefix or suffix. It is recognised by a prefix probe of the source bytes before the lexer runs (so the lexer knows the level); the probe consumes the four tokens (they do not appear in the token stream) and the lexer starts at the byte after the `;` on the correct line. |
| `lev.effective` | The effective level is the pragma value when a pragma is present, else the `--lang` value, else 0. A pragma greater than `--lang` (when both are given) is `ERR_BOOT_001` (message `lang.exceeds`). A pragma greater than `LV_MAX` is `ERR_BOOT_001` (`lang.unavailable`). A pragma `$lang: 0;` is accepted and selects level 0 (decision `OD-01`). |
| `lev.later` | `$lang` anywhere else at a level >= 1 is `ERR_BOOT_001` (`lang.misplaced`) at the keyword; at level 0 it is the unknown-keyword error of the primitive compiler, unchanged. A malformed pragma that starts the file (`$lang` followed by anything but `: INT ;`) is `lang.malformed`. |
| `lev.units` | One level per compilation. Every imported unit is compiled at the root's level; an imported unit may carry a pragma only when its value is at least 1 and at most the effective level (`unit.level`, `chg.unitlevel` of `level_two_semantics.md`), else it carries none. |
| `lev.feat` | `--feat F1.04,F1.05,...` (development only, never in the usage text) restricts the features of the selected level to the listed ids; without it every feature of the level is on. A feature that is off behaves exactly as at level 0 for the constructs it governs (the level-0 diagnostic). An unknown id is a usage error. Features are identified by the ids of section 4 of `level_one_a_grammar.md` (`F1.01` .. `F1.12`) and of section 1 of `level_one_b_grammar.md` (`F1.20` .. `F1.26`), or by their names (`level imports constants sized casts literals assignops inference loops switch manyparams traps`, `pointers buffers arrays slices strings sizeof foreach`); the features of level 2 (`F2.01` .. `F2.07`: `payloadenums constructors matches exhaustiveness preludes methods overloads`) are on only at level 2 and above, those of level 3 (`F3.01` .. `F3.07`: `syscallform atomics cpuops narrowmemory narrowaddress stdroot arrayarguments`, feature bits 32 to 38 of a 64 bit mask) only at level 3, those of level 4 (`F4.01` .. `F4.03`: `secrets ctintrinsics securezero`, bits 39 to 41) only at level 4, those of level 5 (`F5.01` .. `F5.02`: `dirpackages modulesurface`, bits 42 and 43) only at level 5; `F1.13` .. `F1.19` are not assigned. A list that names a feature without a feature it depends on is accepted and the construct then fails with the level-0 message; `--lang 1` without `--feat` turns on every feature of every rung. |
| `lev.dump` | `--dump-tokens` dumps the token stream of the **root unit only**, scanned at the effective level; `$import` statements appear as tokens and no imported file is opened. |

## 4. Conventions shared by all levels

| Topic | Rule |
| :--- | :--- |
| Value model | Every value is a 64-bit register value. A slot of a local, parameter or struct field is 8 bytes (the primitive level and level 1a; level 1b adds natural widths only for memory reached through a typed pointer, array, slice or buffer view, and a slice or string held in two slots). A value of a sized integer type is held **canonical**: zero-extended for unsigned types, sign-extended for signed types. |
| Types of levels 1a and 1b | `int8 int16 int32 int64 uint8 uint16 uint32 uint64 bool ptr void`, struct names; `usize` is an alias of `uint64` and `isize` of `int64` (the same type, not a distinct one); level 1b adds `&T`, `&[T]`, `Arr[T:N]` and `str` (the slice `&[uint8]`) (`level_one_b_semantics.md` section 2) |
| Arithmetic | `+ - *` wrap modulo 2^64; intermediate results are never narrowed; a value is narrowed at the narrowing sites of the primitive language (`$var` initializer, assignment, parameter prologue, `$ret`) generalized to every sized type, and by `as`. `//` and `%` floor and trap exactly as at level 0 (only a zero divisor, and `INT64_MIN` by -1 for signed forms; no trap on overflow of a narrow type). Shift counts are masked to 6 bits by the hardware. |
| Signedness | Comparisons, `//`, `%` are signed iff the effective type is a signed integer kind (`int8 int16 int32 int64`, a literal-literal operation counts as `int64`); `>&s` is arithmetic iff the left operand's own type is a signed integer kind or a literal. The effective type is the left operand's type unless it is a literal (`typ.lit.adopt`). |
| Names | One global name space for structs, buffers, functions and constants. A local or parameter may be named like a global (the level-0 rule `name.local.space`; decision `OD-22`: the earlier design note that forbids it is wrong for the real compiler). No shadowing between nested scopes of one function. |
| Return rule | A non-void function must end textually with a `$ret` statement (`cp.return.rule`); no flow analysis exists, so a function ending in `$loop` or `$switch` still needs a final `$ret`. |
| Limits | Identifier length 60, loop nesting 64 (`$loop`, `$for` and `$while` share the counter), the nesting counter of 2000 units, import nesting 64, 4096 units, 16 roots, 255 parameters, 255 call arguments (a slice or string counts one parameter and two argument slots), 65536 bytes for an array in a frame, 65536 pointer, slice and array types per compilation. |
| Diagnostics | Tags are only `ERR_BOOT_001`, `002`, `004`, `006`. A message of level 1a that carries a registry code of the conventions starts with it (only `E1042`). |
| Determinism | Output bytes and diagnostics are a pure function of the source bytes of all units, the options and the `--root` map; never of paths other than as spelled, directory listing order, time or environment. |

## 5. Deliberate differences from level 0 (the only ones)

A program that is valid at level 0 changes meaning or is rejected at level >= 1 only in these cases:

| Id | Case | Reason |
| :--- | :--- | :--- |
| `chg.typenames` | a struct, buffer, function or constant named `int8 int16 int32 uint16 uint32 usize isize` is rejected (`name is a reserved type name`); at level 0 such a struct is legal | the names become types |
| `chg.keywords` | the bare words `as` and `in` become keywords; a local, parameter or field named `as` or `in` is rejected (`expected identifier`) | cast and `$for` |
| `chg.dollar` | the `$`-lexemes `$lang $import $export $all $const $loop $for $switch $case $panic $assert $unreachable` are keywords instead of unknown keywords | level-0 programs never contain them (they are errors) |
| `chg.lexemes` | `'`, `+=`, `..` and friends are tokens instead of invalid-character or `=`-errors; integer literals accept suffixes | level-0 programs cannot contain them |

Nothing else changes: in particular the typing of literals, the narrowing sites of `uint8`/`bool`, the code bytes of every level-0 construct and every level-0 diagnostic are identical.

## 6. Pinned spellings (one table; a change is a one-line edit here and in the grammar)

| Construct | Pinned spelling | Convention status |
| :--- | :--- | :--- |
| level pragma | `$lang: 1;` | the conventions use `$lang:` inside foreign-import descriptors; PENDING, `OD-03` |
| import | `$import: ./dir/name;` `$import: ../name;` `$import: $root::a::b;` | defined (`imports-and-exports.md`); aliases, brace lists, `$std`, `$lib` rejected |
| export | `$export: $all;` `$export: { ... };` parsed and ignored | five spellings exist, PENDING (R2-A4-14) |
| constant | `$const: T NAME <- cexpr;` and `$const: T:NAME <- cexpr;` | both defined; `OD-04` |
| cast | `e as T` | defined; precedence between unary and `*` (conventions table, level 3) |
| integer suffixes | `u8 i8 u16 i16 u32 i32 u64 i64 usize isize` | a general suffix set is not defined (R2-A2-15); this set is pinned |
| compound assignment | `+= -= *= //= %= &= \|= ^= <&s= >&s=` | defined (`/=` is true division and not provided) |
| inference | `$var: x <- e;` | not defined, pinned |
| loops | `$loop { }`, `$for (i in a..b) { }`, `$for (i in a..=b) { }` | conventions show `loop {}` and `for i from a to b`; pinned (R2-A1), `OD-12` |
| switch | `$switch (e) { $case 1, 2..5: { } else: { } }` | conventions show `switch`/`case` and, in one example, `$switch`/`$case`; ranges inclusive; commas pinned, `OD-13` |
| traps | `$panic(msg);` `$assert(cond, msg);` `$unreachable();` | `$unreachable` is PENDING (R2-A1-09) |
| character literal | `'a'` `'\n'` `'\x41'` `'\u{1F600}'` | defined |
| byte and c strings | `b"..."` `c"..."` | defined; typing: `ptr`, a string literal converts to `str` at level 1b (`OB-03`, `OB-04`) |
| typed pointer, slice, array, string | `&T`, `&[T]`, `Arr[T:N]`, `str` | pinned in section 6 of `level_one_b_grammar.md` together with the index and slice forms `a[i]`, `a[lo:hi]`, the members `.len` and `.ptr`, `$slice(p, n)`, `$sizeof(T)`, `$alignof(T)`, `$for (x in e)` and the trap text |
