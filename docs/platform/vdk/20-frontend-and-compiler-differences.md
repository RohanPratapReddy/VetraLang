# 20. Front End Versus L1 Compiler: Token and Accept/Reject Differences

Add-only note of the independent checks `tests/platform/vdk/frontend/diff_tokens.sh` and `diff_accept.sh` (2026-11-21). The front end (`platform/vdk/frontend`) implements the language of `docs/conventions`; the L1 compiler (`platform/vdk/compiler`) implements the language levels. They differ where a level does not have a construct yet.

## 20.1 Token differences (level aware)

`tests/platform/vdk/frontend/token_levels.table` lists every front end token that the compiler lexer reads as several tokens at every level (first level `none`), with the compiler spelling of the pieces and the reason. `diff_tokens.sh` compares each file at its own level (`$lang:` pragma and sibling `.flags`) and at level 14; a difference is accepted only through the table, anything else fails the run.

| front end token | compiler | reason |
| :--- | :--- | :--- |
| `**` | `*` `*` | power operator of `constants,notations-and-operators.md`; no compiler level lexes it |
| `<<` `>>` | `<` `<` / `>` `>` | multi-scale comparison (section 3.2); the shifts are `<&s` `>&s` |
| `^^` `++` `--` | two single character tokens | operators of the conventions with no compiler level |
| `===` `!==` | `==` `=` / `!=` `=` | exact identity and difference (section 3.1) |
| `<=>` | `<=` `>` | three-way comparison; the compiler ladder fixes `<=` followed by `>` as two tokens (case `less_equal_followed_by_greater_is_not_an_arrow`) |
| `as`, `in` | `IDENT` below level 1, `KW_AS`, `KW_IN` from level 1 | level keywords |
| float literal | `FLOAT` below level 13, `FLOATBITS` from level 13 | float constants level |
| `true`, `false` | `KW_TRUE`, `KW_FALSE` at every level | the front end now marks them as keywords (token dump kinds 10 and 11, column `fl_tk_kw`); the parser rejects a keyword used as a name (`true()`) |

Front end lexer rules that came out of the comparison and of `constants,notations-and-operators.md` 9.1: `//` is never a comment (it is floor division); `/*` and `*/` are operators; hexadecimal float literals (`0x1.8p1`); `r#name` raw identifiers; `s"..."` string values; a `0x`, `0b` or `0o` without digits is a malformed literal (numeric suffixes such as `ms`, `us`, `j`, `m`, `KB` are accepted without a closed list: owner decision, the conventions name them in several places).

Result on 3,229 files of `tests/platform/vdk/{seed,compiler,frontend}`: 1,866 equal at the level of the file, 37 equal at level 14, 7 equal through listed level differences, 1,319 skipped (the compiler rejects them), 0 unexplained, 0 inconsistent mappings.

## 20.2 Accept/reject differences

`diff_accept.sh` compiles every file (`--no-emit`, level of the file, then level 14) and parses it with the front end. Classes: both accept; both reject; compiler accepts and front end rejects (a front end defect, fails the run); compiler rejects with a syntax message and front end accepts (findings, listed). Finding families (sample of 1,200 files):

- level gating: `unknown $-keyword` at a low level, `malformed language level pragma`, level dependent literals. The front end parses the full language, so it accepts what the compiler refuses below the required level. Expected, not a defect of either side.
- reserved or level-limited forms the compiler rejects as `expected identifier`, `expected an expression`, `expected ')'`, `expected ';'` in `reject_*` cases of the ladders: the case files are semantic or level rejections; the front end is syntax only.
- postfix `++` (`stmt_increment_style`): defined as an operator by the conventions, refused by every compiler level.
- struct fields without a separator (`typing_struct_field_no_semicolon`): the front end accepts field lists leniently (open item below).
- one front end defect found and fixed: `$obj::"Account" acct` as a parameter type (compiler accepts at level 11).

No compiler-side bug was found. Observations for the compiler owner: (1) `c"\0"` and byte strings with a raw byte are rejected after the token dump has started, so the dump of a rejected unit is partial (not a defect, but diff tools must skip units with a `.rej`); (2) the compiler dump drops the `$lang: N;` pragma tokens and folds an `$import:` path into one `PATH` token; the front end dump keeps them (the prefilter `diff_tokens_prefilter.awk` converts).

## 20.3 Converter hang (not a compiler bug; fixed with a small hunk)

Input `$fn:"m"() -> int64 { $ret 1;) }` (a stray `)` or `]` after a terminated block) made the front end converter loop forever: `cv_skip_dead` in `platform/vdk/frontend/statements/flow.vtra` stopped on a closer at depth zero without advancing. It now fails with `unmatched closing delimiter`. Same behaviour at HEAD before the change.

## 20.4 Closed grammar round (owner item 11, 2026-11-21)

Compiler side: the signed literal suffix spellings are `I8 I16 I32 I64 Isize` (the lowercase signed spellings are now the ordinary error `malformed integer literal`); new compound assignment tokens `/=` (from the float level), `&&=` and `||=` (token kinds 176 to 178) and the statements `x++;` and `x--;` (two plus or two minus tokens before the semicolon; the tokens need not touch, a known difference with the front end which reads one `++` token) for names and fields; every one is exactly `x <- x OP e;` (ladder cases `assignops/*` with a level-0 twin: identical binaries). The compiler still has no `**`, `^^`, rotate or buffer shift operators, so `**=`, `^^=` and the rotate and buffer forms are front end only. `token_levels.table` gained `**=`, `^^=`, `+++`, `---` and four file exceptions that the sampling shift of the differential exposed (alias spellings and string prefixes that were never in the sample before). Result: differential tokens files 3,315, unexplained differences 0.

## 20.x Compiler operator support (2026-11-21, compiler owner; add-only)

The compiler levels from language level one lex `**`, `^^`, `++`, `--` and the rotate and buffer operators as single tokens (constants,notations-and-operators.md 15.8). Operator support of the compiler ladder after this round: `**` and `**=` over integers (wrapping, exponent read as unsigned) and over floats (float32, float64; the machine form of 15.10.1: exact square and multiply for integer exponents, special cases and a double double `exp2(y log2 x)` for the others), `^^`, `<&r` `>&r`, and the in-place buffer statements `<<&s= >>&s= <<&r= >>&r=` and `buf <- buf OP n;` of 15.10.3. Not in the compiler: the expression form of the buffer operators and any receiver that is not a variable (error `buffer shift and rotate need a buffer variable as the left operand`), the unit and quantity types at run time. Details: docs/.vetra/platform/vdk/compiler/spec/GAPS.md.
