# Lexer test layer: `--dump-tokens` format and file layout

`primitive NAME.vtra -o out --dump-tokens [--eol-semicolons]` prints one line per token to stdout and ends with an `EOF` line.
Fields are separated by single spaces:

| Token | Line |
| :--- | :--- |
| IDENT | `IDENT <line> 0x<FNV-1a64, 16 lowercase hex digits> <name>` |
| INT | `INT <line> <decimal value, unsigned 64-bit>` (values >= 2^63 wrap, e.g. `0xFFFF_FFFF_FFFF_FFFF` prints 18446744073709551615) |
| STR | `STR <line> <decoded length> "<escaped text>"` ; text escapes: `\n \t \r \\ \" \0`, any other byte < 0x20, 0x7F or >= 0x80 as `\xHH` (uppercase) |
| keyword / operator | `<NAME> <line>` where NAME is the `T_` constant without prefix (`KW_FN`, `OP_SHL`, ...); `true`/`false` are `KW_TRUE`/`KW_FALSE` |
| end | `EOF <line>` (line after the last LF, or the last line if there is no final LF) |

Lines count LF only (CR is whitespace, so CRLF == LF). With `--eol-semicolons` virtual terminators appear as ordinary `OP_SEMI <line of the ended line>`.

Files: `NAME.vtra` source; `NAME.tok` expected stdout (exit 0, empty stderr); `NAME.err` expected stderr line
`[ERR_BOOT_001] <message> (NAME.vtra:<line>)` (exit 1); `NAME.flags` extra options. `gen_cases.sh` regenerates all of them
(expected output hand-written; only FNV hashes computed, by an independent shell implementation). `run.sh` also runs generated
inputs up to 4 MiB-1 bytes, the CRLF/LF pair check, a determinism re-run per case, and the lexer selftest if `PRIMITIVE_SELFTEST` is set.

Rules fixed where master 15.1 is silent: NUL rejected everywhere; control bytes (other than TAB/CR/LF) rejected outside strings;
raw CR/LF inside a string rejected; `_` in numbers only between digits; number followed by identifier char is malformed;
prefixes lowercase only; dunder = length>=5, `__` prefix and suffix, third char not `_`; UTF-8 BOM rejected.
EOL rule: depth counts ( ) [ ] only; no terminator after `;` `{` `}`; continuation set = `+ - * <- -> && || , .` (mask 0x1FFCE003, so `//` `%` `==` etc. at line end DO terminate).
