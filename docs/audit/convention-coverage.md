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
| 1 namespace | not accepted | `@namespace`, resource structs (their fields are refused by name), `::` across namespaces |
| 2.1 building a struct | accepted | resource form refused by name |
| 2.2 modifying a struct (`@struct`, `.add`, `.chg`, `.rm`, `$overload`) | not accepted | |
| 2.3 instances | partly | positional, named, default and literal forms accepted; versioned names, `.add/.rm/.chg` on instances, `p["x"]`, `$keys`, `$dtypes`, unpacking not accepted |
| 2.4 layout and ABI | not probed | `@repr(packed)` refused by name |
| 2.5 derives and methods | partly | `Clone`, `PartialEq`, `Debug`, `Default` and the receiver rule accepted; `Ord`, `Hash`, `Copy` rules not probed |
| 3.1 building a function | partly | quoted and `$name <-` names accepted; micro and nano routine spellings, `ack` not probed |
| 3.2 modifying a function | not accepted | |
| 3.3 calling | partly | plain calls accepted; `$fn:"f"(..)` as a call, versioned names, `func(&(*args))` not accepted |
| 3.4 parameters | partly | defaults, order of defaults, named arguments, typed variadics accepted; `**kwargs`, `...any` dynamic only; tuple destructuring and compile time packs not accepted |
| 3.5, 3.6 execution classes, calling convention | not probed | |
| 4.1 building a class | partly | headers, `$init`, `$drop`, static methods, parent calls accepted; static attributes, `$iht`/`$idep`, the `$attr` stage (dynamic only) not |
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

## 3. Contradictions and questions for the owner

| Documents | Contradiction | Taken |
| :--- | :--- | :--- |
| `struct,classes-and-functions.md` 2.2 `@struct` examples use `cmplx32:x4` order; 2.4 uses type first | field spelling inside `$vars` | to be decided when modification forms are built: both orders accepted, as for fields |
