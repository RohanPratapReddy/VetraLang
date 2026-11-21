# Language level 2: lexical and syntactic specification

Normative. Level 2 is the language level above the three rungs of level 1 (`language_ladder.md`): sum types. It extends `primitive_language.md` sections 2 and 3 and `level_one_a_grammar.md`, `level_one_b_grammar.md`, `level_one_c_grammar.md`; every rule of those documents that is not mentioned here holds unchanged. Semantics (typing, layout, evaluation, lowering) are in `level_two_semantics.md`, messages in `level_two_diagnostics.md`, open questions in `ladder_owner_decisions_d.md` (identifiers `OS-nn`), the implementation contract in `../parts/ladder/contracts/LADDER_INTERFACES_D.md`. "Level >= 2" means: effective level 2 and the feature of the construct is on (`lev.feat`). Level 2 is selected by `--lang 2` or by the pragma `$lang: 2;`; **`--lang 1` never turns a feature of this document on**, so every program, option set and output of level 1 is unchanged (section 8 of the semantics lists the only differences, all of them at level 2).

Everything marked `PENDING` is a spelling or rule that `docs/conventions` does not define or defines in conflict; the default taken is the row `OS-nn` of the decision table.

## 1. Features

The ids start a new series (`F2.01` .. `F2.07`); `F2.08` is not a feature (it names the set of patterns that are deliberately rejected, section 7). A feature that is off behaves exactly as level 1 for the constructs it governs, as in `lev.feat`.

| Id | Name (for `--feat` and for corpus categories) | Feature bit | Construct |
| :--- | :--- | :-: | :--- |
| F2.01 | `payloadenums` | 25 | `$enum` variants that carry a payload: tuple form `V(T, U)` and named form `V { T f; U g; }`, mixed with unit variants; the tagged union value (an aggregate), by-value copies, parameters, results, fields, arrays, slices, `$static` initialisers, `$sizeof`/`$alignof` |
| F2.02 | `constructors` | 26 | variant construction `E::V(a, b)`, `E::V { f: x }`, `E::V` for a unit variant of a payload enum |
| F2.03 | `matches` | 27 | the statement `$match: e { pat => { ... }, ... }` over payload enums, fieldless enums, integers and `bool`, with variant, literal and `_` patterns and by-value bindings; the keyword `$match`, the tokens `=>` |
| F2.04 | `exhaustiveness` | 28 | the checks of `$match`: every case covered once or a `_` arm, duplicate and unreachable arms |
| F2.05 | `preludes` | 29 | the attribute `@lang("option")` / `@lang("result")` on an enum, which makes its variants visible without the enum name; the token `@` |
| F2.06 | `methods` | 30 | method-call sugar `x.f(a)` meaning `f(x, a)` with the receiver adjustments of section 5 of the semantics |
| F2.07 | `overloads` | 31 | several functions of one name whose first parameter types have distinct heads; resolution by the first argument |

The default feature mask of level 2 becomes bits 1 to 31 (`LV_ALL_FEATURES` = 4294967294). The features of levels 1a to 1c keep their ids and bits (1 to 24); bits 25 to 31 have no effect below level 2 (`lev.feat` of the ladder: a list that names a feature of a higher level than the effective level is accepted and the construct behaves as at the effective level).

Dependencies (an id list that names a feature without a feature it depends on is accepted and the construct then fails with the message of the level below): `payloadenums` needs `structvalues`, `enumerations`, `pointers` and `arrays` (a payload enum is an aggregate of level 1c and a variant is a name of the enum table); `constructors` needs `payloadenums` for payload variants (unit variants of fieldless enums are level 1c) and `enumerations` of level 1c; `matches` needs `enumerations` for enum scrutinees and `casts`-free otherwise (integer and `bool` scrutinees need nothing), and `payloadenums` for payload patterns; `exhaustiveness` needs `matches`; `preludes` needs `payloadenums` and `constructors`; `methods` needs `pointers` for the receiver adjustments and `structvalues` for struct receivers; `overloads` needs nothing (it changes how a second declaration of a name is read).

`--feat` names: `payloadenums constructors matches exhaustiveness preludes methods overloads`. A list that names an id of this series with `--lang 1` or no level is accepted and has no effect.

## 2. New tokens

New token kinds (numbers fixed in `LADDER_INTERFACES_D.md` section 3). At level < 2 and with the feature off none is produced.

| Token | Spelling | Notes |
| :--- | :--- | :--- |
| `KW_MATCH` | `$match` | `$`-keyword, lowercase only, extended keyword table, feature `matches`, minimum level 2 |
| `OP_FATARROW` | `=>` | produced when feature `matches` is on: the two bytes `=` `>` that are not the tail of `==`, `<=`, `>=`, `!=`; the longest-match rule of the scanner applies (`==>` is `==` then `>`) |
| `OP_AT` | `@` | produced when feature `preludes` is on; a single byte; at level < 2 the byte is `invalid character in source` as before |

`_` is an ordinary identifier (no new token); it is special only in pattern position (section 4). `lang` after `@` is an ordinary identifier. Dump format (`--dump-tokens` at level >= 2): `KW_MATCH <line>`, `OP_FATARROW <line>`, `OP_AT <line>`.

## 3. Lexical rules

| Rule | Statement |
| :--- | :--- |
| `lex4.keywords` | `$match` is a keyword at level >= 2 when its feature is on; otherwise it is the level-1 `unknown $-keyword`. |
| `lex4.fatarrow` | `=>` is one token when feature `matches` is on; otherwise the bytes are scanned as at level 1 (`=` then `>`, each with its level-1 meaning or error). |
| `lex4.at` | `@` is one token when feature `preludes` is on; otherwise `invalid character in source` (level 0 text). |
| `lex4.underscore` | `_` alone scans as `TK_IDENT` with the text `_`; no rule of the lexer or of the symbol table changes. A local, parameter or field may still be named `_` outside patterns; in a pattern `_` is the wildcard. |

## 4. Grammar (EBNF over the tokens; additions to `level_one_c_grammar.md` section 4)

```ebnf
enum_decl      = "$enum" ":" IDENT [ ":" IDENT(integer type) ] [ attr ]
                 "{" variant { "," variant } [ "," ] "}" ;       (* level 2: the variant has three forms *)
attr           = "@" IDENT(lang) "(" STRING ")" ;                 (* IDENT is the spelling lang; STRING is option or result *)
variant        = IDENT [ ( "=" | "<-" ) cexpr ]                   (* unit variant of level 1c *)
               | IDENT "(" type { "," type } [ "," ] ")"          (* tuple payload *)
               | IDENT "{" field { field } "}" ;                  (* named payload; field as in a struct: [ "$var" ":" ] type IDENT ";" *)

primary       += variant_ctor ;
variant_ctor   = enum_name "::" IDENT [ "(" [ expr { "," expr } [ "," ] ] ")"
                                       | "{" [ field_init { "," field_init } [ "," ] ] "}" ] ;
                 (* enum_name "::" IDENT alone is the enum_const of level 1c; for a prelude variant (section 6) the enum name may be left out *)
field_init     = IDENT ":" expr ;

postfix       += "." IDENT "(" [ expr { "," expr } [ "," ] ] ")" ;  (* method call; resolved by section 5 of the semantics *)

match_stmt     = "$match" ":" expr "{" [ arm { "," arm } [ "," ] ] "}" ;   (* statement only; an empty list is match.empty *)
arm            = pat "=>" block ;                                  (* block = "{" { statement } "}" *)
pat            = "_"
               | variant_path [ "(" bind { "," bind } [ "," ] ")"
                              | "{" fpat { "," fpat } [ "," ] "}" ]
               | int_pat ;
variant_path   = enum_name "::" IDENT | IDENT(prelude variant) ;
bind           = IDENT | "_" ;
fpat           = IDENT [ ":" bind ] | ".." ;                       (* ".." only as the last item, at most once *)
int_pat        = [ "-" ] INT | CHAR | "true" | "false" ;

statement     += match_stmt ;
```

Notes:

1. **`$match` is a statement.** It is accepted where a statement is accepted (function bodies, nested blocks, loop bodies, arm bodies); in an expression position it is `match.position`. An arm body is always a block; the arms are separated by commas (a comma after the last arm is optional); the block of an arm ends the arm (`$match: e { A => { }, B => { } }`). `$match (e) {` without the colon is `expected ':'` (`OS-04`).
2. **Brace constructors in the scrutinee.** Inside the scrutinee expression, outside parentheses and brackets, a name followed by `{` is never a constructor (neither `S { ... }` of level 1c nor `E::V { ... }`): the brace is the opening brace of the match. A scrutinee that needs a brace form is parenthesised: `$match: (E::V { f: 1 }) { ... }`.
3. **Variant forms.** Which of the three forms a variant has is fixed by its declaration: a unit variant has no parentheses and no braces; a tuple variant has parentheses with at least one type; a named variant has braces with at least one field. `V()` and `V {}` in a declaration are `sum.payload.empty`.
4. **A payload enum** is an enum with at least one tuple or named variant. Its variants may not carry `= value` / `<- value` (`sum.variant.value`) and the enum may not have the `: T` underlying suffix (`sum.underlying`). An enum without payload variants is the fieldless enum of level 1c in every respect (its representation, `==`, casts, `$switch`, `$case` labels), whether or not level 2 is selected.
5. **Field types** of a payload are any type except `void` (`void is not a valid field type`): scalars, `&T`, slices, `str`, `Arr`, structs, function pointers, fieldless enums and other payload enums by value, and `&Self` of the enum being declared. A cycle by value is `sum.recursive`.
6. **Construction** `E::V(a, b)` has exactly as many values as the variant has fields, in declaration order; `E::V { f: a, g: b }` sets every field exactly once, in any order, evaluated in source order. A unit variant is written `E::V` only. `E::V` for a **payload** enum is a value of the enum type (a temporary), not an integer; for a fieldless enum it is the integer constant of level 1c.
7. **Patterns.** A variant pattern names a variant of the matched enum; its shape equals the declaration: unit variants have no parentheses, tuple variants bind every position (`_` ignores one), named variants name every field (`f` binds a local named `f`, `f: x` binds `x`, `f: _` ignores) and end with `..` to leave fields unnamed. A pattern of a payload variant written without its payload (`E::V =>` where `V` has fields) is `match.pattern.shape`. Binding names are ordinary identifiers; the bindings of an arm are locals of the arm's block, initialised with copies of the fields (section 7 of the semantics). A literal pattern is an integer literal (optionally negated), a character literal, `true` or `false`; named constants are not patterns.
8. **Rejected forms (feature F2.08).** Guards (`pat if cond`), or-patterns (`p | q`), ranges (`1..5`), nested variant patterns (`E::V(F::W)`), tuple, struct and slice patterns of types other than a variant (`(a, b)`, `S { x }`, `[a, b]`), a bare identifier as a catch-all binding, a named constant, a string or float literal, and `@` bindings are all `match.pattern.unsupported`, reported at the first token that cannot continue a pattern of this grammar.
9. **`@lang`** appears only between the enum header (name and optional `: T`) and the opening brace. `@` anywhere else is `attribute.unsupported`. The marker strings are `"option"` and `"result"`; anything else is `prelude.unknown`.
10. **Method calls** use the existing postfix chain: `a.f(x).g(y)`, `(*p).f(x)`, `s.items[i].f()`. The receiver is the expression to the left of the dot. Field access without parentheses never resolves to a function (`s.f` with no field `f` is `unknown struct field`, unchanged).
11. **Declarations in function bodies** keep their rule: an `$enum` with payloads inside a body is `declarations are not allowed inside a function body`.
12. **Declaring a variable of a payload enum** needs an initialiser (`$var: E e;` is `expected '<-'`, as for a fieldless enum); a struct or array that contains payload enums is zero filled by its own bare declaration, which makes every contained enum the variant numbered 0 with zero payload bytes.

## 5. Limits

| Limit | Value | Message |
| :--- | :--- | :--- |
| Variants of a payload enum | at most 255 | `sum.variants.many` |
| Payload fields of one variant | at most 255 | `sum.payload.many` |
| Size of a payload enum | at most 4294967295 bytes (`OBJECT_MAX`) | `sum.size` (`E1044`) |
| Payload enum in a function frame (variable, temporary, argument copy, result temporary, binding) | at most 65536 bytes each (`ARRAY_FRAME_MAX`) | `sum.frame` |
| Arms of one `$match` | at most 4096 (`MATCH_ARM_MAX`) | `match.arms.many` |
| Enum nesting by value (layout recursion) | the combined nesting counter of 2000 units | `nesting too deep` (tag 2) |
| Bindings of one arm | the 255 fields of one variant | (cannot be exceeded) |
| Overloads of one name | the symbol table ceiling of level 0 | the level-0 capacity message |
| Arguments of a call and parameters | unchanged (255; a method call counts the receiver) | `args.many`, `more than 255 parameters` |

## 6. Pinned spellings of level 2 (the table of `language_ladder.md` section 6 continued; a change is a one-line edit here and in the semantics)

| Construct | Pinned spelling | Convention status |
| :--- | :--- | :--- |
| payload variants | `V(T, U)` and `V { T f; U g; }` next to unit variants | defined (`datatypes,buffers,registers-and-containers.md` 13.5: `Timeout(uint64)`, `InvalidHeader { str field; uint16 code; }`) |
| construction | `E::V(a, b)`, `E::V { f: a }`, `E::V` | `E::V(...)` as the conventions use `Err(ChannelError::Closed)`, qualified; named construction PENDING |
| match | `$match: e { pat => { ... }, ... }` | defined (`conditional,control-and-loops.md` 15.1); arms with blocks only, `OS-05`; the `$match (e)` spelling of two examples is not pinned (`OS-04`) |
| arm arrow | `=>` | defined (`R2-A1-11` settles `=>` over `->`) |
| patterns | `_`, `E::V`, `E::V(a, _)`, `E::V { f, g: h, .. }`, literals | the subset of conventions 15.2 that needs no guards, ranges or nesting; guards, or-patterns, ranges, nesting are PENDING there and not provided here |
| exhaustiveness | every variant once or `_`; integers need `_`; `bool` needs both or `_` | defined (conventions 15.3 items 1 to 5, without interval reasoning, `OS-11`) |
| prelude attribute | `$enum: Name @lang("option") { None, Some(T) }` | PENDING (the conventions do not define `@lang`); placement after the name, `OS-17` |
| method call | `x.f(a)` as `f(x, a)` | defined for classes (`$mtd`); for free functions the ladder text pins the sugar, PENDING (`OS-20`) |
| overload | several `$fn:"f"(...)` with distinct first parameter heads | PENDING (`OS-23`) |

## 7. Names reserved by this level

`$match` becomes a keyword and `=>`, `@` tokens. Enum names stay global names; variants stay inside their enum (`Name::V`) except the variants of a prelude enum (`None Some` or `Ok Err`), which become global names of kind variant and so cannot be declared again as functions, structs, buffers, constants, statics or enums (the level-0 clash message of the later declaration, for example `function name is already declared as something else`). Function names may now repeat (section 5 of the semantics) subject to the overload rules. Nothing else is reserved.

## 8. Deliberately rejected at level 2 (set F2.08)

These are accepted by nobody and always raise the message shown, so that a program written against a later level fails with a stable text:

| Construct | Message |
| :--- | :--- |
| a guard, an or-pattern, a range, a nested, tuple, struct, slice, string or float pattern, a binding pattern, a named constant as a pattern | `match.pattern.unsupported` |
| `$match` as an expression (`$var: x <- $match: ...`, `$ret $match ...`) | `match.position` |
| `$match` over a struct, array, slice, string, pointer (other than `&Enum`), function pointer | `match.scrutinee` |
| `$switch` over a payload enum | `sum.switch` |
| `e as T` and `x as Payload`, `==`, `!=`, `<` and the other operators, a payload enum in a condition | `invalid cast`, `sum.operand` |
| associated functions `Enum::f(...)`, field access `e.0` or `e.f` on an enum, `$impl` | the level-1c messages (`unknown enum variant`, `field access on a value that is not a struct`) |
