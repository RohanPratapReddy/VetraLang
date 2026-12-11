# Language conventions against `compl`: coverage

Order (owner, 2026-12-05): `compl` accepts and implements every language convention in [`../conventions`](../conventions). This page records what
has been probed, per file and section. A section is only called accepted when programs for it were built and run; "parsed only" would count as not
accepted, and a construct that is not built is to be refused by name.

States: **accepted** (built, run, covered by a language test), **differs** (accepted with another spelling or meaning, said which), **partly**,
**not accepted**, **wrong** (accepted and misbehaving), **not compiler** (belongs to another tool or the runtime, said why), **not probed**.

Newer owner decisions override older convention text: kernel feature restrictions; mixed type values and run time attributes only in dynamic files;
the stages of integer `/`; nothing that weakens secrets or constant time; no calls chosen by names read from data; nothing that runs text as code.

## 1. Files probed

### `struct,classes-and-functions.md`

Detail and test names: [`structs-and-functions.md`](structs-and-functions.md).

| Section | State | Note |
| :--- | :--- | :--- |
| 1 namespace, 2.1 resource structs (new) | partly | compiles (`bytecode/namespaces.vtra`): `@namespace: "N"` before a function, struct, class or enum names it `N__name`; qualified access in its written forms; header namespaces (resource struct with `$env:$res`, `$namespace` block) cover their own file; resource declarations: native code enforces no limit, so one that states a size, cores, threads or a unit other than the processor is refused, and only `$type: "cpu"` or an empty `$type` is taken (probes compiled, nothing run). Not built: `"H"::name` for a header namespace of another file, changing the namespace of a file after its start (refused), namespaces in files of the indented layout (refused) |
| 2.1 building a struct | partly | accepted but for array fields written `T[n] x` and `str{n} x`; resource form refused by name |
| 2.2 modifying a struct (`@struct`, `.add`, `.chg`, `.rm`, `$vars`, `$overload`) | accepted | for a non generic struct of the same file, below its declaration; with namespace (2.2 f) not accepted |
| 2.3 instances | partly | positional, named, default, literal and versioned (`"P.v"`) forms accepted; `.add/.rm/.chg` on instances, `p["x"]`, `$keys`, `$dtypes`, `(*values) = p` written, untested (Section 4); `{*kvs}` compiles (row 9 below); `.add/.rm` refused by name |
| 2.4 layout and ABI | partly | `@repr(packed)` (numbers, `bool`, `char` and align 1 members; reference to a misaligned field refused; `@struct` modifications keep it) and `size_of[T]()`/`align_of[T]()` written, compiled only (Section 4); `@align(N)`, `@repr(align(n))`, field reordering, niche rules not built or not probed |
| 2.5 derives and methods | partly | `Clone`, `PartialEq`, `Debug`, `Default` and the receiver rule accepted; `Ord`, `Hash`, `Copy` rules not probed |
| 3.1 building a function | partly | quoted and `$name <-` names accepted; micro and nano routine spellings, `ack` not probed |
| 3.2 modifying a function (`@fn`, `$fslf`, `$overload`) | accepted | for a plain function of the same file, below its declaration; with namespace (3.2 c) not accepted |
| 3.3 calling | partly | plain calls, `"f"(..)`, `$fn:"f"(..)` and versions `"f.v"(..)` accepted; `func(&(*args))` to a variadic parameter written, untested |
| 3.4 parameters | partly | defaults, order of defaults, named arguments, typed variadics, taking tuples apart accepted; `**kwargs`, `...any` dynamic only; compile time packs not accepted |
| 3.5, 3.6 execution classes, calling convention | not probed | |
| 4.1 building a class | mostly | headers, `$init`, `$drop`, static methods, parent calls, inheritance blocks with `$iht`/`$idep`, and the descriptor parameters are built and tested (`lang/cls_*`, `lang/class_inherit_*`); static attributes and `$var:` attributes remain written-but-untested; the `$attr` stage (dynamic only) is not built |
| 4.1.1-4.1.3 inheritance parameters, levels, degradation | built | `$depth`, `$degrade`, `$reach`, `$state`, `$share`, `$dispatch` parsed into the descriptor record and enforced; `$idep:max`/`$idep:mode`/`$idep:unbounded` implemented; `L0..L7` ladder with monotonic narrowing and per-level degradation (`member_effective`); `$idep:mode <- "flatten"` is the rewrite of `R3-INH-03` (embedded `parent` at offset 0, byte-identical layout, severed relation across the cut, routed members and methods, `$super` through offset 0, `_vh_` hook fields, `ERR_OOP_027` for `$ins`/`dyn`/`$sealed`/`$abstract` across the boundary); `@repr(soa)` (`R3-INH-06`) is the split array layout of `$struct` with column views, gather and scatter; `ERR_OOP_022`..`ERR_OOP_030` are `E11218`..`E11226`. Tests: `lang/cls_comptime_ladder`, `lang/cls_runtime_guard`, `lang/err_oop_022_widen`, `lang/err_oop_022_budget`, `lang/err_oop_023_drop`, `lang/err_oop_024_reach`, `lang/err_oop_028_state_reach`, `lang/err_oop_029_bad_param`, `lang/cls_flatten_layout`, `lang/cls_flatten_parent_field`, `lang/cls_flatten_super`, `lang/cls_flatten_hook`, `lang/err_oop_027_flatten*`, `lang/struct_repr_soa`, `lang/struct_repr_soa_gather`, `lang/err_repr_soa_*` |
| inheritance doc `$sealed`/`$permits`/`$final`/`$abstract` | built | a bodyless method gets a trapping body and a vtable slot (run-time `ERR_OOP_030`, exit `101`); `$final` forbids an override at any level and an unpermitted or `$final` subclass is `ERR_OOP_026`; the override verdict is reached by `cls_override_audit` over every declared class, instantiated or not. Tests: `lang/cls_sealed_permits`, `lang/err_oop_025_*`, `lang/err_oop_026_*`, `lang/err_oop_030_abstract_call` |
| inheritance doc 5.1, 5.2 composition forms | built | `$compose: [Data]`, the `-> "alias"` row, `$pub`-field and `$impl`-method promotion with collision checks (`ERR_OOP_029`), and `$delegate:` forwarding with static dispatch. Tests: `lang/cls_compose`, `lang/cls_delegate` |
| inheritance doc 4.1.6 VBF encoding | built | `CLAS`, `VTBL` and `COMP` sections, TYPS tag `0x0F`, 64-bit `MOD` rows; read back independently by `tests/vetrac/compl/dcvbf_check.py` |
| 4.2, 4.3 updating, instantiating | partly | `C(..)`, `C.$init(..)` accepted; `@cls`, `$obj:new::`, versions not |
| 4.4 visibility sigils, lifecycle | partly | `$drop` order child first accepted; the sigil matrix (`E0809`, `E0810`) not built |
| 4.5 receivers | accepted | listed `$cslf` still accepted until the tree is migrated |
| 5.1, 5.3 enums (new forms: `"E"::M`, `$enum:"E"::M`, `E.has("m")`, `E.$keys`, `E.$values`, `E.$all` as the values) | partly | compiles; `has` takes a text written in the program only; text valued enums (`$dtype`) refused by name |
| 5.2 modifying an enum (new: `@enum: "E".add{}`, `.rm{}`, `{ M <- v; }`, after `$overload` the enum `"E.v"`) | partly | compiles. For a non generic enum of the same file, below its declaration. A body without `.add` or `.rm` gives members that exist new values (Section 3). Other members keep their values. With namespace not accepted |
| 5.4 representation and conversions (new: `E::from_discr(d)`, `E::try_from(d)`, `E::values()`, `E::names()`, `v.name()`, duplicate rule) | partly | compiles. `values()` and `names()` give arrays, not slices; `try_from` gives `Result[E, EnumError]` with the one member `UnknownDiscriminant`; plain enums only. Two members of one value are refused in program sources. `@repr(C)` is taken on a struct and refused on an enum; other `@repr` words refused by name. `as` from an integer is refused. Text valued enums (`$dtype: str`) refused by name |
| 6.1 to 6.4 constants (new: `Type:NAME`, quoted names, untyped `$name <- "X" <- v`, `$const:X`, `$const:"X"`, `$const: name;` in a function, `@const` bare and after `$overload`) | partly | compiles. `@const`: numbers, `bool`, `char`, enums and texts of the same file; a bare value that a later one replaces is not checked. `$const: name;` only for a variable of the same block that is not borrowed mutably and is no reference or slice. A bare `"X"` stays a text (Section 3). Namespace forms not accepted |
| 6.5 constant evaluation (new: `"a" + "b"` in a constant) | partly | compiles; the `$comptime` example not accepted (Section 3, `>>`) |
| 7 variables (new: `$var: $name <- "x" <- v`, `int32 x = 0;` and `str s <- ..;` without `$var`, group and right directional assignments) | partly | compiles. `@var:` refused by name; the pointer relation operators of 7.1 b, `alloc`, `valloc`, `dealloc` and `tny-ptr` refused by name (written, untested) |
| 8 to 18 containers (new: header declarations) | partly | `.$len` of arrays; `$list:`, `$set:`, `$dict:` with `($name <- ..; $dtype ..)` headers, `$arr: $name <- "x" <- Arr[..]`, `$tuple: $name <- "x" <- (..)` (a constant) inside functions, set literals `{a, b}` and `set.has(x)`: compiles. Headers without element types, `$queue`, `$ht`, `$ll`, `$tree`, `$reg` forms and the `@` statements refused by name; `$buf: ..BUF[..]`, accessors of 8.3, 10.3, 11.3 not probed |
| 2.4 alignment (new: `@align(n)`, `@repr(align(n))` on a struct) | partly | compiles; sizes and alignments seen through constant folding. `n` is a written power of two up to 16. Above 16 (so `@align(64)` too), on generic structs, with `packed` and on anything but a struct refused: frames and allocated blocks give 16 bytes. Realigned frames and aligned allocation are not built |
| 9 tuples, 2.3 c `{*kvs}` (new: `t[1]`, `{*kvs} = s`) | partly | compiles. `{*kvs}` gives a `$dict[str, V]` and needs fields of one type that owns nothing. `(first, *rest) = t` and types declared inside a function refused by name |
| 8, 10, 11, 12 containers: inspection and change (new: `c.$len`, `list.$all`, `dict.$keys`, `dict.$values`, `Arr[T:n, m]`, `m[i, j]`, list `insert`/`remove`, `@list: "x".add/.insert`, `@set: "x".add/.rm`, `@dict: "x".add{}/.chg{}/.rm{}`, `@arr: "x".chg{}`) | partly | compiles (`bytecode/sugar.vtra` rewrites the `@` statements). `.add` and `.chg` of a dictionary are the same "insert or replace". `@list: x.rm(v)` refused (value or index: not said). Versioned replacement, `.$all` of other containers, `(first, *rest) = ..` and `(*vals) = tuple` not built |
| 13, 14, 16 to 18 buffers, registers, hash tables, linked lists, trees | not accepted | refused by name, as statements too |
| 15 queues (new: `$queue: ($name <- "x"; $dtype: T; $capacity <- n)`, `enqueue`, `dequeue`, `peek`, `count`, `is_empty`, `@queue: "x".chg{$capacity <- n}`) | partly | compiles (`$queue[T]` of the prelude). A full queue and `dequeue`/`peek` of an empty one stop the program; `peek` of elements that own storage refused. Queues without an element type refused |
| 30.7 parameter packs (new) | partly | compiles, the three examples of 30.7.8 included (`bytecode/packs.vtra`). Not converted: packs in methods, classes and imported units, callable variables as elements, a pack function that calls one, typed packs, `pop` inside a loop; capacities 16 templates, 25 elements per pack, 128 instances |
| 19 to 24 state machines to main block | partly | `$cl`, `$log`, `$sig` refused by name (written, untested); `$stmac` and `$main` earlier work; 19.2 not probed |
| 25 to 31 routines, decorators, invariants, lambdas | partly | `$pl`, `$pipeline`, `$worker_pool`, `$callable`, `$obj`, `$ins` as type words refused by name (written, untested); decorators with hooks and `$lambda` accepted by earlier tests; 19.2 `@stmac:` refused by name (probe of 2026-12-05); 25.2 `$"name".attribute <- v` refused by name; 28 tensor operators refused by name (operations 15 below), its tensor types do not exist; 29 and 31 not probed; 30.7 packs below |

### `conditional,control-and-loops.md`

Probed with small programs that were compiled only (compiler of 2026-12-05 after the forms below were written); nothing was run, so no row
says **accepted**. "Compiles" means the form was taken without a diagnostic.

| Section | State | Note |
| :--- | :--- | :--- |
| 1.1 to 1.4 comparisons | compiles | `==`, `===`, `!==`, `>`, `>>`, `>>>`, `<<`, `<<<`, `>==`, `<==`, values written with their type (`int32:10`, new) |
| 2.1 `if` / `else if` | compiles | |
| 2.2 `c ? a : b` (new) | partly | numbers, `bool`, plain enums, addresses and texts; aggregate values refused; a `?` after a `Result` or `Option` stays the error test. Right-directional `value -> target` and group unpacking `<--` not accepted |
| 3 `switch`, ranges, `fallthrough`, `default` | compiles | type patterns, tuple destructuring in `case` not probed |
| 4.1 to 4.5, 4.7 loops | compiles | `for .. from .. to .. step`, `while`, `do`, completion `do`, `for .. in` an array; new: a `do { } while (c);` after a `while` loop is its own statement (it was read as the loop's completion block and refused). `for` over an `int32` total with an `int64` loop name needs a cast. `for (key, val) in` refused by name; `$yld` not probed |
| 5 jumps, labels, `call`, `cmp` | not accepted | refused by name: the ownership checks do not follow arbitrary jumps |
| 6.1 `try`/`except`/`catch`/`error` | compiles | |
| 6.2, 6.3 `intr`, `en`, `dis-en`, `hlt` | not accepted | refused by name |
| 7.2, 7.3 `clock`, `trigger`, `start`, `pause`, `restart` | not accepted | refused by name |
| 8 `$cl` containers | not accepted | refused as an unknown statement; the names its bodies use have no stated source (Section 3) |
| 9 `$bulk`, 10.3 `$par_for`, 10.4 pipeline words | not accepted | refused as unknown words |
| 10.2 `$select` | accepted | earlier work |
| 13, `for (first; condition; step)` and `name++`, `name--` as statements (new) | compiles | |
| 14.1, 14.2 labelled loops, loops and `if` as values (new for loops and bare `if`) | partly | loop values: numbers, `bool`, plain enums, texts; references and owning values refused. `match` as a value not built, refused by name |
| 14.3 `if let`, `while let` with `&&` chains and `do` (new) | partly | patterns over enums with values (`Option`, `Result`), copied out as `$match` copies them; other patterns and `||` refused |
| 15.2 patterns marked pending in the document | not accepted | |

### `dunder-variables-and-special-identifiers.md`

| Section | State | Note |
| :--- | :--- | :--- |
| 3 scope law | partly | declaring `__x__` as a function, parameter, variable (`E801`) or member (`E802`) is refused; the closed registry of engine settings and its width limits are not checked |
| other sections | not probed | |

### `operations.md`

| Section | State | Note |
| :--- | :--- | :--- |
| 1 assignments: `<--`, `<---`, `->`, `-->`, `--->` (new) | partly | compiles. Every value is computed before the first variable changes. Targets: variables of the function holding numbers, `bool`, `char`, plain enums or addresses; texts, structs, arrays, containers, references, channels, fields and globals refused. The assignment has no value of its own (chaining not accepted) |
| 2.3 `**` (new) | partly | compiles. Integer base of at most 64 bits, exponent a constant from 0 to 63; binds tighter than `*`, looser than prefix operators, groups to the right. Negative or variable exponents and float bases refused by name |
| 2.4 to 2.6, 2.9 `+++`, `---`, `*/`, `/*` | not accepted | refused by name |
| 2.7 constants `pi`, `tau`, `e`, `phi`, `inf`, `nan` (new) | partly | compiles; float literals taken only where no declaration has the name; the shadowing warning and complex literals not built or not probed |
| 3.4 low level compare and jumps | not accepted | refused by name |
| 3.5, 3.6 `switch` (new) | partly | compiles: in programs a case value written twice and a switch over a plain enum without `else:` that leaves a member out are refused |
| 4 logical `^^`, bitwise on `bool` (new) | partly | compiles: `^^` takes two truth values, both computed, binds between `\|\|` and `&&`; `&`, `\|`, `^`, `~` apply to `bool` |
| 5 shifts and rotates | partly | scalar forms earlier work; element forms `<<&s`, `>>&s`, `<<&r`, `>>&r` and register micro-instructions refused by name |
| 6.3, 6.4, 7.4, 10 to 12 allocation, `gc`, threads, `$bulk`, traffic controllers, cache control (new) | not accepted | refused by name |
| 7.5 hardware and lifecycle words, 7.4 `threads:`, `process`, `ack` | not accepted | refused (probes of 2026-12-05): `en`, `dis-en`, `pause`, `threads`, `process`, `counter`, `reset`, `ack` by name |
| 8 types and escapes | partly | unknown escapes and the types that do not exist are refused; the table was not walked type by type |
| 9 state machine semantics, 14 the `$stmac` example | partly | probe of 2026-12-05: `on: $ev_name` now names the event `ev_name` (compiled, never run); a guard that names a field of the source state with `$` (`if: $alu_port < 8`) is refused by name; section 9 not probed |
| 13.1 `$yield`, channels, `$select` | partly | earlier work; `$yield` is taken; not probed again |
| 13.2, 13.4 pipeline and stealing words (`$latch_push`, `$forward`, `$stall`, `$flush`, `$steal`) | not accepted | refused as unbuilt words |
| 15 matrix and tensor operators and words | partly | on tensors (`$vector`, `$matrix`, `$tensor`) `@`, `@*`, `@@` (two matrices: Kronecker; else outer), `*@` (one shape, full sum) and `$matmul`, `$elemul`, `$tprod`, `$tensorproduct`, `$dotprod`, `$dotproduct` compile (written, never run); the accumulation types of 15.8 and contraction over some axes are not built. Refused by name (probes of 2026-12-05): `$einsum`, `$eigval`, `$eigvec`, `$diagconv`, `$solve`, `$det`, `$vec::`, `$mat::`, `$poly::`; `%*` as a missing operator |
| 16 tensor, vector, matrix, polynomial operations, 17 | not probed | |
| 6.2 pointer relation operators | not accepted | refused by name (written, untested) |
| other sections from 3 on | not probed | |

## 2. Code blocks of the other files, checked as written

Every fenced `vetra` and `vetra eol` block of the convention files was cut out alone and compiled with `--lib --check` (compiler of
d680d4712). A block that is accepted is only compiled, never run. A refused block is **not** proof that its construct is missing: most blocks
are excerpts that name things declared elsewhere or put statements at the top of a file. No file below has been gone through section by
section.

| File | Blocks accepted / checked |
| :--- | :--- |
| `bare-metal-bypass.md` | 0 / 6 |
| `byte-dtype-and-operations.md` | 0 / 1 |
| `collections-and-data-structures.md` | 2 / 20 |
| `complex-dtype-and-operations.md` | 0 / 1 |
| `conditional,control-and-loops.md` | 0 / 48 |
| `constants,notations-and-operators.md` | 1 / 26 |
| `containers-and-constants.md` | 2 / 25 |
| `containers-vector,matrix,tensor-and-polynomials.md` | 0 / 35 |
| `datatypes,buffers,registers-and-containers.md` | 0 / 48 |
| `directives-and-build-profiles.md` | 4 / 27 |
| `dsa-containers-and-algorithms-conventions.md` | 0 / 5 |
| `dunder-variables-and-special-identifiers.md` | 1 / 9 |
| `error-handling-and-diagnostics.md` | 0 / 16 |
| `fraction-and-decimal-dtypes-and-operations.md` | 0 / 2 |
| `imports-and-exports.md` | 8 / 44 |
| `language-keywords-and-state-machines-reference.md` | 0 / 9 |
| `modules-and-package-manager.md` | 0 / 14 |
| `naming-and-identifiers.md` | 4 / 5 |
| `oop-and-meta-programming.md` | 0 / 21 |
| `operations.md` | 1 / 57 |
| `stack-container-and-operations.md` | 0 / 1 |
| `state-machine-v2-format.md` | 0 / 4 |
| `state-machines.md` | 7 / 36 |
| `string-dtype-and-operations.md` | 0 / 1 |
| `strings-and-encoding.md` | 1 / 19 |
| `struct,classes-and-functions.md` | 5 / 79 |
| `sync-regions.md` | 0 / 7 |

Most frequent first errors: unknown type (111; the special container and number types such as `$heap`, `$btree_map`, `$frozen`, `cmplx`),
statements or words unknown at the top of a file (`at`, `$pl`, `$bulk`, `$own`, `$profile`, `$ht`, `$arr`, `$cache_topology`), missing
standard library modules named by `$import`. Importing `$std::collections` alone took 35 s and 165 MB to check (the same with the last
verified compiler).

### Forms that were taken and silently left out, found this pass

| Form | Before | Now (written, untested) |
| :--- | :--- | :--- |
| `@cfg(..)` | every gated item compiled | applied (`bytecode/cfg.vtra`); keys `target_arch`, `target_os`, `target_endian`, `target_pointer_width`, `target_feature`, `profile`, `test`, `debug_assertions`, with `all`, `any`, `not`; `feature`, `target_env`, other keys and names refused |
| attributes compl does not know (`@abi`, `@deprecated`, `@must_use`, the engine and tensor attributes, ...) | skipped | refused by name |
| `@inline`, `@unroll`, `@hot`, `@cold`, `@likely`, `@unlikely`, `@noreturn` | skipped | warning `E12476`: not acted on |
| `@error_band` | skipped | taken; it names the registry band and changes no program |
| `$namespace`, `@namespace` | partly | see row 1 above |
| `$package`, `$pkg` declarations | skipped | refused by name |
| `$lang:` with a value other than 6 | taken | refused |

Still taken without effect: **export lists and `$pub`** (`$export {..}`, `$export:$all{..}`): names are not checked (a list may name things
that do not exist) and every name of a module stays reachable. Enforcing them is not written; refusing them would refuse the package facades
of the tree.

## 4. Written and not yet tested

Owner, 2026-12-05: no further test rounds until the ordered code is written; testing, fixing and bootstrapping follow. Nothing in this list may be
read as working. The last fully verified compiler is the one of commit `2170b986b`.

| Written | State of checking |
| :--- | :--- |
| container inspection and `@` statements, `Arr[T:n, m]`, `m[i, j]`, `$queue`, prelude list `insert`/`remove`, parameter packs, bitwise on `bool`, `switch` duplicate and completeness checks, further refusals by name (`bytecode/sugar.vtra`, `bytecode/packs.vtra`), namespaces and resource structs (`bytecode/namespaces.vtra`), struct alignment up to 16, the `stat` family and `epoll` calls of aarch64-linux, `epoll_pwait` with a mask and the lane and wide block operations of aarch64-linux | compiled; the compiler rebuilds itself; probes compiled, nothing run; over 475 language test sources 275 same bytes and 198 same refusal against the compiler of `a0e164493`, 2 differ only in refusal text (alignment and attribute messages) |
| refusal of a spawn or asynchronous call statement that is lent a local and not waited for; a method's reference through a field receiver held against the root variable | compiled; probes accepted before are refused; nothing run |
| handles of routines that were lent storage followed to a wait on every path, with raising calls in between refused (`ownership.vtra`, `hl_*`); `ack`, `counter`, `reset` and `$"name"` refused by name | compiled; probes compiled (refused and accepted shapes), nothing run; the 475 language test sources give the same bytes or refusals |
| `@enum` modifications, enum conversions and `name()`, duplicate discriminants, text joining in constants, `^^`, container header declarations, set literals, refusals of pointer relation operators, `alloc`/`valloc`/`dealloc`, `tny-ptr`, `$cl`, `$log`, `$sig`, `$pl`, `$worker_pool`, `$callable`/`$obj`/`$ins`, parameter packs; unknown words and types are now named in their diagnostics; a negative enum value below -1 was silently replaced by the next one and is taken now | compiled; the compiler rebuilds itself; probes compiled, nothing run; comparison of the language test sources recorded in the commit |
| constant and enum forms of `struct,classes-and-functions.md` 5 and 6 (`bytecode/declarations.vtra`) | compiled; the compiler rebuilds itself; the 475 sources of `tests/vetrac/compl/lang` give the same bytes or the same refusals as the compiler before; probes compiled, nothing run |
| indented layout, step L1 (`bytecode/layout.vtra`, page 26 Section 7.1) | an official build ran its own `lang/layout_*` and part of the `lang/err_layout_*` programs (the others on the build before); the full verification was stopped before its end |
| indented layout, step L2 and parts of L3: inferred locals, literals, classes and data classes, `global`, conditional expressions, `in`, `is None`, truth of conditions, negative index, formatted and single quoted strings, decorators | compiled into the compiler; no program run |
| `T[n] name` and `T{n} name` as array fields, `char[n]`; quoted type names after `$impl` | compiled into the compiler; no program run |
| indented layout: dictionary and set comprehensions with one loop | a probe compiled, not run (`lang/layout_comprehensions`) |
| indented layout: `finally`, `except .. as e`, `EOFError`, `del`, functions inside functions and `nonlocal`, `None` and optional values, comprehensions with several loops and `sum`/`any`/`all`/`list`/`set` of generator expressions, `print`, `input` (page 26 Section 7.1); prelude `ly_write`, `ly_input`, `ly_error_text` | compiled into the compiler; one probe program compiled, nothing run, refusals not exercised |
| `vfmt` formats indented files by their own rules; `@test` before a function in indented files | compiled; not run |
| `@repr(packed)`, `size_of[T]()`, `align_of[T]()`; `(*values) = s`; `&(*pack)`; `$namespace`/`@namespace` refused | probe programs compiled, none run; of the refusals only the packed member and misaligned reference ones were seen |
| member names ending `_$` and `E0810` (`struct,classes-and-functions.md` 4.4) | compiled; not run |
| static class attributes `$static $attr`, reached as `Class::name` | compiled; not run |
| indented layout: chains of comparisons, loop `else`, `with`, `try`/`except`/`raise`, list comprehensions | compiled into the compiler; no program run |
| `value.chg({field: v})`, `value["field"]`, `value.$keys`, `value.$dtypes`, `$cls:C(..)`, `$obj:new::"o" <- ..`; `value.add`/`value.rm` refused by name | compiled into the compiler; no program run |
| `@cls: "C"` with `$mtd:` (adds) and `@mtd:` (defines anew), bare and after `$overload` (the class `"C.v"`); parameter lists, attributes, `reload` and `$fslf` in them refused; a class or version called by quoted name `"C.v"(..)` | compiled into the compiler; a probe compiled, not run (`lang/class_modified`) |
| asynchronous words ([`../platform/vdk/31-async-and-sync-words.md`](../platform/vdk/31-async-and-sync-words.md)): `$future`, `$promise`, `$present`, `$past`, `$request`, `$semaphore`, `$interval`, `handle.wait_ns`; further words refused by name | library in `prelude.vtra`; a probe compiled, not run (`lang/async_words`) |
| `$sync` marks with clauses: checked, warned that native code is unchanged, refused when VBF or DCVBF is asked for | a probe compiled, not run (`lang/sync_marks`) |
| `$var:` attributes and `$struct:` composed members in a class body; `if $pcls`/`if $chcls` blocks: `$iht::$all`, listed members (`$iht{..}`, `$iht:$mtd{..}`, `$iht:$attr::x`), `$idep:set <- n`; members named `$_..` declared and never inherited; `E0809` on reaching a member of a parent that was not let through (4.4). Without a block everything but `$_..` is inherited | compiled into the compiler; probes compiled, not run (`lang/class_inherit_all`, `lang/class_inherit_chosen`, `lang/err_class_not_inherited`) |
| the file tag `# [$sync]: [$all]` / `# [$async]: [$all]` on line 1, container marks `$async $struct`/`$cls`/`$impl`, `$sync $impl`; all `compl` sources tagged `$sync`; `vcmd/build_compl.sh` writes the tag of joined units | compiled; two probes compiled, not run; the build from the seed with the tagged sources is recorded in the commit |

## 3. Contradictions and questions for the owner

| Documents | Contradiction | Taken |
| :--- | :--- | :--- |
| `struct,classes-and-functions.md` 2.2 `$vars` writes `cmplx32:x4`, other struct forms write type first | field spelling inside `$vars` | `$vars` takes `type:name`; `.add` takes the spellings of a struct body |
| `struct,classes-and-functions.md` 2.2, 3.2 say "modify" without saying from where it holds | whether earlier uses see a bare modification | they do: a modification is part of compiling the file, so every use sees one definition |
| `struct,classes-and-functions.md` 6.4 reads `val = "{Const_Name}";` as the constant; elsewhere a quoted string is a text | what a bare quoted name is | a text; `$const:"NAME"` reaches the constant. **Owner question** |
| `struct,classes-and-functions.md` 6.5 example uses `c >> 1` as a shift; in the operator conventions `>>` is a comparison | meaning of `>>` | unchanged (comparison). **Owner question** |
| `struct,classes-and-functions.md` 2.1, 2.2 write array fields `char[100] x7` and `str{100} x4` | `compl` writes `Arr[char:100]` | not yet accepted; listed under 2.1 |
| `struct,classes-and-functions.md` 5.2 c gives `@enum: "E" { M <- v; }` without saying whether the list replaces the members | meaning of a body without `.add` or `.rm` | it gives the members it names new values; a name the enum does not have is refused. **Owner question** |
| `struct,classes-and-functions.md` 5.4 allows two members of one value in an "alias set", which has no spelling | how a duplicate is allowed | refused in program sources |
