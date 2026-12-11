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
| 4.1 | `$idep`, `$iht` inheritance selection inside `if $pcls` | built and tested, together with the descriptor rows, the budget keywords and the ladder (`lang/cls_*`, `lang/class_inherit_*`); see row 4.1.1-4.1.3 below |
| 4.1.1-4.1.3 | inheritance descriptor parameters `$depth`, `$degrade`, `$reach`, `$state`, `$share`, `$dispatch`; `$idep:max`/`$idep:mode`/`$idep:unbounded`; the `L0..L7` ladder | **built** in `bytecode/compiler.vtra` and `common/base.vtra`: the descriptor rows are parsed into a 128-byte record per member, the ladder is computed by `member_effective`, and every rule of [`../conventions/inheritance-and-composition.md`](../conventions/inheritance-and-composition.md) Section 2.6 / 3 / 4 is enforced as `ERR_OOP_022`..`ERR_OOP_030` (`E11218`..`E11226`). `$idep:mode <- "flatten"` is the rewrite of `R3-INH-03`: a class at `budget + 1` and deeper carries `parent` at offset 0 (`sizeof` and every own-field offset byte-identical), `cls_derives`/`cls_root`/`cls_is_poly` stop at the cut, inherited fields and methods route through the embedded chain, `$super`/`$super.$init` go through offset 0, a `$virtual` member of the subtree gets its `_vh_<name>` field, and `$ins`/`dyn`/`$sealed`/`$abstract` across the boundary refuse with `ERR_OOP_027`. Covered by `lang/cls_comptime_ladder`, `lang/cls_runtime_guard`, `lang/err_oop_022_*`..`err_oop_030_abstract_call`, `lang/cls_flatten_layout`, `lang/cls_flatten_parent_field`, `lang/cls_flatten_super`, `lang/cls_flatten_hook`, `lang/err_oop_027_flatten*` |
| 8.3 (inheritance doc), 2.4 (struct doc) | `@repr(soa)`: the split layout of `Arr[P:N]`, column views, gather and scatter | **built**: the attribute is accepted on a `$struct` and refused on `$cls`/`$enum`/a generic struct, with `packed`/`C`/`@align`, and on a struct with internal padding; column `k` of `Arr[P:N]` is a zero-copy `Arr[FieldType:N]` view at `sum_{j<k} sizeof(field_j) * N`, `a[i]` gathers and `a[i] <- p` scatters, `for (p in a)` gathers per iteration, and `a[i].x <- v` refuses with the `a.x[i] <- v` fix-it. `sizeof` of the struct and of the array are unchanged. The VBF struct entry states layout 4 (`VC_LSOA`); covered by `lang/struct_repr_soa`, `lang/struct_repr_soa_gather`, `lang/err_repr_soa_class`, `lang/err_repr_soa_generic`, `lang/err_repr_soa_padding`, `lang/err_repr_soa_index`, `lang/err_repr_soa_field_write`, and the layout row of `tests/vetrac/compl/dcvbf_check.py` |
| 5.1, 5.2 (inheritance doc) | `$compose: [Data]`, `$compose: [Data <- "alias"]`, `$delegate: member -> $mtd: "a", "b"` | **built**: a composed field is embedded by value with the `snake_case` attribute name (or the alias), `$pub` fields and `$impl` methods are promoted into the composing class, collisions are `ERR_OOP_029`, and `$delegate` generates a forwarding method with static dispatch after checking the member set. Covered by `lang/cls_compose` and `lang/cls_delegate` |
| 4.1.4 (inheritance doc) | `$sealed ... $permits`, `$final`, `$abstract` methods, bodyless dispatch | **built**: a bodyless method gets a trapping body (`ERR_OOP_030` at run time, exit `101`) and a vtable slot, `$final` forbids an override at any level, `$sealed` admits only the permitted children (`ERR_OOP_026`). Covered by `lang/cls_sealed_permits`, `lang/err_oop_025_final_override`, `lang/err_oop_026_*`, `lang/err_oop_030_abstract_call` |
| 4.1.5 (inheritance doc) | VBF `CLAS`/`VTBL`/`COMP` sections, TYPS tag `0x0F`, 64-bit `MOD` rows | **built** in `bytecode/dcvbf.vtra`; read back independently by `tests/vetrac/compl/dcvbf_check.py` (183 checks, 0 failures) |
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
| 5 | inheritance end to end: descriptor rows, `$idep` budget, `L0..L7` ladder, degradation, `$sealed`/`$permits`/`$final`/`$abstract`, `$compose`, `$delegate`, the `$lv_of`/`$depth_of`/`$reaches` intrinsics, the `inherit_*` lints, the `flatten` rewrite (`R3-INH-03`), `@repr(soa)` (`R3-INH-06`) and the VBF `CLAS`/`VTBL`/`COMP` sections | done |
