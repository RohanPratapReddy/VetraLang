# Language level 1c: lexical and syntactic specification

Normative. Level 1c is the third rung of language level 1 (`language_ladder.md`): aggregates. It extends `primitive_language.md` sections 2 and 3, `level_one_a_grammar.md` and `level_one_b_grammar.md`; every rule of those documents that is not mentioned here holds unchanged. Semantics (typing, layout, calling convention, evaluation, lowering) are in `level_one_c_semantics.md`, messages in `level_one_c_diagnostics.md`, open questions in `ladder_owner_decisions_c.md` (identifiers `OC-nn`), the implementation contract in `../parts/ladder/contracts/LADDER_INTERFACES_C.md`. "Level >= 1c" means: effective level 1 and the feature of the construct is on (`lev.feat`). `--lang 1` selects every rung of level 1 that exists, so a compiler that implements this rung turns the features below on by default. **One feature of this rung changes the meaning of programs that were valid before it: `structvalues` (F1.30) turns a struct from a record pointer into a value.** It is the deliberate change of `language_ladder.md` section 5 (`chg.structvalue`); the rows `OC-01` and section 7 of the semantics say how programs written against the pointer meaning keep compiling (`--feat` without F1.30).

Everything marked `PENDING` is a spelling or rule that `docs/conventions` does not define or defines in conflict; the default taken is the row `OC-nn` of the decision table.

## 1. Features

The ids continue the series of level 1b (`F1.20` .. `F1.26`); `F1.27` .. `F1.29` are not assigned. A feature that is off behaves exactly as level 0 or as the lower rung for the constructs it governs, as in `lev.feat`.

| Id | Name (for `--feat` and for corpus categories) | Feature bit | Construct |
| :--- | :--- | :-: | :--- |
| F1.30 | `structvalues` | 20 | structs as value types with natural layout: copy by assignment, by-value parameters and results, nesting, field chains `a.b.c`, `&S`, `Arr[S:N]`, `&[S]`, `$buf[S:N]`, arrays, slices and strings as fields, arrays passed and returned by value, bare `$var: S s;` (zero filled) |
| F1.31 | `aggregateliterals` | 21 | struct literals `S { f: e, ... }`, array literals `[a, b]` and `[v; N]` |
| F1.32 | `staticdata` | 22 | `$static: T name [<- constant];` globals, zero or constant initialised, with the start-up initialisation hook |
| F1.33 | `functionpointers` | 23 | the type `$fn(T, ...) -> R`, function values `&name`, indirect calls through any value of that type |
| F1.34 | `enumerations` | 24 | `$enum: Name [: T] { A, B = 5, ... }`, `Name::A`, enum typed values, `$switch` over enums |

The default feature mask of level 1 becomes bits 1 to 24 (`LV_ALL_FEATURES` = 33554430).

Dependencies (an id list that names a feature without a feature it depends on is accepted and the construct then fails with the message of the lower level): `aggregateliterals` needs `structvalues` for struct literals and `arrays` for array literals; `staticdata` needs `structvalues` for a struct typed static, `aggregateliterals` for an aggregate initializer, `functionpointers` and `enumerations` for initializers of those types, `strings` for a `str` initializer; `functionpointers` needs `pointers` for `&name` (the prefix `&` is parsed by the pointer feature) and the parameter type table of `sized` for sized parameter types; `enumerations` needs `casts` for `as` and `switch` for `$switch`; `structvalues` needs `pointers` and `arrays`.

## 2. New tokens

New token kinds (numbers fixed in `LADDER_INTERFACES_C.md` section 3). At level 0 and with the feature off none is produced.

| Token | Spelling | Notes |
| :--- | :--- | :--- |
| `KW_STATIC` | `$static` | `$`-keyword, lowercase only, extended keyword table, feature `staticdata` |
| `KW_ENUM` | `$enum` | same table, feature `enumerations` |
| `OP_SCOPE` | `::` | produced only when feature `enumerations` is on and the lexer is not reading an import path; two adjacent colons. `Arr[T:N]` and `$case` labels are unaffected (a single colon). A `:` followed by `:` anywhere else at level >= 1c is this token, which no other construct accepts |

`$fn` (existing keyword `KW_FN`), `->` (`OP_ARROW`), `{`, `}`, `;`, `,` and `&` are the existing tokens. Struct, enum and variant names are ordinary identifiers. Dump format (`--dump-tokens` at level >= 1c): `KW_STATIC <line>`, `KW_ENUM <line>`, `OP_SCOPE <line>`.

## 3. Lexical rules

| Rule | Statement |
| :--- | :--- |
| `lex3.keywords` | `$static` and `$enum` are keywords at level >= 1c when their feature is on; otherwise they are the level-0 `unknown $-keyword`. |
| `lex3.scope` | `::` is one token when feature `enumerations` is on (outside import paths); otherwise two `OP_COLON` tokens, as before. |
| `lex3.fn` | `$fn` directly followed by `(` in a **type** position starts a function pointer type; in a declaration position it is the function declaration of level 0 (the positions are disjoint: types appear only after `$var:`, `$static:`, `$buf[`, `Arr[`, `&`, `&[`, `as`, `$sizeof(`, a parameter or field start, and inside `$fn(` itself). |

## 4. Grammar (EBNF over the tokens; additions to `level_one_b_grammar.md` section 4)

```ebnf
type          += fn_type | IDENT ;                         (* IDENT may now also name an enum *)
fn_type        = "$fn" "(" [ type { "," type } [ "," ] ] ")" [ "->" type ] ;   (* no result: void *)

struct_decl    = "$struct" ":" IDENT "{" field { field } "}" ;   (* level 1c: at least one field *)
field          = [ "$var" ":" ] type IDENT ";" ;           (* any type except void: scalar, &T, slice, str, Arr, struct, $fn type, enum *)

enum_decl      = "$enum" ":" IDENT [ ":" IDENT(integer type) ]
                 "{" variant { "," variant } [ "," ] "}" ;
variant        = IDENT [ ( "=" | "<-" ) cexpr ] ;

static_decl    = "$static" ":" type IDENT [ "<-" init ] ";" ;   (* top level only *)
init           = cexpr | string_lit | "&" IDENT | enum_const | struct_lit_c | array_lit_c ;   (* constant initializers, section 6 of the semantics *)

declaration   += enum_decl | static_decl ;

primary       += struct_lit | array_lit | enum_const | fn_value ;
struct_lit     = IDENT "{" [ field_init { "," field_init } [ "," ] ] "}" ;   (* IDENT names a struct *)
field_init     = IDENT ":" expr ;
array_lit      = "[" expr { "," expr } [ "," ] "]" | "[" expr ";" cexpr "]" ;
enum_const     = IDENT "::" IDENT ;
fn_value       = "&" IDENT ;                                (* IDENT names a function *)
postfix       += "(" [ expr { "," expr } ] ")" | "." member ;   (* call of a function pointer value; field of a struct value *)
member         = IDENT ;                                    (* len and ptr of slices and arrays; the field names of a struct *)

case_label    += enum_const ;                               (* $case Color::Red: *)
cexpr         += enum_const ;                               (* in $const, array lengths, buffer sizes and case labels *)
```

Notes:

1. **Postfix `.` after a struct value or `&S`.** `a.b.c`, `p.f` (through `&S`, one dereference), `f(x).g`, `a[i].f`, `(*p).f`, `s.arr[i]`, `s.name.len` are all postfix chains; the level-0 forms `IDENT . IDENT` and `IDENT . IDENT <-` are the first two links of such a chain when F1.30 is on. With F1.30 off the level-0 rule holds (`a.next.v` is `expected ';'`).
2. **Assignment targets.** With F1.30 on a statement is a store when its leading expression is a variable, a field chain, an index, a dereference; `a.b.c <- e;`, `a[i].f <- e;`, `p.f <- e;`, `s <- t;` (whole struct), `a[i] <- s;` and `s.arr <- other;` are accepted, `f(x).g <- e;` is `the left side of <- must be a variable or a struct field`.
3. **`IDENT {` is a struct literal only when IDENT names a struct** and feature `aggregateliterals` is on; every other `IDENT {` leaves the brace to the surrounding statement (conditions are parenthesised, so a brace never follows an expression directly: `$if (a < b) {` is unchanged).
4. **Array literals take their element type from the site that converts them** (initializer, assignment, `$ret`, argument, field initializer, static initializer). A literal that meets no such site is `literal.array.context` (`$var: x <- [1, 2];`, `[1, 2][0]`).
5. **`[v; N]`** evaluates `v` once and fills `N` elements; `N` is a constant expression of at least 1; the element type must be a scalar (including pointers, enums and function pointers); the separator is a semicolon, so `[a, b]` and `[v; N]` never overlap.
6. **Calls through a value.** `f(args)` where `f` is a variable, parameter or field of function pointer type, `t[i](args)`, `s.cb(args)`, `(*pp)(args)`, `make()(args)`. A function name directly followed by `(` is the direct call of level 0; a function name not followed by `(` is still `a function name is not a value (call it with arguments)`; only `&name` makes a value.
7. **`&name` for a function** is the function value; `&name` for a variable is the address-of of level 1b. A name that is both cannot exist (one global name space).
8. **Enum names** are type names in type positions and `an enum name is not a value` in expression positions; `Name::V` is the only way to write a variant. A variable named like an enum does not hide `Name::V` (the `::` token is unambiguous).
9. **Declarations in function bodies** keep their level-0 rule: `$static` and `$enum` inside a body are `declarations are not allowed inside a function body`.
10. `$var: S s;` (no initializer) is accepted for struct types (zero filled), like arrays and slices in level 1b; `$var: Color c;` stays `expected '<-'`.
11. The attribute `@repr(...)` is not provided at this rung (`OC-04`); natural layout is the only layout of a value struct.

## 5. Limits

| Limit | Value | Message |
| :--- | :--- | :--- |
| Size of a struct | at most 4294967295 bytes (`OBJECT_MAX`) | `struct.size` (`E1044`) |
| Aggregate in a function frame (struct, array, literal temporary, argument copy, result temporary) | at most 65536 bytes each (`ARRAY_FRAME_MAX`); every such object takes `ceil(size / 8)` frame slots for the rest of the function | `struct.frame` (structs), `array.frame` (arrays) |
| Fields of a struct | the symbol table ceiling of level 0 (32768 live symbols for the whole program) and `FIELD_INDEX_MAX` | the level-0 capacity messages |
| Struct nesting by value | bounded by the combined nesting counter of 2000 units | `nesting too deep` (tag 2) |
| Function pointer type | at most 255 parameters; the types are interned in the type table of level 1b (65536 types) | `params.many`, the type table region message |
| Static initializer | at most 65536 stored scalar words (`STATIC_LEAF_MAX`) after flattening aggregates; zero words are not stored | `static.initializer.size` |
| Enum | at least 1 variant; every variant is a symbol of the global table | `enum.empty`; the symbol table message |
| Arguments of a call | 255 arguments; slots counted as in level 1b with one extra slot for the hidden result pointer of an aggregate result | `args.many` |

## 6. Pinned spellings of level 1c (the table of `language_ladder.md` section 6 continued; a change is a one-line edit here and in the semantics)

| Construct | Pinned spelling | Convention status |
| :--- | :--- | :--- |
| struct declaration | `$struct:Name { type field; ... }` (optional `$var:` before a field type) | defined for level 0; the conventions write `$struct: $name <- "Name"{ ... }` and `$struct: Name { $var: T f; }` in different places; the short form of level 0 is pinned |
| struct literal | `Name { f: e, g: e }` | the conventions instantiate with `$struct: "Name"(1, 2)` or named arguments `(x <- 1)`; PENDING (`OC-08`) |
| array literal | `[a, b, c]` and `[v; N]` | the conventions show `[..]` lists; the repeat form is the ladder text; PENDING for `[v; N]` |
| static | `$static: T name <- cexpr;` (mutable, zero or constant initialised, writable data segment) | the conventions write `$static $var: T name <- v;` and call it **immutable**; conflict, PENDING (`OC-05`) |
| function pointer type | `$fn(T, U) -> R` | defined (`struct,classes-and-functions.md` section 3.6: "`$fn(Args...) -> R` is a value type") |
| function value | `&name` | not defined by the conventions, PENDING (`OC-12`) |
| enum | `$enum: Name : T { A = 0, B, C <- 7 }` | defined (`containers-and-constants.md` section 1.3; both `=` and `<-` appear) |
| enum constant | `Name::V` | defined |
| field access through a pointer | `p.f` (automatic dereference, once) | the ladder text; conventions use `.` on references |

## 7. Names reserved by this rung

`$static` and `$enum` become keywords. Enum names, like struct names, are global names that cannot be redeclared. Nothing else is reserved: the variant names live inside their enum (`Name::V`), so `A`, `Red` and similar remain usable as ordinary identifiers.
