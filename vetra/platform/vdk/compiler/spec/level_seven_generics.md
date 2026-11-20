# Language level 7: generics (features `F7.01` generics, `F7.02` genericinfer, `F7.03` constgenerics)

Source: `docs/std/core/std-generics-and-templates-library.md` sections 1 to 3 (parameter syntax, creation), `docs/conventions/oop-and-meta-programming.md` section 10.4 (square brackets), `docs/conventions/constants,notations-and-operators.md` section 13.5. This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and features: `--lang 7` or `$lang: 7;`; `--feat F7.01,F7.02,F7.03` (names `generics genericinfer constgenerics`, bits 47 to 49). `genericinfer` and `constgenerics` act only together with `generics`. Below level 7 and with `generics` off nothing changes: the bracket after a function name is the old parse error.

## 1. Model

Monomorphization, no runtime generics. After the units are merged and before the declarations are parsed, one pass over the token region (part `generic_expander`) cuts the templates out of the stream, replaces every use by the name of an instance and appends the instances as ordinary declarations. The parser, the type rules and the code generator never see a generic. A stream without a template is not touched (the same bytes at every level).

| Rule | Statement |
| :--- | :--- |
| `gen.template` | `$fn:"name"[P, ...](...)`, `$struct: Name[P, ...] {...}` and `$enum: Name[P, ...] {...}` at the top level are templates; a parameter is `T` (a type) or `N: usize` (a constant of an integer type: `int8 .. int64`, `uint8 .. uint64`, `usize`, `isize`; feature `constgenerics`). At most 8 parameters; the names are single use per list. A template is a token range: its body is not checked until an instance exists, and an unused template is never checked. Two templates with one name: `generic.duplicate`. |
| `gen.use` | `Name[args]` for a struct or enum template (in a type, a literal `Name[A] { ... }`, a variant path `Name[A]::Variant(...)` or a pattern) and `name[args](...)` for a function template name the instance; the argument count must equal the parameter count (`generic.arity`; no partial lists, no `_`). An argument is a type (`int64`, `&T`, `&[T]`, `Arr[T:4]`, another instance such as `Option[int64]`) or, for a constant parameter, an integer literal or a name. Arguments are expanded first, so `Pair[Option[int64]]` and `Pair[Option__int64]` are one instance. |
| `gen.infer` | `name(args)` for a function template (feature `genericinfer`): the parameter types are matched against the types of the arguments left to right, structurally; a type parameter takes one whole type, a constant parameter one token (`Arr[int64:N]` against `Arr[int64:3]` gives `N = 3`); `Option[T]` against `Option[int64]` matches the arguments of that instance. An integer literal for a bare `T` is flexible: it takes the type another argument gave, else `int64`. The type of an argument is known for: integer, string, boolean and float literals (`int64`, `str`, `bool`, `float64`), `-` and an integer literal, a name declared in the same function as a parameter or `$var: Type name` (the last declaration wins; blocks are not tracked), `&name`, and any expression that ends in a cast `as T`. Anything else is `generic.infer`; two bindings of one parameter that differ are `generic.conflict`. The expected result type is not used. |
| `gen.mangle` | The name of an instance is the template name, then `__` and the words of each argument (an identifier as written, an integer in decimal, `&` as `ref`, `[` as `of`, `]` as `end`, `:` as `by`, `,` as `and`) joined by `_`, the arguments separated by `__`: `Pair[int64]` is `Pair__int64`, `swap[Option[int64]]` is `swap__Option__int64`. A name longer than 44 bytes is cut at 44 and gets `_` and eight hex digits of the instance key hash (the name of an identifier may not exceed 60 bytes). The names are plain identifiers of the program: a program that declares an identifier with the same spelling gets the existing duplicate diagnostics. |
| `gen.dedup` | The specialization table is keyed by the template and the token sequence (kind and value) of every argument; one instance per key, however it was requested (explicit, inferred, from another instance). |
| `gen.order` | Non-generic declarations keep their order; the instances follow in the order of the first request (a first-in first-out worklist: an instance requested while another is expanded is appended). |
| `gen.self` | Inside a struct or enum template the bare template name (not followed by `[`) is the instance being expanded (`$enum: Chain[T] { End, Link(T, &Chain) }`). Inside a function template a call of itself is an ordinary use. |
| `gen.marker` | The prelude marker `@lang(...)` of an enum template is dropped on its instances (a program has one prelude enum per marker); variants are written `Option[int64]::Some(1)`. |
| `gen.limit` | An instance requested while an instance of depth 64 is expanded, more than 2048 instances, nesting of generic arguments beyond 200 and pending calls beyond 64 are `generic.recursion`. |
| `gen.method` | A name after `.` is never replaced. |
| `gen.where` | A diagnostic inside an instance names the line of the template (the tokens keep their lines). |

## 2. Diagnostics

Tag `ERR_BOOT_001`; rows in `ladder_messages_i.table`: `generic.parameters` (malformed list), `generic.constraint` (a bound `[T: Trait]` or a non-integer constant type), `generic.default` (`<-` in a list), `generic.const_off`, `generic.duplicate`, `generic.arity`, `generic.infer`, `generic.conflict`, `generic.recursion`. Errors of the instance body are the messages of the earlier levels.

## 3. Option and Result

Both are ordinary generic enums written by the program: `$enum: Option[T] { None, Some(T) }`, `$enum: Result[T, E] { Ok(T), Err(E) }` (the layout of level 2 payload enums). The tests under `tests/platform/vdk/compiler/ladder_generics/cases` use them with `$match`.

## 4. Code

No byte template: an instance is compiled as the program that a person would write by hand. The layer proves it with twin programs (identical bytes). Byte identity of the earlier levels: a program without a template is not touched at `--lang 7` (the baseline `unchanged_seven.sh` and the fixed point of `build_chain.sh`).

## 5. Not built (follow-up)

Bounds and `$where`/`$requires` (the traits rung), defaults, partial explicit arguments and `_`, method syntax on generic functions, generic `$type` aliases, `$cls`, `$trait`, `$impl`, `$async`, variadics, `$spec`, higher-kinded parameters, lifetimes, inference from field accesses, calls and arithmetic, type recording for `$var: x <- e;`, plain `Some(x)` and `?` on generic enums, an evaluated constant argument (`{N * 2}`), attributes before a template (they stay in the stream and bind to the next declaration), shadowing of a local by a parameter name inside a template body (every identifier equal to a parameter is substituted).
