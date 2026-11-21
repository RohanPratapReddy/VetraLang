# The language accepted by the primitive compiler

This document defines, exactly, the source language that the primitive compiler (`platform/vdk/seed`, the x86-64 assembly compiler for `Vetra-0`) accepts, how it types and runs programs, and every diagnostic it can produce. It is a description of observed and tested behaviour: where the source of the compiler and its tests agree, the rule is stated once; where they disagree the case is listed under "Discrepancies". A compiler that replaces the primitive compiler (see `bootstrap_compiler_contract.md`) must accept and reject exactly this language.

Companion documents: `primitive_code_layout.md` (the bytes the compiler emits) and `bootstrap_compiler_contract.md` (what a replacement must copy and what it may change).

## 0. How to read this document

* Every rule has a dotted identifier (`lex.ident.length`, `typ.cmp.signedness`, ...). Identifiers are stable names, not numbers.
* "Evidence" names a test as `layer/name`, which is the file `vetra/tests/platform/vdk/seed/<layer>/<name>.*` (for the generated layers `limits`, `determinism`, `arith`, `fuzz`, `selfhost` the name is a group of the layer's `run.sh`). The routine that implements the rule is given as `file.inc:label` under `vetra/platform/vdk/seed/src/`.
* A rule marked **(probe)** was additionally confirmed while writing this document by compiling and running a small program on a release build (`sh platform/vdk/seed/build.sh release <outdir>`); the probes are listed in section 11 with their exact result so that anybody can repeat them. The complete test suite (`sh tests/platform/vdk/seed/run.sh`, 14 layers) was green on the tree this document describes.
* "Exit status" always means the status of the compiler process unless the text says "program".
* Token names: `IDENT`, `INT`, `STR`, keyword tokens are written as their spelling (`$fn`), operators as their spelling.

## 1. Command line and process behaviour

```text
primitive_x86_64 <source> -o <output> [--arena-mb N] [--eol-semicolons]
```

| Rule | Statement | Evidence / routine |
| :--- | :--- | :--- |
| `cli.positions` | `argv[1]` is the source path, `argv[2]` must be exactly `-o`, `argv[3]` is the output path, options start at `argv[4]`. | `base/*`; `entry.inc:prim_parse_args` |
| `cli.exit` | Exit status 0 = success (output written), 1 = diagnostic (one line on stderr, no output file written or modified), 2 = usage error (usage text on stderr, nothing created). | `diag/run`; `entry.inc:prim_main`, `diagnostics.inc:prim_usage` |
| `cli.usage` | Usage errors: fewer than 4 arguments, `argv[2]` not `-o`, an unknown option, `--arena-mb` without a value, a value that is not a decimal number or is outside 17..64. The usage text is the three lines printed by `prim_usage` (see `diagnostics.inc`). Repeating an option is allowed; the last `--arena-mb` wins. **(probe)** | `diag/run`; `entry.inc:prim_parse_args` |
| `cli.eol` | `--eol-semicolons` enables the end-of-line statement terminator rule of section 2.9. Default: explicit `;` only. | `lex/eol_basic`, `lex/eol_off_by_default` |
| `cli.debug` | Debug builds (not the release binary) additionally accept `--dump-tokens`, `--dump-symbols`, `--dump-code`, `--dump-source-len`, `--write-source`. The release binary rejects them as unknown options (exit 2). Only the first three are part of the observable contract (formats: `lex/FORMAT`, section 2 of `primitive_code_layout.md`). **(probe)** | `entry.inc:.Lstart_opt_table` |
| `cli.arena` | `--arena-mb N` (17..64, default 17) only scales the capacities of section 9; it never changes the bytes of an output file. | `determinism/run` (scenarios `arena_mb_17`, `arena_mb_33`, `arena_mb_64`) |
| `cli.source` | The source is read to end of input into a buffer of 4 MiB (scaled with `--arena-mb`). Cannot open/read: `ERR_BOOT_006` with the errno, line 0. A source larger than the buffer: `ERR_BOOT_002`. A directory as source: `cannot read source file: errno 21`. **(probe)** | `limits/src`; `entry.inc:prim_read_source` |
| `cli.output` | The output is created with `O_WRONLY\|O_CREAT\|O_TRUNC`, mode 0600, written completely, and, if it is a regular file, `fchmod(0755)` is applied (device files keep their mode, so `-o /dev/null` works). Nothing is created or truncated when the compilation fails: the output is opened only after the whole program compiled. **(probe)** | `determinism/run` (scenarios `umask000`, `umask077`, `umask777`, `overwrite_existing_big_file`); `elf_writer.inc:prim_elf_write` |
| `cli.environment` | Environment variables, the working directory (except for resolving relative paths), the time and addresses never influence the output file or the diagnostics. | `determinism/*` |
| `cli.name` | The source name printed in diagnostics is `argv[1]` verbatim. | `diag/run` |

## 2. Lexical rules

The source is a byte string. The lexer reads it left to right; one token of lookahead exists (used only by the declaration pre-scan and by type parsing).

### 2.1 Bytes and lines

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `lex.bytes.whitespace` | Whitespace is space (0x20), tab (0x09), carriage return (0x0D) and line feed (0x0A). Every other byte below 0x20, and 0x7F, outside a string or comment is `ERR_BOOT_001 invalid character in source`. **(probe: form feed)** | `lex/ws_tabs`, `lex/ws_cr_alone_is_space`, `lex/byte_formfeed`, `lex/byte_vtab`, `lex/byte_ctrl_zero_one`, `lex/byte_ctrl_one_f`, `lex/byte_del` |
| `lex.bytes.lines` | Lines are counted by LF only. CR is whitespace, so a CRLF source and the same source with LF give identical token streams, and a lone CR is not a line break. | `lex/crlf_lf_simple_crlf`, `lex/crlf_lf_simple_lf`, `lex/err_line_after_cr_only`, `lex/crlf_error_line` |
| `lex.bytes.nul` | A NUL byte anywhere (code, comments, strings) is `ERR_BOOT_001 NUL byte in source`. | `lex/byte_nul_first`, `lex/byte_nul_in_code`, `lex/comment_nul_in_hash`, `lex/comment_nul_in_block`, `lex/str_raw_nul` |
| `lex.bytes.nonascii` | A byte >= 0x80 outside a string literal or comment is `ERR_BOOT_001 non-ASCII byte outside a string literal or comment` (a UTF-8 byte order mark is such a byte). Inside strings and comments bytes >= 0x80 are literal. **(probe)** | `lex/byte_high_eighty`, `lex/byte_high_ff`, `lex/byte_utf_eight_bom`, `lex/byte_high_only_in_string_and_comment`, `lex/str_utf_eight_inside` |
| `lex.bytes.eof` | The end of input needs no final newline. The `EOF` token reports the line after the last LF (or the last line if there is no final LF). | `lex/lines_eof_no_newline`, `lex/hash_comment_eof_no_newline`, `lex/block_then_eof_no_newline` |

### 2.2 Comments

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `lex.comment.line` | `#` starts a comment that runs to, not including, the next LF (or to the end of input). | `lex/hash_comment_mid_line`, `lex/hash_comment_eof_no_newline`, `lex/hash_comment_hides_everything` |
| `lex.comment.block` | `/?` starts a block comment that ends at the first `?/` after it. Block comments do not nest: in `/? a /? b ?/ c ?/` the text after the first `?/` is code (`c` is an identifier, then `?` is an invalid character). `/?/` is not a closed comment (the opener and the closer cannot share the `?`). Line feeds inside a block comment are counted. **(probe)** | `lex/block_simple`, `lex/block_no_nesting`, `lex/block_nested_leaves_close`, `lex/block_opener_closer_overlap`, `lex/block_multiline`, `lex/block_line_numbers`, `lex/block_trailing_qmark` |
| `lex.comment.unterminated` | A block comment that reaches the end of input is `ERR_BOOT_001 unterminated block comment` at the line where it opened. | `lex/block_unterminated`, `lex/block_unterminated_line_three`, `lex/block_open_eof`, `diag/l_unterminated_block_comment`, `diag/l_unterminated_block_line_five` |
| `lex.comment.hide` | Comment markers inside strings are text; string quotes inside comments are text. | `lex/str_comment_markers_inside`, `lex/block_hides_hash_and_quote`, `lex/hash_hides_block_open` |

### 2.3 Identifiers

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `lex.ident.form` | An identifier is `[A-Za-z_][A-Za-z0-9_]*`. Type names (`int64`, `uint64`, `uint8`, `bool`, `ptr`, `void`) and the intrinsic names (`load_u8`, `load_i64`, `store_u8`, `store_i64`, `addr_of`) are ordinary identifiers, not keywords. | `lex/id_simple`, `lex/id_underscore_forms`, `lex/id_keyword_like` |
| `lex.ident.length` | At most 60 bytes. A longer identifier is `ERR_BOOT_001 identifier longer than 60 bytes`. The check also applies to function names given as strings (section 4.5). | `lex/id_len_sixty_ok`, `lex/id_len_sixty_underscores`, `lex/id_len_sixty_one_rejected`, `lex/id_len_sixty_one_line_two`, `diag/l_ident_sixty_one`, `diag/l_fn_name_sixty_one`, `limits/ident` |
| `lex.ident.dunder` | A dunder identifier is rejected with `ERR_BOOT_001 dunder identifier (__x__) is not allowed in Vetra-0`. Dunder means: length >= 5, begins with `__`, ends with `__`, and the third byte is not `_`. So `__x__`, `__a__`, `__abc__`, `__0__` are rejected; `____`, `___a__`, `__ab_`, `____x`, `_____`, `___` are ordinary identifiers. **(probe)** | `lex/id_dunder_x`, `lex/id_dunder_upper`, `lex/id_dunder_digits`, `lex/id_dunder_init`, `lex/id_dunder_minimal_with_underscore_inside`, `lex/id_not_dunder_trailing`, `diag/x_dunder_var`, `diag/x_dunder_param`, `diag/x_dunder_struct_field`, `diag/x_dunder_use` |
| `lex.ident.nonascii` | An identifier ends at the first byte outside `[A-Za-z0-9_]`; a following non-ASCII byte is then reported by `lex.bytes.nonascii`. | `lex/id_nonascii_after_ident`, `lex/id_nonascii_alone` |
| `lex.ident.bool` | `true` and `false` are keyword tokens, never identifiers: `$var: int64 true <- 1;` is `expected identifier`. | `lex/kw_true`, `lex/kw_false`, `lex/kw_true_with_dollar`; `diag/x_keyword_as_ident` |

### 2.4 `$` keywords

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `lex.keyword.set` | A `$` followed by `[A-Za-z_][A-Za-z0-9_]*` is a keyword lexeme. The accepted keywords, in lowercase only, are `$struct $fn $var $buf $if $else $while $break $continue $ret $sys_open $sys_read $sys_write $sys_close $sys_mmap $sys_exit`. | `lex/kw_struct` ... `lex/kw_sys_exit`, `lex/kw_uppercase` |
| `lex.keyword.unknown` | Any other `$` lexeme (including `$` alone, `$` followed by a digit, `$_if`, `$foo`, `$sys_open_`, `$__x__`) is `ERR_BOOT_001 unknown $-keyword`. Keywords are lexed as one token, so `$if$else` is two tokens. **(probe)** | `lex/kw_unknown_word`, `lex/kw_dollar_alone`, `lex/kw_digit_after_dollar`, `lex/kw_sys_unknown`, `lex/kw_prefix_of_keyword`, `lex/kw_double_dollar`, `lex/kw_dollar_after_keyword`, `diag/x_unknown_keyword`, `diag/x_cls`, `diag/x_stmac`, `diag/x_import`, `diag/x_trait`, `diag/x_async`, `diag/x_for` |
| `lex.keyword.length` | At most 60 bytes may follow the `$`; a longer lexeme is `identifier longer than 60 bytes` (60 bytes after `$` give `unknown $-keyword`, 61 give the length error). **(probe)** | `lex/id_dollar_len_sixty_unknown`, `lex/id_dollar_len_sixty_one_rejected` |

### 2.5 Integer literals

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `lex.int.forms` | Decimal `[0-9]+` (leading zeros allowed, no octal), hexadecimal `0x[0-9A-Fa-f]+`, binary `0b[01]+`. The prefixes are lowercase only: `0X1`, `0B1` are `malformed integer literal`. | `lex/int_decimals`, `lex/int_leading_zeros`, `lex/int_hex`, `lex/int_bin`, `lex/int_uppercase_x`, `lex/int_uppercase_b` |
| `lex.int.underscore` | `_` may appear only between two digits of the literal's base. `1_000`, `0xdead_beef`, `0b1_0` are valid; leading (`0x_1`, `0b_1`), trailing (`1_`) and doubled (`1__0`) underscores are `malformed integer literal`. | `lex/int_underscores_dec`, `lex/int_hex_leading_underscore`, `lex/int_bin_leading_underscore`, `lex/int_trailing_underscore`, `lex/int_double_underscore`, `lex/int_underscore_then_letter` |
| `lex.int.trailer` | A literal directly followed by an identifier character is malformed (`12ab`, `0b12`, `0b2`, `0xg`, `0x`, `0b` with no digits). | `lex/int_letters_after_digits`, `lex/int_bin_digit_two`, `lex/int_bin_digit_twelve`, `lex/int_hex_then_g`, `lex/int_hex_empty`, `lex/int_bin_empty` |
| `lex.int.range` | The value is an unsigned 64-bit number: `0` .. `18446744073709551615` (`0xFFFFFFFFFFFFFFFF`, 64 binary ones). Anything larger (`18446744073709551616`, 17 hex digits, 65 binary digits) is `ERR_BOOT_001 integer literal does not fit in 64 bits`. Values >= 2^63 are the same bit pattern as the negative `int64`. There are no negative literals: `-1` is unary minus applied to the literal 1. **(probe)** | `lex/int_max_u_sixty_four`, `lex/int_hex_max`, `lex/int_bin_sixty_four_ones`, `lex/int_two_pow_sixty_three`, `lex/int_two_pow_sixty_four_rejected`, `lex/int_dec_huge_rejected`, `lex/int_hex_overflow_seventeen_digits`, `lex/int_bin_two_pow_sixty_four_rejected`, `lex/int_dec_twenty_digits_overflow` |
| `lex.int.float` | An integer literal directly followed by `.` is `ERR_BOOT_001 unsupported Language-1 construct: floating-point literal` (detected by the expression parser). **(probe)** | `diag/x_float_literal`, `diag/x_float_exponent`, `parse/r_float_literal` |

### 2.6 String literals

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `lex.string.form` | A string literal is `"` ... `"` on one line. Every byte except NUL, CR, LF, `"` and `\` is literal (bytes >= 0x80 and other control bytes included). A raw CR or LF inside is `ERR_BOOT_001 newline in string literal`. Reaching the end of input inside a string is `unterminated string literal` (line of the opening quote). | `lex/str_simple`, `lex/str_newline_inside`, `lex/str_cr_inside`, `lex/str_unterminated_eof`, `lex/str_control_bytes`, `lex/str_utf_eight_inside`, `diag/l_unterminated_string_eof` |
| `lex.string.escape` | Escapes: `\n` (0x0A), `\t` (0x09), `\r` (0x0D), `\\`, `\"`, `\0` (NUL), `\xHH` (two hex digits, either case). Any other escape (including `\q`, `\x4`, `\'`, `\N`) is `ERR_BOOT_001 invalid escape sequence in string literal`. A decoded string may contain NUL bytes. **(probe)** | `lex/str_all_escapes`, `lex/str_escape_n`, `lex/str_escape_hex`, `lex/str_escape_hex_mixed_case`, `lex/str_escape_nul`, `lex/str_escape_q`, `lex/str_escape_hex_short`, `lex/str_escape_hex_bad`, `lex/str_escape_upper_n`, `lex/str_escape_upper_x` |
| `lex.string.value` | The value of a string literal expression is the address of its decoded bytes followed by one NUL byte (section 6.7); there is no length. | `end_to_end/str_len`, `codegen/string_literal_address` |
| `lex.string.size` | The decoded bytes of all string literals of a program (each plus its NUL, function-name literals included) must fit in the 2 MiB data buffer (scaled with `--arena-mb`); otherwise `ERR_BOOT_002 data buffer full; --arena-mb 34 enlarges it`. Measured on a program `$fn:"main"() -> int64 { $ret load_u8("aaa...a"); }`: a literal of 2,097,146 bytes is accepted and 2,097,147 is rejected (2,097,146 + 1 + 5 for the `"main"` literal = 2,097,152). **(probe)** | `limits/strings`, `end_to_end/misc_long_string` |

### 2.7 Operators and punctuation

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `lex.op.set` | Operators: `+ - * // % & \| ^ ~ <&s >&s == != < <= > >= && \|\| ! <- ->`; punctuation: `( ) { } [ ] , ; : .`. Longest match: `->` before `-`, `<&s` before `<-` before `<=` before `<`, `>&s` before `>=` before `>`, `//`, `==`, `!=`, `&&`, `\|\|`. | `lex/op-*`, `lex/lm-*`, `lex/prog_all_operators_line` |
| `lex.op.shift` | The shifts are the three-byte tokens `<&s` and `>&s` (lowercase `s`). `<<` and `>>` are two comparison tokens (`< <`). `<&S` and `<&` followed by anything else lex as `<` then `&`. The lexer tests only the three bytes, so `a <&sb` is `a`, `<&s`, `b`. **(probe)** | `lex/op_shl`, `lex/op_shr`, `lex/lm_shifts_two_compares`, `lex/lm_shl_uppercase_s`, `lex/lm_shl_amp_no_s`, `lex/lm_triple_lt` |
| `lex.op.assign` | `<-` is assignment. `a<-b` is `a <- b`; `a< -1` is `a < - 1`; `a<-1` is `a <- 1` (the arrow wins). **(probe)** | `lex/lm_assign_lone`, `lex/lm_assign_then_minus`, `lex/lm_lt_lt_minus`, `lex/lm_le_then_minus` |
| `lex.op.rejected` | `/` alone is `ERR_BOOT_001 '/' is not an operator in Vetra-0; use // for floor division`; `=` alone is `ERR_BOOT_001 '=' is not an operator in Vetra-0; use <- to assign and == to compare`. Any other byte (`@`, `` ` ``, `\`, `?`, `'`, ...) is `invalid character in source`. `/?` begins a comment (`lex.comment.block`). | `lex/lm_slash_eof`, `lex/lm_slash_between_idents`, `lex/lm_assign_lone`, `lex/lm_at`, `lex/lm_backslash`, `lex/lm_backtick`, `lex/lm_qmark`, `lex/lm_single_quote`, `diag/g_slash`, `diag/g_assign_eq`, `diag/x_char_literal` |

### 2.8 Token stream dump

`--dump-tokens` (debug build) prints one line per token and a final `EOF` line: `IDENT <line> 0x<fnv1a64 as 16 lowercase hex> <name>`, `INT <line> <decimal>`, `STR <line> <decoded length> "<escaped text>"`, `<KIND> <line>` for keywords and operators (`KW_FN`, `OP_SHL`, `KW_TRUE`, ...). The full format is `tests/platform/vdk/seed/lex/FORMAT.md`. The FNV-1a 64-bit hash uses offset basis `0xcbf29ce484222325` and prime `0x100000001b3`.

### 2.9 End-of-line terminators (`--eol-semicolons`)

Rule `lex.eol`. Off by default. When enabled, at a physical line end (a LF, a block comment that contains a LF, or the end of input) a virtual `;` token (reported at the ended line) is produced when all of the following hold: the line contains at least one token; the parenthesis and bracket depth (only `( )` and `[ ]` count, braces do not) is zero; the last token of the line is not `;`, `{` or `}`; and the last token is not a continuation operator. The continuation operators are exactly `||  &&  +  -  *  <-  ->  ,  .` (mask `0x1FFCE003` of the conventions document applied to the operator order of the conventions). Every other last token, including `//`, `%`, `==`, `!=`, `<`, `>`, `&`, `|`, `^`, `!`, `~`, `)`, `]`, identifiers, literals and keywords, terminates the statement. A virtual `;` is added in addition to an explicit one only if the line does not end in `;`. **(probe)** Evidence: `lex/eol_basic`, `lex/eol_continuation_plus`, `lex/eol_continuation_set`, `lex/eol_noncontinuation_eq_floordiv`, `lex/eol_explicit_semis_not_doubled`, `lex/eol_parens_span`, `lex/eol_brackets_span`, `lex/eol_braces_body`, `lex/eol_block_comment_with_newline`, `lex/eol_eof_after_operator`, `lex/eol_eof_without_newline`, `lex/eol_crlf`, `lex/eol_error_still_reported`. Routine: `lexer.inc:.Llex_eol_decide`. The statement `$ret 1 }` on one line still needs its `;` because `}` ends the line (`expected ';'`), and a signature line ending in `)` followed by `{` on the next line fails (`expected '{'`).

## 3. Grammar

The grammar is over the tokens of section 2. `ident(T)` means an `IDENT` whose text is `T`. Semantic restrictions are in sections 4 to 6.

```ebnf
program        = { declaration } EOF ;
declaration    = struct_decl | buf_decl | fn_decl ;

struct_decl    = "$struct" ":" IDENT "{" { type IDENT ";" } "}" ;
buf_decl       = "$buf" "[" ident(uint8) ":" INT "]" IDENT ";" ;
fn_decl        = "$fn" ":" STR "(" [ param { "," param } ] ")" [ "->" type ] "{" { statement } "}" ;
param          = type IDENT ;
type           = IDENT ;          (* int64 | uint64 | uint8 | bool | ptr | void | a struct name *)

statement      = var_stmt | assign_stmt | field_assign | if_stmt | while_stmt
               | "$break" ";" | "$continue" ";" | ret_stmt | expr_stmt ;
var_stmt       = "$var" ":" type IDENT "<-" expr ";" ;
assign_stmt    = IDENT "<-" expr ";" ;
field_assign   = IDENT "." IDENT "<-" expr ";" ;
if_stmt        = "$if" "(" expr ")" block { "$else" "$if" "(" expr ")" block } [ "$else" block ] ;
while_stmt     = "$while" "(" expr ")" block ;
ret_stmt       = "$ret" [ expr ] ";" ;
expr_stmt      = expr ";" ;
block          = "{" { statement } "}" ;

expr           = binary ;
(* precedence climbing, all binary operators left associative except the relational level, which is non-associative *)
binary         = unary { binop unary } ;      (* levels below *)
unary          = ( "-" | "!" | "~" ) unary | primary ;
primary        = INT | STR | "true" | "false" | "(" expr ")"
               | IDENT                         (* variable or buffer *)
               | IDENT "." IDENT               (* field read *)
               | IDENT "(" [ expr { "," expr } ] ")"     (* function call or memory intrinsic *)
               | sys_kw "(" [ expr { "," expr } ] ")" ;
sys_kw         = "$sys_open" | "$sys_read" | "$sys_write" | "$sys_close" | "$sys_mmap" | "$sys_exit" ;
```

Binary operator levels (higher binds tighter):

| Level | Operators | Associativity |
| -: | :--- | :--- |
| 1 | `\|\|` | left |
| 2 | `&&` | left |
| 3 | `\|` | left |
| 4 | `^` | left |
| 5 | `&` | left |
| 6 | `==` `!=` | left (`a == b == c` is `(a == b) == c`) |
| 7 | `<` `<=` `>` `>=` | none: a second relational operator at the same level is `comparison operators cannot be chained` |
| 8 | `<&s` `>&s` | left |
| 9 | `+` `-` | left |
| 10 | `*` `//` `%` | left |

Unary operators bind tighter than every binary operator (`-a * b` is `(-a) * b`; `!a < b` is `(!a) < b`).

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `gram.prec` | The level table above. Mixed tests: `1 \| 6 & 3` = 3, `1 ^ 3 \| 4` = 6, `6 & 3 ^ 1` = 3, `1 <&s 2 + 1` = 8, `1 <&s 2 < 5` = 1, `1 < 2 == 3 < 4` = 1, `0 \|\| 2 && 3` = 1, `5 // 2 * 3` = 6, `7 % 4 // 2` = 1. **(probe)** | `end_to_end/prec_table`, `parse/a_parens_precedence`, `parse/a_all_binops`, `parse/a_shift_rel_mix`, `parse/a_eq_chain_ok`, `codegen/op_precedence_mix`, `codegen/op_left_assoc_sub` |
| `gram.relchain` | The non-associativity check is per precedence level: `a < b + c < d` is rejected (the `+` is parsed inside the right operand of the first `<`), `a < b == c < d` and `(a < b) < c` are accepted. | `parse/r_rel_chain`, `parse/r_rel_chain_after_add`, `parse/r_rel_chain_mixed`, `parse/a_rel_parenthesized`, `diag/g_rel_chain_lt_lt`, `diag/g_rel_chain_le_ge`, `diag/g_rel_chain_in_if`, `diag/g_rel_chain_vars` |
| `gram.stmt.dispatch` | A statement beginning with `IDENT` is an assignment when the tokens are `IDENT <-` or `IDENT . IDENT <-`; otherwise it is an expression statement. A statement beginning with `$else` is `$else without a matching $if`; with `$fn`, `$struct` or `$buf` it is `declarations are not allowed inside a function body`; with `{` it is `a bare block is not a statement`; any other token starts an expression (so `;` alone is `expected an expression`). | `parse/r_stray_else`, `parse/r_decl_in_function`, `parse/r_struct_in_function`, `parse/r_bare_block`, `diag/g_stray_semicolon_expr` |
| `gram.expr.stmt` | An expression statement discards the value. If the expression is followed by `<-`, the error is `the left side of <- must be a variable or a struct field`. | `parse/a_expr_stmt`, `parse/r_assign_literal`, `parse/r_assign_call`, `parse/r_assign_expr_lhs`, `parse/r_assign_function`, `parse/r_assign_buf`, `diag/g_assign_to_paren` |
| `gram.else` | After `$else` the next token must be `$if` or `{`. An `$else $if` chain is parsed iteratively (arbitrarily long chains are accepted). | `parse/r_else_bad`, `parse/a_else_if_chain`, `parse/a_long_else_if_chain`, `diag/g_else_if_no_cond`, `diag/g_else_junk` |
| `gram.call.args` | A call argument list has no trailing comma; more than 6 arguments is `more than 6 call arguments`. | `parse/r_trailing_comma_arg`, `parse/r_seven_args`, `diag/g_call_trailing_comma`, `diag/g_call_leading_comma`, `diag/g_call_seven_args` |
| `gram.type` | A type is a single identifier. If a type name is followed by `<` the error is `unsupported Language-1 construct: generic type arguments`; an unknown identifier followed by `<` gives the same message; the identifiers `float32 float64 float int8 int16 int32 uint16 uint32 string` give `unsupported Language-1 type: <name>`; any other unknown name is `unknown type name`. | `parse/r_type_generic`, `parse/r_type_float_thirty_two`, `parse/r_type_int_thirty_two_field`, `parse/r_unknown_type_var`, `diag/x_generic_type`, `diag/x_float_type`, `diag/x_array_type` |
| `gram.fn.header` | `$fn` is followed by `:` and a string literal naming the function (`$fn : "main" ( )` with any whitespace is fine; `$fn:main` is `expected string literal`, `$fn "main"` is `expected ':'`). The return type is introduced by `->`; omitted or `-> void` means void. A second `->` is `expected '{'`. | `parse/r_missing_fn_colon`, `parse/r_fn_name_not_string`, `parse/r_missing_arrow_type`, `diag/g_fn_name_ident`, `diag/g_fn_arrow_no_type`, `diag/g_fn_no_body` |
| `gram.struct.header` | `$struct` is followed by `:` and a name; fields are `type name ;`, each field terminated by `;`. Empty structs are allowed. | `parse/a_struct_empty`, `diag/g_struct_no_brace`, `diag/g_struct_no_name`, `diag/g_struct_field_no_semi`, `diag/g_struct_field_no_type` |
| `gram.buf.header` | `$buf [ uint8 : INT ] name ;` where the size is an integer literal token (hex, binary and underscores allowed; no expression, no sign). | `parse/r_buf_elem_type`, `parse/r_buf_size_ident`, `parse/r_buf_no_semicolon`, `diag/g_buf_size_expr`, `diag/g_buf_negative_size`, `diag/g_buf_no_bracket`, `diag/g_buf_no_size`, `diag/g_buf_local` |
| `gram.toplevel` | Only `$struct`, `$buf` and `$fn` may appear at the top level; anything else is `expected a declaration ($struct, $buf or $fn) at the top level` (this includes a stray `}`). | `parse/r_top_level_stmt`, `parse/r_top_level_ident`, `diag/g_toplevel_stmt`, `diag/g_toplevel_var`, `diag/g_stray_close_brace` |

## 4. Names, scopes and declarations

### 4.1 Name spaces

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `name.global` | Structs, buffers and functions share one global name space; a name can be declared once (`name is already declared`, or for a function over an earlier struct/buffer `function name is already declared as something else`, or `function is defined twice` for a second function of the same name, whatever its signature). The error is reported at the later declaration in file order. | `parse/r_redef_struct`, `parse/r_redef_buf`, `parse/r_redef_function`, `parse/r_redef_buf_as_struct`, `parse/r_fn_name_is_struct`, `parse/r_fn_then_buf_same_name`, `parse/r_fn_then_struct_same_name`, `parse/r_buf_then_fn_same_name`, `parse/r_struct_then_fn_same_name`, `diag/r_dup_fn`, `diag/r_dup_fn_diff_sig`, `diag/r_dup_main`, `diag/r_buf_and_struct_same_name`, `diag/r_fn_and_buf_same_name`, `diag/r_struct_and_fn_same_name` |
| `name.reserved` | The six type names `int64 uint64 uint8 bool ptr void` cannot be the name of a struct, buffer or function (`name is a reserved type name`). Intrinsic names (`load_u8 load_i64 store_u8 store_i64 addr_of`) cannot be function names (`function name is reserved for an intrinsic`). Locals and parameters may use these names (`$var: int64 int64 <- 1;` is valid and then `int64` is a variable). **(probe)** | `parse/r_reserved_struct_int_sixty_four`, `parse/r_reserved_buf_ptr`, `parse/r_reserved_fn_void`, `parse/r_fn_reserved_name`, `diag/n_reserved_struct_name`, `diag/n_reserved_buf_name`, `diag/n_reserved_fn_name` |
| `name.fn.string` | A function name is a string literal that must be an identifier of 1..60 bytes (`[A-Za-z_][A-Za-z0-9_]*`) that is not a dunder; otherwise `function name is not a valid identifier` (line of the string). Because the name is a string, a function may be named `true` or `false`, but such a function can never be called (the token `true` is a keyword). **(probe)** | `parse/r_fn_invalid_name_chars`, `parse/r_fn_invalid_name_digit`, `parse/r_fn_invalid_name_dunder`, `parse/r_fn_invalid_name_empty`, `diag/x_dunder_fn_name`, `diag/l_fn_name_sixty_one` |
| `name.main` | The entry point is the function named exactly `main` (case sensitive). It is recognized by name when its definition ends. If no such function exists the compilation ends with `ERR_BOOT_004 function main is not defined` at the line of the end of input. | `parse/r_four_main_missing`, `diag/p_no_main`, `diag/p_main_wrong_case`, `diag/p_empty_file`, `diag/p_only_struct` |
| `name.local.space` | Parameters and locals live in a per-function name space. They never clash with other functions' locals and may have the same text as a global function, struct, buffer or type name. A local that shares a name with a global shadows it for plain uses of the name. | `parse/a_global_shadow_by_local`, `parse/a_local_named_like_function`, `disasm/d_local_shadows_function`, `diag/n_local_of_other_fn`, `diag/n_param_of_other_fn` |
| `name.call.global` | `name(args)` is always a call of the global function (or intrinsic) `name`. A local or parameter of the same name does not shadow the function in a call, and `x(...)` where `x` is only a local is `called name is not a function`. | `parse/r_call_local_not_function`, `parse/r_call_buf_not_function`, `parse/r_call_non_function`, `diag/n_call_of_local`, `diag/n_call_buf`, `diag/n_call_var` |
| `name.value` | A struct name or a function name used as a value is an error (`a struct name is not a value`, `a function name is not a value (call it with arguments)`); a `$buf` name is a value of type `ptr` (its address). An unknown name is `unknown name`. | `parse/r_struct_as_value`, `parse/r_function_as_value`, `parse/r_unknown_name_expr`, `diag/n_fn_as_value`, `diag/n_unknown_var`, `diag/n_intrinsic_no_call`, `diag/n_intrinsic_assign` |

### 4.2 Block scoping of locals

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `scope.block` | The function body (with its parameters) is the outermost scope; each `{ }` of an `$if`, `$else` or `$while` opens a nested scope. A name declared by `$var` is visible from the end of its declaration to the end of the innermost enclosing block, including nested blocks. **(probe)** | `parse/a_block_outer_after_inner_closed`, `parse/a_var_in_loop_body`, `parse/r_block_var_after_block`, `diag/n_block_var_after_block` |
| `scope.noshadow` | Declaring a `$var` (or parameter) whose name is currently visible in any enclosing scope of the same function is `ERR_BOOT_001 redefinition of a parameter or local variable in the same function`: there is no shadowing between nested scopes, and a local cannot reuse a parameter name. **(probe)** | `parse/r_redef_var`, `parse/r_redef_param`, `parse/r_redef_var_param`, `parse/r_block_shadow_outer`, `parse/r_block_shadow_param`, `parse/r_block_inner_var_nested_use`, `diag/r_dup_local`, `diag/r_dup_local_nested_block`, `diag/r_dup_param`, `diag/r_local_dups_param`, `diag/n_block_shadows_outer` |
| `scope.sibling` | After a block closes its names are gone: sibling blocks, and code after the block, may declare the same name again. Slots are not reused (the frame grows, `primitive_code_layout.md` section 3). **(probe)** | `parse/a_block_sibling_reuse`, `codegen/block_scope_slots_not_reused`, `end_to_end/misc_empty_blocks` |
| `scope.init` | The initializer of `$var` is evaluated before the name is declared, so `$var: int64 x <- x;` refers to an outer `x` (a global buffer) or is `unknown name`. **(probe)** | `diag/n_var_in_own_init`, `diag/n_var_used_before_decl`, `parse/r_local_out_of_function` |
| `scope.params` | A function has at most 6 parameters (`more than 6 parameters`); a parameter cannot be `void`; parameter names must be distinct. | `parse/a_fn_six_params`, `parse/r_seven_params`, `parse/r_void_param`, `diag/g_fn_seven_params`, `diag/r_dup_param` |

### 4.3 Declaration pre-scan and forward references

Before the program is compiled, a token-only scan over the whole file registers every struct, every function signature and every buffer. Consequences (all deliberate and tested):

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `decl.prescan.forward` | Functions may be called before their definition; structs may be used (as types, including by pointer in each other) before their definition; buffers may be used before their declaration. A call to a later function knows its arity and its return type, so an arity mismatch is reported at the call. **(probe)** | `parse/a_forward_call`, `parse/a_forward_call_types`, `parse/a_mutual_recursion`, `parse/a_struct_use_before_definition`, `parse/a_struct_mutually_recursive`, `parse/a_struct_nested_type`, `parse/a_buf_used_before_declaration`, `parse/a_buf_used_before_declaration_between_fns`, `parse/r_arity_forward_vs_call`, `parse/r_arity_forward_vs_def`, `diag/n_arity_forward_call`, `diag/n_arity_forward_def_known`, `end_to_end/mutual_rec`, `end_to_end/forward_chain` |
| `decl.prescan.lexfirst` | Because the pre-scan lexes the entire file, a lexical error anywhere in the file is reported before a grammar error that occurs earlier in the file. **(probe)** | `parse/r_lex_bad_int`, `parse/r_lex_block_comment`, `parse/r_line_after_comments` |
| `decl.prescan.lenient` | The pre-scan never reports grammar errors. A function declaration it cannot read (for example a parameter list without a comma, or an unknown parameter type) is simply not registered. A call to that function that precedes its definition then fails with `ERR_BOOT_004 function <name> is not defined` at the line of the call; if no earlier call exists the real error is reported when the main pass reaches the declaration. **(probe)** | `parse/r_unsupported_type_after_prescan`, `parse/r_struct_field_bad_type_after_use`, `parse/r_struct_field_dup_prescan`, `parse/r_struct_defined_twice_after_use`, `parse/r_buf_dup_after_use`, `parse/r_buf_size_zero_after_use` |
| `decl.prescan.undefined` | A call of a name that is not a function anywhere in the file is `ERR_BOOT_004 function <name> is not defined`, reported at the line of the first call (the line of the name token), not at the end of input. | `parse/r_four_undefined_function`, `parse/r_undefined_function_line_of_call`, `diag/n_undefined_function_first_call`, `diag/p_unresolved_call`, `diag/p_unresolved_call_twice`, `diag/p_unresolved_mutual` |
| `decl.buf` | `$buf[uint8:N] name;` reserves N zero-initialized bytes in the writable segment, 16-byte aligned, in declaration order (source order, independent of where the buffer is used). N >= 1 (`buffer size must be at least 1`); the element type must be `uint8` (`buffer element type must be uint8`); the end of any buffer (aligned start + N) must not exceed 4,294,967,295 (`ERR_BOOT_002 total $buf size exceeds 4 GiB`); a buffer of exactly 4,294,967,295 bytes is accepted. A buffer is only legal at the top level. **(probe)** | `parse/r_two_buf_huge`, `parse/r_two_buf_too_big`, `parse/r_buf_size_zero`, `parse/a_buf`, `diag/g_buf_local`, `limits/buf`, `codegen/buf_large_offset_align_sixteen`, `codegen/buf_declared_after_use_same_offsets` |
| `decl.struct` | `$struct:Name { type field; ... }` declares a record of 8-byte fields; field k is at byte offset 8k; the type of a field may be any type except `void`, including the struct itself or a later struct (a pointer). A field name may not repeat (`duplicate struct field`). A struct name is registered in the global name space. | `parse/a_struct_fields`, `parse/r_field_duplicate`, `parse/r_void_field`, `diag/g_struct_dup_field`, `diag/g_struct_dup` |
| `decl.fn.return` | The last statement of a non-void function body must be a `$ret` statement written directly in the body. A trailing `$if`/`$else` whose branches all return, a trailing `$while`, an empty body, or a trailing expression is `ERR_BOOT_001 missing return at the end of a non-void function` (reported at the closing brace). **(probe)** | `parse/r_missing_return_if_else`, `parse/r_missing_return_nested_ret`, `parse/r_missing_return_empty`, `parse/r_missing_return_assign`, `diag/g_nonvoid_no_final_ret`, `diag/g_ret_nonvoid_bare` |
| `decl.fn.void` | A function with no `->` or `-> void` is void. `$ret;` leaves it; `$ret expr;` is `a void function cannot return a value`; `$ret;` in a non-void function is `a non-void function must return a value`. A void function (and `main`) returns 0 to its caller. A void function may be called anywhere an expression is allowed: its value is 0 and its type is `void`, and no check rejects using it in arithmetic. **(probe)** | `parse/a_fn_void`, `parse/a_ret_void`, `parse/r_ret_value_in_void`, `parse/r_ret_no_value`, `codegen/void_fn_returns_zero`, `codegen/void_fn_ret_jumps_to_xor`, `end_to_end/types_void_fn`, `end_to_end/types_noret`, `diag/g_ret_void_with_value` |

## 5. Types and typing rules

There is no separate type checker: types only select instructions and decide the result type of expressions. Almost any value may be stored in almost any variable (a `ptr` into an `int64`, an `int64` into a struct variable, ...). The compiler does not check that stored or passed types agree.

### 5.1 Types

| Type | Meaning |
| :--- | :--- |
| `int64` | signed 64-bit integer |
| `uint64` | unsigned 64-bit integer |
| `uint8` | unsigned 8-bit value held in a 64-bit slot |
| `bool` | 0 or 1 held in a 64-bit slot |
| `ptr` | an address (64-bit, compared unsigned) |
| `void` | only as a return type; as a variable, field or parameter type it is rejected |
| `S` (a struct name) | **a pointer** to a record of 8-byte fields; a struct-typed variable, parameter, field or return value holds an address, not a copy |
| literal | the flexible type of an integer literal (internal, not nameable) |

Every variable, parameter and field occupies one 8-byte slot (a record field is 8 bytes whatever its declared type).

### 5.2 Expression types

| Expression | Result type | Evidence |
| :--- | :--- | :--- |
| integer literal | literal | `parse/a_literals` |
| string literal | `ptr` | `codegen/string_literal_address` |
| `true`, `false` | `bool` | `codegen/lit_true_false` |
| variable, parameter | its declared type (a struct variable has that struct type) | `parse/a_var_all_types` |
| `$buf` name | `ptr` | `codegen/buf_address`, `parse/a_buf_as_pointer` |
| `s.f` | the declared type of field `f` (so a struct-typed field yields a struct) | `parse/a_struct_fields`, `parse/a_struct_mutually_recursive` |
| `f(...)` | the return type of `f` (`void` if none) | `parse/a_forward_call_types` |
| `load_u8(p)` | `uint8`; `load_i64(p)` `int64`; `store_u8`, `store_i64` `void`; `addr_of(x)` `ptr`; `$sys_*(...)` `int64` | `parse/a_intrinsics`, `parse/a_sys_all` |
| `- e`, `~ e` | `int64` if `e` is `bool` or `uint8`; unchanged (a literal stays a literal) otherwise | `codegen/unary_neg_bool_is_int_sixty_four`, `codegen/unary_neg_literal` |
| `! e` | `bool` | `codegen/unary_not` (`unary_bang`), `end_to_end/ops_unary` |
| `<`, `<=`, `>`, `>=`, `==`, `!=`, `&&`, `\|\|` | `bool` | `codegen/op_lt_signed` ... |
| `+ - * & \| ^ // %` | the effective type (5.3), with the pointer special cases of 5.6 | rules below |
| `<&s`, `>&s` | the type of the left operand (a literal left operand stays a literal) | `typ.shift.result` |

### 5.3 Literal adoption and the effective type

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `typ.lit.adopt` | In a binary operation an integer literal operand adopts the type of the other operand. The *effective type* of the operation is the left operand's type, except that a literal left operand takes the right operand's type. `5 < big` with `big` a `uint64` is an unsigned comparison; `7 // big` and `7 % big` follow `big`. **(probe)** | `parse/a_literal_adoption`, `codegen/lit_adopts_unsigned_compare`, `codegen/lit_adopts_unsigned_div`, `end_to_end/cmp_signed_vs_unsigned`, `disasm/d_literal_adoption`, `disasm/d_compare_signed_unsigned` |
| `typ.lit.two` | Two literals give a literal again (so `(2 + 3) < big` is an unsigned comparison). Wherever a decision needs a type, a literal-literal operation behaves as `int64` (signed). **(probe)** | `codegen/lit_lit_stays_literal_then_adopts`, `parse/a_literal_adoption` |
| `typ.lit.neg` | `-1` is the unary minus of the literal 1 and stays a literal, so a negative literal compared with a `uint8` or `uint64` compares unsigned (`-1 < b` with `uint8 b <- 3` is false), and compared with an `int64` compares signed. **(probe)** | `end_to_end/cmp_signed_vs_unsigned`, `codegen/unary_neg_literal` |
| `typ.lit.nofold` | Literals are never folded: `-1` is emitted as the code for `1` followed by `neg`, `2 + 3` as two loads and an `add` (section 5 of `primitive_code_layout.md`). | `codegen/unary_neg_literal`, `codegen/lit_all_ones_wraps_to_simm_thirty_two` |

### 5.4 Comparison, division and shift typing

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `typ.cmp.signedness` | The relational operators `< <= > >=` compare signed if and only if the effective type is `int64` (a literal-literal comparison is signed). For every other effective type (`uint64`, `uint8`, `bool`, `ptr`, struct) they compare unsigned. `==` and `!=` compare all 64 bits. Consequently an `int64` left operand against a `uint64` right operand is accepted and compared signed, and the same operands swapped are compared unsigned. **(probe)** | `codegen/op_lt_signed`, `codegen/op_lt_unsigned`, `codegen/op_le_signed`, `codegen/op_le_unsigned`, `codegen/op_gt_signed`, `codegen/op_gt_unsigned`, `codegen/op_ge_signed`, `codegen/op_ge_unsigned`, `codegen/op_lt_ptr_unsigned`, `codegen/ptr_compare_unsigned`, `codegen/struct_compare_unsigned`, `end_to_end/cmp_signed`, `end_to_end/cmp_unsigned`, `end_to_end/cmp_all_ops`, `arith/s_lt`, `arith/u_lt` |
| `typ.div.signedness` | `//` and `%` use the signed floor block when the effective type is `int64` and the unsigned `div` block for every other type. The result of `%` has the sign of the divisor; the result of `//` is rounded toward negative infinity. **(probe)** | `codegen/op_floordiv_signed`, `codegen/op_floordiv_unsigned`, `codegen/op_mod_signed`, `codegen/op_mod_unsigned`, `end_to_end/ops_floordiv`, `arith/s_floordiv`, `arith/s_floormod` |
| `typ.shift.right` | `>&s` is an arithmetic shift when the *left operand's own type* is `int64` or a literal, and a logical shift otherwise (the right operand's type is irrelevant). A `uint8` left operand therefore shifts logically. **(probe)** | `codegen/op_sar_int_sixty_four`, `codegen/op_shr_uint_sixty_four`, `codegen/op_shr_uint_eight`, `end_to_end/shift_arith`, `end_to_end/shift_logical`, `disasm/d_shifts_signed_unsigned` |
| `typ.shift.left` | `<&s` is `shl`; both shifts take the count modulo 64 (the hardware masks the count; `1 <&s 70` is 64). **(probe)** | `codegen/op_shl`, `end_to_end/shift_left_mask`, `end_to_end/shift_var_count`, `arith/u_shl` |
| `typ.shift.result` | The result type of a shift is the type of its left operand; for a literal left operand it stays a literal, which then adopts the type of the next operand. `(1 <&s s) < big` with `uint64 big` is therefore an unsigned comparison, while `(one <&s s) < big` with `int64 one` is signed. **(probe)** | (no committed test; see "Quirks found", Q1) |
| `typ.arith.wrap` | `+ - *` and unary `-` wrap modulo 2^64; there is no overflow detection. | `end_to_end/ops_wrap`, `arith/s_add`, `arith/s_sub`, `arith/s_mul`, `end_to_end/dec_extremes` |
| `typ.arith.result` | `+ - * & \| ^ // %` have the effective type, except `+` and `-` with pointers (5.6). The result is never narrowed (5.5). | `codegen/op_add` ... `codegen/op_xor` |
| `typ.bool.value` | Comparisons, `&&`, `\|\|` and `!` produce exactly 0 or 1. `&&` and `\|\|` short-circuit and normalize both operands to 0/1. `bool` operands in arithmetic are the 0/1 value; `bool + bool` has type `bool` and is not renormalized (`t + t` is 2). **(probe)** | `end_to_end/sc_and_or`, `end_to_end/sc_values`, `end_to_end/sc_guard_div`, `codegen/op_andand`, `codegen/op_oror`, `parse/a_logical_nested`, `disasm/d_short_circuit` |

### 5.5 Narrowing

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `nar.sites` | A value is narrowed at exactly these places: (1) the initializer of `$var: uint8` / `$var: bool`; (2) an assignment `x <- e` or `s.f <- e` whose target (local, parameter or field) is `uint8` or `bool`; (3) the operand of `$ret` in a function whose return type is `uint8` or `bool`; (4) a parameter of type `uint8` or `bool`, converted by the callee in its prologue. `uint8` keeps the low 8 bits (zero extended); `bool` becomes `value != 0`. Every other target type (including `int64`, `uint64`, `ptr`, structs) receives the value unchanged. **(probe)** | `codegen/narrow_uint_eight_var`, `codegen/narrow_bool_var`, `codegen/narrow_field_uint_eight`, `codegen/narrow_params_uint_eight_bool`, `codegen/narrow_ret_uint_eight`, `codegen/narrow_ret_bool`, `parse/a_narrowing`, `disasm/d_narrowing`, `end_to_end/misc_uint_eight_vars`, `end_to_end/types_bool` |
| `nar.expr` | Intermediate results are never narrowed: with `uint8 d <- 200`, `d + 100` is 300 inside the expression and 44 only once stored. `store_u8(p, v)` stores the low byte of `v` and is not an assignment. Arguments of calls are narrowed only by the callee's prologue; arguments of intrinsics and `$sys_*` are not narrowed. **(probe)** | `codegen/narrow_uint_eight_var`, `end_to_end/misc_uint_eight_vars`, `codegen/intr_store_u_eight` |
| `nar.unary` | Unary `-` and `~` on `bool` or `uint8` produce an `int64`: `-d + 261` with `uint8 d <- 5` is 0 and `-b + 11` with `bool b <- true` is 10. `~` of a `uint8` is `int64` (`~5` is -6). **(probe)** | `codegen/unary_neg_bool_is_int_sixty_four`, `end_to_end/ops_unary` |
| `nar.fieldslot` | A field or variable of type `uint8`/`bool` still occupies a full 8-byte slot; narrowing affects the stored value, not the width of the store. | `end_to_end/struct_fields_eight`, `codegen/narrow_field_uint_eight` |

### 5.6 Pointers and struct values

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `ptr.add` | `ptr + int` and `int + ptr` have type `ptr` (the byte offset is added; there is no scaling). `ptr + ptr` is also a `ptr`. An `int` of any type (including `uint8`, a literal) works. **(probe)** | `end_to_end/mem_ptr_arith`, `parse/a_ptr_difference`, `disasm/d_ptr_difference` |
| `ptr.sub` | `ptr - int` is `ptr`. `ptr - ptr` is an `int64` signed distance, so `(p - q) < 0` is a signed test. `int - ptr` has the type of its left operand (`int64 - ptr` is `int64`; `uint8 - ptr` is `uint8`; `literal - ptr` is `ptr`). **(probe)** | `codegen/ptr_difference_is_signed`, `end_to_end/mem_ptr_arith`, `disasm/d_ptr_difference` |
| `ptr.cmp` | Pointers, struct values and any value whose effective type is not `int64` compare unsigned (`typ.cmp.signedness`). | `codegen/op_lt_ptr_unsigned`, `codegen/ptr_compare_unsigned` |
| `struct.pointer` | A struct-typed variable holds an address. `$var: S t <- s;` copies the address (both names see the same record); parameters and returns of struct type pass the address; nothing is ever copied by value. There is no allocation: a record is storage the program provides, typically a `$buf` or the result of `$sys_mmap`, assigned to a struct variable (`$var: S s <- buffer;`, assignment between `ptr` and struct types is not checked). **(probe)** | `parse/a_struct_param_field_read`, `end_to_end/struct_rw`, `end_to_end/struct_args`, `end_to_end/struct_list`, `end_to_end/struct_two_types`, `disasm/d_struct_list` |
| `struct.arith` | For `-`, a struct operand counts as a pointer: `a - b`, `p - b`, `a - p` with struct or ptr operands are `int64` distances. `struct + int` is a struct value and compares unsigned; `int + struct` is an `int64` (unlike `int + ptr`, which is a `ptr`), so `(i + s) < 5` is signed and `(s + i) < 5` is unsigned. **(probe)** | `codegen/struct_pointer_difference_is_signed`, `parse/a_struct_pointer_difference`, `disasm/d_struct_pointer_difference` |
| `struct.field` | `s.f` reads (and `s.f <- e;` writes) the 8-byte field at offset 8k of the record `s` points to. `s` must be a local variable or parameter of struct type: a `$buf` name (`field access on a value that is not a struct`), an `int64` variable, a call result, or a nested access (`a.next.v`, `a.next.v <- 3;`; both give `expected ';'`) are rejected. A field name not declared in the struct is `unknown struct field` (the same message for read and write). **(probe)** | `parse/r_field_on_int`, `parse/r_field_on_buf`, `parse/r_field_assign_on_int`, `parse/r_field_unknown_read`, `parse/r_field_unknown_assign`, `diag/g_struct_chained_dot`, `diag/g_struct_dot_no_field`, `diag/g_struct_field_on_int`, `diag/g_struct_unknown_field`, `diag/g_struct_field_assign_unknown`, `end_to_end/struct_fields_one`, `end_to_end/struct_fields_two`, `end_to_end/struct_fields_twenty`, `end_to_end/struct_fields_forty`, `codegen/struct_field_rw`, `codegen/struct_field_disp_thirty_two` |
| `ptr.struct.nocheck` | There is no check that a pointer points into a record, that a record is large enough, or that a field index fits; out-of-range access is the program's responsibility. | `end_to_end/mem_bufs_distinct` |

## 6. Run-time semantics

### 6.1 Entry point and exit status

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `run.entry` | The program starts in a stub that loads `argc` into `rdi` and the address of `argv[0]` into `rsi`, calls `main`, then calls `exit_group` with `main`'s return value. `main` may declare 0 to 6 parameters; the first two receive `argc` (an integer) and `argv` (a `ptr` to an array of pointers to NUL-terminated strings); the others receive whatever the registers held. `main` is an ordinary function and can be called recursively. | `end_to_end/args_none`, `end_to_end/args_count_ret`, `end_to_end/args_echo`, `end_to_end/args_argv_zero`, `parse/a_main_argc_argv`, `end_to_end/exit_noparams` |
| `run.exit` | The program's exit status is the low 8 bits of `main`'s return value (`$ret 300;` exits 44, `$ret -1;` exits 255, `$ret 256;` exits 0). A void `main` exits 0. `$sys_exit(n)` exits with `n & 0xFF` immediately. **(probe)** | `end_to_end/exit_ret_zero`, `end_to_end/exit_ret_one`, `end_to_end/exit_ret_two_hundred_fifty_five`, `end_to_end/exit_ret_two_hundred_fifty_six`, `end_to_end/exit_ret_two_hundred_fifty_seven`, `end_to_end/exit_ret_m_one`, `end_to_end/exit_ret_four_billion_two_hundred_ninety_four_million_nine_hundred_sixty_seven_thousand_three_hundred_thirty_eight`, `end_to_end/exit_sys_three_hundred`, `end_to_end/exit_sys_seven`, `disasm/d_void_main_returns_zero` |
| `run.trap` | The only run-time check is on `//` and `%`: a zero divisor, and the dividend `INT64_MIN` with divisor `-1` (for the signed form, `//` and `%` alike), write `vetra: runtime trap (arithmetic)` plus LF to file descriptor 2 and exit with status 1. The unsigned form traps only on a zero divisor. **(probe)** | `end_to_end/trap_div_zero`, `end_to_end/trap_mod_zero`, `end_to_end/trap_div_zero_neg`, `end_to_end/trap_min_div_m_one`, `end_to_end/trap_min_mod_m_one`, `end_to_end/trap_zero_div_zero`, `end_to_end/trap_no_false_positive`, `end_to_end/trap_inline` |
| `run.memory` | Locals and parameters are in the stack frame; `$buf` objects are zero-initialized at program start; string literals are read-only data. Stack depth is limited by the operating system only (a recursion of depth 10,000 works). | `end_to_end/mem_bss_zero`, `end_to_end/call_depth_ten_thousand` |

### 6.2 Evaluation order

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `eval.binary` | Binary operators evaluate the left operand, then the right operand. `&&` and `\|\|` evaluate the right operand only when needed. | `end_to_end/sc_guard_div`, `end_to_end/sc_and_or` |
| `eval.args` | The arguments of a call are evaluated strictly left to right (the side effects of earlier arguments are visible to later ones), then passed in registers `rdi rsi rdx rcx r8 r9` in argument order. Programs should not depend on the order; a replacement must reproduce it. **(probe)** | `codegen/call_six_args`, `codegen/call_nested_in_args`, `end_to_end/call_six_args`, `end_to_end/call_recursive_expr` |
| `eval.store` | `store_u8(p, v)`, `store_i64(p, v)` evaluate `p`, then `v`. Their value is the pointer `p`, with type `void`. **(probe)** | `codegen/intr_store_u_eight`, `codegen/intr_store_i_sixty_four` |
| `eval.assign` | `x <- e;` evaluates `e`, narrows it, and stores it; `s.f <- e;` evaluates `e` first, then loads the struct variable. | `codegen/local_var_assign`, `codegen/struct_field_rw` |

### 6.3 Memory intrinsics

| Intrinsic | Behaviour | Evidence |
| :--- | :--- | :--- |
| `load_u8(p)` | reads the byte at address `p`, zero-extended, type `uint8` | `codegen/intr_load_u_eight`, `end_to_end/mem_u_eight` |
| `load_i64(p)` | reads the 8 bytes at `p` (little endian), type `int64` | `codegen/intr_load_i_sixty_four`, `end_to_end/mem_i_sixty_four`, `end_to_end/mem_endian` |
| `store_u8(p, v)` | stores the low byte of `v` at `p` | `codegen/intr_store_u_eight` |
| `store_i64(p, v)` | stores the 8 bytes of `v` at `p` | `codegen/intr_store_i_sixty_four` |
| `addr_of(x)` | the address of the 8-byte frame slot of local or parameter `x` (little endian, so the low byte is the value of a `uint8`/`bool`); valid while the function runs. The operand must be a local or parameter name: a literal, an expression, a buffer or an unknown name is `addr_of needs the name of a local variable or parameter`. | `codegen/intr_addr_of`, `end_to_end/mem_addr_of`, `parse/r_addr_of_buf`, `parse/r_addr_of_literal`, `diag/n_addr_of_expr`, `diag/n_addr_of_literal`, `diag/n_addr_of_unknown` |
| arity | each intrinsic has a fixed argument count (load 1, store 2, addr_of 1); any other count is `wrong number of arguments for an intrinsic`. Note `load_u8()` is `expected an expression` because the empty argument is parsed as an expression. | `parse/r_intrinsic_arity_load`, `parse/r_intrinsic_arity_store`, `parse/r_intrinsic_arity_store_three`, `diag/n_arity_load_u_eight`, `diag/n_arity_store_u_eight`, `diag/n_arity_load_i_sixty_four`, `diag/n_arity_store_i_sixty_four`, `diag/n_arity_addr_of` |

### 6.4 System calls

The six `$sys_*` forms are the only operating system interface. Each takes its arguments like a call (left to right), performs one Linux x86-64 system call and yields the raw result in `rax` as `int64` (a negative errno on failure).

| Form | Arity | Linux call | Evidence |
| :--- | -: | :--- | :--- |
| `$sys_open(path, flags, mode)` | 3 | `openat(AT_FDCWD, path, flags, mode)` | `codegen/sys_open`, `end_to_end/sys_file_roundtrip`, `disasm/d_open_read_close` |
| `$sys_read(fd, buf, n)` | 3 | `read` | `codegen/sys_read`, `end_to_end/sys_read_eof`, `end_to_end/sys_read_short` |
| `$sys_write(fd, buf, n)` | 3 | `write` | `codegen/sys_write`, `end_to_end/hello`, `end_to_end/sys_write_zero`, `end_to_end/hello_stderr` |
| `$sys_close(fd)` | 1 | `close` | `codegen/sys_close`, `end_to_end/sys_close_twice` |
| `$sys_mmap(len)` | 1 | `mmap(NULL, len, PROT_READ\|PROT_WRITE, MAP_PRIVATE\|MAP_ANONYMOUS, -1, 0)` | `codegen/sys_mmap`, `end_to_end/sys_mmap_rw`, `end_to_end/sys_mmap_two` |
| `$sys_exit(code)` | 1 | `exit_group` | `codegen/sys_exit`, `end_to_end/sys_exit_midway` |

A wrong argument count is `ERR_BOOT_001 wrong number of arguments for an intrinsic` (`parse/r_sys_arity_exit`, `parse/r_sys_arity_write`, `diag/n_arity_sys_open` ... `diag/n_arity_sys_exit`). The names are not callable as functions and no user function may use an intrinsic name.

### 6.5 Statements

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `stmt.if` | The condition may be any value; zero is false. | `parse/a_if`, `parse/a_if_else`, `codegen/if_else`, `codegen/if_no_else`, `end_to_end/ctl_else_if`, `end_to_end/ctl_else_nested` |
| `stmt.while` | The condition is re-evaluated before every iteration. `$break` leaves the innermost loop; `$continue` jumps to its condition. Both are `ERR_BOOT_001 $break outside of a loop` / `$continue outside of a loop` outside any loop (also in a function whose preceding function had a loop, and in an `$if` that is not inside a loop). | `parse/a_while`, `parse/a_break_continue`, `parse/a_nested_loops`, `parse/r_break_outside`, `parse/r_continue_outside`, `parse/r_break_after_loop`, `diag/g_break_outside_loop`, `diag/g_break_in_if_only`, `diag/g_break_in_next_fn`, `diag/g_break_after_loop`, `end_to_end/ctl_break_inner_only`, `end_to_end/ctl_nested_break_continue`, `codegen/while_break_continue`, `codegen/nested_while_break_inner`, `codegen/break_chain_two` |
| `stmt.ret` | `$ret` leaves the function; after it further statements are still parsed and compiled (dead code is not removed). | `parse/a_ret_in_while`, `end_to_end/ctl_early_ret`, `disasm/d_early_returns` |
| `stmt.var` | `$var: T name <- e;` declares and initializes; a declaration without initializer is `expected '<-'`; `void` is `void is not a valid variable type`. A `$var` may appear anywhere in a block, including loop bodies (it is initialized each time the statement runs). | `parse/r_var_no_init`, `parse/r_var_no_colon`, `parse/r_void_var`, `parse/a_var_in_loop_body`, `parse/a_var_all_types` |

## 7. Complete-program properties

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `prog.empty` | An empty file, a file with only comments, or only structs is a lexically and grammatically valid program, but fails with `function main is not defined`. | `diag/p_empty_file`, `diag/p_only_comments`, `diag/p_only_struct` |
| `prog.order.errors` | The compiler reports the first error it meets and stops. The order of detection is: lexical errors of the whole file (pre-scan, including `ERR_BOOT_002` for the string pool), then errors of the main pass in file order (grammar, names, types, redefinitions, arity, return rules), then, only if the main pass completed, `function main is not defined`. A name that is called but never defined is reported at its call during the main pass. | `parse/r_lex_bad_int`, `diag/p_unresolved_call`, `diag/p_no_main` |
| `prog.determinism` | The output file is a pure function of the source text and the options `--eol-semicolons`; `--arena-mb`, file names, environment, mode bits of the source, the umask and the current directory do not change a byte. Diagnostics are likewise deterministic. | `determinism/*` (29 scenarios over 25 programs) |

## 8. Intentionally unsupported constructs

These are rejected with the documented messages and are not part of the language: floating-point literals and types, `int8 .. int32`, `uint16`, `uint32`, `string`, generic type arguments, arrays and index syntax, character literals, `for`, `$cls`, `$import`, `$stmac`, traits, `async`, the operators `/ = << >> ++ -- ** ? :` as expressions, compound assignment (`+=`), and member calls. Evidence: `diag/x_*`, `diag/g_*` (for example `diag/g_ternary`, `diag/g_increment`, `diag/g_member_call`, `diag/g_mod_assign_op`, `diag/g_pow_star_star`, `diag/g_shl_cpp`, `diag/g_shr_cpp`, `diag/g_xor_caret_caret`, `diag/g_slash_assign`).

## 9. Limits

| Rule | Limit | Behaviour at the limit | Evidence |
| :--- | :--- | :--- | :--- |
| `limit.ident` | 60 bytes per identifier | `ERR_BOOT_001 identifier longer than 60 bytes` | `limits/ident` |
| `limit.params` | 6 parameters, 6 call arguments | `more than 6 parameters`, `more than 6 call arguments` | `parse/r_seven_params`, `parse/r_seven_args` |
| `limit.loops` | 64 nested `$while` loops | the 65th is `ERR_BOOT_002 loops nested deeper than 64 levels` (line of that `$while`); sibling loops do not accumulate | `limits/nest`, `parse/a_loop_depth_sixty_four`, `parse/r_two_loop_depth_sixty_five`, `end_to_end/ctl_deep_nesting` |
| `limit.nest` | one combined nesting counter of 2000 units: each statement counts 1, each `{ }` block 1, and each expression level (the expression itself, each parenthesis, each unary operator, each call argument) 1 while it is open | `ERR_BOOT_002 nesting too deep` (the compiler never crashes on deep input). Measured: 1000 nested `$if` blocks are accepted and 1001 are not; `$ret ((...(1)...));` accepts 1998 parentheses and rejects 1999; 1998 chained unary `-` are accepted and 1999 are not. **(probe)** | generated nesting cases in `parse/run`, `diag/n_nesting_too_deep_parens` |
| `limit.symbols` | live symbols (functions, structs, buffers, fields, parameters, locals; every local of every function counts, nothing is ever removed) = half of the power-of-two table: 16,384 at the default arena; the table grows only at `--arena-mb 34` and above, to 32,768 live symbols for every larger arena | `ERR_BOOT_002 symbol table full; --arena-mb 34 enlarges it` (arena below 34) or `symbol table full (maximum 32768 live symbols)`; measured with `$buf` declarations plus `main`: 16,383 buffers accepted at the default arena and 16,384 rejected; 32,767 accepted at `--arena-mb 34` and 32,768 rejected at 64. **(probe)** | `limits/sym` |
| `limit.fixups` | 65,536 pending fix-up records at the default arena (scaled with the arena). One record is held for the call from the entry stub to `main` until `main` has been compiled, one per call to a function that is not yet defined, one per string literal use and one per `$buf` name use (each of the latter stays until the end of compilation) | `ERR_BOOT_002 patch table full; --arena-mb 34 enlarges it`. Measured: 65,535 forward calls in `main`, or 65,535 string-literal uses inside `main`, compile; 65,536 do not. **(probe)** | `limits/fixups`, `end_to_end/call_many_forward` |
| `limit.source` | 4 MiB of source at the default arena | `ERR_BOOT_002 source buffer full; --arena-mb <k> would suffice` (k computed exactly, or the maximum is stated) | `limits/src` |
| `limit.code` | 8 MiB of generated code at the default arena | `ERR_BOOT_002 code buffer full; --arena-mb <k> enlarges it` | `limits/code` |
| `limit.data` | 2 MiB of string data at the default arena | `ERR_BOOT_002 data buffer full; --arena-mb <k> enlarges it` | `limits/strings`, `lex.string.size` |
| `limit.names` | 1 MiB for the text of all function names | `ERR_BOOT_002 function name pool full (fixed 1 MiB; split the program)` (each name costs its length plus one byte; reachable only at `--arena-mb 34` or more, where more than 16,384 symbols fit). Measured at `--arena-mb 40` with `main` and functions named by 60 bytes: 17,189 such functions are accepted and 17,190 are rejected. **(probe)** | `declarations.inc:.Ldecl_pool_add` |
| `limit.buf` | each buffer end below 4 GiB | `ERR_BOOT_002 total $buf size exceeds 4 GiB` | `parse/r_two_buf_huge`, `limits/buf` |
| `limit.frame` | about 2^28 slots per function | `ERR_BOOT_002 function frame too large` (unreachable within the code limit) | `emitter.inc:.Lem_rbp_op` |
| `limit.arena` | one mapping for all regions | `ERR_BOOT_002 cannot map arena: errno 12` (out of memory) or `ERR_BOOT_006 cannot map arena: errno <n>` | `limits/ulimit` |

The capacity limits (symbols, fix-ups, source, code, data, names, frame) and their hint texts are implementation capacities of the primitive compiler; the language limits (identifier length, parameter and argument count, loop depth, string and literal forms, buffer sizes) are part of the language. See the waiver W2 in `bootstrap_compiler_contract.md`.

## 10. Diagnostics

### 10.1 Format

A compiler diagnostic is one line on standard error: `[ERR_BOOT_0nn] <message> (<source name>:<line>)` followed by LF, exit status 1. Host errors add the errno to the message: `<message>: errno <n>`. Messages are fixed strings; where text from the source appears, it is an identifier cut at 60 bytes (`function <name> is not defined`) or a token spelling. Control bytes (below 0x20 and 0x7F) in names are shown as `?` and a message longer than 300 bytes is cut and ends in `...`. Only four tags are used: `ERR_BOOT_001` (lexical, grammar, name, type-form, arity, redefinition and unsupported-construct errors), `ERR_BOOT_002` (capacity, nesting and arena errors), `ERR_BOOT_004` (an unresolved function, `main` missing, rel32 out of range), `ERR_BOOT_006` (host input/output errors). The complete table of messages generated from the compiler source is `platform/vdk/compiler/spec/primitive_messages.table`; the tests compare every message of the `diag` fixtures against the files of `diag/golden`.

### 10.2 Which line is reported

| Rule | Statement | Evidence |
| :--- | :--- | :--- |
| `diag.line.token` | Unless a rule below says otherwise, the line is the line of the token being examined when the error is detected: the first token that is not part of what has been consumed. For `expected ';'` after `$ret a` followed by a newline and `}`, that is the line of the `}`. **(probe)** | `diag/g_missing_semi_ret`, `diag/g_missing_semi_var`, `diag/g_missing_semi_expr`, `diag/g_unclosed_paren` |
| `diag.line.name` | `unknown name`, `a struct name is not a value`, `a function name is not a value (call it with arguments)`, `called name is not a function`, `field access on a value that is not a struct`, and the `ERR_BOOT_004 function <name> is not defined` reported at a call, use the line of the identifier. | `parse/r_unknown_name_line_of_name`, `diag/n_unknown_name_line_of_name`, `diag/n_undefined_function_first_call`, `parse/r_undefined_function_line_of_call` |
| `diag.line.args` | `wrong number of arguments in call` uses the line of the token after the closing `)` (the call has already been consumed). **(probe)** | `diag/n_arity_too_few`, `diag/n_arity_too_many`, `diag/n_arity_zero_given` |
| `diag.line.lex` | A lexical error uses the line where the offending token or construct starts: the opening of an unterminated block comment or string, the identifier, the number, the escape, the NUL byte, the invalid byte. | `lex/err_line_after_comments`, `lex/err_line_after_strings`, `lex/err_line_after_tabs`, `lex/lf_error_line`, `diag/l_line_*` |
| `diag.line.eof` | An error detected at the end of input (a block missing its `}`, a missing `main`, an end-of-file `expected ...`) uses the line number after the last LF (the last line if the file has no final LF). | `diag/p_*`, `diag/g_stray_close_brace` |
| `diag.line.return` | `missing return at the end of a non-void function` uses the line of the closing `}` of the function. | `diag/g_nonvoid_no_final_ret` |
| `diag.line.host` | Host errors (cannot open/read the source, cannot create/write the output, arena mapping) use line 0. | `diag/run` (host failures) |
| `diag.line.limit` | `loops nested deeper than 64 levels` uses the line of the 65th `$while`; capacity errors use the line of the token being lexed or the construct being compiled when the region filled. | `limits/nest`, `limits/sym` |

### 10.3 Message families

Each row lists the message(s), the tag, what triggers them and evidence. `<k>` is a number of MiB, `<n>` an errno, `<name>` an identifier, `<spelling>` a token spelling from the list at the end of the table.

| Family | Message | Tag | Trigger | Evidence |
| :--- | :--- | :-: | :--- | :--- |
| lexical | `NUL byte in source` | 001 | `lex.bytes.nul` | `lex/byte-nul-*` |
| lexical | `invalid character in source` | 001 | `lex.bytes.whitespace`, `lex.op.rejected` | `lex/lm_at`, `lex/byte_ctrl_zero_one` |
| lexical | `non-ASCII byte outside a string literal or comment` | 001 | `lex.bytes.nonascii` | `lex/byte_high_eighty` |
| lexical | `identifier longer than 60 bytes` | 001 | `lex.ident.length`, `lex.keyword.length` | `lex/id_len_sixty_one_rejected` |
| lexical | `dunder identifier (__x__) is not allowed in Vetra-0` | 001 | `lex.ident.dunder` | `lex/id_dunder_x` |
| lexical | `unknown $-keyword` | 001 | `lex.keyword.unknown` | `lex/kw_unknown_word` |
| lexical | `malformed integer literal` | 001 | `lex.int.*` | `lex/int_letters_after_digits` |
| lexical | `integer literal does not fit in 64 bits` | 001 | `lex.int.range` | `lex/int_two_pow_sixty_four_rejected` |
| lexical | `unterminated string literal`, `newline in string literal`, `invalid escape sequence in string literal` | 001 | `lex.string.*` | `lex/str_unterminated_eof`, `lex/str_newline_inside`, `lex/str_escape_q` |
| lexical | `unterminated block comment` | 001 | `lex.comment.unterminated` | `lex/block_unterminated` |
| lexical | `'/' is not an operator in Vetra-0; use // for floor division`, `'=' is not an operator in Vetra-0; use <- to assign and == to compare` | 001 | `lex.op.rejected` | `diag/g_slash`, `diag/g_assign_eq` |
| grammar | `expected <spelling>` | 001 | a required token is missing; `<spelling>` is `end of file`, `identifier`, `integer literal`, `string literal`, or the quoted source spelling of a keyword or operator (`'$fn'`, `'('`, `')'`, `'{'`, `'}'`, `'['`, `']'`, `';'`, `':'`, `','`, `'.'`, `'<-'`, `'->'`, ...) | `diag/g_missing_semi_ret`, `diag/g_var_no_init`, `diag/g_fn_name_not_string`, `diag/g_buf_no_size` |
| grammar | `expected an expression` | 001 | an operand is missing (`1 +;`, `f(1,)`, `load_u8()`, `<<`, a lone `;`) | `parse/r_empty_expr`, `parse/r_trailing_comma_arg`, `diag/g_operator_no_rhs`, `diag/g_empty_parens_expr` |
| grammar | `comparison operators cannot be chained` | 001 | `gram.relchain` | `parse/r_rel_chain` |
| grammar | `expected a declaration ($struct, $buf or $fn) at the top level` | 001 | `gram.toplevel` | `diag/g_toplevel_stmt` |
| grammar | `expected { or $if after $else`, `$else without a matching $if`, `a bare block is not a statement`, `declarations are not allowed inside a function body`, `unexpected end of file inside a block (missing })` | 001 | statement dispatch | `parse/r_else_bad`, `parse/r_stray_else`, `parse/r_bare_block`, `parse/r_decl_in_function`, `parse/r_missing_rbrace` |
| grammar | `the left side of <- must be a variable or a struct field` | 001 | assignment to a literal, call, buffer, function, parenthesized or other non-variable target | `parse/r-assign-*`, `diag/g_assign_to_*` |
| grammar | `$break outside of a loop`, `$continue outside of a loop`, `a void function cannot return a value`, `a non-void function must return a value`, `missing return at the end of a non-void function` | 001 | `stmt.while`, `decl.fn.void`, `decl.fn.return` | see those rules |
| names | `unknown name`, `a struct name is not a value`, `a function name is not a value (call it with arguments)`, `called name is not a function`, `unknown struct field`, `field access on a value that is not a struct`, `field assignment on a value that is not a struct`, `addr_of needs the name of a local variable or parameter` | 001 | section 4, section 5.6 | `parse/r-unknown-name-*`, `parse/r-field-*` |
| names | `redefinition of a parameter or local variable in the same function` | 001 | `scope.noshadow` | `parse/r_redef_var` |
| names | `name is already declared`, `function name is already declared as something else`, `function is defined twice`, `duplicate struct field`, `name is a reserved type name`, `function name is reserved for an intrinsic`, `function name is not a valid identifier` | 001 | `name.global`, `name.reserved`, `name.fn.string` | `parse/r-redef-*`, `parse/r-reserved-*`, `parse/r-fn-invalid-name-*` |
| types | `unknown type name`, `unsupported Language-1 type: <name>`, `unsupported Language-1 construct: generic type arguments`, `unsupported Language-1 construct: floating-point literal`, `void is not a valid variable type`, `void is not a valid parameter type`, `void is not a valid field type`, `buffer element type must be uint8`, `buffer size must be at least 1` | 001 | `gram.type`, `decl.buf` | `parse/r-unknown-type-*`, `parse/r-type-*`, `parse/r-void-*`, `parse/r-buf-*` |
| arity | `wrong number of arguments in call`, `wrong number of arguments for an intrinsic`, `more than 6 call arguments`, `more than 6 parameters` | 001 | calls, intrinsics, `$sys_*`, declarations | `parse/r-arity-*`, `parse/r-intrinsic-arity-*`, `parse/r-sys-arity-*`, `parse/r-seven-*` |
| internal | `internal error: buffer differs from the declaration pre-scan`, `internal error: function signature differs from the declaration pre-scan` | 001 | defensive checks between the pre-scan and the main pass; no committed test and no known input reaches them | (none) |
| resolution | `function <name> is not defined` | 004 | a called name is not a function declared in the file (at the call); also the end-of-compilation check | `parse/r_four_undefined_function`, `diag/p_unresolved_call` |
| resolution | `function main is not defined` | 004 | `name.main` | `parse/r_four_main_missing`, `diag/p_no_main` |
| resolution | `rel32 displacement out of range`, `corrupt fix-up record` | 004 | a branch distance that does not fit in 32 bits (unreachable below the 8 MiB code limit at any supported arena); an inconsistent fix-up record (defensive) | `bytes/run` (driver tests of `prim_patch_rel32`) |
| capacity | `loops nested deeper than 64 levels`, `nesting too deep`, `total $buf size exceeds 4 GiB`, `function frame too large`, `struct field index too large`, `function name pool full (fixed 1 MiB; split the program)` | 002 | section 9 | `limits/*` |
| capacity | `<region> full; --arena-mb <k> would suffice`, `<region> full; --arena-mb <k> enlarges it`, `<region> full; --arena-mb 64 is the maximum`, `symbol table full (maximum 32768 live symbols)`, `source is <n> bytes; --arena-mb 64 is the maximum and is not enough` | 002 | `<region>` is one of `source buffer`, `symbol table`, `code buffer`, `patch table`, `data buffer`; the rules for `<k>` are in `diagnostics.inc:prim_fail_region_need` | `limits/src`, `limits/sym`, `limits/fixups`, `limits/code` |
| capacity | `cannot map arena: errno 12` | 002 | `mmap` of the arena fails with ENOMEM | `limits/ulimit` |
| host | `cannot open source file: errno <n>`, `cannot read source file: errno <n>`, `cannot create output file: errno <n>`, `cannot write output file: errno <n>`, `cannot stat output file: errno <n>`, `cannot set output file mode: errno <n>`, `cannot close output file: errno <n>`, `cannot map arena: errno <n>` (other than 12), `cannot write the token dump to stdout` (debug build) | 006 | host input/output failure | `diag/run`, `limits/ulimit` |

The statements in the table that name a family without a single fixture are covered by the fixtures listed in the Evidence column; every message of the first three tags except the two "internal" lines, the two "resolution" defensive lines and the capacity lines that need multi-megabyte inputs appear in `tests/platform/vdk/seed/diag/golden`.

## 11. Probes

Every probe was compiled with a release build and run. "Body" probes are wrapped as `$fn:"main"() -> int64 { <body> }`; a probe that already defines `main` is used as written; `@@` separates top-level declarations from the body; `<LF>` is a line feed and `<FF>` a form feed; every probe file ends with one line feed; the `p:` prefix distinguishes a probe id from a rule id. "rc=n" is the program's exit status; "trap" means exit status 1 with `vetra: runtime trap (arithmetic)` on standard error; "err" is `tag line message` of the diagnostic (source name omitted).

| Id | Probe | Result |
| :--- | :--- | :--- |
| `p:typ.lit.adopt.cmp` | `$var: uint64 big <- 0x8000000000000000; $ret 5 < big;` | rc=1 |
| `p:typ.lit.adopt.cmp.right` | `$var: uint64 big <- 0x8000000000000000; $ret big > 5;` | rc=1 |
| `p:typ.lit.two.stay` | `$var: uint64 big <- 0x8000000000000000; $ret (2 + 3) < big;` | rc=1 |
| `p:typ.lit.neg.vs.uint8` | `$var: uint8 b <- 3; $ret -1 < b;` | rc=0 |
| `p:typ.lit.neg.vs.int64` | `$var: int64 b <- 3; $ret -1 < b;` | rc=1 |
| `p:typ.lit.lit.signed` | `$ret -1 < 3;` | rc=1 |
| `p:typ.lit.div.adopt` | `$var: uint64 big <- 0xFFFFFFFFFFFFFFFF; $ret 7 // big;` | rc=0 |
| `p:typ.cmp.left.int64.signed` | `$var: uint64 u <- 5; $var: int64 n <- -1; $ret n < u;` | rc=1 |
| `p:typ.cmp.left.uint64.unsigned` | `$var: uint64 u <- 5; $var: int64 n <- -1; $ret u < n;` | rc=1 |
| `p:typ.cmp.int64.vs.uint64.top` | `$var: uint64 u <- 0x8000000000000000; $var: int64 n <- 5; $ret n < u;` | rc=0 |
| `p:typ.div.signed.floor` | `$var: int64 n <- -7; $ret n // 2;` | rc=252 |
| `p:typ.mod.signed.floor` | `$var: int64 n <- -7; $ret n % 3;` | rc=2 |
| `p:typ.mod.signed.negdivisor` | `$var: int64 n <- 7; $ret n % -3 + 10;` | rc=8 |
| `p:typ.div.unsigned` | `$var: uint64 big <- 0xFFFFFFFFFFFFFFFE; $ret big // 2 == 0x7FFFFFFFFFFFFFFF;` | rc=1 |
| `p:typ.mod.unsigned` | `$var: uint64 big <- 0xFFFFFFFFFFFFFFFE; $ret big % 10;` | rc=4 |
| `p:trap.div.zero` | `$var: int64 z <- 0; $ret 5 // z;` | trap |
| `p:trap.mod.zero.unsigned` | `$var: uint64 z <- 0; $ret 5 % z;` | trap |
| `p:trap.div.min` | `$var: int64 m <- 0x8000000000000000; $var: int64 d <- -1; $ret m // d;` | trap |
| `p:trap.mod.min` | `$var: int64 m <- 0x8000000000000000; $var: int64 d <- -1; $ret m % d;` | trap |
| `p:trap.unsigned.min.ok` | `$var: uint64 m <- 0x8000000000000000; $var: uint64 d <- 0xFFFFFFFFFFFFFFFF; $ret m // d;` | rc=0 |
| `p:typ.shr.int64.arith` | `$var: int64 n <- -16; $ret (n >&s 2) + 100;` | rc=96 |
| `p:typ.shr.uint64.logical` | `$var: uint64 n <- 0xFFFFFFFFFFFFFFF0; $ret n >&s 60;` | rc=15 |
| `p:typ.shr.uint8.logical` | `$var: uint8 n <- 200; $ret n >&s 1;` | rc=100 |
| `p:typ.shr.lit.arith` | `$ret (-16 >&s 2) + 100;` | rc=96 |
| `p:typ.shl.count.masked` | `$var: int64 s <- 70; $ret 1 <&s s;` | rc=64 |
| `p:typ.shl.lit.result.stays.lit` | `$var: uint64 big <- 0x8000000000000000; $var: int64 s <- 0; $ret (1 <&s s) < big;` | rc=1 |
| `p:typ.shl.int64.result` | `$var: uint64 big <- 0x8000000000000000; $var: int64 s <- 0; $var: int64 one <- 1; $ret (one <&s s) < big;` | rc=0 |
| `p:nar.uint8.expr.not.narrowed` | `$var: uint8 d <- 200; $ret d + 100;` | rc=44 |
| `p:nar.uint8.expr.value` | `$var: uint8 d <- 200; $var: int64 e <- d + 100; $ret e - 256;` | rc=44 |
| `p:nar.uint8.assign` | `$var: uint8 d <- 200; d <- d + 100; $ret d;` | rc=44 |
| `p:nar.uint8.init` | `$var: uint8 d <- 300; $ret d;` | rc=44 |
| `p:nar.bool.init` | `$var: bool b <- 256; $ret b;` | rc=1 |
| `p:nar.bool.assign` | `$var: bool b <- 0; $var: int64 x <- 5; b <- x; $ret b;` | rc=1 |
| `p:nar.unary.minus.uint8` | `$var: uint8 d <- 5; $ret -d + 261;` | rc=0 |
| `p:nar.unary.minus.bool` | `$var: bool b <- true; $ret -b + 11;` | rc=10 |
| `p:nar.unary.not.uint8` | `$var: uint8 d <- 5; $ret (~d) + 6;` | rc=0 |
| `p:nar.bang.bool` | `$var: bool b <- !5; $ret b + 3;` | rc=3 |
| `p:nar.bool.arith.not.narrowed` | `$var: bool t <- true; $ret t + t;` | rc=2 |
| `p:ptr.diff.signed` | `$buf[uint8:64] mem; @@ $var: ptr p <- mem; $var: ptr q <- mem + 8; $ret (p - q) < 0;` | rc=1 |
| `p:ptr.int.plus.ptr` | `$buf[uint8:64] mem; @@ $var: ptr p <- mem; $var: int64 i <- 8; $var: ptr q <- i + p; $ret q - p;` | rc=8 |
| `p:ptr.minus.int` | `$buf[uint8:64] mem; @@ $var: ptr p <- mem; $var: ptr q <- p + 8; $var: ptr r <- q - 3; $ret r - p;` | rc=5 |
| `p:ptr.cmp.unsigned` | `$buf[uint8:64] mem; @@ $var: ptr p <- mem; $var: ptr q <- p + 8; $ret (q - 3) < p;` | rc=0 |
| `p:ptr.cmp.unsigned.high` | `$var: ptr p <- 0 - 1; $ret p < 5;` | rc=0 |
| `p:ptr.plus.uint8` | `$buf[uint8:64] mem; @@ $var: ptr p <- mem; $var: uint8 u <- 3; $var: ptr q <- u + p; $ret q - p;` | rc=3 |
| `p:ptr.plus.ptr.is.ptr` | `$buf[uint8:64] mem; @@ $var: ptr p <- mem; $var: ptr q <- p + 4; $ret (q + q) - q - p;` | rc=4 |
| `p:ptr.minus.neg.diff` | `$var: ptr q <- 100; $var: ptr p <- 0 - 5; $ret (p - q) < 5;` | rc=1 |
| `p:str.alias` | `$struct:S { int64 a; int64 b; } $buf[uint8:64] mem; $fn:"main"() -> int64 { $var: S s <- mem; $var: S t <- s; s.a <- 5; t.b <- 9; $ret s.a * 10 + s.b + load_i64(mem + 8) * 100; } $fn:"unused"() { }` | rc=191 |
| `p:str.field.narrow` | `$struct:S { uint8 a; bool b; int64 c; } $buf[uint8:64] mem; $fn:"main"() -> int64 { $var: S s <- mem; s.a <- 513; s.b <- 7; s.c <- 1000; $ret s.a * 10 + s.b + s.c - 1000; } $fn:"unused"() { }` | rc=11 |
| `p:str.diff` | `$struct:S { int64 a; int64 b; } $buf[uint8:64] mem; $fn:"main"() -> int64 { $var: S s <- mem; $var: S t <- mem + 8; $ret t - s; } $fn:"unused"() { }` | rc=8 |
| `p:str.cmp.unsigned` | `$struct:S { int64 a; int64 b; } $buf[uint8:64] mem; $fn:"main"() -> int64 { $var: S s <- mem; $var: S t <- mem + 8; $ret t < s; } $fn:"unused"() { }` | rc=0 |
| `p:str.plus.int.is.struct` | `$struct:S { int64 a; } $fn:"main"() -> int64 { $var: S s <- 0 - 8; $var: int64 i <- 0; $ret (s + i) < 5; }` | rc=0 |
| `p:str.int.plus.struct.is.int64` | `$struct:S { int64 a; } $fn:"main"() -> int64 { $var: S s <- 0 - 8; $var: int64 i <- 0; $ret (i + s) < 5; }` | rc=1 |
| `p:str.int.plus.ptr.is.ptr` | `$var: ptr s <- 0 - 8; $var: int64 i <- 0; $ret (i + s) < 5;` | rc=0 |
| `p:str.recursive.types` | `$struct:A { B x; int64 v; } $struct:B { A y; int64 w; } $buf[uint8:64] mem; $fn:"main"() -> int64 { $var: A a <- mem; $var: B b <- mem + 16; a.x <- b; b.y <- a; b.w <- 3; $ret load_i64(a.x + 8); } $fn:"unused"() { }` | rc=3 |
| `p:str.chain.rejected` | `$struct:N { N next; int64 v; } $buf[uint8:32] m; $fn:"main"() -> int64 { $var: N a <- m; a.next <- a; $ret a.next.v; } $fn:"unused"() { }` | err 1 1 expected ';' |
| `p:str.field.of.field.var` | `$struct:N { N next; int64 v; } $buf[uint8:32] m; $fn:"main"() -> int64 { $var: N a <- m; a.next <- a; $var: N b <- a.next; b.v <- 9; $ret a.v; } $fn:"unused"() { }` | rc=9 |
| `p:scope.inner.visible` | `$var: int64 a <- 1; $if (a) { $var: int64 b <- 2; a <- a + b; } $ret a;` | rc=3 |
| `p:scope.inner.invisible` | `$var: int64 a <- 1; $if (a) { $var: int64 b <- 2; } $ret b;` | err 1 1 unknown name |
| `p:scope.shadow.rejected` | `$var: int64 a <- 1; $if (a) { $var: int64 a <- 2; } $ret a;` | err 1 1 redefinition of a parameter or local variable in the same function |
| `p:scope.after.block.reuse` | `$var: int64 a <- 1; $while (a < 3) { $var: int64 t <- a; a <- a + 1; } $var: int64 t <- 9; $ret t;` | rc=9 |
| `p:scope.sibling.reuse` | `$var: int64 a <- 0; $if (a) { $var: int64 b <- 2; } $else { $var: int64 b <- 5; a <- b; } $ret a + 1;` | rc=6 |
| `p:scope.init.before.decl` | `$var: int64 x <- x; $ret 0;` | err 1 1 unknown name |
| `p:scope.local.like.type` | `$var: int64 int64 <- 1; $ret int64;` | rc=1 |
| `p:call.name.is.fn.always` | `$var: int64 x <- 1; $ret x();` | err 1 1 called name is not a function |
| `p:intr.store.yields.ptr` | `$buf[uint8:8] m; @@ $var: ptr r <- store_u8(m, 1); $ret r - m;` | rc=0 |
| `p:scope.local.like.buf` | `$buf[uint8:8] x; $fn:"main"() -> int64 { $var: int64 x <- 1; $ret x; }` | rc=1 |
| `p:call.arg.order` | `$buf[uint8:8] m; $fn:"w"(int64 v) -> int64 { store_u8(m, load_u8(m) * 10 + v); $ret v; } $fn:"f"(int64 a, int64 b) -> int64 { $ret a * 100 + b; } $fn:"main"() -> int64 { $var: int64 r <- f(w(1), w(2)); $ret load_u8(m); }` | rc=12 |
| `p:call.true.uncallable` | `$fn:"true"() -> int64 { $ret 1; } $fn:"main"() -> int64 { $ret true(); }` | err 1 1 expected ';' |
| `p:intr.name.reserved` | `$fn:"load_u8"() -> int64 { $ret 0; } $fn:"main"() -> int64 { $ret 0; }` | err 1 1 function name is reserved for an intrinsic |
| `p:decl.forward.call` | `$fn:"main"() -> int64 { $ret g(); }<LF>$fn:"g"() -> int64 { $ret 6; }` | rc=6 |
| `p:decl.forward.struct` | `$fn:"main"() -> int64 { $var: S s <- 0; $ret 1; }<LF>$struct:S { int64 a; }` | rc=1 |
| `p:decl.forward.buf` | `$fn:"main"() -> int64 { $ret load_u8(mem + 1); }<LF>$buf[uint8:8] mem;` | rc=0 |
| `p:decl.prescan.lex.first` | `$fn:"main"() -> int64 { $ret 1 }<LF>$fn:"g"() -> int64 { $ret 0x; }` | err 1 2 malformed integer literal |
| `p:decl.prescan.unreadable` | `$fn:"main"() -> int64 { $ret g(); }<LF>$fn:"g"(int64 a b) -> int64 { $ret 1; }` | err 4 1 function g is not defined |
| `p:ret.last.must.be.ret` | `$if (1) { $ret 1; } $else { $ret 2; }` | err 1 1 missing return at the end of a non-void function |
| `p:ret.void.zero` | `$fn:"main"() -> int64 { $ret g() + 5; }<LF>$fn:"g"() { }` | rc=5 |
| `p:ret.void.value` | `$fn:"main"() -> int64 { $ret 1; }<LF>$fn:"g"() { $ret 2; }` | err 1 2 a void function cannot return a value |
| `p:call.arity.line` | `$fn:"f"(int64 a) -> int64 { $ret a; }<LF>$fn:"main"() -> int64 { $ret f(1, 2)<LF> ; }` | err 1 3 wrong number of arguments in call |
| `p:call.undefined.line` | `$fn:"main"() -> int64 { $ret<LF> nosuch(1); }` | err 4 2 function nosuch is not defined |
| `p:scope.local.like.fn` | `$fn:"main"() -> int64 { $var: int64 f <- 1; $ret f + f(); }<LF>$fn:"f"() -> int64 { $ret 2; }` | rc=3 |
| `p:lex.ident.61` | `$var: int64 aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa <- 1; $ret 0;` | err 1 1 identifier longer than 60 bytes |
| `p:lex.dunder` | `$var: int64 __x__ <- 1; $ret 0;` | err 1 1 dunder identifier (__x__) is not allowed in Vetra-0 |
| `p:lex.keyword.unknown` | `$foo;` | err 1 1 unknown $-keyword |
| `p:lex.dollar.alone` | `$ ;` | err 1 1 unknown $-keyword |
| `p:lex.int.overflow` | `$ret 18446744073709551616;` | err 1 1 integer literal does not fit in 64 bits |
| `p:lex.int.malformed.suffix` | `$ret 12ab;` | err 1 1 malformed integer literal |
| `p:lex.int.malformed.prefix` | `$ret 0x;` | err 1 1 malformed integer literal |
| `p:lex.int.malformed.upper` | `$ret 0X1;` | err 1 1 malformed integer literal |
| `p:lex.int.malformed.underscore` | `$ret 1__0;` | err 1 1 malformed integer literal |
| `p:lex.int.malformed.binary.digit` | `$ret 0b2;` | err 1 1 malformed integer literal |
| `p:lex.string.unterminated.line` | `$ret load_u8("abc);` | err 1 1 newline in string literal |
| `p:lex.string.newline` | `$ret load_u8("a<LF>b");` | err 1 1 newline in string literal |
| `p:lex.string.escape` | `$ret load_u8("\q");` | err 1 1 invalid escape sequence in string literal |
| `p:lex.string.escape.hex` | `$ret load_u8("\x4");` | err 1 1 invalid escape sequence in string literal |
| `p:lex.comment.unterminated` | `$ret 1; /? never closed` | err 1 1 unterminated block comment |
| `p:lex.slash` | `$ret 4 / 2;` | err 1 1 '/' is not an operator in Vetra-0; use // for floor division |
| `p:lex.equals` | `$var: int64 a <- 1; $if (a = 1) { }` | err 1 1 '=' is not an operator in Vetra-0; use <- to assign and == to compare |
| `p:lex.char.invalid` | `$ret 1 @ 2;` | err 1 1 invalid character in source |
| `p:lex.char.formfeed` | `$ret 1;<FF>` | err 1 1 invalid character in source |
| `p:lex.char.high` | `$ret 1 é;` | err 1 1 non-ASCII byte outside a string literal or comment |
| `p:lex.shift.cpp` | `$ret 1 << 2;` | err 1 1 expected an expression |
| `p:syn.expected.semicolon` | `$ret 1` | err 1 1 expected ';' |
| `p:syn.expected.expression` | `$ret ;` | err 1 1 a non-void function must return a value |
| `p:syn.expected.expression.2` | `$ret 1 +;` | err 1 1 expected an expression |
| `p:syn.chain` | `$ret 1 < 2 < 3;` | err 1 1 comparison operators cannot be chained |
| `p:syn.float.literal` | `$ret 1.5;` | err 1 1 unsupported Language-1 construct: floating-point literal |
| `p:syn.type.float` | `$var: float32 x <- 1; $ret 1;` | err 1 1 unsupported Language-1 type: float32 |
| `p:syn.type.int32` | `$var: int32 x <- 1; $ret 1;` | err 1 1 unsupported Language-1 type: int32 |
| `p:syn.type.generic` | `$var: Foo<int64> x <- 1; $ret 1;` | err 1 1 unsupported Language-1 construct: generic type arguments |
| `p:syn.type.unknown` | `$var: Foo x <- 1; $ret 1;` | err 1 1 unknown type name |
| `p:syn.void.var` | `$var: void x <- 1; $ret 1;` | err 1 1 void is not a valid variable type |
| `p:syn.stmt.else` | `$else { } $ret 1;` | err 1 1 $else without a matching $if |
| `p:syn.stmt.else.bad` | `$if (1) { } $else 5; $ret 1;` | err 1 1 expected { or $if after $else |
| `p:syn.stmt.bareblock` | `{ } $ret 1;` | err 1 1 a bare block is not a statement |
| `p:syn.stmt.decl` | `$fn:"x"() { } $ret 1;` | err 1 1 declarations are not allowed inside a function body |
| `p:syn.stmt.eof` | `$fn:"main"() -> int64 { $ret 1;` | err 1 2 unexpected end of file inside a block (missing }) |
| `p:syn.break.outside` | `$break; $ret 1;` | err 1 1 $break outside of a loop |
| `p:syn.continue.outside` | `$continue; $ret 1;` | err 1 1 $continue outside of a loop |
| `p:syn.ret.value.void` | `$fn:"main"() { $ret 1; }` | err 1 1 a void function cannot return a value |
| `p:syn.ret.missing.value` | `$ret;` | err 1 1 a non-void function must return a value |
| `p:syn.ret.missing.ret` | `$var: int64 a <- 1;` | err 1 1 missing return at the end of a non-void function |
| `p:syn.lhs.literal` | `5 <- 3; $ret 1;` | err 1 1 the left side of <- must be a variable or a struct field |
| `p:syn.lhs.buf` | `$buf[uint8:4] b; $fn:"main"() -> int64 { b <- 3; $ret 1; }` | err 1 1 the left side of <- must be a variable or a struct field |
| `p:syn.lhs.unknown` | `nosuch <- 3; $ret 1;` | err 1 1 unknown name |
| `p:syn.field.nonstruct.read` | `$var: int64 x <- 1; $ret x.f;` | err 1 1 field access on a value that is not a struct |
| `p:syn.field.nonstruct.write` | `$var: int64 x <- 1; x.f <- 3; $ret 1;` | err 1 1 field assignment on a value that is not a struct |
| `p:syn.field.unknown` | `$struct:S { int64 a; } $fn:"main"() -> int64 { $var: S x <- 0; $ret x.zz; }` | err 1 1 unknown struct field |
| `p:syn.name.unknown` | `$ret zz;` | err 1 1 unknown name |
| `p:syn.name.struct` | `$struct:S { int64 a; } $fn:"main"() -> int64 { $ret S; }` | err 1 1 a struct name is not a value |
| `p:syn.name.function` | `$fn:"g"() -> int64 { $ret 1; } $fn:"main"() -> int64 { $ret g; }` | err 1 1 a function name is not a value (call it with arguments) |
| `p:syn.call.arity` | `$fn:"g"(int64 a) -> int64 { $ret a; } $fn:"main"() -> int64 { $ret g(); }` | err 1 1 wrong number of arguments in call |
| `p:syn.call.seven` | `$fn:"g"(int64 a) -> int64 { $ret a; } $fn:"main"() -> int64 { $ret g(1,2,3,4,5,6,7); }` | err 1 1 more than 6 call arguments |
| `p:syn.call.local` | `$var: int64 x <- 1; $ret x();` | err 1 1 called name is not a function |
| `p:syn.intrinsic.arity` | `$ret load_u8(1, 2);` | err 1 1 wrong number of arguments for an intrinsic |
| `p:syn.sys.arity` | `$ret $sys_exit();` | err 1 1 wrong number of arguments for an intrinsic |
| `p:syn.addrof` | `$ret addr_of(3);` | err 1 1 addr_of needs the name of a local variable or parameter |
| `p:decl.top.level` | `$var: int64 x <- 1; $fn:"main"() { }` | err 1 1 expected a declaration ($struct, $buf or $fn) at the top level |
| `p:decl.struct.dup.field` | `$struct:S { int64 a; int64 a; } $fn:"main"() { }` | err 1 1 duplicate struct field |
| `p:decl.struct.void.field` | `$struct:S { void a; } $fn:"main"() { }` | err 1 1 void is not a valid field type |
| `p:decl.struct.dup` | `$struct:S { int64 a; } $struct:S { int64 a; } $fn:"main"() { }` | err 1 1 name is already declared |
| `p:decl.reserved.struct` | `$struct:int64 { int64 a; } $fn:"main"() { }` | err 1 1 name is a reserved type name |
| `p:decl.reserved.fn` | `$fn:"int64"() -> int64 { $ret 0; } $fn:"main"() { }` | err 1 1 name is a reserved type name |
| `p:decl.reserved.buf` | `$buf[uint8:8] ptr; $fn:"main"() { }` | err 1 1 name is a reserved type name |
| `p:decl.buf.elem` | `$buf[int64:8] b; $fn:"main"() { }` | err 1 1 buffer element type must be uint8 |
| `p:decl.buf.zero` | `$buf[uint8:0] b; $fn:"main"() { }` | err 1 1 buffer size must be at least 1 |
| `p:decl.buf.big` | `$buf[uint8:4294967296] b; $fn:"main"() { }` | err 2 1 total $buf size exceeds 4 GiB |
| `p:decl.buf.dup` | `$buf[uint8:8] b; $buf[uint8:8] b; $fn:"main"() { }` | err 1 1 name is already declared |
| `p:decl.fn.name.invalid` | `$fn:"a b"() { } $fn:"main"() { }` | err 1 1 function name is not a valid identifier |
| `p:decl.fn.name.dunder` | `$fn:"__x__"() { } $fn:"main"() { }` | err 1 1 function name is not a valid identifier |
| `p:decl.fn.name.string` | `$fn:main() { }` | err 1 1 expected string literal |
| `p:decl.fn.twice` | `$fn:"main"() { } $fn:"main"() { }` | err 1 1 function is defined twice |
| `p:decl.fn.six` | `$fn:"main"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) { }` | err 1 1 more than 6 parameters |
| `p:decl.fn.void.param` | `$fn:"main"(void a) { }` | err 1 1 void is not a valid parameter type |
| `p:decl.fn.dup.param` | `$fn:"main"(int64 a, int64 a) { }` | err 1 1 redefinition of a parameter or local variable in the same function |
| `p:decl.fn.clash.struct` | `$struct:S { int64 a; } $fn:"S"() { } $fn:"main"() { }` | err 1 1 function name is already declared as something else |
| `p:decl.fn.clash.buf` | `$buf[uint8:8] f; $fn:"f"() { } $fn:"main"() { }` | err 1 1 function name is already declared as something else |
| `p:decl.main.missing` | `$fn:"x"() { }` | err 4 2 function main is not defined |
| `p:decl.main.case` | `$fn:"Main"() { }` | err 4 2 function main is not defined |

## 12. Discrepancies

These are places where a document, a comment or a test description of the repository disagrees with the compiler source or with the behaviour observed. The source and the passing tests are authoritative for this document.

| Id | Where | What it says | What the compiler does |
| :--- | :--- | :--- | :--- |
| `disc.readme.undefined-line` | `platform/vdk/seed/README.md`, deviation 5 | The diagnostic line for an undefined function is the end of the file. | A call of an undefined function is reported at the line of the call (first call), by the expression parser (`expressions.inc:.Lexpr_ic_unknown`); the test `diag/n_undefined_function_first_call` expects line 3. Only a missing `main` (and the defensive end-of-compilation check) uses the end-of-file line. |
| `disc.interfaces.keywords` | `platform/vdk/seed/INTERFACES.md`, lexer section | The keyword table is built from 17 strings. | `lexer.inc` builds 18 entries (16 `$` keywords plus `true` and `false`; constant `LEX_NKW`). |
| `disc.diag.format.status` | `tests/platform/vdk/seed/diag/FORMAT.md`, "Status" paragraph | Parser messages expose internal token-kind names (`expected OP_SEMI`, `expected IDENT`) and the same fault is worded two ways. | Messages use source spellings (`expected ';'`, `expected identifier`); `wrong number of arguments for an intrinsic` is the only intrinsic arity wording; the goldens in `diag/golden` agree with the source. The paragraph is out of date. |
| `disc.readme.fixups` | `platform/vdk/seed/README.md`, deviation 3 | The fix-up table holds 65,535 forward calls. | True only when the program has no string-literal or `$buf` uses: every such use also takes one record until the end of compilation, and the entry stub's call to `main` holds one record until `main` ends (`limit.fixups`). |
| `disc.definitions.typeword` | `platform/vdk/seed/src/definitions.inc`, comment at `SYM_TYPE` | The struct symbol id is stored in the high 32 bits. | The high 32 bits hold the symbol id plus one (`expressions.inc:prim_pack_type`); zero means no struct. Not observable. |
| `disc.messages.table` | `platform/vdk/compiler/spec/primitive_messages.table` | Lists `cannot chmod output file: errno <n>` among the output errors. | The output writer used by the pipeline (`elf_writer.inc:prim_elf_write`) reports `cannot stat output file` and `cannot set output file mode`; `cannot chmod output file` belongs to `output.inc:prim_out_file`, which only the debug option `--write-source` calls. |

## 13. Quirks found

Behaviour that looks unintended (candidate defects) or surprising. None of it contradicts a committed test; each is reproducible with the given program. A replacement compiler must nevertheless reproduce them (`bootstrap_compiler_contract.md`, section 3) until the primitive compiler itself is changed by a fix that has a failing test first.

| Id | Behaviour | Reproducer (body of `main`, unless a full program) | Result |
| :--- | :--- | :--- | :--- |
| Q1 | A shift whose left operand is a literal has the type "literal", which then adopts the type of the next operand, so the signedness of the following comparison depends on the right-hand side. | `$var: uint64 big <- 0x8000000000000000; $var: int64 s <- 0; $ret (1 <&s s) < big;` and the same with `int64 one <- 1; (one <&s s)` | 1 and 0 |
| Q2 | `int + struct` is an `int64`, while `struct + int` is a struct and `int + ptr` is a `ptr`; the three differ in signedness of later comparisons. | `$struct:S { int64 a; } $fn:"main"() -> int64 { $var: S s <- 0 - 8; $var: int64 i <- 0; $ret (i + s) < 5; }` against `(s + i) < 5` | 1 and 0 |
| Q3 | `int - ptr` takes the type of its left operand (`uint8 - ptr` is `uint8`, `0 - ptr` is `ptr`), unlike `ptr - ptr`. | `$var: uint8 u <- 3; $var: ptr p <- 100; $ret (u - p) < 5;` | 0 (unsigned compare of 2^64-97) |
| Q4 | A function may be named `true` or `false` (the name is a string) but can never be called. | `$fn:"true"() -> int64 { $ret 1; } $fn:"main"() -> int64 { $ret true(); }` | `expected ';'` at line 1 |
| Q5 | A void call, and `store_u8`/`store_i64` (type `void`), are accepted wherever a value is expected. A void function yields 0; `store_*` yields the pointer. | `$fn:"g"() { } $fn:"main"() -> int64 { $ret g() + 5; }`; `$buf[uint8:8] m; ... $var: ptr r <- store_u8(m, 1); $ret r - m;` | 5 and 0 |
| Q6 | A non-void function must end with a `$ret` statement textually; a final `$if`/`$else` in which every branch returns, or `$while (1)`, is rejected. | `$if (1) { $ret 1; } $else { $ret 2; }` | `missing return at the end of a non-void function` |
| Q7 | A local, parameter or struct name may equal a type name or a global buffer/function name (`$var: int64 int64 <- 1;`); in a call position the global function still wins. | `$var: int64 int64 <- 1; $ret int64;` | 1 |
| Q8 | A function declaration the pre-scan cannot read makes a call before its definition report `function <name> is not defined` instead of the declaration's own error. | `$fn:"main"() -> int64 { $ret g(); }\n$fn:"g"(int64 a b) -> int64 { $ret 1; }` | `ERR_BOOT_004 function g is not defined` at line 1 |
| Q9 | The shift tokens are recognized from three bytes only, with no check of the following byte: `a <&sb` is `a <&s b`. | `$var: int64 a <- 1; $var: int64 b <- 2; $ret a <&sb;` | rc=4 |
| Q10 | The error line of `wrong number of arguments in call` is the line of the token after the call, not the call. | `$fn:"f"(int64 a) -> int64 { $ret a; }\n$fn:"main"() -> int64 { $ret f(1, 2)\n ; }` | line 3 |
| Q11 | Unary minus of a literal is not folded: `-1` costs `mov eax,1 ; neg rax`, and `-9223372036854775808` is `mov rax, 0x8000000000000000 ; neg rax`. | `--dump-code` of `$ret -1;` | see `primitive_code_layout.md`, section 5 |
| Q12 | The 2 MiB string pool counts every string literal of the file, function-name literals included, during the pre-scan, so the largest single literal depends on the other literals. | `limits/strings` and `lex.string.size` | 2,097,146 accepted, 2,097,147 rejected for a program whose only other literal is `"main"` |
| Q13 | All code after a `$ret` is still compiled, and each `$ret` emits a `jmp rel32` to the epilogue even when it is the last statement (`E9 00 00 00 00`). | `$fn:"main"() -> int64 { $ret 7; }` | see `primitive_code_layout.md`, section 3 |

No defect was found in the compiler's accepted-language semantics that contradicts the tests; Q1 to Q3, Q5, Q6 and Q8 are the candidates most likely to be considered bugs by an owner.
