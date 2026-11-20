# Language level 8: traits, methods and closures (features `F8.01` traits, `F8.02` traitbounds, `F8.03` closures)

Source: `docs/conventions/oop-and-meta-programming.md` section 10.3 (traits and impls), `docs/conventions/struct,classes-and-functions.md` (functions, `$lambda`), `docs/std/core/std-concepts-and-traits-library.md`, `std-functional-dataclasses-library.md`. This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and features: `--lang 8` or `$lang: 8;`; `--feat F8.01,F8.02,F8.03` (names `traits traitbounds closures`, bits 50 to 52). `traitbounds` acts together with `generics`; method calls need the overload feature of level 2. Below level 8 and with a feature off nothing changes (`$trait` and `$impl` are then unknown `$`-keywords, `[T: Trait]` is `generic.constraint`, `|` is the binary operator).

## 1. Traits and impls (`F8.01`, lowered by the part `trait_expander` before the generic expander)

| Rule | Statement |
| :--- | :--- |
| `trait.decl` | `$trait: Name { $fn:"m"(&Self self, ...) -> R; $fn:"d"(&Self self) -> R { body } }` at the top level. A member is a method signature ended by `;` (required) or with a body (default method). The receiver is the explicit first parameter `Self self` or `&Self self` (the level 2 method rule, owner decision OJ-02). At most 64 traits, 16 methods each. No supertraits, no generic traits, no associated items. Two traits with one name: `trait.duplicate`. |
| `trait.impl` | `$impl: Trait for Type { $fn:"m"(...) {...} ... }` and the inherent form `$impl: Type { ... }`. For a trait the type is one name (a struct, enum or primitive type name: `trait.target`). Every method must have a body, be declared in the trait (`trait.extra`) and have the signature of the declaration with `Self` replaced by the type, parameter names included (`trait.signature`); every method without a default must be defined (`trait.missing`, at the `$impl`); a second impl of one trait for one type is `trait.duplicate_impl`; an unknown trait is `trait.unknown`. |
| `trait.lower` | An impl becomes ordinary top level functions in its place: the methods of the block with `Self` replaced by the type tokens, then the default methods that the block does not define, in the order of the trait. The `$trait` declarations are removed. The functions are overloads by their first parameter (level 2), so `x.m(args)` is the static call of the impl of the type of `x`; there is no run-time dispatch. |
| `trait.bound` | `[T: Trait]` and `[T: A + B]` (up to three traits) on a function or struct template (feature `traitbounds`): the trait must exist (`trait.unknown`) and every instance request must name, for `T`, one type name with an impl of each bound trait, else `trait.bound` at the use. Bounds are checked at instantiation only; the template body is not checked before. Constant parameters take no bound. |

## 2. Closures (`F8.03`, part `closure_expander` after the generic expander)

| Rule | Statement |
| :--- | :--- |
| `clo.type` | `fn(A, B) -> R` (also `fn() -> R`, `-> void`) is a type. It is the generated struct `fn__<words>` `{ $fn(ptr, A, B) -> R code; ptr env; }` (words: identifiers as written, `(` `o`, `)` `c`, `->` `to`, `,` `and`; one struct per distinct type, cut and hashed beyond 44 bytes). It differs from the pointer type `$fn(T) -> R` of level 1c, which is unchanged. |
| `clo.expr` | `\|A a, B b\| -> R body` and `\|\| -> R body` in an expression start position (after `(`, `,`, `<-`, `$ret`, `[`): the parameters are typed, the result type is required (`closure.result`), the body is one expression that ends at a `,`, `)`, `]`, `}` or `;` of depth 0. A closure inside a closure body is `closure.nested`; one outside a function body `closure.place`. |
| `clo.capture` | The body captures by reference every identifier that is not a parameter of the closure and names a parameter or a `$var: Type name` / `$for` variable of the enclosing function; a local declared by `$var: x <- e;` has no recorded type and cannot be captured (`closure.capture`). Before the statement that contains the closure the pass declares `closure_env__N closure_var__N` (fields `&T name`), stores `&name` in every field, declares `fn__X closure_val__N` and sets `code` and `env`; the closure is replaced by `closure_val__N`. The generated function `closure_body__N(ptr closure_raw, params)` reads a captured name as `(*closure_self.name)` and returns `body` (a `-> void` closure runs it as a statement, so `\|int64 v\| -> void acc <- v` assigns a captured variable). Both generated declarations follow the main stream in order of creation, then the structs of the closure types. |
| `clo.call` | `f(args)` where `f` is a parameter or `$var: fn(...) -> R f` variable (also a captured one) is `f.code(f.env, args)`. A closure value is a struct passed by value; its environment lives in the frame of the function that built it, so a closure must not escape (it is not checked: follow-up). |
| `clo.generic` | Closure types are ordinary tokens to the generic expander: `$fn:"m"[T, U](fn(T) -> U f, T x)`; explicit `m[int64, int64](\|...\| ..., 1)`; inference from a closure variable or parameter of a closure type (a closure expression as an argument has no inferable type: `generic.infer`). |
| `clo.limits` | 256 closure types, 1024 closures, 32 captured variables and 16 parameters per closure, 512 typed locals per function: `closure.limit`. |

## 3. Diagnostics

Tag `ERR_BOOT_001`; rows in `ladder_messages_j.table`: `trait.syntax trait.duplicate trait.unknown trait.target trait.missing trait.extra trait.signature trait.duplicate_impl trait.bound trait.limit closure.syntax closure.result closure.capture closure.nested closure.place closure.limit`. Errors of the lowered program are the messages of the earlier levels (the lowering keeps the lines of the source tokens).

## 4. Code

No byte template: a lowered program is the program that a person would write by hand; the layer proves it with twin programs (identical bytes). A program without `$trait`, `$impl`, closure types and closures is not touched at `--lang 8` (the baseline `unchanged_eight.sh` and the fixed point of `build_chain.sh`).

## 5. Not built (follow-up)

Dynamic dispatch (`dyn Trait`, vtables), supertraits, generic traits `Trait[T]`, blanket and generic impls (`$impl[T: A]: B for T`), associated constants and types, static trait functions (`T::zero()`), impls for generic instances (`Option[int64]`) and for non-name types (`&T`), the receiver-less `$cslf` form of the conventions, `$derive`; bounds on `$impl`, `$where`/`$requires`; escaping closures (heap environments, `$move`), a check that a closure does not outlive its frame, closure values in struct fields called as `s.cb(x)`, nested closures, statement bodies `$lambda(...) : a; b;`, the conventions' spelling `$lambda(x): e` (this level pins `\|T x\| -> R e`, OJ-03), inference of the result type, of closure parameter types and of captured untyped locals, closures as `$fn:"name"` references (`fn` values of named functions), `$match` bindings as captures.
