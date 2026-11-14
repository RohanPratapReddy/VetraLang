# Language level 1a: lexical and syntactic specification

Normative. Extends `primitive_language.md` sections 2 and 3; every rule of those sections that is not mentioned here holds unchanged. Semantics are in `level_one_a_semantics.md`, messages in `level_one_a_diagnostics.md`. "Level >= 1a" means: effective level 1 and the feature of the construct is on (`language_ladder.md` `lev.feat`).

## 1. Features

| Id | Name (for `--feat` and for corpus categories) | Construct |
| :--- | :--- | :--- |
| F1.01 | `level` | `--lang`, pragma `$lang: N;` |
| F1.02 | `imports` | `$import`, `$export` |
| F1.03 | `constants` | `$const`, constant expressions, `$buf` size and `$case` label expressions |
| F1.04 | `sized` | `int8 int16 int32 uint16 uint32 usize isize`, signedness rules, implicit conversion rule |
| F1.05 | `casts` | `e as T` |
| F1.06 | `literals` | character, byte and c-string literals, integer suffixes, `\u{...}` in strings, `..` and `..=` tokens |
| F1.07 | `assignops` | compound assignment |
| F1.08 | `inference` | `$var: x <- e;` |
| F1.09 | `loops` | `$loop`, `$for` |
| F1.10 | `switch` | `$switch` |
| F1.11 | `manyparams` | more than 6 parameters and arguments |
| F1.12 | `traps` | `$panic`, `$assert`, `$unreachable` |

Dependencies between features (for `--feat`): `constants` needs `casts` for `as` inside a constant expression only when `casts` is on; `switch` and `loops` need `constants` for labels and nothing else; `literals` adds the tokens `..`/`..=` used by `loops` and `switch` (switching `literals` off turns those into the level-0 error). An id list that names a feature without a feature it depends on is accepted; the construct then fails with the level-0 message.

## 2. New tokens

New token kinds (numbers are fixed in `LADDER_INTERFACES.md` section 3). At level 0 none is ever produced.

| Token | Spelling | Notes |
| :--- | :--- | :--- |
| `KW_LANG KW_IMPORT KW_EXPORT KW_ALL KW_CONST KW_LOOP KW_FOR KW_SWITCH KW_CASE KW_PANIC KW_ASSERT KW_UNREACHABLE` | `$lang $import $export $all $const $loop $for $switch $case $panic $assert $unreachable` | `$`-keywords, lowercase only, one lexeme each, found in the keyword table (`lex.keyword.set` extended) |
| `KW_AS KW_IN` | `as in` | bare words, keywords only at level >= 1a |
| `OP_DOTDOT OP_DOTDOTEQ` | `..` `..=` | longest match; a single `.` stays `OP_DOT`; `0..10` is `INT .. INT` |
| `OP_PLUSEQ OP_MINUSEQ OP_STAREQ OP_FLOORDIVEQ OP_PERCENTEQ OP_AMPEQ OP_PIPEEQ OP_CARETEQ OP_SHLEQ OP_SHREQ` | `+= -= *= //= %= &= \|= ^= <&s= >&s=` | longest match: `<&s=` before `<&s`, `//=` before `//`, `->` and `<-` unchanged. `a <&s= b` and `a <&sb` keep the three-byte test of `lex.op.shift` |
| `CHAR` | `'x'` | value = code point; flexible integer literal |
| `BYTESTR` `CSTR` | `b"..."` `c"..."` | decoded bytes in the string region like `STR` |
| `PATH` | text after `$import :` up to `;` | see 4 |
| `INT` | `123u8` | the INT token gains a suffix code (bits 24..31 of word 0); no suffix = code 0 |

Dump format (`--dump-tokens` at level >= 1a): `INT <line> <decimal>` unchanged, with ` <suffix>` appended when a suffix is present (`INT 3 255 u8`); `CHAR <line> <decimal code point>`; `BYTESTR <line> <length> "<escaped>"` and `CSTR <line> <length> "<escaped>"` as `STR`; `PATH <line> "<text>"`; keywords and operators as `KW_LOOP <line>`, `OP_PLUSEQ <line>`.

## 3. Lexical rules

| Rule | Statement |
| :--- | :--- |
| `lex1.suffix` | Directly after the digits of an integer literal, an identifier-character run that is exactly one of `u8 i8 u16 i16 u32 i32 u64 i64 usize isize` is the suffix. Any other run keeps the level-0 error `malformed integer literal`. Underscores only between digits (`1_000u32`). Prefixes `0x`/`0b` as level 0 (lowercase). A suffixed literal must fit its type: unsigned `0..2^W-1`, signed `0..2^(W-1)-1` (there are no negative literals; `-128i8` is rejected, write `0x80 as int8`), else `lex1.suffix.range`. The type of a suffixed literal is the suffix type (not flexible). |
| `lex1.char` | `'` begins a character literal: `'` item `'` on one line. Item: one source character (a UTF-8 sequence, shortest form, not a surrogate, at most U+10FFFF) or an escape: `\n \t \r \\ \' \" \0 \xHH` (two hex digits, 00..FF, value as is) or `\u{H..H}` (1 to 6 hex digits, a Unicode scalar value). Empty, several characters, newline, end of input, bad escape, bad UTF-8 and a bad `\u` are errors (diagnostics catalogue). The value is the code point; the literal is a flexible integer literal (`TY_LIT`). |
| `lex1.bytes` | `b"..."`: escapes of `lex.string.escape` plus `\xHH` of any value; a raw byte >= 0x80 is an error; `\u{...}` only for values <= 0x7F. The prefix must touch the quote (`b "x"` is an identifier and a string). |
| `lex1.cstr` | `c"..."`: escapes of `lex.string.escape` plus `\u{...}` (UTF-8 encoded); raw bytes >= 0x80 are literal UTF-8; a NUL in the decoded bytes (from `\0`, `\x00` or `\u{0}`) is an error. |
| `lex1.escape` | In plain `"..."` the escape `\u{H..H}` (scalar value, UTF-8 encoded) is added; `\xHH` keeps accepting 00..FF as at level 0 (`OD-15`); `\'` stays invalid in plain strings. |
| `lex1.ident` | An identifier directly followed by `"` is an identifier unless it is exactly `b` or `c`. `b`/`c` as ordinary identifiers followed by a space and a string are unchanged. |
| `lex1.path` | After the token pair `KW_IMPORT OP_COLON` the lexer scans one `PATH` token: all bytes up to the next `;` (not consumed), trimmed of white space; allowed bytes `A-Za-z0-9_./$:` only (anything else: `import.path`). Comments inside are not recognised. An empty path is `import.path`. |

## 4. Grammar (EBNF over the tokens; additions to `primitive_language.md` section 3)

```ebnf
program        = [ pragma ] { declaration } EOF ;               (* pragma is consumed before the lexer; see language_ladder.md lev.pragma *)
pragma         = "$lang" ":" INT ";" ;
declaration   += import | export | const_decl ;
import         = "$import" ":" PATH ";" ;                       (* top level of a unit only *)
export         = "$export" ":" ( "$all" | "{" { any token but unmatched braces } "}" ) ";" ;
const_decl     = "$const" ":" type [ ":" ] IDENT "<-" cexpr ";" ;   (* both T NAME and T:NAME *)
buf_decl       = "$buf" "[" ident(uint8) ":" cexpr "]" IDENT ";" ;  (* the size may be a constant expression *)

type           = IDENT ;   (* adds int8 int16 int32 uint16 uint32 usize isize *)

statement     += var_infer | assign_op | loop_stmt | for_stmt | switch_stmt | panic_stmt | assert_stmt | unreachable_stmt ;
var_infer      = "$var" ":" IDENT "<-" expr ";" ;               (* chosen when the token after the name is "<-" *)
assign_op      = lvalue assop expr ";" ;
lvalue         = IDENT | IDENT "." IDENT ;
assop          = "+=" | "-=" | "*=" | "//=" | "%=" | "&=" | "|=" | "^=" | "<&s=" | ">&s=" ;
loop_stmt      = "$loop" block ;
for_stmt       = "$for" "(" IDENT "in" expr ( ".." | "..=" ) expr ")" block ;
switch_stmt    = "$switch" "(" expr ")" "{" { case_arm } [ else_arm ] "}" ;
case_arm       = "$case" label { "," label } ":" block ;
label          = cexpr [ ".." cexpr ] ;                          (* inclusive range *)
else_arm       = ident(else) ":" block ;                         (* "else" is the identifier else, recognised in this position only *)
panic_stmt     = "$panic" "(" expr ")" ";" ;
assert_stmt    = "$assert" "(" expr "," expr ")" ";" ;
unreachable_stmt = "$unreachable" "(" ")" ";" ;

expr           = binary ;                                        (* levels unchanged *)
operand        = cast ;                                          (* operand of every binary operator *)
cast           = unary { "as" type } ;                                                 (* binds tighter than every binary operator, looser than prefix operators: -a as T is (-a) as T; a * b as T is a * (b as T) *)
primary       += CHAR | BYTESTR | CSTR | IDENT ;                 (* IDENT may name a constant *)

cexpr          = binary over the operands { INT | CHAR | "true" | "false" | IDENT(constant) | "(" cexpr ")" | cexpr "as" type } and the operators of the runtime grammar (unary - ! ~, binary + - * // % & | ^ <&s >&s == != < <= > >= && ||), same precedence and associativity ;
```

Notes: (1) `unary` is the level-0 prefix chain over `primary`; `cast` wraps it: the prefix chain is parsed first, then the `as` suffixes, so `-a as T` is `(-a) as T`. The level-0 climber takes `cast` instead of `unary` as its operand. (2) A statement that begins with an identifier is an assignment when the tokens are `IDENT <-`, `IDENT . IDENT <-` or the same with an `assop`; otherwise an expression statement. (3) `$var: IDENT <-` is the inferred form; `$var: int64 <- 1;` therefore declares a variable named `int64` (level 0 reports `expected identifier` for it). (4) `$import`, `$export`, `$const`, `$lang` inside a function body are `declarations are not allowed inside a function body`; `$case` outside a `$switch` is `case.outside`. (5) `$break` and `$continue` inside a `$switch` arm refer to the innermost enclosing loop; a switch is not a loop. (6) The `else` arm label is the identifier `else`; a level-0 local named `else` stays legal elsewhere. (7) A `$const` is a declaration: top level only, any order, pre-scanned.

## 5. Limits

Identifier 60 bytes; at most 255 parameters per function and 255 arguments per call at level >= 1a (6 at level 0, level-0 messages); loop depth 64; nesting counter 2000; import path 1024 bytes; unit nesting 64; 4096 units; 16 `--root` entries; `$switch`: no limit on arms or labels besides the code and patch capacities.
