# VETRA REGEX RULE BOOK (NORMATIVE)

- **NOTE**: This document is the normative rule book of the Vetra regular-expression language and of the automata that execute it. It states every rule that the pattern parser, the compiler pipeline, the matching strategies and the state machines of the **Regex Parser & Execution Engine** ([`regex-parser-engine.md`](../engines/regex-parser-engine.md)) and of the **`$std::regex`** library ([`std-regex-library.md`](../std/core/std-regex-library.md)) must obey so that they behave identically, terminate in bounded time and fail with the registered diagnostics.
- **NOTE**: Rules carry the identifier `RGX-<AREA>-<nn>` so that other documents, tests and diagnostics can cite them. Every rule is normative (Section 1.1) and names the diagnostic it triggers.
- **NOTE**: Code fences are pure Vetra (```` ```vetra ````), EBNF (```` ```ebnf ````) or plain text. Python, Rust, Java, C and other languages appear only in comparison tables and in the notes that say where a vector was cross-checked.
- **NOTE**: In every `$stmac` of this document every state is its own `$struct: $state_*` (`E4001`), exactly as required by [`state-machines.md`](../conventions/state-machines.md) Section 1.1.
- **NOTE (round 3)**: receivers are not written in signatures; `$cslf` / `&$cslf` are used only where an instance is named; generics use square brackets (`$list[T]`, `Result[T, E]`, `Option[T]`); arrays use `[v; N]`; lambdas use `$lambda`; comments use `#`.

## Table of contents

0. [Purpose, status and relationship to the engine, the library and the conventions](#0-purpose-status-and-relationship)
1. [Notation and conformance language](#1-notation-and-conformance-language)
2. [Pattern source: encoding, normalization, raw strings and escape layers](#2-pattern-source)
3. [Lexical rules](#3-lexical-rules)
4. [Complete grammar and construct support matrix](#4-complete-grammar-and-construct-support-matrix)
5. [Semantics](#5-semantics)
6. [Static checks and limits](#6-static-checks-and-limits)
7. [Compilation and execution pipeline rules](#7-compilation-and-execution-pipeline-rules)
8. [The FSA and `$stmac` rules](#8-the-fsa-and-stmac-rules)
9. [Hyper-async rules](#9-hyper-async-rules)
10. [Conformance suite](#10-conformance-suite)
11. [Comparison with other engines](#11-comparison-with-other-engines)
12. [Open questions](#12-open-questions)

Rule-area index (the `<AREA>` part of every rule id):

| Area | Section | Subject |
| :-- | :-: | :-- |
| `GEN` | 0, 1 | status, precedence, conformance language, diagnostics ordering |
| `SRC` | 2 | pattern source encoding and normalization |
| `ESC` | 2 | string-literal escape layers and regex escapes |
| `LEX` | 3 | tokens, whitespace and comments, maximal munch |
| `GRM` | 4 | grammar and syntactic constraints |
| `SUP` | 4 | support status of every construct |
| `SEM` | 5 | match semantics, search, empty matches |
| `CAP` | 5 | capture groups |
| `FLG` | 5 | flags and their scoping |
| `UNI` | 5 | Unicode, byte mode, case folding |
| `NLN` | 5 | newline conventions and assertion predicates |
| `LIM` | 6 | static checks and limits |
| `AST` | 7 | AST normal form and simplification |
| `PRE` | 7 | literal and prefilter extraction |
| `NFA` | 7 | Thompson construction |
| `UTF` | 7 | UTF-8 automata |
| `BCP` | 7 | byte-class partitioning |
| `DFA` | 7 | lazy DFA, minimization, reverse automaton |
| `ONE` | 7 | one-pass automaton |
| `PIK` | 7 | PikeVM |
| `BKT` | 7 | bounded backtracker |
| `LAD` | 7 | strategy ladder |
| `DIV` | 7 | divergent D-FSA (SIME/MIME) |
| `FSM` | 8 | state machines |
| `ASY` | 9 | execution classes, cancellation, streaming, determinism |
| `TST` | 10 | conformance, properties, fuzzing |

---

# 0. PURPOSE, STATUS AND RELATIONSHIP

## 0.1 Purpose

The engine document describes an architecture (divergent greedy parallel forks, tail-subgraph fallbacks, recurrent memoization, SIME/MIME execution) and the library document describes an API. Neither fixes, by itself, the *language* that patterns are written in, the exact *meaning* of every construct, or the *invariants* that make the optimized strategies observationally identical to a simple reference. This rule book fixes them. Its three guarantees are:

1. **Safety**: with the default (linear) engines every search costs `O(m * n)` time and `O(m)` space for pattern size `m` and haystack size `n`; nothing exponential is reachable without the explicit bounded-backtracker opt-in, and the opt-in is step-limited (RGX-GEN-03, RGX-BKT-*).
2. **Determinism**: the reported spans and captures depend only on the pattern, flags, haystack and search start, never on the strategy, SIMD width, thread count, chunking, cache state, prefilter or hash seed (RGX-ASY-*, RGX-LAD-01).
3. **Equivalence**: every strategy of the ladder, every compiled form (forward, reverse, one-pass, divergent) and every chunk partition of a stream agrees with the **reference semantics** of Section 5, which is the prioritised thread simulation of RGX-PIK-* (RGX-SEM-01).

## 0.2 Status and precedence

- **RGX-GEN-01** (MUST) This document is normative for: the pattern language (Sections 2-4), match semantics (Section 5), static checks and limits (Section 6), pipeline invariants (Section 7), the regex state machines (Section 8), execution classes (Section 9) and the conformance suite (Section 10). An implementation, a library or another document that contradicts a rule MUST be corrected; the rule book is not edited to match an implementation. A rule that is intentionally relaxed MUST be recorded as an open question in Section 12 first.
- **RGX-GEN-02** (MUST) Precedence on conflict: (1) this rule book for pattern language, semantics, limits, pipeline invariants and regex state machines; (2) [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) for string-literal lexing (the layer that precedes the regex layer, Section 2.2) and for UTF-8 well-formedness; (3) [`state-machines.md`](../conventions/state-machines.md) for the `$stmac` forms; (4) [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) for codes and bands; (5) [`regex-parser-engine.md`](../engines/regex-parser-engine.md) for engine architecture and engine API (chapter 18); (6) [`std-regex-library.md`](../std/core/std-regex-library.md) for the library API surface. Where the rule book is silent, the engine document governs engine behaviour and the library document governs facade behaviour.
- **RGX-GEN-03** (MUST) Linear-time contract: a pattern that uses only constructs whose status is **FSA** (Section 4.14) MUST be matched by engines whose worst-case cost is `O(m * n)` for every API call, MUST NOT consult the step budget, and MUST NOT be affected by `Backtrack`. Constructs of status **BT** are available only when the bounded backtracker is enabled (`RegexFlags::Backtrack` or `Engine::Backtrack`) and their cost is bounded by `RegexOptions.backtrack_steps`, never by time. A construct of status **NS** is rejected at compile time. Diagnostic for a BT or NS construct under the default engine: `ERR_RE_UNSUPPORTED_FEATURE`; there is no silent fallback to backtracking.

## 0.3 Relationship table

| Document | Owns | Rule book relation |
| :-- | :-- | :-- |
| [`regex-parser-engine.md`](../engines/regex-parser-engine.md) | architecture (D-FSA, forks, tiers, memo, SIME/MIME), engine API, `RegexEngineError`, `regex_automaton_fsm`, `AsyncRegexEngineFSM` | the rule book constrains each stage; Section 8 states the legal transitions of the engine machines; engine chapter 24 cites the rule ids |
| [`std-regex-library.md`](../std/core/std-regex-library.md) | `Pattern`, `PatternSet`, `StreamMatcher`, `GrepEngine`, `RegexFlags`, `RegexOptions`, `RegexError`, replacement templates, `regex_search_lifecycle_fsm` | the rule book defines the language that `Pattern.compile*` accepts and the semantics of `find*`, `captures*`, `sub*`, `split*`; library chapter 16 cites the rule ids |
| [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) | literals (`"..."`, `r"..."`), escape table, typed specifiers `\d \s ...`, UTF-8 rules | Section 2 states which layer consumes which escape |
| [`state-machines.md`](../conventions/state-machines.md) | `$stmac` syntax, models, `StmacError` | Section 8 instantiates the `regular-expressions` and `finite-state-machines` models |
| [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) | code registry (`RegexEngineError` E9290..E9299, `RegexError` E14200..E14218, `StmacError` E4001..) | no numeric code is introduced here; missing variants are PENDING notes (Section 12) |

## 0.4 Reconciliations applied to the engine and library documents

This rule book was written against the two documents and exposed the contradictions below. The column "fixed in" names the document that was wrong; the other document already agreed with the rule book.

| # | Contradiction | Resolution (rule) | Fixed in |
| :-: | :-- | :-- | :-- |
| 1 | `\w \d \s \b` and folding: Unicode-aware by default (library 2, engine 16.2) versus ASCII-only unless `Unicode` (library 3, strings 4.5) | Unicode is the default in text mode; `AsciiOnly` restricts (RGX-UNI-03) | library 3 and 12.3 (strings-and-encoding still says ASCII: PENDING R3-RGX-04) |
| 2 | two incompatible `RegexFlags` enums (engine `DEFAULT, IGNORE_CASE, ...` u32 bits 0..1024; library `None, IgnoreCase, ...`) in one module | one enum, the library names; engine-only flags `Bytes`, `PosixBasic`, `PosixExtended` added (RGX-FLG-01) | engine 18 (all uses) and library 3 |
| 3 | `RegexLimits.step_budget` versus `RegexOptions.backtrack_steps`; `max_repeat`, `backtrack_depth` missing in `RegexLimits` | mapping table, fields added (RGX-LIM-12) | engine 18 |
| 4 | conditionals `(?(1)..)` and `\K` "yes in backtracker" (engine 16.2) versus "not provided" (library 15.3) | NOT SUPPORTED (RGX-SUP-12) | engine 16.2 |
| 5 | counted repetition "`<= 1000` unless expanded states stay below `10_000`" and "capped by 10_000 states" versus `max_repeat` 1000 and `size_limit` 10 MiB | `max_repeat` per bound, `size_limit` for expansion (RGX-LIM-04, RGX-LIM-05) | engine 16.2, 18, 19 |
| 6 | DFA thrash "1 flush per 10 bytes" (engine) versus "1 clear per 10 KiB" (library) | `10` bytes per built state after at least `3` clears (RGX-DFA-17) | engine 17.1 and library 12.1 |
| 7 | `comemsz` named as the DFA cache cap and `recmemdep` as the backtracker depth limit | `dfa_size_limit` caps the DFA cache, `backtrack_depth` the backtracker stack; `comemsz`/`recmemdep` belong to the memo cache only (RGX-DIV-14) | engine 15.3 and library 15.2 |
| 8 | "boundary window of `persistancedepth` bytes" (unit confusion: `persistancedepth` counts non-failing targets) | window = required carry of RGX-ASY-09 | engine 17.2 |
| 9 | library 5 attributes the empty-match adjacency skip to "Python >= 3.7 / Rust"; Python reports the adjacent empty match | Rust rule only (RGX-SEM-07) | library 5 |
| 10 | `\U0001F600` / stray `A` in the escape row versus the Vetra scalar escape `\U{h..h}` | `\U{h..h}` (RGX-ESC-12) | library 2 |
| 11 | `(?P[y]...)` / `(?P[date]...)` in raw patterns (square-bracket generic conversion applied to regex syntax) | the regex spelling is `(?P<name>...)` (RGX-GRM-12) | library 5.3 and 14.1 |
| 12 | `AsyncRegexEngineFSM` written in a third `$stmac` spelling, no completion/cancel edge; `regex_automaton_fsm` without a compile-failure state; `regex_search_lifecycle_fsm` with no edge for compile failure, no-match completion or the next match | Form E rewrite and added edges (RGX-FSM-*) | engine 10, 14.6; library 10 |
| 13 | `required inner literal ... run reverse-DFA to the match start` | skip-ahead and absence test only; reverse DFA only from a known end (RGX-PRE-08) | library 11 |
| 14 | ReDoS interception degrades to PikeVM "always"; library says budget exhaustion is an error | hand-off only for regular programs (RGX-BKT-09) | engine 14.5, 15.3 |
| 15 | ladder lists the divergent D-FSA as rung 7 after the "always correct" PikeVM | accelerator of rungs 3-6, not a rung (RGX-LAD-02) | engine 17.1 |

---

# 1. NOTATION AND CONFORMANCE LANGUAGE

## 1.1 Conformance language

- **RGX-GEN-04** The words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT** and **MAY** (capitalised) have the meaning of RFC 2119. A rule without a modal word is a definition and is normative as a definition. "Implementation" means the engine, the library facade and any tool that parses or evaluates a Vetra pattern. A conforming implementation passes every vector of Section 10 in the mode named by the vector.
- **RGX-GEN-05** Each rule is one list item of the form `**RGX-<AREA>-<nn>** (modal) text. Diagnostic: <variant>.` The `Diagnostic:` clause names the public `RegexError` variant (Section 1.4) raised when the rule is violated by a pattern or by a call; rules of the pipeline and of the state machines name the invariant check or `StmacError` variant instead. A rule with no diagnostic is an invariant that is checked by tests (Section 10).
- **RGX-GEN-06** Positions are **byte offsets** into the haystack (or the pattern for diagnostics); spans are half-open `[start, end)`; in text mode every reported offset lies on a UTF-8 scalar boundary. "Position `p`" means the gap before byte `p`; a haystack of `n` bytes has `n + 1` positions.

## 1.2 Support status tags

| Tag | Meaning | Availability |
| :-- | :-- | :-- |
| **FSA** | SUPPORTED in the linear-time engines (lazy DFA, one-pass, PikeVM, divergent D-FSA, bounded backtracker used as an accelerator) | always |
| **BT** | SUPPORTED only in the bounded backtracker (opt-in, step-limited) | `RegexFlags::Backtrack` / `Engine::Backtrack` |
| **NS** | NOT SUPPORTED | never; `ERR_RE_UNSUPPORTED_FEATURE` (or the syntax error stated in the rule) |

## 1.3 Diagnostic ordering

- **RGX-GEN-07** (MUST) A compile reports **one** error. Stages are applied in this order and, inside a stage, in left-to-right pattern order: (1) UTF-8 validity of the pattern; (2) lexical and syntax errors; (3) semantic static checks (group names and references, ranges, property names, flag conflicts); (4) feature gating (BT and NS constructs); (5) structural checks of BT constructs (bounded look-behind); (6) global limits (program size, group count). An error is reported at the earliest pattern offset at which it is detectable; two errors at the same offset are ordered by stage. Nesting and pattern-length limits (Section 6) are detected during the parse and are reported at the offending token. `compile_detailed` returns the same error with `RegexDiagnostic.offset`, `.length` and an ASCII `.message`.
- **RGX-GEN-08** (MUST) `RegexDiagnostic.offset` is the byte offset of the first byte of the **offending token**; for an unclosed construct it is the offset of the opening token (`(`, `[`, `(?#`, `\Q` excepted); for a repeated quantifier it is the second quantifier; for a duplicate group name it is the `(` of the second group; for an unknown flag letter it is that letter; for a limit that is crossed by expansion it is the offset of the construct whose expansion crossed it; for a global count limit it is the offset of the construct that exceeded it.

## 1.4 Diagnostics used by this document

Only existing registry members are used. The public error enum is `RegexError` (band `E14200..E14219`); engine-only conditions are `RegexEngineError` (band `E9290..E9299`) wrapped by `RegexError::from_engine`. "Engine" lists the engine counterpart.

| `RegexError` variant | Code | Engine counterpart | Used for (rule book) |
| :-- | :-: | :-- | :-- |
| `ERR_RE_PATTERN_SYNTAX_ERROR` | `E14200` | `ERR_RGX_PATTERN_SYNTAX` (`E9299`) | every lexical, syntactic and static semantic violation not named below; incompatible compiled blob |
| `ERR_RE_CONFLICTING_FLAGS` | `E14201` | none | `AsciiOnly` with `Unicode`; `Literal` with `Extended`; `LeftmostLongest` with `Backtrack`; both POSIX flags |
| `ERR_RE_DFA_STATE_LIMIT_EXCEEDED` | `E14202` | lazy-DFA cache | `Engine::Dfa` forced and the cache cannot hold the working set |
| `ERR_RE_INVALID_CAPTURE_GROUP` | `E14203` | none | unknown group in a replacement template |
| `ERR_RE_BACKREF_DEPTH_EXCEEDED` | `E14204` | none | backtracker stack deeper than `backtrack_depth` |
| `ERR_RE_INVALID_UTF8_INPUT` | `E14205` | none | ill-formed pattern or haystack in text mode; offset inside a scalar |
| `ERR_RE_QUANTIFIER_OVERFLOW` | `E14206` | none (PENDING R3-RGX-01) | counted bound above `max_repeat` or above `u32::MAX` |
| `ERR_RE_GREP_FILE_OR_MMAP_ERROR` | `E14207` | none | grep I/O (not used by the pattern rules) |
| `ERR_RE_UNSUPPORTED_FEATURE` | `E14208` | `ERR_RGX_UNSUPPORTED_FEATURE` (`E9290`) | BT or NS construct under the default engine |
| `ERR_RE_SIZE_LIMIT_EXCEEDED` | `E14209` | `ERR_RGX_SIZE_LIMIT` (`E9293`), `ERR_RGX_PREFILTER_BUILD` (`E9294`) | pattern length, compiled program size, group count, class items |
| `ERR_RE_NEST_LIMIT_EXCEEDED` | `E14210` | `ERR_RGX_NEST_LIMIT` (`E9292`) | nesting deeper than `nest_limit` |
| `ERR_RE_UNKNOWN_UNICODE_PROPERTY` | `E14211` | none | unknown `\p{..}` / `\P{..}` name |
| `ERR_RE_DUPLICATE_GROUP_NAME` | `E14212` | none | two groups with one name |
| `ERR_RE_STEP_BUDGET_EXCEEDED` | `E14213` | `ERR_RGX_STEP_BUDGET_EXCEEDED` (`E9291`) | bounded backtracker budget exhausted |
| `ERR_RE_INVALID_TEMPLATE` | `E14214` | none | malformed replacement template |
| `ERR_RE_STREAM_WINDOW_OVERFLOW` | `E14215` | `ERR_RGX_STREAM_WINDOW_OVERFLOW` (`E9295`) | stream window exceeded in strict mode |
| `ERR_RE_SET_TOO_LARGE` | `E14216` | `ERR_RGX_SET_TOO_LARGE` (`E9296`) | pattern set too large |
| `ERR_RE_LOOKBEHIND_UNBOUNDED` | `E14217` | `ERR_RGX_LOOKBEHIND_UNBOUNDED` (`E9297`) | look-behind without a finite bound |
| `ERR_RE_CANCELLED` | `E14218` | `ERR_RGX_CANCELLED` (`E9298`) | cooperative cancellation |

State-machine diagnostics use `ERR_STMAC_STATE_NOT_STRUCT` (`E4001`) and the other `StmacError` members of [`state-machines.md`](../conventions/state-machines.md) Section 14. Lint-level diagnostics (no numeric code in the registry yet): `regex_plain_string_escape` (RGX-ESC-07, PENDING R3-RGX-02) and `W_RGX_PREFILTER_USELESS` (RGX-PRE-09).

## 1.5 EBNF dialect

Grammars use ISO-14977-style EBNF: `=` defines, `,` is omitted (juxtaposition is concatenation), `|` alternation, `[ ]` optional, `{ }` repetition (zero or more), `( )` grouping, `"..."` terminal, `? ... ?` special sequence (a Unicode set or a lexical predicate), `(* ... *)` comment. Terminals are written as they appear in the pattern value (after the string-literal layer).

## 1.6 Glossary

| Term | Definition |
| :-- | :-- |
| pattern value | the sequence of scalars the regex compiler receives; the result of string-literal processing (Section 2.2) |
| text mode | haystack is a valid UTF-8 `str`; atoms are scalars |
| byte mode | haystack is `$buf[u8]` (`BytePattern`, `RegexFlags::Bytes`); atoms are bytes unless the Unicode flag is on at the atom |
| search start | the `start` argument of `find_at` / `search`; also the previous match end inside iterators |
| thread | a (program counter, capture slots) pair of the prioritised simulation (Section 7.12) |
| priority | the total order on threads: lower rank = preferred |
| nullable | an AST node that can match the empty string |
| program | the immutable compiled form: NFA, byte classes, literal data, flags, group table, strategy metadata |

---

# 2. PATTERN SOURCE

## 2.1 Encoding, normalization

- **RGX-SRC-01** (MUST) A pattern value is a sequence of Unicode scalar values encoded as well-formed UTF-8 (RFC 3629, Table 3-7 of [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) 5.2.1). A value that is not well formed (overlong forms, surrogates `ED A0..BF`, values above `10FFFF`, stray continuation bytes, truncated sequences) MUST be rejected before lexing. Diagnostic: `ERR_RE_INVALID_UTF8_INPUT`, offset = first ill-formed byte. A `str` argument is well formed by construction and the check is skipped.
- **RGX-SRC-02** (MUST) A leading U+FEFF is not stripped: it is a literal scalar. The scalar U+0000 is an ordinary literal (`\0` is its escape). Surrogate code points cannot occur in a pattern value; `\x{D800}`..`\x{DFFF}` are rejected (RGX-LEX-15).
- **RGX-SRC-03** (MUST NOT) The compiler MUST NOT normalize the pattern (no NFC, NFD, NFKC, NFKD), MUST NOT case-map it, and MUST NOT canonically reorder combining marks. Pattern scalars are matched against haystack scalars one to one; `é` (U+00E9) does not match `e` U+0301 (vector TV-J09). Canonical equivalence is a non-goal (`CANON_EQ` of Java is not provided); callers normalize both sides with `nfc` first ([`strings-and-encoding.md`](../conventions/strings-and-encoding.md) 10.1).
- **RGX-SRC-04** (MUST) Bidirectional control characters (`U+202A`..`U+202E`, `U+2066`..`U+2069`) and other format characters inside a pattern value are ordinary literals to the regex layer; the Trojan-Source guard belongs to the string literal that produced the value and is not repeated here.
- **RGX-SRC-05** (MUST) The pattern length limit is Section 6 (RGX-LIM-01). Patterns are never evaluated by `$eval`, `$inptreval` or any other metaprogramming path; a pattern is data.

## 2.2 Escape layers

Three layers act on a pattern before an automaton exists:

```text
  L1  Vetra lexer           source literal  ->  string value        (strings-and-encoding.md, section 1 and 4)
  L2  consumer boundary     which API reads the value (format engine or regex compiler)
  L3  regex lexer           string value    ->  tokens              (this rule book, section 3)
```

- **RGX-ESC-01** (MUST) The regex compiler consumes only the **value** of a string. It never sees the literal's spelling and MUST NOT try to recover it.
- **RGX-ESC-02** (MUST) **Raw string** `r"..."`: L1 is the identity; no escape is interpreted; the literal ends at the first `"`; there is no hash-delimited form. A `"` is therefore written in the pattern as `\x22` (or `\x{22}`, `\U{22}`) at L3. Multi-line text blocks (`'''...'''`) are plain-string literals that may contain line feeds; a line feed in a pattern value is an ordinary literal unless the extended flag is on (RGX-LEX-08).
- **RGX-ESC-03** (MUST) **Plain string** `"..."`: L1 resolves, before L3 sees anything, the escapes `\n \t \r \v \a \b \0 \\ \' \" \S`, `\xNN` (only `NN <= 7F`) and `\U{h..h}`. L1 does **not** resolve, and keeps as two-character tokens, the typed specifiers `\d \f \c \s \u \j` and the class escapes `\D \w \W` ([`strings-and-encoding.md`](../conventions/strings-and-encoding.md) 1.4 rule 4, 1.2). A backslash followed by anything else is not a defined plain-string escape and is a lexical error at L1 (`E0001` range); such a pattern MUST be written raw or with a doubled backslash.
- **RGX-ESC-04** (MUST) **The `\d` / `\s` clash (R2-A6-04), stated precisely.** (a) The lexer never assigns a meaning to the two-character tokens `\d \s \f \c \u \j \D \w \W`; it only decides whether they survive into the string value (plain string: they survive; raw string: no processing at all). (b) The **consumer** assigns the meaning. The regex compiler reads `\d \D \w \W \s` as classes (Section 4.9), `\f` as U+000C, and rejects `\c \u \j` (`ERR_RE_PATTERN_SYNTAX_ERROR`: not a regex escape). A format engine (`format`, `print`, `println`, `printf`) reads `\d \f \c \s \u \j` as typed specifiers. (c) One string value MUST NOT be passed to both consumers; the engine cannot detect it. (d) The regex layer defines `\S` as the **non-whitespace class**; the L1 meaning of `\S` as the space bar (U+0020) exists only in a plain string, where L1 consumes the escape before the regex layer runs. Hence `r"\S+"` is "one or more non-whitespace" and `"\S+"` is "one or more spaces" (vectors TV-L05, TV-L06). (e) Proposed parameter types `$regex_str` and `$fmt_str` (R2-A6-04) would make (c) a compile-time check; the rules here do not depend on them.
- **RGX-ESC-05** (MUST) Table of plain-string escapes as they reach L3:

| Plain-string source | L1 value | Same as raw `r"..."` of the same text? | What differs |
| :-- | :-- | :-: | :-- |
| `\n` `\t` `\r` | LF, HT, CR scalar | match yes, token no | in extended mode the scalar is ignorable whitespace, the raw escape is a literal (TV-L10) |
| `\a` `\0` | BEL, NUL scalar | yes | none |
| `\v` | U+000B scalar | **no** | raw `\v` is the vertical-space class |
| `\b` | U+0008 scalar | **no** | raw `\b` is the word-boundary assertion |
| `\S` | U+0020 scalar | **no** | raw `\S` is the non-whitespace class |
| `\\` | one backslash | yes | the following character combines with it: `"\\d"` equals `r"\d"` |
| `\"` `\'` | `"` `'` | n/a | raw cannot hold `"` |
| `\xNN` (<= 7F) | that scalar | yes if the scalar is not a metacharacter | if the scalar is a metacharacter, the plain form is **active** (`"\x2A"` is `*`, the raw `\x2A` is a literal `*`) |
| `\U{h..h}` | that scalar | same caveat as `\xNN` | active metacharacter in the plain form |
| `\d \s \D \w \W` | unchanged two characters | yes | none (consumer decides) |
| `\f` | unchanged two characters | yes | regex reads form feed |
| `\c \u \j` | unchanged two characters | yes | regex rejects |

- **RGX-ESC-06** (SHOULD) Patterns SHOULD be written as raw strings. A plain string is acceptable only with doubled backslashes (`"\\d+"`), which L1 turns into the raw spelling.
- **RGX-ESC-07** (SHOULD) The compiler SHOULD raise the lint `regex_plain_string_escape` (default level `warn`, `deny` in `$release`) when a plain-string literal passed directly to a regex-compiling parameter contains an L1-resolved escape whose raw reading differs: `\b`, `\v`, `\S`, `\xNN` or `\U{..}` producing a metacharacter, and `\n \t \r` when the literal also contains an extended-mode flag. The code of the lint is PENDING (R3-RGX-02).
- **RGX-ESC-08** (MUST) Building a pattern by interpolation (`f"..."`) is data splicing: text from outside the program MUST pass through `escape` (library section 8) before it is spliced. `escape` quotes exactly `\ . + * ? ( ) | [ ] { } ^ $ # & - ~` and all ASCII whitespace by prefixing a backslash (a backslash before an ASCII non-alphanumeric scalar is that literal scalar, RGX-ESC-11) and leaves every other scalar unchanged. The result is safe outside classes, inside classes and in extended mode.
- **RGX-ESC-09** (MUST) Regex escapes (layer L3) are exactly those of the table below; any other `\` + ASCII letter or digit is a syntax error. Diagnostic: `ERR_RE_PATTERN_SYNTAX_ERROR` at the backslash.

| Regex escape | Meaning | Allowed in class | Status |
| :-- | :-- | :-: | :-: |
| `\a` `\f` `\t` `\n` `\r` `\0` | U+0007, U+000C, U+0009, U+000A, U+000D, U+0000 | yes | FSA |
| `\xHH` | scalar `HH` (exactly two hex digits) | yes | FSA |
| `\x{H..H}` | scalar, 1..6 hex digits, `<= 10FFFF`, not a surrogate | yes | FSA |
| `\U{H..H}` | same as `\x{..}` (Vetra scalar escape) | yes | FSA |
| `\d \D \w \W \s \S` | digit / word / white-space classes and complements | yes | FSA |
| `\h \H \v \V` | horizontal / vertical space and complements | yes | FSA |
| `\N` | any scalar except `\n` (independent of the dot-all flag) | no | FSA |
| `\R` | line break: `\r\n` or one of `\n \x0B \x0C \r \x85 U+2028 U+2029` | no | FSA |
| `\X` | extended grapheme cluster (UAX #29) | no | FSA |
| `\p{..}` `\P{..}` `\pL` `\PL` | Unicode property class / complement | yes | FSA |
| `\A \z \Z \b \B \G` `\b{start}` `\b{end}` | assertions (Section 5.8) | no (`\b` is rejected in a class) | FSA |
| `\Q..\E` | literal span | no | FSA |
| `\1`..`\9`, `\10`.. , `\k<name>`, `\k{name}` | back-reference | no | BT |
| `\` + ASCII punctuation or space | that literal scalar | yes | FSA |
| `\K`, `\g<..>`, `\c`, `\e`, octal `\012`, `\N{name}`, `\u`, `\U` without brace | none | - | NS (syntax error) |

- **RGX-ESC-10** (MUST) A back-slash before a non-ASCII scalar (`\é`) is a syntax error; only ASCII punctuation and the space character may be escaped to themselves.
- **RGX-ESC-11** (MUST) `\` followed by an ASCII non-alphanumeric scalar (including space, `#`, `-`, `&`, `~`, `"`, `]`, `}`) denotes that scalar literally in every context, including classes and extended mode.
- **RGX-ESC-12** (MUST) The scalar escape is `\U{h..h}` (and the regex-only synonym `\x{h..h}`); `\uXXXX` and `\UXXXXXXXX` do not exist (`\u` is the unsigned specifier at L1, and an unbraced `\U` is rejected). In text mode `\xHH` with `HH > 7F` denotes the scalar `U+00HH` (vector TV-J01); in byte mode under `(?-u)` it denotes the byte `HH` (TV-J02).
- **RGX-ESC-13** (MUST) A decimal escape `\0` is NUL. `\1`..`\9` are always back-references; `\10` and above are back-references to that group number and are a syntax error if the group does not exist at the end of the parse (no octal reinterpretation). Diagnostic: `ERR_RE_PATTERN_SYNTAX_ERROR` (reference check precedes feature gating, so `(a)\2` is a syntax error, not an unsupported feature).

---

# 3. LEXICAL RULES

## 3.1 Lexer modes and tokens

- **RGX-LEX-01** (MUST) Lexing is driven by a stack of modes: `NORMAL`, `CLASS` (inside `[...]`, nested classes push), `QUOTE` (between `\Q` and `\E`), `COMMENT` (an extended-mode `#` comment). The extended flag, and every other flag, is part of the lexer state and changes with `(?flags)` directives (RGX-FLG-05).
- **RGX-LEX-02** (MUST) Tokens of `NORMAL` mode:

| Token | Spelling |
| :-- | :-- |
| literal | any scalar that is not a metacharacter (see below) |
| metacharacters | `\ . ^ $ | ( ) [ * + ? {` (a `]` or `}` outside any construct is a literal) |
| escape | per RGX-ESC-09 |
| group opener | `(`  `(?:`  `(?P<name>`  `(?<name>`  `(?'name'`  `(?=`  `(?!`  `(?<=`  `(?<!`  `(?>`  `(?P=name)`  `(?#`  `(?flags)`  `(?flags:` |
| quantifier | one operator of `*  +  ?  {m}  {m,}  {m,n}` followed by at most one suffix `?` (lazy) or `+` (possessive), adjacent |
| alternation | `\|` |
| class opener | `[` |

- **RGX-LEX-03** (MUST) Maximal munch: at every position the lexer takes the longest token that matches. Consequently `(?P=` precedes `(?P<`; `(?<=` and `(?<!` precede `(?<` name; `*?` is one token (lazy star) and not a star followed by an optional marker; `a{2,3}+` is one possessive bounded quantifier; `\x{..}`, `\U{..}`, `\p{..}`, `\k<..>`, `\b{..}` are single tokens.
- **RGX-LEX-04** (MUST) `(?<` followed by an ASCII letter or `_` is a named group (the spelling `(?<name>`); `(?<` followed by `=` or `!` is a look-behind. `(?<` followed by any other scalar is a syntax error.
- **RGX-LEX-05** (MUST) `{` starts a counted-repetition quantifier. It MUST form a valid token `{m}`, `{m,}` or `{m,n}` with `m`, `n` non-empty ASCII decimal digit strings (leading zeros allowed, no sign, no spaces). Any other `{` (`a{`, `a{,3}`, `a{x}`, `a{ 2}`) is a syntax error; a literal brace is written `\{`. `{m,n}` with `m > n` is a syntax error. Values above the repetition limit are `ERR_RE_QUANTIFIER_OVERFLOW` (RGX-LIM-04). A lone `}` is a literal.
- **RGX-LEX-06** (MUST) A quantifier token MUST follow an atom. A quantifier at the start of the pattern, after `(` or `|`, after another quantifier (`a**`, `a?*`, `a{2}{3}`), or directly after an assertion (`^*`, `\b+`, `(?=a)*`) is a syntax error at the offending quantifier (a non-capturing group around the assertion, `(?:^)*`, is legal). A flag directive and a comment are not atoms. A quantifier directly after a group, class, escape or literal applies to that single atom (a multi-scalar literal run quantifies its last scalar, `ab*` is `a(?:b)*`; after `\Q..\E`, the last scalar of the span).
- **RGX-LEX-07** (MUST) A look-around group `(?=..)`, `(?!..)`, `(?<=..)`, `(?<!..)` is an assertion and is not quantifiable directly; an atomic group `(?>..)` is a group and is quantifiable.

## 3.2 Whitespace and comments

- **RGX-LEX-08** (MUST) **Extended mode** (`(?x)` / `RegexFlags::Extended`). Outside classes and outside `QUOTE`, the lexer discards every scalar of `Pattern_White_Space` (`U+0009`..`U+000D`, `U+0020`, `U+0085`, `U+200E`, `U+200F`, `U+2028`, `U+2029`) and treats `#` as the start of a comment that ends at the next `U+000A` or at the end of the pattern. Whitespace inside `[...]` is **significant** (a space in a class is a member). Whitespace is discarded **between tokens, never inside one**: it is allowed between an atom and its quantifier (`a +` is `a+`) but not inside `(?`, `(?:`, `(?P<`, a flag group, `{m,n}`, a lazy/possessive suffix (`a* ?` is `a*` followed by an illegal quantifier), an escape (`\ x`), or a `\x{..}` / `\p{..}` brace. A space inside such a token is a syntax error at the space (vector TV-I37). An escaped whitespace (`\ `, RGX-ESC-11) is a literal.
- **RGX-LEX-09** (MUST) **Inline comment** `(?#text)`: allowed in every mode; it ends at the first `)`; it does not nest; it is not an atom, so `a(?#c)*` is a syntax error (RGX-LEX-06); an unterminated comment is a syntax error at `(?#`. The comment text is not interpreted (an escaped `\)` is **not** recognised inside it).
- **RGX-LEX-10** (MUST) **Literal span** `\Q...\E`: between `\Q` and `\E` every scalar is a literal, including `\` and metacharacters; an unterminated `\Q` extends to the end of the pattern; `\E` without a preceding `\Q` is ignored. In extended mode whitespace inside the span is literal.
- **RGX-LEX-11** (MUST) The mode flags (`i m s u a U R x`) never change tokenization except `x` (RGX-LEX-08); the other letters are resolved by the parser (Section 5.5).

## 3.3 Class lexing

- **RGX-LEX-12** (MUST) Inside `CLASS` mode: `[` starts a nested class unless it begins a POSIX class (`[:name:]` or `[:^name:]` with `name` one of `alnum alpha ascii blank cntrl digit graph lower print punct space upper word xdigit`, closed by `:]`); an unknown name inside `[:..:]` is a syntax error at the `[`; a `[:` that has no closing `:]` before the end of the class opens a nested class. A `]` closes the class unless it is the first item (directly after `[` or `[^`), in which case it is a literal. A literal `[` inside a class MUST be written `\[`. The operators `&&`, `--` and `~~` are tokens; `-` is a range operator only between two scalar items; a `-` that is first, last, or directly follows `--` / `&&` / `~~` is a literal; a `-` after a completed range (`[a-z-9]`), or a range whose endpoint is a class (`[a-\d]`, `[\d-z]`) is a syntax error; write `\-`. Escapes inside classes follow RGX-ESC-09 (`\b`, `\B`, `\A`, `\z`, `\Z`, `\G`, `\X`, `\R`, `\Q`, `\E`, back-references are rejected). A class that is not closed by the end of the pattern is a syntax error at its `[` (so `[]` and `[^]` are unclosed). A range `x-y` with `x > y` is a syntax error at `x`. Hex escapes outside `0..10FFFF` or in the surrogate block are a syntax error at the backslash.
- **RGX-LEX-13** (MUST) Group names are `[A-Za-z_][A-Za-z0-9_]{0,31}` (ASCII, at most 32 scalars) and unique per pattern. A name that does not match is a syntax error at the first offending scalar; a repeated name is `ERR_RE_DUPLICATE_GROUP_NAME`. The three spellings `(?P<n>..)`, `(?<n>..)`, `(?'n'..)` are equivalent; the three back-reference spellings `(?P=n)`, `\k<n>`, `\k{n}` are equivalent.
- **RGX-LEX-14** (MUST) Property names in `\p{..}` / `\P{..}` are matched loosely: ASCII case-insensitively, ignoring `_`, `-` and spaces; accepted forms are a general category (`L`, `Lu`, `Letter`, ...), a script (`Greek`, `Script=Greek`, `sc=Grek`), a script extension (`scx=Latn`, `Script_Extensions=Latin`), `General_Category=..` / `gc=..`, or a binary property; `\pL` is the one-letter form and `\p{^X}` is not a form. An unknown name is `ERR_RE_UNKNOWN_UNICODE_PROPERTY` at the backslash; an unclosed brace is a syntax error. The minimum set of binary properties is `Any ASCII Alphabetic Lowercase Uppercase Cased White_Space Emoji Emoji_Presentation Extended_Pictographic ID_Start ID_Continue XID_Start XID_Continue Hex_Digit ASCII_Hex_Digit Math Dash Diacritic Join_Control Regional_Indicator`; the full list is the property table of `$std::unicode` (PENDING R3-RGX-14).
- **RGX-LEX-15** (MUST) Hex scalar escapes: `\xHH` takes exactly two hex digits; `\x{..}` and `\U{..}` take one to six hex digits (leading zeros allowed) inside braces; the value MUST be `<= 10FFFF` and MUST NOT be a surrogate (`D800`..`DFFF`). A missing digit, a missing closing brace, a value out of range or a surrogate is a syntax error at the backslash (vectors TV-I13, TV-I14). In byte mode under `(?-u)` only `\xHH` may denote a byte above `7F` (RGX-UNI-12).

---

# 4. COMPLETE GRAMMAR AND CONSTRUCT SUPPORT MATRIX

The grammar is given over **tokens** (Section 3); whitespace and comments have already been removed in extended mode. Terminals in quotes are single tokens.

## 4.1 Pattern, alternation, concatenation

```ebnf
pattern        = alternation ;
alternation    = concatenation , { "|" , concatenation } ;
concatenation  = { term } ;                                  (* empty concatenation = empty match *)
term           = assertion | quantified | directive | comment ;
quantified     = atom , [ quantifier ] ;
quantifier     = repetition , [ "?" | "+" ] ;                (* "?" lazy, "+" possessive *)
repetition     = "*" | "+" | "?" | "{" , digits , "}" | "{" , digits , "," , "}" | "{" , digits , "," , digits , "}" ;
digits         = digit , { digit } ;
```

- **RGX-GRM-01** (MUST) An empty alternative is legal (`a|`, `|a`, `(|a)`, `()`); the empty pattern matches the empty string at every position. Alternation has the lowest precedence, then concatenation, then quantifiers.
- **RGX-GRM-02** (MUST) Greedy, lazy and possessive quantifiers: `e*`, `e+`, `e?`, `e{m}`, `e{m,}`, `e{m,n}` are greedy (prefer more iterations); the same with the suffix `?` are lazy (prefer fewer); with the suffix `+` are possessive (BT only, Section 4.14). `e{m}?` and `e{m}+` are accepted and equivalent in span to `e{m}` (a fixed count has no choice), the suffix only fixes the parse priority and the possessive status. A suffix other than one `?` or `+` is a second quantifier (RGX-LEX-06).
- **RGX-GRM-03** (MUST) Bounded repetition: `0 <= m <= n`; `m` and `n` are at most `max_repeat` (default `1000`, Section 6). `e{0}` matches the empty string and keeps the groups of `e` (they are permanently unset); `e{0,0}` equals `e{0}`.

## 4.2 Atoms and groups

```ebnf
atom           = literal | "." | class | shorthand | property | grapheme | line_break
               | escape_scalar | quoted | group | backreference ;
group          = "(" , alternation , ")"                                       (* capturing *)
               | "(?:" , alternation , ")"                                     (* non-capturing *)
               | "(?P<" , name , ">" , alternation , ")"                       (* named capturing, 3 spellings *)
               | "(?<" , name , ">" , alternation , ")"
               | "(?'" , name , "'" , alternation , ")"
               | "(?" , flags , ":" , alternation , ")"                        (* flag group *)
               | "(?>" , alternation , ")" ;                                   (* atomic, BT *)
directive      = "(?" , flags , ")" ;                                          (* applies to the rest of the enclosing group *)
comment        = "(?#" , { ? any scalar except ")" ? } , ")" ;
flags          = flag_on , [ "-" , [ flag_off ] ] | "-" , flag_off ;           (* "(?-)" is an error *)
flag_on        = flag , { flag } ;   flag_off = flag , { flag } ;
flag           = "i" | "m" | "s" | "x" | "u" | "a" | "U" | "R" ;
name           = ( letter | "_" ) , { letter | digit | "_" } ;                 (* ASCII, at most 32 scalars *)
```

- **RGX-GRM-04** (MUST) Capturing groups are numbered `1, 2, ...` by the position of their **opening** parenthesis, left to right; named groups are numbered in the same sequence (a name is an alias of its number); group `0` is the whole match. Non-capturing, flag, atomic and look-around groups are not numbered. The number of groups is fixed by the parse and is never changed by simplification (RGX-AST-02).
- **RGX-GRM-05** (MUST) A flag letter may appear at most once in `flag_on` and at most once in `flag_off`, and not in both (`(?ii)`, `(?i-i)`: `ERR_RE_PATTERN_SYNTAX_ERROR` at the second occurrence); an unknown letter is a syntax error at the letter; `(?-)`, `(?)`, `(?-:...)` are syntax errors; `(?au)` (both on in one directive) is `ERR_RE_CONFLICTING_FLAGS` at the `(`. Across separate directives the later one wins (`(?a)(?u)` leaves Unicode on).
- **RGX-GRM-06** (MUST) A group must be closed by the end of the pattern (`ERR_RE_PATTERN_SYNTAX_ERROR` at the opener); an unmatched `)` is a syntax error at the `)`.
- **RGX-GRM-07** (MUST) A directive `(?flags)` is not an atom and cannot be quantified; its effect is lexical (RGX-FLG-05).
- **RGX-GRM-08** (MUST) `(?P=name)` / `\k<name>` / `\k{name}` / `\N` (N >= 1) reference a group. The group MUST exist in the final group table (earlier or later in the pattern); otherwise syntax error at the reference. Forward references and references to an enclosing open group are syntactically legal and unset at match time (RGX-CAP-09).

## 4.3 Assertions

```ebnf
assertion      = "^" | "$" | "\A" | "\z" | "\Z" | "\b" | "\B" | "\G" | "\b{start}" | "\b{end}"
               | "(?=" , alternation , ")" | "(?!" , alternation , ")"
               | "(?<=" , alternation , ")" | "(?<!" , alternation , ")" ;
```

- **RGX-GRM-09** (MUST) `\b{` accepts only `start` and `end`; any other name (`\b{wb}`, `\b{foo}`) is a syntax error at the backslash (UAX #29 word boundaries are NS, PENDING R3-RGX-18).
- **RGX-GRM-10** (MUST) Assertions are zero-width and are not quantifiable (RGX-LEX-06); `(?:^)*` is legal because the group is an atom.

## 4.4 Character classes

```ebnf
class          = "[" , [ "^" ] , class_expr , "]" ;
class_expr     = class_union , { set_op , class_union } ;     (* left associative, one precedence level *)
set_op         = "&&" | "--" | "~~" ;                         (* intersection, difference, symmetric difference *)
class_union    = class_item , { class_item } ;
class_item     = class_scalar | class_range | shorthand | property | posix_class | class ;
class_range    = class_scalar , "-" , class_scalar ;          (* start <= end *)
class_scalar   = ? any scalar except \ [ ] ? | escape_scalar | "\" , ascii_punct ;
posix_class    = "[:" , [ "^" ] , posix_name , ":]" ;
shorthand      = "\d" | "\D" | "\w" | "\W" | "\s" | "\S" | "\h" | "\H" | "\v" | "\V" ;
property       = ( "\p" | "\P" ) , ( letter | "{" , prop_name , "}" ) ;
```

- **RGX-GRM-11** (MUST) Class semantics: a class denotes a set of scalars (text mode) or bytes (byte mode, `(?-u)`). Juxtaposition is union and binds tighter than the set operators; the three operators have equal precedence and associate left (`[a-z&&[^aeiou]--x]` is `(([a-z]&&[^aeiou])--x)`). `^` complements the whole class after set evaluation, within the scalar universe `0..10FFFF` minus the surrogates (text mode) or `0..FF` (byte mode). With the case flag the class is **closed under simple case folding before** complementation (RGX-UNI-09). POSIX classes are ASCII-only in every mode (`[[:alpha:]]` is `[A-Za-z]`; use `\p{..}` for Unicode) and `[:^name:]` is their complement within the ASCII range intersected with the class universe, i.e. in text mode `[[:^alpha:]]` also contains every non-ASCII scalar. An empty class result (`[a&&b]`, `[^\x00-\x{10FFFF}]`) is legal and matches nothing. A single class holds at most `65535` syntactic items (`ERR_RE_SIZE_LIMIT_EXCEEDED`, RGX-LIM-08).
- **RGX-GRM-12** (MUST) Named-group syntax is regex syntax and keeps its angle brackets and quotes (`(?P<y>..)`, `(?<y>..)`, `(?'y'..)`); the round-3 square-bracket rule for generics does not apply inside a pattern value, and a source text such as `(?P[y]..)` is a corruption, not a spelling (the library 5.3 and 14.1 examples were corrected).

## 4.5 Escapes, shorthand and Unicode classes

Section 2 (RGX-ESC-09) lists every escape. The defining sets, in text mode with Unicode semantics on (the default, RGX-UNI-03):

| Escape | Definition |
| :-- | :-- |
| `\d` | `\p{Nd}` (decimal digit) |
| `\w` | `\p{Alphabetic}` + `\p{M}` + `\p{Nd}` + `\p{Pc}` + `\p{Join_Control}` |
| `\s` | `\p{White_Space}` |
| `\h` | `U+0009 U+0020 U+00A0 U+1680 U+180E U+2000..U+200A U+202F U+205F U+3000` |
| `\v` | `U+000A U+000B U+000C U+000D U+0085 U+2028 U+2029` |
| `\D \W \S \H \V` | complement within the scalar universe |
| `.` | any scalar except `\n` (any scalar with the dot-all flag; also except `\r` under CRLF mode, RGX-NLN-03) |
| `\N` | any scalar except `\n` regardless of dot-all |
| `\R` | `(?:\r\n|[\n\x0B\x0C\r\x85\u{2028}\u{2029}])` as an ordered alternation (not atomic) |
| `\X` | one extended grapheme cluster of UAX #29 (at least one scalar; never matches at the end of text) |

Under ASCII semantics (`AsciiOnly`, `(?a)`, `(?-u)`): `\d = [0-9]`, `\w = [0-9A-Za-z_]`, `\s = [\t\n\x0B\x0C\r ]`; `\h`, `\v`, `\R`, `\X`, `\p{..}` keep their Unicode definitions (`\p` is explicit).

## 4.6 Back-references and conditionals

```ebnf
backreference  = "\" , nonzero_digit , { digit } | "\k<" , name , ">" | "\k{" , name , "}" | "(?P=" , name , ")" ;
```

- **RGX-GRM-13** (MUST) A back-reference matches the exact text last captured by the group, compared scalar by scalar, with simple case folding when the case flag is on at the reference. Status BT (RGX-SUP-08). Conditionals `(?(1)yes|no)`, recursion `(?R)`, `(?1)`, `\K`, branch reset `(?|..)`, callouts and `(*VERB)` have no grammar rule: they are rejected (NS, RGX-SUP-12).

## 4.7 POSIX front-ends

- **RGX-GRM-14** (MUST) `RegexFlags::PosixExtended` (ERE) and `RegexFlags::PosixBasic` (BRE) replace the lexer of Section 3 by the POSIX token set and produce the same AST; both imply `LeftmostLongest` (POSIX leftmost-longest overall), ASCII class semantics (no locale), no inline flag groups, no look-around, no lazy or possessive quantifiers, no `\d \w \s \b` shorthand, no `[=a=]` or `[.ch.]` bracket elements (`ERR_RE_PATTERN_SYNTAX_ERROR`; collating elements and equivalence classes are not provided). ERE: metacharacters `. [ ] ( ) * + ? { } | ^ $ \`; `^` and `$` are anchors everywhere; a back-reference is a syntax error; `\` + a metacharacter is that literal. BRE: `\( \) \{ \}` are the group and bound operators, `*` is a literal at the start of an expression or after `\(`, `^` is an anchor only at the start of the pattern or after `\(`, `$` only at the end or before `\)`, `\1`..`\9` are back-references (BT), `\+ \? \|` are not provided. With both flags set: `ERR_RE_CONFLICTING_FLAGS`. The `Multiline` flag has the `REG_NEWLINE` meaning: `.` and non-matching lists exclude `\n`, `^`/`$` match at line boundaries (PENDING R3-RGX-11 for GNU extensions).

## 4.8 Case, scope and flags in the grammar

Flag directives and flag groups carry no AST node; they resolve into per-node attributes during the parse (RGX-FLG-05).

## 4.9 Construct support matrix

Status: **FSA** = supported in the linear-time engines (guarantee of RGX-GEN-03); **BT** = supported in the bounded backtracker only (opt-in, step-limited); **NS** = not supported. The column "Engine doc" states agreement with [`regex-parser-engine.md`](../engines/regex-parser-engine.md) 16.2 after the reconciliation of Section 0.4.

| # | Construct | Spelling | Status | Diagnostic when unavailable | Engine doc |
| :-: | :-- | :-- | :-: | :-- | :-: |
| 1 | literal scalar, literal span | `a`, `\Q..\E`, `\.` | FSA | - | agrees |
| 2 | scalar escapes | `\xHH \x{..} \U{..} \n \t \r \f \a \0` | FSA | - | agrees |
| 3 | dot, `\N` | `.` `\N` | FSA | - | agrees |
| 4 | classes, ranges, negation | `[a-z]` `[^..]` | FSA | - | agrees |
| 5 | POSIX classes | `[[:alpha:]]` | FSA | - | agrees |
| 6 | set operations, nested classes | `&& -- ~~` `[a[b]]` | FSA | - | agrees |
| 7 | shorthand classes | `\d \D \w \W \s \S \h \H \v \V` | FSA | - | agrees |
| 8 | Unicode properties, scripts, categories | `\p{..} \P{..} \pL` | FSA | `ERR_RE_UNKNOWN_UNICODE_PROPERTY` | agrees |
| 9 | line break, grapheme cluster | `\R` `\X` | FSA | - | agrees |
| 10 | anchors | `^ $ \A \z \Z` | FSA | - | agrees |
| 11 | word boundaries | `\b \B \b{start} \b{end}` | FSA (look-around bits) | - | agrees |
| 12 | search-start anchor | `\G` | FSA (search-start only) | - | agrees |
| 13 | alternation | `a\|b` | FSA | - | agrees |
| 14 | greedy and lazy quantifiers | `* + ? {m,n}` `*? +? ?? {m,n}?` | FSA | `ERR_RE_QUANTIFIER_OVERFLOW` | agrees |
| 15 | possessive quantifiers | `*+ ++ ?+ {m,n}+` | BT | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 16 | capturing, named, non-capturing groups | `(..) (?P<n>..) (?<n>..) (?'n'..) (?:..)` | FSA | `ERR_RE_DUPLICATE_GROUP_NAME` | agrees |
| 17 | flag directives and flag groups | `(?i) (?i:..) (?-s)` | FSA | `ERR_RE_CONFLICTING_FLAGS` | agrees |
| 18 | inline comment | `(?#..)` | FSA | - | added (was absent) |
| 19 | atomic group | `(?>..)` | BT | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 20 | back-references | `\1 \k<n> \k{n} (?P=n)` | BT | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 21 | look-ahead | `(?=..) (?!..)` | BT | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 22 | look-behind (bounded) | `(?<=..) (?<!..)` | BT | `ERR_RE_UNSUPPORTED_FEATURE`; unbounded: `ERR_RE_LOOKBEHIND_UNBOUNDED` | agrees |
| 23 | conditionals | `(?(1)a\|b)` | NS | `ERR_RE_UNSUPPORTED_FEATURE` | corrected (was "partial BT") |
| 24 | keep-out `\K` | `\K` | NS | `ERR_RE_UNSUPPORTED_FEATURE` | corrected |
| 25 | recursion, subroutine calls | `(?R) (?1)` | NS | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 26 | verbs, callouts, branch reset | `(*SKIP) (?C) (?\|..)` | NS | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 27 | named characters, octal, control escapes | `\N{..} \012 \cA \e` | NS | `ERR_RE_PATTERN_SYNTAX_ERROR` | agrees |
| 28 | UAX #29 word boundaries | `\b{wb}` | NS | `ERR_RE_PATTERN_SYNTAX_ERROR` | agrees |
| 29 | collating elements, equivalence classes | `[[.ch.]] [[=a=]]` | NS | `ERR_RE_PATTERN_SYNTAX_ERROR` | agrees |
| 30 | multi-pattern set | `PatternSet` / `RegexSet` | FSA | `ERR_RE_SET_TOO_LARGE` | agrees |
| 31 | POSIX BRE / ERE front-ends | `PosixBasic`, `PosixExtended` | FSA (BRE back-references BT) | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |

- **RGX-SUP-01** (MUST) Each construct has exactly the status of the table above. A tool that reports "supported constructs" MUST derive its answer from the table.
- **RGX-SUP-02** (MUST) A compile that finds a BT construct while `Backtrack` is not enabled MUST fail with `ERR_RE_UNSUPPORTED_FEATURE` at the construct, never run it and never enable the backtracker implicitly. `Engine::Auto` selects the backtracker for a BT construct **only** when the caller allowed it (`RegexFlags::Backtrack`).
- **RGX-SUP-03** (MUST) NS constructs fail with `ERR_RE_UNSUPPORTED_FEATURE` if they are well-formed in another dialect (conditionals, `\K`, recursion, verbs, branch reset, callouts) and with `ERR_RE_PATTERN_SYNTAX_ERROR` if they are not well-formed in the Vetra grammar (`\N{..}`, octal, `\cX`, `\e`, `\uXXXX`, `\b{wb}`).
- **RGX-SUP-04** (MUST) Bounded look-behind: the body's maximum match length in bytes MUST be finite and at most `65535`; alternatives of different lengths are allowed (`(?<=a|bc)`); `*`, `+`, `{m,}` and unbounded repetition inside the body, and back-references inside the body, make it unbounded. Diagnostic: `ERR_RE_LOOKBEHIND_UNBOUNDED` (raised only when the backtracker is enabled; under the default engine the construct is `ERR_RE_UNSUPPORTED_FEATURE` first, RGX-GEN-07).
- **RGX-SUP-05** (MUST) Possessive quantifiers and atomic groups: the first successful match of the body, in priority order, is committed; the construct never gives characters back (`a++a` never matches).
- **RGX-SUP-06** (MUST) Look-around groups are zero-width; positive look-ahead and look-behind keep the captures they set; negative ones set none (RGX-CAP-08). Nesting is allowed up to `nest_limit`.
- **RGX-SUP-07** (MUST) A pattern is **regular** iff it contains no BT or NS construct. Only regular programs may be handed to the lazy DFA, the one-pass DFA, the PikeVM, the divergent D-FSA and the reverse DFA (RGX-LAD-03).
- **RGX-SUP-08** (MUST) Back-reference matching: an unset group fails the reference (not "matches empty"); a group that is still open (self reference) is unset; the comparison is case-folded when the flag is on at the reference.
- **RGX-SUP-09** (MUST) `\G` matches at the search start of the current internal search; in `find_at(text, p)` and `search(text, p)` that is `p`; in an iterator it is the position at which the current search began (the previous match end, or one scalar after an empty match). It is an anchor only in the sense of a position predicate and MUST be resolved by a look-around bit, never by a prefilter skip.
- **RGX-SUP-10** (MUST) `\X` consumes exactly one extended grapheme cluster; it never splits a cluster; the search start MUST be a scalar boundary; at the current position `\X` consumes the cluster obtained by applying the UAX #29 rules to the text **starting at that scalar** (clusters are not recomputed from the start of the haystack, so `\X` may start inside what a left-to-right segmentation of the whole text would call one cluster).
- **RGX-SUP-11** (MUST) Counted repetition of a group that contains a capture keeps one set of capture slots for all copies (RGX-NFA-09).
- **RGX-SUP-12** (MUST) `(?(n)yes|no)`, `(?(<name>)..)`, `\K`, `(?R)`, `(?n)`, `(?&name)`, `(*VERB)`, `(?C)`, `(?|..)` are NOT SUPPORTED in this version of the language. Enabling conditionals and `\K` in the bounded backtracker is an open question (PENDING R3-RGX-06).

---

# 5. SEMANTICS

## 5.1 Match modes

- **RGX-SEM-01** (MUST) **Reference semantics.** The result of every operation is defined by the prioritised thread simulation of RGX-PIK-* applied to the program of RGX-NFA-*: among all matches that start at the leftmost possible position, the reported match is the one whose thread has the highest priority. This is the match that an equivalent depth-first backtracking engine with the same ordering would report first ("leftmost-first", Perl/PCRE2/Python/Java/Rust/RE2 default). Every other strategy MUST return exactly this span and exactly these captures (RGX-LAD-01).
- **RGX-SEM-02** (MUST) **Priority order.** Concatenation orders by the priority of its first differing component. Alternation `a|b` prefers `a` over `b`. A greedy quantifier prefers one more iteration over leaving the loop; a lazy quantifier prefers leaving. `e?` greedy prefers `e`; `e??` prefers empty. A counted repetition `e{m,n}` is the concatenation of `m` copies of `e` and `n - m` nested optional copies `(?:e(?:e(?:e)?)?)?` with the quantifier's greediness; `e{m,}` is `m` copies followed by `e*`. The `U` flag swaps greedy and lazy for `* + ? {}` quantifiers lexically (RGX-FLG-08); possessive quantifiers are not swapped. Forks of the divergent engine carry the priority vector of this rule (RGX-DIV-06).
- **RGX-SEM-03** (MUST) **Leftmost-longest** (`RegexFlags::LeftmostLongest`, POSIX): among matches that start at the leftmost position the reported match is the **longest**; greedy/lazy distinctions and alternation order do not change the reported span. When several parses give the longest span, group 0 is that span and the captures of the highest-priority parse of that span are reported provided they form a valid parse; the exact POSIX sub-expression rule is PENDING (R3-RGX-05) and only group 0 is guaranteed. `LeftmostLongest` with `Backtrack` is `ERR_RE_CONFLICTING_FLAGS`.
- **RGX-SEM-04** (MUST) A match is a **parse**: a path through the program. `fullmatch` succeeds iff **some** parse spans the whole text (it is `search` of `\A(?:p)\z`, so `fullmatch("a|ab", "ab")` is `[0,2)`), and it reports the highest-priority such parse; `match_prefix` is `\A(?:p)` and reports the leftmost-first match anchored at offset `0`, not the longest prefix.
- **RGX-SEM-05** (MUST) **Search.** `search(text, p)` considers start positions `p, p+1, ...` (scalar boundaries in text mode) in increasing order and returns the first start with a match. Assertions see the whole text, including the bytes before `p` (`^`, `\A`, `\b`, look-behind use real context; only `\G` is relative to `p`). `find` returns span only (no capture bookkeeping); `shortest_match` returns the end offset of the **earliest-ending** match over all start positions at or after `p`, without resolving priority; it is not the end of the leftmost-first match and MUST NOT be used to derive spans.
- **RGX-SEM-06** (MUST) `is_match` is true iff some start position has a match; it equals `find(...) != None`.

## 5.2 Empty matches and iteration

- **RGX-SEM-07** (MUST) **Iteration algorithm** (`find_iter`, `findall`, `finditer`, `split`, `sub`, stream matchers). Let `last_end` be `none`, `pos = 0`. Repeat: let `m = search(text, pos)`; if none, stop. If `m` is empty **and** `m.end == last_end`, **discard** it and set `pos = m.end + 1 scalar`; otherwise report `m`, set `last_end = m.end`, and set `pos = m.end` if `m` is non-empty, `pos = m.end + 1 scalar` if empty. Stop when `pos` exceeds the text length. Consequences: an empty match **adjacent to the end of the previous match is skipped** (Rust/RE2/Go behaviour); an empty match at the end of text is reported once unless adjacent; `x*` over `"abxd"` reports `[0,0) [1,1) [2,3) [4,4)` and not `[3,3)`. Python 3.7+ `re.finditer`, Java `Matcher.find`, Perl and PCRE report the adjacent empty match (`re.sub("x*", "-", "abxd")` is `-a-b--d-`; Vetra gives `-a-b-d-`); a migration MUST account for this (TV-G02, TV-S03).
- **RGX-SEM-08** (MUST) After an empty match the next search starts **one scalar** later (1..4 bytes in text mode, one byte in byte mode with Unicode off), never one byte inside a scalar (TV-G05: `x*` over `"éa"` reports `[0,0) [2,2) [3,3)`). Every operation that iterates terminates: each iteration either consumes input or advances `pos` by at least one scalar.
- **RGX-SEM-09** (MUST) `sub`, `subn` and `split` use exactly the spans of RGX-SEM-07. `split(text, max_split)` returns the pieces between spans (`text[prev_end .. m.start]`), plus the remainder; it does not include captures (`split_keep_captures` does); `max_split == 0` means unlimited and `max_split = k` stops after `k` splits; `splitn(n)` returns at most `n` pieces. `sub(template, text, count)` replaces the first `count` spans (0 = all) and expands the template per library 5.3; a template reference to a missing group is `ERR_RE_INVALID_CAPTURE_GROUP`, a malformed template `ERR_RE_INVALID_TEMPLATE`. `sub_literal` performs no template processing. `split` over `x*` and `"axb"` is `["", "a", "b", ""]` (TV-S02).
- **RGX-SEM-10** (MUST) The empty pattern and any nullable pattern are legal: they match the empty string where the grammar allows.

## 5.3 Capture groups

- **RGX-CAP-01** (MUST) Capture slots are `2 * (groups + 1)` offsets; group `i` occupies slots `2i` (open) and `2i + 1` (close). A capture API reports `(start, end)` byte offsets on scalar boundaries.
- **RGX-CAP-02** (MUST) **Path semantics.** The captures reported are those written along the winning thread's path: a group's span is the span between the **last** execution of its open and close `Save` instructions on that path. A group that is never executed on the path is **unset**.
- **RGX-CAP-03** (MUST) **Last iteration, no reset.** When a group is inside a repeated sub-expression its span is the span of the last iteration **in which it participated**; slots are not cleared between iterations. Hence `(a|b)+` over `"ab"` gives group 1 = `"b"`, and `(?:(a)|b)*` over `"ab"` keeps group 1 = `"a"` (TV-F03). (ECMAScript, which clears per iteration, differs.)
- **RGX-CAP-04** (MUST) **Unset groups.** An unset group has `participated == false`, `value == ""`, `start_byte == end_byte == u64::MAX`; `group(i)` returns `None`; template expansion yields the empty string; a back-reference to it fails (RGX-SUP-08).
- **RGX-CAP-05** (MUST) **Nested quantified groups.** Inner groups keep the value of the last iteration of the **outer** loop in which they participated (`((a)|(b))+` over `"ab"`: group 1 = `[1,2)`, group 2 = `[0,1)`, group 3 = `[1,2)`, TV-F05); an inner group that participated in an earlier iteration and not in the last keeps its earlier value.
- **RGX-CAP-06** (MUST) **Empty iterations.** A loop body that can match empty is lowered so that an iteration that consumes nothing after the first cannot repeat (RGX-NFA-06, RGX-PIK-05): `(a*)*` and `(a*)+` over `"b"` both match empty with group 1 = `[0,0)` (TV-C11, TV-C12), as in Perl and Python.
- **RGX-CAP-07** (MUST) A group that matches empty is **set** (`()` over `"x"` gives group 1 = `[0,0)`); unset and empty are distinguishable.
- **RGX-CAP-08** (MUST) Captures set inside a positive look-around persist after the assertion; captures set inside a negative look-around are discarded (they are unset); captures inside an atomic or possessive body follow the committed match.
- **RGX-CAP-09** (MUST) A reference to an unset or still-open group fails (RGX-SUP-08).
- **RGX-CAP-10** (MUST) Capture extraction is performed only for the winning path, once (RGX-DIV-13); losing forks never write slots. `NoCaptures` skips slot bookkeeping and `captures` then reports group 0 only.

## 5.4 Flags

- **RGX-FLG-01** (MUST) There is **one** `RegexFlags` flag enum, the library enum. Pattern-level flags (settable inline) and API-level flags:

| API name | Inline | Meaning | Default |
| :-- | :-: | :-- | :-: |
| `IgnoreCase` | `i` | simple case folding (Unicode CaseFolding C+S) or ASCII folding in ASCII mode | off |
| `Multiline` | `m` | `^` / `$` at line boundaries | off |
| `DotAll` | `s` | `.` also matches line terminators | off |
| `Extended` | `x` | whitespace and `#` comments ignored (RGX-LEX-08) | off |
| `Unicode` | `u` | Unicode semantics for classes, boundaries, folding and (byte mode) scalar atoms | **on** in text mode; off in byte mode |
| `AsciiOnly` | `a` | ASCII semantics (the negation of `u` for classes, boundaries, folding) | off |
| `SwapGreed` | `U` | swap greedy and lazy quantifiers | off |
| `CrLf` | `R` | `\r`, `\n`, `\r\n` are line terminators | off |
| `LeftmostLongest` | - | POSIX leftmost-longest | off |
| `Backtrack` | - | enable the bounded backtracker (BT constructs) | off |
| `NoCaptures` | - | skip capture bookkeeping | off |
| `Literal` | - | the pattern is a plain literal (no metacharacters) | off |
| `Bytes` | - | byte mode: haystack is `$buf[u8]`, atoms are bytes when Unicode is off | off |
| `PosixBasic`, `PosixExtended` | - | POSIX front-ends (RGX-GRM-14) | off |
| `InvertMatch`, `LineNumbers`, `CountOnly`, `MemoryMapped` | - | grep flags; not pattern flags; `(?v)` and friends are syntax errors | off |

Conflicts (`ERR_RE_CONFLICTING_FLAGS`): `AsciiOnly` with `Unicode`; `Literal` with `Extended`; `LeftmostLongest` with `Backtrack`; `PosixBasic` with `PosixExtended`.

- **RGX-FLG-02** (MUST) `i` uses **simple** case folding only (CaseFolding.txt statuses `C` and `S`, one scalar to one scalar). Full folding (`ß` to `ss`) and locale or Turkic tailoring are not applied (R3-RGX-07). `(?i)k` matches U+212A KELVIN SIGN; `(?i)ß` matches U+1E9E; `(?i)i` does not match U+0130 and `(?i)ı` (U+0131) does not match `I`; `(?i)straße` does not match `STRASSE` (TV-E21 to TV-E26).
- **RGX-FLG-03** (MUST) Under ASCII semantics folding is restricted to `A-Z`/`a-z`.
- **RGX-FLG-04** (MUST) Case folding applies to literals, to classes (the class is closed under folding, then complemented, RGX-UNI-09), to POSIX classes and to `\p{..}` classes (`(?i)\p{Lu}` matches lower-case letters too) and to back-references (BT).
- **RGX-FLG-05** (MUST) **Scoping.** A directive `(?flags)` changes the flags for the **rest of the enclosing group**, including later alternatives of that group (`(?i)a|b` and `x(?i)a|b` make `b` case-insensitive too); `(?flags:..)` changes them only inside its body; the API flags are the initial state of the top level. Flags are lexical: they are resolved during the parse into attributes of each literal, class, dot, anchor, boundary and back-reference node (`i m s u U R`), and are not run-time state. `x` affects only the lexer (RGX-LEX-08); at a `(?x)` directive the remaining text of the group is lexed in the new mode.
- **RGX-FLG-06** (MUST) `m`: `^` matches at position `0` and after every line terminator (including at the end of text after a final terminator); `$` matches at the end of text and before every line terminator. Without `m`: `^` is `\A` and `$` is `\z` (**not** "before a final newline"; use `\Z`, RGX-NLN-02).
- **RGX-FLG-07** (MUST) `s`: `.` matches every scalar including line terminators. `\N` ignores it.
- **RGX-FLG-08** (MUST) `U`: for quantifiers written in its scope, `e*` means `e*?` and `e*?` means `e*` (likewise `+ ? {}`). Possessive suffixes are unchanged.
- **RGX-FLG-09** (MUST) `R`: Section 5.7 (RGX-NLN-03).
- **RGX-FLG-10** (MUST) `Literal`: every scalar of the pattern is a literal, no escape is interpreted, group count is `0` captures; it is exclusive with `Extended`.

## 5.5 Unicode, byte mode, normalization

- **RGX-UNI-01** (MUST) **Conformance level.** The language conforms to UTS #18 Level 1 (RL1.1 hex notation, RL1.2 properties, RL1.2a compatibility properties via the definitions of Section 4.5, RL1.3 subtraction and intersection, RL1.4 simple word boundaries, RL1.5 simple loose matches, RL1.6 line boundaries as defined by Section 5.7, RL1.7 code-point matching) with these declared deviations: RL1.5 uses simple folding only; RL1.6 line boundaries are `\n` by default (`\R` and `CrLf` give the others). From Level 2 it provides RL2.2 extended grapheme clusters (`\X`) and `\b{start}`/`\b{end}`; it does **not** provide RL2.1 canonical equivalents, RL2.3 default word boundaries, RL2.4 default loose matches (full folding), RL2.5 name properties, RL2.6 wildcards. Unicode version = `$std::unicode::VERSION` (single pinned version per toolchain).
- **RGX-UNI-02** (MUST) **Atoms.** In text mode every atom (literal, `.`, class, shorthand, property) matches exactly one scalar; `\X` matches one grapheme cluster; offsets are bytes at scalar boundaries. Code points, bytes and graphemes are three different units: `.` is one scalar, `\X` is one cluster, `(?-u)` byte atoms exist only in byte mode.
- **RGX-UNI-03** (MUST) **Default mode.** In text mode Unicode semantics are **on**: `\d \w \s \b` and case folding use the Unicode definitions of Section 4.5; `AsciiOnly` (or `(?a)`, or `(?-u)`) restricts them to ASCII. The `Unicode` flag is the explicit spelling of the default and is accepted everywhere (`Unicode` with `AsciiOnly` is `ERR_RE_CONFLICTING_FLAGS`). `\p{..}` is Unicode in every mode.
- **RGX-UNI-04** (MUST) `\b` is the boundary between a word scalar (`\w` in the current mode) and a non-word scalar or the text edge; it is **not** the UAX #29 word boundary. `\b{start}` holds where the next scalar is a word scalar and the previous is not; `\b{end}` where the previous is a word scalar and the next is not.
- **RGX-UNI-05** (MUST) **Invalid UTF-8.** Text-mode APIs take `str` and are valid by construction; a raw byte buffer given to a text-mode API MUST be validated first and is rejected with `ERR_RE_INVALID_UTF8_INPUT` if ill formed (offset in `from_utf8`'s `valid_up_to`). A `find_at` offset inside a scalar is `ERR_RE_INVALID_UTF8_INPUT` in `debug` and rounds up to the next boundary in `release` (library 5).
- **RGX-UNI-06** (MUST) **Byte mode.** `BytePattern` / `RegexFlags::Bytes` matches `$buf[u8]` that may contain ill-formed UTF-8. Where Unicode is **off** the atoms are bytes (`.` is one byte except `\n`, `[^a]` is one byte, `\xFF` is the byte). Where Unicode is **on** (`(?u)`) atoms are scalars and they match only well-formed sequences: ill-formed bytes never match a Unicode atom, and a scalar atom never matches part of a well-formed sequence's tail (TV-J05). Positions where a match may start in byte mode are all byte positions; Unicode atoms start only at positions where a well-formed scalar begins.
- **RGX-UNI-07** (MUST) The mode inside a pattern is lexical: `(?u)` and `(?-u)` switch per group, so one pattern may mix scalar and byte atoms in byte mode. In **text** mode `(?-u)` is accepted and means ASCII semantics for classes, boundaries and folding while atoms stay scalar-sized.
- **RGX-UNI-08** (MUST) Normalization is a non-goal (RGX-SRC-03): the engine compares scalar sequences; no canonical or compatibility equivalence, no combining-mark reordering, no Hangul composition.
- **RGX-UNI-09** (MUST) **Class folding.** With `i` on, a class `C` denotes `fold_closure(C)`, where `fold_closure` adds every scalar whose simple case folding equals the folding of some member; a negated class is `complement(fold_closure(C))`, so `(?i)[^k]` matches neither `K` nor U+212A (TV-B23).
- **RGX-UNI-10** (MUST) Property classes (`\p`, `\P`) refer to the pinned Unicode version; `\P{X}` is the complement within the scalar universe; `\p{scx=..}` uses Script_Extensions.
- **RGX-UNI-11** (MUST) The grapheme-cluster definition is UAX #29 extended grapheme clusters of the pinned version; `\X` over `"e" U+0301 "x"` matches `"e" U+0301` then `"x"` (TV-J08), and over a ZWJ family sequence matches the whole 18-byte sequence (TV-J10).
- **RGX-UNI-12** (MUST) `\xHH` with `HH > 7F` is rejected in text mode under `(?-u)` (it would denote an ill-formed byte, `ERR_RE_PATTERN_SYNTAX_ERROR`); in byte mode under `(?-u)` it is the byte; in text mode with Unicode on it is `U+00HH`.

## 5.6 Anchor and assertion predicates

- **RGX-NLN-01** (MUST) Predicates at position `p` of haystack `h` (`n = len(h)`), with `prev` = the scalar ending at `p` and `next` = the scalar starting at `p` (absent at the ends; absent counts as non-word):

| Assertion | Holds at `p` iff |
| :-- | :-- |
| `\A` | `p == 0` |
| `\z` | `p == n` |
| `\Z` | `p == n`, or `h[p..n]` is exactly one line terminator (`\n`; under CrLf also `\r` or `\r\n`) |
| `^` (no `m`) | `p == 0` |
| `$` (no `m`) | `p == n` |
| `^` (`m`) | `p == 0`, or `h[p-1] == \n`; under CrLf: `h[p-1] == \n`, or (`h[p-1] == \r` and `h[p] != \n`) |
| `$` (`m`) | `p == n`, or `h[p] == \n`; under CrLf: `h[p] == \r`, or (`h[p] == \n` and `h[p-1] != \r`) |
| `\b` | `is_word(prev) != is_word(next)` |
| `\B` | `is_word(prev) == is_word(next)` |
| `\b{start}` | `!is_word(prev) && is_word(next)` |
| `\b{end}` | `is_word(prev) && !is_word(next)` |
| `\G` | `p == search_start` |

## 5.7 Newline conventions

- **RGX-NLN-02** (MUST) `\n` (U+000A) is the only line terminator for `^`, `$`, `\Z` and `.` unless `CrLf` is on. `$` without `m` matches only at the end of text (it differs from Perl, PCRE, Python and Java, where it also matches before a final newline; use `\Z`, which is Perl's `\Z`; Python's `\Z` is Vetra's `\z`). `\R` and `\v` recognise the wider set independent of flags.
- **RGX-NLN-03** (MUST) `CrLf` (`R`): line terminators are `\r`, `\n` and `\r\n`; there is no `^` or `$` position between the `\r` and the `\n` of a pair; `.` additionally excludes `\r` (and `\n` unless `s`); `\Z` accepts one final terminator of the three forms. Byte-mode patterns with Unicode off use the same byte predicates.
- **RGX-NLN-04** (MUST) Line terminators are never translated by the engine; input is matched as stored (the I/O layer's text-mode translation is outside the regex rules). `GrepEngine` line splitting is a library rule (library 7.2).

---

# 6. STATIC CHECKS AND LIMITS

All limits are checked at **compile time** unless stated; a search never raises a limit error except the backtracker's budget and depth (RGX-BKT-*), and cancellation. Defaults are those of `RegexOptions` (library 3) and `RegexLimits` (engine 18); the two structures are one set of knobs (RGX-LIM-12).

| Limit | Default | Knob | Error (public) | Engine counterpart | Rule |
| :-- | :-: | :-- | :-- | :-- | :-: |
| pattern source length | `1 MiB` (1 048 576 bytes) | constant | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-01 |
| group nesting depth | `250` | `nest_limit` | `ERR_RE_NEST_LIMIT_EXCEEDED` | `ERR_RGX_NEST_LIMIT` | LIM-02 |
| capture groups | `65 534` | constant | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-03 |
| repetition bound | `1000` | `max_repeat` | `ERR_RE_QUANTIFIER_OVERFLOW` | none (PENDING R3-RGX-01) | LIM-04 |
| compiled program size (NFA states, UTF-8 expansion, repetition expansion) | `10 MiB` | `size_limit` | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-05 |
| class items | `65 535` per class | constant | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-08 |
| look-behind length | `65 535` bytes | constant | `ERR_RE_LOOKBEHIND_UNBOUNDED` | `ERR_RGX_LOOKBEHIND_UNBOUNDED` | SUP-04 |
| lazy-DFA cache | `2 MiB` per thread | `dfa_size_limit` | none (clear, then PikeVM); `ERR_RE_DFA_STATE_LIMIT_EXCEEDED` only for `Engine::Dfa` | none | LIM-06 |
| backtracker steps | `10 000 000` | `backtrack_steps` / `step_budget` | `ERR_RE_STEP_BUDGET_EXCEEDED` | `ERR_RGX_STEP_BUDGET_EXCEEDED` | LIM-07 |
| backtracker depth | `1024` | `backtrack_depth` | `ERR_RE_BACKREF_DEPTH_EXCEEDED` | none | LIM-07 |
| pattern set size | `4096` patterns, combined `size_limit` | `max_set_patterns` | `ERR_RE_SET_TOO_LARGE` | `ERR_RGX_SET_TOO_LARGE` | LIM-09 |
| stream window | `max_match_len` 64 KiB | `StreamMatcher.new` | `ERR_RE_STREAM_WINDOW_OVERFLOW` (strict) | `ERR_RGX_STREAM_WINDOW_OVERFLOW` | ASY-10 |
| prefilter table build | literal sets of RGX-PRE-04 | internal | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_PREFILTER_BUILD` | PRE-06 |

- **RGX-LIM-01** (MUST) A pattern whose UTF-8 length exceeds `1 048 576` bytes is rejected before lexing. Diagnostic: `ERR_RE_SIZE_LIMIT_EXCEEDED`, offset `0`.
- **RGX-LIM-02** (MUST) **Nesting.** The depth of nested `(`..`)` groups of every kind **plus** the depth of nested classes `[..]` MUST be at most `nest_limit`; the `nest_limit + 1`-th opener is the error token (a pattern of `250` nested `(` and one atom is legal, one with `251` is `ERR_RE_NEST_LIMIT_EXCEEDED` at byte offset `250`). The parser MUST NOT use native recursion deeper than `nest_limit` (it uses an explicit stack or a depth counter), so a pattern can never overflow the native stack; every AST pass (simplification, analysis, NFA construction) is likewise iterative or bounded by `nest_limit`.
- **RGX-LIM-03** (MUST) More than `65 534` capturing groups: `ERR_RE_SIZE_LIMIT_EXCEEDED` at the opener of group `65 535`.
- **RGX-LIM-04** (MUST) A bound `m` or `n` of a counted repetition above `max_repeat` (default `1000`), or above `u32::MAX` (including values with more than ten digits), is `ERR_RE_QUANTIFIER_OVERFLOW` at the `{`. The limit is per bound and unconditional: it is not relaxed when the expansion would be small. `a{1000}` is legal, `a{1001}` is not (TV-I31). The engine band `E9290..E9299` has no member for this condition; the condition is therefore reported with the std-level variant only (PENDING R3-RGX-01).
- **RGX-LIM-05** (MUST) **Program size.** The size of a compiled program is `16 * (NFA instructions) + 8 * (sparse transition entries) + (literal and class tables)` bytes (an instruction counts `16` bytes, a sparse entry `8`). Repetition expansion multiplies: `e{m,n}` charges `n` copies of `e` (RGX-NFA-09). A program larger than `size_limit` is rejected during construction, at the construct whose expansion crossed the limit (`(a{1000}){1000}` crosses it at the outer `{1000}`, offset `9`, TV-I32). Construction MUST stop as soon as the limit is crossed (it MUST NOT allocate the oversized program first).
- **RGX-LIM-06** (MUST) **DFA budget.** The lazy DFA's cache (states, transition tables, state identities) is bounded by `dfa_size_limit` per thread cache; when full the cache is **cleared** (RGX-DFA-14) and, after repeated thrash, the search falls through to the next rung (RGX-DFA-17). This is never an error, except that `Engine::Dfa` (forced, no fallback) reports `ERR_RE_DFA_STATE_LIMIT_EXCEEDED` when even a single search cannot make progress within the budget. `dfa_size_limit` smaller than the minimum working set (one start state plus one transition row plus one new state) is treated as "always thrash".
- **RGX-LIM-07** (MUST) **Backtracker budget.** Each instruction attempt decrements the step budget; at zero the search stops with `ERR_RE_STEP_BUDGET_EXCEEDED` (no partial result). A stack deeper than `backtrack_depth` frames stops with `ERR_RE_BACKREF_DEPTH_EXCEEDED`. When both trigger, the budget error wins.
- **RGX-LIM-08** (MUST) A single class (nested classes included; items are counted **syntactically**, before set evaluation) with more than `65 535` items is `ERR_RE_SIZE_LIMIT_EXCEEDED` at the opening `[`; classes are otherwise charged to the program size through their UTF-8 automaton (RGX-UTF-*). A class with a huge number of scalars but few ranges (`\p{L}`, `[^a]`) is cheap by construction.
- **RGX-LIM-09** (MUST) `PatternSet::new` rejects more than `max_set_patterns` patterns and a combined program above `size_limit` with `ERR_RE_SET_TOO_LARGE`; each member pattern is validated individually first and reports its own error with the member index.
- **RGX-LIM-10** (MUST) **Static checks that are errors even if the pattern is never used:** syntax; unknown or duplicate group names; unresolved references; invalid ranges; flag conflicts; unknown properties; BT/NS constructs under the default engine; unbounded look-behind with the backtracker; limits above. **Checks that are never errors:** an empty class, a pattern that can never match (`a\bb`, `[a&&b]`), unreachable alternatives; implementations MAY surface them as lints.
- **RGX-LIM-11** (MUST) Limits are compile-time constants of the compiled program: a program compiled with one limit set MUST NOT be reinterpreted with another; `to_bytes`/`from_bytes` carry the limits that were in force and the layout version; a blob of another layout version is `ERR_RE_PATTERN_SYNTAX_ERROR` with message `"incompatible compiled form"` (library 5).
- **RGX-LIM-12** (MUST) One knob set. `RegexLimits` (engine) and `RegexOptions` (library) denote the same limits: `RegexLimits.size_limit = RegexOptions.size_limit`, `dfa_size_limit = dfa_size_limit`, `nest_limit = nest_limit`, `step_budget = backtrack_steps`, `max_set_patterns` (library `PatternSet` argument); `RegexLimits` also carries `max_repeat` and `backtrack_depth`. A value of `0` for `step_budget` disables the backtracker entirely (a BT construct is then `ERR_RE_UNSUPPORTED_FEATURE`); a value of `0` for any other limit is a configuration error and the compile is rejected with `ERR_RE_SIZE_LIMIT_EXCEEDED` at offset `0`.
- **RGX-LIM-13** (MUST) Search-time guards: the bounded backtracker with a visited bitset is used only when `instructions * (haystack_len + 1) <= 262 144` bits per search (RGX-LAD-05); haystack offsets are `u64`; a haystack longer than `2^63 - 1` bytes is not representable and MUST be processed through streaming.
- **RGX-LIM-14** (MUST) Compile-time patterns (`regex_compile_const`, `Pattern.must_compile` in a `$const` initialiser) report every compile error of this section as a compile-time diagnostic whose message carries the `RegexError` variant name and offset; the registered code of that diagnostic is PENDING (R3-RGX-03).

---

# 7. COMPILATION AND EXECUTION PIPELINE RULES

```text
 pattern value ──lex──▶ tokens ──parse──▶ AST ──validate──▶ AST* ──simplify──▶ AST** ──analyze──▶ facts
                                                                                          │
        ┌───────────────────────────────────────────────────────────────────────────────┘
        ▼
   literal/prefilter extraction ─┐
   NFA (forward, priority)   ────┼──▶ program (immutable, atomically published)
   NFA (reverse, all-matches) ───┤        │
   UTF-8 automata, byte classes ─┘        ├─▶ lazy DFA (fwd, rev), one-pass DFA, PikeVM, bounded backtracker
                                          └─▶ divergent D-FSA windows (SIME / MIME)
```

- **RGX-LAD-00** (MUST) Stage outputs are pure functions of `(pattern value, flags, limits)`; no stage consults the haystack, the clock, a random source or the hardware (SIMD width and thread count select *how* a stage runs in Section 7.12, never *what* it produces).

## 7.1 AST normal form

```ebnf
node   = Empty | Fail | Lit(scalar_seq, fold) | Class(range_set, fold) | Dot(dotall, crlf) | Look(kind)
       | Cat(node {, node}) | Alt(node {, node}) | Repeat(node, min, max, mode)      (* mode: Greedy | Lazy | Possessive *)
       | Group(index, name?, node) | Atomic(node) | Ahead(node, neg) | Behind(node, neg, maxlen)
       | Backref(index, fold) | Grapheme | LineBreak ;
```

- **RGX-AST-01** (MUST) The parser produces exactly this node set. Flags are resolved into node attributes (`fold`, `dotall`, `crlf`, `unicode`, `swap`) at parse time (RGX-FLG-05); no flag node survives. `max = infinity` is `u32::MAX`. `Fail` is a node that matches nothing (empty class, `\b` impossible cases are *not* detected). `Cat` and `Alt` have at least two children after normalization; `Group` indices are the numbering of RGX-GRM-04.

## 7.2 Simplification rules

Simplification is optional for correctness but if performed it MUST apply only the rules below, each under its soundness condition.

- **RGX-AST-02** (MUST) **Invariants of every rewrite**: (a) the set of capture groups and their indices is unchanged (a group inside a removed sub-expression remains in the group table and is reported unset); (b) the priority order of threads is unchanged; (c) the span and the captured spans of every group on the winning path are unchanged; (d) the set of constructs of status BT/NS is unchanged (a rewrite never hides a BT construct from gating, and never introduces one); (e) assertions keep their positions relative to consumed text.

| Rule | Rewrite | Soundness condition |
| :-- | :-- | :-- |
| S1 flatten | `Cat(a, Cat(b, c)) -> Cat(a, b, c)`; same for `Alt` | always (associativity of concatenation and ordered alternation) |
| S2 empty in cat | drop `Empty` children of `Cat`; `Cat() -> Empty`; `Cat(x) -> x` | always |
| S3 non-capturing unwrap | remove `(?:..)` wrappers (they are not nodes) | always |
| S4 literal merge | `Cat(Lit(a), Lit(b)) -> Lit(a b)` | both literals have the same `fold` attribute |
| S5 single-scalar alt to class | `Alt(c1, .., ck) -> Class(union)` when every `ci` is a single-scalar `Lit` or a `Class`/`Dot` | no captures inside, same `fold`; sound under leftmost-first because every alternative consumes exactly one scalar, so any alternative that matches gives the same span and no capture differs |
| S6 prefix factoring | `Alt(Cat(p, x1), Cat(p, x2)) -> Cat(p, Alt(x1, x2))` for **adjacent** alternatives with a common literal prefix `p` | `p` is a literal (no group, no assertion); order of the alternatives is preserved; never applied across non-adjacent alternatives (which would reorder priorities); under `LeftmostLongest` reordering is also allowed |
| S7 repeat degenerate | `e{1} -> e`, `e{0} -> Empty` (groups of `e` stay in the table), `e{0,1} -> e?`, `e{0,} -> e*`, `e{1,} -> e+` | always |
| S8 nested repeat | `(?:e+)+ -> e+`, `(?:e*)+ -> e*`, `(?:e+)* -> e*`, `(?:e*)* -> e*` | `e` contains no `Group` and no `Backref`; same greediness mode (a mix of greedy and lazy is left untouched) |
| S9 class normalisation | sort and merge ranges; evaluate `&& -- ~~`; fold-close then complement (RGX-UNI-09); drop empty alternatives of a class | always; `Class(empty) -> Fail` |
| S10 fail propagation | `Cat(.., Fail, ..) -> Fail`; drop `Fail` branches of `Alt` (an `Alt` of only `Fail` is `Fail`); `Repeat(Fail, 0, ..) -> Empty`; `Repeat(Fail, m>=1, ..) -> Fail` | always; groups inside removed `Fail` branches remain in the table |
| S11 anchored prefix | leading `\A` (or `^` without `m`) sets the program flag `anchored_start` | the assertion is at the start of every alternative of the top level |
| S12 literal case | `Lit(fold=true)` of scalars that have no case variants becomes `Lit(fold=false)` | the scalars' folding class has size 1 |
| S13 possessive on class | none provided: possessive and atomic nodes are opaque to every rewrite | - |

- **RGX-AST-03** (MUST NOT) No rewrite may be applied across a `Behind`, `Ahead`, `Atomic`, `Backref` node boundary except S1-S3, S7, S9.
- **RGX-AST-04** (MUST) **Analysis** (`facts`) computed once from AST**: `nullable`, `min_len`, `max_len` (in bytes, `infinity` allowed), `anchored_start`, `anchored_end`, `has_captures`, `has_backref`, `has_lookaround`, `has_atomic`, `has_unicode_word_boundary`, `has_look` (set of assertion kinds), `required_lookbehind` (bytes), `is_regular`, `one_pass_candidate`, literal sets (RGX-PRE-*). `facts` are conservative: `nullable` and `max_len` MAY over-approximate, `min_len` MAY under-approximate; they MUST NOT err the other way.

## 7.3 Literal and prefilter extraction

A literal **sequence** `Seq` is a finite set of byte strings together with an *exactness* flag per member (`exact`: the string is the entire match text of the sub-pattern; `inexact`: the string is a proper prefix, suffix or inner part).

- **RGX-PRE-01** (MUST) **Soundness.** A prefix set `P` (suffix set `S`, inner required literal `I`) is sound iff every match of the pattern starts with (ends with, contains) at least one member. A prefilter MUST be sound; it is a pure optimization: results with and without it are identical (RGX-LAD-01).
- **RGX-PRE-02** (MUST) **Extraction per node** (prefix direction; suffix is the mirror):

| Node | Result |
| :-- | :-- |
| `Empty`, assertions | `{ "" exact }` |
| `Lit(s)` | `{ s exact }`; with `fold`, the set of case variants (every simple-folding combination) if their count stays within the limit, else `inexact` of the longest foldless prefix |
| `Class` with `<= 10` scalars | the scalars' UTF-8 encodings, exact; larger classes: **infinite** (no prefilter) |
| `Cat(a, b)` | cross product of `exact` members of `a` with `b`'s sequence if the product fits the limit; otherwise `a`'s members made `inexact` and `b` dropped; any member that is `inexact` stops the product |
| `Alt(..)` | union (exact only if all branches are exact); order irrelevant (candidates only) |
| `Repeat(e, 0, ..)` | contains `""` therefore **infinite** |
| `Repeat(e, m>=1, n)` | `e`'s sequence made `inexact` (and, if `m == n` and exact and small, the `m`-fold product) |
| `Group(e)`, `Atomic(e)` | `e` |
| `Ahead`, `Behind`, `Backref`, `Dot`, `Grapheme`, `LineBreak` | **infinite** (prefix and suffix); look-around bodies never contribute |

- **RGX-PRE-03** (MUST) A sequence that contains the empty string, or is infinite, yields **no prefilter**.
- **RGX-PRE-04** (MUST) **Limits.** At most `64` literals per set and at most `64` bytes per literal; a longer set is trimmed to the shortest common prefixes (still sound) or dropped. Total set bytes at most `4096`. The limits are tuning constants; exceeding them never raises an error except through `ERR_RGX_PREFILTER_BUILD` when a table cannot be built (RGX-PRE-06).
- **RGX-PRE-05** (MUST) **Strategies**, in order of preference: (1) whole pattern is one literal -> `memmem` (Two-Way with SIMD first/last-byte filter); (2) alternation of at most `64` literals -> Teddy-style multi-literal scan, more than `64` -> Aho-Corasick; (3) required prefix set -> candidate start positions, each verified by the anchored engine at that position, in ascending order; (4) required inner or suffix literal -> **absence test** (no occurrence at or after the search start means no match) and **skip-ahead** (RGX-PRE-08); (5) `anchored_start` -> a single run at offset `0` (or at the search start for `\G`).
- **RGX-PRE-06** (MUST) A prefilter table that exceeds its memory budget is not built; the search proceeds without it. `ERR_RGX_PREFILTER_BUILD` (mapped to `ERR_RE_SIZE_LIMIT_EXCEEDED`) is raised only if the caller forced a prefilter-only engine.
- **RGX-PRE-07** (MUST) **Verification context.** A candidate is verified by running the program at the candidate with the **whole haystack visible**, so that assertions, `\b`, look-behind and `\G` see their real context; a prefilter MUST NOT be applied to a pattern whose `required_lookbehind` reaches before the candidate unless verification starts early enough or sees the preceding bytes.
- **RGX-PRE-08** (MUST) **Inner and suffix literals.** The engine MUST NOT locate the *start* of a match by running a reverse automaton from the first occurrence of an inner or suffix literal: that is unsound for leftmost-first when the part before the literal can start earlier through a later occurrence. Allowed: (a) the absence test; (b) skip-ahead, where the pattern is `A · L · B` with `L` a required literal and `A` of finite maximal length `W`: the search starts at `max(search_start, q - W)` for the first occurrence `q` of `L` (every match starts at least `W` bytes before one of its literal occurrences, so no earlier start can match). If `W` is infinite only the absence test applies. A reverse automaton MAY be used only from a **known end** (RGX-DFA-18).
- **RGX-PRE-09** (SHOULD) **Adaptive disabling.** A prefilter whose candidate hit rate exceeds `1` candidate per `16` haystack bytes is disabled for the rest of the search and the lint `W_RGX_PREFILTER_USELESS` is recorded (it is a runtime counter, not a diagnostic that fails a call).
- **RGX-PRE-10** (MUST) Literal-case rule: with `fold` on, a literal prefilter matches case variants byte-exactly (it does not use ASCII-only folding for non-ASCII scalars); under ASCII semantics only ASCII letters vary.

## 7.4 NFA construction (Thompson)

The engine is **Thompson-derived** (engine 2 diagram); Glushkov position automata are not part of the pipeline. A position-automaton implementation MAY be used internally as an optimization only if it is observationally identical to the construction below (RGX-NFA-12).

Instruction set of the forward program:

| Instruction | Operands | Meaning |
| :-- | :-- | :-- |
| `Bytes(lo, hi, next)` | byte range | consume one byte in `[lo, hi]` |
| `Sparse(entries)` | `[(lo, hi, next)]` disjoint, sorted | consume one byte; at most one entry matches |
| `Split(first, second)` | two targets | epsilon; `first` has higher priority |
| `Union([t0, .., tk])` | ordered targets | epsilon; `t0` highest priority |
| `Look(kind, next)` | assertion | epsilon if the assertion holds at the current position |
| `Save(slot, next)` | slot number | epsilon; record the current offset in `slot` |
| `Match(pattern_id)` | id | accept |
| `Fail` | - | dead |
| BT-only: `Backref(i, fold, next)`, `LookStart/LookEnd(neg, dir, maxlen)`, `AtomicStart/AtomicEnd`, `PossessiveLoop` | | executed by the backtracker only |

- **RGX-NFA-01** (MUST) **Fragments.** Construction is compositional: each AST node yields a fragment `(start, outs)` where `outs` is the list of dangling edges patched to the next fragment. Priority is encoded exclusively by the order of `Split`/`Union` targets (first = preferred); no other mechanism (thread ids, counters) may influence priority.
- **RGX-NFA-02** (MUST) Per node:

| Node | Fragment |
| :-- | :-- |
| `Empty` | `start = next` (no instruction) |
| `Lit(s)` | chain of `Bytes` over the UTF-8 encoding of each scalar (folded: `Class` of the case variants) |
| `Class(R)` | UTF-8 automaton of `R` (RGX-UTF-*), alternatives joined by `Sparse`/`Union` in sorted order |
| `Dot` | UTF-8 automaton of the dot set (RGX-UTF-06) |
| `Cat(a, b)` | patch `a.outs` to `b.start` |
| `Alt(a1, .., ak)` | `Union([a1.start, .., ak.start])`; every `ai.outs` dangle to the join |
| `Group(i, e)` | `Save(2i) -> e -> Save(2i+1)` |
| `Look(kind)` | `Look(kind, next)` |
| `Fail` | `Fail` |

- **RGX-NFA-03** (MUST) Greedy `e?`: `Split(e.start, out)`, `e.outs -> out`. Lazy `e??`: `Split(out, e.start)`.
- **RGX-NFA-04** (MUST) Greedy `e*` (non-nullable `e`): `L: Split(e.start, out)`, `e.outs -> L`. Lazy: `L: Split(out, e.start)`.
- **RGX-NFA-05** (MUST) Greedy `e+`: `e.start` first, `e.outs -> L`, `L: Split(e.start, out)`. Lazy: `L: Split(out, e.start)`. Every copy of `e` of a counted repetition has distinct instructions but the **same** capture slot numbers (RGX-SUP-11).
- **RGX-NFA-06** (MUST) **Nullable bodies.** If `e` is nullable, `e*` is lowered as `(?:e+)?` and `e*?` as `(?:e+?)??`, so that an iteration that consumes nothing cannot loop; `e+` of a nullable body keeps the loop edge, and the PikeVM's visited rule (RGX-PIK-05) removes the second pass at the same position. This reproduces Perl results: `(a*)*` over `"b"` captures `[0,0)`.
- **RGX-NFA-07** (MUST) Counted repetition `e{m,n}`: `m` copies of `e` in sequence, followed by `n - m` nested optionals `e(?:e(?:e)?)?` of the same greediness (nested, not a flat chain of independent optionals, so that priorities are those of RGX-SEM-02 and the size is `O(n)` copies); `e{m,}` is `m` copies and `e*` (greedy) / `e*?` (lazy); `e{0}` is `Empty` with its groups registered. Size is charged per copy (RGX-LIM-05).
- **RGX-NFA-08** (MUST) **Start states.** The program has an **anchored** start (pattern entry) and an **unanchored** start: `Union([anchored_start, Class(any-byte) -> back-to-union])` realised as the lazy prefix `(?s-u:.)*?` placed **before** the anchored entry with lowest priority for "advance one more byte"; the prefix is never part of the AST (so `\A` and `^` are not affected) and never writes capture slots.
- **RGX-NFA-09** (MUST) **Slots.** Group `i` uses slots `2i`, `2i + 1`; group `0` is `Save(0)` before the entry and `Save(1)` before `Match`. A program with `NoCaptures` omits every `Save` except those of group `0` (or all of them when only `is_match` is requested).
- **RGX-NFA-10** (MUST) **Reverse program.** The reverse program is built from the reversed AST: `Cat` order reversed, UTF-8 sequences reversed byte by byte, assertions mirrored (`^`/`\A` become end-of-text tests, `$`/`\z` become start tests, `\b{start}` and `\b{end}` swap), `Save` omitted. It has no priorities (all-matches semantics, RGX-DFA-18) and exists only for regular programs.
- **RGX-NFA-11** (MUST) **Multi-pattern programs.** `PatternSet` programs are the `Union` of the member programs, each ending in `Match(pattern_id)`; patterns do not share capture slots.
- **RGX-NFA-12** (MUST) Any alternative construction (Glushkov, bit-parallel Shift-And, Hyperscan-style LimEx) MUST be shown equivalent to this fragment construction on the conformance corpus before it replaces it (RGX-TST-04).
- **RGX-NFA-13** (MUST) **Epsilon closure order.** The closure of a state is the ordered list obtained by depth-first traversal of epsilon edges in `Split`/`Union` target order, skipping states already in the list (first visit wins), evaluating `Look` against the position context and executing `Save` on a private copy of the slots (RGX-PIK-03). The order of the closure IS the priority order.

## 7.5 UTF-8 automaton construction

- **RGX-UTF-01** (MUST) A scalar range `[lo, hi]` over `0..10FFFF` minus `D800..DFFF` is compiled to a set of **byte-range sequences** by the standard splitting algorithm: (1) split at the encoded-length boundaries `7F|80`, `7FF|800`, `FFFF|10000`; (2) split around the surrogate gap so that no sequence encodes `D800..DFFF` (`ED A0..BF` is never emitted); (3) for a range whose bounds share an encoded length `L`, split recursively on the highest-order byte position where `lo` and `hi` differ so that every resulting sequence is a product of per-position byte ranges, with the continuation positions fixed to `80..BF` ranges only where the range spans them; the leading byte ranges follow Table 3-7 (`E0 A0..BF`, `ED 80..9F`, `F0 90..BF`, `F4 80..8F`).
- **RGX-UTF-02** (MUST) The full scalar range (`\p{Any}`, `(?s).`) compiles to exactly the family of well-formed UTF-8 sequences of strings 5.2.1: `[00-7F]`, `[C2-DF][80-BF]`, `[E0][A0-BF][80-BF]`, `[E1-EC][80-BF][80-BF]`, `[ED][80-9F][80-BF]`, `[EE-EF][80-BF][80-BF]`, `[F0][90-BF][80-BF][80-BF]`, `[F1-F3][80-BF][80-BF][80-BF]`, `[F4][80-8F][80-BF][80-BF]` (nine sequences; a compiler MAY merge continuation suffixes).
- **RGX-UTF-03** (MUST) **Suffix sharing.** Sequences are inserted into a trie over **suffixes** (build from the last byte backwards) with a hash-consing cache keyed by `(byte-range, next)`; identical suffix states are shared. The cache is private to one class compilation and is cleared at its end (a shared global cache would couple unrelated programs).
- **RGX-UTF-04** (MUST) The reverse program builds the sequences in reverse byte order; because UTF-8 is self-synchronising, a reversed sequence set accepts exactly the reversed encodings of the scalar set and no other byte string.
- **RGX-UTF-05** (MUST) Sequence order inside a class is the lexicographic order of the sequences; it does not affect priority (the sequences of one class are disjoint, so at most one can match a given scalar).
- **RGX-UTF-06** (MUST) `.` without dot-all is the full range minus `\n` (`[00-09] [0B-7F]` and the multi-byte sequences); with `CrLf` also minus `\r`. In byte mode with Unicode off, `.` is the single-byte class `[00-FF]` minus `\n` (and `\r`).
- **RGX-UTF-07** (MUST) A class compiled in text mode never matches a byte string that is not the UTF-8 encoding of a member; in particular no class matches an ill-formed or truncated sequence. Byte-mode classes under `(?-u)` are plain byte sets.
- **RGX-UTF-08** (MUST) The expansion of a class is charged to the program size (RGX-LIM-05); a pathological class (e.g. thousands of disjoint scalars) is rejected by `size_limit`, not silently truncated.

## 7.6 Byte-class partitioning

- **RGX-BCP-01** (MUST) The alphabet of every DFA is the set of **byte equivalence classes**, a partition of `0..255` such that two bytes in one class are indistinguishable by every `Bytes`, `Sparse` and `Look` instruction of the program. A 257-th symbol, `EOI`, stands for end of text.
- **RGX-BCP-02** (MUST) Construction: mark a boundary before `lo` and after `hi` of every byte range of every instruction; for every `Look` kind add the boundaries of the word-byte set (ASCII mode: `[0-9A-Za-z_]`; Unicode `\b`: the ASCII word set plus a boundary before `80`), of `\n` (and `\r` under CrLf) for line assertions; classes are the maximal runs between boundaries. The number of classes is at most `256`; the class map is a `[u8; 256]` table; `class_count` is stored in the program and `stride = next_power_of_two(class_count + 1)`.
- **RGX-BCP-03** (MUST) The class map is a function of the program only; two programs with equal instruction sets have equal maps. A transition table is addressed `table[state * stride + class]`.
- **RGX-BCP-04** (SHOULD) The map of the reverse program is computed separately.

## 7.7 Lazy DFA

- **RGX-DFA-01** (MUST) A DFA state is identified by the triple **(ordered NFA state list, look-behind flags, look-ahead requirements)** hashed into a cache; two states are the same iff the three components are equal. The ordered list is the epsilon closure in priority order (RGX-NFA-13) restricted to `Bytes`/`Sparse`/`Match` instructions, with duplicates removed (first wins).
- **RGX-DFA-02** (MUST) **Leftmost-first truncation.** When a `Match` instruction appears in the ordered list, every state **after** it in the list (lower priority) is dropped from the DFA state; the state is a match state. For `LeftmostLongest` no truncation is applied (all states are kept) and the DFA runs until it reaches the dead state, recording the last match position.
- **RGX-DFA-03** (MUST) **Look-behind flags** carried in the state: `is_start_of_text`, `is_after_lf`, `is_after_cr` (CrLf), `is_after_word` (previous byte is a word byte). They resolve `^`, `\A`, `(?m)^`, and the previous-side of `\b`, `\B`, `\b{start}`, `\b{end}` at the moment the closure is computed.
- **RGX-DFA-04** (MUST) **Look-ahead** assertions (`$`, `(?m)$`, `\z`, `\Z`, the next-side of `\b`) cannot be decided when a state is created; the state records the set of pending look-ahead assertions and they are resolved **when the next byte class (or `EOI`) is seen**: the transition on class `c` first re-runs the closure with the look-ahead facts implied by `c`, then steps over `c`. Consequently **match states are delayed by one byte**: a match ending at position `p` is observed on the transition out of `p` (including the `EOI` transition at the end of text), and the DFA scan reports `p` as the end.
- **RGX-DFA-05** (MUST) **Start states.** Searching starts in one of five start states chosen from the byte before the start position: start of text, after `\n`, after `\r` (CrLf only), after a word byte, after a non-word byte; each in an anchored and an unanchored variant (the unanchored variant includes the lazy prefix of RGX-NFA-08). The choice MUST be made from the real haystack byte, never assumed.
- **RGX-DFA-06** (MUST) **Unicode word boundary.** If the program contains `\b`, `\B`, `\b{start}` or `\b{end}` under Unicode semantics, the DFA cannot decide `is_word` of a multi-byte scalar from one byte; it MUST **quit** (return `Quit`) when it must classify a byte `>= 80` (as the previous byte at a start position, or as the byte being consumed) and the search continues on the next rung of the ladder (RGX-LAD-04). A quit is not a failure and not thrash. Under ASCII semantics no quit occurs.
- **RGX-DFA-07** (MUST) **Determinization step.** For state `S` and class `c`: (1) resolve pending look-aheads with `c`; (2) for each NFA state in `S` in order, if it is a `Bytes`/`Sparse` instruction whose range contains the class, add its target's closure (in priority order, skipping duplicates, applying `Look` with the flags derived from `c` as the new look-behind); (3) if a `Match` was seen in step 1 (delayed match), mark the *source* transition as a match transition; (4) truncate after the first `Match` (leftmost-first); (5) compute the new look-behind flags from `c`; (6) look up or add the resulting state. The result is a function of `(S, c)` only (memoizable).
- **RGX-DFA-08** (MUST) **Dead state** (empty list): scanning stops. In a forward unanchored search the dead state is reached only after a match was found and all higher-priority threads died; the last recorded match end is the leftmost-first end.
- **RGX-DFA-09** (MUST) The forward DFA reports only the **end** of the leftmost-first match; the **start** is found by the reverse DFA from that end (RGX-DFA-18) and the **captures** by the one-pass DFA, the bounded backtracker or the PikeVM restricted to `[start, end]` (RGX-LAD-06).
- **RGX-DFA-10** (MUST) State accounting: each cached state is charged `stride * 4` bytes of table plus the size of its identity (ordered list, flags); the cache is `dfa_size_limit` bytes including the dead and the unknown sentinel states.
- **RGX-DFA-11** (MUST) Transitions are filled lazily; an unfilled entry is the sentinel `UNKNOWN`; filling is a pure function of RGX-DFA-07, so a search that races no other thread (the cache is per-thread, RGX-ASY-13) is deterministic.
- **RGX-DFA-12** (MUST) **Match kind.** A DFA is built for exactly one match kind: `LeftmostFirst` (truncation of RGX-DFA-02), `LeftmostLongest` (no truncation, last match recorded) or `All` (reverse DFA and set matching, no truncation, every match end observable); the kind is part of the cache identity (RGX-DFA-15) and a state of one kind is never reused for another.
- **RGX-DFA-13** (MUST) **Special states and the scan loop.** Three special states exist: `dead` (empty list), `quit` (RGX-DFA-06) and `unknown` (an unfilled transition); every transition table entry is a state id with a tag in its high bits (match, start, special). The scan loop reads one transition per byte class, checks the tag, and leaves the fast loop only on a tagged value; it performs no allocation; on `unknown` it fills the entry (RGX-DFA-07) and re-reads it.
- **RGX-DFA-14** (MUST) **Cache eviction.** The cache has no per-state eviction. When adding a state would exceed `dfa_size_limit`, the **whole cache is cleared** (all states except the start states of the current search are discarded and the current state is re-added), the clear counter of the search is incremented, and the scan continues from the re-added current state. (The memo cache of the divergent engine, which is LRU, is a different structure: RGX-DIV-14.)
- **RGX-DFA-15** (MUST) The cache is created lazily per search thread and reused across searches of the same program (checked out of the lock-free pool, library 15.3); a cache MUST be reset (states discarded) if the program, the match kind or the byte-class map differs from the last use.
- **RGX-DFA-16** (MUST) Memory of the DFA is independent of haystack size: `O(dfa_size_limit)`.
- **RGX-DFA-17** (MUST) **Thrash.** A search gives up on the DFA and falls to the next rung when it has cleared the cache at least `3` times **and** the average number of haystack bytes consumed per state built since the last clear is below `10`. (Replaces the inconsistent "1 flush per 10 bytes" and "1 clear per 10 KiB" statements, R3-RGX-19.) A give-up is not an error.
- **RGX-DFA-18** (MUST) **Reverse automaton for the start of a match.** Given the end `e` found by the forward DFA, the reverse DFA is run **backwards from `e`**, anchored at `e`, over `h[search_start .. e]`, with *all-matches* semantics (no leftmost-first truncation; it continues until the dead state or until `search_start` is reached) and records the **smallest** position `s` at which a match state is observed. Then `s` is the start of the leftmost-first match. *Proof sketch*: the forward DFA reports the end `e` of the leftmost-first match `[s*, e)`; if some `s < s*` had `[s, e) in L(pattern)` (with the same assertion context), a match would start at `s < s*`, contradicting leftmost; so the minimum `s` equals `s*`. Look-around bits of the reverse run use the real haystack bytes after `e` (the first reverse step sees the byte at `e`).
- **RGX-DFA-19** (MUST) **Minimization.** Minimization (Hopcroft partition refinement, `O(k n log n)`) is allowed only for **fully materialised** DFAs: those built eagerly for `PatternSet`, serialised programs (`to_bytes`) and `$comptime` programs. It MUST NOT be applied to a lazy DFA cache. The initial partition separates (a) match states by their set of pattern ids, (b) match-delayed from non-match, (c) the dead state, (d) states with different look-behind flags; refinement is by transition targets per byte class. A transition's label includes its match flag. Minimization MUST NOT be applied to the one-pass DFA unless the slot-update actions are part of the transition label, and MUST NOT merge states of the forward and the reverse DFA. The minimal DFA is unique up to renaming and MUST give identical results to the unminimized one (RGX-TST-04).
- **RGX-DFA-20** (MUST) Complete-DFA operations (complement, product, equivalence of two DFAs) belong to the model library (`state-machines.md` 2.6); the matching engines never complement a leftmost-first DFA.

## 7.8 One-pass automaton

- **RGX-ONE-01** (MUST) A program is **one-pass** iff, building a DFA of anchored states by the construction of RGX-DFA-07 with the priority-ordered closure, no state has two NFA threads that survive a given byte class **with different continuations** (different target, different slot-update sequence, or one continues while another matches with the continuing thread of lower priority being needed). Equivalently, at every step the next instruction is determined by the current state and the next byte without consulting priority.
- **RGX-ONE-02** (MUST) The one-pass DFA is used only for **anchored** searches (`match_prefix`, `fullmatch`, an anchored pattern, or the capture phase on a span already found by the DFA); it stores, per transition, the slot-update bitset and the match-priority flag; construction detects ambiguity eagerly and returns "not one-pass" (never an error). `Engine::OnePass` forced with an ambiguous pattern is `ERR_RE_UNSUPPORTED_FEATURE`.
- **RGX-ONE-03** (MUST) Case analysis of conflicts: a conflict occurs when two different (target, slots) pairs are reachable on one byte class; when a match is available at the same time as a continuation, the construction is still one-pass iff the order of priority makes the outcome independent of the haystack (the continuation either strictly has priority, in which case the match flag is recorded as "match if the continuation dies next", or it has not). Loops whose body is nullable are never one-pass.
- **RGX-ONE-04** (MUST) Memory is `O(states * stride)`; states are bounded by `size_limit`; a one-pass DFA that would exceed the budget is not built.

## 7.9 PikeVM

- **RGX-PIK-01** (MUST) **Thread lists.** Two ordered lists, `current` and `next`, each with a **sparse set** over NFA state ids (a thread is `(pc, slots)`). Insertion into a list is `add(pc, slots)`: if `pc` is already in the list nothing is added (**first writer wins = highest priority**).
- **RGX-PIK-02** (MUST) **Step at position `p`.** For each thread of `current` in list order: `Bytes`/`Sparse` consuming the byte at `p` -> `add(target, slots)` into `next` (via closure); `Match` -> record the match `(slots)` and **cut off** all later (lower-priority) threads of `current` (leftmost-first); for `LeftmostLongest` no cut: a match is kept iff it starts earlier or (same start and ends later); threads continue. Then swap lists and advance `p`.
- **RGX-PIK-03** (MUST) **Closure and captures.** `add` follows `Split`/`Union` targets in order with an explicit stack; `Save(slot)` writes the current offset into the slots of the thread being expanded and **restores** the previous value when the traversal leaves that branch (stack frame `RestoreCapture`); `Look` evaluates the assertion at `p`; `Match`, `Bytes`, `Sparse` instructions are inserted as threads. No recursion is used (RGX-LIM-02).
- **RGX-PIK-04** (MUST) **Copy-on-write slots.** Slot tables are reference counted; a thread shares its parent's table until a `Save` must write, then the writer clones the table (a table with count 1 is written in place). Memory is `O(m * slots)` per list; a clone is `O(slots)`. The final winner's table is the capture result.
- **RGX-PIK-05** (MUST) **Visited rule / empty loops.** Because a state already in `current`'s sparse set blocks re-entry, a nullable loop revisits its split at the same position only once (the second visit is dropped); combined with RGX-NFA-06 this fixes the capture of nullable bodies and guarantees termination without a "progress check".
- **RGX-PIK-06** (MUST) **Unanchored search.** The start thread (the anchored entry) is added to `current` at every position `p`, **after** all existing threads (lowest priority), until a match has been recorded; once a match is recorded, no new start thread is added (leftmost). In unanchored mode with `LeftmostLongest`, threads that started later than the recorded match start are dropped.
- **RGX-PIK-07** (MUST) **Termination and cost.** The scan ends when the haystack is exhausted or when `current` is empty after a match was recorded. Cost `O(m * n)`; space `O(m)` per list. Every step is preemptible at chunk boundaries (RGX-ASY-04).
- **RGX-PIK-08** (MUST) The PikeVM is the **oracle**: for a regular program its result defines RGX-SEM-01; conformance tests compare every other strategy to it (RGX-TST-04).
- **RGX-PIK-09** (MUST) Byte-mode and text-mode programs both run on bytes; Unicode atoms are UTF-8 automata, so no decoding occurs in the loop; assertions needing the previous or next scalar (`\b`) decode at most `4` bytes around `p`.

## 7.10 Bounded backtracker

- **RGX-BKT-01** (MUST) The bounded backtracker is a prioritised depth-first matcher over the program (including BT instructions) with an **explicit stack** (frames: instruction, position, saved slot, group restore) held in `$vmem.$tier2_dram`; it never recurses on the native stack.
- **RGX-BKT-02** (MUST) **Priority** equals RGX-SEM-02: it explores `Split`/`Union` targets in order and returns the first path that reaches `Match`.
- **RGX-BKT-03** (MUST) **Visited bitset.** For programs with no back-reference and no atomic/possessive construct the matcher keeps a bitset over `(instruction, position)`; a pair already explored (and therefore known to fail) is never explored again, which bounds the work by `instructions * (n + 1)` and makes such a program `O(m * n)` even here. Look-around sub-programs are pure functions of the position and may share the set. For programs with back-references or atomic/possessive constructs the bitset MUST NOT be used.
- **RGX-BKT-04** (MUST) **Atomic and possessive.** `AtomicStart` pushes a barrier frame; when its body reaches `AtomicEnd`, all frames above the barrier are discarded (commit); `PossessiveLoop` is the atomic closure of the greedy loop. Back-tracking never re-enters a committed body.
- **RGX-BKT-05** (MUST) **Look-around.** A look-ahead runs its body as a sub-match from the current position, with its own barrier; positive: success continues with the captures set inside kept; negative: success of the body fails the assertion and discards its captures. A look-behind of bounded length `L` is evaluated by running its body anchored at each start `p - k` for `k` in `min_len..max_len` ascending and requiring a match ending exactly at `p`; captures follow RGX-CAP-08.
- **RGX-BKT-06** (MUST) **Budget.** The step counter is decremented once per instruction attempt (including failed attempts and barrier operations); at zero the search ends with `ERR_RE_STEP_BUDGET_EXCEEDED`. Depth beyond `backtrack_depth` ends with `ERR_RE_BACKREF_DEPTH_EXCEEDED`. The result is deterministic: the same search consumes the same number of steps on every target.
- **RGX-BKT-07** (MUST) The backtracker is never selected implicitly for an untrusted pattern; a caller that accepts user patterns leaves `Backtrack` off, which makes every search linear (library 12.2).
- **RGX-BKT-08** (MUST) **As an accelerator (no BT construct).** Rung 5 of the ladder runs the same matcher on a regular program with the visited bitset when `instructions * (n + 1) <= 262 144` bits; it is then an exact `O(m * n)` engine that cannot exhaust a budget.
- **RGX-BKT-09** (MUST) **ReDoS interception.** If a backtracking run of a **regular** program (forced `Engine::Backtrack` without the bitset) trips the step threshold, the engine MUST hand the search to the PikeVM (RGX-PIK-*), which returns the same result in `O(m * n)`; the hand-off is not an error. If the program contains a BT construct the hand-off is impossible and the result is `ERR_RE_STEP_BUDGET_EXCEEDED`. The hand-off is the transition `backtrack_threshold_tripped` of `AsyncRegexEngineFSM` (RGX-FSM-12).
- **RGX-BKT-10** (MUST) **ReDoS defence summary.** (1) default engines are linear; (2) the backtracker needs an explicit opt-in; (3) it has a step budget and a depth limit; (4) with the visited bitset it is polynomial; (5) hand-off to PikeVM for regular programs; (6) pattern limits (Section 6) bound `m`; (7) cancellation (RGX-ASY-04) bounds latency.

## 7.11 Strategy ladder

- **RGX-LAD-01** (MUST) **Equivalence.** For one program, one haystack and one search start, every strategy (rung) that can answer returns the same value (span, captures, or error-free absence) as the PikeVM; selection changes only cost.
- **RGX-LAD-02** (MUST) **Rungs** (cheapest correct first; an operation tries rungs in this order and a rung that declines or fails hands over to the next):

| Rung | Engine | Eligible when | Declines / fails when |
| :-: | :-- | :-- | :-- |
| 1 | literal / `memmem` / Teddy / Aho-Corasick | whole pattern is a literal or an alternation of at most 64 literals; no captures beyond group 0 | never fails |
| 2 | prefilter + verify | a sound prefix set or skip-ahead literal exists (RGX-PRE-05) | prefilter disabled by RGX-PRE-09; no sound set |
| 3 | one-pass DFA | anchored search, captures requested, program one-pass | not one-pass |
| 4 | lazy DFA forward + reverse DFA | regular program; span only, or span before captures | `Quit` (Unicode `\b`), thrash (RGX-DFA-17), `Engine::Dfa` with no fallback |
| 5 | bounded backtracker (accelerator) | `instructions * (n + 1) <= 262 144` bits, no back-reference | bitset too large |
| 6 | PikeVM | always for regular programs | never fails |
| 8 | bounded backtracker (BT constructs) | the program has a BT construct and `Backtrack` is on | `ERR_RE_STEP_BUDGET_EXCEEDED`, `ERR_RE_BACKREF_DEPTH_EXCEEDED` |

  The **divergent D-FSA** (SIME/MIME) is not a rung: it is an **accelerator** that replaces the scan loop of rungs 3-6 over the divergence window of class-run states (Section 7.12); its decline or failure falls back to the same rung's scalar loop. (The numbering `7` of the engine document's table is retired.) A program with a BT construct skips rungs 3-6 entirely (RGX-LAD-03).
- **RGX-LAD-03** (MUST) Only regular programs enter rungs 1-6 (RGX-SUP-07). A BT program goes to rung 8, optionally with rung 2 as an absence test or candidate filter if the prefilter is sound over its BT constructs (look-around bodies and back-references contribute nothing, RGX-PRE-02).
- **RGX-LAD-04** (MUST) A DFA `Quit` hands the **same search** (not a restart of the call) to rung 5 or 6; matches already determined are not recomputed.
- **RGX-LAD-05** (MUST) Per-operation preference: `is_match`, `find`, `shortest_match` use rungs 1, 2, 4, then 5/6; `search`/`captures` use rungs 3 (if one-pass and anchored), else 4 to find `[start, end)` then 3/5/6 on that span; `PatternSet` uses a multi-pattern DFA (rung 4) with per-pattern PikeVM only for spans; a forced `Engine` (`Dfa`, `PikeVm`, `OnePass`, `Backtrack`) tries only that engine.
- **RGX-LAD-06** (MUST) Capture resolution runs on the span `[start, end]` already found: the one-pass DFA if anchored and one-pass, else the bounded backtracker (rung 5), else the PikeVM; it is `O(m * (end - start))`.
- **RGX-LAD-07** (MUST) The decision (static part: eligibility of rungs 1-3 and 8, one-pass flag, prefilter set) is computed at compile time and cached in the program; the dynamic part (haystack length against the bitset bound, thrash, quit) is evaluated per search. `engine_in_use()` reports the rung that produced the last answer.
- **RGX-LAD-08** (MUST) A rung's failure never changes the answer of an earlier success; rungs are tried per search, and per-operation state (cache clear counters, step budget) is reset at the start of each search.

## 7.12 Divergent D-FSA (SIME / MIME)

This section constrains the engine of chapters 2-9 and 20 of [`regex-parser-engine.md`](../engines/regex-parser-engine.md).

- **RGX-DIV-01** (MUST) **`is_div` classification.** Every `Repeat` node whose `max > min` (or `max = infinity`) is `is_div = true`; every other node is `is_div = false` (a counted repetition with `min == max` is a fixed sequence). The flag is computed in the analysis stage (RGX-AST-04) and stored in the state record `$state_regex_node`.
- **RGX-DIV-02** (MUST) **Eligibility of the fork wavefront.** The fork/lane execution of engine chapter 4 applies to a divergent state only when its body is a **single-token class** (one scalar class in text mode, one byte class in byte mode), because a fork is a *token count* `i` of the maximal run. Other divergent nodes (groups, alternations, nested quantifiers) are executed by the NFA-based rungs and keep `is_div` only for classification and telemetry (R3-RGX-15). Back-references, look-around, atomic and possessive nodes are never eligible.
- **RGX-DIV-03** (MUST) **Run and window.** At a divergent state `s_j` with bounds `(min, max)` the greedy run is `n = min(maximal contiguous tokens in the class, max)`; if `n < min` the state fails immediately. The fork count is `k = min(n - min + 1, MAX_PARALLEL_LANES)` with `MAX_PARALLEL_LANES = 64`; fork `i` consumes `n - i` tokens (greedy) and leaves `i` tokens for the downstream.
- **RGX-DIV-04** (MUST) **Lazy order.** For a lazy divergent state the fork `i` consumes `min + i` tokens and the priority order is ascending in `i` (fewest tokens first); the first window therefore covers the **smallest** counts `min .. min + k - 1`, and later tiers cover the next `k` counts upward (engine 9.2: "`Fork_(k-1)` is promoted to priority 0" describes the reversal of the greedy numbering; the windows are not the same sets of counts). `U` swaps the roles lexically.
- **RGX-DIV-05** (MUST) **Coverage.** The union of the windows of the primary evaluation and of all tail-subgraph tiers MUST cover every count in `[min, n]` before the state may report failure: tier `t` (`t = 0` primary) covers `k` counts; `ceil((n - min + 1) / k)` tiers are needed; `MATCH_FAILED` is reachable from the divergent engine only after all tiers have been exhausted or cancelled by an accepted higher-priority fork (RGX-FSM-05). A window truncated by `MAX_PARALLEL_LANES` that is never continued is a bug.
- **RGX-DIV-06** (MUST) **Priority.** Every fork carries a rank in the total order of RGX-SEM-02: `(priority of this state's choice, priority of the downstream path)` compared lexicographically; nested divergent states concatenate their indices lexicographically; ranks are unique per fork (no ties).
- **RGX-DIV-07** (MUST) **Winner.** The winner is the **highest-priority fork that reaches `$state_accept`**; `argmax matched_count` (engine 9) coincides with it only for a single greedy divergent state. Early termination: when the highest-priority outstanding fork accepts, all lower-ranked forks and queued tier FSAs are cancelled; a fork may be cancelled only if a higher-ranked fork has already accepted or failed to a rank that dominates it.
- **RGX-DIV-08** (MUST) **Arbitration cell.** Proposals `(rank, end)` are packed `best = (rank << 40) | end` and published by a `fetch_min`-class compare-and-swap; `end` is relative to the window start and MUST fit `40` bits (a window is at most `2^40 - 1` bytes; larger scans split the window, RGX-ASY-07); `rank` MUST fit `24` bits (at most `2^24` ranked forks per window, otherwise the tier loop of RGX-DIV-05 provides the remainder); the cell is the single synchronous gate of a scan (RGX-ASY-02).
- **RGX-DIV-09** (MUST) **Captures** are written once, by the winner only, after arbitration (RGX-CAP-10); losing forks have private scratch.
- **RGX-DIV-10** (MUST) **Tail-subgraph fallback.** A tier FSA is instantiated for the sub-program from `s_j` to the accepting state only (the preamble `s_0 .. s_(j-1)` is already committed and is not re-run); it explores the next window of counts; it re-uses the allocation of tier 1 for later tiers (engine 5.2).
- **RGX-DIV-11** (MUST) **Persistence.** `persistancedepth` counts consecutive targets that did **not** need the fallback; when it reaches the threshold the tail FSA allocation is released (`dealloc`) and the counter resets; any target that needs the fallback resets the counter to `0` and keeps the instance. The setting never affects results.
- **RGX-DIV-12** (MUST) **Pipelining.** Reassigning a freed stage `s_i` to the next candidate target (engine chapter 6) MUST NOT change the result for any target: stages hold only the per-target cursor and the fork set; no stage shares mutable state with another.
- **RGX-DIV-13** (MUST) **Determinism of SIME and MIME.** Both models produce bit-identical results; only the computing agent of each fork differs. A fork's evaluation is a pure function of `(state record, token run, downstream program)`.
- **RGX-DIV-14** (MUST) **Memo cache.** `memo_cache` (hash table) and `vector_store` (fingerprint lanes) are an optimization of the *class-run predicate* of one state: a hit means "this exact token run was verified to satisfy this state's class at this state". Rules: (a) the key contains the state id and the run **length**; (b) the value is a pure function of the run content, never of context (position, assertions, flags, downstream); (c) entries are invalidated whenever the program contains a back-reference or look-around and never cross a `CompiledRegex`; (d) the fingerprint is seeded per process; (e) `recmemdep` bounds the number of entries (LRU), `comemsz` bounds the bytes of the memo storage in `$vmem.$tier0_cache`; neither bounds the lazy-DFA cache (that is `dfa_size_limit`, RGX-LIM-06); (f) a hit MUST NOT change any result: in debug builds a `1/1024` sample of hits is re-verified and a mismatch is an internal fault; exactness of the 64-bit fingerprint for adversarial input is an open question (PENDING R3-RGX-09).
- **RGX-DIV-15** (MUST) **Scan windows (`ParallelRegexWorkerPool`).** For a pattern with bounded maximum match length `L`, adjacent windows overlap by `L - 1` bytes and a match is attributed to the window that contains its start; for an unbounded pattern each worker records an open run at its right edge (state vector and start) and the merge step continues it into the next window; matches are merged in window order (engine chapter 11). The merge MUST produce the same list as a single scan, including the adjacency rule of RGX-SEM-07 across window boundaries.

## 7.13 Pattern sets

- **RGX-LAD-09** (MUST) `PatternSet` reports the **set of pattern ids that match somewhere** (ascending), not positions; membership of pattern `i` equals `Pattern::is_match` of member `i`; compilation fails for the whole set if any member fails (RGX-LIM-09); the combined DFA identifies a state by the set of NFA states of all members; minimization (RGX-DFA-19) may be applied to the eager form.

---

# 8. THE FSA AND `$stmac` RULES

Five machines describe the engine and its facade. Three come from the documents (`regex_automaton_fsm`, `AsyncRegexEngineFSM`, `regex_search_lifecycle_fsm`, all amended here where they had gaps) and two are derived from the engine text and are new (`regex_ladder_fsm` from the strategy ladder of engine 17.1, `regex_stream_fsm` from the streaming rules of engine 11, 14.3 and 17.2).

| Machine | Model | Defined in | Instance lifetime | Drives |
| :-- | :-- | :-- | :-- | :-- |
| `regex_automaton_fsm` | `regular-expressions` | 8.2 (engine 10, amended) | one compile, then one per search/target | compile pipeline and the divergent scan |
| `regex_ladder_fsm` | `finite-state-machines` | 8.3 (new) | one per search | strategy choice and fall-through |
| `regex_stream_fsm` | `finite-state-machines` | 8.4 (new) | one per stream | chunked, resumable matching |
| `AsyncRegexEngineFSM` | `finite-state-machines` | 8.5 (engine 14.6, amended) | one per scan job | queueing, pacing, ReDoS hand-off |
| `regex_search_lifecycle_fsm` | `regular-expressions` | 8.6 (library 10, amended) | one per facade call | the library's compile/search/substitute life |

## 8.1 Rules common to all regex machines

- **RGX-FSM-01** (MUST) **E4001.** Every state of every machine is declared as its own `$struct: $state_*`; no state is an integer, string or enum member. A `$stmac` that names a state that is not such a struct, or an `$export` of a machine without its state structs, is rejected. Diagnostic: `ERR_STMAC_STATE_NOT_STRUCT` (`E4001`).
- **RGX-FSM-02** (MUST) **One syntactic form per machine.** `regex_automaton_fsm`, `regex_ladder_fsm`, `regex_stream_fsm` and `regex_search_lifecycle_fsm` use the guarded-block form (Form G: `$current_state`, `$transition: ($from <- .., $to <- .., $guard <- (..)) { .. }`); `AsyncRegexEngineFSM` uses the edge-list form (Form E: `$states`, `$init`, `$transition: (from: .., to: .., on: ..)`). Mixing the forms inside one machine is `ERR_STMAC_MIXED_SYNTAX`.
- **RGX-FSM-03** (MUST) **Guards are pure and partition.** A guard is a side-effect-free boolean over named flags that the previous step's transition body set (`ERR_STMAC_IMPURE_GUARD` otherwise). For every state, the guards of its outgoing transitions MUST be **pairwise exclusive**; where a table says "total" they MUST also be **exhaustive** (exactly one is true whenever the machine is stepped). Overlap is `ERR_STMAC_NONDETERMINISTIC` under `vetra check --strict-stmac`. Declaration order never breaks a tie in these machines.
- **RGX-FSM-04** (MUST) **Ownership and the gate.** Each instance has one owner routine; any routine may enqueue an event (lock-free MPSC); the single synchronous gate of a step is the atomic commit of the active-state pointer (`state-machines.md` 1.6.2, 1.7). A step runs to completion before the next event is dequeued. Instances are never shared between searches or threads; per-thread caches (RGX-ASY-13) are not part of the machine state.
- **RGX-FSM-05** (MUST) **Terminal states.** The terminal states are named per machine in the tables below. A terminal state has either no outgoing transition or only the `rearm` transition to the stated initial-ready state. No other state may be a sink. A state that is not reachable from the initial state is `ERR_STMAC_UNREACHABLE_STATE` (an error under `--strict-stmac`).
- **RGX-FSM-06** (MUST) **Stable identity.** State `$id` values are never reused or renumbered (they appear in `.vsm` checkpoints and telemetry); a new state is appended with the next id. A transition whose `$to` names a missing state is `ERR_STMAC_DANGLING_TRANSITION`.
- **RGX-FSM-07** (MUST) **Failure routing.** A diagnostic of Section 1.4 is raised by a transition into the machine's failure state; the failure state carries the `RegexError` value; no transition out of a failure state reads partial results. A cancel request (`cancel_requested`) is a guard of every non-terminal state of machines 8.3, 8.4, 8.5 (RGX-ASY-04).

## 8.2 `regex_automaton_fsm` (compile and divergent scan)

States (`$id`, struct, role). Ids `0..9` are those of engine 10; id `10` is added.

| Id | Struct | Role | Invariant on entry |
| :-: | :-- | :-- | :-- |
| 0 | `$state_regex_uncompiled` | initial; pattern value, flags and limits bound | pattern value present; no AST; limits positive (RGX-LIM-12) |
| 1 | `$state_regex_ast_built` | lex, parse, validate, simplify, analyze done | AST valid per RGX-GRM-*; group table final; `facts` computed (RGX-AST-04); BT/NS constructs gated (RGX-SUP-02) |
| 2 | `$state_regex_fsa_constructed` | program built and published | NFA, UTF-8 automata, byte classes, prefilter data complete; size within `size_limit`; program immutable and published by one atomic release store (RGX-ASY-12) |
| 3 | `$state_regex_pipelined_stage` | a target is ingested by a stage | cursor `<=` haystack length; stage occupied by exactly one target |
| 4 | `$state_regex_memo_checked` | memo consulted | memo is active (`recmemdep > 0`); lookup happened once for this (stage, state) |
| 5 | `$state_regex_div_forked` | divergent state forked | `1 <= k <= 64`; ranks unique and totally ordered (RGX-DIV-06); window within `[min, n]` |
| 6 | `$state_regex_tail_subgraph_fallback` | tier FSA active | tier index `<` number of tiers; windows disjoint; coverage obligation of RGX-DIV-05 open |
| 7 | `$state_regex_parallel_dispatched` | forks running on SIME lanes or MIME workers | every fork is running, rejected, cancelled or has proposed |
| 8 | `$state_regex_arbitrated_accept` | winner chosen | arbitration cell final; captures written once by the winner (RGX-DIV-09) |
| 9 | `$state_regex_match_failed` | no fork can accept | every count of `[min, n]` covered or dominated (RGX-DIV-05); no capture slot written |
| 10 | `$state_regex_compile_failed` | **added**: compile aborted | carries one `RegexError`; no program published; terminal |

Transitions (the machine is total on guards by RGX-FSM-03). Rows marked **new** are added by this rule book.

| Id | From | To | Guard | Effect / diagnostic |
| :-: | :-- | :-- | :-- | :-- |
| T01 | uncompiled | ast_built | `parse_success` | stages 1-5 of RGX-GEN-07 passed |
| T02 | uncompiled | compile_failed | `compile_error` | **new**: UTF-8, syntax, semantic, gating, structural, nest/length limit (`ERR_RE_*` per Section 1.4) |
| T03 | ast_built | fsa_constructed | `dfsa_compiled` | NFA, UTF-8, byte classes, prefilter, publication |
| T04 | ast_built | compile_failed | `compile_error` | **new**: `ERR_RE_SIZE_LIMIT_EXCEEDED` (program, groups, prefilter build) |
| T05 | fsa_constructed | pipelined_stage | `stream_ingested` | target accepted |
| T06 | pipelined_stage | memo_checked | `memo_active` | |
| T07 | pipelined_stage | div_forked | `!memo_active` | **new**: previously no edge when the memo is off (the machine would stall) |
| T08 | memo_checked | arbitrated_accept | `memo_hit_valid` | bypass; hit is a class-run predicate only (RGX-DIV-14) |
| T09 | memo_checked | div_forked | `memo_miss` | |
| T10 | div_forked | parallel_dispatched | `primary_forks_ready` | |
| T11 | parallel_dispatched | tail_subgraph_fallback | `primary_window_failed && tiers_remaining` | **amended**: the guard now includes `tiers_remaining` |
| T12 | tail_subgraph_fallback | parallel_dispatched | `sub_fsa_spawned` | |
| T13 | parallel_dispatched | arbitrated_accept | `accept_state_reached` | |
| T14 | parallel_dispatched | match_failed | `all_branches_failed` | defined as `primary_window_failed && !tiers_remaining && no_live_fork` (**amended**) |
| T15 | arbitrated_accept | fsa_constructed | `rearm` | **new**: ready for the next target or search (iterators) |
| T16 | match_failed | fsa_constructed | `rearm` | **new** |

- **RGX-FSM-08** (MUST) **Guard partition at `parallel_dispatched`**: `accept_state_reached`, `primary_window_failed && tiers_remaining` and `all_branches_failed` are pairwise exclusive and exhaustive once all forks have settled; `accept_state_reached` takes precedence in time (a settled accept cancels the tier loop, RGX-DIV-07), never by declaration order.
- **RGX-FSM-09** (MUST) A deterministic pattern (no divergent state) executes the same machine with `k = 1` (`div_forked` with one fork); the machine is not bypassed. A pattern that the ladder serves from rungs 1-6 without the divergent accelerator does not instantiate states `3..7` (the machine is then used for compile only: `0 -> 1 -> 2` and `rearm` after each search).
- **RGX-FSM-10** (MUST) Legal sequences are exactly the paths of the table; every other `(state, event)` pair is "no enabled transition" and the event is discarded with a `dropped_events` count (state-machines 1.7); the transitions `T02` and `T04` are the only way to `compile_failed`; `compile_failed` is terminal and the compile call returns `Err`.

The amended code of the added parts (to be merged into the declaration of engine 10):

```vetra
$struct: $state_regex_compile_failed {
    $id: 10;
    $name: "COMPILE_FAILED";
    $desc: "Compile aborted by a RegexError; no program published";
}

$transition: ($from <- &$state_regex_uncompiled, $to <- &$state_regex_compile_failed, $guard <- (compile_error == true)) {
    $current_state <- &$state_regex_compile_failed;
}
$transition: ($from <- &$state_regex_ast_built, $to <- &$state_regex_compile_failed, $guard <- (compile_error == true)) {
    $current_state <- &$state_regex_compile_failed;
}
$transition: ($from <- &$state_regex_pipelined_stage, $to <- &$state_regex_div_forked, $guard <- (memo_active == false)) {
    $current_state <- &$state_regex_div_forked;
}
$transition: ($from <- &$state_regex_arbitrated_accept, $to <- &$state_regex_fsa_constructed, $guard <- (rearm == true)) {
    $current_state <- &$state_regex_fsa_constructed;
}
$transition: ($from <- &$state_regex_match_failed, $to <- &$state_regex_fsa_constructed, $guard <- (rearm == true)) {
    $current_state <- &$state_regex_fsa_constructed;
}
```

## 8.3 `regex_ladder_fsm` (strategy selection per search)

States: ids `0..10`.

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_rladder_planned` | initial; static plan from the program, dynamic facts from the haystack length |
| 1 | `$state_rladder_literal` | rung 1: `memmem` / Teddy / Aho-Corasick |
| 2 | `$state_rladder_prefilter` | rung 2: candidate finding, then verification by a later rung |
| 3 | `$state_rladder_onepass` | rung 3: anchored one-pass DFA |
| 4 | `$state_rladder_lazydfa` | rung 4: forward lazy DFA (+ reverse DFA for the start) |
| 5 | `$state_rladder_backtrack_acc` | rung 5: bounded backtracker with visited bitset (exact `O(m * n)`) |
| 6 | `$state_rladder_pikevm` | rung 6: PikeVM (oracle; never fails) |
| 7 | `$state_rladder_backtrack_bt` | rung 8: bounded backtracker for BT constructs |
| 8 | `$state_rladder_resolving_captures` | captures on a known span (RGX-LAD-06) |
| 9 | `$state_rladder_done` | terminal: result known (match, no match) |
| 10 | `$state_rladder_failed` | terminal: `RegexError` (budget, depth, cancel) |

| Id | From | To | Guard | Note |
| :-: | :-- | :-- | :-- | :-- |
| L01 | planned | literal | `selected == RUNG_LITERAL` | `selected` is one-hot (exclusive by construction, RGX-LAD-07) |
| L02 | planned | prefilter | `selected == RUNG_PREFILTER` | |
| L03 | planned | onepass | `selected == RUNG_ONEPASS` | anchored + captures + one-pass |
| L04 | planned | lazydfa | `selected == RUNG_LAZYDFA` | regular program |
| L05 | planned | backtrack_bt | `selected == RUNG_BACKTRACK_BT` | BT construct and `Backtrack` on |
| L06 | planned | pikevm | `selected == RUNG_PIKEVM` | forced `Engine::PikeVm`, or no cheaper rung eligible |
| L07 | literal | done | `result_known` | never falls through |
| L08 | prefilter | done | `no_candidate` | absence test (RGX-PRE-05) |
| L09 | prefilter | lazydfa | `candidate_found && verify == RUNG_LAZYDFA` | verification of candidates |
| L10 | prefilter | onepass | `candidate_found && verify == RUNG_ONEPASS` | |
| L11 | prefilter | pikevm | `(candidate_found && verify == RUNG_PIKEVM) \|\| prefilter_disabled` | `W_RGX_PREFILTER_USELESS` recorded when disabled |
| L12 | onepass | done | `result_known` | |
| L13 | onepass | backtrack_acc | `!one_pass_ok && bitset_fits` | |
| L14 | onepass | pikevm | `!one_pass_ok && !bitset_fits` | |
| L15 | lazydfa | resolving_captures | `span_found && captures_requested` | |
| L16 | lazydfa | done | `(span_found && !captures_requested) \|\| no_match` | |
| L17 | lazydfa | backtrack_acc | `(quit \|\| thrash) && bitset_fits` | RGX-DFA-06, RGX-DFA-17 |
| L18 | lazydfa | pikevm | `(quit \|\| thrash) && !bitset_fits` | |
| L19 | backtrack_acc | done | `result_known` | cannot exhaust a budget (RGX-BKT-08) |
| L20 | pikevm | done | `result_known` | |
| L21 | backtrack_bt | done | `result_known` | |
| L22 | backtrack_bt | failed | `budget_exhausted \|\| depth_exceeded` | `ERR_RE_STEP_BUDGET_EXCEEDED` / `ERR_RE_BACKREF_DEPTH_EXCEEDED` |
| L23 | backtrack_bt | pikevm | `threshold_tripped && program_regular` | hand-off (RGX-BKT-09) |
| L24 | resolving_captures | done | `captures_resolved` | |
| L25 | done | planned | `rearm` | next search of the same call (iterators) |
| L26 | failed | planned | `rearm` | |
| L27 | each of states 1..8 | failed | `cancel_requested` | `ERR_RE_CANCELLED`; eight explicit edges in the code |

- **RGX-FSM-11** (MUST) **Ladder invariants.** (1) Rungs are visited in non-decreasing rung order except `onepass -> backtrack_acc`/`pikevm`, `lazydfa -> backtrack_acc`/`pikevm` and `backtrack_bt -> pikevm`; a rung is never revisited within one search. (2) `pikevm` is never left except to `done`/`failed` (cancel). (3) Every path from `planned` reaches `done` or `failed`; for a regular program without cancel `failed` is unreachable (`pikevm` cannot fail), which is the linear-time guarantee (RGX-GEN-03). (4) The final value of `done` equals the value the PikeVM would give (RGX-LAD-01); fall-through carries the already-computed facts (end offset, quit position) and never discards a determined result (RGX-LAD-04). (5) The state flags `bitset_fits`, `quit`, `thrash`, `one_pass_ok` are set only by the rung that owns them.

```vetra
$struct: $state_rladder_planned          { $id: 0;  $name: "LADDER_PLANNED";           $desc: "Plan computed; no rung started"; }
$struct: $state_rladder_literal          { $id: 1;  $name: "LADDER_LITERAL";           $desc: "memmem / Teddy / Aho-Corasick"; }
$struct: $state_rladder_prefilter        { $id: 2;  $name: "LADDER_PREFILTER";         $desc: "Candidate positions; verification by a later rung"; }
$struct: $state_rladder_onepass          { $id: 3;  $name: "LADDER_ONEPASS";           $desc: "Anchored one-pass DFA with captures"; }
$struct: $state_rladder_lazydfa          { $id: 4;  $name: "LADDER_LAZY_DFA";          $desc: "Forward lazy DFA, reverse DFA for the start"; }
$struct: $state_rladder_backtrack_acc    { $id: 5;  $name: "LADDER_BACKTRACK_ACC";     $desc: "Bounded backtracker with visited bitset"; }
$struct: $state_rladder_pikevm           { $id: 6;  $name: "LADDER_PIKEVM";            $desc: "Prioritised thread simulation (oracle)"; }
$struct: $state_rladder_backtrack_bt     { $id: 7;  $name: "LADDER_BACKTRACK_BT";      $desc: "Bounded backtracker for BT constructs"; }
$struct: $state_rladder_resolving_captures { $id: 8; $name: "LADDER_RESOLVING_CAPTURES"; $desc: "Captures on a span already found"; }
$struct: $state_rladder_done             { $id: 9;  $name: "LADDER_DONE";              $desc: "Result known"; }
$struct: $state_rladder_failed           { $id: 10; $name: "LADDER_FAILED";            $desc: "RegexError raised"; }

$stmac: ($name <- "regex_ladder_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rladder_planned;

    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_literal, $guard <- (selected == RUNG_LITERAL)) {
        $current_state <- &$state_rladder_literal;
    }
    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_prefilter, $guard <- (selected == RUNG_PREFILTER)) {
        $current_state <- &$state_rladder_prefilter;
    }
    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_onepass, $guard <- (selected == RUNG_ONEPASS)) {
        $current_state <- &$state_rladder_onepass;
    }
    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_lazydfa, $guard <- (selected == RUNG_LAZYDFA)) {
        $current_state <- &$state_rladder_lazydfa;
    }
    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_backtrack_bt, $guard <- (selected == RUNG_BACKTRACK_BT)) {
        $current_state <- &$state_rladder_backtrack_bt;
    }
    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_pikevm, $guard <- (selected == RUNG_PIKEVM)) {
        $current_state <- &$state_rladder_pikevm;
    }

    $transition: ($from <- &$state_rladder_literal, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_prefilter, $to <- &$state_rladder_done, $guard <- (no_candidate == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_prefilter, $to <- &$state_rladder_lazydfa, $guard <- (candidate_found == true && verify == RUNG_LAZYDFA)) {
        $current_state <- &$state_rladder_lazydfa;
    }
    $transition: ($from <- &$state_rladder_prefilter, $to <- &$state_rladder_onepass, $guard <- (candidate_found == true && verify == RUNG_ONEPASS)) {
        $current_state <- &$state_rladder_onepass;
    }
    $transition: ($from <- &$state_rladder_prefilter, $to <- &$state_rladder_pikevm, $guard <- ((candidate_found == true && verify == RUNG_PIKEVM) || prefilter_disabled == true)) {
        $current_state <- &$state_rladder_pikevm;
    }

    $transition: ($from <- &$state_rladder_onepass, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_onepass, $to <- &$state_rladder_backtrack_acc, $guard <- (one_pass_ok == false && bitset_fits == true)) {
        $current_state <- &$state_rladder_backtrack_acc;
    }
    $transition: ($from <- &$state_rladder_onepass, $to <- &$state_rladder_pikevm, $guard <- (one_pass_ok == false && bitset_fits == false)) {
        $current_state <- &$state_rladder_pikevm;
    }

    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_resolving_captures, $guard <- (span_found == true && captures_requested == true)) {
        $current_state <- &$state_rladder_resolving_captures;
    }
    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_done, $guard <- ((span_found == true && captures_requested == false) || no_match == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_backtrack_acc, $guard <- ((quit == true || thrash == true) && bitset_fits == true)) {
        $current_state <- &$state_rladder_backtrack_acc;
    }
    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_pikevm, $guard <- ((quit == true || thrash == true) && bitset_fits == false)) {
        $current_state <- &$state_rladder_pikevm;
    }

    $transition: ($from <- &$state_rladder_backtrack_acc, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_pikevm, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_backtrack_bt, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_backtrack_bt, $to <- &$state_rladder_failed, $guard <- (budget_exhausted == true || depth_exceeded == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_backtrack_bt, $to <- &$state_rladder_pikevm, $guard <- (threshold_tripped == true && program_regular == true)) {
        $current_state <- &$state_rladder_pikevm;
    }
    $transition: ($from <- &$state_rladder_resolving_captures, $to <- &$state_rladder_done, $guard <- (captures_resolved == true)) {
        $current_state <- &$state_rladder_done;
    }

    # cancellation: one explicit edge per active state (L27)
    $transition: ($from <- &$state_rladder_literal, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_prefilter, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_onepass, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_backtrack_acc, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_pikevm, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_backtrack_bt, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_resolving_captures, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }

    $transition: ($from <- &$state_rladder_done, $to <- &$state_rladder_planned, $guard <- (rearm == true)) {
        $current_state <- &$state_rladder_planned;
    }
    $transition: ($from <- &$state_rladder_failed, $to <- &$state_rladder_planned, $guard <- (rearm == true)) {
        $current_state <- &$state_rladder_planned;
    }
}
```

Guard exclusivity: at `backtrack_bt` the three guards `result_known`, `budget_exhausted || depth_exceeded` and `threshold_tripped && program_regular` are exclusive because `threshold_tripped` is raised only for a regular program (which has no budget error, RGX-BKT-09) and `budget_exhausted` only for a BT program; the cancel edges are exclusive with them by the run-to-completion rule (a cancel is observed at the next step boundary, never mid-guard). At `lazydfa` the guards are exclusive because `span_found`, `no_match` and `quit || thrash` are set by mutually exclusive events of one scan.

## 8.4 `regex_stream_fsm` (chunked, resumable matching)

Derived from engine 11 (windows, open runs), engine 14.3 and 17.2 (`MatchStream`) and the library's `StreamMatcher` (library 6). A stream is **single use**: `closed`, `cancelled` and `faulted` are terminal without `rearm`.

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_rstream_open` | initial; stream object created, program bound |
| 1 | `$state_rstream_primed` | decoder state and carry window initialised; waiting for the first chunk |
| 2 | `$state_rstream_scanning` | a chunk is being scanned from the resume point |
| 3 | `$state_rstream_carrying` | chunk consumed; resume state and carry window retained; waiting |
| 4 | `$state_rstream_emitting` | one or more finalised matches are delivered, in order |
| 5 | `$state_rstream_finishing` | end of stream: tail flush (`\z`, `$`, empty match at end) |
| 6 | `$state_rstream_closed` | terminal: normal end |
| 7 | `$state_rstream_cancelled` | terminal: `ERR_RE_CANCELLED` |
| 8 | `$state_rstream_faulted` | terminal: `ERR_RE_INVALID_UTF8_INPUT`, `ERR_RE_STREAM_WINDOW_OVERFLOW` (strict), or an I/O error |

| Id | From | To | Guard | Note |
| :-: | :-- | :-- | :-- | :-- |
| S01 | open | primed | `program_ready` | |
| S02 | primed | scanning | `chunk_arrived` | |
| S03 | primed | finishing | `eof` | empty stream: the empty-pattern/`x*` match at offset 0 is a tail match (TV-K10) |
| S04 | scanning | emitting | `match_final` | a match is final when no live thread of higher priority remains (RGX-FSM-14) |
| S05 | scanning | carrying | `chunk_exhausted` | |
| S06 | carrying | scanning | `chunk_arrived` | |
| S07 | carrying | finishing | `eof` | |
| S08 | emitting | scanning | `!eof_phase && bytes_remaining_in_chunk` | |
| S09 | emitting | carrying | `!eof_phase && !bytes_remaining_in_chunk` | |
| S10 | emitting | finishing | `eof_phase && flush_pending` | |
| S11 | emitting | closed | `eof_phase && !flush_pending` | |
| S12 | finishing | emitting | `tail_match` | |
| S13 | finishing | closed | `!tail_match` | |
| S14 | each of 0..5 | cancelled | `cancel_requested` | |
| S15 | each of 1..5 | faulted | `fatal` | |

- **RGX-FSM-12** (MUST) **Resumable state.** At every chunk end the machine retains exactly: (a) the **resume state** of the active engine (DFA state id and its look-behind flags, or the PikeVM thread list with copy-on-write slot tables); (b) the **absolute stream offset** of the next byte (`u64`); (c) the **carry window** of RGX-ASY-09; (d) the `last_match_end` of RGX-SEM-07; (e) the partial UTF-8 scalar bytes (`<= 3`) in text mode; (f) the pending look-ahead facts of the DFA state (RGX-DFA-04). Nothing else is retained; memory is `O(window + m)` regardless of stream length.
- **RGX-FSM-13** (MUST) **Partition invariance.** For every partition of the same byte sequence into chunks (including empty chunks and chunks that end in the middle of a scalar), the sequence of delivered spans (absolute offsets) and the error, if any, are identical to those of one-shot `find_iter` over the concatenation, for every match of length `<= max_match_len` (RGX-ASY-10 states the one exception). Property test: RGX-TST-06.
- **RGX-FSM-14** (MUST) **Emission rule (finality).** A match `[s, e)` is delivered only when it can no longer be replaced: in leftmost-first mode, when the scan has no live thread of **higher** priority than the match thread (lower-priority threads are cut by the match, RGX-PIK-02) and, for the DFA, when the dead state is reached or the end of stream is seen; in leftmost-longest mode, when no live thread remains. Matches are delivered in ascending start order, never twice, never overlapping (RGX-ASY-11). A delay of delivery never changes the span.
- **RGX-FSM-15** (MUST) **Chunk-boundary assertions.** `^`, `\A`, `\b`, `\B`, `\G`, look-behind and the previous side of boundaries use the carried window (at least the previous scalar; at most `required_lookbehind` bytes); `$`, `\z`, `\Z` and the next side of `\b` are resolved only when the next byte or end of stream is known (RGX-DFA-04): at a chunk end they stay **pending** and are resolved on the first byte of the next chunk or in `finishing`. `\z`, `$` (no `m`) and the end-of-text empty match can therefore only be delivered from `finishing` (vector TV-K05).
- **RGX-FSM-16** (MUST) **Text mode and chunk splits.** A chunk may end inside a scalar; the incomplete bytes are kept in the decoder state (resumable UTF-8 decoding, strings-and-encoding 5.2.3). An ill-formed sequence completes to `faulted` with `ERR_RE_INVALID_UTF8_INPUT` and offset = absolute offset of the first ill-formed byte; a truncated sequence at end of stream is ill formed. Byte mode never decodes.
- **RGX-FSM-17** (MUST) **Terminal behaviour.** After `closed`, `cancelled` or `faulted` the stream returns the terminal result on every further call and never delivers a match; matches already delivered remain valid. `bytes_consumed()` is monotone and is never less than the end of the last delivered span.

```vetra
$struct: $state_rstream_open       { $id: 0; $name: "STREAM_OPEN";       $desc: "Stream created; program bound"; }
$struct: $state_rstream_primed     { $id: 1; $name: "STREAM_PRIMED";     $desc: "Decoder and carry window initialised"; }
$struct: $state_rstream_scanning   { $id: 2; $name: "STREAM_SCANNING";   $desc: "Chunk scanned from the resume point"; }
$struct: $state_rstream_carrying   { $id: 3; $name: "STREAM_CARRYING";   $desc: "Resume state and carry window retained"; }
$struct: $state_rstream_emitting   { $id: 4; $name: "STREAM_EMITTING";   $desc: "Final matches delivered in order"; }
$struct: $state_rstream_finishing  { $id: 5; $name: "STREAM_FINISHING";  $desc: "End of stream; tail flush"; }
$struct: $state_rstream_closed     { $id: 6; $name: "STREAM_CLOSED";     $desc: "Terminal: normal end"; }
$struct: $state_rstream_cancelled  { $id: 7; $name: "STREAM_CANCELLED";  $desc: "Terminal: ERR_RE_CANCELLED"; }
$struct: $state_rstream_faulted    { $id: 8; $name: "STREAM_FAULTED";    $desc: "Terminal: invalid UTF-8, window overflow or I/O error"; }

$stmac: ($name <- "regex_stream_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rstream_open;

    $transition: ($from <- &$state_rstream_open, $to <- &$state_rstream_primed, $guard <- (program_ready == true)) {
        $current_state <- &$state_rstream_primed;
    }
    $transition: ($from <- &$state_rstream_primed, $to <- &$state_rstream_scanning, $guard <- (chunk_arrived == true)) {
        $current_state <- &$state_rstream_scanning;
    }
    $transition: ($from <- &$state_rstream_primed, $to <- &$state_rstream_finishing, $guard <- (eof == true)) {
        $current_state <- &$state_rstream_finishing;
    }
    $transition: ($from <- &$state_rstream_scanning, $to <- &$state_rstream_emitting, $guard <- (match_final == true)) {
        $current_state <- &$state_rstream_emitting;
    }
    $transition: ($from <- &$state_rstream_scanning, $to <- &$state_rstream_carrying, $guard <- (chunk_exhausted == true)) {
        $current_state <- &$state_rstream_carrying;
    }
    $transition: ($from <- &$state_rstream_carrying, $to <- &$state_rstream_scanning, $guard <- (chunk_arrived == true)) {
        $current_state <- &$state_rstream_scanning;
    }
    $transition: ($from <- &$state_rstream_carrying, $to <- &$state_rstream_finishing, $guard <- (eof == true)) {
        $current_state <- &$state_rstream_finishing;
    }
    $transition: ($from <- &$state_rstream_emitting, $to <- &$state_rstream_scanning, $guard <- (eof_phase == false && bytes_remaining_in_chunk == true)) {
        $current_state <- &$state_rstream_scanning;
    }
    $transition: ($from <- &$state_rstream_emitting, $to <- &$state_rstream_carrying, $guard <- (eof_phase == false && bytes_remaining_in_chunk == false)) {
        $current_state <- &$state_rstream_carrying;
    }
    $transition: ($from <- &$state_rstream_emitting, $to <- &$state_rstream_finishing, $guard <- (eof_phase == true && flush_pending == true)) {
        $current_state <- &$state_rstream_finishing;
    }
    $transition: ($from <- &$state_rstream_emitting, $to <- &$state_rstream_closed, $guard <- (eof_phase == true && flush_pending == false)) {
        $current_state <- &$state_rstream_closed;
    }
    $transition: ($from <- &$state_rstream_finishing, $to <- &$state_rstream_emitting, $guard <- (tail_match == true)) {
        $current_state <- &$state_rstream_emitting;
    }
    $transition: ($from <- &$state_rstream_finishing, $to <- &$state_rstream_closed, $guard <- (tail_match == false)) {
        $current_state <- &$state_rstream_closed;
    }

    # cancellation (S14): states 0..5
    $transition: ($from <- &$state_rstream_open, $to <- &$state_rstream_cancelled, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rstream_cancelled;
    }
    $transition: ($from <- &$state_rstream_primed, $to <- &$state_rstream_cancelled, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rstream_cancelled;
    }
    $transition: ($from <- &$state_rstream_scanning, $to <- &$state_rstream_cancelled, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rstream_cancelled;
    }
    $transition: ($from <- &$state_rstream_carrying, $to <- &$state_rstream_cancelled, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rstream_cancelled;
    }
    $transition: ($from <- &$state_rstream_emitting, $to <- &$state_rstream_cancelled, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rstream_cancelled;
    }
    $transition: ($from <- &$state_rstream_finishing, $to <- &$state_rstream_cancelled, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rstream_cancelled;
    }

    # faults (S15): states 1..5
    $transition: ($from <- &$state_rstream_primed, $to <- &$state_rstream_faulted, $guard <- (fatal == true)) {
        $current_state <- &$state_rstream_faulted;
    }
    $transition: ($from <- &$state_rstream_scanning, $to <- &$state_rstream_faulted, $guard <- (fatal == true)) {
        $current_state <- &$state_rstream_faulted;
    }
    $transition: ($from <- &$state_rstream_carrying, $to <- &$state_rstream_faulted, $guard <- (fatal == true)) {
        $current_state <- &$state_rstream_faulted;
    }
    $transition: ($from <- &$state_rstream_emitting, $to <- &$state_rstream_faulted, $guard <- (fatal == true)) {
        $current_state <- &$state_rstream_faulted;
    }
    $transition: ($from <- &$state_rstream_finishing, $to <- &$state_rstream_faulted, $guard <- (fatal == true)) {
        $current_state <- &$state_rstream_faulted;
    }
}
```

Exclusivity: at `scanning`, `match_final`, `chunk_exhausted`, `cancel_requested` and `fatal` are set by distinct step outcomes of one run-to-completion step (a step ends in exactly one of them; cancel and fatal take precedence over the other two when raised during the step). At `emitting` the guards S08..S11 are exclusive and exhaustive over `(eof_phase, bytes_remaining_in_chunk, flush_pending)`; `cancel_requested` and `fatal` are checked first.

## 8.5 `AsyncRegexEngineFSM` (scan job service)

The machine of engine 14.6 is rewritten in the edge-list form (Form E; the original used a third spelling) and completed. Its states keep their names; the state structs get terminated field declarations.

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_aregex_idle` | initial and final (the job returns here) |
| 1 | `$state_aregex_waitlisted` | the job holds a `__pipeline__` waitlist slot (slot commit = gate) |
| 2 | `$state_aregex_lookahead_prearmed` | next `K` transition rows pre-armed (`$spec_predict`) |
| 3 | `$state_aregex_rate_throttled` | `$rate_limiter` has no tokens |
| 4 | `$state_aregex_async_matching` | chunks are scanned (SIME/MIME/DFA); the active job |
| 5 | `$state_aregex_near_miss_reused` | an alternation branch reuses pre-armed rows |
| 6 | `$state_aregex_catastrophic_redos_fault` | the backtracking lanes are frozen (threshold tripped) |
| 7 | `$state_aregex_sync_pikevm_fallback` | PikeVM in lock-step (not a gate: pure-local, preemptible, RGX-ASY-03) |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| A01 | idle | waitlisted | `scan_surge` | |
| A02 | waitlisted | lookahead_prearmed | `lookahead_prearm` | |
| A03 | lookahead_prearmed | rate_throttled | `cpu_pressure_detected` | |
| A04 | lookahead_prearmed | async_matching | `tokens_available` | |
| A05 | rate_throttled | async_matching | `tokens_replenished` | |
| A06 | async_matching | near_miss_reused | `alternation_diverged` | |
| A07 | near_miss_reused | async_matching | `adjacent_state_reused` | |
| A08 | async_matching | catastrophic_redos_fault | `backtrack_threshold_tripped` | only for a backtracking run of a regular program with `Engine::Backtrack` and no bitset (RGX-BKT-09); a BT program fails with `ERR_RE_STEP_BUDGET_EXCEEDED` through A12 |
| A09 | catastrophic_redos_fault | sync_pikevm_fallback | `engage_sync_pikevm` | |
| A10 | sync_pikevm_fallback | idle | `linear_match_completed` | |
| A11 | async_matching | idle | `scan_completed` | **new**: the normal end of a job (the original had no way back except through the fault) |
| A12 | async_matching | idle | `scan_failed` | **new**: `RegexError` delivered through the job handle |
| A13 | each of 1, 2, 3, 4, 5, 6, 7 | idle | `cancel` | **new**: `ERR_RE_CANCELLED` delivered through the handle; seven edges |

```vetra
$struct: $state_aregex_idle {
    u64 timestamp;
}
$struct: $state_aregex_waitlisted {
    u64 scan_job_id;
    u8 priority_tier;
    u32 waitlist_depth;
}
$struct: $state_aregex_lookahead_prearmed {
    u64 scan_job_id;
    u32 dfa_cached_states;
}
$struct: $state_aregex_rate_throttled {
    f32 cpu_load_pct;
    u32 throttle_tokens;
}
$struct: $state_aregex_async_matching {
    u64 scan_job_id;
    u64 stream_offset;
}
$struct: $state_aregex_near_miss_reused {
    u64 scan_job_id;
    u32 reused_dfa_transitions;
}
$struct: $state_aregex_catastrophic_redos_fault {
    u64 scan_job_id;
    u64 backtrack_count;
}
$struct: $state_aregex_sync_pikevm_fallback {
    u64 scan_job_id;
    bool lock_step_active;
}

$stmac: ($name <- "AsyncRegexEngineFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_aregex_idle, $struct:$state_aregex_waitlisted, $struct:$state_aregex_lookahead_prearmed,
              $struct:$state_aregex_rate_throttled, $struct:$state_aregex_async_matching, $struct:$state_aregex_near_miss_reused,
              $struct:$state_aregex_catastrophic_redos_fault, $struct:$state_aregex_sync_pikevm_fallback];
    $init: $struct:$state_aregex_idle;

    $transition: (from: $state_aregex_idle, to: $state_aregex_waitlisted, on: "scan_surge");
    $transition: (from: $state_aregex_waitlisted, to: $state_aregex_lookahead_prearmed, on: "lookahead_prearm");
    $transition: (from: $state_aregex_lookahead_prearmed, to: $state_aregex_rate_throttled, on: "cpu_pressure_detected");
    $transition: (from: $state_aregex_lookahead_prearmed, to: $state_aregex_async_matching, on: "tokens_available");
    $transition: (from: $state_aregex_rate_throttled, to: $state_aregex_async_matching, on: "tokens_replenished");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_near_miss_reused, on: "alternation_diverged");
    $transition: (from: $state_aregex_near_miss_reused, to: $state_aregex_async_matching, on: "adjacent_state_reused");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_catastrophic_redos_fault, on: "backtrack_threshold_tripped");
    $transition: (from: $state_aregex_catastrophic_redos_fault, to: $state_aregex_sync_pikevm_fallback, on: "engage_sync_pikevm");
    $transition: (from: $state_aregex_sync_pikevm_fallback, to: $state_aregex_idle, on: "linear_match_completed");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_idle, on: "scan_completed");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_idle, on: "scan_failed");
    $transition: (from: $state_aregex_waitlisted, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_lookahead_prearmed, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_rate_throttled, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_near_miss_reused, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_catastrophic_redos_fault, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_sync_pikevm_fallback, to: $state_aregex_idle, on: "cancel");
}
```

- **RGX-FSM-18** (MUST) **Job invariants.** (1) At most one job per machine instance; `idle` is the only state from which a job starts and the only state in which a job ends. (2) `waitlisted` holds exactly one `__pipeline__` slot; the slot commit is `O(1)`, non-allocating and is the only gate of the job (RGX-ASY-02); the slot is released on every edge into `idle`. (3) `lookahead_prearmed`, `rate_throttled` and `near_miss_reused` are **performance states**: removing them (skipping to `async_matching`) MUST NOT change the delivered spans (RGX-ASY-16). (4) `catastrophic_redos_fault -> sync_pikevm_fallback` is reachable only for a regular program (RGX-BKT-09). (5) Within `sync_pikevm_fallback` the lock-step PikeVM remains preemptible at chunk boundaries (`$yield`) and is never executed inside a gate. (6) The events `scan_completed`, `scan_failed` and `cancel` complete the job's `$handle` exactly once.
- **RGX-FSM-19** (MUST) Event exclusivity at `async_matching`: `alternation_diverged`, `backtrack_threshold_tripped`, `scan_completed`, `scan_failed` and `cancel` are mutually exclusive outcomes of one run-to-completion step; `cancel` and `scan_failed` take precedence when raised during the step.

## 8.6 `regex_search_lifecycle_fsm` (library facade)

The machine of library 10 keeps its eight states. Three transitions are added so that no call can stall.

| Id | From | To | Guard | Note |
| :-: | :-- | :-- | :-- | :-- |
| F01 | uninit | compiling | `pattern_provided` | |
| F02 | compiling | stream_primed | `dfsa_ready` | corresponds to `regex_automaton_fsm` T01+T03 |
| F03 | stream_primed | pipelined_scanning | `scan_started` | |
| F04 | pipelined_scanning | match_extracting | `match_hit` | |
| F05 | match_extracting | replacement_buffering | `sub_requested` | |
| F06 | match_extracting | completed | `scan_finished` | |
| F07 | replacement_buffering | completed | `replacement_finished` | |
| F08 | pipelined_scanning | fault | `io_error` | |
| F09 | compiling | fault | `compile_error` | **new**: corresponds to T02/T04 |
| F10 | pipelined_scanning | completed | `scan_finished` | **new**: end of text with no further match (`is_match` false, last `findall` step) |
| F11 | match_extracting | pipelined_scanning | `more_matches` | **new**: `findall`, `finditer`, `sub` continue after a match (RGX-SEM-07) |

- **RGX-FSM-20** (MUST) Guards at `match_extracting` (`sub_requested`, `scan_finished`, `more_matches`) are exclusive and exhaustive; at `pipelined_scanning` (`match_hit`, `scan_finished`, `io_error`) exclusive; `completed` and `fault` are terminal for the call (a new call creates a new machine). `STREAM_PRIMED` of this machine is the facade name for "program bound and haystack bound"; it is unrelated to `$state_rstream_primed` of 8.4.

## 8.7 Mapping of API to machines

| API | Machines used |
| :-- | :-- |
| `Pattern.compile*`, `regex_compile` | `regex_automaton_fsm` T01..T04 inside `regex_search_lifecycle_fsm` F01, F02, F09 |
| `is_match`, `find`, `search`, `captures` | `regex_ladder_fsm` per search (optionally `regex_automaton_fsm` states 3..7 for the divergent accelerator) |
| `find_iter`, `findall`, `finditer`, `split`, `sub*` | `regex_ladder_fsm` once per iteration step with `rearm`; lifecycle F11 |
| `regex_find_stream`, `StreamMatcher` | `regex_stream_fsm`; per-chunk work by `regex_ladder_fsm`; job scheduling by `AsyncRegexEngineFSM` |
| `GrepEngine.search_file` | `AsyncRegexEngineFSM` job; per-worker `regex_stream_fsm` |

- **RGX-FSM-21** (MUST) Transition coverage: the test suite exercises every transition of Sections 8.2 to 8.6 at least once, every terminal state, and every guard-exclusivity argument above (RGX-TST-18).

---

# 9. HYPER-ASYNC RULES

## 9.1 Execution classes

| Operation | Class | Rationale |
| :-- | :-: | :-- |
| `regex_compile` (engine) | ASYNC (`$handle[Result[$own CompiledRegex, RegexError]]`) | pure computation off the caller |
| `Pattern.compile`, `compile_with`, `compile_detailed`, `must_compile` (library) | COMPUTE | inline `await` of the engine call on the calling routine; it never parks (RGX-ASY-03) |
| `regex_compile_const` | compile time | `$comptime` |
| `is_match`, `find`, `find_at`, `captures`, `search`, `match_prefix`, `fullmatch`, `shortest_match`, `findall`, `split*`, `sub*`, `escape`, `finditer` over in-memory text | COMPUTE | pure-local; no parking, no locks; cooperative `$yield` (RGX-ASY-05) |
| divergent windows with `k > 64`, tail-subgraph fallbacks (`MIME`) | ASYNC (`$handle[Option[Match]]`) | one `$routine` per fork group |
| GPU scan windows of at least 1 MiB | ASYNC | kernel launch and completion IRQ |
| `regex_find_stream`, `StreamMatcher.feed_from`, `MatchStream` | ASYNC | chunk completion by `$intr` / `$intr_cycle` |
| `GrepEngine.search_file`, `search_directory*`, `count_matches`, `grep`, `vgrep`, `igrep`, `find_iter_file` | ASYNC | file I/O via `io_uring`/IOCP |
| `StreamMatcher.feed`, `finish` (in-memory chunks) | COMPUTE | |
| `ArbitrationCell` winner publication | SYNC-GATE | single CAS-class commit |
| `__pipeline__` waitlist slot commit | SYNC-GATE | `O(1)`, non-allocating |
| `$stmac` active-state-pointer commit | SYNC-GATE | single CAS (state-machines 1.6.2) |
| program publication | not a gate | one atomic release store of an immutable value |
| ReDoS hand-off to PikeVM | not a gate | pure-local deterministic mode |
| `$spec_predict` pre-arming, `$rate_limiter` pacing | ASYNC (interrupt/tick driven) | non-semantic |

- **RGX-ASY-01** (MUST) Every operation of the engine and library has exactly the class of the table; an implementation MUST NOT make an ASYNC operation block its caller or a COMPUTE operation park.
- **RGX-ASY-02** (MUST) **Minimal gates.** Exactly three synchronous gates exist in the regex subsystem: the arbitration-cell publication (RGX-DIV-08), the `__pipeline__` waitlist slot commit, and the `$stmac` state-pointer commit (RGX-FSM-04). Each is `O(1)` and allocation-free. Compilation, program publication, memo access, the lazy-DFA fill, PikeVM stepping and the ReDoS hand-off are never executed inside a gate. The library owns no gate of its own (library 1.1); the mmap page-table commit of library 9 is the engine's gate.
- **RGX-ASY-03** (MUST) **COMPUTE facade over ASYNC engine.** A library call such as `Pattern.compile` is the inline await of `regex_compile` on the calling routine: it runs to completion without suspension; its cost is bounded by RGX-LIM-* (`O(pattern length + program size)`); the immutable result is published by one atomic release store so that other routines observe either no program or a complete one.
- **RGX-ASY-04** (MUST) **Cancellation.** Cancellation is cooperative through the `CancelToken` / routine stop token. It is checked: between compile stages and every `64 KiB` of program growth; at every chunk boundary of a stream; every `1 MiB` of haystack in a COMPUTE search; at every lane-step boundary of a divergent window; between iterations of `find_iter`/`findall`/`sub`/`split`; every `65 536` steps of the backtracker. A cancelled operation stops at the next check, raises `ERR_RE_CANCELLED` once, publishes no program, leaves no cache or memo entry in an inconsistent state, and delivers no match after the cancel point; matches delivered before it stay valid.
- **RGX-ASY-05** (MUST) **Preemption.** A COMPUTE search over a haystack larger than `4 MiB` inserts a cooperative `$yield` every `1 MiB` (library 1.1); a PikeVM/backtracker hand-off run longer than that is likewise preemptible at chunk boundaries (RGX-PIK-07). A compile inserts a `$yield` between stages when the pattern exceeds `64 KiB` or the program exceeds `1 MiB`.
- **RGX-ASY-06** (MUST) **Determinism.** The result of a call (spans, captures, errors other than `ERR_RE_CANCELLED`) is a function of `(program, haystack, search start, flags, limits)` only. It MUST NOT depend on: SIME vs MIME vs scalar emulation, lane count (`16`/`32`/`64`/warp), thread count, ISA, GPU or CPU, prefilter on or off, strategy (ladder rung), cache state or clears, memo hits, per-process hash seed, chunk partition, scheduling order, pre-arming, rate limiting or pipelining. Only latency, throughput and memory may differ.
- **RGX-ASY-07** (MUST) **Window splitting.** A scan window is at most `2^40 - 1` bytes (RGX-DIV-08); longer haystacks are split into overlapped windows with the merge rule of RGX-DIV-15 and the same results.
- **RGX-ASY-08** (MUST) **Streaming chunk boundaries.** The rules of RGX-FSM-12..17 apply; an implementation MUST NOT require chunks to be scalar-aligned or to end at a match boundary.
- **RGX-ASY-09** (MUST) **Required carry.** The retained window at a chunk end is `max(max_lookbehind, required_lookbehind, 4, span from the earliest live thread start to the stream end)` bytes, where `max_lookbehind` is the argument of `StreamMatcher.new` (default `256`), `required_lookbehind` is the program fact of RGX-AST-04 (look-behind body length, `\b` previous scalar, line-anchor byte), `4` covers a partial scalar plus the previous scalar for `\b`, and the live-thread span makes unbounded and long matches resumable. A user value below the program's requirement is raised to it (never an error).
- **RGX-ASY-10** (MUST) **Unbounded matches in streams.** A match whose length would exceed `max_match_len` (default `65 536`) is, in the default (non-strict) mode, **cut** at `max_match_len` and reported as a span ending there, `bytes_consumed` then exceeds the span end and a `$std::log` warning is recorded; in strict mode it raises `ERR_RE_STREAM_WINDOW_OVERFLOW`. This is the single declared deviation from RGX-FSM-13; patterns with a finite maximal match length at most `max_match_len` never deviate; in-memory scans (`ParallelRegexWorkerPool`, `Pattern.search`) never cut.
- **RGX-ASY-11** (MUST) Delivered spans are in ascending start order, non-overlapping, never repeated, and obey the adjacency rule of RGX-SEM-07 across chunk and window boundaries.
- **RGX-ASY-12** (MUST) **Thread-safety of compiled programs.** A compiled `Pattern`, `BytePattern`, `PatternSet` and `CompiledRegex` are immutable after publication and `Send + Sync`; any number of routines may search concurrently without locks. `MatchIterator`, `StreamMatcher` and `GrepEngine` are `Send` only (they own cursor state). Publication uses an atomic release store and acquire loads.
- **RGX-ASY-13** (MUST) **Per-thread scratch.** Lazy-DFA caches, PikeVM lists, backtracker stacks and capture slots live in a per-program pool of caches checked out lock-free; a `$worker_pool` of `N` workers holds at most `N` caches; a cache is never used by two searches at once; checking a cache out resets it as needed (RGX-DFA-15).
- **RGX-ASY-14** (MUST) **Allocation.** `is_match`, `find` and `captures` allocate nothing on the hot path beyond the checked-out scratch; the haystack is borrowed; owned `Match` values copy matched text unless a `*_views` entry point is used (valid until the next `next()`); capture slots are `O(groups)` per search.
- **RGX-ASY-15** (MUST) **Interrupt handlers.** `$intr` / `$intr_cycle` handlers of the regex runtime only dispatch (enqueue a chunk continuation, tick the pacing counters); they MUST NOT run the matcher inline, allocate, or block.
- **RGX-ASY-16** (MUST) **Performance features are semantically inert.** `$spec_predict` pre-arming, near-miss reuse, `$rate_limiter`, pipelining, memoization, prefilters and `persistancedepth` MUST NOT change any result (RGX-ASY-06); an implementation MUST be able to disable each of them in test builds and the conformance suite MUST pass with each disabled (RGX-TST-04).
- **RGX-ASY-17** (MUST) **Grep ordering.** Within one file `GrepEngine` delivers lines strictly in order; across files of a parallel directory search the order is non-deterministic (library 7.2); `threads <- 1` or a sorting sink gives a deterministic order. The pattern semantics inside every line are those of this rule book.

---

# 10. CONFORMANCE SUITE

## 10.1 How to read the vectors

- **RGX-TST-01** (MUST) The tables of Sections 10.2 to 10.7 are normative test vectors: **288** in total (165 core vectors in 10.2, 19 string-layer vectors, 15 split/substitute vectors, 59 diagnostic vectors, 18 Unicode/byte vectors, 12 streaming vectors). A conforming implementation produces exactly the stated result in the stated mode; the vectors are part of the rule book and are cited as `TV-<group><nn>`.
- **RGX-TST-02** (MUST) Conventions of the tables. *Pattern* is the pattern **value** written as a raw string (Section 2). *Flags*: inline letters or API flags; `-` = none. *Haystack* is written as a plain-string literal (`\U{..}` for non-ASCII or invisible scalars; the engine compares the resulting scalars). *Expected*: `find:` the span of the first match as `[start,end)` in **byte offsets**, followed by `; i=span` for each capture group `i` when captures are listed (`-` = unset); `iter:` the spans of `find_iter` per RGX-SEM-07; `no match` = `None`. *Mode*: `L` default linear engines; `LL` = `LeftmostLongest`; `BT` = `Backtrack` enabled (in the default engine every `BT` vector fails with `ERR_RE_UNSUPPORTED_FEATURE` at the offset of the BT construct). *Src*: `P` = reproduced with Python `re` (below); `H` = derived by hand from the rules.
- **RGX-TST-03** (MUST) **Provenance of `P` vectors.** Python 3.14 `re` reproduced every `P` row through a mechanical translation: flag letters `i m s x a` map to `re.I re.M re.S re.X re.A`; Vetra `$` (no `m`) is Python `\Z` and Vetra `\z` is Python `\Z`; Vetra `\Z` is `(?=\n?\Z)`; `(?<n>..)` and `(?'n'..)` are `(?P<n>..)`; `\x{..}` and `\U{..}` are the literal scalar; `\Q..\E` is the escaped text; `\p{..}`, `[[:..:]]`, `\h`, `\R`, `\N` and the set operators `&& -- ~~` are the equivalent explicit classes; `\b{start}` is `\b(?=\w)` and `\b{end}` is `(?<=\w)\b`; a mid-pattern flag directive is a scoped group; `find_iter` is the algorithm of RGX-SEM-07 run over `Pattern.search(text, pos)` (so context assertions see the text before `pos`, as `find_at` requires); offsets are converted from code-point indexes to UTF-8 byte offsets. **Where Python differs** the row is `H`: `$` and `\Z` before a final newline; the adjacent empty match (`re.sub("x*","-","abxd")`); simple **lower-casing** instead of CaseFolding C+S (`(?i)i` matches U+0130, `(?i)ı` matches `I` in Python); `\w` and combining marks; set operations and nested classes; variable-width look-behind; `LeftmostLongest` (the `ll` rows were computed by brute force over `fullmatch(text, start, end)` for the leftmost start and the longest end); POSIX classes; `\X`; the byte-mode and diagnostic vectors.
- **RGX-TST-04** (MUST) **Strategy matrix.** Every `L`/`LL` vector MUST pass on: the PikeVM oracle; every eligible rung of the ladder forced by `Engine::{Dfa, PikeVm, OnePass, Backtrack}` where the engine accepts the pattern; with the prefilter on and off; with the divergent accelerator on (SIME, MIME and scalar emulation) and off; with the simplifier on and off; with the minimizer on and off for eager programs; with `to_bytes`/`from_bytes` round trip; and, for the `find` and `iter` rows, through the streaming matcher with every partition of the haystack into at most three chunks. Every `BT` vector MUST pass on rung 8 and, when the visited bitset applies (no back-reference, atomic or possessive construct), also on rung 5. Test hooks `find_pikevm`, `find_divergent` and forced-rung entry points are the ones named in [`regex-parser-engine.md`](../engines/regex-parser-engine.md) (`regex_find_forced`, PENDING R2-AFIX-01).

## 10.2 Core vectors

### 10.2.1 Literals, escapes, dot

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-A01 | `r"abc"` | - | `"xxabcxx"` | find: [2,5) | L | P |  |
| TV-A02 | `r"a.c"` | - | `"a\nc abc"` | find: [4,7) | L | P |  |
| TV-A03 | `r"a.c"` | `s` | `"a\nc"` | find: [0,3) | L | P |  |
| TV-A04 | `r"\."` | - | `"a.b"` | find: [1,2) | L | P |  |
| TV-A05 | `r"\x41"` | - | `"xA"` | find: [1,2) | L | P |  |
| TV-A06 | `r"\x{1F600}"` | - | `"a\U{1F600}"` | find: [1,5) | L | P |  |
| TV-A07 | `r"\U{1F600}"` | - | `"a\U{1F600}"` | find: [1,5) | L | P |  |
| TV-A08 | `r"\t\n"` | - | `"a\t\nb"` | find: [1,3) | L | P |  |
| TV-A09 | `r"é"` | - | `"café"` | find: [3,5) | L | P |  |
| TV-A10 | `r"."` | - | `"é"` | find: [0,2) | L | P |  |
| TV-A11 | `r"\0"` | - | `"a\0b"` | find: [1,2) | L | P |  |
| TV-A12 | `r"a\Q.*\E"` | - | `"xa.*"` | find: [1,4) | L | P |  |
| TV-A13 | `r"(?#hello)ab"` | - | `"ab"` | find: [0,2) | L | P |  |
| TV-A14 | `r"a}"` | - | `"a}"` | find: [0,2) | L | P |  |
| TV-A15 | `r"a]"` | - | `"a]"` | find: [0,2) | L | P |  |
| TV-A16 | `r"\x{e9}"` | - | `"é"` | find: [0,2) | L | P |  |

### 10.2.2 Character classes, shorthand, POSIX, set operations, Unicode properties

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-B01 | `r"[a-c]+"` | - | `"xabcabd"` | find: [1,6) | L | P |  |
| TV-B02 | `r"[^a-c]+"` | - | `"abxyc"` | find: [2,4) | L | P |  |
| TV-B03 | `r"[]a]+"` | - | `"a]b"` | find: [0,2) | L | P |  |
| TV-B04 | `r"[a\-z]+"` | - | `"a-z"` | find: [0,3) | L | P |  |
| TV-B05 | `r"[a-]+"` | - | `"a-b"` | find: [0,2) | L | P |  |
| TV-B06 | `r"[[:alpha:]]+"` | - | `"12ab3"` | find: [2,4) | L | P |  |
| TV-B07 | `r"[[:^digit:]]+"` | - | `"12ab3"` | find: [2,4) | L | P |  |
| TV-B08 | `r"\d+"` | - | `"ab123"` | find: [2,5) | L | P |  |
| TV-B09 | `r"\w+"` | - | `"héllo wörld"` | find: [0,6) | L | P |  |
| TV-B10 | `r"(?a)\w+"` | - | `"héllo"` | find: [0,1) | L | P |  |
| TV-B11 | `r"\s+"` | - | `"a \t\nb"` | find: [1,4) | L | P |  |
| TV-B12 | `r"\S+"` | - | `"  ab "` | find: [2,4) | L | P |  |
| TV-B13 | `r"\D+"` | - | `"12ab3"` | find: [2,4) | L | P |  |
| TV-B14 | `r"\W+"` | - | `"ab-- c"` | find: [2,5) | L | P |  |
| TV-B15 | `r"[a-z&&[^aeiou]]+"` | - | `"aeixyz"` | find: [3,6) | L | P |  |
| TV-B16 | `r"[\p{L}--\p{Greek}]+"` | - | `"αβab"` | find: [4,6) | L | P |  |
| TV-B17 | `r"[a-z~~b-d]+"` | - | `"bcdaef"` | find: [3,6) | L | P |  |
| TV-B18 | `r"\p{Greek}+"` | - | `"abγδε"` | find: [2,8) | L | P |  |
| TV-B19 | `r"\p{Lu}\p{Ll}+"` | - | `"xHello"` | find: [1,6) | L | P |  |
| TV-B20 | `r"\pN+"` | - | `"a12b"` | find: [1,3) | L | P |  |
| TV-B21 | `r"\P{L}+"` | - | `"ab12c"` | find: [2,4) | L | P |  |
| TV-B22 | `r"(?i)[k]"` | - | `"\U{212A}"` | find: [0,3) | L | P |  |
| TV-B23 | `r"(?i)[^k]"` | - | `"K\U{212A}x"` | find: [4,5) | L | P |  |
| TV-B24 | `r"(?i)[[:upper:]]+"` | - | `"abC"` | find: [0,3) | L | P |  |
| TV-B25 | `r"\p{Script=Han}+"` | - | `"ab漢字c"` | find: [2,8) | L | P |  |
| TV-B26 | `r"\h+"` | - | `"a \tb"` | find: [1,3) | L | P |  |
| TV-B27 | `r"\R"` | - | `"a\r\nb"` | find: [1,3) | L | P |  |
| TV-B28 | `r"\N+"` | - | `"ab\ncd"` | find: [0,2) | L | P |  |
| TV-B29 | `r"[\d\s]+"` | - | `"a1 2b"` | find: [1,4) | L | P |  |

### 10.2.3 Quantifiers (greedy, lazy, bounded, nullable loops)

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-C01 | `r"a*"` | - | `"aaa"` | find: [0,3) | L | P |  |
| TV-C02 | `r"a+?"` | - | `"aaa"` | find: [0,1) | L | P |  |
| TV-C03 | `r"a??"` | - | `"a"` | find: [0,0) | L | P |  |
| TV-C04 | `r"a{2}"` | - | `"aaaa"` | find: [0,2) | L | P |  |
| TV-C05 | `r"a{2,3}"` | - | `"aaaa"` | find: [0,3) | L | P |  |
| TV-C06 | `r"a{2,3}?"` | - | `"aaaa"` | find: [0,2) | L | P |  |
| TV-C07 | `r"a{2,}"` | - | `"aaaa"` | find: [0,4) | L | P |  |
| TV-C08 | `r"(?U)a+"` | - | `"aaa"` | find: [0,1) | L | P |  |
| TV-C09 | `r"(?U)a+?"` | - | `"aaa"` | find: [0,3) | L | P |  |
| TV-C10 | `r"a{0}b"` | - | `"ab"` | find: [1,2) | L | P |  |
| TV-C11 | `r"(a*)*"` | - | `"b"` | find: [0,0); 1=[0,0) | L | P |  |
| TV-C12 | `r"(a*)+"` | - | `"b"` | find: [0,0); 1=[0,0) | L | P |  |
| TV-C13 | `r"x*"` | - | `""` | find: [0,0) | L | P |  |
| TV-C14 | `r"(a+)+b"` | - | `"aaaac"` | find: no match | L | P |  |
| TV-C15 | `r"\A(?:a\|ab)(?:c\|bcd)(?:d*)\z"` | - | `"abcd"` | find: [0,4) | L | P |  |
| TV-C16 | `r"a{1,2}b"` | - | `"aaab"` | find: [1,4) | L | P |  |
| TV-C17 | `r"(?:ab){2}"` | - | `"ababab"` | find: [0,4) | L | P |  |
| TV-C18 | `r"(?:a\|b)*?c"` | - | `"abac"` | find: [0,4) | L | P |  |
| TV-C19 | `r"a+a+b"` | - | `"aaaaab"` | find: [0,6) | L | P |  |
| TV-C20 | `r"<b>(.*?)</b>"` | `s` | `"x<b>1</b><b>2</b>"` | find: [1,9); 1=[4,5) | L | P |  |
| TV-C21 | `r"<b>(.*)</b>"` | `s` | `"x<b>1</b><b>2</b>"` | find: [1,17); 1=[4,13) | L | P |  |
| TV-C22 | `r"a?a?aa"` | - | `"aaa"` | find: [0,3) | L | P |  |
| TV-C23 | `r"(?:a{2}){2}"` | - | `"aaaaa"` | find: [0,4) | L | P |  |

### 10.2.4 Alternation, priority, leftmost-first versus leftmost-longest

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-D01 | `r"a\|ab"` | - | `"ab"` | find: [0,1) | L | P |  |
| TV-D02 | `r"a\|ab"` | `LeftmostLongest` | `"ab"` | find: [0,2) | LL | H | (brute-force longest) |
| TV-D03 | `r"ab\|a"` | - | `"ab"` | find: [0,2) | L | P |  |
| TV-D04 | `r"(a\|ab)(c\|bcd)(d*)"` | - | `"abcd"` | find: [0,4); 1=[0,1) 2=[1,4) 3=[4,4) | L | P |  |
| TV-D05 | `r"(a\|ab)(c\|bcd)(d*)"` | `LeftmostLongest` | `"abcd"` | find: [0,4) | LL | H | (brute-force longest) |
| TV-D06 | `r"(?:)\|a"` | - | `"a"` | find: [0,0) | L | P |  |
| TV-D07 | `r"(?:)\|a"` | `LeftmostLongest` | `"a"` | find: [0,1) | LL | H | (brute-force longest) |
| TV-D08 | `r"a\|ab\|abc"` | `LeftmostLongest` | `"abcd"` | find: [0,3) | LL | H | (brute-force longest) |
| TV-D09 | `r"a\|ab\|abc"` | - | `"abcd"` | find: [0,1) | L | P |  |
| TV-D10 | `r"foo\|foobar"` | - | `"xfoobar"` | find: [1,4) | L | P |  |
| TV-D11 | `r"foo\|foobar"` | `LeftmostLongest` | `"xfoobar"` | find: [1,7) | LL | H | (brute-force longest) |
| TV-D12 | `r"x*?\|y"` | - | `"y"` | find: [0,0) | L | P |  |
| TV-D13 | `r"a+?"` | `LeftmostLongest` | `"aaa"` | find: [0,3) | LL | H | (brute-force longest) |
| TV-D14 | `r"a*"` | `LeftmostLongest` | `"baa"` | find: [0,0) | LL | H | (brute-force longest) |
| TV-D15 | `r"(?:a\|b)+"` | - | `"abba"` | find: [0,4) | L | P |  |
| TV-D16 | `r"(a)\|b"` | - | `"b"` | find: [0,1); 1=- | L | P |  |

### 10.2.5 Anchors, assertions, flags, case folding, extended mode

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-E01 | `r"^a"` | - | `"ba"` | find: no match | L | P |  |
| TV-E02 | `r"^a"` | - | `"ab"` | find: [0,1) | L | P |  |
| TV-E03 | `r"(?m)^a"` | - | `"b\na"` | find: [2,3) | L | P |  |
| TV-E04 | `r"a$"` | - | `"a\n"` | find: no match | L | P |  |
| TV-E05 | `r"a\Z"` | - | `"a\n"` | find: [0,1) | L | P |  |
| TV-E06 | `r"a\z"` | - | `"a\n"` | find: no match | L | P |  |
| TV-E07 | `r"(?m)a$"` | - | `"a\nb"` | find: [0,1) | L | P |  |
| TV-E08 | `r"\bfoo\b"` | - | `"a foo b"` | find: [2,5) | L | P |  |
| TV-E09 | `r"\Bfoo"` | - | `"afoo"` | find: [1,4) | L | P |  |
| TV-E10 | `r"\b"` | - | `""` | find: no match | L | P |  |
| TV-E11 | `r"\b{start}foo"` | - | `"xfoo foo"` | find: [5,8) | L | P |  |
| TV-E12 | `r"foo\b{end}"` | - | `"foox foo"` | find: [5,8) | L | P |  |
| TV-E13 | `r"(?x) a b # trailing comment"` | - | `"ab"` | find: [0,2) | L | P |  |
| TV-E14 | `r"(?x)a\ b"` | - | `"a b"` | find: [0,3) | L | P |  |
| TV-E15 | `r"(?x)[ ]"` | - | `"a b"` | find: [1,2) | L | P |  |
| TV-E16 | `r"(?x)a +"` | - | `"aaa"` | find: [0,3) | L | P |  |
| TV-E17 | `r"(?i)abc"` | - | `"xABC"` | find: [1,4) | L | P |  |
| TV-E18 | `r"(?i:a)b"` | - | `"AB"` | find: no match | L | P |  |
| TV-E19 | `r"a(?i)b"` | - | `"aB"` | find: [0,2) | L | P |  |
| TV-E20 | `r"(?i:a)(?-i:b)"` | - | `"Ab"` | find: [0,2) | L | P |  |
| TV-E21 | `r"(?i)k"` | - | `"\U{212A}"` | find: [0,3) | L | P |  |
| TV-E22 | `r"(?i)σ"` | - | `"ς"` | find: [0,2) | L | P |  |
| TV-E23 | `r"(?i)ß"` | - | `"\U{1E9E}"` | find: [0,3) | L | P |  |
| TV-E24 | `r"(?i)straße"` | - | `"STRASSE"` | find: no match | L | P |  |
| TV-E25 | `r"(?i)i"` | - | `"\U{130}"` | find: no match | L | H | CaseFolding has no C/S entry for U+0130; Python matches via simple lowercase |
| TV-E26 | `r"(?i)ı"` | - | `"I"` | find: no match | L | H | U+0131 folds to itself; Python matches via simple uppercase |
| TV-E27 | `r"(?s)."` | - | `"\n"` | find: [0,1) | L | P |  |
| TV-E28 | `r"(?ms)^.$"` | - | `"ab\ncd"` | find: no match | L | P |  |
| TV-E29 | `r"(?m)^$"` | - | `"a\n\nb"` | find: [2,2) | L | P |  |
| TV-E30 | `r"(?a)\bé"` | - | `"é"` | find: no match | L | P |  |
| TV-E31 | `r"\A\z"` | - | `""` | find: [0,0) | L | P |  |
| TV-E32 | `r"\Aa\|b"` | - | `"cb"` | find: [1,2) | L | P |  |

### 10.2.6 Capture groups

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-F01 | `r"(a)\|(b)"` | - | `"b"` | find: [0,1); 1=- 2=[0,1) | L | P |  |
| TV-F02 | `r"(a+)(b+)?"` | - | `"aac"` | find: [0,2); 1=[0,2) 2=- | L | P |  |
| TV-F03 | `r"(?:(a)\|b)*"` | - | `"ab"` | find: [0,2); 1=[0,1) | L | P |  |
| TV-F04 | `r"(a\|b)+"` | - | `"ab"` | find: [0,2); 1=[1,2) | L | P |  |
| TV-F05 | `r"((a)\|(b))+"` | - | `"ab"` | find: [0,2); 1=[1,2) 2=[0,1) 3=[1,2) | L | P |  |
| TV-F06 | `r"(?P<y>\d{4})-(?P<m>\d{2})"` | - | `"2026-11"` | find: [0,7); 1=[0,4) 2=[5,7) | L | P |  |
| TV-F07 | `r"(?<y>\d{4})-(?<m>\d{2})"` | - | `"2026-11"` | find: [0,7); 1=[0,4) 2=[5,7) | L | P |  |
| TV-F08 | `r"(?'y'a)"` | - | `"a"` | find: [0,1); 1=[0,1) | L | P |  |
| TV-F09 | `r"((a)(b))"` | - | `"ab"` | find: [0,2); 1=[0,2) 2=[0,1) 3=[1,2) | L | P |  |
| TV-F10 | `r"(a)(?:b)(c)"` | - | `"abc"` | find: [0,3); 1=[0,1) 2=[2,3) | L | P |  |
| TV-F11 | `r"()"` | - | `"x"` | find: [0,0); 1=[0,0) | L | P |  |
| TV-F12 | `r"(a*?)(a*)"` | - | `"aa"` | find: [0,2); 1=[0,0) 2=[0,2) | L | P |  |
| TV-F13 | `r"(a)*"` | - | `"aaa"` | find: [0,3); 1=[2,3) | L | P |  |
| TV-F14 | `r"(a)*"` | - | `"b"` | find: [0,0); 1=- | L | P |  |
| TV-F15 | `r"(a\|ab)*c"` | - | `"abac"` | find: [0,4); 1=[2,3) | L | P |  |
| TV-F16 | `r"(?:(a)\|(b))+"` | - | `"ba"` | find: [0,2); 1=[1,2) 2=[0,1) | L | P |  |
| TV-F17 | `r"(\w+)\s(\w+)"` | - | `"hello world"` | find: [0,11); 1=[0,5) 2=[6,11) | L | P |  |
| TV-F18 | `r"(a{2}){2}"` | - | `"aaaa"` | find: [0,4); 1=[2,4) | L | P |  |

### 10.2.7 Iteration and empty matches

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-G01 | `r"a*"` | - | `"baaac"` | iter: [0,0) [1,4) [5,5) | L | H |  |
| TV-G02 | `r"x*"` | - | `"abxd"` | iter: [0,0) [1,1) [2,3) [4,4) | L | H | Python also reports [3,3) |
| TV-G03 | `r"\b"` | - | `"ab cd"` | iter: [0,0) [2,2) [3,3) [5,5) | L | P |  |
| TV-G04 | `r""` | - | `"ab"` | iter: [0,0) [1,1) [2,2) | L | P |  |
| TV-G05 | `r"x*"` | - | `"éa"` | iter: [0,0) [2,2) [3,3) | L | H | advance is one scalar (2 bytes), never offset 1 |
| TV-G06 | `r"\d+"` | - | `"a1b22c333"` | iter: [1,2) [3,5) [6,9) | L | P |  |
| TV-G07 | `r"aa"` | - | `"aaaaa"` | iter: [0,2) [2,4) | L | P |  |
| TV-G08 | `r"a\|"` | - | `"baab"` | iter: [0,0) [1,2) [2,3) [4,4) | L | H | empty at 3 is adjacent to [2,3) and skipped |
| TV-G09 | `r"(?m)^"` | - | `"a\nb\n"` | iter: [0,0) [2,2) [4,4) | L | P |  |
| TV-G10 | `r"(?m)$"` | - | `"a\nb\n"` | iter: [1,1) [3,3) [4,4) | L | P |  |
| TV-G11 | `r"\B"` | - | `"ab"` | iter: [1,1) | L | P |  |
| TV-G12 | `r"(?:)"` | - | `"é"` | iter: [0,0) [2,2) | L | H |  |
| TV-G13 | `r"[a-c]+?"` | - | `"abcd"` | iter: [0,1) [1,2) [2,3) | L | P |  |
| TV-G14 | `r"a*?"` | - | `"aa"` | iter: [0,0) [1,1) [2,2) | L | H | lazy empty match then advance; each [i,i) is not adjacent to a previous non-empty match |

### 10.2.8 Bounded-backtracker constructs (BT mode)

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-H01 | `r"(a)\1"` | - | `"xaa"` | find: [1,3) | BT | P | BT |
| TV-H02 | `r"(?P<q>[\x27\x22]).*?(?P=q)"` | - | `"say \"hi\" ok"` | find: [4,8) | BT | P | BT; quote class written with \x27 and \x22 because a raw string cannot hold a double quote |
| TV-H03 | `r"(?<q>a)\k<q>"` | - | `"aa"` | find: [0,2) | BT | P | BT |
| TV-H04 | `r"a(?=b)"` | - | `"ab"` | find: [0,1) | BT | P | BT |
| TV-H05 | `r"a(?!b)"` | - | `"ab ac"` | find: [3,4) | BT | P | BT |
| TV-H06 | `r"(?<=a)b"` | - | `"ab"` | find: [1,2) | BT | P | BT |
| TV-H07 | `r"(?<!a)b"` | - | `"ab cb"` | find: [4,5) | BT | P | BT |
| TV-H08 | `r"(?>a+)b"` | - | `"aab"` | find: [0,3) | BT | P | BT |
| TV-H09 | `r"(?>a+)ab"` | - | `"aaab"` | find: no match | BT | P | BT |
| TV-H10 | `r"a++b"` | - | `"aab"` | find: [0,3) | BT | P | BT |
| TV-H11 | `r"a*+a"` | - | `"aaa"` | find: no match | BT | P | BT |
| TV-H12 | `r"(?i)(a)\1"` | - | `"aA"` | find: [0,2) | BT | P | BT; backreference compares under case folding |
| TV-H13 | `r"(?=(a+))a*b\1"` | - | `"baaabac"` | find: [3,6) | BT | P | BT |
| TV-H14 | `r"(\w)\w*\1"` | - | `"abca"` | find: [0,4) | BT | P | BT |
| TV-H15 | `r"(?<=\d{3})x"` | - | `"123x"` | find: [3,4) | BT | P | BT; bounded lookbehind |
| TV-H16 | `r"(?<=a\|bc)d"` | - | `"bcd"` | find: [2,3) | BT | H | BT; bounded alternation lookbehind (Python rejects: differing widths) |
| TV-H17 | `r"(?<![a-z])\d"` | - | `"a1 2"` | find: [3,4) | BT | P | BT |

## 10.3 String-literal layer vectors (Section 2)

Columns: the source spelling at L1, the pattern value after L1, and the outcome of the regex consumer (L3). Tag `H` throughout (these vectors are about layers, not about Python).

| ID | Source (as written) | Value after L1 | Haystack | Outcome |
| :-- | :-- | :-- | :-- | :-- |
| TV-L01 | `r"\d+"` | `\d+` | `"a12"` | find: [1,3) |
| TV-L02 | `"\\d+"` | `\d+` | `"a12"` | find: [1,3) |
| TV-L03 | `"\d+"` | `\d+` (two-character token survives) | `"a12"` | find: [1,3); no lint (RGX-ESC-07) |
| TV-L04 | `"\b"` | one scalar U+0008 | `"a\bb"` | find: [1,2) (a backspace character, not a word boundary); lint `regex_plain_string_escape` |
| TV-L05 | `"\S+"` | `" +"` (the escape is the space bar) | `"a  b"` | find: [1,3) (two spaces); lint `regex_plain_string_escape` |
| TV-L06 | `r"\S+"` | `\S+` | `"a  b"` | find: [0,1) |
| TV-L07 | `"\w+"` | `\w+` (token survives) | `"né!"` | find: [0,3) |
| TV-L08 | `"\f"` | `\f` (token survives; regex reads form feed) | `"a\U{C}b"` | find: [1,2) |
| TV-L09 | `"\u0041"` | `\u0041` (token survives) | - | `ERR_RE_PATTERN_SYNTAX_ERROR` at offset 0 (`\u` is not a regex escape; use `\U{41}`) |
| TV-L10 | `"(?x) a\tb"` | `(?x) a` TAB `b` (the TAB scalar is ignorable) | `"ab"` | find: [0,2); lint `regex_plain_string_escape` |
| TV-L11 | `r"(?x) a\tb"` | `(?x) a\tb` | `"a\tb"` | find: [0,3) |
| TV-L12 | `"\x2A"` | `*` | - | `ERR_RE_PATTERN_SYNTAX_ERROR` at offset 0 (the plain form is an active metacharacter) |
| TV-L13 | `r"\x2A"` | `\x2A` | `"a*"` | find: [1,2) (a literal star) |
| TV-L14 | `"\U{41}"` | `A` | `"xA"` | find: [1,2) |
| TV-L15 | `"\xFF"` | - | - | lexical error at L1 (`E0001` range): `\xNN` above `7F` in a plain string; never reaches the engine; write `r"\xFF"` |
| TV-L16 | `r"\x22"` | `\x22` | `"a\"b"` | find: [1,2) (a double quote written without a quote in the source) |
| TV-L17 | `"\."` | - | - | lexical error at L1: `\.` is not a plain-string escape; write `"\\."` or `r"\."` |
| TV-L18 | `"\\."` | `\.` | `"a.b"` | find: [1,2) |
| TV-L19 | `format("\d", 5)` | `\d` (consumer: format engine) | - | `"5"` (typed specifier; the same value given to the regex compiler is the digit class, RGX-ESC-04) |

## 10.4 Split and substitution vectors (RGX-SEM-09)

| ID | Operation | Pattern | Haystack | Expected | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-- |
| TV-S01 | `split(text, 0)` | `r"\s+"` | `"a  b c"` | `["a", "b", "c"]` | P |  |
| TV-S02 | `split(text, 0)` | `r"x*"` | `"axb"` | `["", "a", "b", ""]` | H | spans [0,0) [1,2) [3,3) by RGX-SEM-07 |
| TV-S03 | `sub("-", text, 0)` | `r"x*"` | `"abxd"` | `"-a-b-d-"` | H | Python gives `-a-b--d-` |
| TV-S04 | `sub("$2$1", text, 0)` | `r"(\w)(\w)"` | `"ab cd"` | `"ba dc"` | P |  |
| TV-S05 | `sub("${m}/${y}", text, 0)` | `r"(?P<y>\d{4})-(?P<m>\d{2})"` | `"2026-11"` | `"11/2026"` | P |  |
| TV-S06 | `sub("$1", text, 0)` | `r"\d"` | `"a1"` | `Err(ERR_RE_INVALID_CAPTURE_GROUP)` | H | no group 1 |
| TV-S07 | `sub("$1abc", text, 0)` | `r"(a)"` | `"a"` | `Err(ERR_RE_INVALID_CAPTURE_GROUP)` | H | `$1abc` names group `1abc`; `${1}abc` gives `"aabc"` |
| TV-S08 | `sub_literal("$1", text, 0)` | `r"a"` | `"aa"` | `"$1$1"` | H |  |
| TV-S09 | `sub("b", text, 2)` | `r"a"` | `"aaaa"` | `"bbaa"` | P |  |
| TV-S10 | `split(text, 1)` | `r","` | `"a,b,c"` | `["a", "b,c"]` | P |  |
| TV-S11 | `splitn(text, 2)` | `r","` | `"a,b,c"` | `["a", "b,c"]` | H | at most 2 pieces |
| TV-S12 | `sub("-", text, 0)` | `r""` | `"ab"` | `"-a-b-"` | H | empty matches at 0,1,2 |
| TV-S13 | `sub("\|", text, 0)` | `r"\b"` | `"ab cd"` | `"\|ab\| \|cd\|"` | H | spans [0,0) [2,2) [3,3) [5,5) |
| TV-S14 | `split_keep_captures(text, 0)` | `r"(,)"` | `"a,b"` | `["a", ",", "b"]` | P | `split` without captures gives `["a", "b"]` |
| TV-S15 | `sub("$$", text, 0)` | `r"a"` | `"a"` | `"$"` | H |  |

## 10.5 Diagnostic vectors (Sections 2-6)

Default engine, text mode, default limits unless the Mode column says otherwise (`BT` = `Backtrack` on). `offset` is RGX-GEN-08. `ERR_RE_PATTERN_SYNTAX_ERROR` is abbreviated `SYNTAX`.

| ID | Pattern | Mode | Expected | Offset | Rule |
| :-- | :-- | :-: | :-- | :-: | :-- |
| TV-I01 | `r"("` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-GRM-06 |
| TV-I02 | `r"a)"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-GRM-06 |
| TV-I03 | `r"[a"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-LEX-12 |
| TV-I04 | `r"[]"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-LEX-12 |
| TV-I05 | `r"*a"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-LEX-06 |
| TV-I06 | `r"a**"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `2` | RGX-LEX-06 |
| TV-I07 | `r"a{2}{3}"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `4` | RGX-LEX-06 |
| TV-I08 | `r"a{5,2}"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-LEX-05 |
| TV-I09 | `r"a{,3}"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-LEX-05 |
| TV-I10 | `r"a{"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-LEX-05 |
| TV-I11 | `r"\"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-ESC-09 |
| TV-I12 | `r"[z-a]"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-LEX-12 |
| TV-I13 | `r"\x{110000}"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-LEX-15 |
| TV-I14 | `r"\x{D800}"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-LEX-15 |
| TV-I15 | `r"(?z)"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `2` | RGX-GRM-05 |
| TV-I16 | `r"(?i"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-GRM-06 |
| TV-I17 | `r"(?au)"` | L | `ERR_RE_CONFLICTING_FLAGS` | `0` | RGX-GRM-05 |
| TV-I18 | `r"(?i-i)"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `4` | RGX-GRM-05 |
| TV-I19 | `r"(?-)"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `2` | RGX-GRM-05 |
| TV-I20 | `r"(?P<n>a)(?P<n>b)"` | L | `ERR_RE_DUPLICATE_GROUP_NAME` | `8` | RGX-LEX-13 |
| TV-I21 | `r"(?P<1a>x)"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `4` | RGX-LEX-13 |
| TV-I22 | `r"\k<x>"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-GRM-08 |
| TV-I23 | `r"(a)\2"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `3` | RGX-ESC-13 |
| TV-I24 | `r"\p{Foo}"` | L | `ERR_RE_UNKNOWN_UNICODE_PROPERTY` | `0` | RGX-LEX-14 |
| TV-I25 | `r"\p{L"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-LEX-14 |
| TV-I26 | `r"(a)\1"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `3` | RGX-SUP-02 |
| TV-I27 | `r"(?=a)"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `0` | RGX-SUP-02 |
| TV-I28 | `r"(?>a)"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `0` | RGX-SUP-02 |
| TV-I29 | `r"a++"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `1` | RGX-SUP-02 |
| TV-I30 | `r"(?<=a+)b"` | L | `ERR_RE_UNSUPPORTED_FEATURE (with BT: ERR_RE_LOOKBEHIND_UNBOUNDED)` | `0` | RGX-GEN-07, RGX-SUP-04 |
| TV-I31 | `r"a{1001}"` | L | `ERR_RE_QUANTIFIER_OVERFLOW` | `1` | RGX-LIM-04 |
| TV-I32 | `r"(a{1000}){1000}"` | L | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `9` | RGX-LIM-05 |
| TV-I33 | `"(" x 251, "a", ")" x 251` | L | `ERR_RE_NEST_LIMIT_EXCEEDED` | `250` | RGX-LIM-02 |
| TV-I34 | `"(" x 250, "a", ")" x 250` | L | accepted (depth 250 = `nest_limit`) | - | RGX-LIM-02 |
| TV-I35 | `bytes 61 C0 80 62` | L | `ERR_RE_INVALID_UTF8_INPUT` | `1` | RGX-SRC-01 |
| TV-I36 | `r"(?#abc"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-LEX-09 |
| TV-I37 | `r"(?x)a{2, 3}"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `8` | RGX-LEX-08 |
| TV-I38 | `r"\8"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-ESC-13 |
| TV-I39 | `r"(?-u)\xFF"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `5` | RGX-UNI-12 |
| TV-I40 | `r"\pQ"` | L | `ERR_RE_UNKNOWN_UNICODE_PROPERTY` | `0` | RGX-LEX-14 |
| TV-I41 | `r"(?(1)a\|b)"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `0` | RGX-SUP-12 |
| TV-I42 | `r"\K"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `0` | RGX-SUP-12 |
| TV-I43 | `r"(?R)"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `0` | RGX-SUP-12 |
| TV-I44 | `r"(*SKIP)"` | L | `ERR_RE_UNSUPPORTED_FEATURE` | `0` | RGX-SUP-12 |
| TV-I45 | `r"[[:foo:]]"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-LEX-12 |
| TV-I46 | `r"[a-\d]"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-LEX-12 |
| TV-I47 | `r"\b{foo}"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-GRM-09 |
| TV-I48 | `r"^*"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `1` | RGX-LEX-06 |
| TV-I49 | `r"\cA"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-ESC-09 |
| TV-I50 | `r"A"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-ESC-09 |
| TV-I51 | `r"\é"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-ESC-10 |
| TV-I52 | `r"a{1000}"` | L | accepted | - | RGX-LIM-04 |
| TV-I53 | `"()" x 65535` | L | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `131068` | RGX-LIM-03 |
| TV-I54 | `r"\Qa."` | L | accepted: matches the two scalars `a.` | - | RGX-LEX-10 |
| TV-I55 | `r"[a-z-9]"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `4` | RGX-LEX-12 |
| TV-I56 | `r"(?P<n"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-GRM-06 |
| TV-I57 | `r"x{4294967296}"` | L | `ERR_RE_QUANTIFIER_OVERFLOW` | `1` | RGX-LIM-04 |
| TV-I58 | `r"(a)\10"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `3` | RGX-ESC-13 |
| TV-I59 | `r"(?i:"` | L | `ERR_RE_PATTERN_SYNTAX_ERROR` | `0` | RGX-GRM-06 |
## 10.6 Unicode and byte-mode vectors (Section 5.5)

Mode `T` = text mode (`str` haystack); `B` = byte mode (`$buf[u8]` haystack, hex bytes shown). `P` rows were reproduced with Python `re`; `H` rows are derived from the rules.

| ID | Pattern | Flags | Mode | Haystack | Expected | Src | Note |
| :-- | :-- | :-- | :-: | :-- | :-- | :-: | :-- |
| TV-J01 | `r"\xFF"` | - | T | `"ÿ"` (C3 BF) | find: [0,2) | H | `\xFF` is U+00FF in text mode (RGX-ESC-12) |
| TV-J02 | `r"(?-u)\xFF"` | - | B | `61 FF` | find: [1,2) | H | byte atom |
| TV-J03 | `r"(?-u)."` | - | B | `C3 A9` | find: [0,1) | H | one byte |
| TV-J04 | `r"(?u)."` | - | B | `C3 A9` | find: [0,2) | H | one scalar |
| TV-J05 | `r"(?u)."` | - | B | `FF 61` | find: [1,2) | H | the ill-formed byte never matches a Unicode atom (RGX-UNI-06) |
| TV-J06 | `r"(?-u)[^a]+"` | - | B | `FF FE 61` | find: [0,2) | H | negated class is bytes |
| TV-J07 | `r"a"` | - | T | bytes `61 FF` handed to a text-mode API | `Err(ERR_RE_INVALID_UTF8_INPUT)` | H | RGX-UNI-05 |
| TV-J08 | `r"\X"` | - | T | `"e\U{301}x"` | iter: [0,3) [3,4) | H | cluster = `e` + combining acute (3 bytes) |
| TV-J09 | `r"é"` | - | T | `"e\U{301}"` (NFD) | find: no match | P | no normalization (RGX-SRC-03) |
| TV-J10 | `r"\X"` | - | T | `"\U{1F468}\U{200D}\U{1F469}\U{200D}\U{1F467}"` | find: [0,18) | H | one ZWJ family cluster (RGX-UNI-11) |
| TV-J11 | `r"\w+"` | - | T | `"e\U{301}"` | find: [0,3) | H | `\w` includes `\p{M}`; Python does not match U+0301 |
| TV-J12 | `r"\d"` | - | T | `"x\U{663}"` (ARABIC-INDIC DIGIT THREE) | find: [1,3) | P |  |
| TV-J13 | `r"\s"` | - | T | `"a\U{A0}"` | find: [1,3) | P | NO-BREAK SPACE is `White_Space` |
| TV-J14 | `r"\p{L}\p{M}*"` | - | T | `"e\U{301}"` | find: [0,3) | H |  |
| TV-J15 | `r"(?a)\d"` | - | T | `"\U{663}"` | find: no match | P | ASCII semantics |
| TV-J16 | `r"\bé\b"` | - | T | `"é"` | find: [0,2) | P |  |
| TV-J17 | `r"(?i)Σ"` | - | T | `"ς"` (final sigma) | find: [0,2) | P | both fold to U+03C3 |
| TV-J18 | `r"(?-u)."` | - | T | `"é"` | find: [0,2) | H | text mode: ASCII semantics, atoms stay scalar-sized (RGX-UNI-07) |

## 10.7 Streaming vectors (Section 8.4, RGX-ASY-08..11)

Chunks are fed in order to a `StreamMatcher` (or `regex_find_stream`) with default parameters; "Expected" is the list of spans in **absolute** byte offsets. Except TV-K08, the expected list equals the one-shot `find_iter` over the concatenated chunks (RGX-FSM-13).

| ID | Pattern | Flags | Chunks | Expected | Note |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-K01 | `r"\d{6}"` | - | `["12", "34", "56"]` | [0,6) | match spans three chunks, delivered once |
| TV-K02 | `r"ab+c"` | - | `["xa", "bb", "bc", "ab", "c"]` | [1,6) [6,9) |  |
| TV-K03 | `r"(?m)^x"` | `m` | `["a\n", "x"]` | [2,3) | `^` needs the byte before the chunk start (carry window) |
| TV-K04 | `r"\Ax"` | - | `["", "x"]` | [0,1) | an empty first chunk does not move `\A` |
| TV-K05 | `r"x\z"` | - | `["x", "x"]` | [1,2) | delivered only from `finishing` (RGX-FSM-15) |
| TV-K06 | `r"\bfoo\b"` | - | `["fo", "o", " bar"]` | [0,3) | the end boundary is resolved by the next byte |
| TV-K07 | `r"x*"` | - | `["ab", "xd"]` | [0,0) [1,1) [2,3) [4,4) | adjacency rule carried across the boundary (`last_match_end`) |
| TV-K08 | `r"a.*b"` | `s` | `["a", "xxxxxx", "b"]` | [0,4) (cut), or `ERR_RE_STREAM_WINDOW_OVERFLOW` in strict mode | `max_match_len = 4`: the declared deviation of RGX-ASY-10 |
| TV-K09 | `r"(?:a\|ab)(?:c\|bcd)"` | - | `["ab", "cd"]` | [0,4) | leftmost-first: `a` then `bcd` |
| TV-K10 | `r"x*"` | - | `[]` | [0,0) | empty stream: tail match from `finishing` (S03) |
| TV-K11 | `r"(?<=a)b"` | - | `["a", "b"]` | [1,2) | BT mode; carry window holds the look-behind byte |
| TV-K12 | `r"\X"` | - | `["e", "\U{301}x"]` | [0,3) [3,4) | a grapheme cluster spans the chunk boundary |

## 10.8 Property-based invariants

Each property is a **MUST** that holds for every pattern/haystack pair the generators of 10.9 can produce. A failure is a bug in the implementation, never a flaky test.

- **RGX-TST-05** (MUST) **Round trip, pattern.** `print(parse(p))` (the canonical pretty-printer of the AST of RGX-AST-01, with flags re-expanded as scoped groups) re-parses to an AST equal to `parse(p)` after RGX-AST-01 normalisation, for every valid `p`; and `compile(p)` and `compile(print(parse(p)))` give identical results on every vector and generated haystack.
- **RGX-TST-06** (MUST) **Round trip, compiled form and escape.** `from_bytes(to_bytes(compile(p)))` behaves identically to `compile(p)`; `fullmatch(escape(s), s)` is `[0, len(s))` for every string `s` and no other string of the same length matches (`escape` quotes exactly the set of RGX-ESC-08); `find_iter(escape(s), t)` equals the occurrences of `s` in `t` under RGX-SEM-07.
- **RGX-TST-07** (MUST) **Equivalence across strategies and forms.** For every regular pattern, haystack, start and mode: ladder rungs 2-6, forced engines, forward-then-reverse start recovery, one-pass versus PikeVM captures, divergent SIME versus MIME versus scalar emulation, minimized versus unminimized eager DFA, prefilter on versus off, simplifier on versus off, and all chunk partitions of a stream, return the same span list and the same captures as the PikeVM (RGX-LAD-01, RGX-FSM-13).
- **RGX-TST-08** (MUST) **No-match monotonicity.** For any pattern without `\G`: `find_at(h, p) == None` implies `find_at(h, q) == None` for every `q >= p`; and for an assertion-free regular pattern, `is_match(h) == false` implies `is_match(h[a..b]) == false` for every substring (a substring of a non-matching text cannot match); conversely `is_match(h[a..b])` implies `is_match(h)`. With assertions only the first form is claimed (context changes at the edges).
- **RGX-TST-09** (MUST) **Span laws.** `find_iter` spans satisfy `start <= end <= len`, lie on scalar boundaries, are strictly increasing in `start`, are non-overlapping, contain no empty span adjacent to the previous span's end (RGX-SEM-07), and group `i >= 1` spans (except those set inside a look-around) lie within group 0's span; `findall` equals `finditer` collected; `captures(...).get(0)` equals `find(...)`; `is_match` equals `find(...).is_some()`.
- **RGX-TST-10** (MUST) **Substitution and splitting.** `sub_literal(p, r, t)` equals the join of `r` over `split(p, t)` (library 15.4); `split` pieces concatenated with the matched texts (in order) reproduce `t`; `sub("$0", t, 0) == t`.
- **RGX-TST-11** (MUST) **Full match and prefix laws.** `fullmatch(x)` implies `search(x).start == 0` and `is_match`; under `LeftmostLongest`, `fullmatch(x)` implies `search(x)` spans `[0, len)`; under leftmost-first it does **not** (`a|ab` over `"ab"`: `fullmatch` is `[0,2)` and `search` is `[0,1)`); `match_prefix(x)` equals `search` of `\A(?:p)`.
- **RGX-TST-12** (MUST) **Flag algebra.** `compile("(?i)" + p)` equals `compile(p, IgnoreCase)`; `(?i:p)` behaves like `p` compiled with the flag when `p` is the whole pattern; `(?i)a|b` and `(?i:a|b)` are equal; `(?i)(?-i)p` equals `p`; the flags `a` and `-u` give identical results on ASCII haystacks.
- **RGX-TST-13** (MUST) **Mode laws.** For every regular pattern and haystack, the `LeftmostLongest` span has the same start as the leftmost-first span and is at least as long; `U` applied to `p` equals `p` with every quantifier's greediness swapped by hand.
- **RGX-TST-14** (MUST) **Limit determinism.** The same `(pattern, flags, limits)` yields the same `RegexError` variant and offset on every target and with every thread count; a pattern accepted under limits `L` is accepted under every `L'` with larger limits and produces identical matches.
- **RGX-TST-15** (MUST) **UTF-8 automaton exactness.** For every scalar `c` and every class `C` of the generator, the compiled class accepts the encoding of `c` iff `c` is in `C`, and rejects every ill-formed byte sequence (overlongs, surrogates, `F5..FF`, stray continuations, truncations). The exhaustive test runs over all `1 114 112 - 2048` scalars for `.`, `\w`, `\p{L}`, `[^a]` and the class set of the grapheme tests.
- **RGX-TST-16** (MUST) **Budget laws.** For regular patterns the PikeVM thread count never exceeds `m`, the number of steps never exceeds `m * (n + 1)`, and the DFA never exceeds `dfa_size_limit`; for BT programs the step count of a fixed search is identical on every target (RGX-BKT-06).
- **RGX-TST-17** (MUST) **Grapheme and property laws.** `\X` consumes the same spans as the UAX #29 `GraphemeBreakTest.txt` of the pinned version; `\p{X}` and `\P{X}` partition the scalar universe for every supported `X`; every `CaseFolding.txt` `C`/`S` pair matches under `(?i)` in both directions and no `F`/`T`-only scalar does.
- **RGX-TST-18** (MUST) **Coverage obligation.** The suite covers every rule id of this document (a rule is covered by a vector, a property or a diagnostic vector that cites it or its area), every transition of every machine of Section 8, every terminal state, every `RegexError` variant of Section 1.4 and every row of the ladder table (RGX-LAD-02) as a first rung and as a fall-through target.

```vetra
$test: "rgx_tv_g02_empty_match_adjacency" {
    $own CompiledRegex re <- regex_compile_const(r"x*", RegexFlags::None);
    $var: str hay <- "abxd";
    $var: u64 n <- 0u64;
    for (m in regex_find_iter(&re, hay)) { n += 1u64; }
    assert_eq(n, 4u64);                                         # [0,0) [1,1) [2,3) [4,4): the empty match at 3 is skipped
    assert_eq(regex_replace(&re, hay, "-", 0u32), "-a-b-d-");   # Python gives "-a-b--d-"
}

$test: "rgx_prop_strategy_equivalence" {
    for (case in corpus("rgx_tv_core")) {
        $own CompiledRegex re <- (await regex_compile(case.pat, case.flags, RegexLimits::default())).unwrap();
        $var: Option[MatchSpan] oracle <- find_pikevm(&re, &case.text);
        assert_eq(regex_find(&re, &case.text), oracle);
        assert_eq(find_divergent(&re, &case.text), oracle);
        assert_eq(regex_find_forced(&re, &case.text, ExecModel::SIME), oracle);
        assert_eq(regex_find_forced(&re, &case.text, ExecModel::MIME), oracle);
    }
}

$test: "rgx_prop_stream_partition_invariance" {
    $var: Pattern p <- Pattern.must_compile(r"ab+c", RegexFlags::None);
    $var: str hay <- "xabbbcabc";
    $var: $list[Match] whole <- p.findall(hay);
    for (cut1 in 0..10) {
        for (cut2 in cut1..10) {
            $var: StreamMatcher sm <- StreamMatcher.new(p, 256u64, 65536u64);
            $var: $list[(u64, u64)] got <- [];
            for (sp in sm.feed(hay.as_bytes()[0..cut1])) { got.push(sp); }
            for (sp in sm.feed(hay.as_bytes()[cut1..cut2])) { got.push(sp); }
            for (sp in sm.feed(hay.as_bytes()[cut2..])) { got.push(sp); }
            for (sp in sm.finish()) { got.push(sp); }
            assert_eq(got.len(), whole.len());
            for (i in 0..whole.len()) {
                assert_eq(got[i], (whole[i].start_byte, whole[i].end_byte));
            }
        }
    }
}
```

## 10.9 Fuzz and ReDoS corpora

- **RGX-TST-19** (MUST) **Parser fuzzing.** A grammar-aware generator (random AST pretty-printed with random flags, escapes, nesting, classes with set operations, properties, quantifiers, comments and whitespace in extended mode) and a byte-level mutator (bit flips, insertions of `( [ { \ | * + ?`, truncations at every offset, splices of vectors from 10.5) run against `compile_with` under **tiny limits** (`size_limit 4 KiB`, `nest_limit 8`, `max_repeat 20`). Required: no crash, no hang, no allocation beyond the limits, every error has `offset <= len(pattern)` and one of the variants of Section 1.4, and every accepted pattern passes RGX-TST-05.
- **RGX-TST-20** (MUST) **Differential fuzzing.** Accepted regular patterns and generated haystacks are run through every strategy of RGX-TST-04 and compared (RGX-TST-07); the common subset is also compared against recorded golden outputs of RE2 and Rust `regex` (spans and captures, leftmost-first, with the documented differences of Section 11 applied: Unicode defaults of RE2, the `\Z` assertion, `{,m}`).
- **RGX-TST-21** (MUST) **ReDoS corpus.** Each row is run in the default engine; the check is on **work counters** (PikeVM steps, DFA states built, backtracker steps), not on wall-clock time, with the bound `work <= c * m * (n + 1)` for a fixed small `c`, and doubling `n` at most doubles the work (plus the lazy-DFA warm-up). The same patterns with `Backtrack` and a back-reference appended must terminate with a result or `ERR_RE_STEP_BUDGET_EXCEEDED`, never hang.

| Pattern | Haystack family | Why it is hard for backtrackers |
| :-- | :-- | :-- |
| `(a+)+b` | `a` x N, `c` | nested quantifier |
| `(a\|aa)+$` | `a` x N, `!` | overlapping alternatives |
| `(a\|a?)+$` | `a` x N, `!` | empty branch in a loop |
| `^(a+)+$` | `a` x N, `!` | anchored nested quantifier |
| `(.*a){20}` | `a` x N | counted star-then-literal |
| `(?:a?){30}a{30}` | `a` x 30 | optional run before the same run (the classic `a?^n a^n`) |
| `(x+x+)+y` | `x` x N | adjacent overlapping runs |
| `([a-z]+)*[0-9]` | `a` x N, `!` | star over plus |
| `(a*)*b` | `a` x N | nullable body (RGX-NFA-06) |
| `(\w+\s?)*$` | words x N, `!` | token-with-optional-separator loop |
| `^(([a-z])+.)+[A-Z]([a-z])+$` | lower-case x N | multi-level nesting |
| `(?:(?:a\|b)+)+c` | `ab` x N | alternation inside nested loop |

- **RGX-TST-22** (MUST) **UTF-8 and Unicode corpora.** (a) every scalar boundary: `U+007F`, `U+0080`, `U+07FF`, `U+0800`, `U+D7FF`, `U+E000`, `U+FFFF`, `U+10000`, `U+10FFFF` as pattern literals, class endpoints and haystack content; (b) ill-formed input (overlongs `C0 80`, `E0 80 80`, surrogates `ED A0 80`, `F4 90 80 80`, `F5`, lone continuation bytes, truncated tails) to text-mode APIs and to chunked streams cut at every byte; (c) the `GraphemeBreakTest.txt`, `CaseFolding.txt`, `PropList.txt`, `Scripts.txt` and `ScriptExtensions.txt` data of the pinned version; (d) combining sequences and NFD/NFC pairs (no normalization, RGX-SRC-03); (e) line-terminator mixes `\n`, `\r`, `\r\n`, `\r\r\n`, `\n\r` with and without `m` and `R`.
- **RGX-TST-23** (SHOULD) **Performance guards** (informational, not conformance): `$bench` of the literal, Teddy, lazy-DFA, PikeVM-with-captures and divergent paths per engine 22; a regression of more than 20 percent in any is a defect report, never a conformance failure.

---

# 11. COMPARISON WITH OTHER ENGINES

Upstream facts are stated for the current stable releases at the time of writing and are informative; "Vetra" is normative. "opt" = available only through an option or a separate engine.

## 11.1 Feature matrix

| Aspect | RE2 | PCRE2 | Rust `regex` | Java `util.regex` | Python `re` | ECMAScript | POSIX BRE/ERE | .NET | Go `regexp` | **Vetra** |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| Algorithm | DFA / NFA / one-pass / bit-state | backtracking (+JIT); `pcre2_dfa_match` opt | lazy DFA, PikeVM, backtracker, one-pass | backtracking | backtracking | backtracking | NFA / DFA | backtracking; `NonBacktracking` opt | NFA / one-pass / backtracker | ladder of RGX-LAD-02; backtracker opt |
| Worst case | `O(m n)` | exponential (match limits) | `O(m n)` | exponential | exponential | exponential | `O(m n)` typical | exponential; linear in opt mode | `O(m n)` | `O(m n)` default; budgeted opt |
| Default match semantics | leftmost-first | leftmost-first | leftmost-first | leftmost-first | leftmost-first | leftmost-first | leftmost-longest | leftmost-first | leftmost-first | leftmost-first |
| Leftmost-longest | `longest_match` opt | no (DFA function: longest) | no (library level only) | no | no | no | yes | no | `Longest()` opt | `LeftmostLongest` flag |
| Back-references | no | yes | no | yes | yes | yes | BRE yes | yes | no | BT only |
| Look-ahead / look-behind | no | yes (look-behind: bounded alternatives) | no | yes (bounded look-behind) | yes (fixed width) | yes (variable look-behind) | no | yes (variable) | no | BT only; bounded look-behind |
| Atomic / possessive | no | yes | no | yes | 3.11+ | no | no | atomic only | no | BT only |
| Conditionals / recursion / `\K` / verbs | no | yes | no | no | conditionals only | no | no | conditionals, balancing groups | no | not supported |
| Lazy quantifiers | yes | yes | yes | yes | yes | yes | no | yes | yes | yes |
| Named groups | `(?P<n>)` (and `(?<n>)` recent) | `(?<n>)` `(?P<n>)` `(?'n')` | `(?P<n>)` `(?<n>)` | `(?<n>)` | `(?P<n>)` | `(?<n>)` | no | `(?<n>)` `(?'n')` | `(?P<n>)` (and `(?<n>)` recent) | all three |
| `\d \w \s \b` default | ASCII | ASCII (UCP opt) | Unicode | ASCII (`UNICODE_CHARACTER_CLASS` opt) | Unicode (`str`), ASCII (`bytes`) | ASCII (`\s` Unicode white space) | locale | Unicode (ECMAScript opt: ASCII) | ASCII | Unicode; `AsciiOnly` restricts |
| `$` without multiline | end of text | end or before final newline | end of text | end or before final terminator | end or before final newline | end of text | end of text | end or before final newline | end of text | end of text; `\Z` before final newline |
| `\z` / `\Z` | `\z` / no | `\z` / `\Z` (before final newline) | `\z` / no | `\z` / `\Z` | `\z` (3.14), `\Z` (absolute end) | no | no | `\z` / `\Z` | `\z` / no | `\z` / `\Z` (before final newline) |
| Case folding | Unicode simple | simple (with UTF) | Unicode simple | simple (`UNICODE_CASE` for non-ASCII) | simple, lower-case based | simple (`u` flag) | locale | culture-sensitive | simple | simple C+S; no full folding |
| Empty match next to previous match | skipped | reported | skipped | reported | reported (3.7+) | reported | n/a | reported | skipped | skipped |
| Group in a repeated group | last participating | last participating | last participating | last participating | last participating | reset each iteration | last | last (plus `Captures` list) | last participating | last participating |
| Class set operations, nesting | no | no | yes | yes (`&&`, nesting) | reserved | `v` flag | no | subtraction | no | `&& -- ~~`, nesting |
| Unicode properties | `\pN` `\p{Greek}` | `\p{..}` (UTF) | yes, `scx` | yes | no (third-party `regex`) | yes (`u`) | no | yes (blocks, categories) | yes | categories, scripts, `scx`, binary |
| Grapheme `\X`, `\G`, `\R`, `\h` | no | yes | no | yes (9+) | no | `y` sticky only | no | `\G` yes | no | all four |
| Repetition bound | 1000 | 65535 | size limit | large | `2^32 - 1` | none | `RE_DUP_MAX` | `int` | 1000 | 1000 (`max_repeat`) |
| Inline flag scope | rest of group | rest of group | rest of group | rest of group | global at start; scoped `(?i:)` | scoped (recent) | none | rest of group | rest of group | rest of group |
| Pattern set | `RE2::Set` | no | `RegexSet` | no | no | no | no | no | no | `PatternSet` |
| Streaming | no | partial-match modes | no | `Scanner` (limited) | no | no | no | no | `RuneReader` | `StreamMatcher`, `regex_find_stream` |
| Nest / size limits | depth, `max_mem` | recursion, `match_limit` | `nest_limit` 250, `size_limit` 10 MiB | stack | none | engine-defined | `RE_DUP_MAX` | timeout | depth, size | `nest_limit` 250, `size_limit` 10 MiB, 1 MiB pattern |

## 11.2 What Vetra adopts, and from where

| Decision | Adopted from | Rule |
| :-- | :-- | :-- |
| leftmost-first priority semantics by thread order | Perl, RE2, Rust | RGX-SEM-01, RGX-SEM-02 |
| linear-time default engines; no silent backtracking | RE2, Rust, Go | RGX-GEN-03, RGX-SUP-02 |
| opt-in bounded backtracker with a step budget | PCRE2 `match_limit`, Java, Python as constructs; RE2 BitState, Rust bounded backtracker for the visited bitset | RGX-BKT-* |
| syntax dialect = Rust/RE2 plus PCRE/Java constructs that have a bounded implementation | Rust, PCRE2, Java | RGX-GRM-*, RGX-SUP-* |
| `$` and `^` are text anchors unless `m`; `\Z` for "before a final newline" | Rust, RE2 (anchors); PCRE (`\Z`) | RGX-FLG-06, RGX-NLN-02 |
| adjacent empty match skipped | Rust, RE2, Go | RGX-SEM-07 |
| captures keep the last participating iteration, no reset | RE2, Rust, PCRE2, Java, Python | RGX-CAP-03 |
| Unicode on by default, `a` restricts, `(?-u)` byte atoms | Rust (and Python for `a`) | RGX-UNI-03, RGX-UNI-06 |
| simple case folding C+S only | Rust, RE2 | RGX-FLG-02 |
| class set operations, nested classes, POSIX classes ASCII-only | Rust, Java | RGX-GRM-11 |
| `\b{start}`, `\b{end}`, flags `i m s x U R u` | Rust | RGX-UNI-04, RGX-FLG-01 |
| `\X`, `\G`, `\R`, `\h`, `\v`, `\N`, `\Q..\E`, `(?#..)` | PCRE2, Java, Perl | RGX-ESC-09, RGX-LEX-09, RGX-LEX-10 |
| three named-group spellings | PCRE2 | RGX-LEX-13 |
| bounded look-behind with alternatives of different length | PCRE2, Java | RGX-SUP-04 |
| repetition bound 1000; nest limit 250; size limit 10 MiB | RE2, Go; Rust | RGX-LIM-* |
| leftmost-longest flag; POSIX front-ends | RE2 `longest_match`, Go `Longest`, `regcomp` | RGX-SEM-03, RGX-GRM-14 |
| lazy DFA with cache clear and thrash fallback; reverse DFA for the start; one-pass; PikeVM | RE2, Rust `regex-automata` | RGX-DFA-*, RGX-ONE-*, RGX-PIK-* |
| Teddy / `memmem` prefilters, rare-byte heuristics | Rust, Hyperscan | RGX-PRE-* |
| pattern sets | `RE2::Set`, Rust `RegexSet` | RGX-LAD-09 |
| conditionals, recursion, `\K`, verbs, callouts not provided | Rust, RE2 (PCRE2 excluded) | RGX-SUP-12 |

---

# 12. OPEN QUESTIONS

Nothing here blocks the rules above; each item states the choice the rule book made and what a decision would change. All are logged as `R3-RGX-nn` in `.dmp/.oth/round3/pending-decisions.md`.

| Id | Question | Choice made in this rule book | Affects |
| :-- | :-- | :-- | :-- |
| **R3-RGX-01** | The engine band `E9290..E9299` is full (ten members) and has no member for "repetition bound above `max_repeat`". | reported only with the std-level `ERR_RE_QUANTIFIER_OVERFLOW`; a new `RegexEngineError` member needs a wider band | LIM-04 |
| **R3-RGX-02** | Lint and warning identifiers have no registry rows: `regex_plain_string_escape`, `W_RGX_PREFILTER_USELESS`. | symbolic names, default levels as stated | ESC-07, PRE-09 |
| **R3-RGX-03** | Which registered compile-time diagnostic carries a `RegexError` when `regex_compile_const` / a `$const` pattern fails? | message carries the variant and offset; code PENDING | LIM-14 |
| **R3-RGX-04** | [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) 1.2 and 4.5 state that `\w` is ASCII and classes are Unicode-aware "only when the `$unicode` flag is set"; the engine, the library syntax table and the rule book make Unicode the default. | Unicode default (RGX-UNI-03); the conventions owner must align those two sentences | UNI-03 |
| **R3-RGX-05** | Capture semantics under `LeftmostLongest` (POSIX sub-expression rules). | only group 0 guaranteed; other groups form some valid parse | SEM-03 |
| **R3-RGX-06** | Enable `(?(n)yes\|no)` and `\K` in the bounded backtracker (the engine table said yes, the library said no). | not supported | SUP-12 |
| **R3-RGX-07** | Full case folding (`ß` / `ss`, Turkic `i`) as an opt-in. | not provided | FLG-02 |
| **R3-RGX-08** | `$regex_str` / `$fmt_str` literal types (R2-A6-04) would turn the `\d`/`\s` consumer choice into a compile-time check. | rules independent of them | ESC-04 |
| **R3-RGX-09** | Exactness of the 64-bit memo fingerprint against adversarial input; require storing the run for exact comparison? | seeded fingerprint, debug sampling | DIV-14 |
| **R3-RGX-10** | Possessive quantifiers and atomic groups over single-token classes are expressible without backtracking; make them FSA? | BT only | SUP-05 |
| **R3-RGX-11** | Exact POSIX BRE/ERE details (GNU extensions `\w \s \< \> \+ \? \|`, `REG_ICASE` mapping). | POSIX.1 syntax only | GRM-14 |
| **R3-RGX-12** | Strictness choices: quantified assertion (`^*`) is an error; unescaped `{` that is not a quantifier is an error; ambiguous hyphen (`[a-z-9]`) is an error. | strict | LEX-05, LEX-06, LEX-12 |
| **R3-RGX-13** | Variable-length look-behind beyond the bounded form (PCRE2 10.43, .NET, ECMAScript). | bounded, at most 65 535 bytes | SUP-04 |
| **R3-RGX-14** | Complete list of supported binary properties and `\p{^X}` form. | minimum set in LEX-14, no `^` form | LEX-14 |
| **R3-RGX-15** | Divergent engine: fork wavefront restricted to single-token class bodies (engine 2.1 classifies every quantifier as divergent but 4.1 forks by token count). | restriction (RGX-DIV-02); other quantifiers use the ladder | DIV-02 |
| **R3-RGX-16** | The two `RegexFlags` enums were merged into the library enum; engine-only flags `Bytes`, `PosixBasic`, `PosixExtended` were added with new bits. | merged | FLG-01 |
| **R3-RGX-17** | `StreamMatcher` default: cut an over-long match at `max_match_len` (library) versus strict error. | cut, strict opt-in | ASY-10 |
| **R3-RGX-18** | UAX #29 word boundaries (`\b{wb}`), sentence and line-break classes. | not supported | GRM-09, UNI-01 |
| **R3-RGX-19** | DFA thrash thresholds (`3` clears, `10` bytes per state) replace two inconsistent statements. | adopted from Rust defaults | DFA-17 |
| **R3-RGX-20** | Reverse-inner and reverse-suffix start finding (as in Rust) is unsound for leftmost-first in general; only skip-ahead and the absence test are allowed. | restricted | PRE-08 |
