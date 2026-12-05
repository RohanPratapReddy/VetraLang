# Structs, functions and classes: convention against `compl` (2026-12-05)

Convention: [`../conventions/struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md), Sections 2 to 4 and 30. Compiler:
the build of `3c42c506b` (published 04:27). Method: one small program per form, built and run in a scratch folder. A refusal shows that the
spelling tried was not accepted; another spelling may exist where none was found. The probes are not kept as tests.

## 1. Works

| Area | Forms |
| :--- | :--- |
| structs | `$struct: S { }` with type-first fields; field defaults; `S { a: 1 }`; generic `$struct: Box[T]`; derives `Clone`, `PartialEq`, `Debug`, `Default` (exception in Section 3); `$impl: S` with `$mtd` (reads and changes `$cslf`); `$impl: Trait for S`; a `drop()` method runs at the end of the scope |
| classes | `$cls: ($name <- "A")` with `$attr:` and `$mtd:`; `$build` constructor called as `A.$build(2)`; `$parent`; overriding a method |
| functions | parameters as `int64 a` or `a: int64`; quoted names; defaults, evaluated at each call; named arguments `c <- 2`; variadic `...int64 xs`, also after defaulted parameters; spread `f(*v)`; tuple results read as `t.0`; `Result` with `?`; generators; function values; `$lambda` in both parameter spellings; generic functions; lifetimes; `&mut` parameters; use before declaration; docstrings; decorators with hooks |
| functions in `$impl` | a function with no `$cslf` is static (`B::make()`, also `-> Self`); a `$fn` with a `$cslf` first parameter is a method |

## 2. Written in the convention, not accepted

| Section | Form | What happens |
| :--- | :--- | :--- |
| 2.1 | `$struct:$name <- "S" { }`, `$struct: "S" { }` | parse error |
| 2.3 | `$struct:"P"(1, 2)`, `P(1, 2)`, `P(a <- 1, b <- 2)`, `P { a <- 1 }` | unknown name or parse error |
| 2.2, 2.3 | `@struct:"P".add{ }`, `p.chg({x1: 2})`, `p["x1"]` | not supported |
| 2.4 | `@repr(packed)` | refused by name (`E11302`) |
| 2.5 | `$fn:` in `$impl` using `$cslf` without listing it (the convention's own example) | `$cslf outside a method`; only `$mtd` takes the instance implicitly |
| 3.1 | `$fn: $name <- "add"(...)` | parse error |
| 3.2 | `$overload`, `@fn:` modification | parse error |
| 3.4 | named argument written `b = 2` | unknown name |
| 3.4 | `**kwargs` | parse error |
| 3.4 | `(a, b) <- two()`, `$var: (a, b) <- two()`, `$ret [1, 2]` for a tuple result | refused |
| 4.1 | `$cls:$name <- "A"`, `$cls: "A"` | parse error |
| 4.1, 4.4 | `$mtd: $init(...)`, `$mtd: $drop()` in a class | parse error (`$build` and `drop()` are the forms that work) |
| 4.1 | `$static $mtd` in a class | refused: static class members |
| 4.1 | `$super.hi()`, `$pcls.hi()`, `$parent.hi()` | unknown word: no way found to call the overridden parent method |
| 4.4 | member names ending `_$` | the lexer rejects `$` there |
| 4.5.1 | results `-> $cslf`, `-> &$cslf` | unknown type; returning `$cslf` as `&B` is refused (E0596) |
| 8 to 10 | `$list[any]` | unknown type |
| 30.7 | parameter packs `$var *a`, `$callable *f` | unknown type |

## 3. Wrong behaviour

| Finding | Convention |
| :--- | :--- |
| deriving `Clone` on a struct with a `bool` field that has a default (`bool tls <- false;`) fails with `E11212 unknown field`; without the default, or with `Debug` alone, it builds | Section 2.5 |
| a defaulted parameter before a required one is accepted | Section 3.4: not allowed |
| `__x__` fields, methods and functions are accepted | Sections 3 and 4.4: `E0801`, `E0802` |

## 4. Rule decided by the owner (2026-12-05)

Mixed type values (`$list[any]`, `**kwargs` as a dictionary of `any`) and attributes added or removed at run time (the class `$attr` stage)
exist only in dynamic files ([`../platform/vvm/45-dynamic-values-interpreter.md`](../platform/vvm/45-dynamic-values-interpreter.md)); native
builds refuse them. No `.vtra` file under `vetra/` uses `$list[any]`, `$dict[str, any]`, `...any` or an `$attr` stage (text search; the one
`**kwargs` match is a string), and `compl` already rejects the first two spellings tried, so no existing code changes.

## 5. Order of work (compiler)

1. Section 3 (wrong behaviour).
2. The receiver rule of 2.5 and 4.5 (`$fn` and `$mtd` in `$impl` with implicit `$cslf`; keep the listed `$cslf` working until the tree is migrated).
3. Constructors and construction: `$init`, `$drop`, positional and named instantiation, the parent call, static class members, `-> $cslf` and `-> &$cslf`.
4. Remaining spellings of Section 2; `$overload`, `@struct` and `@fn` modification and parameter packs last (largest).
