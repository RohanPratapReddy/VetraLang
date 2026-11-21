# lexer: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Literal suffix checks (fraction, decimal, complex), interpolation and format string contents: validate, do not only skip.
- Trivia attached to nodes for DCVBF round trip.
- Lexical error group: 49 files (BAD tokens) - classify each and fix the lexer or mark as fragment.

Owner item 11 (2026-11-21, closed literal grammar): numeric literals are body plus at most one suffix of the closed table `lexer/suffix_spec.table` (expanded by `gen_suffixes.sh` into `lexer/suffix.table` and `lexer/suffixes.vtra`, 585 spellings, duplicate spellings fail the generator). `fl_number` scans the body (decimal, binary and octal only when a digit of the radix follows the prefix, hex, hex float, fraction `aDb`), takes the maximal identifier run as the suffix and looks it up whole; an unknown suffix, a suffix on the wrong body kind, a trailing `_`, `0x` without digits or a zero fraction denominator gives a BAD token (`fl_tk_kw` of a BAD token: 1 unknown suffix, 2 malformed body or unterminated foreign body). New operator tokens: `**=` `||=` `&&=` `^^=` `+++` `---`. Foreign bodies: after `$lang_block` or `$asm` the lexer emits one RAW token (kind 9, `FL_T_RAW`) for a brace body (matching brace, quotes and `//` comments skipped) or for a `$fence "TAG"` body (to the line that is exactly TAG). The micro-float type spelling `float8-3e4m` keeps its digits (`fl_microfloat_tail`).
