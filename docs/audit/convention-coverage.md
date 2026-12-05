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
| 1 namespace | not accepted | `$namespace` and `@namespace` refused by name (written, untested), resource structs (their fields are refused by name), `::` across namespaces |
| 2.1 building a struct | partly | accepted but for array fields written `T[n] x` and `str{n} x`; resource form refused by name |
| 2.2 modifying a struct (`@struct`, `.add`, `.chg`, `.rm`, `$vars`, `$overload`) | accepted | for a non generic struct of the same file, below its declaration; with namespace (2.2 f) not accepted |
| 2.3 instances | partly | positional, named, default, literal and versioned (`"P.v"`) forms accepted; `.add/.rm/.chg` on instances, `p["x"]`, `$keys`, `$dtypes`, `(*values) = p` written, untested (Section 4); `{*kvs}` and `.add/.rm` refused by name |
| 2.4 layout and ABI | partly | `@repr(packed)` (numbers, `bool`, `char` and align 1 members; reference to a misaligned field refused; `@struct` modifications keep it) and `size_of[T]()`/`align_of[T]()` written, compiled only (Section 4); `@align(N)`, `@repr(align(n))`, field reordering, niche rules not built or not probed |
| 2.5 derives and methods | partly | `Clone`, `PartialEq`, `Debug`, `Default` and the receiver rule accepted; `Ord`, `Hash`, `Copy` rules not probed |
| 3.1 building a function | partly | quoted and `$name <-` names accepted; micro and nano routine spellings, `ack` not probed |
| 3.2 modifying a function (`@fn`, `$fslf`, `$overload`) | accepted | for a plain function of the same file, below its declaration; with namespace (3.2 c) not accepted |
| 3.3 calling | partly | plain calls, `"f"(..)`, `$fn:"f"(..)` and versions `"f.v"(..)` accepted; `func(&(*args))` to a variadic parameter written, untested |
| 3.4 parameters | partly | defaults, order of defaults, named arguments, typed variadics, taking tuples apart accepted; `**kwargs`, `...any` dynamic only; compile time packs not accepted |
| 3.5, 3.6 execution classes, calling convention | not probed | |
| 4.1 building a class | partly | headers, `$init`, `$drop`, static methods, parent calls accepted; static attributes, `$var:` attributes, composed `$struct:` members, inheritance blocks, `$idep` and `E0809` written but untested (Section 4); the `$attr` stage (dynamic only) not |
| 4.2, 4.3 updating, instantiating | partly | `C(..)`, `C.$init(..)` accepted; `@cls`, `$obj:new::`, versions not |
| 4.4 visibility sigils, lifecycle | partly | `$drop` order child first accepted; the sigil matrix (`E0809`, `E0810`) not built |
| 4.5 receivers | accepted | listed `$cslf` still accepted until the tree is migrated |
| 5 to 24 enums to main block | not probed | |
| 25 to 31 routines, decorators, invariants, lambdas | not probed | decorators with hooks and `$lambda` accepted by earlier tests |

### `dunder-variables-and-special-identifiers.md`

| Section | State | Note |
| :--- | :--- | :--- |
| 3 scope law | partly | declaring `__x__` as a function, parameter, variable (`E801`) or member (`E802`) is refused; the closed registry of engine settings and its width limits are not checked |
| other sections | not probed | |

## 2. Files not probed yet

`bare-metal-bypass.md`, `byte-dtype-and-operations.md`, `caching-and-model-state-cache-conventions.md`, `collections-and-data-structures.md`,
`complex-dtype-and-operations.md`, `conditional,control-and-loops.md`, `constants,notations-and-operators.md`, `containers-and-constants.md`,
`containers-vector,matrix,tensor-and-polynomials.md`, `datatypes,buffers,registers-and-containers.md`, `directives-and-build-profiles.md`,
`dsa-containers-and-algorithms-conventions.md`, `error-handling-and-diagnostics.md`, `fraction-and-decimal-dtypes-and-operations.md`,
`imports-and-exports.md`, `language-keywords-and-state-machines-reference.md`, `modules-and-package-manager.md`, `naming-and-identifiers.md`,
`oop-and-meta-programming.md`, `operations.md`, `stack-container-and-operations.md`, `state-machine-v2-format.md`, `state-machines.md`,
`string-dtype-and-operations.md`, `strings-and-encoding.md`, `sync-regions.md`, `unified-value-container-format.md`,
`units-and-dimensional-analysis.md`.

## 4. Written and not yet tested

Owner, 2026-12-05: no further test rounds until the ordered code is written; testing, fixing and bootstrapping follow. Nothing in this list may be
read as working. The last fully verified compiler is the one of commit `2170b986b`.

| Written | State of checking |
| :--- | :--- |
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
| `struct,classes-and-functions.md` 2.1, 2.2 write array fields `char[100] x7` and `str{100} x4` | `compl` writes `Arr[char:100]` | not yet accepted; listed under 2.1 |
