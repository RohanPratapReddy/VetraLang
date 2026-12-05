# Structs, functions and classes: convention against `compl` (2026-12-05)

Convention: [`../conventions/struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md), Sections 2 to 4 and 30. First probe:
the build of `3c42c506b`; updated for the compiler pass of the same day, whose rows are covered by language tests named in the tables. A refusal
shows that the spelling tried was not accepted; another spelling may exist where none was found.

## 1. Works

| Area | Forms |
| :--- | :--- |
| structs | `$struct: S { }`, `$struct: "S" { }`, `$struct:$name <- "S" { }` (`lang/quoted_declaration_names`); type-first fields and `name: Type`; field defaults; `S { a: 1 }` and `S { a <- 1 }`; generic `$struct: Box[T]`; derives `Clone`, `PartialEq`, `Debug`, `Default`, with defaulted fields too (`lang/derive_with_defaulted_fields`); `$impl: S`; `$impl: Trait for S`; `drop()` runs at the end of the scope |
| building a struct | `P(1, 2)`, `P(a <- 1)`, `P(1, b = 2)`, `P()`, `$struct: "P"(1)`, `$struct: "P"` (defaults); values by position follow the declared order, then named ones; too many values (`E11204`) and a field given twice (`E11123`) are refused. A type with a constructor is built through it (`lang/struct_built_by_call`) |
| classes | `$cls: ($name <- "A")`, `$cls: A`, `$cls: "A"`, `$cls:$name <- "A"`; `$parent`; overriding a method; `$mtd: $init(..)` (the same as `$build`), called as `A(1)`, `A.$init(1)`, `A::$build(1)`; `$mtd: $drop()` (the same as `drop()`), parents run after the child; `$super.$init(..)`, `$super.m()`, `$parent.$mtd:m()`, `$pcls.m()`; `$static $mtd: f(..)` called `A.f(..)` (`lang/class_init_drop_and_parent`, `lang/err_static_method_instance`) |
| functions | parameters as `int64 a` or `a: int64`; quoted names and `$fn: $name <- "f"`; defaults, evaluated at each call; named arguments `c <- 2` and `c = 2`; variadic `...int64 xs`; spread `f(*v)`; tuple results read as `t.0`; `Result` with `?`; generators; function values; `$lambda`; generic functions; lifetimes; `&mut` parameters; use before declaration; docstrings; decorators with hooks; results `-> $cslf`, `-> &$cslf` |
| modifying | `@struct: "P".add{ }`, `.chg{ x.$dtype:set(T); a.$qty <- n; }`, `.rm{ }`, `@struct: "P" { $vars: (T:name, ..) }`; `@fn: "f" { @args: (..) @body: { } }` with `$fslf` once; `$overload <- "v"` and `$override:$name <- "v"` before either make `"P.v"` and `"f.v"`; quoted names as types and calls, `$fn:"f"(..)` (`lang/struct_modified`, `lang/function_modified`, `lang/err_modify_*`, `lang/err_fslf_twice`). Only a non generic struct or plain function of the same file, below its declaration |
| functions in `$impl` | a `$fn` or `$mtd` takes the instance without listing it (`$fn` only when its body names `$cslf`; one that does not is a function of the type, `B::make()`); the listed form `($cslf, ..)` still works (`lang/impl_function_reaches_instance`) |

## 2. Written in the convention, not accepted yet

| Section | Form | What happens now |
| :--- | :--- | :--- |
| 1, 2.1 | namespaces, resource structs (`$type: $env:$resource`, `$pu:`, `$mem:`, `$store:`) | resource struct fields refused by name; `@namespace` not built |
| 2.1 | array fields written `char[100] x7`, `T[n] x`, `T{n} x` | written, untested; `str{100}` (a text of fixed capacity) refused by name |
| 2.3 | `p.chg({x1: 2})`, `p["x1"]` with a written name, `$keys`, `$dtypes` | written, untested |
| 2.3 | `p.add(..)`, `p.rm(..)` | refused by name: fields are fixed outside dynamic files |
| 2.3 | unpacking `(*values) = out`, `{*kvs} = out` | `(*values)` written, untested (a new tuple; structs without owning or reference fields; also `$var: (*v) <- s`); `{*kvs}` refused by name |
| 3.3 | `func(&(*args))` | written, untested, where the callee has a variadic parameter; elsewhere refused by name |
| 2.3, 4.3 | `$obj:new::"o" <- $cls:$name::"C"(..)`, `$cls:C(..)` | written, untested |
| 2.4 | `@repr(packed)` | written, untested (`E11340` MisalignedReference; on a generic struct or with owning members refused) |
| 4.2 | `@cls:` with `$mtd:` and `@mtd:`, bare and after `$overload` | written, untested; for a class of the same file below its declaration; a parameter list, new attributes, `reload` and `$fslf` in it are refused |
| 4.2 | `@namespace` with any modification | not built |
| 3.4 | `**kwargs`, `...any` | refused by name: mixed types exist in dynamic files only (`lang/err_kwargs_native`) |
| 3.4 | `(a, b) <- two()` into existing variables of a compound type; taking apart elements that hold references (in program sources) | refused by name; `$var: (a, b) <- two()`, `(a, b) <- two()` for scalar variables, `_`, and `$ret [1, 2]` are accepted (`lang/tuple_destructured`) |
| 3.4, 30.7 | compile-time packs `$var *a`, `$callable *f` | not built |
| 4.1 | static attributes (`$static $attr`), read and assigned as `Class::name` | written, untested |
| 4.1 | `$idep`, `$iht` inheritance selection inside `if $pcls` | not probed again |
| 4.4 | member names ending `_$`, reached as `$cslf.name` only (`E0810`) | written, untested |
| 4.4 | `$_name` members, the copy rules of `m_` and `m_$`, `E0809` with `$iht` | not built |
| 8 to 10 | `$list[any]` | refused by name: dynamic files only (`lang/err_list_any_native`) |

## 3. Wrong behaviour found by the first probe (all fixed)

| Finding | Now |
| :--- | :--- |
| deriving `Clone` on a struct with a defaulted `bool` field failed with `E11212` | the default value is no longer read as the field name |
| a defaulted parameter before a required one was accepted | refused (`E11125`, `lang/err_default_before_required`) |
| `__x__` fields, methods and functions were accepted | refused: `E801` for functions, parameters and variables, `E802` for class and struct members (`lang/err_dunder_*`) |

## 4. Rule decided by the owner (2026-12-05)

Mixed type values (`$list[any]`, `**kwargs` as a dictionary of `any`) and attributes added or removed at run time (the class `$attr` stage)
exist only in dynamic files ([`../platform/vvm/45-dynamic-values-interpreter.md`](../platform/vvm/45-dynamic-values-interpreter.md)); native
builds refuse them.

## 5. Order of work (compiler)

| Order | Work | State |
| :-: | :--- | :--- |
| 1 | wrong behaviour | done |
| 2 | the receiver rule of 2.5 and 4.5 | done; the tree may keep listing `$cslf` |
| 3 | constructors and construction | done except static attributes |
| 4 | remaining spellings of Section 2; `$overload`, `@struct`, `@fn`, `@cls` modification; parameter packs | declaration spellings, `@struct`, `@fn` and `$overload` done; the rest open |
