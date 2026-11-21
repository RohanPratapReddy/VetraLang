# Language level 1b: lexical and syntactic specification

Normative. Level 1b is the second rung of language level 1 (`language_ladder.md`): typed memory. It extends `primitive_language.md` sections 2 and 3 and `level_one_a_grammar.md`; every rule of those documents that is not mentioned here holds unchanged. Semantics (typing, layout, evaluation, lowering) are in `level_one_b_semantics.md`, messages in `level_one_b_diagnostics.md`, open questions in `ladder_owner_decisions_b.md` (identifiers `OB-nn`), the implementation contract in `../parts/ladder/contracts/LADDER_INTERFACES_B.md`. "Level >= 1b" means: effective level 1 and the feature of the construct is on (`lev.feat`). `--lang 1` selects every rung of level 1 that exists, so a compiler that implements this rung turns the features below on by default; a program written for level 1a must therefore keep its meaning (section 7 of the semantics lists the only differences).

Everything marked `PENDING` is a spelling or rule that `docs/conventions` does not define or defines in conflict; the default taken is the row `OB-nn` of the decision table.

## 1. Features

The ids continue the series of level 1a (`F1.01` .. `F1.12`). A feature that is off behaves exactly as level 0 for the constructs it governs (the primitive compiler's message), as in `lev.feat`.

| Id | Name (for `--feat` and for corpus categories) | Feature bit | Construct |
| :--- | :--- | :-: | :--- |
| F1.20 | `pointers` | 13 | typed pointer types `&T` and `&mut T`, address-of `&lvalue`, dereference `*p`, null (`0`) conversion, pointer casts, `+`/`-` with an integer, assignment through `*p` |
| F1.21 | `buffers` | 14 | `$buf[T:N]` with an element type other than `uint8`, the array view of a buffer name (`b[i]`, `b[a:b]`, `b.len`) |
| F1.22 | `arrays` | 15 | `Arr[T:N]`, array locals (zero-initialized, copied by assignment), checked indexing `a[i]`, `a.len`, `a.ptr` |
| F1.23 | `slices` | 16 | `&[T]`, `s.len`, `s.ptr`, checked indexing `s[i]`, checked slicing `x[a:b]` of arrays, slices and buffers, `$slice(p, n)`, slices as parameters, results and locals |
| F1.24 | `strings` | 17 | the type `str` (the slice type of `uint8`), string literals converting to `str`, `s == t` and `s != t` on strings |
| F1.25 | `sizeof` | 18 | `$sizeof(T)`, `$alignof(T)` (also inside constant expressions) |
| F1.26 | `foreach` | 19 | `$for (x in e)` and `$for (&x in e)` over arrays, slices, strings and buffers |

The run-time bounds checks (`rt_trap_bounds`) belong to F1.22 and F1.23 (arrays, buffers, slices, strings): they cannot be switched off separately. The default feature mask of level 1 is bits 1 to 19 (`LV_ALL_FEATURES` = 1048574).

Dependencies (for `--feat`; an id list that names a feature without a feature it depends on is accepted and the construct then fails with the level-0 message): `strings` needs `slices` (the type `str` is a slice type) and `pointers` (its `.ptr` has a typed pointer type); `slices` needs `pointers`; `arrays` needs `pointers`; `buffers` needs `arrays`; `foreach` needs `arrays` for arrays and buffers and `slices` for slices and strings; `sizeof` needs nothing but names the types that the other features add only when they are on. `sized` (F1.04) is needed for the element types `int8 int16 int32 uint16 uint32`; with it off those names are the level-0 `unsupported Language-1 type`.

## 2. New tokens

New token kinds (numbers fixed in `LADDER_INTERFACES_B.md` section 3). At level 0 and with the feature off none is produced. No other lexeme changes: `&`, `*`, `[`, `]`, `:`, `.` and `&&` are the existing tokens `OP_AMP`, `OP_STAR`, `OP_LBRACKET`, `OP_RBRACKET`, `OP_COLON`, `OP_DOT`, `OP_ANDAND`.

| Token | Spelling | Notes |
| :--- | :--- | :--- |
| `KW_SIZEOF` | `$sizeof` | `$`-keyword, lowercase only, found in the extended keyword table; feature `sizeof` |
| `KW_ALIGNOF` | `$alignof` | same table; feature `sizeof` |
| `KW_SLICE` | `$slice` | same table; feature `slices` |

The words `Arr`, `str` and `mut` are ordinary identifiers (they are not keywords and not tokens of their own): `Arr` and `str` are recognised as type names by the type parser, `mut` is recognised only directly after `&` in a type. A local, parameter or field may still be named `Arr`, `str`, `mut`, `len` or `ptr` (they are looked up as variables first in expression position, as the six level-0 type names are). A struct, buffer, function or constant may not be named `Arr` or `str` while the feature of the type is on (`name is a reserved type name`, the level-0 message of `chg.typenames`, `OB-20`).

Dump format (`--dump-tokens` at level >= 1b): `KW_SIZEOF <line>`, `KW_ALIGNOF <line>`, `KW_SLICE <line>`; nothing else changes.

## 3. Lexical rules

| Rule | Statement |
| :--- | :--- |
| `lex2.keywords` | `$sizeof`, `$alignof`, `$slice` are keywords at level >= 1b when their feature is on; otherwise they are the level-0 `unknown $-keyword`. |
| `lex2.andand` | In a **type** position the token `&&` is read as two `&` (a pointer to a pointer: `&&int32`, `&&mut int32`); in an expression position it is the logical operator as before and a prefix `&&` is not an address-of (`expected an expression`, as at level 0). |
| `lex2.mut` | The identifier `mut` directly after `&` in a type position is the mutability marker and is skipped (`&mut T` is the type `&T`, `OB-15`). In every other position `mut` is an identifier. |
| `lex2.amp` | `&` and `*` are prefix operators when an operand is expected (start of an expression, after another operator, after `(`, `,`, `[`, `<-`, `$ret`, `in`) and binary operators otherwise: `a & b`, `a * b`, `a & *p`, `a * *p`. |
| `lex2.colon` | In a subscript `[ ... ]` a `:` that is not inside parentheses separates the bounds of a slice. |

## 4. Grammar (EBNF over the tokens; additions to `level_one_a_grammar.md` section 4)

```ebnf
type           = "&" [ ident(mut) ] type                 (* typed pointer; "&&T" is two "&" (lex2.andand) *)
               | "&" [ ident(mut) ] "[" type "]"         (* slice: { ptr, len } *)
               | "Arr" "[" type ":" cexpr "]"            (* fixed array; N >= 1 *)
               | "str"                                   (* the slice type &[uint8]; not a distinct type *)
               | IDENT ;                                 (* the scalar names of levels 0 and 1a, a struct name *)

buf_decl       = "$buf" "[" type ":" cexpr "]" IDENT ";" ;   (* element type: a scalar, pointer, slice or array type; uint8 is the level-0 form *)
var_stmt       = "$var" ":" type IDENT [ "<-" expr ] ";" ;   (* the initializer is optional for Arr, slice and str types only *)
param          = type IDENT ;                                (* Arr is rejected: array.value *)

unary          = ( "-" | "!" | "~" | "&" | "*" ) unary | postfix ;
postfix        = primary { "[" subscript "]" | "." member } ;
subscript      = expr | [ expr ] ":" [ expr ] ;              (* index, or slice bounds: s[a:b]  s[:b]  s[a:]  s[:] *)
member         = IDENT ;                                     (* len or ptr; anything else is member.unknown *)
primary       += "$sizeof" "(" type ")" | "$alignof" "(" type ")" | "$slice" "(" expr "," expr ")" ;
operand        = cast ;   cast = unary { "as" type } ;       (* level 1a: -a as T is (-a) as T; *a as T is (*a) as T *)

statement     += store_stmt | foreach_stmt ;
store_stmt     = unary ( "<-" | assop ) expr ";" ;           (* level 1b: the target is "*" unary or postfix with a subscript *)
foreach_stmt   = "$for" "(" [ "&" ] IDENT "in" expr ")" block ;   (* the collection form of the level-1a for statement *)

cexpr         += "$sizeof" "(" type ")" | "$alignof" "(" type ")" ;   (* constant operands *)
```

Notes:

1. **Postfix binds tighter than prefix and than `as`.** `*a[i]` is `*(a[i])`, `&a[i]` is `&(a[i])`, `-s.len` is `-(s.len)`, `a[i] as uint8` casts the element. A postfix chain may continue after any primary, also a parenthesized one: `(*out)[i]`, `f(x)[1]`, `s[a:b][0]`, `s[1:].len`.
2. **A statement is an assignment when its leading expression is an assignable node.** At level 0 and 1a the assignable forms are `IDENT <-` and `IDENT . IDENT <-` (struct field). Level 1b adds, to the statement dispatch of `gram.stmt.dispatch`: a statement that begins with `*`, or that begins with an identifier and continues with `[`, is parsed as an expression and, when the next token is `<-` or an assignment operator, the expression must be a dereference `*u` or an index `base[i]` (otherwise the level-0 message `the left side of <- must be a variable or a struct field`). `a[i].len <- 1` and `s.len <- 1` are `member.assign`.
3. **`.member` applies only to a slice, array or string value** (a variable, a buffer name, an index or slice result, a dereference, a call result). On any other value the `.` is left unconsumed, which gives the level-0 `expected ';'` for `a.next.v`. `IDENT . IDENT` where the first name is a struct variable stays the level-0 field read.
4. **Array literals do not exist at this rung** (`[a, b]`, `[v; N]` are the level-0 `expected an expression`); an array is created zero-filled by `$var: Arr[T:N] a;` and filled by assignments (`OB-11`).
5. **`$for (x in e)` versus `$for (i in a..b)`**: after `in` the expression is parsed; when the next token is `..` or `..=` the statement is the range loop of level 1a, otherwise it is the collection loop of this rung (also with `&`: `$for (&x in a..b)` is `expected ')'`).
6. **Types inside expressions**: only `$sizeof(`, `$alignof(` and `as` take a type. `x as Arr[int32:4]`, `x as &[uint8]` and `x as str` parse and are `cast.invalid` (a cast never produces a fat value or an array).
7. **Declarations in function bodies** keep their level-0 rule (`declarations are not allowed inside a function body`); `$buf` stays top level only.
8. `$var: Arr[int32:4] a;` is the only form of a `$var` without initializer; `$var: int64 x;` stays `expected '<-'`; `$var: &int32 p;` is `expected '<-'` (a pointer is initialized explicitly: `<- 0`).

## 5. Limits

| Limit | Value | Message |
| :--- | :--- | :--- |
| Array length `N` | at least 1 and at most 4294967295 elements; `N * sizeof(T)` at most 4294967295 bytes | `array.length.zero`, `array.size` |
| Array in a function frame | at most 65536 bytes per array (`ARRAY_FRAME_MAX`) | `array.frame` |
| `$buf[T:N]` | `N * sizeof(T)` obeys the level-0 buffer rules (at least 1 byte, every buffer end below 4 GiB) | the level-0 messages `buffer size must be at least 1`, `total $buf size exceeds 4 GiB` |
| Type table | 65536 distinct pointer, slice and array types per compilation (`MT_TYPE_MAX`) | the region message `type table full` (tag 2) |
| Type nesting | the combined nesting counter of 2000 units (each `&`, `&[`, `Arr[` level counts one) | `nesting too deep` (tag 2) |
| Parameters and arguments | 255, a slice or string counts one parameter (two argument slots); arrays cannot be parameters | `params.many`, `args.many` |
| Loops | `$for (x in e)` shares the loop depth counter of 64 with `$while`, `$loop` and the range `$for` | `loops nested deeper than 64 levels` |
| Frame slots | a slice or string local takes 2 slots, an array local `ceil(bytes / 8)`, a `$for` collection loop 4 (variable and three hidden); the level-0 frame limit applies | `function frame too large` |

## 6. Pinned spellings of level 1b (the table of `language_ladder.md` section 6 continued; a change is a one-line edit here and in the semantics)

| Construct | Pinned spelling | Convention status |
| :--- | :--- | :--- |
| typed pointer | `&T`, tolerated `&mut T` | `&T` defined (borrow model); `&mut` tolerated, borrows are not checked (`OB-15`) |
| fixed array | `Arr[T:N]` | defined (`datatypes,buffers,registers-and-containers.md` section 6); a declaration is written `$var: Arr[T:N] a;` (the conventions also show `Arr[T:N] a;` and `$var: Arr[T:N] a <- [..]`); multi-dimensional `Arr[T:d0, d1]`, `$arr` not provided |
| slice | `&[T]` | defined (borrowed sub-slice) |
| string | `str` | defined as a name; the conventions describe an owning length-prefixed string in one place and a borrowed `&str` view in another; the slice reading is pinned (`OB-02`) |
| index and slice | `a[i]` and `a[lo:hi]` (either bound may be omitted) | the conventions show `s[0:4]` for strings and `a[i..j]`, `a[i..=j]`, `a[..]` for arrays, in conflict (`OB-01`); the colon form is pinned |
| length and pointer | `s.len`, `s.ptr` | the conventions write `len()`; field spelling pinned (`OB-21`) |
| slice from parts | `$slice(p, n)` | not defined by the conventions, PENDING (`OB-22`) |
| size and alignment | `$sizeof(T)`, `$alignof(T)` | defined with the sigil (`containers-and-constants.md`) |
| collection loop | `$for (x in e)`, `$for (&x in e)` | the conventions show `for (x in xs) { *x }` (x is a reference) and `for item in samples`; the copy form with an explicit `&x` for references is pinned (`OB-14`) |
| address-of, dereference | prefix `&` and `*` | defined |
| runtime trap text | `vetra: runtime trap (bounds)` | the conventions say `$panic` (`E0401` when statically provable); the trap text of the primitive compiler's family is pinned (`OB-19`) |

## 7. Names reserved by this rung

`str` and `Arr` join the names that no struct, buffer, function or constant may take (while the feature of the type is on); `$sizeof`, `$alignof`, `$slice` are new keywords. Nothing else of level 1a changes meaning (`level_one_b_semantics.md` section 13).
