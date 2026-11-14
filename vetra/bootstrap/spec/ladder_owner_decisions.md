# Language level 1a: decisions for the owner

Every row names a default that is already implemented in the specification; the owner may override it. "Conv" = what `docs/conventions` says. Changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OD-01 | Is `$lang: 0;` accepted? | yes, selects level 0 | reject (the contract forbids new acceptances at the default level; a pragma is an explicit selection) | language_ladder `lev.effective` |
| OD-02 | `--lang` values at this rung | 0 and 1; others usage error (exit 2) | accept 2 and 3 with a diagnostic | `lev.option` |
| OD-03 | Spelling of the level pragma | `$lang: 1;` | Conv uses `$lang:` inside foreign-import descriptors (`$lang: "python"`); a distinct word (`$level`) avoids the clash | `lev.pragma` |
| OD-04 | `$const` spellings | both `T NAME` and `T:NAME` | only the first | grammar |
| OD-05 | Constant arithmetic | 64-bit wrap like run time, final value must fit the declared type | Conv: any overflow inside a constant expression is an error | semantics `const.eval`, `const.range` |
| OD-06 | Constants inside functions | not provided | local `$const` | `const.decl` |
| OD-07 | Stack parameters (7th onward) | copied into the normal frame slots in the prologue | read in place at `[rbp+16+...]` without a copy (needs new load/store/address hooks) | semantics 5.5 |
| OD-08 | Parameter and argument limit | 255 | smaller or larger | grammar 5 |
| OD-09 | Unary `-` and `~` typing | operand `bool uint8 uint16 uint32` gives `int64`, signed narrow kinds keep their type | all narrow kinds give `int64` | `typ1.unary` |
| OD-10 | Implicit conversion rule | the rule of `typ1.convert` (same signedness and not narrower, level-0 set permissive, literals free, bool to any integer); call arguments checked | allow unsigned to wider signed; no check on arguments (needs no parameter type table) | `typ1.convert` |
| OD-11 | Suffixed signed literal range | up to 2^(W-1)-1 (write `0x80 as int8` for the minimum) | allow 2^(W-1) so `-128i8` works | `lex1.suffix` |
| OD-12 | Loop spellings | `$loop`, `$for (i in a..b)`, `..=` | Conv: `loop {}` and `for i from a to b [step s]` | language_ladder section 6 |
| OD-13 | Switch spellings | `$switch (e) { $case a, b..c: { } else: { } }`, braces mandatory, inclusive ranges, no fall through | Conv: sigil-less `switch/case`, `|` or stacked cases, `fallthrough;` | same |
| OD-14 | `$for` loop variable | an ordinary local the body may assign | read-only | semantics 5.2 |
| OD-15 | `\xHH` above 7F in plain strings | stays accepted as at level 0 | Conv: rejected | `lex1.escape` |
| OD-16 | Type of `b"..."` and `c"..."` | `ptr` at this rung (slice and `CStr` typing with typed memory) | none earlier | semantics 4 |
| OD-17 | Missing imported file | fixed text `cannot read imported unit` plus errno, tag 6, line of the import | text with the path | diagnostics |
| OD-18 | `$break`/`$continue` in a switch arm | target the enclosing loop | switch exit | grammar note 5 |
| OD-19 | `$export` | parsed and ignored (`$all` or a brace block) | other spellings (R2-A4-14) | grammar |
| OD-20 | `as` and `in` become keywords at level >= 1a | yes (`chg.keywords`) | contextual keywords | language_ladder 5 |
| OD-21 | Struct, buffer, function or constant named like a new type name | rejected at level >= 1a (`chg.typenames`) | allowed | same |
| OD-22 | Locals named like globals | allowed as at level 0 (the earlier design note says error; the built compiler and `primitive_language.md` `name.local.space` say allowed; verified) | forbid at level >= 1a | `language_ladder` section 4 |
| OD-23 | `else` arm label | the identifier `else` in arm position | a keyword | grammar |
| OD-24 | `$panic` argument | address of a NUL-terminated string, any expression | require a string literal | semantics 5.4 |
| OD-25 | `--dump-tokens` with imports | root unit only | whole merged stream | `lev.dump` |
| OD-26 | Cast precedence | between prefix operators and `*` (Conv table level 3) | tighter than prefix operators | grammar |
| OD-27 | Symbolic links in import paths | not resolved (textual normalization) | `realpath` (no intrinsic exists) | `unit.path` |
| OD-28 | Message of the `E1042` family | `E1042 implicit narrowing conversion; use an explicit cast` | other wording | diagnostics |

Count: 28 decisions, none blocks implementation.
