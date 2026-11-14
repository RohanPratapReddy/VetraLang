# VETRA REGEX RULE BOOK (NORMATIVE)

- **NOTE**: This document is the normative rule book of the Vetra regular-expression language and of the automata that execute it. It states every rule that the pattern parser, the compiler pipeline, the matching strategies and the state machines of the **Regex Parser & Execution Engine** ([`regex-parser-engine.md`](../engines/regex-parser-engine.md)) and of the **`$std::regex`** library ([`std-regex-library.md`](../std/core/std-regex-library.md)) must obey so that they behave identically, terminate in bounded time and fail with the registered diagnostics.
- **NOTE**: Rules carry the identifier `RGX-<AREA>-<nn>` so that other documents, tests and diagnostics can cite them. Every rule is normative (Section 1.1) and names the diagnostic it triggers.
- **NOTE**: Code fences are pure Vetra (```` ```vetra ````), EBNF (```` ```ebnf ````) or plain text. Python, Rust, Java, C and other languages appear only in comparison tables and in the notes that say where a vector was cross-checked.
- **NOTE**: In every `$stmac` of this document every state is its own `$struct: $state_*` (`E4001`), exactly as required by [`state-machines.md`](../conventions/state-machines.md) Section 1.1.
- **NOTE (round 3, owner redesigns)**: this revision adds Section 7.14 (counting states, the volatile recurrent memory), Section 7.15 (the counting divergent automaton, the default engine core, with immediate flush of failed forks), the recurrent-memory matcher of Section 7.10 (it replaces the bounded backtracker; alias table 7.10.1), the machines of Sections 8.8-8.10, Section 13 (self-cloning, partitioning, graceful degradation) and Section 14 (Python `re` compatibility dialect); Sections 13 and 14 follow Section 12 to keep the numbering of Sections 1-12 stable.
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
13. [Self-cloning, partitioning and graceful degradation](#13-self-cloning-partitioning-and-graceful-degradation)
14. [Python `re` compatibility dialect](#14-python-re-compatibility-dialect)
15. [Blow-up register](#15-blow-up-register)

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
| `RMM` | 7 | recurrent-memory matcher (formerly `BKT`) |
| `LAD` | 7 | strategy ladder |
| `DIV` | 7 | divergent D-FSA (SIME/MIME), arbitration and determinism |
| `CNT` | 7.14 | counting states, volatile recurrent memory |
| `CDA` | 7.15 | counting divergent automaton: the default engine core, bounds, ladder, captures, immediate flush (`CDA-FLUSH`) |
| `CLONE` | 13 | self-cloning, partitioning, graceful degradation |
| `PYC` | 14 | Python `re` compatibility dialect |
| `CRL` | 7.17 | companion reverse lane: lazy, tail-only backward assistance for iteration |
| `AK` | 7.18 | adaptive k: fork-width limit as a function of declared parameters |
| `AS` | 7.19 | adaptive spawn: dynamic clone limit |
| `AW` | 7.20 | adaptive work ceiling |
| `LKA` | 7.21 | look-ahead checkpointing on the companion lane |
| `SWL` | 7.22 | stream window lane |
| `FRZ` | 7.23 | the FROZEN lane: scoped backtracking for catalogued shapes |
| `LRN` | 7.24 | the frozen set with online learning: tamper-proof snapshots, fragments, ranking, trial, routing |
| `LRN-CRL` | 7.25 | learning the reverse lanes: strategy-tagged entries, eager arming, NOT-WORTH |
| `CONV` | 7.26 | the conventional strategy: lean sequential backtracking, cost vector, router, exploration |
| `BMB` | 7.16 | structural bounds: fixes of the blow-up register (Section 15) |
| `FSM` | 8 | state machines |
| `ASY` | 9 | execution classes, cancellation, streaming, determinism |
| `TST` | 10 | conformance, properties, fuzzing |

---

# 0. PURPOSE, STATUS AND RELATIONSHIP

## 0.1 Purpose

The engine document describes an architecture (divergent greedy parallel forks, tail-subgraph fallbacks, recurrent memoization, SIME/MIME execution) and the library document describes an API. Neither fixes, by itself, the *language* that patterns are written in, the exact *meaning* of every construct, or the *invariants* that make the optimized strategies observationally identical to a simple reference. This rule book fixes them. Its three guarantees are:

1. **Safety**: with the default engine (the CDA, Section 7.15) every search over a fixed pattern costs `O(len(target))` time and `O(m + n_div * k)` space independent of the target, for pattern size `m`, `n_div` divergent states and fork width `k`; nothing exponential is reachable without the explicit recurrent-memory matcher opt-in, and the opt-in is cost-limited (cost and memory budgets) (RGX-GEN-03, RGX-RMM-*).
2. **Determinism**: the reported spans and captures depend only on the pattern, flags, haystack and search start, never on the strategy, SIMD width, thread count, chunking, cache state, prefilter or hash seed (RGX-ASY-*, RGX-LAD-01).
3. **Equivalence**: every strategy of the ladder, every compiled form (forward, reverse, one-pass, divergent) and every chunk partition of a stream agrees with the **reference semantics** of Section 5, which is the prioritised thread simulation of RGX-PIK-* (RGX-SEM-01).

## 0.2 Status and precedence

- **RGX-GEN-01** (MUST) This document is normative for: the pattern language (Sections 2-4), match semantics (Section 5), static checks and limits (Section 6), pipeline invariants (Section 7), the regex state machines (Section 8), execution classes (Section 9) and the conformance suite (Section 10). An implementation, a library or another document that contradicts a rule MUST be corrected; the rule book is not edited to match an implementation. A rule that is intentionally relaxed MUST be recorded as an open question in Section 12 first.
- **RGX-GEN-02** (MUST) Precedence on conflict: (1) this rule book for pattern language, semantics, limits, pipeline invariants and regex state machines; (2) [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) for string-literal lexing (the layer that precedes the regex layer, Section 2.2) and for UTF-8 well-formedness; (3) [`state-machines.md`](../conventions/state-machines.md) for the `$stmac` forms; (4) [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) for codes and bands; (5) [`regex-parser-engine.md`](../engines/regex-parser-engine.md) for engine architecture and engine API (chapter 18); (6) [`std-regex-library.md`](../std/core/std-regex-library.md) for the library API surface. Where the rule book is silent, the engine document governs engine behaviour and the library document governs facade behaviour.
- **RGX-GEN-03** (MUST) Linear-time contract: a pattern that uses only constructs whose status is **FSA** (Section 4.9) and lies in the **linear class** (`k_static <= k_max`, RGX-CDA-11) MUST be matched with time **`O(len(target))` for a fixed pattern** (at most `len(target) * (c1 + m_nd + n_div * k)` word operations, RGX-CDA-06) and space `O(m + n_div * k)` words independent of the target and of the repetition bounds (RGX-CDA-07), for one search, and for the whole iteration family (`find_iter`, `find_all`, `replace_all`, `split`, `captures_all`) in the iteration classes `Bounded` and counter-free `Backward` (RGX-BMB-01, 02); every other iterating call has the budgeted guarantee of RGX-BMB-03, with the explicit constant `W <= max_work_per_byte = 65536` (RGX-BMB-07); such a match MUST NOT consult the cost or memory budget and MUST NOT be affected by `RecurrentMemory`. A pattern outside the linear class is rejected at compile time in `StrictLinear` mode (default) or runs under the budgets in `Budgeted` mode (RGX-CDA-11). Constructs of status **RM** are available only when the recurrent-memory matcher is enabled (`RegexFlags::RecurrentMemory` or `Engine::RecurrentMemory`) and their cost is bounded by `RegexOptions.cost_budget` and `memory_budget`, never by time. A construct of status **NS** is rejected at compile time. Diagnostic for an RM or NS construct under the default engine: `ERR_RE_UNSUPPORTED_FEATURE`; there is no silent fallback to a recurrent-memory run, and **no backtracking engine exists outside the FROZEN lane of Section 7.23 (the single scoped exception, RGX-FRZ-01)**.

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
| 3 | `RegexLimits.cost_budget` versus `RegexOptions.cost_budget`; `max_repeat`, `memory_budget` missing in `RegexLimits` | mapping table, fields added (RGX-LIM-12) | engine 18 |
| 4 | conditionals `(?(1)..)` and `\K` "yes in backtracker" (historical wording) (engine 16.2) versus "not provided" (library 15.3) | NOT SUPPORTED (RGX-SUP-12) | engine 16.2 |
| 5 | counted repetition "`<= 1000` unless expanded states stay below `10_000`" and "capped by 10_000 states" versus `max_repeat` 1000 and `size_limit` 10 MiB | superseded by the owner redesign: counted repetition is one counting state, bound up to `2^32 - 1`, no expansion (RGX-CNT-01, RGX-CNT-22) | engine 16.2, 18, 19 |
| 6 | DFA thrash "1 flush per 10 bytes" (engine) versus "1 clear per 10 KiB" (library) | `10` bytes per built state after at least `3` clears (RGX-DFA-17) | engine 17.1 and library 12.1 |
| 7 | `comemsz` named as the DFA cache cap and `recmemdep` as the backtracker depth limit (historical wording) | `dfa_size_limit` caps the DFA cache, `memory_budget` the recurrent-memory matcher stack; `comemsz`/`recmemdep` belong to the memo cache only (RGX-DIV-14) | engine 15.3 and library 15.2 |
| 8 | "boundary window of `persistancedepth` bytes" (unit confusion: `persistancedepth` counts non-failing targets) | window = required carry of RGX-ASY-09 | engine 17.2 |
| 9 | library 5 attributes the empty-match adjacency skip to "Python >= 3.7 / Rust"; Python reports the adjacent empty match | Rust rule only (RGX-SEM-07) | library 5 |
| 10 | `\U0001F600` / stray `A` in the escape row versus the Vetra scalar escape `\U{h..h}` | `\U{h..h}` (RGX-ESC-12) | library 2 |
| 11 | `(?P[y]...)` / `(?P[date]...)` in raw patterns (square-bracket generic conversion applied to regex syntax) | the regex spelling is `(?P<name>...)` (RGX-GRM-12) | library 5.3 and 14.1 |
| 12 | `AsyncRegexEngineFSM` written in a third `$stmac` spelling, no completion/cancel edge; `regex_automaton_fsm` without a compile-failure state; `regex_search_lifecycle_fsm` with no edge for compile failure, no-match completion or the next match | Form E rewrite and added edges (RGX-FSM-*) | engine 10, 14.6; library 10 |
| 13 | `required inner literal ... run reverse-DFA to the match start` | skip-ahead and absence test only; reverse DFA only from a known end (RGX-PRE-08) | library 11 |
| 14 | ReDoS interception degrades to PikeVM "always"; library says budget exhaustion is an error | hand-off only for regular programs (RGX-RMM-16) | engine 14.5, 15.3 |
| 15 | ladder lists the divergent D-FSA as rung 7 after the "always correct" PikeVM | lane form of the CDA, not a rung (RGX-LAD-02, RGX-CDA-22) | engine 17.1 |
| 16 | the lazy DFA as a general engine with clear/thrash cycles (state count `2^k` possible), the PikeVM with `O(m * slots)` thread memory, fork windows and tiers | redesign: counting divergent automaton with states proportional to the pattern, `O(len(target))` time and `O(m + n_div * k)` space; capped lazy DFA accelerator; oracle-only PikeVM; one-pass lock-step forks (Section 7.15) | engine 4, 5, 17, 26 |
| 17 | bounded backtracker with a step budget; repetition expanded into copies and bounded by 1000 | recurrent-memory matcher on the volatile recurrent memory with cost and memory budgets; counting states, bound `2^32 - 2` (Sections 7.10, 7.14) | engine 16.2, 17.1, 18; library 3, 12 |

---

# 1. NOTATION AND CONFORMANCE LANGUAGE

## 1.1 Conformance language

- **RGX-GEN-04** The words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT** and **MAY** (capitalised) have the meaning of RFC 2119. A rule without a modal word is a definition and is normative as a definition. "Implementation" means the engine, the library facade and any tool that parses or evaluates a Vetra pattern. A conforming implementation passes every vector of Section 10 in the mode named by the vector.
- **RGX-GEN-05** Each rule is one list item of the form `**RGX-<AREA>-<nn>** (modal) text. Diagnostic: <variant>.` The `Diagnostic:` clause names the public `RegexError` variant (Section 1.4) raised when the rule is violated by a pattern or by a call; rules of the pipeline and of the state machines name the invariant check or `StmacError` variant instead. A rule with no diagnostic is an invariant that is checked by tests (Section 10).
- **RGX-GEN-06** Positions are **byte offsets** into the haystack (or the pattern for diagnostics); spans are half-open `[start, end)`; in text mode every reported offset lies on a UTF-8 scalar boundary. "Position `p`" means the gap before byte `p`; a haystack of `n` bytes has `n + 1` positions.

## 1.2 Support status tags

| Tag | Meaning | Availability |
| :-- | :-- | :-- |
| **FSA** | SUPPORTED in the linear-time engines (lazy DFA, one-pass, PikeVM, divergent D-FSA, recurrent-memory matcher used as an accelerator) | always |
| **RM** | SUPPORTED only in the **recurrent-memory matcher** (RGX-RMM-*: memoisation table under a cost and memory budget; opt-in; the only route for back-references, look-around, atomic/possessive and Python conditionals) | `RegexFlags::RecurrentMemory` / `Engine::RecurrentMemory` |
| **NS** | NOT SUPPORTED | never; `ERR_RE_UNSUPPORTED_FEATURE` (or the syntax error stated in the rule) |

## 1.3 Diagnostic ordering

- **RGX-GEN-07** (MUST) A compile reports **one** error. Stages are applied in this order and, inside a stage, in left-to-right pattern order: (1) UTF-8 validity of the pattern; (2) lexical and syntax errors; (3) semantic static checks (group names and references, ranges, property names, flag conflicts); (4) feature gating (RM and NS constructs); (5) structural checks of RM constructs (bounded look-behind); (6) global limits (program size, group count). An error is reported at the earliest pattern offset at which it is detectable; two errors at the same offset are ordered by stage. Nesting and pattern-length limits (Section 6) are detected during the parse and are reported at the offending token. `compile_detailed` returns the same error with `RegexDiagnostic.offset`, `.length` and an ASCII `.message`.
- **RGX-GEN-08** (MUST) `RegexDiagnostic.offset` is the byte offset of the first byte of the **offending token**; for an unclosed construct it is the offset of the opening token (`(`, `[`, `(?#`, `\Q` excepted); for a repeated quantifier it is the second quantifier; for a duplicate group name it is the `(` of the second group; for an unknown flag letter it is that letter; for a limit that is crossed by expansion it is the offset of the construct whose expansion crossed it; for a global count limit it is the offset of the construct that exceeded it.

## 1.4 Diagnostics used by this document

Only existing registry members are used. The public error enum is `RegexError` (band `E14200..E14219`); engine-only conditions are `RegexEngineError` (band `E9290..E9299`) wrapped by `RegexError::from_engine`. "Engine" lists the engine counterpart.

| `RegexError` variant | Code | Engine counterpart | Used for (rule book) |
| :-- | :-: | :-- | :-- |
| `ERR_RE_PATTERN_SYNTAX_ERROR` | `E14200` | `ERR_RGX_PATTERN_SYNTAX` (`E9299`) | every lexical, syntactic and static semantic violation not named below; incompatible compiled blob |
| `ERR_RE_CONFLICTING_FLAGS` | `E14201` | none | `AsciiOnly` with `Unicode`; `Literal` with `Extended`; `LeftmostLongest` with `RecurrentMemory`; both POSIX flags |
| `ERR_RE_DFA_STATE_LIMIT_EXCEEDED` | `E14202` | lazy-DFA cache | `Engine::Dfa` forced and the cache cannot hold the working set |
| `ERR_RE_INVALID_CAPTURE_GROUP` | `E14203` | none | unknown group in a replacement template |
| `ERR_RE_MEMORY_BUDGET_EXCEEDED` | `E14204` | `ERR_RGX_MEMORY_BUDGET_EXCEEDED` (`E1-929000011`) | recurrent-memory matcher table + stack bytes above `memory_budget` |
| `ERR_RE_INVALID_UTF8_INPUT` | `E14205` | none | ill-formed pattern or haystack in text mode; offset inside a scalar |
| `ERR_RE_QUANTIFIER_OVERFLOW` | `E14206` | `ERR_RGX_QUANTIFIER_OVERFLOW` (`E1-929000010`) | counted bound above `max_repeat` or above `u32::MAX` |
| `ERR_RE_GREP_FILE_OR_MMAP_ERROR` | `E14207` | none | grep I/O (not used by the pattern rules) |
| `ERR_RE_UNSUPPORTED_FEATURE` | `E14208` | `ERR_RGX_UNSUPPORTED_FEATURE` (`E9290`) | RM or NS construct under the default engine |
| `ERR_RE_SIZE_LIMIT_EXCEEDED` | `E14209` | `ERR_RGX_SIZE_LIMIT` (`E9293`), `ERR_RGX_PREFILTER_BUILD` (`E9294`) | pattern length, compiled program size, group count, class items |
| `ERR_RE_NEST_LIMIT_EXCEEDED` | `E14210` | `ERR_RGX_NEST_LIMIT` (`E9292`) | nesting deeper than `nest_limit` |
| `ERR_RE_UNKNOWN_UNICODE_PROPERTY` | `E14211` | none | unknown `\p{..}` / `\P{..}` name |
| `ERR_RE_DUPLICATE_GROUP_NAME` | `E14212` | none | two groups with one name |
| `ERR_RE_COST_BUDGET_EXCEEDED` | `E14213` | `ERR_RGX_COST_BUDGET_EXCEEDED` (`E9291`) | recurrent-memory matcher budget exhausted |
| `ERR_RE_INVALID_TEMPLATE` | `E14214` | none | malformed replacement template |
| `ERR_RE_STREAM_WINDOW_OVERFLOW` | `E14215` | `ERR_RGX_STREAM_WINDOW_OVERFLOW` (`E9295`) | stream window exceeded in strict mode |
| `ERR_RE_SET_TOO_LARGE` | `E14216` | `ERR_RGX_SET_TOO_LARGE` (`E9296`) | pattern set too large |
| `ERR_RE_LOOKBEHIND_UNBOUNDED` | `E14217` | `ERR_RGX_LOOKBEHIND_UNBOUNDED` (`E9297`) | look-behind without a finite bound |
| `ERR_RE_CANCELLED` | `E14218` | `ERR_RGX_CANCELLED` (`E9298`) | cooperative cancellation |
| `ERR_RE_OUTPUT_LIMIT_EXCEEDED` | `E14219` | `ERR_RGX_OUTPUT_LIMIT_EXCEEDED` (`E1-929000013`) | `max_output_bytes`, `max_matches` or `max_template_expansion` exceeded (RGX-BMB-23); band `E14200..E14219` is now full |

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
| `\1`..`\9`, `\10`.. , `\k<name>`, `\k{name}` | back-reference | no | RM |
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
- **RGX-GRM-02** (MUST) Greedy, lazy and possessive quantifiers: `e*`, `e+`, `e?`, `e{m}`, `e{m,}`, `e{m,n}` are greedy (prefer more iterations); the same with the suffix `?` are lazy (prefer fewer); with the suffix `+` are possessive (RM only, Section 4.14). `e{m}?` and `e{m}+` are accepted and equivalent in span to `e{m}` (a fixed count has no choice), the suffix only fixes the parse priority and the possessive status. A suffix other than one `?` or `+` is a second quantifier (RGX-LEX-06).
- **RGX-GRM-03** (MUST) Bounded repetition: `0 <= m <= n`; `m` and `n` are at most `max_repeat` (default and maximum `4294967294`, Sections 6 and 7.14; bounds are written `{100000}` or `{100_000}`, RGX-CNT-05). A counted repetition is one counting state, never expanded (RGX-CNT-01). `e{0}` matches the empty string and keeps the groups of `e` (they are permanently unset); `e{0,0}` equals `e{0}`.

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
               | "(?>" , alternation , ")" ;                                   (* atomic, RM *)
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

- **RGX-GRM-13** (MUST) A back-reference matches the exact text last captured by the group, compared scalar by scalar, with simple case folding when the case flag is on at the reference. Status RM (RGX-SUP-08). Conditionals `(?(1)yes|no)`, recursion `(?R)`, `(?1)`, `\K`, branch reset `(?|..)`, callouts and `(*VERB)` have no grammar rule: they are rejected (NS, RGX-SUP-12).

## 4.7 POSIX front-ends

- **RGX-GRM-14** (MUST) `RegexFlags::PosixExtended` (ERE) and `RegexFlags::PosixBasic` (BRE) replace the lexer of Section 3 by the POSIX token set and produce the same AST; both imply `LeftmostLongest` (POSIX leftmost-longest overall), ASCII class semantics (no locale), no inline flag groups, no look-around, no lazy or possessive quantifiers, no `\d \w \s \b` shorthand, no `[=a=]` or `[.ch.]` bracket elements (`ERR_RE_PATTERN_SYNTAX_ERROR`; collating elements and equivalence classes are not provided). ERE: metacharacters `. [ ] ( ) * + ? { } | ^ $ \`; `^` and `$` are anchors everywhere; a back-reference is a syntax error; `\` + a metacharacter is that literal. BRE: `\( \) \{ \}` are the group and bound operators, `*` is a literal at the start of an expression or after `\(`, `^` is an anchor only at the start of the pattern or after `\(`, `$` only at the end or before `\)`, `\1`..`\9` are back-references (RM), `\+ \? \|` are not provided. With both flags set: `ERR_RE_CONFLICTING_FLAGS`. The `Multiline` flag has the `REG_NEWLINE` meaning: `.` and non-matching lists exclude `\n`, `^`/`$` match at line boundaries (PENDING R3-RGX-11 for GNU extensions).

## 4.8 Case, scope and flags in the grammar

Flag directives and flag groups carry no AST node; they resolve into per-node attributes during the parse (RGX-FLG-05).

## 4.9 Construct support matrix

Status: **FSA** = supported in the linear-time engines (guarantee of RGX-GEN-03); **RM** = supported in the recurrent-memory matcher only (opt-in, cost-limited); **NS** = not supported. The column "Engine doc" states agreement with [`regex-parser-engine.md`](../engines/regex-parser-engine.md) 16.2 after the reconciliation of Section 0.4.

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
| 15 | possessive quantifiers | `*+ ++ ?+ {m,n}+` | RM | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 16 | capturing, named, non-capturing groups | `(..) (?P<n>..) (?<n>..) (?'n'..) (?:..)` | FSA | `ERR_RE_DUPLICATE_GROUP_NAME` | agrees |
| 17 | flag directives and flag groups | `(?i) (?i:..) (?-s)` | FSA | `ERR_RE_CONFLICTING_FLAGS` | agrees |
| 18 | inline comment | `(?#..)` | FSA | - | added (was absent) |
| 19 | atomic group | `(?>..)` | RM | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 20 | back-references | `\1 \k<n> \k{n} (?P=n)` | RM | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 21 | look-ahead | `(?=..) (?!..)` | RM (single-token capture-free body: FSA assertion, RGX-BMB-17) | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 22 | look-behind (bounded) | `(?<=..) (?<!..)` | RM (single-token capture-free body: FSA assertion, RGX-BMB-17) | `ERR_RE_UNSUPPORTED_FEATURE`; unbounded: `ERR_RE_LOOKBEHIND_UNBOUNDED` | agrees |
| 23 | conditionals | `(?(1)a\|b)` | NS (default dialect); **RM** in `Dialect::PythonRe` (RGX-PYC-24) | `ERR_RE_UNSUPPORTED_FEATURE` (default dialect, or `RecurrentMemory` off) | corrected (was "partial RM") |
| 24 | keep-out `\K` | `\K` | NS | `ERR_RE_UNSUPPORTED_FEATURE` | corrected |
| 25 | recursion, subroutine calls | `(?R) (?1)` | NS | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 26 | verbs, callouts, branch reset | `(*SKIP) (?C) (?\|..)` | NS | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |
| 27 | named characters, octal, control escapes | `\N{..} \012 \cA \e` | NS | `ERR_RE_PATTERN_SYNTAX_ERROR` | agrees |
| 28 | UAX #29 word boundaries | `\b{wb}` | NS | `ERR_RE_PATTERN_SYNTAX_ERROR` | agrees |
| 29 | collating elements, equivalence classes | `[[.ch.]] [[=a=]]` | NS | `ERR_RE_PATTERN_SYNTAX_ERROR` | agrees |
| 30 | multi-pattern set | `PatternSet` / `RegexSet` | FSA | `ERR_RE_SET_TOO_LARGE` | agrees |
| 31 | POSIX BRE / ERE front-ends | `PosixBasic`, `PosixExtended` | FSA (BRE back-references RM) | `ERR_RE_UNSUPPORTED_FEATURE` | agrees |

- **RGX-SUP-01** (MUST) Each construct has exactly the status of the table above. A tool that reports "supported constructs" MUST derive its answer from the table.
- **RGX-SUP-02** (MUST) A compile that finds a RM construct while `RecurrentMemory` is not enabled MUST fail with `ERR_RE_UNSUPPORTED_FEATURE` at the construct, never run it and never enable the recurrent-memory matcher implicitly. `Engine::Auto` selects the recurrent-memory matcher for a RM construct **only** when the caller allowed it (`RegexFlags::RecurrentMemory`).
- **RGX-SUP-03** (MUST) NS constructs fail with `ERR_RE_UNSUPPORTED_FEATURE` if they are well-formed in another dialect (conditionals, `\K`, recursion, verbs, branch reset, callouts) and with `ERR_RE_PATTERN_SYNTAX_ERROR` if they are not well-formed in the Vetra grammar (`\N{..}`, octal, `\cX`, `\e`, `\uXXXX`, `\b{wb}`).
- **RGX-SUP-04** (MUST) Bounded look-behind: the body's maximum match length in bytes MUST be finite and at most `65535`; alternatives of different lengths are allowed (`(?<=a|bc)`); `*`, `+`, `{m,}` and unbounded repetition inside the body, and back-references inside the body, make it unbounded. Diagnostic: `ERR_RE_LOOKBEHIND_UNBOUNDED` (raised only when the recurrent-memory matcher is enabled; under the default engine the construct is `ERR_RE_UNSUPPORTED_FEATURE` first, RGX-GEN-07).
- **RGX-SUP-05** (MUST) Possessive quantifiers and atomic groups: the first successful match of the body, in priority order, is committed; the construct never gives characters back (`a++a` never matches).
- **RGX-SUP-06** (MUST) Look-around groups are zero-width; positive look-ahead and look-behind keep the captures they set; negative ones set none (RGX-CAP-08). Nesting is allowed up to `nest_limit`.
- **RGX-SUP-07** (MUST) A pattern is **regular** iff it contains no RM or NS construct. Only regular programs may be handed to the lazy DFA, the one-pass DFA, the PikeVM, the divergent D-FSA and the reverse DFA (RGX-LAD-03).
- **RGX-SUP-08** (MUST) Back-reference matching: an unset group fails the reference (not "matches empty"); a group that is still open (self reference) is unset; the comparison is case-folded when the flag is on at the reference.
- **RGX-SUP-09** (MUST) `\G` matches at the search start of the current internal search; in `find_at(text, p)` and `search(text, p)` that is `p`; in an iterator it is the position at which the current search began (the previous match end, or one scalar after an empty match). It is an anchor only in the sense of a position predicate and MUST be resolved by a look-around bit, never by a prefilter skip.
- **RGX-SUP-10** (MUST) `\X` consumes exactly one extended grapheme cluster; it never splits a cluster; the search start MUST be a scalar boundary; at the current position `\X` consumes the cluster obtained by applying the UAX #29 rules to the text **starting at that scalar** (clusters are not recomputed from the start of the haystack, so `\X` may start inside what a left-to-right segmentation of the whole text would call one cluster).
- **RGX-SUP-11** (MUST) Counted repetition of a group that contains a capture keeps one set of capture slots for all iterations (RGX-NFA-07, RGX-CNT-29).
- **RGX-SUP-12** (MUST) `(?(n)yes|no)`, `(?(<name>)..)`, `\K`, `(?R)`, `(?n)`, `(?&name)`, `(*VERB)`, `(?C)`, `(?|..)` are NOT SUPPORTED in the default dialect. Conditionals `(?(n)yes|no)` / `(?(name)yes|no)` are supported as **RM** constructs in `Dialect::PythonRe` only (RGX-PYC-24); enabling them in the default dialect and enabling `\K` anywhere remain open (PENDING R3-RGX-06, R3-RGX-22).

---

# 5. SEMANTICS

## 5.1 Match modes

- **RGX-SEM-01** (MUST) **Reference semantics.** The result of every operation is defined by the prioritised thread simulation of RGX-PIK-* applied to the program of RGX-NFA-*: among all matches that start at the leftmost possible position, the reported match is the one whose thread has the highest priority. This is the match that an equivalent depth-first backtracking engine with the same ordering would report first ("leftmost-first", Perl/PCRE2/Python/Java/Rust/RE2 default). Every other strategy MUST return exactly this span and exactly these captures (RGX-LAD-01).
- **RGX-SEM-02** (MUST) **Priority order.** Concatenation orders by the priority of its first differing component. Alternation `a|b` prefers `a` over `b`. A greedy quantifier prefers one more iteration over leaving the loop; a lazy quantifier prefers leaving. `e?` greedy prefers `e`; `e??` prefers empty. A counted repetition `e{m,n}` is the concatenation of `m` copies of `e` and `n - m` nested optional copies `(?:e(?:e(?:e)?)?)?` with the quantifier's greediness; `e{m,}` is `m` copies followed by `e*`. The `U` flag swaps greedy and lazy for `* + ? {}` quantifiers lexically (RGX-FLG-08); possessive quantifiers are not swapped. Forks of the divergent engine carry the priority vector of this rule (RGX-DIV-06).
- **RGX-SEM-03** (MUST) **Leftmost-longest** (`RegexFlags::LeftmostLongest`, POSIX): among matches that start at the leftmost position the reported match is the **longest**; greedy/lazy distinctions and alternation order do not change the reported span. When several parses give the longest span, group 0 is that span and the captures of the highest-priority parse of that span are reported provided they form a valid parse; the exact POSIX sub-expression rule is PENDING (R3-RGX-05) and only group 0 is guaranteed. `LeftmostLongest` with `RecurrentMemory` is `ERR_RE_CONFLICTING_FLAGS`.
- **RGX-SEM-04** (MUST) A match is a **parse**: a path through the program. `fullmatch` succeeds iff **some** parse spans the whole text (it is `search` of `\A(?:p)\z`, so `fullmatch("a|ab", "ab")` is `[0,2)`), and it reports the highest-priority such parse; `match_prefix` is `\A(?:p)` and reports the leftmost-first match anchored at offset `0`, not the longest prefix.
- **RGX-SEM-05** (MUST) **Search.** `search(text, p)` considers start positions `p, p+1, ...` (scalar boundaries in text mode) in increasing order and returns the first start with a match. Assertions see the whole text, including the bytes before `p` (`^`, `\A`, `\b`, look-behind use real context; only `\G` is relative to `p`). `find` returns span only (no capture bookkeeping); `shortest_match` returns the end offset of the **earliest-ending** match over all start positions at or after `p`, without resolving priority; it is not the end of the leftmost-first match and MUST NOT be used to derive spans.
- **RGX-SEM-06** (MUST) `is_match` is true iff some start position has a match; it equals `find(...) != None`.

## 5.2 Empty matches and iteration

- **RGX-SEM-07** (MUST) **Iteration algorithm** (default dialect; `find_iter`, `findall`, `finditer`, `split`, `sub`, stream matchers; the Python dialect iterates by RGX-PYC-07). Let `last_end` be `none`, `pos = 0`. Repeat: let `m = search(text, pos)`; if none, stop. If `m` is empty **and** `m.end == last_end`, **discard** it and set `pos = m.end + 1 scalar`; otherwise report `m`, set `last_end = m.end`, and set `pos = m.end` if `m` is non-empty, `pos = m.end + 1 scalar` if empty. Stop when `pos` exceeds the text length. Consequences: an empty match **adjacent to the end of the previous match is skipped** (Rust/RE2/Go behaviour); an empty match at the end of text is reported once unless adjacent; `x*` over `"abxd"` reports `[0,0) [1,1) [2,3) [4,4)` and not `[3,3)`. Python 3.7+ `re.finditer`, Java `Matcher.find`, Perl and PCRE report the adjacent empty match (`re.sub("x*", "-", "abxd")` is `-a-b--d-`; Vetra gives `-a-b-d-`); a migration MUST account for this (TV-G02, TV-S03).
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
| `RecurrentMemory` | - | enable the recurrent-memory matcher (RM constructs) | off |
| `NoCaptures` | - | skip capture bookkeeping | off |
| `Literal` | - | the pattern is a plain literal (no metacharacters) | off |
| `Bytes` | - | byte mode: haystack is `$buf[u8]`, atoms are bytes when Unicode is off | off |
| `PosixBasic`, `PosixExtended` | - | POSIX front-ends (RGX-GRM-14) | off |
| `InvertMatch`, `LineNumbers`, `CountOnly`, `MemoryMapped` | - | grep flags; not pattern flags; `(?v)` and friends are syntax errors | off |

Conflicts (`ERR_RE_CONFLICTING_FLAGS`): `AsciiOnly` with `Unicode`; `Literal` with `Extended`; `LeftmostLongest` with `RecurrentMemory`; `PosixBasic` with `PosixExtended`.

- **RGX-FLG-02** (MUST) `i` uses **simple** case folding only (CaseFolding.txt statuses `C` and `S`, one scalar to one scalar). Full folding (`ß` to `ss`) and locale or Turkic tailoring are not applied (R3-RGX-07). `(?i)k` matches U+212A KELVIN SIGN; `(?i)ß` matches U+1E9E; `(?i)i` does not match U+0130 and `(?i)ı` (U+0131) does not match `I`; `(?i)straße` does not match `STRASSE` (TV-E21 to TV-E26).
- **RGX-FLG-03** (MUST) Under ASCII semantics folding is restricted to `A-Z`/`a-z`.
- **RGX-FLG-04** (MUST) Case folding applies to literals, to classes (the class is closed under folding, then complemented, RGX-UNI-09), to POSIX classes and to `\p{..}` classes (`(?i)\p{Lu}` matches lower-case letters too) and to back-references (RM).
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

All limits are checked at **compile time** unless stated; a search never raises a limit error except the recurrent-memory matcher's cost and memory budgets (RGX-RMM-*), and cancellation. Defaults are those of `RegexOptions` (library 3) and `RegexLimits` (engine 18); the two structures are one set of knobs (RGX-LIM-12).

| Limit | Default | Knob | Error (public) | Engine counterpart | Rule |
| :-- | :-: | :-- | :-- | :-- | :-: |
| pattern source length | `1 MiB` (1 048 576 bytes) | constant | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-01 |
| group nesting depth | `250` | `nest_limit` | `ERR_RE_NEST_LIMIT_EXCEEDED` | `ERR_RGX_NEST_LIMIT` | LIM-02 |
| capture groups | `65 534` | constant | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-03 |
| repetition bound (policy knob; counting states do not expand) | `4294967294` | `max_repeat` | `ERR_RE_QUANTIFIER_OVERFLOW` | `ERR_RGX_QUANTIFIER_OVERFLOW` (overflow band, R3-RGX-01 resolved) | LIM-04, CNT-22 |
| compiled program size (NFA states, UTF-8 expansion; counted repetition is not expanded) | `10 MiB` | `size_limit` | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-05 |
| class items | `65 535` per class | constant | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_SIZE_LIMIT` | LIM-08 |
| look-behind length | `65 535` bytes | constant | `ERR_RE_LOOKBEHIND_UNBOUNDED` | `ERR_RGX_LOOKBEHIND_UNBOUNDED` | SUP-04 |
| lazy-DFA accelerator (capped) | `4 * m_cda + 8` states; tables `2 MiB` | `dfa_size_limit`, `dfa_state_cap` | none (permanently disabled, then CDA); `ERR_RE_DFA_STATE_LIMIT_EXCEEDED` only for `Engine::Dfa` | none | LIM-06, CDA-19 |
| fork width / divergent states / per-byte work | `k_hard = 65536` words; `max_div_states = 4096`; `W <= 65536` | `k_hard`, `max_div_states`, `max_work_per_byte` | `ERR_RE_SIZE_LIMIT_EXCEEDED` (`StrictLinear`) | `ERR_RGX_SIZE_LIMIT` | LIM-15, LIM-16, CDA-11 |
| recurrent-memory matcher cost | `10 000 000` units | `cost_budget` | `ERR_RE_COST_BUDGET_EXCEEDED` | `ERR_RGX_COST_BUDGET_EXCEEDED` | LIM-07 |
| recurrent-memory matcher memory (table + stack) | `64 MiB` | `memory_budget` | `ERR_RE_MEMORY_BUDGET_EXCEEDED` | `ERR_RGX_MEMORY_BUDGET_EXCEEDED` | LIM-07 |
| pattern set size | `4096` patterns, combined `size_limit` | `max_set_patterns` | `ERR_RE_SET_TOO_LARGE` | `ERR_RGX_SET_TOO_LARGE` | LIM-09 |
| stream window | `max_match_len` 64 KiB | `StreamMatcher.new` | `ERR_RE_STREAM_WINDOW_OVERFLOW` (strict) | `ERR_RGX_STREAM_WINDOW_OVERFLOW` | ASY-10 |
| prefilter table build | literal sets of RGX-PRE-04 | internal | `ERR_RE_SIZE_LIMIT_EXCEEDED` | `ERR_RGX_PREFILTER_BUILD` | PRE-06 |

- **RGX-LIM-01** (MUST) A pattern whose UTF-8 length exceeds `1 048 576` bytes is rejected before lexing. Diagnostic: `ERR_RE_SIZE_LIMIT_EXCEEDED`, offset `0`.
- **RGX-LIM-02** (MUST) **Nesting.** The depth of nested `(`..`)` groups of every kind **plus** the depth of nested classes `[..]` MUST be at most `nest_limit`; the `nest_limit + 1`-th opener is the error token (a pattern of `250` nested `(` and one atom is legal, one with `251` is `ERR_RE_NEST_LIMIT_EXCEEDED` at byte offset `250`). The parser MUST NOT use native recursion deeper than `nest_limit` (it uses an explicit stack or a depth counter), so a pattern can never overflow the native stack; every AST pass (simplification, analysis, NFA construction) is likewise iterative or bounded by `nest_limit`.
- **RGX-LIM-03** (MUST) More than `65 534` capturing groups: `ERR_RE_SIZE_LIMIT_EXCEEDED` at the opener of group `65 535`.
- **RGX-LIM-04** (MUST) A bound `m` or `n` of a counted repetition above `max_repeat` (default and maximum `4294967294` = `u32::MAX - 1`, RGX-CNT-22; a caller may lower it), or a bound that has more than ten digits, is `ERR_RE_QUANTIFIER_OVERFLOW` at the `{`. The limit is per bound and unconditional. `a{4294967294}` is legal, `a{4294967295}` (the unbounded sentinel) and `a{4294967296}` are not (TV-I31). Counted repetition is not expanded, so `max_repeat` is a policy knob and not an expansion guard. The engine band `E9290..E9299` has no member for this condition; the condition is therefore reported with the std-level variant only (PENDING R3-RGX-01).
- **RGX-LIM-05** (MUST) **Program size.** The size of a compiled program is `16 * (NFA instructions) + 8 * (sparse transition entries) + (literal and class tables)` bytes (an instruction counts `16` bytes, a sparse entry `8`). Counted repetition is **not** expanded: `e{m,n}` is one `CountLoop` instruction (RGX-CNT-15), so the size of `(a{1000}){1000}` equals that of `(a{2}){2}` and TV-I32 is accepted. A program larger than `size_limit` is rejected during construction, at the construct whose class, literal or alternation tables crossed the limit. Construction MUST stop as soon as the limit is crossed (it MUST NOT allocate the oversized program first).
- **RGX-LIM-06** (MUST) **DFA budget.** The lazy-DFA accelerator is capped at `dfa_state_cap = 4 * m_cda + 8` states and `dfa_size_limit` bytes of tables per program (RGX-CDA-19); exceeding either **permanently disables** the accelerator (no clear, no thrash cycle); this is never an error, except that `Engine::Dfa` forced with no fallback raises `ERR_RE_DFA_STATE_LIMIT_EXCEEDED`.
- **RGX-LIM-07** (MUST) **Recurrent-memory budgets.** Each instruction attempt and each memo cell is charged (RGX-RMM-09); when the cost would exceed `cost_budget` the search stops with `ERR_RE_COST_BUDGET_EXCEEDED` (no partial result). When table, interned data and stack bytes would exceed `memory_budget` the search stops with `ERR_RE_MEMORY_BUDGET_EXCEEDED`. When both trigger, the cost error wins. Details: RGX-RMM-09..13.
- **RGX-LIM-08** (MUST) A single class (nested classes included; items are counted **syntactically**, before set evaluation) with more than `65 535` items is `ERR_RE_SIZE_LIMIT_EXCEEDED` at the opening `[`; classes are otherwise charged to the program size through their UTF-8 automaton (RGX-UTF-*). A class with a huge number of scalars but few ranges (`\p{L}`, `[^a]`) is cheap by construction.
- **RGX-LIM-09** (MUST) `PatternSet::new` rejects more than `max_set_patterns` patterns and a combined program above `size_limit` with `ERR_RE_SET_TOO_LARGE`; each member pattern is validated individually first and reports its own error with the member index.
- **RGX-LIM-10** (MUST) **Static checks that are errors even if the pattern is never used:** syntax; unknown or duplicate group names; unresolved references; invalid ranges; flag conflicts; unknown properties; RM/NS constructs under the default engine; unbounded look-behind with the recurrent-memory matcher; limits above. **Checks that are never errors:** an empty class, a pattern that can never match (`a\bb`, `[a&&b]`), unreachable alternatives; implementations MAY surface them as lints.
- **RGX-LIM-11** (MUST) Limits are compile-time constants of the compiled program: a program compiled with one limit set MUST NOT be reinterpreted with another; `to_bytes`/`from_bytes` carry the limits that were in force and the layout version; a blob of another layout version is `ERR_RE_PATTERN_SYNTAX_ERROR` with message `"incompatible compiled form"` (library 5).
- **RGX-LIM-12** (MUST) One knob set. `RegexLimits` (engine) and `RegexOptions` (library) denote the same limits: `RegexLimits.size_limit = RegexOptions.size_limit`, `dfa_size_limit = dfa_size_limit`, `nest_limit = nest_limit`, `cost_budget = cost_budget`, `max_set_patterns` (library `PatternSet` argument); `RegexLimits` also carries `max_repeat` and `memory_budget`. A value of `0` for `cost_budget` or `memory_budget` means **unlimited** (RGX-RMM-10); a value of `0` for any other limit is a configuration error and the compile is rejected with `ERR_RE_SIZE_LIMIT_EXCEEDED` at offset `0`.
- **RGX-LIM-13** (MUST) Search-time guards: the recurrent-memory matcher in dense mode is used in dense mode (rung 5) only when `instructions <= 4096` and no counting state exceeds `dfa_counter_cap` (RGX-LAD-05, RGX-RMM-15); haystack offsets are `u64`; a haystack longer than `2^63 - 1` bytes is not representable and MUST be processed through streaming.
- **RGX-LIM-14** (MUST) Compile-time patterns (`regex_compile_const`, `Pattern.must_compile` in a `$const` initialiser) report every compile error of this section as a compile-time diagnostic whose message carries the `RegexError` variant name and offset; the registered code of that diagnostic is PENDING (R3-RGX-03).
- **RGX-LIM-15** (MUST) **Divergent-state limit.** A program with more than `max_div_states` (default `4096`) divergent states is `ERR_RE_SIZE_LIMIT_EXCEEDED` at the repetition that crosses the limit (RGX-CDA-08); the fork memory `n_div * k * 48` bytes MUST fit `memory_budget` at compile time (RGX-CDA-25).
- **RGX-LIM-16** (MUST) **Fork width.** `k_hard` (default `65 536` words or entries) bounds `k_static(S_j)` of every divergent state in `StrictLinear` mode (RGX-BMB-06; `k_max` = lane width 64); `max_work_per_byte` (default `65 536`) bounds `W` (RGX-BMB-07); exceeding either is `ERR_RE_SIZE_LIMIT_EXCEEDED` at the offending repetition; `max_repeat` is bounded only by the counter width (`4294967294`, RGX-CNT-22); `dfa_state_cap = 4 * m_cda + 8` (RGX-CDA-19); `capture_cap` (default `4`), `trace_leaf` (default `64`) (RGX-CDA-20).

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
   UTF-8 automata, byte classes ─┘        ├─▶ lazy DFA (fwd, rev), one-pass DFA, PikeVM, recurrent-memory matcher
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

- **RGX-AST-02** (MUST) **Invariants of every rewrite**: (a) the set of capture groups and their indices is unchanged (a group inside a removed sub-expression remains in the group table and is reported unset); (b) the priority order of threads is unchanged; (c) the span and the captured spans of every group on the winning path are unchanged; (d) the set of constructs of status RM/NS is unchanged (a rewrite never hides a RM construct from gating, and never introduces one); (e) assertions keep their positions relative to consumed text.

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
- **RGX-PRE-07** (MUST) **Verification context (retired text).** The per-candidate anchored verification of earlier revisions is **retired** (RGX-BMB-10, alias table 7.16.6): a prefilter is only a skip-ahead when `N` and `V` are empty and the scan resumes in the single pass of RGX-CDA-18; assertions, `\b`, look-behind and `\G` see the whole haystack because the scan itself reads it.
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
| RM-only: `Backref(i, fold, next)`, `LookStart/LookEnd(neg, dir, maxlen)`, `AtomicStart/AtomicEnd`, `PossessiveLoop` | | executed by the recurrent-memory matcher only |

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
- **RGX-NFA-07** (MUST) Counted repetition `e{m,n}` is **one counting state** `CountLoop` over a single copy of `e` (RGX-CNT-01..04, Section 7.14); `e{0}` is `Empty` with its groups registered. The *semantics* are those of the expansion `m` copies of `e` followed by `n - m` nested optionals `e(?:e(?:e)?)?` of the same greediness (the oracle of RGX-CNT-25), but nothing is expanded and the size is `O(1)` per repetition.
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
- **RGX-DFA-09** (MUST) The forward DFA reports only the **end** of the leftmost-first match; the **start** is found by the reverse DFA from that end (RGX-DFA-18) and the **captures** by the one-pass DFA, the recurrent-memory matcher or the PikeVM restricted to `[start, end]` (RGX-LAD-06).
- **RGX-DFA-10** (MUST) State accounting: each cached state is charged `stride * 4` bytes of table plus the size of its identity (ordered list, flags); the cache is `dfa_size_limit` bytes including the dead and the unknown sentinel states.
- **RGX-DFA-11** (MUST) Transitions are filled lazily; an unfilled entry is the sentinel `UNKNOWN`; filling is a pure function of RGX-DFA-07, so a search that races no other thread (the cache is per-thread, RGX-ASY-13) is deterministic.
- **RGX-DFA-12** (MUST) **Match kind.** A DFA is built for exactly one match kind: `LeftmostFirst` (truncation of RGX-DFA-02), `LeftmostLongest` (no truncation, last match recorded) or `All` (reverse DFA and set matching, no truncation, every match end observable); the kind is part of the cache identity (RGX-DFA-15) and a state of one kind is never reused for another.
- **RGX-DFA-13** (MUST) **Special states and the scan loop.** Three special states exist: `dead` (empty list), `quit` (RGX-DFA-06) and `unknown` (an unfilled transition); every transition table entry is a state id with a tag in its high bits (match, start, special). The scan loop reads one transition per byte class, checks the tag, and leaves the fast loop only on a tagged value; it performs no allocation; on `unknown` it fills the entry (RGX-DFA-07) and re-reads it.
- **RGX-DFA-14** (MUST) **Cache cap (replaces cache eviction).** The lazy DFA is a capped accelerator (RGX-CDA-19): when adding a state would exceed `dfa_state_cap = 4 * m_cda + 8` the accelerator is **permanently disabled for the program** (no cache clear, no re-enable) and the search continues on the CDA from the same position; `dfa_size_limit` bounds the table bytes of the accelerator and is subsumed by the state cap (`dfa_size_limit` remains the memory ceiling of the tables).
- **RGX-DFA-15** (MUST) The cache is created lazily per search thread and reused across searches of the same program (checked out of the lock-free pool, library 15.3); a cache MUST be reset (states discarded) if the program, the match kind or the byte-class map differs from the last use.
- **RGX-DFA-16** (MUST) Memory of the DFA is independent of haystack size: `O(dfa_size_limit)`.
- **RGX-DFA-17** (MUST) **No thrash cycle.** There is no clear/thrash cycle any more (the thresholds of R3-RGX-19 are retired): exceeding the state cap disables the accelerator for good (RGX-CDA-19, RGX-DFA-14). A give-up is not an error.
- **RGX-DFA-18** (MUST) **Reverse automaton for the start of a match.** Given the end `e` found by the forward DFA, the reverse DFA is run **backwards from `e`**, anchored at `e`, over `h[search_start .. e]`, with *all-matches* semantics (no leftmost-first truncation; it continues until the dead state or until `search_start` is reached) and records the **smallest** position `s` at which a match state is observed. Then `s` is the start of the leftmost-first match. *Proof sketch*: the forward DFA reports the end `e` of the leftmost-first match `[s*, e)`; if some `s < s*` had `[s, e) in L(pattern)` (with the same assertion context), a match would start at `s < s*`, contradicting leftmost; so the minimum `s` equals `s*`. Look-around bits of the reverse run use the real haystack bytes after `e` (the first reverse step sees the byte at `e`).
- **RGX-DFA-19** (MUST) **Minimization.** Minimization (Hopcroft partition refinement, `O(k n log n)`) is allowed only for **fully materialised** DFAs **that were built under the eager cap `8 * m_cda + 64` states / 8 MiB (RGX-BMB-11)**: those built eagerly for `PatternSet`, serialised programs (`to_bytes`) and `$comptime` programs. It MUST NOT be applied to a lazy DFA cache. The initial partition separates (a) match states by their set of pattern ids, (b) match-delayed from non-match, (c) the dead state, (d) states with different look-behind flags; refinement is by transition targets per byte class. A transition's label includes its match flag. Minimization MUST NOT be applied to the one-pass DFA unless the slot-update actions are part of the transition label, and MUST NOT merge states of the forward and the reverse DFA. The minimal DFA is unique up to renaming and MUST give identical results to the unminimized one (RGX-TST-04).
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
- **RGX-PIK-04** (MUST) **Copy-on-write slots (oracle only).** In the **oracle** (the PikeVM, RGX-CDA-21) slot tables are reference counted; a thread shares its parent's table until a `Save` must write, then the writer clones the table. This memory `O(m * slots)` is **not** part of the engine: the CDA recovers captures by the Trace scheme or the capped `Slots` scheme (RGX-CDA-20).
- **RGX-PIK-05** (MUST) **Visited rule / empty loops.** Because a state already in `current`'s sparse set blocks re-entry, a nullable loop revisits its split at the same position only once (the second visit is dropped); combined with RGX-NFA-06 this fixes the capture of nullable bodies and guarantees termination without a "progress check".
- **RGX-PIK-06** (MUST) **Unanchored search.** The start thread (the anchored entry) is added to `current` at every position `p`, **after** all existing threads (lowest priority), until a match has been recorded; once a match is recorded, no new start thread is added (leftmost). In unanchored mode with `LeftmostLongest`, threads that started later than the recorded match start are dropped.
- **RGX-PIK-07** (MUST) **Termination and cost.** The scan ends when the haystack is exhausted or when `current` is empty after a match was recorded. Cost `O(m * n)`; space `O(m)` per list. Every step is preemptible at chunk boundaries (RGX-ASY-04).
- **RGX-PIK-08** (MUST) The PikeVM is the **oracle**: for a regular program its result defines RGX-SEM-01; conformance tests compare every other strategy to it (RGX-TST-04).
- **RGX-PIK-09** (MUST) Byte-mode and text-mode programs both run on bytes; Unicode atoms are UTF-8 automata, so no decoding occurs in the loop; assertions needing the previous or next scalar (`\b`) decode at most `4` bytes around `p`.

## 7.10 Recurrent-memory matcher (RM)

The matcher for every construct of status **RM** (back-references, look-around beyond the FSA-expressible subset, atomic groups, possessive quantifiers and, in the Python dialect, conditionals). **There is no backtracking engine in Vetra outside the FROZEN lane of Section 7.23 (RGX-FRZ-01).** The former "bounded backtracker with a step budget" is replaced by a **lock-step, priority-ordered simulation whose live (divergent) states are kept in the volatile recurrent memory (VRM)** of Section 7.14: a short, precise memory that is **updated at every match step**, holds only the states that are alive at the current input position, and is bounded by an explicit **cost budget** and **memory budget**. Rule ids `RGX-BKT-nn` of earlier revisions are now `RGX-RMM-nn` (alias table at the end of this section).

> **PENDING CONVENTION (R3-RGX-21)**: the owner wording "recurrent memory" is realised as a **volatile, short, precise memory that is updated at each match step and holds the live divergent states** (the VRM, RGX-CNT-09). An earlier revision of this section read it as a memoisation table keyed by `(program position, input position, capture signature)`; the owner corrected that reading and the memo table no longer exists. Question for the owner: is the VRM of Section 7.14 also what the divergent engine's `recmemdep`/`comemsz` memory (RGX-DIV-14) is meant to become? Until decided, the two stay separate (DIV-14 caches class-run predicates only).

- **RGX-RMM-01** (MUST) **Definition.** The recurrent-memory matcher (RM) is the **CDA** (RGX-CDA-01) with an **enriched fork identity**: a live entry of the volatile recurrent memory is `(pc, counters, signature, verdicts)` instead of `pc` alone, where `counters` are the counter ranges of the enclosing counting states (RGX-CNT-10), `signature` is the capture signature of RGX-RMM-04 and `verdicts` are the pending look-around/atomic verdicts of RGX-RMM-07 and RGX-RMM-08. Entries are kept in **priority order**; an entry whose identity already exists is merged into the higher-priority one and flushed (RGX-CDA-FLUSH-03b, first writer wins). The CDA advances all live entries in lock-step over the input, so nothing is ever re-explored: **no backtracking exists anywhere outside the FROZEN lane (RGX-FRZ-01)**, there is **no memo table keyed by `(pc, position, signature)`**, and the work per input scalar is the number of live entries (RGX-CDA-23).
- **RGX-RMM-02** (MUST) **Priority.** The list order is the priority order of RGX-SEM-02; the first entry that reaches `Match` ends the search (leftmost-first, exactly as RGX-PIK-02); the result (span and captures) equals the reference semantics RGX-SEM-01 for every pattern and equals the result of the former backtracker (semantics are unchanged by the replacement).
- **RGX-RMM-03** (MUST) **What the VRM is and is not.** The VRM is (a) **volatile**: it is created empty at the start of every search call, lives only for that search (plus the resume state of a stream, RGX-RMM-18) and is never persisted, shared between searches, clones, haystacks or patterns; (b) **updated at each match step**: the step at input position `p` consumes the current list and produces the list for the next position, double-buffered; entries that fail, are dominated or are duplicates disappear at that step; (c) **short and precise**: it holds exactly the live entries, the counter sets are ranges (RGX-CNT-11), nothing is stored for positions already passed and nothing for positions not yet reached except the bounded pending entries of RGX-RMM-07. It is NOT a memo table of past sub-results.
- **RGX-RMM-04** (MUST) **Capture signature (back-references).** For a program with referenced groups `R` (the groups named by a back-reference `\\n`, `\k<n>`, `(?P=n)` or by a conditional `(?(n)..)`; compile-time fact `rm_ref_groups`, RGX-AST-04) the identity of an entry includes `sig`, the vector over `R` of the group's current span `(start, end)` or `unset` (plus the open start for a referenced group that is currently open). Groups outside `R` never influence whether an entry can succeed and are **not** part of the identity: entries that differ only in them are duplicates and the lower-priority one is dropped (the captures of the reported match come from the winning entry's slots). A back-reference instruction compares the haystack text of the referenced span with the text at the current position (random access to the haystack, or to the carry window in a stream). With `R` empty the signature is empty and RM degenerates to the plain PikeVM.
- **RGX-RMM-05** (MUST) **Bound on the VRM (regular and `rm_poly` programs).** For a program with `R` empty and no conditional (**`rm_poly`**) the live fork set holds at most `n_div * k` fork groups plus `m_nd` states (RGX-CDA-07), so RM is an exact `O(L * (m_nd + n_div * k))` engine even with look-around, atomic and possessive constructs.
- **RGX-RMM-06** (MUST) **Growth with back-references.** With `r = |R| >= 1` referenced groups the number of distinct identities at one position is at most `m * (1 + (n + 1)(n + 2) / 2)^r` (one span or `unset` per referenced group): polynomial of degree `2r` in `n` for fixed `r` and `m`, so the VRM of such a program may legitimately grow with the input and the **cost budget and the memory budget are normative**: a back-reference program is never unbounded in time or memory, but it may exhaust a budget on a long haystack. Typical programs touch few signatures (a short referenced group has few distinct spans alive), so the VRM stays tiny.
- **RGX-RMM-07** (MUST) **Atomic and possessive.** The body of `(?>..)` (and of a possessive quantifier, which is the atomic closure of the greedy loop) runs as a **sub-run** of the same VRM mechanism started at the construct's position; its **first success in priority order commits** (no alternative end of the body is ever used: the construct never gives characters back, RGX-SUP-05) and the parent entry resumes at the committed end as a **pending entry** `(resume_position, pc, ..)`; pending entries are ordinary entries parked in the list until the scan reaches their position, at most one per live atomic sub-run, so the number of pending entries is bounded by the number of live entries.
- **RGX-RMM-08** (MUST) **Look-around.** A look-ahead body runs as a sub-run started at the assertion position; its verdict (and, for a positive assertion, the captures it set) is attached to the parent entry as a `verdict` before the parent proceeds at the **same** position; a negative assertion fails the parent when the sub-run succeeds and discards its captures. A look-behind of bounded length `L` is evaluated, for a regular capture-free body, by a **forward companion recognizer** with a verdict bit per position (RGX-BMB-16: `O(W_body)` per byte, independent of `L`); otherwise its body runs as sub-runs anchored at `p - k` for `k` in `min_len..max_len` ascending and requires a match ending exactly at `p` (captures: RGX-CAP-08). A verdict is a function of `(assertion, position, signature)` and is held only while the scan is at that position; it is **volatile** and dropped when the position advances.
- **RGX-RMM-09** (MUST) **Cost units.** The **cost** of a search is `cost = work + W * created` where `work` counts one unit per **entry update** (one live entry advanced over one scalar, one assertion or barrier operation; a compressed counter range counts as ONE entry however many counter values it holds), `created` counts the entries newly allocated (not those merely advanced) and `W = rm_cell_weight = 4` (an allocation is charged as four work units). An entry occupies `48` bytes (`pc`, position, counter range `(lo, hi, dir, stride)`, signature reference, verdict bits, rank); signatures and verdict payloads are interned at `8` bytes per `u32` element; the sub-run stack is charged `32` bytes per frame. `memory_bytes` is the **live** footprint of entries, interned data and stack frames at the moment of the charge (the VRM is volatile and entries are flushed the instant they fail, RGX-CDA-FLUSH-01, so the footprint falls when forks die). **Credit:** a flush returns memory only; cost is never credited (RGX-CDA-FLUSH-06, RGX-BMB-18).
- **RGX-RMM-10** (MUST) **Budgets.** `cost_budget` (default `10 000 000` units per search, the number of the former step budget; scaled with the haystack and shared per job by RGX-BMB-14) and `memory_budget` (default `67 108 864` bytes = 64 MiB; it bounds the VRM and the sub-run stack, so the former `backtrack_depth` limit of `1024` frames is subsumed) are checked at every charge. When `cost` would exceed `cost_budget` the search ends with `ERR_RE_COST_BUDGET_EXCEEDED`; when `memory_bytes` would exceed `memory_budget` it ends with `ERR_RE_MEMORY_BUDGET_EXCEEDED`; if both would trigger at the same charge the cost error wins. `0` means **unlimited** (trusted patterns only; a `$release` lint `regex_unlimited_budget` warns). The diagnostic carries the search start, the position reached and the counters (`cost`, `memory_bytes`).
- **RGX-RMM-11** (MUST) **Deterministic exhaustion.** The charge sequence is a pure function of `(program, haystack, search start, flags, limits)`: the same entries are updated and created in the same order on every ISA, every platform, every clone count and every cache state, so exhaustion raises the **same error at the same `(cost, position)`**. An RM search is never split between clones (RGX-CLONE-30), never depends on the lazy-DFA cache, the divergent lane accelerator or `$spec_predict`/rate limiting. The only accelerator an RM program may use is the sound prefilter as a candidate filter (RGX-LAD-03); a prefilter skip changes which start positions are attempted, so **budget exhaustion is defined for the program as compiled (prefilter as chosen at compile time)**; RGX-ASY-16 applies to every search that completes (identical result with the prefilter on or off) but NOT to the exact exhaustion point.
- **RGX-RMM-12** (MUST) **No partial results.** On exhaustion the call returns the error and **no** span, no captures and no partial `find_iter` element; matches an iterator delivered **before** the failing search stay valid and the iterator then yields the error once and ends; `PatternSet` reports the error with the member index (RGX-RMM-19).
- **RGX-RMM-13** (MUST) **Update and discard rules (the only ways an entry disappears).** An entry is removed only when (a) it fails to consume the current scalar, (b) it is a duplicate of a higher-priority entry (RGX-RMM-01), (c) it is dominated by a higher-priority entry of the same identity whose future language contains its own (RGX-CNT-12), or (d) the search ends. All four are exact: none changes a result. There is no heuristic eviction and no "bounded cache": pressure is handled only by the budgets of RGX-RMM-10.
- **RGX-RMM-14** (MUST) **Tiering in `$vmem`.** The two entry buffers (current and next) live in `$vmem.$tier0_cache` while they fit `dfa_size_limit`, spill to `$vmem.$tier2_dram`; interned signatures and the sub-run stack live in `$vmem.$tier2_dram`; cold interned data MAY be demoted to `$vmem.$tier4_zram`; `$tier5_storage` is never used. Placement never changes cost or outcomes. The memory is **per search and per clone** (a clone owns its VRM; the table starts empty, so no copy-on-write is needed); freed memory is `secure_zero`ed when the haystack was marked secret.
- **RGX-RMM-15** (MUST) **Ladder interaction.** The VRM mechanism runs in two roles: (a) **rung 8** for every program with an RM construct while `RecurrentMemory` is enabled (RGX-SUP-02); (b) **rung 5, dense mode**, for a *regular* program with the empty signature and no counting state above `dfa_counter_cap`, `instructions <= 4096`: the live set is a bit vector over `pc` (bit-parallel simulation, `O(m / 64)` words per scalar), exact and unable to exhaust a budget: its cost is at most `5 * m * (n + 1)` units, so `cost_budget >= 5 * m * (n + 1)` makes exhaustion impossible (the `rm_cost_ceiling`).
- **RGX-RMM-16** (MUST) **ReDoS interception (regular programs only).** If a VRM run of a **regular** program (forced `Engine::RecurrentMemory`, or a rung-5 run whose cost reaches `cost_budget`) exhausts the cost budget, the engine MUST hand the same search to the **plain CDA** (RGX-CDA-01, no signature, linear time), which returns the same result; the hand-off is not an error. If the program contains an RM construct the hand-off is impossible and the result is the budget error. The hand-off is the transition `cost_threshold_tripped` of `AsyncRegexEngineFSM` (RGX-FSM-12, formerly `backtrack_threshold_tripped`).
- **RGX-RMM-17** (MUST) **ReDoS defence summary.** (1) the default engine (the CDA) is linear and never backtracks (only the FROZEN lane of Section 7.23 backtracks, under its own guards); (2) counted repetitions do not expand (RGX-CNT-15) and nested quantifiers do not multiply states (RGX-CNT-14, RGX-CNT-30); (3) the recurrent-memory matcher needs an explicit opt-in (`RegexFlags::RecurrentMemory`; PENDING R3-RGX-24: whether it should be on by default under the default budgets); (4) every search has a cost budget and a memory budget; (5) with an empty signature it is `O(m * n)`; (6) with referenced groups it is polynomial and budget-limited; (7) hand-off to the plain CDA for regular programs; (8) pattern limits (Section 6) bound `m`; (9) cancellation (RGX-ASY-04) bounds latency.
- **RGX-RMM-18** (MUST) **Streaming.** The VRM is naturally resumable: at a chunk end the matcher retains its live entries (the **resume state** of RGX-FSM-12), the interned signatures and the carry window; the next chunk continues the lock-step from them with **no rescan**. A match is **provisional while a live entry with higher priority than the match thread exists** (RGX-FSM-14) and, for back-references and look-ahead, while an entry consulted the end of the available data (flag `touched_eoi`); a back-reference program with unbounded `max_len` follows the cut rule of RGX-ASY-10. The cost counters accumulate across chunks of one search, so the exhaustion point of a stream is independent of the chunk partition (partition invariance, RGX-FSM-13, holds for RM streams, including the error).
- **RGX-RMM-19** (MUST) **`PatternSet` / `RegexSet`.** FSA members are matched by the combined DFA; each RM member runs the matcher separately per haystack with its own VRM and its own budgets; one member exhausting a budget fails the whole call with the member index in the diagnostic (RGX-LIM-09 style), and results of FSA members are not reported partially.
- **RGX-RMM-20** (MUST) **Parallel-safety.** An RM program is **never chunk-split** by the clone planner unless it is `rm_poly` and `cost_budget >= rm_cost_ceiling` for every sub-search (so that no chunk-local search can exhaust a budget that the sequential run would not); otherwise it runs whole-haystack on one clone and may only be parallelised **across haystacks** (RGX-CLONE-31). See Section 13.
- **RGX-RMM-21** (MUST) **Conditionals (Python dialect).** A conditional `(?(g)yes|no)` is an RM instruction whose identity includes group `g` in `R`; it costs one work unit like any branch; see Section 14 (RGX-PYC-24).
- **RGX-RMM-22** (MUST) **Static facts.** The compile stage computes `rm_ref_groups`, `rm_poly`, `rm_cost_ceiling = 5 * m` per haystack byte (the factor of RGX-RMM-15), `has_rm_construct`; `engine_in_use()` reports `RecurrentMemory` (rung 8) or `RecurrentMemoryDense` (rung 5).

### 7.10.1 Alias table (earlier names -> current names)

Earlier citations stay valid through this table; the old spelling is accepted as a deprecated alias wherever a name is parsed.

| Earlier name | Current name |
| :-- | :-- |
| `RGX-BKT-01` | `RGX-RMM-01` (definition) |
| `RGX-BKT-02` | `RGX-RMM-02` |
| `RGX-BKT-03` (visited bitset) | `RGX-RMM-05` (bound on the VRM) and `RGX-RMM-15` (dense mode) |
| `RGX-BKT-04` (atomic and possessive) | `RGX-RMM-07` |
| `RGX-BKT-05` (look-around) | `RGX-RMM-08` |
| `RGX-BKT-06` (budget) | `RGX-RMM-09`, `RGX-RMM-10`, `RGX-RMM-11` |
| `RGX-BKT-07` (never implicit) | `RGX-RMM-17` item (3), `RGX-SUP-02` |
| `RGX-BKT-08` (accelerator) | `RGX-RMM-15` |
| `RGX-BKT-09` (ReDoS interception) | `RGX-RMM-16` |
| `RGX-BKT-10` (defence summary) | `RGX-RMM-17` |
| status tag `BT`; mode `BT` in vectors | status tag `RM`; mode `RM` |
| `RegexFlags::Backtrack`, `Engine::Backtrack`, engine flag `BACKTRACK_BOUNDED` | `RegexFlags::RecurrentMemory`, `Engine::RecurrentMemory` (the old names are deprecated aliases) |
| `RegexOptions.backtrack_steps`, `RegexLimits.step_budget` | `cost_budget` |
| `RegexOptions.backtrack_depth` (default `1024`) | `memory_budget` (default 64 MiB; the VRM and the sub-run stack are charged against it) |
| `ERR_RE_STEP_BUDGET_EXCEEDED` (`E14213`), `ERR_RGX_STEP_BUDGET_EXCEEDED` (`E9291`) | `ERR_RE_COST_BUDGET_EXCEEDED` (`E14213`), `ERR_RGX_COST_BUDGET_EXCEEDED` (`E9291`); same codes |
| `ERR_RE_BACKREF_DEPTH_EXCEEDED` (`E14204`), ordinal `ERR_RE_005` | `ERR_RE_MEMORY_BUDGET_EXCEEDED` (`E14204`); same code (redefined: VRM, interned data and stack bytes) |
| ladder states `$state_rladder_backtrack_acc` / `_backtrack_bt` | `$state_rladder_rm_acc` / `$state_rladder_rm_full` |
| event `backtrack_threshold_tripped`, field `backtrack_count` | `cost_threshold_tripped`, `cost_units` |

## 7.11 Strategy ladder

- **RGX-LAD-01** (MUST) **Equivalence.** For one program, one haystack and one search start, every strategy (rung) that can answer returns the same value (span, captures, or error-free absence) as the PikeVM oracle; selection changes only cost.
- **RGX-LAD-02** (MUST) **Rungs** (cheapest correct first; an operation tries rungs in this order and a rung that declines or fails hands over to the next):

| Rung | Engine | Eligible when | Declines / fails when |
| :-: | :-- | :-- | :-- |
| 1 | literal / `memmem` / Teddy / Aho-Corasick | whole pattern is a literal or an alternation of at most 64 literals; no captures beyond group 0 | never fails |
| 2 | prefilter + verify | a sound prefix set or skip-ahead literal exists (RGX-PRE-05) | prefilter disabled by RGX-PRE-09; no sound set |
| 3 | one-pass automaton (capped, RGX-CDA-19) | anchored search, captures requested, program one-pass within the state cap | not one-pass or cap exceeded |
| 4 | capped lazy DFA forward + reverse CDA (optional accelerator, RGX-CDA-19) | regular program; span only, or span before captures | `Quit` (Unicode `\b`), the state cap of RGX-CDA-19 exceeded (accelerator permanently disabled), a counting state with bound above `dfa_counter_cap` (RGX-CNT-20), `Engine::Dfa` with no fallback |
| 5 | CDA dense mode (bit-parallel, RGX-RMM-15, RGX-CDA-22) | regular program, empty signature, no counting state above `dfa_counter_cap`, `instructions <= 4096` | program too large or counting state too wide |
| 6 | **CDA** (the default linear engine, RGX-CDA-22) | always for regular programs | never fails |
| 8 | recurrent-memory matcher (RM constructs) | the program has a RM construct and `RecurrentMemory` is on | `ERR_RE_COST_BUDGET_EXCEEDED`, `ERR_RE_MEMORY_BUDGET_EXCEEDED` |

  The **lane form of the CDA** (SIME/MIME fork groups, Section 7.12 and RGX-CDA-14) is the execution form of rungs 5 and 6, not a separate rung; its decline or failure falls back to the same rung's scalar loop. (The numbering `7` of the engine document's table is retired.) A program with a RM construct skips rungs 3-6 entirely (RGX-LAD-03).
- **RGX-LAD-03** (MUST) Only regular programs enter rungs 1-6 (RGX-SUP-07). A RM program goes to rung 8, optionally with rung 2 as an absence test or candidate filter if the prefilter is sound over its RM constructs (look-around bodies and back-references contribute nothing, RGX-PRE-02).
- **RGX-LAD-04** (MUST) A DFA `Quit` hands the **same search** (not a restart of the call) to rung 5 or 6; matches already determined are not recomputed.
- **RGX-LAD-05** (MUST) Per-operation preference: `is_match`, `find`, `shortest_match` use rungs 1, 2, 4, then 5/6; `search`/`captures` use rungs 3 (if one-pass and anchored), else 4 to find `[start, end)` then 3/5/6 on that span; `PatternSet` uses a multi-pattern DFA (rung 4) with per-pattern PikeVM only for spans; a forced `Engine` (`Dfa`, `Cda` (test alias `PikeVm`, the oracle), `OnePass`, `RecurrentMemory`) tries only that engine.
- **RGX-LAD-06** (MUST) Capture resolution runs on the span `[start, end]` already found: the one-pass DFA if anchored and one-pass, else the recurrent-memory matcher (rung 5), else the PikeVM; it is `O(m * (end - start))`.
- **RGX-LAD-07** (MUST) The decision (static part: eligibility of rungs 1-3 and 8, one-pass flag, prefilter set) is computed at compile time and cached in the program; the dynamic part (program size against the dense-mode bound, thrash, quit) is evaluated per search. `engine_in_use()` reports the rung that produced the last answer.
- **RGX-LAD-08** (MUST) A rung's failure never changes the answer of an earlier success; rungs are tried per search, and per-operation state (cache clear counters, cost and memory counters of the recurrent memory) is reset at the start of each search.

## 7.12 Divergent D-FSA (SIME / MIME)

This section constrains the engine of chapters 2-9 and 20 of [`regex-parser-engine.md`](../engines/regex-parser-engine.md).

- **RGX-DIV-01** (MUST) **`is_div` classification.** Every `Repeat` node whose `max > min` (or `max = infinity`) is `is_div = true`; every other node is `is_div = false` (a counted repetition with `min == max` is a fixed sequence). The flag is computed in the analysis stage (RGX-AST-04) and stored in the state record `$state_regex_node`.
- **RGX-DIV-02** (MUST) **Eligibility of the lane form.** The interval and bit-set fork forms of RGX-CDA-10 (the lane execution of engine chapter 4) apply to a divergent state whose body is a **single-token class** or of fixed width; other bodies use the list form (RGX-CDA-09 class C). The following text of this rule is kept for the single-token case: the fork/lane execution applies only when its body is a **single-token class** (one scalar class in text mode, one byte class in byte mode), because a fork is a *token count* `i` of the maximal run. Other divergent nodes (groups, alternations, nested quantifiers) are executed by the NFA-based rungs and keep `is_div` only for classification and telemetry (R3-RGX-15). Back-references, look-around, atomic and possessive nodes are never eligible.
- **RGX-DIV-03** (MUST) **Run and exits.** At a divergent state `s_j` with bounds `(min, max)` the greedy run is `n = min(maximal contiguous tokens in the class, max)`; if `n < min` the state fails immediately. The exits are the counters `c` in `[min, n]`, `k = n - min + 1` of them, held as **fork groups** of at most 64 counters (RGX-CDA-10) and advanced in **one pass** in lock-step (RGX-CDA-14). *Superseded text:* the former fork **windows** of `MAX_PARALLEL_LANES = 64` counts and `k = min(n - min + 1, 64)` are replaced by RGX-CDA-14/15 (alias table 7.15.7).
- **RGX-DIV-04** (MUST) **Lazy order.** For a lazy divergent state the exits are ordered **ascending** in the counter (fewest tokens first) and the rank order is reversed (RGX-CDA-14); there are no later windows or tiers (RGX-CDA-15). `U` swaps the roles lexically.
- **RGX-DIV-05** (MUST) **Coverage.** Every counter value in `[min, n]` is a live exit fork from the state transition until it is flushed (RGX-CDA-FLUSH-01) or the search ends; `MATCH_FAILED` is reachable from a divergent state only after **all** its forks have been flushed. There are no tiers: the former `ceil((n - min + 1) / k)` tier loop is replaced by the single pass of RGX-CDA-15.
- **RGX-DIV-06** (MUST) **Priority.** Every fork carries a rank in the total order of RGX-SEM-02: `(priority of this state's choice, priority of the downstream path)` compared lexicographically; nested divergent states concatenate their indices lexicographically; ranks are unique per fork (no ties).
- **RGX-DIV-07** (MUST) **Winner.** The winner is the **highest-priority fork that reaches `$state_accept`**; `argmax matched_count` (engine 9) coincides with it only for a single greedy divergent state. Early termination: when the highest-priority outstanding fork accepts, all lower-ranked forks and queued tier FSAs are cancelled; a fork may be cancelled only if a higher-ranked fork has already accepted or failed to a rank that dominates it.
- **RGX-DIV-08** (MUST) **Arbitration cell.** Proposals `(rank, end)` are packed `best = (rank << 40) | end` and published by a `fetch_min`-class compare-and-swap; `end` is relative to the window start and MUST fit `40` bits (a window is at most `2^40 - 1` bytes; larger scans split the window, RGX-ASY-07); `rank` MUST fit `24` bits (at most `2^24` ranked forks per window, otherwise the tier loop of RGX-DIV-05 provides the remainder); the cell is the single synchronous gate of a scan (RGX-ASY-02).
- **RGX-DIV-09** (MUST) **Captures** are written once, by the winner only, after arbitration (RGX-CAP-10); losing forks have private scratch.
- **RGX-DIV-10** (MUST) **Tail-subgraph fallback (retired).** The tier FSA and the tail-subgraph instances are replaced by the fork groups of RGX-CDA-15; the tail-subgraph descriptor of engine 3.3 is retained only as a documented alias of the fork slice of a divergent state.
- **RGX-DIV-11** (MUST) **Persistence (retired).** `persistancedepth` and the dealloc of the tail FSA no longer exist as behaviour (there is no tail FSA); the setting is accepted and ignored (`persistancedepth` is a no-op) and never affects results; the release of a divergent state's fork memory is governed by RGX-CDA-FLUSH-02.
- **RGX-DIV-12** (MUST) **Pipelining.** Reassigning a freed stage `s_i` to the next candidate target (engine chapter 6) MUST NOT change the result for any target: stages hold only the per-target cursor and the fork set; no stage shares mutable state with another.
- **RGX-DIV-13** (MUST) **Determinism of SIME and MIME.** Both models produce bit-identical results; only the computing agent of each fork differs. A fork's evaluation is a pure function of `(state record, token run, downstream program)`.
- **RGX-DIV-14** (MUST) **Memo cache (verified on every hit, RGX-BMB-25).** `memo_cache` (hash table) and `vector_store` (fingerprint lanes) are an optimization of the *class-run predicate* of one state: a hit means "this exact token run was verified to satisfy this state's class at this state". Rules: (a) the key contains the state id and the run **length**; (b) the value is a pure function of the run content, never of context (position, assertions, flags, downstream); (c) entries are invalidated whenever the program contains a back-reference or look-around and never cross a `CompiledRegex`; (d) the fingerprint is seeded per process; (e) `recmemdep` bounds the number of entries (LRU), `comemsz` bounds the bytes of the memo storage in `$vmem.$tier0_cache`; neither bounds the lazy-DFA cache (that is `dfa_size_limit`, RGX-LIM-06); (f) a hit MUST NOT change any result: in debug builds a `1/1024` sample of hits is re-verified and a mismatch is an internal fault; exactness of the 64-bit fingerprint for adversarial input is an open question (PENDING R3-RGX-09).
- **RGX-DIV-15** (MUST) **Scan windows (retired).** `ParallelRegexWorkerPool` windows duplicated the clone partitioning; Section 13 (`RGX-CLONE-*`) is the **only** partitioning scheme and the pool of engine chapter 11 is an alias of the clone `$worker_pool` (RGX-BMB-25, alias table 7.16.6). The window splitting of RGX-ASY-07 for scans above `2^40 - 1` bytes is unchanged and is realised by chunking.

## 7.13 Pattern sets

- **RGX-LAD-09** (MUST) `PatternSet` (eager automaton only under the cap of RGX-BMB-11, otherwise the multi-CDA; RM members at most `max_rm_members = 16` with one shared job budget, RGX-BMB-14) reports the **set of pattern ids that match somewhere** (ascending), not positions; membership of pattern `i` equals `Pattern::is_match` of member `i`; compilation fails for the whole set if any member fails (RGX-LIM-09); the combined DFA identifies a state by the set of NFA states of all members; minimization (RGX-DFA-19) may be applied to the eager form.

## 7.14 Counting divergent states and the volatile recurrent memory (VRM)

This section is the normative account of **counted repetition** and of the memory that makes it, and the RM constructs of Section 7.10, cheap. It replaces the earlier "expand `e{m,n}` into `n` copies" construction (RGX-NFA-07 as originally written) and every rule that was derived from it (the repetition bound of `1000`, the size charge of RGX-LIM-05). Rule ids `RGX-CNT-nn`.

> **PENDING CONVENTION (R3-RGX-26)**: syntax of large bounds. The owner wrote `a{100,000}` for "one hundred thousand". In regex syntax `{100,000}` reads as `min = 100, max = 0`. Interpretation adopted: counted bounds are written `{100000}` or with the Vetra numeric digit separator `{100_000}` (RGX-CNT-05), and `{m,n}` keeps the meaning `min,max`; `{100,000}` is therefore `min 100, max 0` and an error (`min > max`). Owner to confirm whether the comma form should be accepted as a thousands separator instead.

- **RGX-CNT-01** (MUST) **One state, not `n` copies.** A repetition node `Repeat(e, m, n, mode)` of any kind (`e{m,n}`, `e{m}`, `e{m,}`, `e?`, `e*`, `e+`) is lowered to **one** counting state `S_j` (instruction `CountLoop{body, m, n, mode, counter_slot}`) whose body is the single automaton of `e`; the program size is `O(|pattern|)` independent of `m` and `n` (RGX-CNT-15). `S_j` is a **divergent state** (`is_div = true`, RGX-DIV-01) whenever `n > m`; for `n == m` it is a *fixed* counting state (no divergence, the counter only gates the exit). Degenerate cases: `e{1}` is `e`; `e{0}` is `Empty` with its groups registered (RGX-GRM-03); `e{0,1}` and `e?` use a one-bit counter.
- **RGX-CNT-02** (MUST) **`catch_counter` in every divergent state.** The `$struct: $state_*` of **every divergent state** (`is_div = true`) MUST declare the field `catch_counter` (width `u32`; `$state_regex_node` of the engine has it, engine 3.1). A divergent state whose struct lacks it is rejected when the machine is built. Diagnostic: `ERR_STMAC_STATE_NOT_STRUCT` (`E4001`: the state is not a conforming `$struct: $state_*`). `catch_counter` holds the number of completed matches of the body in the current activation of `S_j`; it is `0` on entry, never exceeds `n` (RGX-CNT-03) and never overflows: a bound above `u32::MAX` is rejected at compile time (`ERR_RE_QUANTIFIER_OVERFLOW`, RGX-LIM-04); the unbounded `n` is the value `0xFFFFFFFF` and the counter **saturates** (RGX-CNT-04). Non-divergent states keep the field at `0` (it is part of the common node layout, not of their behaviour).
- **RGX-CNT-03** (MUST) **Counting semantics.** `S_j` increments `catch_counter` **once per completed match of the body** `e`. **No transition leaves `S_j`** (no exit to the continuation) **while `catch_counter < m`**. While `catch_counter < n` the state MAY run another iteration; at `catch_counter == n` it MUST exit. An exit with counter `c` is legal iff `m <= c <= n`. Captures inside `e` keep the last participating iteration (RGX-SUP-11, RGX-CAP-03).
- **RGX-CNT-04** (MUST) **`?`, `*`, `+` and `{m,}`.** `e?` is `{0,1}`; `e*` is `{0,inf}`; `e+` is `{1,inf}`; `e{m,}` is `{m,inf}`. For an unbounded upper bound no number is described, the counter has **no upper bound**: it **saturates at `m`** (the value `m` stands for "at least `m`"; for `*` and `?`-like `m = 0` the counter is not needed and stays `0`), because for `c >= m` the future of the state does not depend on `c` (capacity is unlimited). Hence an unbounded repetition needs at most `m + 1` distinct counter values and `*`/`+` need one.
- **RGX-CNT-05** (MUST) **Syntax of bounds.** A counted bound is `{n}`, `{m,n}`, `{m,}` or (default dialect only) `{,n}`-free (`{,n}` is a literal, RGX-LEX-06); each number is a decimal literal of at most 10 digits that MAY use the Vetra digit separator `_` between digits (`{100_000}`, `{1_000_000,2_000_000}`); a leading, trailing or doubled `_` is `ERR_RE_PATTERN_SYNTAX_ERROR` at the offending `_`; `{m,n}` keeps the meaning minimum `m`, maximum `n`, so `m > n` is `ERR_RE_PATTERN_SYNTAX_ERROR` at the `{`. The Python dialect does not accept `_` (RGX-PYC-18). See PENDING R3-RGX-26.
- **RGX-CNT-06** (MUST) **Greedy: consume first, diverge at the transition.** A greedy `S_j` consumes iterations of the body until it cannot continue or `catch_counter == n`. **The state transition out of `S_j` (the divergence) does not begin before that**: while the state is accumulating there is exactly one activation, never one thread per iteration count. For a single-token body the accumulation is the **run** of RGX-DIV-03 (`run = min(maximal contiguous tokens in the class, n)`) and costs one table step per token with no thread creation.
- **RGX-CNT-07** (MUST) **The `k` exits.** At the state transition the possible exits are the counter values `c` in `[m, reached]`, `k = reached - m + 1` of them (`reached` is the final counter), each exit being a **different continuation start position** (the position after `c` iterations). They become **`k` divergent continuation states** that replace backtracking: instead of trying the exits one after the other and re-reading input, all `k` continuations are evaluated as forks of the same step (lanes of the divergent engine, RGX-DIV-03..05, or lock-step threads of the VRM, RGX-CNT-09). The priority order of the continuations is **greedy: higher counter first** (`c = reached` down to `m`); `U`/lazy swaps it (RGX-FLG-08).
- **RGX-CNT-08** (MUST) **Lazy, possessive, atomic.** A **lazy** `S_j` exits as early as legal: the exits are ordered **ascending** (`c = m` first); the state iterates only when the continuation fails; the VRM run entry has `dir = asc`. A **possessive** quantifier and an **atomic** group collapse the `k` exits to **one** (the highest-priority exit, `c = reached` for a greedy body) and start **no divergence** (RGX-RMM-07). The leftmost-first priority of the `k` continuations among themselves and relative to the other threads is the list order of RGX-PIK-01 and RGX-SEM-02; the results equal those of the expansion semantics for every `m`, `n` small enough to expand (RGX-CNT-32).
- **RGX-CNT-09** (MUST) **Volatile recurrent memory (VRM).** The `k` divergent continuations, and in general **all live divergent states of a search**, are stored in the **VRM**: an ordered list of entries (RGX-CNT-10) that is **volatile** (exists only during the search), **updated at every match step** (a double-buffered list, as the PikeVM's `current`/`next`), **very short and precise** (only live entries; counter *ranges*, not one entry per counter value), and bounded by the cost and memory budget (RGX-RMM-10). It is the single structure used by the counting states and by the RM constructs (RGX-RMM-01).
- **RGX-CNT-10** (MUST) **Entry layout.** An entry is `$struct: $vrm_entry` with the fields `pc: u32`, `pos: u64` (position of the first exit or of the resume), `c_lo: u32`, `c_hi: u32` (the **counter range** `[c_lo, c_hi]`), `dir: u8` (`0` descending = greedy, `1` ascending = lazy), `stride: u8` (bytes per token when the body has a uniform UTF-8/byte width, else `0`), `run_end: u64` (end of the run for run entries), `sig: u32` (interned signature, RGX-RMM-04), `verdicts: u32` (bit set, RGX-RMM-08) and `rank: u32` (priority); an entry is 48 bytes. A nested counting state adds one `(c_lo, c_hi)` pair per enclosing counting state that is active at `pc` (RGX-CNT-14).
- **RGX-CNT-11** (MUST) **Run entries are O(1).** For a body that is a **single-token class** of uniform byte width `w` (ASCII classes, byte mode, classes whose scalars all have one UTF-8 length) the `k` exit positions form an **arithmetic progression**: exit `c` is at `pos0 + c * w`; the entry stores `(c_lo = m, c_hi = reached, pos = first exit position, stride = w)` = **`O(1)` words regardless of `k`**. For a single-token class with scalars of different byte widths the entry stores `(c_lo, c_hi, pos of the first exit, run_end)` and **derives the exit positions by scanning the run's scalar boundaries on demand** (forward or backward from `run_end`, at most `k` scalars, never stored). The unanchored start threads (RGX-NFA-08) are ordinary entries and join a run when their counters are consecutive (the start of a thread in the run is `pos - c * w`).
- **RGX-CNT-12** (MUST) **Variable-width bodies: ordered, compressed, dominance-pruned.** When the body has no uniform width or is itself ambiguous, the VRM keeps one **entry per distinct `(pc, position, counter value, signature)` identity in priority order** with three **exact** reductions: (a) **run-length compression**: a run of entries that are **adjacent in priority order**, have the same `(pc, position, signature)` and **consecutive counter values** is stored as one entry with a range (a lossless re-encoding of the list); (b) **dominance**: for counters `c_P <= c_Q`, both `>= m`, at the same `(pc, position, signature)`, the future language of `c_P` contains that of `c_Q` (more iterations remain possible), so if `P` has higher priority than `Q` then `Q` is dropped (a lower counter ahead in priority subsumes every higher counter behind it); for an unbounded `n` all counters `>= m` are identical (RGX-CNT-04) and the first writer wins; (c) **first writer wins** for identical identities (RGX-RMM-01). No reduction changes a result.
- **RGX-CNT-13** (MUST) **Exits are materialised at the transition.** Exit continuations are **not created while `S_j` accumulates**. For the lane accelerator (SIME/MIME) they are the `k` lanes of RGX-DIV-03 started once the run has ended (windowed by `MAX_PARALLEL_LANES = 64`, RGX-DIV-05). In the lock-step realisation (PikeVM/VRM) the continuation for exit `c` is added to the list **at the input position of that exit as the scan reaches it**, with lower priority than the loop thread (greedy) or higher (lazy), and continuations that reach the same `pc` with the same signature are merged by first-writer-wins, so at most `O(m)` continuation entries are alive at once, never `k`.
- **RGX-CNT-14** (MUST) **Nested repetition: states are syntax nodes.** The number of automaton states is the **number of syntax nodes** of the pattern, never a product of bounds: `(a{1000}){1000}` has two counting states. The counter of an **inner** counting state is **re-initialised to `0` at every iteration of the outer one**; an entry inside the inner body carries the pair `(c_outer, c_inner)` as **counter ranges** (RGX-CNT-10), never one entry per combination. For counter-deterministic patterns (each counter value is a function of the input position, e.g. `(a{1000}){1000}`) the entry count stays at `1` per `pc`; only genuinely ambiguous nested bodies keep several ranges (RGX-CNT-18).
- **RGX-CNT-15** (MUST) **No expansion; program size.** `CountLoop` is **one** instruction of 16 bytes plus one counter slot per counting state; the program size is independent of the bounds, `e{100000}` and `e{4294967295}` cost the same as `e{2}`. RGX-NFA-07 and RGX-LIM-05 are amended accordingly (the size of `(a{1000}){1000}` is that of `(a{2}){2}`).
- **RGX-CNT-16** (MUST) **Nullable bodies.** If `e` can match empty, an iteration that consumes nothing increments `catch_counter` **only while `catch_counter < m`** (so `(a*){3}` can match the empty string); once `catch_counter >= m` an empty iteration is not taken (the visited rule of RGX-PIK-05 and RGX-NFA-06 applies); results equal those of the expansion semantics (RGX-CNT-32).
- **RGX-CNT-17** (MUST) **Divergent fork descriptor.** `$state_div_fork.matched_count` is the counter value of the exit (`c`); `left_out_count` is `reached - c`. The fork descriptor keeps its fields (engine 3.2).
- **RGX-CNT-18** (MUST) **Bounds.** Superseded by the exact bounds of RGX-CDA-06 (time `O(L)`), RGX-CDA-07 (space `O(m_cda + n_div * k)`) and RGX-CDA-FLUSH-02 (live forks only), with the fork width `k` of RGX-CDA-09; the justification given there replaces the earlier "no explosion" argument. Nested-quantifier bombs have `k <= 2` (RGX-CDA-12).
- **RGX-CNT-19** (MUST) **Budgets and memory.** Entry updates and allocations are charged by RGX-RMM-09; a program whose live entries would exceed `memory_budget / 48` fails deterministically with `ERR_RE_MEMORY_BUDGET_EXCEEDED`, one whose work exceeds `cost_budget` with `ERR_RE_COST_BUDGET_EXCEEDED`; both are `rm`-independent: they apply to **every** program that has counting states with `A > 1` (regular programs fall back to the plain PikeVM, RGX-RMM-16, when the budget trips).
- **RGX-CNT-20** (MUST) **Lazy DFA interplay.** Counting states with a bound above `dfa_counter_cap` (default `255`; an unbounded `n` counts as `m`) disable the lazy-DFA accelerator at compile time; every other program may use it only under the hard cap of RGX-CDA-19 (`4 * m_cda + 8` states, permanent disable, no clear and no thrash). The disable is not an error.
- **RGX-CNT-21** (MUST) **Threads are forks.** There are no PikeVM threads with slot tables in the engine: a live non-divergent state is an entry of `N` and a live divergent state a set of forks in `V` (RGX-CDA-01, RGX-CDA-17); counters belong to the fork (RGX-CNT-10); the PikeVM of RGX-PIK-* is the **oracle** (RGX-CDA-21) and keeps its own `(pc, slots, counters)` threads for that purpose only.
- **RGX-CNT-22** (MUST) **Limits.** `max_repeat` is no longer an expansion or DoS guard (nothing is expanded). Its **default is `4 294 967 294`** (`u32::MAX - 1`, the maximum: `0xFFFFFFFF` is the sentinel of the unbounded `n`, exactly as `MAXREPEAT` in CPython, which accepts `x{4294967294}` and raises `OverflowError` for `x{4294967295}`); a bound above that value, or one that is not a decimal number of at most 10 digits, is `ERR_RE_QUANTIFIER_OVERFLOW` at the `{` (RGX-LIM-04). A caller MAY lower `max_repeat` (a policy knob, for instance `1000` to reject pathological user patterns); the knob never affects the matching of an accepted pattern. The cost of a counting state is bounded only by the counter width and by the budgets (RGX-CNT-19).
- **RGX-CNT-23** (MUST) **Counter transfer across chunk boundaries.** Per-search counters are never carried between searches, so the memoised-search clone model of RGX-CLONE-24 needs no transfer (each chunk-local search starts with fresh counters). Where a counter state must cross a boundary (a stream resume state, RGX-FSM-12; a speculative lane, RGX-CLONE-29) the transfer is the **affine map** `T(c) = clamp(c + delta)` or `reset` or `fail`, which is **closed under composition and associative**: a chunk lying wholly inside the run of a single-token body whose tokens all belong to the class contributes `delta = number of tokens` (one counter range shifted by `delta`, clipped to `[m, n]`), a chunk containing a non-member token contributes `fail` (or `reset` for the activation that restarts after it); counter *sets* compose by composing the maps range-wise. Hence a counter set crosses `p` chunks in `O(p)` composed maps (parallel prefix) and the result equals the sequential counter.
- **RGX-CNT-24** (MUST) **Python dialect.** In `Dialect::PythonRe` the largest finite repetition bound is `MAXREPEAT - 1 = 2^32 - 2` exactly as in CPython (natural: RGX-CNT-22); the earlier deviation "expansion beyond `size_limit`" (RGX-PYC-18) no longer exists.
- **RGX-CNT-25** (MUST) **Equivalence with expansion.** For every pattern whose counted bounds are small enough to expand (`n <= 64`), the results (spans, captures, order) of the counting construction equal those of the expansion `e{m,n}` = `m` copies followed by `n - m` nested optionals (the semantics of RGX-SEM-02); this is the test oracle of RGX-TST-26.
- **RGX-CNT-26** (MUST) **Worked bounds.** `a{100000}` on `"a" * 100000` is one counting state, one run entry `(c_lo = 100000, c_hi = 100000)`, `100000` table steps and no thread creation; `(a|b){5,100000}c` over `"ab" * 40000 + "c"` is one counting state with ambiguity width `A = 1` (alternation of single tokens is a class `[ab]`: the simplifier S-rules make it a single-token body, RGX-AST-*), `80001` steps; `(a{1000}){1000}` is two counting states and one entry per `pc`; `(a+)+$` over `"a" * N + "!"` is `A = 1` and `O(N)` steps.
- **RGX-CNT-27** (MUST) **Exit-failure sets.** When the continuation after `S_j` fails for the highest-priority exit and succeeds for a lower one, the matcher reports the highest-priority exit that **succeeds** (e.g. `a{2,5}b` over `"aaab"` exits at `c = 3`; `(?:a{2,5})a{2}b` over `"aaaaab"` tries exits `5, 4, 3` and succeeds with `c = 3`); the failing exits never leave a trace in the result. The VRM realises this without re-reading input because all continuations advance together.
- **RGX-CNT-28** (MUST) **Two divergent states in sequence.** Consecutive counting states `a{2,4}a{2,4}` produce continuation entries whose counter ranges are re-initialised at the second state; the number of live entries stays `O(P)` (RGX-CNT-18).
- **RGX-CNT-29** (MUST) **Capture slots.** A counted group keeps **one** set of capture slots for all iterations (RGX-SUP-11); with the VRM the slots belong to the entry and the last completed iteration wins; the slots of an entry that spans a counter range are those of its highest-priority member.
- **RGX-CNT-30** (MUST) **Nested quantifier bombs.** The ReDoS corpus (RGX-TST-21) is processed in `O(m * n)` units by construction: `(a+)+` is two counting states of `{1,inf}` with saturated counters, the inner run is one run entry, the outer entry is `A = 1`; no step re-reads input. The exponential time of backtrackers on these patterns has no counterpart here.
- **RGX-CNT-31** (MUST) **Static facts.** The analysis stage adds `counting_states` (count), `max_counter_bound` (largest finite bound), `unbounded_counting` (bool), `counter_deterministic` (bool: every counting state has a single-token body and its counter is a function of the position) and `ambiguity_width` (compile-time upper bound `A`) to the facts of RGX-AST-04; the ladder reads them (RGX-CNT-20).
- **RGX-CNT-32** (MUST) **Determinism.** The VRM is a pure function of `(program, haystack, search start, flags, limits)`; compression, dominance and first-writer-wins are exact; the same entries exist on every ISA and clone count (RGX-ASY-06, RGX-RMM-11).
- **RGX-CNT-33** (MUST) **Streams.** The VRM entries (with their counter ranges) are part of the resume state of RGX-FSM-12(a); memory stays `O(E + window)` regardless of stream length.
- **RGX-CNT-34** (MUST) **Diagnostics.** A counted bound above `u32::MAX`: `ERR_RE_QUANTIFIER_OVERFLOW`; `m > n`, malformed separator: `ERR_RE_PATTERN_SYNTAX_ERROR`; a divergent state without `catch_counter`: `ERR_STMAC_STATE_NOT_STRUCT`; budget exhaustion: `ERR_RE_COST_BUDGET_EXCEEDED`, `ERR_RE_MEMORY_BUDGET_EXCEEDED`.

## 7.15 The counting divergent automaton (CDA): the default engine core

This section is the normative statement of the **engine core** after the owner redesign: *the number of states is proportional to the pattern, the time to parse a target is `O(len(target))` and the space is `O(n(div_states) * k)` for `n(div_states)` divergent states that each advance `k` forks in parallel instead of backtracking*. It **unifies** Section 7.14 (counting states and the volatile recurrent memory), the recurrent-memory matcher of Section 7.10 and the divergent engine of Section 7.12, and **supersedes** the lazy DFA as a general engine, the PikeVM as an engine, and the fork windows and tiers of RGX-DIV-03..05. Rule ids `RGX-CDA-nn`; the alias table is Section 7.15.1.

> **PENDING CONVENTION (R3-RGX-31)**: the choice made for the lazy DFA (item (1) of the owner message): it is **kept only as an optional accelerator with a hard state cap proportional to the pattern** (RGX-CDA-19) rather than removed from the ladder. Justification: the cap makes the memory `O(m)` and the "no exponential states" promise literal, while the accelerator keeps the table-driven speed on the (very common) patterns whose subset automaton is small. Owner to confirm "capped accelerator" versus "removed".

> **PENDING CONVENTION (R3-RGX-32)**: `k_max` (default `64` fork groups, i.e. `4096` counters per divergent state, RGX-CDA-11) and the capture scheme of RGX-CDA-20 (default **Trace**, with the `Slots` alternative) are engineering choices pending owner confirmation.

### 7.15.1 Definition, states, forks

- **RGX-CDA-01** (MUST) **The CDA.** The **counting divergent automaton** is the engine core of every search over a regular program and, with the extended fork identity of RGX-RMM-01, over an RM program. It consists of the compiled program (one state per AST node, RGX-CDA-02), the **non-divergent state set** `N` (the live non-divergent states at the current input position, a set with priority order, first-writer-wins, `|N| <= m_nd`) and the **volatile recurrent memory** `V` (RGX-CNT-09): the live **forks** of all divergent states. It reads the input **once, left to right**, advancing `N` and `V` together one scalar (one byte in byte mode) at a time. It has **no backtracking, no subset construction on the default path, no per-count copies of a repetition body and no per-history states.**
- **RGX-CDA-02** (MUST) **States proportional to the pattern.** The program has **one state per AST node or instruction** and states in total `m_cda = m_nd + n_div`, exactly `m_cda <= 2 * |AST| + c0 + (the states of the distinct class automata)` (`c0` = the start/accept/anchor bookkeeping states; identical classes share one automaton, RGX-BMB-13) and at most `4 * leaves` of them live at one position (RGX-BMB-07). Each repetition `X{m,n}`, `X+`, `X*`, `X?` is **one** divergent state `S_j` (RGX-CNT-01); a class, a literal or a UTF-8 automaton contributes its fixed number of states (RGX-UTF-*); `m_nd` is the number of non-divergent states and `n_div` the number of divergent states of the program; both are known at compile time and `m_cda = m_nd + n_div`.
- **RGX-CDA-03** (MUST) **Divergent state struct.** The `$struct: $state_*` of every divergent state contains at least: `state_id: u32`, `is_div: bool`, `catch_counter: u32` (mandatory, RGX-CNT-02), `min_quantifier: u32`, `max_quantifier: u32` (`0xFFFFFFFF` = unbounded), `k_static: u32` (RGX-CDA-09), `fork_form: u8` (`0` interval, `1` bit set, `2` list, RGX-CDA-10), `mode: u8` (greedy, lazy, possessive), `fork_base: u32` (index of the state's slice of `V`) and `next_state_ids`. One struct per state (E4001, RGX-FSM-01). A state without `catch_counter` is `ERR_STMAC_STATE_NOT_STRUCT`.
- **RGX-CDA-04** (MUST) **Fork.** A **fork** of a divergent state is the tuple `(counter or counter set, offset, origin, rank, delta, sig, verdict)` (`origin` = the input offset of the start, RGX-BMB-04): the counter value (or a compressed range/bit set of counter values, RGX-CDA-10); the **input offset** of its exit (derived, not stored, for interval forks, RGX-CNT-11); its **priority rank** (a total-order key, RGX-DIV-06; the list order of `V`); the **minimal capture delta** (RGX-CDA-20); the interned **signature** (back-reference identity, RGX-RMM-04) and the look-around **verdict** bits (RGX-RMM-08). Only live forks exist; a fork dies when its continuation fails to consume the current scalar.

### 7.15.2 Time, space and what is a constant

- **RGX-CDA-05** (MUST) **One read per byte, bounded work.** For every input scalar the CDA performs exactly the operations of the table below. Let `m_nd` be the number of **live** non-divergent states, `n_div` the number of divergent states and `k` the **fork width**: the number of fork groups a divergent state holds (RGX-CDA-09); `k <= k_max`.

| Operation per input scalar | Cost (words touched) | Bound |
| :-- | :-: | :-- |
| decode the scalar / read the byte; map to its byte class (RGX-BCP-*) | `O(1)` | constant |
| advance each live non-divergent state over the class (sparse set, first writer wins) | `O(m_nd)` | `m_nd <= m_cda` |
| advance each divergent state's `catch_counter`/run (`k` forks in one lock-step vector step) | `O(n_div * k)` | `k <= k_max` |
| spawn exit forks at a state transition (RGX-CDA-14) | `O(k)` per transition, amortised into the previous line | `<= k_max` |
| arbitration of the accepting fork (rank compare, `fetch_min`) | `O(1)` | constant |
| prefilter skip when `N` and `V` are empty (RGX-CDA-18) | `O(1)` amortised per byte skipped (SIMD) | constant |
| capture bookkeeping on `Save` (RGX-CDA-20) | `O(1)` per `Save` | constant |

- **RGX-CDA-06** (MUST) **THEOREM (linear time, one search; the iteration family by RGX-BMB-01, the constant by RGX-BMB-07: `time <= L * W <= 65 536 * L`).** For a program with `m_cda` states, `n_div` divergent states, fork width `k` and `m_nd` live non-divergent states, a search over a target of `L` scalars performs at most `L * (c1 + m_nd + n_div * k)` word operations plus the capture phase of RGX-CDA-20 (`O(len(match) * (m_nd + n_div * k))` in both schemes, RGX-BMB-15). For a **fixed pattern** `m_nd`, `n_div`, `k` are constants, so the time is **`O(L)`**. *What is a constant:* `c1`, `m_nd`, `n_div`, `k`, `k_max`, the number of capture groups and the repetition **bounds** (a counter is one word, a bound of `4 294 967 294` costs the same as `2`) - **all of these depend only on the pattern**, never on the target; nothing depends on `L` except the linear factor. *Proof sketch:* each scalar is read once; `N` is a set over at most `m_nd` states updated once per scalar (as a Thompson simulation, first-writer-wins removes duplicates); every divergent state holds at most `k` fork groups and updates them with one lock-step step; nothing is ever re-read because exits are forks that advance together with the main scan (no backtracking); a fork that is not a fork of the current position is not stored.
- **RGX-CDA-07** (MUST) **THEOREM (space).** The engine memory is `O(m_cda + n_div * k)` words **independent of `L` and of the repetition bounds** (plus the haystack, the output list and the capture arrays `O(groups)`; the Trace scheme adds `O(sqrt(len(match)) * (m_nd + n_div * k))`, RGX-BMB-15). `V` holds at most `n_div * k` fork groups; `a{4000000000}` costs one counter; `(a{1000}){1000}` costs two. Memory is `$vmem.$tier0_cache` for `N` and `V` while they fit (`<= dfa_size_limit`), `$tier2_dram` beyond.
- **RGX-CDA-08** (MUST) **Divergent state count.** `n_div <= max_div_states` (default `4096`, a compile-time check, RGX-LIM-15); a program with more divergent states is `ERR_RE_SIZE_LIMIT_EXCEEDED` at the repetition that crosses the limit.

### 7.15.3 The fork width `k` and its static analysis

- **RGX-CDA-09** (MUST) **`k_static`.** For every divergent state `S_j` the compiler computes `k_static(S_j)`: an upper bound on the number of **simultaneously live distinct fork groups** `S_j` can hold at one input position. A **fork group** is up to 64 counter values of one `(pc, signature)` identity packed in one machine word (RGX-CDA-10), so `k_static` counts words, not counters. Analysis by body class (`m_b`, `n_b` = the bounds of `S_j`, `|e|` the number of states of the body):
  (A) **single-token body** (a class or literal, uniform or not): the live counters are the counters of the activations started at the recent positions; `k_static = ceil(span / 64)` with `span = min(n_b, window) - m_b + 1` where `window = n_b` for a finite `n_b` and `m_b + 1` for an unbounded one (counters `>= m_b` are identical, RGX-CNT-04); `k = 1` when the activations are consecutive (an interval, RGX-CDA-10) - the typical `a{100000}`, `a+`, `[ab]{5,100000}`;
  (B) **fixed-width multi-token body** (every match of `e` has the same length `w`): as (A) with tokens of width `w`;
  (C) **variable-width body**: the live identities are `(pc inside the body, counter class)`; `k_static = |e| * ceil((min(n_b, window) + 1) / 64)` (distinct `pc` per counter word); possessive and atomic states have `k_static = 1` (RGX-CDA-14).
  `k = max over S_j of k_static(S_j)` is the **fork width** of the program, recorded as a fact (`k_static` of RGX-CNT-31, now per state and as a program maximum).
- **RGX-CDA-10** (MUST) **Fork forms.** A divergent state stores its live counters in one of three forms, chosen at compile time from the body class and switched at run time without changing results: **interval** `(c_lo, c_hi, stride)` - `O(1)` words (single-token and fixed-width bodies whose live counters are consecutive: runs, `a{100000}`, `+`, `*`); **bit set** - `ceil(span / 64)` words, one bit per counter value in `[m_b, m_b + span)` relative to a base (single-token/fixed-width bodies whose live counters are ambiguous, for example the activations of `(a|b){20}` after the `a` of the bomb below; one lock-step shift advances all counters, so `k` fork groups = `k` machine words = one vector step of `k` lanes); **list** - explicit forks with ranks (variable-width bodies). Rank in the interval and bit-set forms is **derived from the counter** (greedy: higher counter first; lazy: ascending), so no rank is stored; list forks carry an explicit rank.
- **RGX-CDA-11** (MUST) **Lane width, `k_hard` and the modes.** `k_max` (default `64` lanes, `RegexOptions.k_max`, at most `1024`) is the **lane width of one vector step**. The **rejection threshold** is **`k_hard`** (default `65 536` words or entries, RGX-BMB-06). The **guarantee** of RGX-CDA-06/07 holds exactly for programs with `k_static(S_j) <= k_hard` for every `S_j` (**the linear class**, RGX-BMB-05 defines `k_static`). `RegexOptions.linear_mode` selects what happens otherwise: **`StrictLinear`** (default): compile-time `ERR_RE_SIZE_LIMIT_EXCEEDED` at the offending repetition (message `k_static <n> exceeds k_hard <k>`); **`Budgeted`**: the program compiles and runs with fork forms growing on demand **under `cost_budget` and `memory_budget`**, a search that would need more raises the deterministic budget error of RGX-RMM-10. **Never** silent exponential time or memory and **never** backtracking (RGX-CDA-24).
- **RGX-CDA-12** (MUST) **Examples inside the linear class.** `(a|b)*a(a|b){20}` (the `K`-th-from-the-end family): `(a|b)*` is one divergent state (single-token class, dense entry, interval form), `(a|b){20}` is one fixed counting state with **sparse** entry (it is entered only after an `a`): bit-set form, `span = 21`, `1` word; the program has **`m_cda = 7` states** where the lazy DFA needs `2^21`; `K = 5000` needs `79` words and is accepted (RGX-BMB-05, RGX-BMB-06), `K = 4 194 304` needs `65 536` words (the limit). `a{100000}` is dense (`k = 1`, interval); `(a|aa)+$`, `(a+)+$`, `(x+x+)+y`, `(.*a){20}`, `(a{1000}){1000}`, `(a|b){5,100000}c` are linear class members with `k <= 2` words.
- **RGX-CDA-13** (MUST) **Pattern families that hit the limit** (rejected in `StrictLinear`, budgeted in `Budgeted`): (1) sparse single-token bounds above `k_hard * 64 = 4 194 304` counters (`(a|b)*a(a|b){4194305}`, `(a|b)*a(a|b){4000000000}`); (2) **variable-width bodies with unbounded distinct live exits**: list-form `|e| * (n_b + 1) > k_hard`, e.g. `(?:a|ab|abc|abcd){10000}` (`8 * 10 001 > 65 536`), `(?:a|aa){40000}`, nested ambiguous variable-width repetitions with `|e| * n_b > k_hard`; (3) the sum condition: `sum of k_static * 8 B + list entries * 48 B <= memory_budget` and `W <= max_work_per_byte` (RGX-BMB-06, RGX-BMB-07). Every body that the former expansion accepted (`n <= 1000`, `|e| <= 65`) is accepted.

### 7.15.4 `k` parallel steps instead of backtracking

- **RGX-CDA-14** (MUST) **Lock-step forks at the state transition (frontier realisation normative, RGX-BMB-08).** A greedy divergent state consumes its run first (RGX-CNT-06); at the **state transition** its exits (counter values `c` in `[m_b, reached]`) become up to `k` forks that **advance in lock-step, one step per vector operation** (SIME: `k` lanes of one vector operation; MIME optional, RGX-DIV-13): each fork reads the haystack at **its own offset** (random access; an exit behind the end of the run re-reads only the bytes between its exit position and the frontier and never revisits a byte; forks that reach the same `(pc, offset, signature)` are merged, RGX-CDA-FLUSH-03b), each carries its priority rank (greedy: higher `c` first; **lazy**: ascending, the rank order reversed; **possessive/atomic: `k = 1`**, one fork, no divergence), a fork **dies** when its continuation fails on the scalar, and the **highest-priority fork that reaches an accepting state wins** (leftmost-first); when it wins all lower-ranked forks are cancelled (RGX-DIV-07). **Nested divergent states:** the inner state's counters re-initialise at every outer iteration (RGX-CNT-14); forks of nested states compose by **lexicographic rank** (RGX-DIV-06) and are stored as counter *ranges* of the pair, never as the product of copies.
- **RGX-CDA-15** (MUST) **One pass, no windows, no tiers.** The scheme replaces the fork **windows** of `MAX_PARALLEL_LANES = 64` counts, the `ceil((n - min + 1) / k)` **tiers** and the **tail-subgraph fallbacks** of RGX-DIV-03..05, RGX-DIV-10 and RGX-DIV-11: a tier re-scans the input and can be quadratic, whereas the CDA keeps all live exits of a state in its `k` fork groups of `V` and advances them with the main scan. `MAX_PARALLEL_LANES = 64` survives as the lane count of one vector step (one machine word of a bit-set form per lane group). Arbitration (RGX-DIV-06..09), determinism of SIME/MIME (RGX-DIV-13), memo predicates (RGX-DIV-14) and the scan windows of `ParallelRegexWorkerPool` (RGX-DIV-15) are unchanged.
- **RGX-CDA-16** (MUST) **Priority and winner.** The winner is the highest-priority fork that reaches `Match` (RGX-DIV-07, RGX-SEM-01); all strategies, including the oracle, return exactly this span (RGX-LAD-01); `LeftmostLongest` keeps all forks alive until the dead state and reports the longest end of the leftmost start.
- **RGX-CDA-17** (MUST) **Non-divergent states.** `N` is a sparse set with priority order exactly as the PikeVM thread list of RGX-PIK-01 **without per-thread slot tables** (RGX-CDA-20); first writer wins; `|N| <= m_nd`.
- **RGX-CDA-18** (MUST) **Unanchored search and skipping.** The unanchored start is one extra non-divergent state that re-enters `N` at every position until a match is recorded (lowest priority, RGX-NFA-08, RGX-PIK-06); when `N` and `V` are empty a sound prefilter (memmem, Teddy, Aho-Corasick, RGX-PRE-*) skips ahead in `O(1)` amortised per skipped byte.

### 7.15.5 The lazy DFA as a capped accelerator, one-pass and reverse programs

- **RGX-CDA-19** (MUST) **Capped lazy DFA (decision R3-RGX-31).** The lazy DFA (subset construction, RGX-DFA-*) is **not** a general engine. It remains only as an **optional accelerator** of the ladder with a **hard state cap proportional to the pattern**: `dfa_state_cap = 4 * m_cda + 8` states (the constant `c = 4` is fixed by this rule). When building a state would exceed the cap the accelerator is **permanently disabled for that program** (a one-way flag stored in the program; **no cache clear, no thrash cycle, no re-enable**, replacing RGX-DFA-14 and RGX-DFA-17), the search continues **from the same position** on the CDA with the state it has already determined (RGX-LAD-04), and **results are identical** (RGX-LAD-01). The memory of the accelerator is `O(m_cda * stride)` words, independent of the haystack and never exponential: the owner's bomb `(a|b)*a(a|b){20}` needs `2^21` subset states, exceeds the cap after `4 * 7 + 8 = 36` states and runs on the CDA. A counting state with a bound above `dfa_counter_cap` disables the accelerator at compile time (RGX-CNT-20). The **one-pass** analysis (RGX-ONE-01..04) obeys the same cap (it aborts as "not one-pass" when its states would exceed `dfa_state_cap`) and start recovery uses the **`origin` field** of the winning thread (RGX-BMB-04): there is **no reverse scan** in the default path (the reverse CDA/DFA of earlier text exists only inside the accelerator for `shortest_match` bounds, under the same cap). The accelerator produces no spans.
- **RGX-CDA-20** (MUST) **Captures within the space bound.** Default scheme **`Trace`**: the **checkpointed parent-pointer trace of RGX-BMB-15** (time `O(len(match) * W)`, space `O(sqrt(len(match)) * W + groups)`; supersedes the divide-and-conquer trace of earlier revisions, alias table 7.16.6). Phase A is the forward CDA with rank-only forks and `origin` tracking (it yields `[s, e)`); Phase C runs only when groups `>= 1` are requested. Alternative scheme **`Slots`** (`RegexOptions.capture_scheme`): each fork carries the capture delta of the groups **inside its divergent body** only (at most `capture_cap` words per fork, default `4`, a compile-time check: a body with more captured groups is `ERR_RE_SIZE_LIMIT_EXCEEDED` under `StrictLinear`), non-divergent states carry slots as in the oracle; space `O((m_nd + n_div * k) * capture_cap + m_nd * groups)`. The PikeVM thread-slot memory `O(m * slots)` (RGX-PIK-04) is **removed from the default path**.
- **RGX-CDA-21** (MUST) **The PikeVM is the oracle, not an engine.** The PikeVM of RGX-PIK-* remains the **reference implementation** of RGX-SEM-01 and the oracle of the conformance suite (RGX-TST-04, RGX-TST-07); it is **not** a rung of the ladder and is never used in production searches (it can be linked into test builds and debug entry points `find_pikevm`).

### 7.15.6 Ladder, limits, exactness, modes

- **RGX-CDA-22** (MUST) **Strategy ladder.** Rungs, cheapest correct first (the **FROZEN lane** `0F` of RGX-FRZ-17 precedes rung 1 for programs with `frozen = true` that are not pure literal alternations): **1** literal / `memmem` / Teddy / Aho-Corasick; **2** sound prefilter + verify; **3** one-pass automaton (capped optional accelerator, anchored searches with captures); **4** capped lazy DFA (optional accelerator, forward + reverse CDA for the start); **5** CDA **dense mode** (bit-parallel live set when `m_cda <= 4096`, `n_div = 0` or all divergent states in interval form, RGX-RMM-15); **6** **CDA** (the default linear engine); **8** CDA in **RM mode** for the non-regular constructs (RGX-RMM-01). Rungs 3 and 4 are skipped when disabled or capped out (RGX-CDA-19); rungs 1-6 are exact `O(L)` for the linear class; the PikeVM is outside the ladder (RGX-CDA-21). RGX-LAD-02..08 are amended accordingly (Section 7.11).
- **RGX-CDA-23** (MUST) **RM mode.** Back-references, look-around beyond the regular subset, conditionals, atomic and possessive constructs run in the **same fork mechanism** with the extra fork fields (`sig`, `verdict`, RGX-CDA-04) under `cost_budget` / `memory_budget` (RGX-RMM-09, RGX-RMM-10); there is **no memo table keyed by `(pc, position, signature)`** and **no backtracker**; the bound of RGX-RMM-06 applies (`n_div * k` is multiplied by the number of distinct signatures).
- **RGX-CDA-24** (MUST) **Never exponential, never backtracking (outside the FROZEN lane, RGX-FRZ-01).** For every program the CDA terminates after at most `L` steps of the bounded work of RGX-CDA-05 **or** with a deterministic compile-time diagnostic (`StrictLinear`) or a deterministic budget error (`Budgeted`, RM mode): never silent exponential time or memory, never a backtracking step.
- **RGX-CDA-25** (MUST) **Exactness statement.** In `StrictLinear` the guarantee `O(L)` time and `O(m_cda + n_div * k)` space holds **for every accepted pattern** and every target; accepted means `k_static <= k_hard`, `n_div <= max_div_states`, `n_div * k * 48 <= memory_budget`, `W <= max_work_per_byte` (RGX-BMB-06, RGX-BMB-07). Outside it the pattern is **rejected at compile time** (never mis-compiled). In `Budgeted` the results are the same as in `StrictLinear` whenever the search completes, and a search that would exceed a budget fails with the deterministic error; completed results never differ between modes.
- **RGX-CDA-26** (MUST) **Limits.** New and changed limits (RGX-LIM-*): `size_limit` (program bytes: `O(m_cda)`, counted repetition is not expanded), `k_max` (lane width, default `64`), `k_hard` (default `65 536`), `max_work_per_byte` (default `65 536`), `compile_work_budget`, `rescan_factor` (4), `cost_per_byte` (64), `max_rm_members` (16), `cache_bytes` (64 MiB), `max_output_bytes`, `max_template_expansion` (4096), `max_div_states` (default `4096`), `dfa_state_cap = 4 * m_cda + 8`, `dfa_counter_cap = 255`, `capture_cap = 4`, `trace_leaf = 64`, `cost_budget`, `memory_budget`, and `max_repeat` (bounded only by the counter width, `4294967294`). All are compile-time constants of the program (RGX-LIM-11).
- **RGX-CDA-27** (MUST) **Clone and chunk composition.** A clone owns its **own fork memory** `n_div * k` words (RGX-CLONE-06). Chunk-local searches (RGX-CLONE-25) start from fresh `N` and `V` and need no composition. **Speculative lane composition** (RGX-CLONE-29) composes **configurations** `(N, V)` of size `O(m_nd + n_div * k)`: it is allowed only when the program is in the linear class with `n_div * k <= lane_k_cap` (`16` fork groups in total) and `m_cda <= 256`, so that a lane configuration costs `O(m)` words per chunk start-state class; otherwise the program uses the memoised-search algorithm (RGX-CLONE-26) only, or degrades to one clone (RGX-CLONE-15). Counter parts of a configuration compose as affine maps (RGX-CNT-23); a bit-set fork is composed by shift-and-or.
- **RGX-CDA-28** (MUST) **Python dialect.** `Dialect::PythonRe` programs run on the same CDA core: the same states, forks, ladder, linear class, `StrictLinear`/`Budgeted` modes and budgets; the dialect differs only in the parser, the assertion and class definitions and the iteration algorithm (Section 14).
- **RGX-CDA-29** (MUST) **Complexity table (exact asymptotics).** For a fixed pattern in the linear class and a target of `L` scalars: **time** `O(L)` (`<= L * (c1 + m_nd + n_div * k)` word operations, RGX-CDA-06); **space** `O(m_cda + n_div * k)` words (RGX-CDA-07); **captures** extra `O(len(match))` time (`<= 2 * len(match) * W`) and `O(sqrt(len(match)) * W + groups)` space (Trace, RGX-BMB-15); **RM mode** `O(L * (m_nd + n_div * k) * sigs)` under budgets; **capped DFA accelerator** `O(L)` time, `O(m_cda * stride)` space; **compile** `O(|pattern|)` states and `O(|pattern| log |pattern|)` time (no expansion). Benchmarks (`$bench`, RGX-TST-23) report these shapes.
- **RGX-CDA-30** (MUST) **Statics.** The analysis stage records `m_nd`, `n_div`, `k_static(S_j)`, `k`, `fork_form(S_j)` and the linear-class flag in the program facts (RGX-AST-04, RGX-CNT-31); `engine_in_use()` reports `Cda`, `CdaDense`, `CdaRm`, `CappedDfa`, `OnePass` or `Literal`.

### 7.15.7 Alias table (earlier ids -> current ids)

| Earlier id | Status now | Replacement |
| :-- | :-- | :-- |
| `RGX-DFA-14` (clear the cache when full) | replaced | `RGX-CDA-19` (hard state cap, permanent disable, no clear) |
| `RGX-DFA-17` (thrash threshold: 3 clears, 10 bytes per state) | replaced | `RGX-CDA-19` (no thrash cycle exists) |
| `RGX-DFA-01..13, 15, 16, 18, 19, 20` | kept, apply to the **capped accelerator** only | `RGX-CDA-19` |
| `RGX-DIV-03`, `RGX-DIV-04`, `RGX-DIV-05` (run, window, tiers) | replaced | `RGX-CDA-14`, `RGX-CDA-15` (lock-step forks, one pass) |
| `RGX-DIV-10`, `RGX-DIV-11` (tail subgraph, persistence) | replaced | `RGX-CDA-15` (`persistancedepth` is a no-op) |
| `RGX-DIV-06..09`, `13..15` | kept | arbitration, priority, determinism, memo, scan windows |
| `RGX-PIK-01..03, 05..09` | kept as the **oracle** definition | `RGX-CDA-21` |
| `RGX-PIK-04` (copy-on-write slot tables, `O(m * slots)`) | removed from the default path | `RGX-CDA-20` (Trace / Slots) |
| `RGX-CNT-18` (bounds theorem), `RGX-CNT-20` (lazy DFA interplay), `RGX-CNT-21` (PikeVM threads) | replaced | `RGX-CDA-06`, `RGX-CDA-07`, `RGX-CDA-19`, `RGX-CDA-17` |
| ladder rungs 5 and 6 (accelerator, PikeVM) | redefined | `RGX-CDA-22` (rung 5 = CDA dense mode, rung 6 = CDA) |
| `$state_rladder_pikevm`, `LADDER_PIKEVM`, `sync_cda_fallback`, `engage_sync_cda` | renamed | `$state_rladder_cda`, `LADDER_CDA`, `sync_cda_fallback`, `engage_sync_cda` |

### 7.15.8 Immediate flush on fail

The forks of a divergent state are **flushed the instant they cannot continue**, so that compute and memory are spent only on forks that can still reach the accepting state. Rule ids `RGX-CDA-FLUSH-nn`.

- **RGX-CDA-FLUSH-01** (MUST) **Immediate flush on fail.** At the step on which a fork cannot take its next transition on its current input scalar (its continuation fails before the terminal/accepting state), the fork is **flushed at that very step**: its entry in the volatile recurrent memory `V` is **freed immediately**, its lane is **compacted away** (stream compaction of the lane vector, or reuse of its slot in the ring of free entries), and it is **never advanced again**. There is **no deferred sweep**: a dead fork never survives into the next step. A fork that fails on the first scalar of its continuation is flushed at its first step (it may be spawned and flushed in the same step; implementations SHOULD test the first scalar before allocating the entry, which is observably identical).
- **RGX-CDA-FLUSH-02** (MUST) **Cost consequence.** Per-input-scalar work is `O(live_forks + m_nd)` and memory is proportional to the number of **live** forks, with `live_forks <= n_div * k` (usually far fewer); the **high-water mark** of `V` is `<= n_div * k` fork groups (RGX-CDA-07). When **every** fork of a divergent state has been flushed the divergent state itself **dies**: its `catch_counter`, its fork words and its slice of `V` are released at once (`fork_base` returns to the free list). The complexity statements of RGX-CDA-05/06/07/29 are therefore refined to **time per byte `O(live forks + m_nd)`** and **space high-water `O(m + n_div * k)`**.
- **RGX-CDA-FLUSH-03** (MUST) **Related flushes (same rules, same step).** (a) **Lower priority than an accepted fork:** the instant a fork reaches an accepting state, every live fork of **lower priority** is flushed at that step (leftmost-first early termination; this is the cancellation of RGX-DIV-07 made immediate, and for `LeftmostLongest` nothing is flushed on accept except forks that cannot extend the span); (b) **dominated / identical future:** a fork whose future is **identical** to that of a live higher-priority fork - same state, same input offset, equal continuation (same `pc`, same counter class, RGX-CNT-12) and equal capture signature (RGX-RMM-04) - is **merged into it and flushed** at once (first writer wins, RGX-PIK-01); (c) **possessive and atomic** divergent states have `k = 1` (RGX-CDA-14): their single fork is flushed immediately when it fails, and a committed fork flushes its alternatives at the commit; (d) **greedy and lazy** forks follow (a) and (b) with ranks in the order of RGX-CDA-14; (e) forks that are **cancelled** (RGX-ASY-04) are flushed at the next safepoint.
- **RGX-CDA-FLUSH-04** (MUST) **Determinism and rank stability.** A flush decision is a **pure function of (program, haystack, input position, fork ranks)**: it is identical for every lane width (`16`/`32`/`64`/warp), platform, SIME or MIME model, clone count and chunk partition. **Ranks stay unique and are never renumbered by compaction**: compaction preserves the relative order of the surviving lanes (stable stream compaction) and every fork keeps the rank key it was spawned with (the lexicographic rank of RGX-DIV-06), so the priority order after any number of flushes is the order before them restricted to the survivors. **Flushing MUST NOT change any result**: the engine MUST equal a **no-flush oracle** (the same engine with flush disabled, a test-build switch like those of RGX-ASY-16) on every vector (RGX-TST-28).
- **RGX-CDA-FLUSH-05** (MUST) **Captures.** The capture delta of a flushed fork is **discarded with it** (the Trace scheme carries no deltas, the `Slots` scheme frees the fork's `capture_cap` words); a capture written by a fork that is later flushed never reaches the result.
- **RGX-CDA-FLUSH-06** (MUST) **RM constructs: charge and credit.** Under RGX-RMM-09 the cost is `cost = work + W * created`; a flush **returns memory only**: `memory_bytes` (live footprint) falls immediately; **cost is never credited** (monotone cost, RGX-BMB-18): the failed update was performed and every spawn was charged. `cost_budget` and the job budget (RGX-BMB-14) are compared with the monotone `cost` at every charge. Both quantities are functions of the deterministic sequence of spawns, updates and flushes, so exhaustion stays at the same `(cost, position)` for every lane width and clone count (RGX-RMM-11). Verdicts and interned signatures of a flushed fork are released when no live fork references them. *(The earlier text `cost_net = work + W * (created - flushed)` is retired, alias table 7.16.6.)*
- **RGX-CDA-FLUSH-07** (MUST) **Self-clone and chunk composition.** A flush is local to the clone that owns the fork. **A clone's flushed forks never cross a chunk boundary**: the state a clone hands to the coordinator or carries across a boundary (a memo entry is a finished search, RGX-CLONE-25; a speculative lane configuration, RGX-CLONE-29; a stream resume state) contains **live forks only**; composition of fork sets (RGX-CDA-27) therefore sees only survivors, and the result is identical whether or not the producer flushed (the flushed forks could never have contributed).
- **RGX-CDA-FLUSH-08** (MUST) **Streaming.** The carry state of `regex_stream_fsm` (RGX-FSM-12, RGX-CNT-33) holds **live forks only**; a fork flushed in chunk `j` is absent from the resume state of chunk `j+1`; partition invariance (RGX-FSM-13) holds with flush on and off.
- **RGX-CDA-FLUSH-09** (MUST) **Cancellation.** On cancellation (RGX-ASY-04, RGX-CLONE-50) all live forks are flushed at the next safepoint and `V` is released; a cancelled search leaves no fork, no counter and no signature behind.
- **RGX-CDA-FLUSH-10** (MUST) **Fork machine.** Each fork follows the machine `regex_fork_fsm` of Section 8.10: `spawned -> stepping -> flushed | accepted` (each state its own `$struct: $state_*`, E4001). `flushed` and `accepted` are terminal; a fork in `stepping` is advanced once per vector step; the transitions into `flushed` are exactly the flushes of FLUSH-01 and FLUSH-03.
- **RGX-CDA-FLUSH-11** (MUST) **Observability.** The engine maintains the counters `forks_spawned`, `forks_flushed_fail`, `forks_flushed_dominated`, `forks_flushed_lower_priority` and `forks_live_peak` per search; they satisfy `forks_spawned = forks_flushed_fail + forks_flushed_dominated + forks_flushed_lower_priority + forks_accepted + forks_cancelled` and `forks_live_peak <= n_div * k`; the library exposes them in `SearchStats` / `ParallelStats` (library 17.1). They are statistics, not results (they may be zero in builds that do not count).
- **RGX-CDA-FLUSH-12** (MUST) **Peak memory law.** For every search the flush-on high-water mark of `V` is **at most** the flush-off high-water mark, and equal to the maximum over input positions of the number of live forks; the flush-off engine (the oracle of FLUSH-04) keeps every spawned fork until the end of the search.
- **RGX-CDA-FLUSH-13** (MUST) **Trace table of the model family.** For a pattern `X{m,n}B` (a single-token class `X`, a literal `B`) the fork model is: the greedy run reaches `r = min(n, run length)`; the exits are the counters `c` in `[m, r]` (descending for greedy, ascending for lazy); fork `c` reads `B[t]` at offset `c + t` at step `t`; the **live count after step `t`** is the number of forks whose `B[0..t]` matched; the winner is the highest-priority survivor after the last step; the survivors of lower priority are flushed at the accept. Vectors TV-FL01..TV-FL23 give these traces (Section 10.15).
- **RGX-CDA-FLUSH-14** (MUST) **Statistics of the flush rules in the complexity table.** Time per byte `O(live forks + m_nd)`; space high-water `O(m + n_div * k)`; the extra work of a flush is `O(1)` per flushed fork (compaction is a prefix sum over the lane vector, `O(k)` per step amortised over the forks flushed in that step).

## 7.16 Structural bounds (fixes of the blow-up register)

This section closes or bounds every blow-up of the register of Section 15 with rules `RGX-BMB-nn`. It amends, and where they conflict it **overrides**, the rules it cites (RGX-GEN-03, RGX-CDA-06, 09, 11, 12, 13, 14, 19, 20, 25, RGX-PRE-07, RGX-DFA-19, RGX-LAD-09, RGX-DIV-14, 15, RGX-CLONE-25, 29, 35, 43, RGX-RMM-09, 10, RGX-CDA-FLUSH-06). The alias table is Section 7.16.1.

### 7.16.1 One search and the whole iteration family

- **RGX-BMB-01** (MUST) **Iteration closure (BOMB-08).** For every iterating API (`find_iter`, `find_all`, `captures_all`, `replace_all`, `sub`, `subn`, `split`, `finditer` of the facade, the Python-dialect `findall`/`finditer`/`sub`/`split`, and their `*_parallel` forms) the compile-time fact `iter_class` (RGX-AST-04) is exactly one of: **(a) `Bounded`**: `max_len < infinity`, **any** program (counted or not): each search overshoots its match end by at most `max_len + ctx_ahead` bytes, so the whole call takes at most `(L + 1) * W * (1 + max_len)` word operations: `O(L)` for a fixed pattern; **(b) `Backward`**: `max_len = infinity` **and** the program is **counter-free** and eligible by RGX-BMB-02: the backward all-matches mode, time `<= 2 * L * W`, no rescan; its `iter_mode` is `Backward` (eager) or, with `companion_lane` on and a non-empty overshoot-prone tail, `Assisted` (forward iteration plus the lazy companion reverse lane of Section 7.17, RGX-CRL-20); **(c) `Budgeted`**: every other program, that is `max_len = infinity` and (a counted repetition that is not counter-free, or an RM construct, or `\G`, or `\X`, or a side table above `memory_budget`), and every stream: forward iteration under the **rescan budget** of RGX-BMB-03. **Guarantees, exactly:** classes (a) and (b) get the whole-iteration guarantee `O(L * W)` (RGX-GEN-03, RGX-CDA-06 hold for the whole iteration family); class (c) gets the **budgeted guarantee**: at most `5 * L` scalar reads plus the work of the searches, or the deterministic `ERR_RE_COST_BUDGET_EXCEEDED`: never slow, never wrong. Examples: `a+b|a`, `(a|b)*c`, `x?y*z+` are `Backward`; `a{2,5}b|a` is `Bounded`; `(a{3})+b|a`, `a{2,}b|a`, `(a)\1+|a` are `Budgeted` (TV-EL01..TV-EL24).
- **RGX-BMB-02** (MUST) **Backward all-matches mode (no rescan), counter-free programs only (owner decision 2026-11-13, R3-RGX-50).** *Eligibility - the program is **counter-free**:* every repetition node is one of the forms `e?` (`{0,1}`), `e*` (`{0,}`), `e+` (`{1,}`), `e{0}`, `e{0,0}`, `e{1}`, `e{1,1}`; these are lowered to plain Thompson loops/choices (RGX-NFA-05, 06) and their `catch_counter` takes only the values `0` and `1` and **never gates a transition**. **Not eligible** (the program is class (c) when unbounded): any other counted repetition (`{2}`, `{m,n}` with `n >= 2` or `m >= 2`, `{m,}` with `m >= 2`), any state whose transition depends on a counter value, every RM construct (back-reference, atomic, possessive, conditional, look-around with a body of more than one token or with captures), `\G`, and `\X`; single-token capture-free look-around is an FSA assertion (RGX-BMB-17) and is eligible. There is **no counter lowering** in this mode (the text of earlier revisions that expanded counting states on the vector is withdrawn). *Definition:* let `M(s)` be the end of the highest-priority (under `LeftmostLongest`, the longest) successful path of the anchored program from position `s`, or undefined: `Search(p) = (s, M(s))` for the least `s >= p` with `M(s)` defined (RGX-CLONE-24). The mode computes `M(s)` for all `s` in **one right-to-left pass** that keeps, for the current position `p`, the vector `B_p[q]` over the states `q` of the program (`m_cda` words, no counters): `B_p[q]` is the end of the highest-priority successful path from `q` at `p`, or undefined. Recurrence: `Match` at `p` gives `p`; a consuming state gives `B_{p+1}[next]` when the scalar at `p` is in its class; `Split(a, b)` gives `B_p[a]` if defined else `B_p[b]` (lazy swaps the order; `LeftmostLongest` takes the maximum over the successful ends); assertions (`^ $ \A \z \b`, single-token look-around) are evaluated at `p` against the real text. *Epsilon cycles (provable simply for the counter-free case):* the only epsilon cycles of a counter-free program are loops over nullable bodies; the recurrence is evaluated at one position by a depth-first walk of the epsilon graph in priority order and a **back edge to a state already on the walk contributes `undefined`**. This loses nothing because a priority path that revisits the same `(state, position)` consumed nothing between the two visits, and the PikeVM never keeps such a path (RGX-PIK-05, the visited rule: the second visit is dropped), so the highest-priority path is simple in `(state, position)` and the walk finds it; `M` therefore equals the PikeVM result, which defines RGX-SEM-01. `M(s) = B_s[start]`. The Python dialect needs the second vector `B^{ne}_p` (paths that consume at least one scalar before `Match`) for `must_advance` (RGX-PYC-07): `M_adv(s) = B^{ne}_s[start]`. The iteration of RGX-SEM-07 (or RGX-PYC-07) reads `M` left to right with a moving pointer, so **the rescan of the overshoot never happens**; empty-match adjacency (`last_end`) and `must_advance` are applied by the unchanged iteration loop. *Space:* the pass runs in **blocks** of `B = max(65 536, ceil(sqrt(L * m_cda)))` positions (rounded up to 4096) with a checkpoint vector at every block boundary and recomputes a block once when the iteration reaches it: side table `O(B)` words, checkpoints `O((L / B) * m_cda) = O(sqrt(L * m_cda))` words, **time `<= 2 * L * W`**; if `2 * (B + (L / B) * m_cda) * 8` bytes exceed `memory_budget` the call is class (c). Streams cannot use this mode (they run forward, RGX-BMB-03). The lazy, tail-only variant of this mode is the companion reverse lane (RGX-CRL-01..22). Nothing unproved remains in this rule (R3-RGX-50 is decided, R3-RGX-45 amended).
- **RGX-BMB-03** (MUST) **Rescan budget (class (c)): every program that is not `Bounded` or counter-free-`Backward`, and every stream.** Forward iteration counts the bytes read again after the end of a reported match (`rescanned`); the budget is `rescan_budget = 4 * L + 4096` bytes **per API call** (`RegexOptions.rescan_factor`, default 4); exceeding it raises the deterministic `ERR_RE_COST_BUDGET_EXCEEDED` (offset = the position of the search that crossed it) after the matches that precede it; `Budgeted` mode and streams use it too. Total time of a class-(c) call is therefore at most `5 * L` scalar reads plus the work of the searches: **`BOUNDED-BY-BUDGET`**, worst case `O(L * (m_nd + n_div * k))` or the deterministic error. The count is a function of `(program, haystack)` only (RGX-CDA-24).
- **RGX-BMB-04** (MUST) **Start by origin; no reverse scan (BOMB-31).** Every thread of `N` and every fork carries `origin: u64`, the input offset of its start (interval forks derive it: `pos - c * w`); first-writer-wins keeps the earlier origin, which is the leftmost start. The start of a match is `origin` of the winning thread. The **reverse CDA of RGX-CDA-19 and RGX-CLONE-32 is removed from the default path** and the capped DFA accelerator is used only for `is_match`, `shortest_match` and skip-ahead (never to produce a span), so no scan ever goes back past a match start and RGX-DFA-18 applies only inside the accelerator for `shortest_match` bounds. Captures are recovered by the trace of RGX-BMB-15.

### 7.16.2 Fork width, per-byte work and the static acceptance rule

- **RGX-BMB-05** (MUST) **`k_static` for counting states (BOMB-01, R3-RGX-34).** For a counting state `S_j` with single-token or fixed-width body and bounds `(m_b, n_b)` the **entry class** is computed at compile time: **dense** - the pattern start is the unanchored start and the only elements before `S_j` are empty-width and assertion-free (group openers, flag directives): activations start at every position and the live counters of one position are **one interval** (`a{100000}`, `[ab]{5,100000}c`, `x*a{1000}` is not dense); **once** - the only way into `S_j` is through `\A` or `\z`-free start-of-text (`\Aa{100000}`): at most one activation, `k_static = 1`; **sparse** - every other entry (an assertion, a literal or a loop before `S_j`): the live counters are an arbitrary subset of `[m_b, min(n_b, window)]`. Then `k_static(S_j) = 1` for **dense** and **once** (interval form, `O(1)` words and `O(1)` time per byte) and `k_static(S_j) = ceil((min(n_b, window) - m_b + 1) / 64)` **words** for **sparse** (bit-set form; `window = m_b + 1` when `n_b` is unbounded). For variable-width bodies (list form) `k_static = |e| * min(n_b + 1, window)` entries. `a{100000}` is dense (`k = 1`), `\b\w{5,100000}` is sparse (`1563` words), `(a|b)*a(a|b){20}` is sparse (`1` word), `(?:a|ab|abc|abcd){1000}` is list form (`8008` entries).
- **RGX-BMB-06** (MUST) **Acceptance in `StrictLinear` (threshold now adaptive, RGX-AK-03).** The fixed `k_hard = 65 536` of earlier text is **replaced** by the compile-time function of RGX-AK-03: the program is accepted iff the affordability ratio `rho = 1` (the fork memory `sum_j(e_j * k_static_j)` fits `M_fork = memory_budget - M_aux`, the per-byte work `sum_j(k_static_j)` fits `W_fork = w_cap - (c1 + 4 * leaves)`) and every `k_static_j <= K_ABS = 2^20`; otherwise `ERR_RE_SIZE_LIMIT_EXCEEDED` at the offending repetition (message `k_static <n> exceeds affordable <m> under memory_budget <M>, work budget <W>, target class <L>`). `k_hard` is a deprecated alias of `K_ABS` (RGX-AK-17); `k_max` is the lane width; `k_static` is defined by RGX-BMB-05. With the defaults (`memory_budget = 64 MiB`, `target_size = 2^32`) every body that the former expansion accepted (`n <= 1000`, `|e| <= 65`) and every sparse bound up to about `4 194 304` counters is accepted.
- **RGX-BMB-07** (MUST) **Per-byte work ceiling (adaptive, RGX-AW-01, RGX-AK-05).** The compiler computes the proven per-byte work bound `W = c1 + 4 * leaves + sum_j(k_cap_j)` and accepts iff `W <= w_cap = floor(work_budget_units / target_size)` (default `65 536`: the earlier constant `max_work_per_byte`, now an alias, RGX-AW-05); a larger declared work budget or a smaller declared target class raises `w_cap`; otherwise `ERR_RE_SIZE_LIMIT_EXCEEDED` (`StrictLinear`) or the per-search work budget of RGX-AW-03 (`Budgeted`). `leaves` counts AST leaf positions; a class automaton contributes at most 4 simultaneously live states per leaf. **The theorem of RGX-CDA-06 is `time <= L * W <= w_cap * L`.** A **pure alternation of literals of any count** is matched by the **Aho-Corasick rung** (rung 1, leftmost-first match kind, `O(L)` time, `O(sum of literal lengths)` space, bounded by `size_limit`) and is exempt (RGX-AW-02).
- **RGX-BMB-08** (MUST) **Exits at the frontier (BOMB-32).** The **normative realisation** of the exits of a divergent state (RGX-CDA-14) spawns the continuation for exit `c` **as the scan reaches its exit offset** (RGX-CNT-13): all live threads and forks of the program are at the **same** input offset, equal `(pc, signature)` continuations are merged by first-writer-wins at every step, and continuation threads are ordinary non-divergent states, so a body like `.*` after `a{1,4000}` costs `O(m_nd)` per byte, **not `k` times that**. Greedy exits get the ranks of RGX-CDA-14 (lower than the loop fork), lazy the reverse. The behind-the-frontier lane form (forks reading their own offsets, RGX-CDA-14) is an **optional SIME accelerator** allowed only when the continuation has `max_len <= 4096` (re-reads are then bounded by `k * 4096` per transition); it MUST give identical results.
- **RGX-BMB-09** (MUST) **Run-time bound assertion (BOMB-13).** Every engine keeps a deterministic **work counter** `work` (entry and thread updates) and checks `work <= W * (scalars_read + 1) + c0` (`W` of RGX-BMB-07, `c0 = 4 * W`); a violation is a defect of the analysis, never a result: the search stops with `ERR_RGX_BOUND_VIOLATED` (engine, internal) / `ERR_RE_COST_BUDGET_EXCEEDED` (library facade) and a `$std::log` error event. The counter is a hot-path increment per scalar, not per update, and has no effect on results.

### 7.16.3 Prefilters, eager constructions, cache, compile time

- **RGX-BMB-10** (MUST) **Prefilter: single pass only (BOMB-23, R3-RGX-35).** **RGX-PRE-07 is retired**: a prefilter never verifies a candidate by an anchored re-run. A prefilter is used **only** as skip-ahead when `N` and `V` are empty (RGX-CDA-18): when it reports a candidate the single scan resumes at the candidate with the start state and keeps scanning in the same pass (the next candidate inside a live thread is not looked at again). Total time is `O(L)` for every pattern (RGX-CDA-06); a storm of false candidates (`a.*b` over `"a" * L`) costs one pass. Extraction of literal sets is **incremental and fails closed** (BOMB-04): at most 64 strings are ever materialised, a cross product that would exceed 64 aborts the extraction (no prefilter, `W_RGX_PREFILTER_USELESS`), so extraction time is `O(|AST| * 64)`.
- **RGX-BMB-11** (MUST) **Hard cap on every eager DFA (BOMB-10, R3-RGX-36).** An **eager** DFA (the combined `PatternSet` automaton of RGX-LAD-09, serialised tables of `to_bytes`, `$comptime` programs, Hopcroft minimisation of RGX-DFA-19) is built **only** under the cap `dfa_state_cap_eager = 8 * m_cda + 64` states and `8 MiB` of tables; construction stops the moment the cap is exceeded, stores **no** DFA (flag `eager_dfa = refused`) and the program falls back: a `PatternSet` uses the **multi-pattern CDA** (Aho-Corasick rung for literal members, lock-step CDA for the others; per-byte cost `O(sum of live states of the members)`; the set is accepted only if the **sum of the members' `W`** is at most `max_work_per_byte`, RGX-BMB-07, otherwise `ERR_RE_SET_TOO_LARGE`); `to_bytes` writes the program without tables; a `$comptime` program is evaluated at run time. Construction time is `O(cap * stride)`. Results never depend on whether the eager DFA exists (RGX-LAD-01).
- **RGX-BMB-12** (MUST) **Compile cache by bytes (BOMB-25, R3-RGX-37).** The facade cache of compiled patterns (library 8, `pyre.compile`) is bounded by **bytes**: `cache_bytes` default `64 MiB` (LRU eviction by program size), a program larger than `1 MiB` is not cached, `cache_info()` reports `bytes`; entries `512` stay as a second bound.
- **RGX-BMB-13** (MUST) **Compile-time work (BOMB-05, BOMB-24).** Every analysis pass (facts, `barrier_bytes`, `k_static`, `W`, one-pass check, dominance classes) is **`O(|AST| log |AST|)`** or better: `k_static` uses the closed forms of RGX-BMB-05 (no loop over the bound), identical classes share **one hash-consed automaton** (`(?:\p{L}){1000}` adds one class automaton, BOMB-03), the number of live states of a class is `<= 4`. A deterministic **`compile_work_budget`** (default `64 * |pattern| + 1 000 000` units; one unit per AST node visit, per class range, per state created) bounds every compile: exceeding it is `ERR_RE_SIZE_LIMIT_EXCEEDED` at the construct that crossed it. `m_cda <= 2 * |AST| + c0 + (sum of the states of the distinct class automata)` is the exact states statement replacing RGX-CDA-02's inequality, and the live bound is `4 * leaves` (BOMB-03).

### 7.16.4 Recurrent memory, budgets and look-around

- **RGX-BMB-14** (MUST) **Job budgets (BOMB-06, BOMB-20, BOMB-21, R3-RGX-41).** RM cost is bounded **per search and per job**: `cost_per_byte` (default `64` units) scales the per-search budget with the haystack, `cost_budget_eff = cost_budget + cost_per_byte * L_scanned`; the **job budget** is shared by **all searches of one API call** (a `find_all`, a `PatternSet` call over all members, a `*_parallel` job over all clones, a batch element): `job_cost_budget = 4 * cost_budget + cost_per_byte * L`; each search charges the job counter as well as its own; exhausting either raises `ERR_RE_COST_BUDGET_EXCEEDED` (`memory_budget` is per search and, summed over clones, per job: `clones * memory_budget` is checked against `clone_memory_budget` at planning). So RM total time is `O(cost_per_byte * L + 4 * cost_budget)` **for the whole call** and RM works on large haystacks whenever the signatures stay small. The defaults and the formula are deterministic functions of `(program, haystack length, options)`; for streams `L` is the byte count consumed so far (RGX-RMM-18). `PatternSet` RM members: at most `max_rm_members = 16` per set (`ERR_RE_SET_TOO_LARGE` above), one shared job budget.
- **RGX-BMB-15** (MUST) **Capture trace in `O(len)` time (BOMB-09, R3-RGX-32).** Scheme `Trace` of RGX-CDA-20 is replaced by the **checkpointed parent-pointer trace**: Phase A (forward CDA, rank-only forks, `origin` tracking) finds the match `[s, e)`; Phase C replays `[s, e)` once from `s` keeping, for every position of a **segment** of `B_t = ceil(sqrt(len(match)))` scalars, each live entry's **parent pointer** (the entry of the previous position or of the divergence point it descends from; unique because first-writer-wins creates every entry from one parent, and an interval fork's parent is its own previous incarnation), and only the **ordered live list** at the segment boundaries; the chain of the winning entry is followed backwards through the segment and then the previous segment is **recomputed from its checkpoint** and traversed, reading `Save` instructions only along the winning chain. Time: **`2 * len(match) * (m_nd + n_div * k)` = `O(len(match))`** (one replay for the checkpoints, one for the segments); space: `O(sqrt(len(match)) * (m_nd + n_div * k) + groups)` words; spans `<= trace_leaf = 4096` are replayed once with all parent pointers (`O(len)` space bounded by 4096 * W). The log factor of the divide-and-conquer is gone; the price is `sqrt` space instead of `log` space (tight: the checkpoint/segment product `len` is minimal at `sqrt(len)`). `Slots` is unchanged.
- **RGX-BMB-16** (MUST) **Look-around by companion automata (BOMB-29).** In RM mode a look-behind whose body is regular and capture-free is evaluated by a **forward companion recognizer** (an unanchored CDA of the body run in the same pass, accept flag per position): `O(W_body)` per byte, **independent of the look-behind length** (the loop over `p - k` of RGX-RMM-08 is retired for this case); a look-ahead with `max_len < infinity` runs as a bounded sub-run (`O(max_len * W_body)` per position, a constant); a regular unbounded look-ahead (`(?=.*x)`) is evaluated by a **reverse companion pass** that stores one verdict bit per position (`L / 8` bytes, in blocks with checkpoints like RGX-BMB-02, charged to `memory_budget`). Look-around that contains captures, back-references or RM constructs keeps the sub-run evaluation of RGX-RMM-08 under the job budget. Status 4.9 rows 21-22 stay `RM` (flag and budgets); only the cost changes.
- **RGX-BMB-17** (MUST) **`pyre` opt-in (BOMB-20).** `$std::regex::pyre.compile` takes the parameter `rm: bool <- true`: **the module call is the explicit opt-in** to the recurrent-memory matcher (an exception to RGX-RMM-17 item 3 stated here); `rm <- false` makes `(a)\1`, look-around and conditionals `ERR_RE_UNSUPPORTED_FEATURE`. A program compiled with `RegexFlags::PythonRe` outside `pyre` still needs `RecurrentMemory` explicitly. The budgets of RGX-BMB-14 apply. A single-token look-behind `(?<=X)` / `(?<!X)` and look-ahead `(?=X)` / `(?!X)` (`X` one class or literal scalar, capture-free) is lowered to a **previous/next-scalar assertion** and has status **FSA** (no `RecurrentMemory` needed in either dialect; support matrix rows 21 and 22 gain this FSA sub-case, RGX-SUP-07 is read accordingly).
- **RGX-BMB-18** (MUST) **Flush algorithms (BOMB-14).** Merge of identical futures is **bitwise OR** for interval/bit-set forms and a **hash scan** (open addressing keyed `(pc, offset, signature)`, `O(live)` per step, no sorting) for list forms; dominance (RGX-CNT-12(b)) is one rank-ordered pass; compaction runs only when the step's `dirty` flag is set (a fork flushed or merged), as a stable prefix-sum compaction `O(k)`; the first-scalar test before allocation of RGX-CDA-FLUSH-01 is a **MUST**; per step cost `O(live)`, churn `O(1)` per spawned fork. **Cost is monotone**: RGX-CDA-FLUSH-06 and RGX-RMM-09 are amended so that a flush **credits memory only** (`memory_bytes` falls) and **never credits cost**: `cost = work + W * created` (no `- flushed` term); a long search that keeps spawning and flushing pays for every spawn.

### 7.16.5 Clones, partitions, streams, output, graphemes

- **RGX-BMB-19** (MUST) **Clone memory bounds (BOMB-15, R3-RGX-40).** (a) **`memo_cap`** (default `65 536` entries, `RegexOptions` / `ParallelPolicy.memo_cap`): a clone truncates its chunk trace when the cap is reached (RGX-CLONE-25 already allows truncation; the coordinator repairs); (b) **`reorder_cap`** (default `64 MiB`): the reorder buffer `$rob` of RGX-CLONE-51 stalls the dispatch of later chunks when full (back-pressure); (c) **planning check:** the planner computes the worst-case private state `W_clone = 8 * k_words_total + 48 * k_list_total + dfa tables + memo_cap * 32 B + output cap` and refuses a clone count whose `W_clone` exceeds `clone_memory_budget` (default `16 MiB`; raise it to run programs with larger fork memory); (d) every clone-private structure is therefore bounded; a clone that exceeds it anyway is lost and its chunk re-run at most twice (RGX-CLONE-48).
- **RGX-BMB-20** (MUST) **Clone fairness (superseded by RGX-AS-01..13, adaptive spawn).** The fixed `job_max_clones = 8`, `tenant_max_clones = 8` and the host cap are the **hard ceilings** `C_hard` of the dynamic limit `clone_cap(job) = clamp(1, min(C_pay, C_mem, C_cpu, C_fair), C_hard)` (RGX-AS-01); fairness is the weighted max-min share of RGX-AS-07; spawns are rate-limited by token buckets (RGX-AS-06); a full spawn ring (`spawn_ring = 1024`) still degrades the job to the clones it has (`degraded_reason = SpawnDenied`). Measured hardware and load may drive the limit (speed only, RGX-AS-03).
- **RGX-BMB-21** (MUST) **Composition digests and merge cost (BOMB-16, BOMB-17).** Coalescence checkpoints are taken every **`4096` bytes** (not 64) and only the **last `D = 64`** digests per lane are kept; lane memory is at most `lanes * (chunk / 4096) * 16 B <= chunk / 16`. The memo of a clone is a **sorted interval array**; lookup is `O(log M)`; the coordinator **probes with two chunks** before spawning the full pool (the probe's `repair_ratio` decides). With RGX-BMB-01 the work bound of RGX-CLONE-28 becomes `2 * O(L)`.
- **RGX-BMB-22** (MUST) **Windows and carry (BOMB-19, BOMB-26).** Copy-mode window `[c_i - ctx_back, c_{i+1} + runout)` with `runout = max_len + ctx_ahead` for bounded programs and `runout = min(chunk, runout_limit)` otherwise (copy factor `<= 2`); `StreamMatcher.max_match_len` and `max_lookbehind` are capped by `memory_budget / 4` (`ERR_RE_SIZE_LIMIT_EXCEEDED` at construction above it); **strict mode is the default for streams of RM programs** (`ERR_RE_STREAM_WINDOW_OVERFLOW` instead of the cut of RGX-ASY-10); stream carry is `<= max_match_len + ctx_back + n_div * k` words.
- **RGX-BMB-23** (MUST) **Output limits (BOMB-28, R3-RGX-38).** `RegexOptions` has `max_output_bytes` (default `8 * L + 16 MiB` for `replace`, `split` and `sub`), `max_matches` (default `L + 1`: the natural maximum, unlimited in practice) and `max_template_expansion` (default `4096` bytes: the expanded size of one template instance); crossing any raises `ERR_RE_OUTPUT_LIMIT_EXCEEDED` (`E14219`, engine counterpart `ERR_RGX_OUTPUT_LIMIT_EXCEEDED`) **before** the output is allocated (the output size of `replace_all` is computed by the length pass of RGX-CLONE-35 first), and the matches delivered before the error stay valid. `find_iter` / streaming APIs never materialise the list. The parallel path charges `memo_cap` and `reorder_cap` (RGX-BMB-19).
- **RGX-BMB-24** (MUST) **`\X` and grapheme cuts (BOMB-27, R3-RGX-43).** The iteration carries the grapheme state (the regional-indicator parity and the pending Extend/ZWJ state) as part of `(pos, adv, last_end)`; **no search is started inside a cluster**: a cut of RGX-CLONE-19 for a program with `needs_unbounded_context` is moved forward to the first **grapheme-safe position**, a position whose previous scalar is a Control, CR or LF (UAX #29 GB4/GB5: always a break, state reset) or the text start, found within the slack of RGX-CLONE-20 (no safe position: no cut, the stretch stays in one chunk). A search at a position inside a long cluster given by the user (`find_at`) pays one backward scan of the cluster (`O(cluster)` once per call, bounded by the call's own cost). Hence `\X` iteration, sequential and parallel, is `O(L)`.
- **RGX-BMB-25** (MUST) **Memo cache and window pool (BOMB-11, R3-RGX-42).** The memo cache of RGX-DIV-14 is **verified on every hit** by comparing the stored token run (at most `64 KiB`; a longer run is not cached); a 64-bit fingerprint is only the hash key and is never trusted. **RGX-DIV-15 (`ParallelRegexWorkerPool` windows) is retired**: Section 13 is the only partitioning scheme; the pool of engine chapter 11 is an alias of the clone `$worker_pool`.
- **RGX-BMB-26** (MUST) **Accelerator flag and translation (BOMB-02).** The "permanently disabled" flag of RGX-CDA-19 is an **atomic one-way flag** in the program header (a store of `1`; no other mutation of the program exists); a race between clones only costs speed. The capped DFA state of a regular program **is** a CDA configuration (an ordered set of NFA states in priority order is exactly `N`), so the hand-over after cap-out is the identity; programs with counting states above the cap never enter the accelerator (RGX-CNT-20).
- **RGX-BMB-27** (MUST) **Statement of the guarantees.** RGX-GEN-03 is amended: for a pattern accepted in `StrictLinear` (RGX-BMB-06, RGX-BMB-07), **one search and every iterating call of class `Bounded` (any program with `max_len < infinity`) and of class `Backward` (unbounded counter-free regular programs)** take at most `W * (L + 1) * (1 + max_len)` (bounded) or `2 * W * L` (backward) word operations (`W <= max_work_per_byte`) and `O(m + n_div * k)` space (plus the blocked side table of RGX-BMB-02 and `sqrt` trace space), **independent of the repetition bounds**; every other iterating call (class `Budgeted`: unbounded programs with counted repetitions, RM constructs, `\G`, `\X`, streams) has the **budgeted guarantee** of RGX-BMB-03 (`<= 5 * L` reads or the deterministic `ERR_RE_COST_BUDGET_EXCEEDED`), and RM mode is bounded by RGX-BMB-14; the `Assisted` mode of class `Backward` (RGX-CRL-20) keeps the guarantee with the constants of RGX-CRL-14; nothing is exponential, nothing backtracks outside the FROZEN lane (RGX-FRZ-01).

### 7.16.6 Alias table (changed or removed ids)

| Earlier id | Now |
| :-- | :-- |
| `RGX-PRE-07` (verify each candidate anchored) | retired by `RGX-BMB-10` |
| `RGX-DIV-15` (`ParallelRegexWorkerPool` windows) | retired by `RGX-BMB-25` (Section 13 only) |
| reverse CDA start recovery (RGX-CDA-19, RGX-CLONE-32) | replaced by `origin` tracking, `RGX-BMB-04`; `RGX-DFA-18` only inside the accelerator |
| `k_max` as rejection threshold (RGX-CDA-11..13) | `k_hard` (`RGX-BMB-06`); `k_max` = lane width |
| `Trace` divide-and-conquer, `O(len log len)` (RGX-CDA-20) | checkpointed parent-pointer trace, `O(len)` time, `O(sqrt(len))` space (`RGX-BMB-15`) |
| `O(len(target))` "for every API call" (RGX-GEN-03, RGX-CDA-06) | per search, and for the iteration family by class (`RGX-BMB-01`) |
| cost credit on flush (RGX-CDA-FLUSH-06, RGX-RMM-09 `- flushed`) | memory credit only, monotone cost (`RGX-BMB-18`) |
| per-search `cost_budget` only (RGX-RMM-10) | per search and per job (`RGX-BMB-14`) |
| `m_cda <= 2 * |AST| + c0` (RGX-CDA-02) | exact statement with class automata (`RGX-BMB-13`) |
| fork windows behind the frontier (RGX-CDA-14) | exits at the frontier, lanes optional (`RGX-BMB-08`) |
| `k_hard` rejection threshold, `max_work_per_byte` ceiling (RGX-BMB-06, 07) | adaptive functions `k_cap` / `w_cap` of declared parameters (`RGX-AK-03`, `RGX-AW-01`); `k_hard` = `k_abs`, `max_work_per_byte x` = `work_budget_units = x * target_size` |
| `job_max_clones` / `tenant_max_clones` / host cap as the limits (RGX-BMB-20, RGX-CLONE-43) | hard ceilings of the dynamic `clone_cap` (`RGX-AS-01`, `RGX-AS-13`) |
| `O(L)` look-ahead verdict vector of `L` bits (RGX-BMB-16) | checkpointed verdicts, `O(sqrt(L * |A|))` bits (`RGX-LKA-01..11`) |
| stream rescan budget only (RGX-BMB-03 for streams) | stream window lane for counter-free programs (`RGX-SWL-01..09`); budgeted route for the rest |

## 7.17 The companion reverse lane (CRL): lazy, tail-only backward assistance

The CRL is an **optimisation layered on top of the backward all-matches mode** of RGX-BMB-02 (owner design, 2026-11-13: "Adopt it as an optimisation on top of the current backward mode"). It does not replace that mode: with `companion_lane` off, or for programs whose overshoot-prone tail is the whole program, the eager backward mode of RGX-BMB-02 runs unchanged. The CRL computes the same `M(s)` values (RGX-BMB-02) but **only for the overshoot-prone tail**, **only when the forward iteration proves that it overshoots**, and it is **stopped and flushed at once** when it is not worth it. Rule ids `RGX-CRL-nn`. Results are identical with the CRL off, on, or cancelled at any block boundary (RGX-CRL-12).

> **PENDING CONVENTION (R3-RGX-51)**: defaults `crl_theta = 2`, `crl_c = 4096`, `crl_min_remaining = 262 144` bytes, `crl_speed = 4` bytes per tick, `crl_max_arms = 3`, `crl_density_window = 16` matches. **PENDING CONVENTION (R3-RGX-52)**: `companion_lane` defaults to **on** for eligible programs (the owner agreed; the default is an engineering choice to confirm). **PENDING CONVENTION (R3-RGX-53)**: chunk-local iterations of a clone never arm a CRL (RGX-CRL-19).

- **RGX-CRL-01** (MUST) **Scope.** The CRL exists only for programs with `iter_class = Backward` (counter-free, unbounded-overshoot regular programs, RGX-BMB-01, 02), only for **in-memory haystacks** (shared mode), only when `RegexOptions.companion_lane` is on, and only in the iterating APIs of RGX-BMB-01. **Never** for streams (they keep the budgeted forward route of RGX-BMB-03), never for `Bounded` programs, never for counted, RM, `\G` or `\X` programs. For every other program the lane is never armed (TV-CK).
- **RGX-CRL-02** (MUST) **Counters (pure functions of program, haystack and position).** The main lane is the forward iteration of RGX-SEM-07 / RGX-PYC-07. After every **reported match** it updates: `adv = pos - start_pos` (bytes advanced by the iteration); `rescan` = the sum over the searches so far of the bytes read **beyond the end of the reported match** (RGX-BMB-03's `rescanned`); `tick` = the number of scalars read by the main lane since the call began (a logical clock). Nothing depends on wall-clock time or on the lane that finishes first.
- **RGX-CRL-03** (MUST) **Lazy start (trigger).** The CRL is armed at the first reported match after which `rescan > crl_theta_k * adv + crl_c_k` and `L - pos >= crl_min_remaining`, where `L` is the haystack length, the arm index `k` counts the arms of this call (`k = 0, 1, 2`), `crl_theta_k = crl_theta * 4^k` and `crl_c_k = crl_c * 4^k` (defaults `crl_theta = 2`, `crl_c = 4096`, `crl_min_remaining = 262 144`), **and** the budget check of RGX-CRL-10 passes. A program or input that never overshoots (`rescan <= 2 * adv + 4096` always) never arms: **it pays nothing** (not even an allocation: the lane object is borrowed from the pool at arm time).
- **RGX-CRL-04** (MUST) **Overshoot-prone tail (static analysis over the CDA program).** Let `D` be the unbounded loop states of the counter-free program (`e*`, `e+`). A loop `u` in `D` is **overshoot-prone** iff there is a `Split`/alternation node `s` with an alternative `A_hi` that contains `u` followed (inside `A_hi`) by a mandatory element (a non-nullable suffix, so that `u`'s thread can die after consuming input), and a **lower-priority** alternative `A_lo` of `s` that can reach `Match`: then a match can be recorded through `A_lo` while the thread of `u` is still alive (`a+b|a`, `x*y|x`, `(a|b)*c|a`). The **tail** `T` is the set of states reachable (in the program graph) from the prone loops of `D`, including their loop bodies and everything up to `Match`; the **interface** `I_T` is the set of states of `T` with an edge from a state outside `T` (the entry states of `T`). `T` is closed under successors; the states outside `T` (the **head**) never overshoot. `|T|` is a compile-time fact (`crl_tail_states`, `crl_interface_states`, RGX-AST-04); if `T` is the whole program the eager mode of RGX-BMB-02 is used instead (the CRL gives nothing). Programs with no prone loop have `T` empty, the CRL is never armed and they cannot rescan more than `max_len`-free bytes beyond `rescan <= crl_c` in the sense of RGX-CRL-03.
- **RGX-CRL-05** (MUST) **Partial reversal (tail only; no reversed program).** The lane evaluates the right-to-left recurrence of RGX-BMB-02 **over the forward states of `T` only**: `B_p[q]` for `q` in `T` (`|T|` words per position, not `m_cda`); head states are not reversed and cost nothing. The forward states keep their identities, so the interface between main and tail is exact: **`B_p[e]` for `e` in `I_T` is the end of the best path of the tail from entry `e` at position `p`**. The reversed program of RGX-NFA-10 is **not** used (the lane is "reverse" in the direction of the dependency, right to left over positions; it reuses the fork/flush machinery in that live tail states are dedup'd first-writer-wins and flushed when undefined). Summary tables are the **block checkpoints of RGX-BMB-02 restricted to `T`**: block size `B = max(65 536, ceil(sqrt(L * |T|)))` rounded up to 4096, a checkpoint of `|T|` words per block boundary, and per-block interface tables `(B_p[e])` for `e` in `I_T` recomputed from the checkpoint when demanded: memory `O(sqrt(L * |T|) + |I_T| * B)` words.
- **RGX-CRL-06** (MUST) **Use by the main lane (resolved entries).** After the switch-over (RGX-CRL-08) a main-lane thread that **enters `T`** at position `p` through the interface state `e` is **resolved at once** by the lookup `B_p[e]`: if undefined the entry is **flushed immediately** (RGX-CDA-FLUSH-01); if defined it becomes a **pending candidate match** `(rank, end = B_p[e])` that competes by rank with the head's candidates exactly like a fork that already reached `Match`; nothing inside `T` is scanned forward, so **no overshoot read** happens. The head continues forward as in the CDA. Because `B` equals the priority path semantics (RGX-BMB-02), the reported matches are identical to the forward iteration.
- **RGX-CRL-07** (MUST) **Messages and logical time.** The lanes talk through **two lock-free SPSC rings** of a job (`$chan_ring`, in-process, no wall-clock and no timeouts) and every message carries `(epoch, block)`; `epoch: u64` increments at every arm and at every cancel; `block = floor(position / B)`. **main -> CRL:** `demand(epoch, a, b)` (blocks `a..b`, always `a = block(pos)` and `b = block(L - 1)`) and `cancel(epoch, below)` (`below` = the first block that is still needed; `below = infinity` cancels the whole epoch; the main lane moves left to right, so blocks `< below` are never needed again). **CRL -> main:** `summary(epoch, j)` (block `j`'s interface table is ready), `exhausted(epoch)` (all demanded blocks are done) and `failed(epoch, code)` (budget or memory error of the lane). **Ordering:** per ring FIFO; the CRL produces blocks in **decreasing** block order, so `summary(epoch, j)` is valid when produced (it needs only the checkpoint of block `j + 1`); a message whose `epoch` differs from the current epoch is **discarded** by the receiver (a late summary after a cancel, the race of RGX-CRL-11). The protocol uses **no new gate**: ring publication is the existing single-producer release store (RGX-ASY-02), the epoch is an atomic release store (not a gate), the job's one `__pipeline__` waitlist slot covers both lanes, and user code never touches `__pipeline__`.
- **RGX-CRL-08** (MUST) **Switch-over in logical time (determinism).** After arming at tick `t_arm` and position `pos_arm` the main lane **keeps iterating forward** (so that nothing waits for a slow lane) and the **logical completion tick** of the lane is `t_star = t_arm + ceil((L - pos_arm) / crl_speed)` (default `crl_speed = 4` bytes per tick): a pure function of the call. At the first reported match with `tick >= t_star` the main lane **switches** to resolved entries (RGX-CRL-06): if `summary(epoch, block(pos))` has not arrived yet the main lane **awaits it** (ASYNC; the wait does not read input and does not change any counter); if it arrived earlier the lane still switches only at `t_star`. The switch point, hence every counter and the point of any `ERR_RE_COST_BUDGET_EXCEEDED`, is independent of lane speed, scheduling, clone count and platform. The forward reads between `t_arm` and `t_star` are counted as ordinary reads (at most `(L - pos_arm) / crl_speed` of advance plus their rescans) and are covered by the budget of RGX-CRL-10.
- **RGX-CRL-09** (MUST) **"Not worth it": stop and flush.** The main lane **cancels** the lane (`cancel(epoch, infinity)`) at the first reported match (a logical point) at which any of these deterministic criteria holds: **(i) density:** for the last `crl_density_window = 16` reported matches `rescan_delta <= crl_theta_k * adv_delta + crl_c_k` held (the overshoot has subsided: the trigger inequality was false over that window, `rescan_delta` and `adv_delta` are the increments over the window); **(ii) remaining region small:** `L - pos < crl_min_remaining`; **(iii) cost:** the budget check of RGX-CRL-10 would fail for the **remaining** region (`rescan + crl_planned > rescan_budget`); **(iv) external:** the coordinator cancels the job, scales the clone down or steals the chunk (RGX-CLONE-45, 50). On `cancel` the lane **stops at the next block boundary**, its checkpoints, tables and live tail forks are **flushed at once** with the discipline of RGX-CDA-FLUSH-01 (freed, not swept), and the lane is **ready** for the next haystack (RGX-CRL-13). After a cancel the main lane continues **forward** with the unified budget; it may re-arm only under the hysteresis of RGX-CRL-03 (`k` increases, thresholds multiply by 4, at most `crl_max_arms = 3` arms per call), which bounds repeated arm/cancel thrash.
- **RGX-CRL-10** (MUST) **Unified budget (which budget governs).** The budget of RGX-BMB-03 governs every read of the CRL-assisted call: `rescan + crl_planned <= rescan_budget = 4 * L + 4096`, where `crl_planned` is the **cumulative** planned charge of all arms of the call and each arm adds `2 * (L - pos_arm)`, **charged in full at arm time** (one right-to-left pass plus one block recompute; **no refund** when the lane is cancelled: the charge is conservative and deterministic). The lane is **not armed** if `rescan + crl_planned + 2 * (L - pos) > rescan_budget`. If the lane is **refused** by the budget check, **fails**, or is cancelled because the budget check would fail for the remaining region, the main lane switches to the **eager backward mode of RGX-BMB-02** for the rest of the call when its side memory fits `memory_budget` (cost `<= 2 * (L - pos) * W`, no rescan budget: an `Assisted` call therefore **never fails where the eager mode succeeds**, which keeps RGX-CRL-12 exact at the budget boundary); only when the eager mode does not fit, and after a cancellation for density or small remaining region (the overshoot has subsided: the forward scan is cheap), the main lane continues **forward under the remaining budget** `rescan_budget - rescan - crl_planned` and raises the unchanged deterministic `ERR_RE_COST_BUDGET_EXCEEDED` when it is exhausted (the matches before the error stay valid). The total reads of the call therefore never exceed `L + 4 * L + 4096` (forward advance plus the unified budget): **never slower than the budgeted route**, never wrong.
- **RGX-CRL-11** (MUST) **Cancellation races.** Cancel and summary may cross in the rings. The rule: the receiver compares `epoch`; a `summary(e, j)` with `e` older than the current epoch is dropped; a `cancel(e, ...)` with `e` older than the lane's epoch is ignored; the lane applies `cancel` at the next block boundary and replies nothing; blocks already produced are discarded with their epoch (generation tag, RGX-CRL-13). A `failed(epoch)` makes the main lane behave as after a cancel. Lost messages cannot occur (in-process rings with bounded capacity `crl_ring = 8` messages; a full ring stalls the producer, which is the back-pressure: the main lane sends at most one `demand` per epoch and one `cancel`, the lane sends at most one `summary` per block, so the rings cannot overflow when `crl_ring >= 8`).
- **RGX-CRL-12** (MUST) **Result invariance.** The reported matches, order, empty-match handling and errors of a CRL-assisted call are identical to the call with `companion_lane` off, with the eager backward mode and with the forward iteration, for every cancellation point (every block boundary, every tick), every lane speed and every clone count; the decision to arm, switch and cancel is made by the main lane from the counters of RGX-CRL-02 in logical time only (RGX-TST-32).
- **RGX-CRL-13** (MUST) **Lane pool, flush and reuse (no residue).** The lane (its checkpoint slab, interface tables, live tail set `N_T`) is a **pooled object per clone / per job coordinator**, borrowed at arm and returned at `flushed`. Every table carries the **generation tag** `epoch`; storage is **zero-filled on allocation or on return** (`secure_zero` when the haystack is marked secret) and reads check the tag, so a lane reused for the next haystack can never see a byte of the previous one. Flush frees the slab immediately (counter `crl_flushed_bytes`); pool size is at most one lane per clone (`crl_pool = 1`), so memory is `O(sqrt(L * |T|) + |I_T| * B)` words per clone, charged to `clone_memory_budget` and `memory_budget` (a lane that does not fit is not armed).
- **RGX-CRL-14** (MUST) **Cost bound and what the CRL does NOT give.** The lane's own work is `<= 2 * (L - pos_arm) * W_T` (`W_T` the per-byte work of the tail, `W_T <= W`): one right-to-left pass and one recompute. The whole call is bounded by the unified budget of RGX-CRL-10 and, when the lane runs to completion, by `(1 + crl_theta + 2 + 1 / crl_speed) * L * W + crl_c * W`: **constant factors only**. **Honest statement:** the dependency is **sequential for unbounded overshoot**: the lane must reach the left end of the needed region (right-to-left over all of `[pos_arm, L)`) before the main lane can use a single summary, so wall-clock overlap exists only between blocks (the pass is produced block by block), between the main lane's forward reads and the lane, and across clones; **there is no asymptotic gain over the eager backward mode** (both `O(L * W)`); the gains are **memory** (tail states only), **laziness** (patterns that do not overshoot pay nothing) and **early cancellation** (a call that stops overshooting, or ends, flushes the lane at once).
- **RGX-CRL-15** (MUST) **Python dialect.** The lane computes `M` and `M_adv` over the tail (`B_p` and `B^{ne}_p` restricted to `T`, RGX-BMB-02); `must_advance` and the adjacency rule are applied by the unchanged iteration loop; results equal CPython's (TV-CR).
- **RGX-CRL-16** (MUST) **Hyper-async classes.** CRL block production is **ASYNC** (a `$micro_routine` of the job's `$worker_pool`, completion by the ring); the main-lane lookup is COMPUTE; there is no SYNC-GATE of its own (RGX-CRL-07); cancellation is cooperative (checked at every block boundary, RGX-ASY-04) and the lane yields at least every `1 MiB` (RGX-ASY-05).
- **RGX-CRL-17** (MUST) **Machines.** The lane has the machine `regex_crl_fsm` of Section 8.11 (`idle -> armed -> running -> cancelled | exhausted -> flushed -> idle`, each state its own `$struct: $state_*`, E4001); the coordinator machine of Section 8.8 gains the events `crl_arm`, `crl_switch` and `crl_cancel` (self-loops of `running`) and sends `cancel` on every edge into `draining` (RGX-FSM-25).
- **RGX-CRL-18** (MUST) **Options and statistics.** `RegexOptions.companion_lane: bool` (default `true`; effective only for eligible programs), `crl_theta` (`2`), `crl_c` (`4096`), `crl_min_remaining` (`262144`), `crl_speed` (`4`), `crl_max_arms` (`3`), `crl_density_window` (`16`). Statistics (not results, RGX-CLONE-55): `crl_started`, `crl_blocks_demanded`, `crl_cancelled`, `crl_flushed_bytes` in `ParallelStats` (library 17.1; the engine reports them in `ParallelStats`).
- **RGX-CRL-19** (MUST) **Self-clone and chunks.** A clone owns its **own** lane (pool of one, RGX-CRL-13); the lane is armed only by the **coordinator's** sequential iteration and repair (RGX-CLONE-26): **chunk-local iterations of a clone never arm a lane** (they truncate by `runout_limit`, RGX-CLONE-23, and the coordinator repairs); a lane never crosses a chunk boundary (its region is `[pos_arm, L)` of the one haystack in shared mode); the carry state of a stream contains no lane (streams do not use it). When a clone is scaled down or lost its lane is cancelled and flushed (RGX-CRL-09 (iv)).
- **RGX-CRL-20** (MUST) **Strategy selection.** For `iter_class = Backward` programs with a non-empty tail `T` smaller than the program the iteration mode is **`Assisted`** (forward + lazy CRL) when `companion_lane` is on and **`Backward`** (eager, RGX-BMB-02) otherwise; for `iter_class = Backward` programs with `T` empty the mode is plain forward iteration (they never overshoot beyond the trigger); `Bounded` and `Budgeted` classes are unchanged. The mode is a compile-time fact `iter_mode` in `{Forward, Assisted, Backward, Budgeted}`. RGX-GEN-03 and RGX-CDA-06 are unchanged: the guarantee of class `Backward` holds in every mode (`Assisted` adds the constant factors of RGX-CRL-14).
- **RGX-CRL-21** (MUST) **Failure of the lane.** If the lane exhausts `memory_budget`, `crl_planned` or is cancelled by the coordinator it reports `failed(epoch, code)` or stops; the main lane follows RGX-CRL-10 (eager backward mode when it fits, otherwise forward under the remaining budget); a lane error is **never** surfaced as a result error unless the unified budget is exhausted and the eager mode does not fit (then `ERR_RE_COST_BUDGET_EXCEEDED`).
- **RGX-CRL-22** (MUST) **Determinism of the thrash bound.** Because arms are triggered only by counters, `k` increases at every arm and thresholds multiply by 4, the number of arms per call is at most `crl_max_arms = 3` and the cumulative planned charge can never exceed `rescan_budget = 4 * L + 4096` (at most two arms over the whole remaining haystack fit): the thrash is bounded and deterministic.

## 7.18 Adaptive k: the fork-width limit as a function of declared parameters

The fixed rejection threshold `k_hard` and the fixed per-byte ceiling `max_work_per_byte` of RGX-BMB-06 and RGX-BMB-07 are replaced by **functions of declared parameters** (owner request: "take and follow adaptive k based on pattern, target strings, memory, compute power, execution time"). Rules `RGX-AK-nn`. There are two phases: at **compile time** the pattern and the declared options define `k_cap`, the largest `k` the program may ever use (it replaces the fixed `k_hard` acceptance test); at **run time** a target-aware `k_eff <= k_cap` is chosen per search and per chunk and adapted during the search. **Determinism comes first:** everything that can change *whether a call returns a match or an error* is a pure function of declared values and logical counters (RGX-AK-08).

> **PENDING CONVENTION (R3-RGX-54)**: a *machine-dependent* limit (for example `memory_budget` derived from the free RAM of the host, or `k_cap` from the detected SIMD width) would let the same pattern and haystack succeed on one machine and fail on another. It is **not** implemented: measured hardware facts influence speed only. Owner question: is a portable-results exception ever wanted (an opt-in `Machine` profile whose values are recorded in the result so that it can be replayed)? Trade-off: convenience on one host versus reproducible, portable errors.
> **PENDING CONVENTION (R3-RGX-55)**: defaults of the adaptive function (`phi`, `M_aux`, `grow_hi = 3/4`, `shrink_lo = 1/8`, `hold = 4096`, `k_start`, `K_ABS = 2^20`, `L_decl = 2^32`, `work_budget_units = 65 536 * L_decl`).
> **PENDING CONVENTION (R3-RGX-56)**: a larger declared target size reserves more auxiliary memory (backward mode, CRL, trace), so `k_cap` is non-increasing in `L_decl` while non-decreasing in every budget; owner to confirm that direction.

- **RGX-AK-01** (MUST) **Principle.** `k` is not a constant: the **acceptance threshold** is derived at compile time (RGX-AK-03) and the **working width** `k_eff` at run time (RGX-AK-06). The analyses of RGX-BMB-05 (`k_static` per divergent state, entry classes) are unchanged; `k_static` stays the proven upper bound on live fork groups of a state. `k_hard` and `max_work_per_byte` remain accepted as deprecated aliases (RGX-AK-17).
- **RGX-AK-02** (MUST) **Inputs.** Declared (options, pure values): the **pattern** (`k_static_j`, `form_j`, `n_div`, `leaves`, `m_cda`, body widths, nesting); the **target-size class** `L_decl` (`RegexOptions.target_size`, bytes, default `2^32`; the per-call haystack length `L` and the chunk length `L_chunk` are known logical values); **memory** `memory_budget` (default 64 MiB; `clone_memory_budget` is a planning input only, RGX-AK-12); **compute** `compute_profile {lanes: u32 <- 64, cores: u32 <- 1, clones: u32 <- 1}` (option values: `lanes` is the accounting vector width of one fork step; `cores` and `clones` are the declared parallel budget); **execution time** as a **logical work budget** `work_budget_units` (default `65 536 * L_decl` word operations for the whole call: **never wall-clock time**); **observed logical counters**: live fork groups `d_j(t)`, scalars consumed, matches reported. **Not inputs:** the number of cores that exist, the SIMD width that is detected, the free memory, the wall-clock time, the load of the host (RGX-AK-08).
- **RGX-AK-03** (MUST) **Compile time: `k_cap` and acceptance.** For every divergent state `j` let `e_j = 8` bytes (interval and bit-set forms, one word per group) or `48` bytes (list form, one entry), `k_static_j` its static width (words or entries). Define `M_aux = 16 * ceil(sqrt(L_decl * m_cda)) + 8 * 4096 + 2^20 + M_lka` bytes (the checkpoints and block tables of the backward mode and of the companion reverse lane, RGX-BMB-02, RGX-CRL-05, the look-ahead checkpoints `M_lka = ceil(sqrt(m_mat * r * L_decl * sum_i |A_i|) / 4)` of RGX-LKA-08, the trace of RGX-BMB-15, the output reserve), `M_fork = memory_budget - M_aux`, `W_cap = floor(work_budget_units / L_decl)` and `W_fork = W_cap - (c1 + 4 * leaves)` (`c1 = 16`). The **affordability ratio** is `rho = min(1, M_fork / sum_j(e_j * k_static_j), W_fork / sum_j(k_static_j))` (`rho = 0` when `M_fork <= 0` or `W_fork <= 0`). Then **`k_cap_j = ceil(rho * k_static_j)`** (and `k_cap_j <= K_ABS = 2^20`, the absolute sanity bound that replaces `k_hard`). **`StrictLinear` accepts iff `rho = 1` and every `k_static_j <= K_ABS`**: then `k_cap_j = k_static_j` (the program can never need more than it may use); otherwise it is rejected with the existing `ERR_RE_SIZE_LIMIT_EXCEEDED` at the offending repetition (message `k_static <n> exceeds affordable <m> under memory_budget <M>, work budget <W>, target class <L>`). **`Budgeted`** compiles every program and uses `k_cap_j = ceil(rho * k_static_j)`: a search whose live demand exceeds `k_cap_j` raises the deterministic `ERR_RE_MEMORY_BUDGET_EXCEEDED` (RGX-AK-09).
- **RGX-AK-04** (MUST) **Monotonicity.** `rho` and every `k_cap_j` are **non-decreasing** in `memory_budget` and in `work_budget_units`, and **non-increasing** in `L_decl` (through `M_aux` and `W_cap`); acceptance is monotone in the same directions. More memory or a larger work budget never lowers `k_cap` and never turns an accepted pattern into a rejected one (RGX-TST-33).
- **RGX-AK-05** (MUST) **Work bound.** The per-byte ceiling of RGX-BMB-07 is the same function: `W = c1 + 4 * leaves + sum_j(k_cap_j)` and the compile-time acceptance requires `W <= W_cap` (this is the `W_fork` term of `rho`); with the defaults `W_cap = 65 536`, the earlier constant. A caller that declares a smaller target class with the same absolute `work_budget_units` obtains a larger `W_cap` automatically; `max_work_per_byte = x` is an alias that sets `work_budget_units = x * L_decl`. The theorem of RGX-CDA-06 holds with `W` and `k_eff <= k_cap` (RGX-AK-18).
- **RGX-AK-06** (MUST) **Run time: `k_eff` per divergent state.** Capacity `k_eff_j` (in groups or entries) starts at `k_start_j = min(k_cap_j, max(1, ceil(min(span_j, L_chunk) / 64)), compute_profile.lanes)` (target-aware: a short haystack or chunk cannot create more live counters than positions; `lanes` is the declared width), where `L_chunk` is the haystack or chunk length of the search and `span_j` the counter span of RGX-BMB-05. At every scalar the demand `d_j(t)` (live fork groups of `j` after the flush of RGX-CDA-FLUSH-01) is compared with the capacity: **grow** (double, `k_eff_j <- min(k_cap_j, 2 * k_eff_j)`, `k_grow_events++`) when `d_j(t) >= grow_hi * k_eff_j` (`grow_hi = 3/4`); **shrink** (halve, `k_eff_j <- max(k_start_j, k_eff_j / 2)`, `k_shrink_events++`) when `d_j(t) <= shrink_lo * k_eff_j` (`shrink_lo = 1/8`) **for `ak_hold = 4096` consecutive scalars**. **Hysteresis:** after a grow the shrink counter is reset and no shrink is considered for `ak_hold` scalars; a shrink decision that is suppressed by this rule increments `k_hysteresis_holds`; the gap between `grow_hi` and `shrink_lo` (`3/4` versus `1/8`) makes a state that sits at a threshold stay put, so `k_eff` cannot thrash: at most one grow or shrink per `ak_hold` scalars per state in steady state. Growth stops at `k_cap_j`.
- **RGX-AK-07** (MUST) **What `k_eff` is.** `k_eff` is **capacity only**: while `d_j(t) <= k_eff_j` the fork store holds every live group and **the results do not depend on `k_eff`** (the engine processes the forks of one step in vector steps of `compute_profile.lanes` groups; the number of vector steps depends on `k_eff` and on the lane width, the result does not, RGX-DIV-13). A trajectory of `k_eff` (any values between `1` and `k_cap_j`, including forced ones) therefore yields identical matches, spans, captures, order, errors and diagnostics whenever no capacity error occurs (RGX-TST-33).
- **RGX-AK-08** (MUST) **Determinism rule (non-negotiable).** `k_static`, `rho`, `k_cap`, the accept/reject decision, the trajectory of `k_eff`, the byte at which a capacity error is raised and every error choice are **pure functions of** the pattern, the options (declared values only), the haystack (length and content) and the logical counters of RGX-AK-02. **Measured or detected facts** (the number of physical cores, the detected SIMD width, free memory, the clock, the load) **may influence only speed** (how many forks execute concurrently, scheduling, the number of OS threads) and **MUST NOT** change `k_static`, `k_cap`, `rho`, acceptance, `k_eff`, results or the choice of error. Two machines given the same declared parameters accept and reject the same patterns and fail at the same byte. A conforming implementation MUST pass the portability test of RGX-TST-33(c): the same call under different detected-hardware profiles gives bit-identical results.
- **RGX-AK-09** (MUST) **Capacity error.** If the live demand of a state exceeds `k_cap_j` (possible only in `Budgeted` mode, because `StrictLinear` accepts only programs with `k_cap_j = k_static_j >= d_j`), the search stops with `ERR_RE_MEMORY_BUDGET_EXCEEDED` at the scalar where `d_j(t) > k_cap_j`; the byte offset is a pure function of the pattern and the haystack (RGX-AK-08); matches delivered before the error stay valid; no partial match is returned (RGX-RMM-12).
- **RGX-AK-10** (MUST) **Flush interplay.** Demand is counted **after** the flush of the step (RGX-CDA-FLUSH-01, 03): dead forks never count and a state whose forks are all flushed releases its capacity (`k_eff_j` returns to `k_start_j`); the shrink of RGX-AK-06 and the flush are independent mechanisms (flush frees entries, shrink frees capacity).
- **RGX-AK-11** (MUST) **Volatile recurrent memory.** The VRM of RGX-CNT-09 is carved from a per-search slab of `sum_j(e_j * k_eff_j)` bytes; growth re-slabs the state's slice (a copy of at most `e_j * k_eff_j` bytes, amortised `O(1)` per scalar by doubling); the high-water mark is `<= sum_j(e_j * k_cap_j) <= M_fork` (RGX-AK-03), so RGX-CDA-07 holds with `k_eff <= k_cap`.
- **RGX-AK-12** (MUST) **Self-clone.** Each clone adapts its own `k_eff` independently, from the same logical counters, so results match the sequential run; `L_chunk` enters only `k_start`; `k_cap` and acceptance use `memory_budget` and the other declared values **only**: `clone_memory_budget` is a planning input (RGX-BMB-19: a clone count whose private state `sum_j(e_j * k_cap_j) + tables` exceeds it is refused) and never changes `k_cap`. Chunk-local iterations, the memoised merge (RGX-CLONE-26) and the speculative composition (RGX-CLONE-29) are unaffected.
- **RGX-AK-13** (MUST) **Backward mode and CRL.** The memory of the backward mode (RGX-BMB-02) and of the companion reverse lane (RGX-CRL-05, 13) is part of the memory input through `M_aux`; their block size and refusal rules are unchanged.
- **RGX-AK-14** (MUST) **Python dialect.** The dialect uses the same function; the `pyre` module passes the declared options through (`rm`, `target_size`, `compute_profile`); results equal CPython's whenever no capacity error occurs.
- **RGX-AK-15** (MUST) **`calibrate` helper (non-normative, outside the engine).** `$std::regex::calibrate(hint: CalibrateHint) -> RegexOptions` reads the machine **once** (physical cores, SIMD width, free memory) and returns a plain `RegexOptions` value (`memory_budget`, `compute_profile`, `work_budget_units`, `target_size`) that the **caller passes in** to every compile; the returned value can be printed, stored and replayed, so adaptivity is explicit and reproducible; the engine never calls it and never reads the hardware.
- **RGX-AK-16** (MUST) **Statistics.** `k_static_max` (the largest `k_static_j`), `k_cap` (the largest `k_cap_j`), `k_eff_peak` (the largest `k_eff_j` reached), `k_grow_events`, `k_shrink_events`, `k_hysteresis_holds`, in `ParallelStats` and the engine `SearchTrace`; they are statistics, not results.
- **RGX-AK-17** (MUST) **Options and aliases.** `RegexOptions` gains `target_size: u64 <- 4294967296`, `compute_profile`, `work_budget_units: u64 <- 0` (0 = `65 536 * target_size`), `k_abs: u32 <- 1048576`, `ak_phi`, `ak_grow_hi: f32 <- 0.75`, `ak_shrink_lo: f32 <- 0.125`, `ak_hold: u32 <- 4096`; **aliases:** `k_hard` (RGX-BMB-06) is the deprecated spelling of `k_abs`; `max_work_per_byte = x` sets `work_budget_units = x * target_size` (RGX-AK-05); `k_max` stays the lane width and equals `compute_profile.lanes`.
- **RGX-AK-18** (MUST) **The guarantees with adaptive `k`.** For a pattern accepted in `StrictLinear` under declared `(memory_budget, work_budget_units, target_size)`: one search takes at most `W * (L + 1)` word operations with `W = c1 + 4 * leaves + sum_j(k_cap_j) <= W_cap`, space `O(m + sum_j(e_j * k_eff_j))` with `k_eff_j <= k_cap_j = k_static_j`, high-water `<= M_fork`; the iteration classes of RGX-BMB-01 are unchanged. For a call whose declared target size is exceeded (`L > L_decl`) the acceptance was computed for `L_decl`: the call is still correct, `M_aux` is recomputed for the actual `L` at the first search and, if `M_fork(L) < sum_j(e_j * k_static_j)`, the deterministic `ERR_RE_MEMORY_BUDGET_EXCEEDED` is raised **before** the first scalar is read (a pure function of `L` and the options).
- **RGX-AK-19** (MUST) **Re-expression of earlier defaults.** `k_hard = 65 536` becomes the consequence of the defaults (`memory_budget = 64 MiB`, `target_size = 2^32`, `m_cda` around 100: `M_aux` about 11.6 MB, `M_fork` about 52 MB: every list or bit-set program up to about `1.1 M` bytes of fork state is accepted; `K_ABS = 2^20`); `max_work_per_byte = 65 536` becomes `W_cap = work_budget_units / target_size` with the default `work_budget_units`; R3-RGX-44 and R3-RGX-46 are read as defaults of this function.
- **RGX-AK-20** (MUST) **Diagnostics.** No new code: acceptance failure is `ERR_RE_SIZE_LIMIT_EXCEEDED`, capacity failure is `ERR_RE_MEMORY_BUDGET_EXCEEDED` (RGX-AK-09), a bad option value (`target_size = 0`, `ak_shrink_lo >= ak_grow_hi`, `lanes = 0`) is `ERR_RGX_PARALLEL_POLICY_INVALID`-style `ERR_RE_SIZE_LIMIT_EXCEEDED` at offset `0` (RGX-LIM-12).

## 7.19 Adaptive spawn: the clone limit as a function of pattern, target, memory, compute, time and tenant load

The fixed spawn limits of RGX-BMB-20 and RGX-CLONE-43 (`job_max_clones = 8`, `tenant_max_clones = 8`, host cap, spawn ring) are replaced by a **dynamic limit** `clone_cap(job)` (owner request: "do same dynamic spawn limits"). Rules `RGX-AS-nn`. **Unlike the adaptive `k` of Section 7.18, measured hardware and load MAY drive the spawn limit**, because the clone count and the spawn schedule never change a result, an error choice or the order of diagnostics (RGX-CLONE-02, RGX-AS-03): they change only speed and resource use. The declared **hard ceilings** are never exceeded.

> **PENDING CONVENTION (R3-RGX-57)**: defaults of the spawn function: payoff constants `S0 = 2^20`, `S1 = 1/16`, `G0 = 2^16`, margin `mu = 2`, weights `1 + priority / 32`, recency window `10 s` and discount floor `25 %`, token buckets (`8` per job, `64` per tenant, `256` host-wide spawns per second, burst `8`), hysteresis `as_hold = 8` and `as_cooldown = 16` chunk completions, `as_tick = 8`. **PENDING CONVENTION (R3-RGX-58)**: admission control for the number of simultaneously running jobs (each job owns one coordinator routine; clones are bounded, coordinators are not): left to the host controller; owner question in the register (BOMB-48). **PENDING CONVENTION (R3-RGX-59)**: per-tenant recency discount can be observed as a timing side channel (spawn denials change latency); counters are per tenant only.

- **RGX-AS-01** (MUST) **The cap.** `clone_cap(job) = clamp(1, min(C_pay, C_mem, C_cpu, C_fair), C_hard)`, a count of **workers including the coordinator's own scan** (`1` = sequential, no clone). A spawn is granted only if the job holds fewer than `clone_cap` workers **and** a rate token is available (RGX-AS-06). Every term is a pure function of the stated inputs; the terms and their inputs are defined below and are tabulated in `TV-AS`.
- **RGX-AS-02** (MUST) **Inputs, declared and measured.** *Declared* (options and policy values): `priority`, `job_max_clones`, `tenant_max_clones`, `host_clone_ceiling` (= `clone_max_per_host`, default `min(16, physical_cores / 2)` evaluated **once** at host start and then a declared constant), `clone_memory_budget`, `deadline_units` (a logical work budget, optional), the payoff constants. *Logical* (pure functions of the job): the pattern facts (parallel class, `W`, `k_cap`, `m_cda`, whether the CRL or RM is used), the bytes `n` to process (`L` or the remaining bytes), the chunk count, queue depth, the job's own repair ratio and memo counters. *Measured* (speed-only, never results): available cores and run-queue load, `os_pressure` and ring fill of `$tc`, free memory and the tenant's and the host's memory headroom, the tenant's recent clone usage, wall-clock time and deadlines.
- **RGX-AS-03** (MUST) **Determinism rule (the difference from RGX-AK-08).** The clone count, the spawn schedule, every grant, denial, grow, shrink and degradation **MUST NOT** change any match, span, capture, order, error variant, error offset, budget decision or diagnostic order of the call: the result is identical to the single-clone run for **every** schedule (RGX-CLONE-02). Therefore measured hardware and load **may** drive `clone_cap`; a spawn denial **always degrades to fewer clones** (down to the coordinator alone), **never raises an error** and **never drops work**; every budget or error decision that can change a result (RGX-RMM-10, RGX-BMB-03, 14, RGX-AK-09) is computed from logical counters of the **search**, never from the clone count. Test: RGX-TST-34.
- **RGX-AS-04** (MUST) **`C_pay`: the payoff model (logical, reproducible quantities).** Let `n` = bytes still to process, `w = W` the per-byte work bound of the program (`W = c1 + 4 * leaves + sum_j(k_cap_j)`, RGX-AK-05; logical word operations per byte), `S = S0 + S1 * M_clone` the spawn cost (`S0 = 2^20` word operations of coordination, `S1 = 1/16` operation per byte of clone-private state `M_clone` that is zeroed), `G = G0 = 2^16` the merge cost per additional clone, `mu = 2` the margin. The elapsed work with `c` workers is modelled as `T(c) = n * w * (rho + (1 - rho) / c) + (S + G) * (c - 1)` where `rho` is the **serial fraction** (`rho = max(0.02, repair_ratio_observed)`, the job's own logical repair ratio; initially `0.05`). The marginal gain of the `c`-th worker is `Delta(c) = T(c - 1) - T(c)`. A worker is **worth spawning** iff `Delta(c) >= mu * (S + G)`. Solving `n * w * (1 - rho) / (c * (c - 1)) >= mu * (S + G)` gives **`C_pay = floor((1 + sqrt(1 + 4 * n * w * (1 - rho) / (mu * (S + G)))) / 2)`**, at least `1`. `C_pay = 1` below the input threshold `min_parallel_bytes` (RGX-CLONE-40) and for non-parallel-safe programs (RGX-CLONE-15). **Monotone** in `n` and `w`; non-increasing in `rho`, `S` and `mu`.
- **RGX-AS-05** (MUST) **`C_mem`, `C_cpu`, `C_fair`, `C_hard`.** `C_mem = 1 + floor(min(H_tenant, H_host) / M_clone)` (`H_*` = memory headroom of the tenant quota and of the host, measured; `M_clone = sum_j(e_j * k_cap_j) + dfa tables + memo_cap * 32 + CRL tables + carry`, RGX-BMB-19, RGX-CRL-13, a pure function of the program and options) and `C_mem = 1` when `M_clone > clone_memory_budget` (the planning check of RGX-BMB-19). `C_cpu = max(1, floor(cores_avail))` with `cores_avail = cores_physical * (1 - os_pressure / 255)` (measured). `C_fair` is the weighted max-min fair share (RGX-AS-07). `C_hard = min(job_max_clones, tenant_max_clones, host_clone_ceiling)` (declared ceilings, never exceeded). **Monotonicity:** `C_mem`, `C_cpu` and `C_fair` are non-decreasing in memory headroom, cores and pool size; `C_cpu` is **non-increasing in `os_pressure`**; `C_pay` is non-decreasing in `n`; hence **more memory or cores never lowers `clone_cap` and higher host pressure never raises it**.
- **RGX-AS-06** (MUST) **Rate limit (token buckets).** Spawns are rate-limited by three token buckets: per job (refill `8` per second), per tenant (`64` per second) and host-wide (`256` per second), each with burst `8`; a spawn consumes one token from each; a denied spawn is **deferred** (`spawn_denied_rate`): the job continues with the clones it has and retries at its next evaluation tick. The buckets bound the spawn rate: the host-wide spawn rate never exceeds `256` per second and one tenant never exceeds `64` per second whatever the number of jobs.
- **RGX-AS-07** (MUST) **Fairness: weighted max-min across tenants, dynamic by recent usage.** Let the host pool of *extra* clones be `P = host_clone_ceiling - (clones already granted to jobs that run alone)`. Each tenant `t` has the demand `D_t` (the sum over its jobs of `min(C_pay, C_mem, C_cpu, C_hard) - 1` extra clones) and the weight `weight_t = (1 + priority_t / 32) * (1 - min(0.75, u_t))` with `u_t` the tenant's share of the host's clone-time in the last `10 s` window (a measured recency discount, floor 25 % of the base weight). **Progressive filling:** raise a common level `lambda` until `sum_t min(D_t, lambda * weight_t) = P`; `share_t = min(D_t, lambda * weight_t)`; shares are rounded to integers by the **largest-remainder rule with ties broken by ascending tenant id** (deterministic given the inputs); inside a tenant the share is split among its jobs proportionally to `min(C_pay, ...) - 1` and rounded the same way with ties by ascending job id. `C_fair(job) = 1 + share_job`. A tenant never holds more than `tenant_max_clones` and the host never more than `host_clone_ceiling` extra plus coordinator workers.
- **RGX-AS-08** (MUST) **Dynamic control loop (start small, grow, shrink, hysteresis).** A job starts with `c0 = 1` worker if `C_pay < 2`, else `c0 = 2` (the coordinator plus one clone: the minimum useful). Every `as_tick = 8` chunk completions the job evaluates `clone_cap`: **grow** (`c <- min(clone_cap, 2 * c)`, the doubling of RGX-CLONE-41) when the queue depth `Depth >= theta * c`, `clone_cap > c`, a token is available and the payoff test of RGX-AS-04 holds for the **remaining** bytes; **shrink** (graceful degradation: the scale-down protocol of RGX-CLONE-45, halves toward `clone_cap`) when `clone_cap < c` (pressure rose, fair share fell, payoff fell below `C_pay(n_remaining)`). **Hysteresis and cooldown:** after a spawn no terminate is considered for `as_hold = 8` chunk completions; after a terminate no spawn for `as_cooldown = 16` chunk completions **and** `250 us` of wall time (the anti-thrash cooldown of memory-safety 5.8); decisions suppressed by these rules increment `spawn_thrash_holds`. At most one grow or shrink per `as_tick` per job in steady state, so spawn/terminate cannot thrash.
- **RGX-AS-09** (MUST) **Adversarial load: bounds.** With `J` jobs of `T` tenants submitted at once the following hold for **every** `J` and `T`: **(a)** total workers beyond coordinators `<= host_clone_ceiling` (default `16`); **(b)** per tenant `<= tenant_max_clones` extra and per job `<= job_max_clones`; **(c)** total spawn rate `<= 256` per second (host bucket), per tenant `<= 64` per second; **(d)** clone memory `<= host_clone_ceiling * clone_memory_budget` (default `16 * 16 MiB = 256 MiB`); **(e)** a job that is granted no clone runs on its coordinator alone (never an error, never queued behind clones). The number of simultaneously running **jobs** (coordinators) is the host admission controller's concern (PENDING R3-RGX-58, register BOMB-48).
- **RGX-AS-10** (MUST) **Interactions.** *Self-clone and merge:* the chunk-merge, memoised search and speculative composition are unaffected by the count (RGX-CLONE-26, 29); the number of chunks `= clones * oversubscribe` is recomputed on grow only for chunks not yet dispatched. *Adaptive `k_eff`:* each clone adapts its own `k_eff` (RGX-AK-12); the per-clone memory used in `C_mem` is the **cap** `sum_j(e_j * k_cap_j)`, not the transient `k_eff`. *CRL:* each clone owns its lane and its tables count in `M_clone` (RGX-CRL-13, 19); a lane is cancelled when its clone is degraded. *Flush, backward mode, Python dialect:* unchanged. *Hyper-async classes:* a spawn request is **ASYNC** (a lock-free request to `$vetra_host_ctrl`, answered by a handle, RGX-CLONE-10); no new gate; user code never touches `__pipeline__`. *Cancellation:* a cancel (RGX-CLONE-50) frees every grant at once. *Tenant isolation:* a clone belongs to one tenant, never reads another tenant's haystack, and its memory is zero-filled and generation-tagged on reuse (RGX-CLONE-06, RGX-CRL-13).
- **RGX-AS-11** (MUST) **Coordinator machine.** The coordinator FSM of Section 8.8 gains the events `spawn_granted`, `spawn_denied` and `degrade_by_cap` (self-loops of `running`, C20..C22) and the guard of C05 (`running -> scaling_up`) becomes `queue_pressure_up && !os_pressure && spawn_allowed` where `spawn_allowed` is the conjunction of RGX-AS-01 (`workers < clone_cap`), a rate token and the hysteresis of RGX-AS-08.
- **RGX-AS-12** (MUST) **Options and statistics.** `ParallelPolicy` gains `job_max_clones` (kept, a hard ceiling), `host_clone_ceiling`, `deadline_units: u64 <- 0` (0 = none), `as_tick: u32 <- 8`, `as_hold: u32 <- 8`, `as_cooldown: u32 <- 16`, `spawn_rate_job: u32 <- 8`, `spawn_rate_tenant: u32 <- 64`, `spawn_rate_host: u32 <- 256`, `payoff_margin: f32 <- 2.0`, `serial_fraction_floor: f32 <- 0.02`; `ParallelStats` gains `clone_cap`, `clones_peak` (existing), `spawn_granted`, `spawn_denied_budget`, `spawn_denied_rate`, `spawn_denied_fair_share`, `clones_degraded`, `spawn_thrash_holds`. `deadline_units`: when set, `C_pay` uses `n * w <= deadline_units` as an additional goal: the smallest `c` with `T(c) <= deadline_units` is a **lower target** for growth (never a requirement: a missed deadline is not an error).
- **RGX-AS-13** (MUST) **Aliases.** `tenant_max_clones` and `job_max_clones` are hard ceilings (RGX-BMB-20 values stay as defaults of `C_hard`); `clone_max_per_host` is `host_clone_ceiling`; the elastic formula of RGX-CLONE-41 stays as the **demand signal** (`Depth`, `theta`) of the grow rule, no longer as the limit; the spawn ring of RGX-BMB-20 (`spawn_ring = 1024`) stays as the capacity of the request queue.

## 7.20 Adaptive work ceiling (BOMB-34)

The per-byte ceiling of RGX-BMB-07 is **adaptive in exactly the way `k` is** (Section 7.18): the acceptance threshold `w_cap` is computed at compile time from **declared** values only (accept/reject can change results, so the determinism rule RGX-AK-08 applies), and a run-time `w_eff` follows logical counters. Rules `RGX-AW-nn`.

- **RGX-AW-01** (MUST) **`w_cap` and `w_pat`.** `w_pat = c1 + 4 * leaves + sum_j(k_cap_j)` is the proven per-byte work of the program (RGX-AK-05; `c1 = 16`). `w_cap = floor(work_budget_units / target_size)` with the declared `work_budget_units` (a logical work budget in word operations for the whole call, default `65 536 * target_size`) and the declared `target_size` class (default `2^32`); the declared `compute_profile` does not enter (it changes speed only); the declared `memory_budget` enters only through `k_cap` (RGX-AK-03). **StrictLinear accepts iff `w_pat <= w_cap`** (and RGX-AK-03's `rho = 1`). Measured hardware and wall-clock time never enter `w_cap` (RGX-AK-08).
- **RGX-AW-02** (MUST) **Exemptions.** A pattern that is a **pure alternation of literals** (any count, RGX-BMB-07) runs on the Aho-Corasick rung (`O(L)` time, `O(sum of lengths)` space) and is exempt from `w_cap`; so is every pattern whose `w_pat` excludes the literal alternatives that rung 1 handles (the prefilter alternation of RGX-PRE-04 never counts).
- **RGX-AW-03** (MUST) **Above `w_cap`.** In `StrictLinear` a pattern with `w_pat > w_cap` is rejected with `ERR_RE_SIZE_LIMIT_EXCEEDED` (message `work bound <w_pat> exceeds w_cap <w_cap> under work budget <WB>, target class <L>`). In `Budgeted` mode it compiles and every search runs under the **per-search work budget** `search_work_budget = w_cap * (L + 1) + 4 * w_cap` (logical word operations counted by the run-time work counter of RGX-BMB-09); when the counter exceeds it the search stops with the deterministic `ERR_RE_COST_BUDGET_EXCEEDED` at a byte offset that is a pure function of the pattern and haystack; matches before it stay valid.
- **RGX-AW-04** (MUST) **Run-time `w_eff`.** `w_eff(t) = min(w_cap, (search_work_budget - work(t)) / (L - t + 1))` is the work per byte that the rest of the search may still spend (a pure function of logical counters). It is a gauge for the budget decision of RGX-AW-03 and is reported as `w_eff_min`; the engine never changes its algorithm because of it (results are independent of `w_eff`), it only raises the error when `work(t)` crosses the budget.
- **RGX-AW-05** (MUST) **Monotonicity and defaults.** `w_cap` is non-decreasing in `work_budget_units` and non-increasing in `target_size`; acceptance is monotone likewise. The earlier constants are the defaults of this function: `max_work_per_byte = 65 536` is `w_cap` under `work_budget_units = 65 536 * target_size`; R3-RGX-44 (rejection above about 16 000 leaf positions) and R3-RGX-46 are read as defaults, and `max_work_per_byte = x` is an alias setting `work_budget_units = x * target_size`. Profiles: tiny `4096`, default `65 536`, large `2^20`, huge `2^24` units per byte.
- **RGX-AW-06** (MUST) **Statistics and options.** `w_pat`, `w_cap`, `w_eff_min` in `ParallelStats` and `SearchTrace`; options `work_budget_units`, `target_size` (RGX-AK-17).

## 7.21 Look-ahead checkpointing on the companion reverse lane (BOMB-35)

Verdicts of an unbounded regular look-ahead (`(?=.*x)a`) are computed **right to left** while the main lane consumes **left to right**. The scheme stores **checkpoints** only (`O(L / B)`) plus **one materialised block** of verdict bits, recomputing a block from its checkpoint when the main lane reaches it: **time `<= 2 * L * W_B`, space `O(sqrt(L * |B|))` bits** instead of `L` bits. It is a **mode of the companion reverse lane** (Section 7.17): the lane is armed lazily, runs the right-to-left recurrence over the look-ahead sub-automaton **only** (partial reversal), and uses the same epoch/block messages, cancellation and flush. Rules `RGX-LKA-nn`.

- **RGX-LKA-01** (MUST) **Definitions.** For a look-ahead body `A` (regular, capture-free, `max_len = infinity`) with `|A|` states, the **verdict** `v[p] = 1` iff `A` matches (anchored) at position `p` (for a negative look-ahead the assertion holds iff `v[p] = 0`). The **reverse state** `R_p` is the set of states of `A` from which an accepting path exists starting at `p` (`|A|` bits); `v[p] = [start in R_p]`; `R_p` is computed from `R_{p+1}` and the scalar at `p` by the recurrence of RGX-BMB-02 restricted to `A` (epsilon closure at `p`, assertions at `p` against the real text, `R_L` = the states with an empty accepting path at the end).
- **RGX-LKA-02** (MUST) **Blocks, checkpoints, exact formulas.** Positions `0..L` are cut into blocks of `bp` positions (`bp` bits of verdicts, `ceil(bp / 64)` words): `nb = ceil((L + 1) / bp)`; block `i` covers `[i * bp, min((i + 1) * bp, L + 1))`. **Pass 1** runs once from `L` down to `0` and stores the **checkpoint** `K_i = R_{(i + 1) * bp}` (the reverse state at the **right boundary** of block `i`) for every block (`|A|` bits each): `nb * |A|` bits. A block `i` is **materialised** by running the recurrence from `K_i` down over its `bp` positions and storing the `bp` verdict bits. Total stored bits `S(bp) = nb * |A| + m_mat * bp`, with `m_mat` the number of materialised blocks held (`1`, or `2` with the prefetch of RGX-LKA-04). **Proof of the optimum:** `S(bp) = (L / bp) * |A| + m_mat * bp` is minimised at `bp = sqrt(L * |A| / m_mat)` and equals `2 * sqrt(m_mat * L * |A|)` bits; with `m_mat = 1` and `|A| = 8`, `L = 2^30`: `bp = 92 682` and `S = 185 364` bits = 23 KiB, versus `L / 8 = 128 MiB` for the plain bit vector. The default is `lka_block_bits = max(64, ceil(sqrt(L * |A|)))` rounded up to a multiple of 64.
- **RGX-LKA-03** (MUST) **Time bound.** Pass 1 costs `L * W_A` (`W_A` the per-byte work of `A`, RGX-AK-05); every block is recomputed once when the main lane reaches it: another `L * W_A`; **total `<= 2 * L * W_A`**, charged to the unified read/work budget (RGX-CRL-10). Nothing is recomputed twice (the main lane is monotone).
- **RGX-LKA-04** (MUST) **Order protocol (right-to-left production, left-to-right consumption).** Messages carry `(epoch, block)` as in RGX-CRL-07: `demand(epoch, 0, nb - 1)`; the lane runs pass 1 and sends `checkpoints_ready(epoch)` when `K_0` exists (all checkpoints exist: pass 1 finishes at block `0`); then for `i = 0, 1, ...` the lane **materialises block `i`** and sends `block(epoch, i)`; the main lane waits (ASYNC, no reads) for `block(epoch, i)` when its position enters block `i`; the lane may **prefetch** block `i + 1` (`m_mat = 2`) but never more; when the main lane enters block `i + 1` it sends `release(epoch, i)` and block `i`'s storage is reused. Stale epochs are discarded (RGX-CRL-11). The wait is logical: the main lane's counters do not advance while waiting, and the logical tick of switch-over is `t_star = t_arm + ceil((L - pos_arm) / crl_speed)` as in RGX-CRL-08; results and errors are independent of lane speed.
- **RGX-LKA-05** (MUST) **Verdict packing.** Verdict bit `p` is bit `(p - i * bp) mod 64` of word `(p - i * bp) / 64` of block `i`; the main lane tests `v[p]` in `O(1)`; a negative look-ahead tests the complement; the checkpoint `K_i` is packed `ceil(|A| / 64)` words.
- **RGX-LKA-06** (MUST) **Several look-aheads.** For `r` distinct unbounded look-aheads with bodies `A_1..A_r` the checkpoints are **separate per body** (look-aheads with the same body share them), the block size is **shared**: `bp = sqrt(L * sum_i |A_i| / r)` and the stored bits are `S = L * sum_i |A_i| / bp + r * bp = 2 * sqrt(r * L * sum_i |A_i|)` (one materialised block per look-ahead): **`O(sqrt(r * L * sum |A_i|))` bits**; time `<= 2 * L * sum_i W_{A_i}`. Nested look-aheads are handled innermost first (an inner verdict vector is a transition input of the outer recurrence and is materialised blockwise like any other).
- **RGX-LKA-07** (MUST) **Look-behind (symmetric case).** A regular capture-free look-behind needs **no checkpoints**: its verdict is produced **left to right** by the forward companion recognizer (RGX-BMB-16) in lock-step with the main lane, `O(|A|)` bits of state, `L * W_A` time (the same order as the main lane's direction).
- **RGX-LKA-08** (MUST) **Budget charging.** `checkpoint bits + materialised blocks` are charged to `memory_budget` and are part of `M_aux` of the adaptive-k function (RGX-AK-03): `M_lka = ceil(sqrt(m_mat * r * L_decl * sum_i |A_i|) / 4)` bytes; a look-ahead that does not fit is evaluated by **sub-runs** under the job budget (RGX-RMM-08, RGX-BMB-14) instead; the choice is a pure function of declared values and `L`. `lka_checkpoints` and `lka_block_bits` are statistics (RGX-AW-06).
- **RGX-LKA-09** (MUST) **Cancellation, flush, determinism.** A cancel (RGX-CRL-09, RGX-CLONE-50) stops the lane at the next block boundary and flushes checkpoints and materialised blocks at once (RGX-CRL-13: generation tags, zero-fill); the verdicts are pure functions of `(A, haystack)`: **results are identical for every `bp`, every `m_mat`, every cancel point** (the lane restarts or the main lane falls back to the sub-runs, RGX-TST-36).
- **RGX-LKA-10** (MUST) **Eligibility.** In-memory haystacks only (shared mode, like the CRL); streams do not use it (an unbounded look-ahead in a stream is evaluated by sub-runs under the budgeted route, RGX-BMB-03; the window lane of RGX-SWL-08 may serve counter-free windows). A clone owns its own lane; chunk-local iterations never arm it (RGX-CRL-19); the Python dialect uses the same scheme (fixed-width look-behind only, RGX-PYC-16).
- **RGX-LKA-11** (MUST) **CRL lane modes.** The lane machine of Section 8.11 gains a field `mode in {tail, lka, window}` in every state struct and the events `checkpoints_ready`, `block_ready`, `release` (self-loops of `running`); the state set and transitions are unchanged (RGX-FSM-25 amended).

## 7.22 Stream window lane (BOMB-36)

A stream of a counter-free, unbounded-overshoot regular program (the programs of the eager backward mode, RGX-BMB-02) is processed in **sliding windows** over the **stream's byte positions**; within a window the companion reverse lane (Section 7.17) runs right to left **over the buffered window only**, so overshoot rescans are confined to the window. Rules `RGX-SWL-nn`.

- **RGX-SWL-01** (MUST) **Scope.** Streams (`StreamMatcher`, `regex_find_stream`, `MatchStream`) of programs with `iter_class = Backward` eligibility (counter-free, regular, no RM construct, no `\G`, no `\X`, in text or byte mode), `companion_lane` on. **Amortised-linear guarantee** (RGX-SWL-06) only for these programs; **every other stream program** (counted, RM, `\G`, `\X`, `companion_lane` off) keeps the **budgeted route** (RGX-BMB-03: `rescan <= 4 * consumed + 4096`, else `ERR_RE_COST_BUDGET_EXCEEDED`).
- **RGX-SWL-02** (MUST) **Windows are defined by stream positions, never by delivery chunks.** A window is `[a, a + Wn)` of the stream with `Wn = swl_window` (default `4 * max_match_len` = 256 KiB, at least `2 * max_match_len`, at most `memory_budget / 4`, RGX-BMB-22). Processing of a window starts only when the stream has delivered `a + Wn` bytes or ends (`finish`); chunks of any size and any alignment are buffered until then. Hence the **results and errors for the same stream bytes are identical for every chunking** and every delivery timing (RGX-TST-37).
- **RGX-SWL-03** (MUST) **Inside a window.** The window is a haystack of length `Wn` whose end is **provisional** unless the stream has ended: the right-to-left recurrence of RGX-BMB-02 treats the window end as the end of text and records, for every position, whether the best path **touched the window end** (`touched_eoi`, RGX-RMM-18). The iteration of RGX-SEM-07 / RGX-PYC-07 runs on the window with lookups; a result is **final** iff it did not touch the window end (and, for the absence of a match, no live path reached the end); the first provisional result stops emission for this window. Finality is exactly the finality rule of RGX-FSM-14.
- **RGX-SWL-04** (MUST) **Advance rule.** After emitting every final match of the window the window **slides** so that its start `a'` is the position `pos` of the iteration (the start of the first unresolved search), carrying the bytes `[pos, a + Wn)` (at most `Wn`) and the state of RGX-FSM-12 (`last_end`, carry window, decoder state). **Progress is required:** the slide must advance by at least `Wn / 2` bytes unless the stream ended; if it advances less, the unresolved region exceeds half a window: the program overshoots by more than `Wn / 2` and the lane **doubles the window** (RGX-SWL-05) up to `memory_budget / 4`; at that bound the over-long match rule of RGX-ASY-10 / RGX-BMB-22 applies (cut, or `ERR_RE_STREAM_WINDOW_OVERFLOW` in strict mode); the lane is never silent.
- **RGX-SWL-05** (MUST) **Dynamic window size and rescan budget (declared values and logical counters only).** `Wn_k` adapts from the **observed overshoot ratio** `rho_o = (provisional bytes of the window) / Wn` with hysteresis: **double** when `rho_o >= 1/2` for the last `swl_hold = 4` windows; **halve** (not below `2 * max_match_len`) when `rho_o <= 1/8` for `swl_hold` windows; at most one change per `swl_hold` windows; inputs are `memory_budget`, the declared `swl_latency_bytes` (the maximum number of bytes the caller accepts to buffer before a match is delivered, default `Wn`; `Wn <= swl_latency_bytes`), `max_match_len` and the logical counters `rho_o`, bytes consumed, windows processed: **never wall-clock time and never delivery timing**; the window sequence is a pure function of the stream bytes and the declared values. The rescan budget of the window lane is `swl_rescan_ratio * consumed + 4096` bytes with `swl_rescan_ratio = 2` (the lane's own reads count: `2 * Wn` per window).
- **RGX-SWL-06** (MUST) **Cost bound.** One window costs at most `2 * Wn * W` (one right-to-left pass and one block recompute); windows advance by at least `Wn / 2`, so the total is at most `4 * consumed * W + 2 * Wn * W`, i.e. **`O(consumed)` amortised**; memory `O(Wn + sqrt(Wn * m_cda))` words plus the carry. Matches that straddle a window boundary use the existing carry rules (RGX-ASY-09, RGX-FSM-12): a straddling match is provisional in window `k` and final in window `k + 1`.
- **RGX-SWL-07** (MUST) **Last resort.** When a program cannot use the window lane (RGX-SWL-01) or the window cannot hold the unresolved region at `memory_budget / 4`, the deterministic `ERR_RE_COST_BUDGET_EXCEEDED` of RGX-BMB-03 / `ERR_RE_STREAM_WINDOW_OVERFLOW` (strict) remains the last resort; `max_match_len <= memory_budget / 4` stays.
- **RGX-SWL-08** (MUST) **Interactions.** *Look-ahead:* inside a window an unbounded look-ahead uses the checkpoint scheme of Section 7.21 over the window (`L = Wn`). *Self-clone:* a clone owns its window lane; stream chunks are scanned by clones speculatively (RGX-CLONE-33) while emission and the window lane belong to the coordinator. *Python dialect:* `M_adv` per window. *Hyper-async:* window processing is ASYNC (`$intr` on completion of the `Wn` bytes), lookups COMPUTE; no gate. *Machine:* the lane FSM of Section 8.11 in `mode = window` (RGX-LKA-11); `regex_stream_fsm` states `scanning`/`carrying`/`emitting` are unchanged (the window pass is a `scanning` step over the buffered window).
- **RGX-SWL-09** (MUST) **Options and statistics.** `RegexOptions` / `StreamMatcher.new` gain `swl_window: u64 <- 0` (0 = `4 * max_match_len`), `swl_latency_bytes: u64 <- 0`, `swl_hold: u32 <- 4`, `swl_rescan_ratio: u32 <- 2`; statistics `swl_window` (current), `swl_rescan_ratio` (observed), `swl_windows`, `swl_doublings`, `swl_halvings`.

## 7.23 The FROZEN lane: backtracking for frozen pattern shapes only

**Owner instruction (2026-11-13, verbatim in substance):** a *frozen* class of patterns that would explode the counting divergent automaton but run well on backtracking at much lower cost; for them "the same FSA with backtracking, no divergent states with k divergent steps, no pipelining, so that backtracking is possible, with backward state transitions", plus a volatile and a recurrent memory that save time and compute for future target strings. **Conflict handled explicitly:** the earlier owner rules say *no backtracking anywhere* (CDA, `k` parallel fork steps). This section **overrides them for the FROZEN class only**: backtracking is allowed **only in the FROZEN lane (RGX-FRZ-01), never elsewhere, and only under the guards below** (a sound static classifier, a catalog of vetted shapes, a deterministic step budget with a bail-out to the CDA, identical results). Every sentence "no backtracking" elsewhere in this rule book (RGX-GEN-03, RGX-CDA-01, RGX-CDA-24, RGX-RMM-01, RGX-RMM-17, RGX-BMB-27, Section 7.10, the support matrix preface, Section 11) is read as "no backtracking **outside the FROZEN lane**". Rules `RGX-FRZ-nn`.

> **PENDING CONVENTION (R3-RGX-60)**: **is backtracking allowed beyond FROZEN patterns?** **ANSWERED by the owner (2026-11-14, RGX-LRN-01, 40): only for fragments of the frozen set (seed, learned and certified, tenant-private and certified) and the bounded trial run; nowhere else** (earlier default: **NO**). Trade-off: allowing it for arbitrary patterns brings back exponential time (`(a+)+$`), which the redesign removed; the FROZEN lane is only sound because the classifier rejects every pattern with an unresolved nested or overlapping loop. **PENDING CONVENTION (R3-RGX-61)**: defaults of the FROZEN function (`k_la = 1`, `frozen_gamma = 2`, `frozen_kappa = 4`, `u_max = 6`, `bt_memo_cap`, `rm_cache_cap`, `bt_backref_cap = 4096`, `frozen_mode = Catalog`). **PENDING CONVENTION (R3-RGX-62)**: catalog v1 content (Section 7.23.4) and the rule that a pattern outside the catalog is never routed even if the analysis accepts it (`frozen_mode = Analyzed` is the opt-in).

### 7.23.1 Scope, class, classifier

- **RGX-FRZ-01** (MUST) **Scoped override.** The BT-FSA lane (RGX-FRZ-07) is the **only** place where a sequential backtracking executor with backward state transitions exists. It runs only for a program whose compile-time fact `frozen = true` (RGX-FRZ-05); no other rung, no accelerator, no clone chunk, no stream, no CRL, no window lane ever backtracks; `Engine::Frozen` forced on a program with `frozen = false` is rejected (`ERR_RGX_NOT_FROZEN`, std `ERR_RE_UNSUPPORTED_FEATURE`, message `pattern is not FROZEN`). The FROZEN lane never changes a result: its output is identical to the CDA and to the PikeVM oracle (RGX-FRZ-08). **Amended 2026-11-14:** the lane is used only for fragments of the frozen set with online learning (RGX-LRN-01, 12) and the bounded trial (RGX-LRN-15); Section 7.26 adds the CONV lane as a **second** scoped backtracking executor (RGX-CONV-01).
- **RGX-FRZ-02** (MUST) **The frozen class (formal).** A program is **frozen-eligible** iff all of the following hold on its AST (counted single-token repetitions are macro instructions `RUN(X, m, n)`, RGX-FRZ-07): **(F1)** no **nested unbounded loops** (an unbounded loop whose body contains an unbounded loop); **(F2)** the body of every unbounded loop is an **unambiguous code** (every word of `B+` has exactly one factorisation into elements of `B`: a single-token class, a literal sequence, or an alternation of literals that is a **prefix code**: no alternative is a prefix of another; `(a|b)` yes, `(a|aa)` and `(a|ab)` no); **(F3)** **no two consecutive unbounded loops with overlapping first sets** (`a+b+` yes, `x+x+`, `a*a*`, `\w+\d+` no; consecutiveness counts through nullable elements and alternations); **(F4)** every alternation **inside an unbounded loop** has pairwise **disjoint `FIRST_{k_la}`** sets (`k_la = 1` by default, at most 4); **(F5)** no **counted** repetition (`{m,n}` with `n >= 2`) has a multi-token or alternation body with an unresolved choice (`(?:a|ab|abc){2000}`: `3^n` paths: **not frozen**; a counted repetition of a single-token class is a macro and allowed); **(F6)** at most `u_max = 6` **unresolved choice points outside unbounded loops** (each can multiply the exploration by 2, bounded factor `2^{u_max}`); **(F7)** a back-reference is allowed only if the referenced group has `max_len <= bt_backref_cap = 4096` (the comparison is one bounded step), look-around and atomic/possessive constructs are executed natively. Programs that fail any of F1-F7 are **never frozen**. The class is chosen so that the number of **backtrack revisits** per `(state, position)` is bounded: loops are deterministic or have an unambiguous body (no EDA), no two loops overlap (no IDA), so the exploration tree of one start has at most `2^{u_max} * (L + 1) * m` nodes before the failed-state memo (RGX-FRZ-09) and `(L + 1) * m` distinct `(state, position)` pairs with it.
- **RGX-FRZ-03** (MUST) **Soundness argument (classifier).** The criteria are the structural form of the Weber-Seidl ambiguity classes on the accessible NFA: an **exponentially ambiguous** (EDA) NFA has a state with two distinct cycles on the same word, which requires a loop body that is not an unambiguous code (F2) or nested loops (F1), and an **polynomially ambiguous** (IDA) NFA has two states joined by a path on a word `v` that both carry cycles on `v`, which requires consecutive or nested loops with a common word (F1, F3). A program that satisfies F1-F4 therefore has **no EDA and no IDA** on its loop structure, hence finite path ambiguity; F5 excludes the exponential choice product of counted alternations; F6 bounds the remaining choices. **The classifier is conservative**: it may reject a cheap pattern, it **MUST NEVER accept** a pattern that can be exponential or polynomial under backtracking. **Negative examples (never frozen):** `(a+)+$`, `(a|aa)+$`, `(a|a?)+$`, `(x+x+)+y`, `(a*)*b`, `(.*a){20}`, `([a-z]+)*[0-9]`, `^(([a-z])+.)+[A-Z]([a-z])+$`, `(a|ab)*c`, `a*a*b`, `\w+\d+x`, `(?:a|ab|abc){2000}`, `((?:a|aa){1,300}){1,300}`, `(?:a?){30}a{30}` (TV-FZ01..TV-FZ30; RGX-TST-38).
- **RGX-FRZ-04** (MUST) **Cost model and routing function (declared inputs only).** `C_cda = (L + 1) * W` with `W = c1 + 4 * leaves + sum_j(k_cap_j)` (RGX-AK-05); `C_bt = (L + 1) * beta(P)` with **`beta(P) = 2^{u_out} * (c_b + m_det + 2 * m_memo)`** where `u_out` is the number of unresolved choice points outside unbounded loops (F6), `m_det` the number of instructions that are resolved (deterministic) at `k_la`, `m_memo` the number of **memoised choice states** (loop exits and unresolved alternations whose failed `(state, position)` pairs are memoised, RGX-FRZ-09), `c_b = 4`. **Route to the FROZEN lane iff** the program is frozen-eligible, `gamma * beta(P) <= W` (`frozen_gamma = 2`), `beta(P) <= w_cap` (RGX-AW-01) and the catalog condition of RGX-FRZ-05 holds. All inputs are **declared or static** (pattern facts, `work_budget_units`, `target_size`, `memory_budget`, `compute_profile`): the routing decision is a pure function of the pattern and the options, **never of measured hardware or wall-clock time** (RGX-AK-08); a program compiled once keeps its routing.
- **RGX-FRZ-05** (MUST) **Frozen catalog.** The **frozen catalog** is an **immutable, versioned, hash-consed list of shape signatures** (RGX-FRZ-06) of patterns that are known to be (a) expensive for the CDA (`W / beta >= rho_min = 8` under the default profile) and (b) cheap for backtracking and frozen-eligible; it is shipped inside the engine (`catalog_version: u32`, version 1 in this revision). A program is `frozen = true` iff `frozen_mode = Catalog` (default) and its shape signature is in the catalog **and** the classifier (RGX-FRZ-02, 03) and the cost model (RGX-FRZ-04) accept it (**the catalog only proposes; the classifier always disposes**: a catalog entry never overrides a failed soundness check); `frozen_mode = Analyzed` routes every pattern that passes the classifier and the cost model (opt-in, PENDING R3-RGX-62); `frozen_mode = Off` never routes. **Versioning:** the compiled program stores `catalog_version`; a program keeps its routing until it is recompiled; a serialised program (`to_bytes`) records the version, `from_bytes` with a version newer than the engine's is `ERR_RGX_CATALOG_VERSION`; new versions only **add** shapes (and never remove or loosen a soundness condition); extending the catalog requires the offline proof obligations of RGX-TST-38 (soundness, equivalence, cost). **Superseded 2026-11-14 by RGX-LRN-01, 04, 12:** the catalog is the **seed set** (epoch 0) of the frozen set with online learning; fragments are looked up in the snapshot index, new entries are learned and certified by the learner (Section 7.24), and `frozen_mode = Catalog` is a synonym of `Seed`.
- **RGX-FRZ-06** (MUST) **Shape signature (canonical form).** The signature of a program is the hash-consed serialisation of its AST after RGX-AST simplification with: **classes replaced by class symbols** numbered by first occurrence, **preserving only the pairwise intersection pattern** (the Venn signature: which class symbols are disjoint, nested or overlapping, and whether a symbol is a single scalar), **literals reduced to their length** (and whether they are prefix-conflicting), **counted bounds replaced by their magnitude class** (`0`, `1`, `small <= 255`, `medium <= 4095`, `large`, `unbounded`), and **a run of consecutive literals replaced by one literal marker that records only which class symbols contain its characters**, flags resolved, groups numbered; the digest is BLAKE3-128 over the canonical string (collision bound `2^-64` for `2^32` catalog entries). Instances that differ only in the class symbols' content (`[ab]` versus `[xy]`), in literal text of equal structure or in the counted bound within one magnitude class have the **same signature** (TV-FZ31..TV-FZ38).

### 7.23.2 The BT-FSA lane

- **RGX-FRZ-07** (MUST) **Executor: the same FSA, sequential, backward transitions.** The lane runs the **same compiled program** (the FSA of RGX-NFA-*, with counted single-token repetitions as the macro instruction `RUN(X, m, n)` whose run length is read from the run cache of RGX-FRZ-09) with a sequential **backtracking executor with backward state transitions**: a **choice-point stack** of frames `(state, position, next_alternative, trail_mark)` and a **trail** of undo records `(slot, old_value)` for captures (and `(group, old_open)`), pushed when a choice point is entered and a capture is written. **Rules:** (1) at a choice point (`Split`, loop exit, alternation) the alternatives are tried in the **priority order of RGX-SEM-02** (greedy: iterate first; lazy: exit first; alternation: left to right); the frame stores the index of the next alternative; (2) on **failure** the executor pops the top frame (**backward state transition**: it restores the trail to `trail_mark`, resets the position and takes the next alternative); an empty stack ends the anchored attempt; (3) `Save` pushes an undo record; atomic groups and possessive quantifiers commit by **discarding the frames above their barrier** (RGX-RMM-07 semantics); look-around runs as a nested attempt with its own barrier; back-references compare text natively (no signature); (4) `RUN(X, m, n)` consumes the maximal run (capped by `n`) in one step and pushes **one** frame whose alternatives are the exits `c = reached .. m` (greedy) or `m .. reached` (lazy), resolved by `FIRST_{k_la}` of the continuation (an exit whose continuation cannot start with the next token is skipped without a frame step); (5) the first path that reaches `Match` wins (leftmost-first), unanchored search tries starts in increasing order sharing the failed-state memo across starts. **No divergent forks, no `k` parallel steps, no lock-step lanes, no pipelining, no Companion Reverse Lane, no lookup of backward-mode summaries** are used in this lane: backtracking needs the sequential order of the stack (the reason: a fork set would have to be flushed and rebuilt at every backward transition, which is exactly the cost this lane avoids); the lane is also never chunk-split (RGX-FRZ-13).
- **RGX-FRZ-08** (MUST) **Result invariance (invariant and tests).** For every frozen pattern and every input the matches, spans, captures, order and errors of the FROZEN lane are **identical** to the CDA and to the PikeVM oracle (the priority order is the same, RGX-SEM-01/02); the lane may differ from the CDA **only** in cost, never in output; this is tested by RGX-TST-38 (equivalence on random inputs, CPython `re` where semantics coincide).
- **RGX-FRZ-09** (MUST) **Volatile memory (per search).** The lane keeps, for the current search, (a) the **failed-state memo**: a sparse set of `(choice state, position)` pairs known to fail (a pair is inserted when its frame is popped without success; a hit prunes the alternative at once), capacity `bt_memo_cap` entries (default `65 536`), and (b) the **run cache**: the maximal runs of each `RUN` class found so far as merged intervals (`O(#runs)` memory) so that `RUN` is `O(1)` after the first scan. Both are **flushed immediately** at the end of the search (accept, fail, bail-out, cancel) with the discipline of RGX-CDA-FLUSH-01 (generation-tagged, zero-filled on reuse, RGX-CRL-13). The memo is **exact** (a pair is inserted only when all its alternatives failed inside the search with the same signature-free context: back-reference programs and programs with look-around over the memoised region disable the memo, RGX-FRZ-02 F7); a full memo is **cleared by generation** (deterministic) and the search continues: it can only cost steps, never results.
- **RGX-FRZ-10** (MUST) **Recurrent memory (per program, across searches and target strings).** The lane keeps a **bounded persistent cache** per compiled program that survives from one search and one target string to the next: **what is cached** are only **pure facts** keyed by **`(state id, length l, digest of the l bytes)`** with value `Fail` or `Ok(consumed)` for **closed sub-programs** (a sub-automaton that consumes at most `l` bytes from `state`, inspects no byte outside them and contains no assertion, look-around or back-reference: its outcome is a function of the bytes alone, like RGX-DIV-14); position-dependent and context-dependent facts are **never** cached. **Digest and collisions:** facts with `l <= 64` are stored with the **exact bytes** and verified on every hit (no collision possible); longer facts use a **128-bit keyed digest** (BLAKE3-128 keyed per program with a per-program secret, window digests by a rolling hash of the same key so that `O(1)` per position), collision probability `<= Q * N / 2^128` for `Q` lookups and `N` live entries (with `Q <= 2^40`, `N <= 2^20`: `<= 2^-68` per program lifetime) and every hit is additionally checked against the stored **first and last 16 bytes**. **Capacity and eviction:** `rm_cache_cap` entries (default `1 048 576`, at most `rm_cache_bytes = 16 MiB`), **deterministic eviction** by the logical clock `cache_clock` (incremented per lookup): least `last_used` first, ties by ascending key; **invalidation:** the key includes `program_hash`, `limits_hash` and `catalog_version`, a recompile or a changed limit drops the cache. **Isolation:** the cache belongs to one program of one tenant, is never shared across tenants, and its storage is zero-filled and generation-tagged on reuse (RGX-CRL-13). **Clones:** each clone has a **private view** over a frozen shared seed (like RGX-CLONE-08, RGX-CLONE-09: harvest at scale-down publishes a new immutable seed epoch). **Side channel:** a hit changes only the time of a search; the option `rm_cache = Off | On | PerCall` (default `On`) lets a caller who treats timing as secret disable persistence (`PerCall` keeps the volatile memory only).
- **RGX-FRZ-11** (MUST) **Cache never changes a result or an error.** Cache state (empty, warm, evicted, invalidated, hit or miss) **never** changes a span, a capture, an order, an error or the choice of a budget error: the **logical** step counter `bt_steps` charged for the budget (RGX-FRZ-12) is computed **as if every cache lookup had missed** (a pure function of the pattern and the haystack), while the **executed** steps saved by the cache are reported separately (`bt_steps_saved`); the cache only reduces executed work (speed and compute).
- **RGX-FRZ-12** (MUST) **Step budget and deterministic bail-out.** The lane runs under the **logical step budget** `bt_budget = ceil(frozen_kappa * beta(P) * (L + 1)) + 4 * beta(P)` (`frozen_kappa = 4`; a pure function of declared parameters and `L`); every instruction attempt, frame push, frame pop and `RUN` scan byte is one logical step. When `bt_steps` would exceed `bt_budget` the lane **abandons deterministically at that step** (`bt_bailouts++`, `bailed_out`), flushes everything (RGX-FRZ-14) and the **CDA engine runs the search from scratch** (or, for an RM program, the existing RM route and its budget error): the **total cost is at most `bt_budget + C_cda`**, so **the guarantee of the CDA design is never lost**. **Worst-case bound of the FROZEN lane:** `4 * beta(P) * (L + 1) + 4 * beta(P)` logical steps (plus `C_cda` after a bail-out); in the sound class the budget is not reached unless the failed-state memo is evicted (RGX-FRZ-09) or the classifier's `beta` was too optimistic (a defect that costs speed, not correctness).
- **RGX-FRZ-13** (MUST) **Self-clone.** A FROZEN search is **not chunk-splittable** (the stack is sequential): the planner treats a frozen program as class `SEQ` for one haystack (RGX-CLONE-15 (i)) and **one clone per haystack** for batches (RGX-CLONE-31); the lane's private memory (frames, trail, memo, run cache) counts in `M_clone` (RGX-AS-05). The routing is by the declared `target_size` and `work_budget_units` of RGX-AW-01 and the adaptive `k_cap` of RGX-AK-03 (`W` in the cost model is the adaptive `W`).
- **RGX-FRZ-14** (MUST) **Flush and cancellation.** On accept, fail, bail-out and cancel the lane **pops every frame, undoes the trail and clears the volatile memory immediately** (no sweep); the persistent cache is not flushed (it holds only pure facts) except by eviction, invalidation or program drop; a cancel (RGX-ASY-04) is checked every `4096` steps and at every `RUN` scan of `65 536` bytes; the lane yields (`$yield`) every `1 MiB` of input (RGX-ASY-05).
- **RGX-FRZ-15** (MUST) **Hyper-async classes.** A FROZEN search is COMPUTE for in-memory haystacks and its steps are preemptible (cooperative `$yield`, cancellation points of RGX-FRZ-14); the `*_parallel` entry points over a batch are ASYNC; there is no SYNC-GATE of its own; user code never touches `__pipeline__`.
- **RGX-FRZ-16** (MUST) **Python dialect.** Backtracking is native to CPython `re`; frozen-eligible `pyre` patterns include the Python-dialect programs that satisfy RGX-FRZ-02: for example `(a|b)\1`, `(\d{4})-\1`, `(?<=a)b+c`, `a(?!b)\w{50}`, atomic/possessive forms over disjoint classes, conditionals with a bounded branch; `(\w+)\s\1` is **not** eligible (the referenced group is unbounded, F7) and runs on the RM path. Results are CPython's.
- **RGX-FRZ-17** (MUST) **Strategy selection.** The classifier runs **at compile time**, after the analysis of RGX-AST-04 and before the ladder; the ladder of RGX-CDA-22 gains the rung **`0F`: FROZEN lane** (for `frozen = true` programs, before rung 1 if the whole pattern is not a literal alternation; rung 1 literal/Aho-Corasick keeps precedence for pure literal alternations); `Engine::Frozen` forces it (RGX-FRZ-01), `Engine::Cda` forces the CDA (test and tuning), `frozen_mode` selects the routing (RGX-FRZ-05); the choice is recorded as `engine_in_use() = Frozen`.
- **RGX-FRZ-18** (MUST) **Machine and coordinator.** The lane has the machine `regex_bt_fsm` of Section 8.12 (`idle -> armed -> exploring -> backtracking -> accepted | failed | bailed_out -> flushed -> idle`, each state its own `$struct: $state_*`, E4001); the coordinator gains the self-loop events `frozen_route` and `bt_bailout` (C23, C24).
- **RGX-FRZ-19** (MUST) **Options and statistics.** `RegexOptions`: `frozen_mode: FrozenMode {Off, Catalog, Analyzed} <- Catalog`, `frozen_gamma: f32 <- 2.0`, `frozen_kappa: f32 <- 4.0`, `k_la: u8 <- 1`, `u_max: u8 <- 6`, `bt_memo_cap: u32 <- 65536`, `bt_backref_cap: u32 <- 4096`, `rm_cache: RmCacheMode {Off, On, PerCall} <- On`, `rm_cache_cap: u32 <- 1048576`, `rm_cache_bytes: u64 <- 16777216`; statistics `frozen_routed`, `bt_steps` (logical), `bt_steps_saved`, `bt_bailouts`, `rm_cache_hits`, `rm_cache_evictions`, `rm_cache_bytes`.
- **RGX-FRZ-20** (MUST) **Diagnostics.** `ERR_RGX_NOT_FROZEN` (`E1-929000015`, forced lane on a non-frozen pattern; std `ERR_RE_UNSUPPORTED_FEATURE`) and `ERR_RGX_CATALOG_VERSION` (`E1-929000014`, a serialised program needs a newer catalog version); a bail-out is **not** an error; the budget error of an RM program after a bail-out is the unchanged `ERR_RE_COST_BUDGET_EXCEEDED`.

### 7.23.4 Catalog v1 (shape signatures)

Catalog entries are shapes for which the **offline vetting** (RGX-TST-38) showed `W / beta >= 8` under the default profile and all conditions F1-F7; the shapes below all use a **large** (`> 4095`) counted single-token run, because only then is the CDA's sparse `k_static` large enough (`>= 64` words) for the ratio of RGX-FRZ-04 to hold. A shape with a small or medium count (`(a|b)*a(a|b){200}`) is **not** in the catalog: the CDA is cheap there and the cost model refuses to route it.

| Entry | Shape (symbolic classes; literals only by length and class membership) | Why the CDA is expensive | Why backtracking is cheap (frozen conditions) | Example |
| :-: | :-- | :-- | :-- | :-- |
| FC1 | `Star(Class U) Lit(in U) RUN(Class U, large, large)` (K-th from last) | sparse counting state: `ceil(n / 64)` words per byte | one loop with a single-token body (unambiguous code), exit resolved by the literal, `RUN` macro, failed-exit interval memo | `(a\|b)*a(a\|b){5000}` |
| FC2 | `Lit Star(Class A) Lit RUN(Class B, large, large)` with `A`, `B` disjoint | sparse entry after literals | deterministic prefix, one loop with a disjoint exit, run macro | `key=[a-z]*:\d{5000}` |
| FC3 | `Assert RUN(Class A, small, large) Assert` (`\b\w{m,n}\b`) | sparse entry (assertion), `ceil(span / 64)` words | one macro per word boundary, run cache | `\b\w{5,100000}\b` |
| FC4 | `Lit RUN(Class A, large, large) Lit` | sparse entry after a literal | deterministic, one macro | `id=\w{5000}!` |

The catalog is **v1**; entries are added by new versions only (RGX-FRZ-05). A catalog entry is a **proposal**: the classifier (RGX-FRZ-02, 03) and the cost model (RGX-FRZ-04) always run and may refuse it.

## 7.24 The frozen set with online learning (tamper-proof, fragment-level, ranked)

**Owner clarification (2026-11-14, verbatim in substance), which replaces the static-catalog wording of Section 7.23.** "Frozen" means **frozen from users**: users can never edit the set or slow the engine through it; the engine itself **continuously learns** which fragments run at a lower cost on backtracking, adds them after proof, keeps the popular ones first (a ranking in the style of PageRank applied to patterns), stores **only the fragment where backtracking is much cheaper** (not the pattern), compares every new pattern against all fragments, and switches **directly** to the backtracking lane at pattern start; a new, unknown pattern starts the backtracking lane only when it has become expensive on the CDA for a given target, and if that lane finishes it is learned (online learning plus ranking for quality). **The question "is backtracking allowed beyond FROZEN patterns?" is ANSWERED (R3-RGX-60 closed): backtracking is allowed only for (a) fragments that are in the frozen set (seed, learned and certified, or tenant-private and certified), and (b) the bounded TRIAL run of RGX-LRN-15; nowhere else.**

Vocabulary: **snapshot** = the immutable, versioned, signed set at epoch `N`; **learner** = the internal sandboxed component that alone publishes epoch `N+1`; **fragment** = canonical shape of a sub-automaton (RGX-LRN-08); **strategy tag** = `BT`, `CRL`, `CRL_LKA`, `SWL`, `CONV` or `CDA` (Sections 7.25, 7.26); **tenant** = the isolation principal of the host (PENDING R3-RGX-76); **evidence** = a measured or simulated cost ratio, never a proof.

### 7.24.1 The set is frozen from users

- **RGX-LRN-01** (MUST) **Scope and strategy answer.** The set holds fragments for the strategies `BT` (Section 7.23), `CRL`, `CRL_LKA`, `SWL` (Section 7.25) and `CONV` (Section 7.26); a program uses a learned strategy only through a snapshot lookup (RGX-LRN-12) **and** the sound static analysis of that strategy (the entry proposes, the analysis disposes, RGX-FRZ-05). The catalog v1 of RGX-FRZ-05 is the **seed set** (epoch 0, RGX-LRN-04). `RegexOptions.frozen_mode` is `Off`, `Seed` (seed entries only, no learning), `Learned` (default: the snapshot, including learned entries), `Analyzed` (opt-in, RGX-FRZ-05); the previous value `Catalog` is a synonym of `Seed`. A separate option `learn_mode` (`Off`, `Private`, `Shared`; default `Shared`) controls whether the calls of a tenant may submit evidence (RGX-LRN-17); it never changes a result.
- **RGX-LRN-02** (MUST) **Immutable to users (tamper-proof).** No API, option, pattern, flag, environment variable, file or message lets user code (a) add, edit, reorder or delete an entry, (b) choose which snapshot epoch is used, (c) reach the learner's write path, queue internals, signing key or published snapshot file. Readers get an immutable snapshot by an **RCU-style atomic pointer swap** (a reader pins the epoch for the whole compile or search, an old epoch is freed after its last reader). The read-only API is `frozen_set_info() -> FrozenSetInfo { epoch, root_hash, entries, seed_entries, tenant_entries }` and `frozen_set_verify(bytes) -> Result[u64, RegexEngineError]` (checks a snapshot image without installing it). Patterns, haystacks and options influence the learner **only** through evidence records (RGX-LRN-17) whose content is a canonical shape plus counters, never user bytes.
- **RGX-LRN-03** (MUST) **Snapshot format.** An image is `header ‖ entries ‖ index ‖ signature`: header = magic, format version, `epoch: u64`, `parent_root: [u8; 32]`, `entry_count: u32`, `root: [u8; 32]`, `created_epoch_tick`; **entries** sorted by `fragment_hash` (16 bytes), each `{ fragment_hash, strategy: u8, level: u8, cert: Certificate, iface: Interface, score_q32: u64, stats: EntryStats, flags }` of at most **4 KiB**; **index** = open-addressing hash table over the entries (`O(1)` probe) plus a sorted array for iteration; **root** = Merkle root over leaves `SHA-256(0x00 ‖ entry)` and nodes `SHA-256(0x01 ‖ left ‖ right)` (an odd node is duplicated, the empty set has a fixed root); the **signature** covers `SHA-256(epoch ‖ parent_root ‖ entry_count ‖ root)` and is made with the engine key (vectors use HMAC-SHA-256, the engine uses a public-key signature, PENDING R3-RGX-66). A snapshot is a pure function of its entries and its epoch (TV-LI01..LI03).
- **RGX-LRN-04** (MUST) **Seed set.** The compiler ships a **seed snapshot** (epoch 0, `parent_root = 0^32`, built into the engine image, never loaded from a file): the fragments of catalog v1 (RGX-FRZ-05, 06: the four shapes FC1..FC4, strategy `BT`) and, for the other strategies, the fragments of the vectors TV-CP01..CP12 and TV-CA (strategy `CRL`), a small set of `CONV` shapes (single-token scans with a literal prefix). Seed entries are **pinned** (never evicted, never quarantined by the learner, counted in the capacity); their certificates are the offline proofs of RGX-TST-38/39.
- **RGX-LRN-05** (MUST) **Integrity, rollback protection, persistence.** The installed epoch is monotone: an image is accepted only if (1) the Merkle root and the signature verify, (2) `epoch > installed_epoch` (else `ERR_RGX_SNAPSHOT_ROLLBACK`, `E1-929000017`), (3) `parent_root == installed_root` (a fork or a gap is `ERR_RGX_SNAPSHOT_INTEGRITY`, `E1-929000016`). A failing image is **dropped**: the engine keeps the installed snapshot (at engine start the built-in seed set) and **no compile or search ever fails or changes because of a snapshot error**; the error is a diagnostic of the learner and of `frozen_set_verify` only. The installed epoch is stored in a sealed monotonic counter next to the signed image (PENDING R3-RGX-66). **Persistence:** the learner publishes the signed image by an atomic file replace through the registered file service of the standard library; **there is no SYNC-GATE of its own** (the replace is the only crossing; user code never touches `__pipeline__`, RGX-FRZ-15); on start the engine loads the newest valid image, else the seed.
- **RGX-LRN-06** (MUST) **Per-tenant private sets.** A tenant has a **private set** (same format, same signature scheme with a tenant-bound key, epoch counter of its own) that holds fragments certified by the learner but not yet admitted globally (RGX-LRN-22). Effective set of a tenant = `global snapshot ∪ private set`; a private entry is **never** visible to another tenant. Size limits: `tenant_entries_max = 1024`, `tenant_bytes_max = 1 MiB`; beyond them the lowest-score private entries are evicted (RGX-LRN-29).
- **RGX-LRN-07** (MUST) **Learner isolation.** The learner is an internal component outside the call path: it runs as a separate low-priority `$routine` group with its own memory and CPU budget (RGX-LRN-25), reads evidence only through a **write-only bounded submission ring** (one-way, drop-oldest, per tenant; the producer side is a non-blocking `try_push`), and publishes only through the atomic pointer swap of RGX-LRN-02. It never executes user patterns against user data: its validation inputs are **synthetic** haystacks generated from the class symbols of the fragment (RGX-LRN-19). A learner crash or stall changes nothing but the freshness of the snapshot.

### 7.24.2 Fragments, not patterns

- **RGX-LRN-08** (MUST) **Canonical fragment.** A **fragment** is a subtree window of the program's AST (after RGX-AST simplification): for the strategy `BT` and `CONV` the **repetition window** (a counted or unbounded run and up to two preceding siblings, RGX-FRZ-06); for `CRL` the **overshoot-prone alternation** that contains the prone loop (RGX-CRL-04); for `CRL_LKA` the **look-ahead body**; for `SWL` the **whole stream program** (hints only). **Canonicalisation** (a pure function): (1) character classes are replaced by **class symbols** numbered by first occurrence and the **Venn relation** between them (disjoint / nested / overlapping / equal / single scalar); (2) literals are abstracted to their **length and class membership** (which class symbols contain them) and whether they conflict as prefixes; (3) **counts** are replaced by the magnitude class `0, 1, small <= 255, medium <= 4095, large` and for `large` additionally by `ceil(log2)`; **unbounded** stays unbounded; (4) commutative nodes (alternations whose order does not change the priority semantics: alternatives with pairwise disjoint FIRST sets) are sorted by their node hash, ordered alternations keep their order; (5) group numbers are dropped, capture presence is a flag. **No user literal, class content, name or flag text is stored or hashed**: only the shape (TV-LC01..LC10).
- **RGX-LRN-09** (MUST) **Merkle-style hash and index lookup.** `H(node) = BLAKE3-128(domain ‖ kind ‖ params ‖ H(child_1) ‖ ... ‖ H(child_k))` computed **bottom-up in one pass**: `O(pattern size)` hash operations for all subtree fragments; the hash is **keyed with the engine's install key** (a grinding adversary cannot precompute collisions). Every candidate fragment hash is looked up in the snapshot index (`O(1)` expected): **a new pattern is compared against ALL entries at once, not pairwise**. Lookup order inside a pattern: largest fragments first; among entries with equal hash the strategy tags are listed by score (RGX-LRN-26).
- **RGX-LRN-10** (MUST) **Generalisation levels and similarity.** Each entry is stored at one of three levels: `L0` exact canonical form; `L1` counts bucketed to the magnitude class only (so `{5000}` and `{9000}` coincide); `L2` literals reduced to class membership only (so `a(a|b){n}` and `x(x|y){n}` coincide). A fragment is looked up at `L0`, then `L1`, then `L2`; an entry is **admitted at a level only if its certificate holds for every shape of the level** (the learner proves the certificate at the worst shape of the level, RGX-LRN-19). **Containment:** an entry matches a fragment of a larger pattern when its root hash equals a subtree hash (sub-automaton containment is exactly subtree equality of the canonical trees); partial overlap is not a match.
- **RGX-LRN-11** (MUST) **Certificate stored with each entry.** `Certificate { strategy, cls: u8 (soundness class), degree: u8 (static bound on the polynomial degree of the backtrack steps per start: 1 for BT and CONV entries, 0 for CRL), beta: u32, w_ref: u32, ratio_sim: [u32; 3] (simulated W/beta at three reference sizes, fixed point 1/16), ratio_obs: u32 (median observed evidence), evidence_n: u32, classifier_version: u16, learner_epoch: u64 }`. The soundness class comes from the static analyses (F1..F7 of RGX-FRZ-02 for `BT`; RGX-CRL-04 plus counter-freedom for `CRL`; the certificate of RGX-CONV-06 for `CONV`), never from the evidence.

### 7.24.3 Routing at pattern start

- **RGX-LRN-12** (MUST) **Routing at compile time.** After the analysis of RGX-AST-04 the engine (1) computes all fragment hashes (RGX-LRN-09), (2) probes the effective set, (3) for every hit evaluates the strategy's **sound static analysis on the whole program** (the BT lane runs the whole program, so a hit proposes a lane for the program, RGX-FRZ-05) and the cost model of RGX-CONV-11 (which includes `k_static`, `n_div * k_eff` and the per-byte work `W` against the fragment's certified cost), (4) picks the strategy by RGX-CONV-12 (precedence rule) and (5) records in the compiled program `strategy`, `route_epoch` (the snapshot epoch) and `route_fragments` (the hit hashes). A program that would stall the CDA is therefore routed **directly** to the lane (no wasted CDA work); otherwise it is compiled for the CDA. The lookup costs `O(pattern size)` independent of the set size and is the same whether it hits or not (RGX-LRN-24).
- **RGX-LRN-13** (MUST) **Re-check on epoch change.** A compiled program is re-checked **at most once per epoch and per program**, at the start of its next search, when `route_epoch != installed_epoch`: the stored fragment hashes are probed again (`O(#fragments)`, not a recompilation); if the route changes the volatile memory is flushed (RGX-FRZ-14), the persistent cache of the old lane is invalidated (RGX-FRZ-10, RGX-LRN-34) and `route_epoch` is updated; a serialised program (`to_bytes`) carries the routing as a **hint** only (it is recomputed against the current snapshot by `from_bytes`, RGX-FRZ-05).
- **RGX-LRN-14** (MUST) **Hits that cannot be used.** A fragment hit whose program fails the static analysis of the strategy (an exponential-risk context around the fragment, a counter in a `CRL` program, a stream for `CRL`, an unsupported feature for `CONV`) routes to the CDA; hybrid execution (the BT lane on one fragment inside a CDA program) is **not** provided (PENDING R3-RGX-67).

### 7.24.4 Trial and learning trigger

- **RGX-LRN-15** (MUST) **Trial trigger (logical).** A program that is **not** routed to a lane but is **statically eligible** for the `BT` strategy (the sound classifier accepts it, RGX-FRZ-02, 03) starts a **trial** during a CDA search when, at a block boundary (every `4096` bytes), the CDA's **logical cost counter** `c_cda(p) = (p + 1) * W` satisfies `c_cda(p) >= trial_floor` (default `2^22` units) **and** `c_cda(p) >= tau * (p + 1) * beta(P)` (default `tau = 4`; with `c_cda = (p+1) * W` this is `W >= tau * beta`: the program is predicted to profit). Everything in the trigger is a pure function of the program, the position and declared options: **the trial starts at the same byte on every machine** (TV-LT01..LT06; a program with `W < tau * beta` never starts one: TV-LT02). Unknown patterns whose CDA run stays cheaper than `trial_floor` never start a trial and cost nothing extra.
- **RGX-LRN-16** (MUST) **Race protocol (second lane, two-way logical-time messages).** At the trigger the BT lane starts **from the search start** on the same haystack on a second lane (a pooled `regex_bt_fsm`, RGX-FRZ-18, under the machine `regex_trial_fsm` of Section 8.14) and the two lanes exchange messages of the form `(epoch, tick, kind)` over two SPSC rings exactly as the CRL (RGX-CRL-07, 11): `demand`, `progress`, `finished(result)`, `cancel`. **First lane to finish wins in logical time:** each lane counts its own logical ticks (1 tick = 1 logical step of RGX-FRZ-12 or 1 unit of `W`); the winner is the lane with the **smaller logical finish time counted from the race start**, ties to the CDA; the physically earlier finisher supplies the result at once but the winner (statistics, evidence) is decided by the logical comparison. The **loser is cancelled and flushed immediately** (RGX-FRZ-14, RGX-CDA-FLUSH-01). The result is identical either way (RGX-FRZ-08); a BT lane that exceeds `bt_budget` bails out (`bt_bailouts++`) and the CDA simply continues. **Overhead bound:** the lanes advance in lockstep at one tick each, so the race costs at most `c_cda(remaining)` extra ticks: **total work `<= 2 * C_cda`** after the start, and the start happens only after `trial_floor` units.
- **RGX-LRN-17** (MUST) **Outcome and evidence.** When the BT lane finishes within `bt_budget` and its logical finish time is lower than the CDA's projected finish time, the call produces an **evidence record** `{ fragment_hashes, strategy: BT, ratio = C_cda / C_bt (fixed point), L_bucket = floor(log2 L), tenant_token, job_token, tick }` and `try_push`es it to the submission ring of RGX-LRN-07 (dropped silently when the ring is full: stat `learn_submit_dropped`). The record contains **no user bytes**. Evidence from a tenant with `learn_mode = Off` is never produced.
- **RGX-LRN-18** (MUST) **Trial is evidence, never proof.** A single successful trial proves nothing (an adversarial later input can make an unsound shape exponential): the record only **ranks** (RGX-LRN-26) and **triggers** the validation; admission requires the static gate of RGX-LRN-19. Negative tests: a lucky trial of `(a+)+$`, `(a|aa)+$`, `(x+x+)+y`, `(a*)*b` ... never produces an entry (TV-LN01..LN10).

### 7.24.5 Safety of learning

- **RGX-LRN-19** (MUST) **Admission gate.** The learner admits a candidate fragment only if **all** hold: **(G1) static soundness**: the sound analysis of the strategy accepts the fragment placed in its **worst-case context** (conservatively: adjacent to arbitrary unbounded loops with overlapping first sets; for `BT`: F1..F7 of RGX-FRZ-02 on the fragment plus a context abstraction, so that every program that contains the fragment **and** passes the whole-program classifier at routing time is covered); **(G2) simulated cost**: the learner builds a synthetic haystack from the class symbols at **three reference sizes** (`2^12, 2^16, 2^20`) and verifies `W / beta >= rho_adm` (default `4`, seed entries `8`, PENDING R3-RGX-64) and `bt_steps <= bt_budget` at all three; **(G3) quorum** (RGX-LRN-22) for the **global** set, none for the private set; **(G4) capacity and rate** limits (RGX-LRN-22, 29). Failure of G1 or G2 discards the candidate (stat `learn_rejected_static`, `learn_rejected_cost`). **The static certificate is the gate; the evidence only ranks.**
- **RGX-LRN-20** (MUST) **Budget and bail-out always on.** The BT lane **always** runs under the deterministic budget of RGX-FRZ-12 with bail-out to the CDA, **also for certified and seed entries**: a mis-certified entry can never cost more than `bt_budget + C_cda` per search (RGX-FRZ-12). The bail-out rate feeds the demotion of RGX-LRN-23.
- **RGX-LRN-21** (MUST) **Learner and routing never block each other.** Learning is asynchronous; a search never waits for the learner; a compile reads one pinned snapshot.
- **RGX-LRN-22** (MUST) **Poisoning defence.** (a) **Rate limit:** at most `submit_rate_tenant = 16` evidence records per `1024` searches of a tenant and `1024` per epoch per tenant are accepted; (b) **quorum / `k`-anonymity:** a fragment enters the **global** set only after `N_q = 3` distinct **qualified** tenants (account age `>= 16` epochs, `tenant_min_age`) and `J_q = 8` distinct jobs produced it over at least `2` distinct epochs, with at most `4` counted jobs per tenant; until then it lives only in the **private set** of each tenant that produced it; (c) **sybil resistance:** new tenants are rate-limited by the host (at most `2` per epoch, PENDING R3-RGX-76), unqualified tenants count `0` toward quorum and rank, the ranking is a **TrustRank** (RGX-LRN-27: teleport only to seed and quorum-admitted entries) so that a ring of mutually referencing fake fragments has rank `0` (TV-LP01..LP08, TV-LR03, LR06); (d) **admission delay:** a quorum-admitted entry is published `d_f = PRF(epoch_key, fragment_hash) mod 8` epochs later (deterministic per epoch key, RGX-LRN-24); (e) **removal only by the learner** (RGX-LRN-23).
- **RGX-LRN-23** (MUST) **Quarantine and demotion.** For every entry the engine counts routed searches `n_u` and bail-outs `n_b` (and, for lane strategies, cancel-not-worth events, RGX-LRN-CRL-10). An entry whose bail-out rate exceeds `1/16` over at least `64` uses, or whose observed benefit falls below `1 / margin` of the model (RGX-CONV-12), is **quarantined**: it is excluded from routing from the next epoch (programs are re-checked, RGX-LRN-13), and **removed** two epochs later if the condition persists. Only the learner removes or quarantines; a seed entry is only **disabled** for the strategy (flag), never removed. Demotion changes speed only.
- **RGX-LRN-24** (MUST) **Privacy and side channel.** The global set is **shape-level** (RGX-LRN-08, no literals); private sets are isolated (no cross-tenant lookup, key, cache or timing channel: the compile cache of RGX-CONV-25 and the recurrent cache of RGX-FRZ-10 are keyed per tenant). **Leakage statement:** an observer can learn from a speed difference at most the **bit "fragment `f` is in the global set"**, which holds only if `>= N_q = 3` qualified tenants produced it (**`k`-anonymity with `k = 3`**) and which changes at most once per fragment per epoch; the admission delay (RGX-LRN-22 (d)) hides the exact submission epoch (TV-LX01..LX06). **Mitigations:** coarse thresholds (`trial_floor`, `rho_adm`), epoch-quantised publication, `learn_mode = Off` and `rm_cache = PerCall` for callers that treat timing as secret; the lookup costs the same on a hit and a miss (`O(pattern size)`, no early exit).
- **RGX-LRN-25** (MUST) **Learner resource limits.** CPU share `learner_cpu_percent = 2`, memory `learner_memory = 64 MiB` (queues `32 MiB` globally, `256 KiB` per tenant), validation work per epoch `<= 2^28` logical units; exceeding a limit pauses the learner until the next epoch (stat `learner_throttled`); the submission ring drops the oldest records. Learning never blocks searching (RGX-LRN-21).

### 7.24.6 Ranking (the "page ranking" of patterns)

- **RGX-LRN-26** (MUST) **Quality score.** For an entry `f` at the end of an epoch: `S_f = (30 * PR^_f + 25 * U^_f + 25 * B^_f + 10 * R_f + 10 * C^_f) / 100 * (1 - min(1, 16 * bail_f))`, where `PR^` = TrustRank of RGX-LRN-27, `U^` = usage (searches routed by the entry, **per-tenant capped** at `16` per epoch, normalised by the maximum), `B^` = **measured benefit** (cost saved: `sum (C_alt - C_chosen)` in logical units for `BT`, rescans avoided minus lane cost for `CRL`, verdict-bit memory saved for `CRL_LKA`, setup plus steps plus memory units saved for `CONV`, RGX-LRN-CRL-19, RGX-CONV-20; normalised on a log scale), `R_f = 2^(-age / 8)` with `age` = epochs since the last use (recency decay), `C^` = certificate strength (`degree`, `ratio_sim`), `bail_f` = bail-out (or not-worth) rate. `S` decides **retention**, the **lookup order** of candidates (RGX-LRN-09) and the placement of the top `1024` entries in the fast tier (RGX-LRN-30). Seed entries have `S = infinity` (pinned). Reference values: TV-LK01..LK05.
- **RGX-LRN-27** (MUST) **Graph and iteration.** Nodes = fragments (seed, global, candidates). **Edges** `g -> f` with weight `w` mean "`g` contains or reuses `f`" (**containment**: `f` is a canonical subtree of `g`) or "`g` and `f` co-occurred in at least `2` distinct qualified tenants' programs" (co-occurrence, weight `min(count, cap_t)` with a per-tenant cap of `1`); a fragment gains rank from the popular fragments or patterns that contain or reuse it. The iteration is **TrustRank**: `r' = (1 - d) * t + d * (P^T * r + dangling * t)` with damping `d = 0.85`, `P` the row-stochastic edge matrix (`w_gf / out(g)`), `dangling` the rank mass of nodes without out-edges, and the **teleport vector `t`** = `1/2` uniform over seed and quorum-admitted entries `+ 1/2` normalised capped usage; `r_0 = t`; **24 fixed iterations** (no early exit), in **Q32.32 fixed-point integer arithmetic**, nodes in sorted-hash order: the scores are **bit-identical on every machine** (TV-LR01..LR06). Complexity `O(24 * (n + m))` per epoch. A ring of fake fragments that only reference each other receives `0` (their only entry is the teleport, which excludes them), TV-LR03, LR06.
- **RGX-LRN-28** (MUST) **Epoch schedule and capacity.** The learner works in **epochs**: validate, rank, evict, publish. An epoch closes after `epoch_submissions = 4096` accepted submissions or `epoch_ticks` logical learner ticks (production may add a wall-clock bound of `600 s`, which changes only the freshness of the snapshot); capacity `global_entries_max = 65 536` entries / `64 MiB`; **eviction** removes entries with the lowest score down to `floor(0.9 * capacity)` (hysteresis), a **new entry is on probation for 2 epochs** (cannot be evicted, to avoid admit/evict thrash), ties are broken by the lower fragment hash (total order), a quarantined entry is evicted first. Seed entries count toward capacity but are never evicted (TV-LE01..LE04).
- **RGX-LRN-29** (MUST) **Per-tenant sets.** The same score and eviction apply to private sets with their limits (RGX-LRN-06); an entry that reaches quorum is **promoted** to the global set at its delayed epoch and removed from the private sets.
- **RGX-LRN-30** (MUST) **Placement.** The top `1024` entries by score are mirrored in a small direct-mapped table in the fastest memory tier that holds it (the lookups of hot fragments hit it first); the rest sit in the index. Placement changes speed only.

### 7.24.7 Determinism

- **RGX-LRN-31** (MUST) **Determinism rule.** **Strategy choice, routing, learner state, snapshot epoch, exploration and every cache MUST NEVER change a result, a capture, an order, a diagnostic, an error or the choice of a budget error**: the learned set changes **speed** (and `engine_in_use()` and the statistics) only. Measured time and compute MAY feed the learner's trigger of publication, ranking and routing hints, because they only change speed; **inside one call every decision that could be observable is a logical counter** (RGX-LRN-15, 16, RGX-CONV-14).
- **RGX-LRN-32** (MUST) **Engine-independent model meter (budget errors).** Budget-error decisions (`ERR_RE_COST_BUDGET_EXCEEDED`, the budgeted route of RGX-BMB-03, RGX-AW-04) use the **model meter** `M(P, h, p_end) = (p_end + 1) * W(P)` with the **static** per-byte work `W(P)` of RGX-AK-05 and `p_end` the **scan end of the search** (the end offset of the reported match, or `L` when no match is found): an error is raised iff `M > search_work_budget`. `p_end` is a function of the result, so it is **identical whichever engine produced the result** (CDA, BT lane, CONV, CRL, race): a BT or CONV run charges the meter **as the CDA would have**, never its own steps; its own steps are charged to `bt_budget` / `conv_budget` only, and exceeding them is a bail-out, never an error. Equivalence with the existing RM counter of RGX-RMM-* is PENDING R3-RGX-68.
- **RGX-LRN-33** (MUST) **Deterministic test mode.** `learn_mode = Test(seed: u64)` makes the learner a pure function: epochs advance **only** by explicit calls of the test hook `learner_step(n)` (n submissions), the validation uses the seeded generator, the PRF key of RGX-LRN-22 (d) is derived from the seed, tenants are logical ids; the snapshot root after a fixed submission script is reproducible (TV-LD10). Test mode is available only in test builds (`$cfg(test)`).
- **RGX-LRN-34** (MUST) **Memory integration.** Volatile (per-search) and recurrent (per-program) memories are those of RGX-FRZ-09, 10; their keys contain `(program_hash, limits_hash, strategy, snapshot_epoch_class)` where the **epoch class** changes only when the program's **route** changes (not at every epoch); on a route change the volatile memory is flushed and the recurrent cache of the old lane is invalidated; a newly routed lane starts with an empty cache. Cache state never changes a result (RGX-FRZ-11).

### 7.24.8 Interplay, API and diagnostics

- **RGX-LRN-35** (MUST) **Adaptive `k` and spawn.** The routing cost model uses the **adaptive** `W` (RGX-AK-05) and `k_cap`, so a fragment learned for a big `k_static` stays correct when the declared budgets change (the router recomputes, the entry does not store `W`, only `w_ref` for ranking). The trial lane and the learner never use a clone spawn slot of the job: a race lane counts in `M_clone` of RGX-AS-05 and obeys the same `clone_cap`; if the cap does not allow a second lane the trial is skipped (no evidence).
- **RGX-LRN-36** (MUST) **Python dialect.** The learned set is dialect-neutral at the shape level; for `pyre` programs routing obeys RGX-FRZ-16 and RGX-CONV-16; results are CPython's.
- **RGX-LRN-37** (MUST) **Machines.** `regex_learner_fsm` (Section 8.13), `regex_trial_fsm` (Section 8.14) and, for `CONV`, `regex_conv_fsm` (Section 8.15); coordinator events `route_recheck`, `trial_race_start`, `explore_start`, `conv_route`, `conv_bailout`, `crl_eager_arm` (Section 8.8, C25..C30).
- **RGX-LRN-38** (MUST) **Diagnostics.** `ERR_RGX_SNAPSHOT_INTEGRITY` (`E1-929000016`) and `ERR_RGX_SNAPSHOT_ROLLBACK` (`E1-929000017`) are returned by `frozen_set_verify` and logged by the learner; they are **never** returned by `compile` or a search (RGX-LRN-05); there is no std mapping.
- **RGX-LRN-39** (MUST) **Options and statistics.** `RegexOptions`: `frozen_mode: FrozenMode {Off, Seed, Learned, Analyzed} <- Learned` (value `Catalog` kept as an alias of `Seed`), `learn_mode: LearnMode {Off, Private, Shared, Test(u64)} <- Shared`, `trial_floor: u64 <- 4194304`, `trial_tau: f32 <- 4.0`; statistics: `snapshot_epoch`, `route_epoch`, `route_rechecks`, `learn_submitted`, `learn_submit_dropped`, `trial_started`, `trial_cda_won`, `trial_bt_won`, `trial_bailed`, `trial_overhead_units`, `fragment_hits`, `quarantined_hits`, `learner_throttled` (the learner's own counters are in `FrozenSetInfo`).
- **RGX-LRN-40** (MUST) **What this section supersedes.** RGX-FRZ-05 (the static catalog: now the seed set and the lookup), RGX-FRZ-06 (the shape signature is the `L0` canonical form of one repetition window) and the wording of RGX-FRZ-17 (rung `0F` is taken when the effective set proposes `BT` and the analysis accepts); R3-RGX-60 is **answered** (backtracking only for frozen-set fragments plus the bounded trial), R3-RGX-62 is amended (the catalog is the seed; `Analyzed` stays an opt-in).

> **PENDING CONVENTION (R3-RGX-63)**: learner defaults (`N_q = 3`, `J_q = 8`, 4 counted jobs per tenant, `tenant_min_age = 16` epochs, epoch size `4096` submissions, delay modulus `8`, rate limits, capacities). **(R3-RGX-64)**: `trial_floor = 2^22`, `trial_tau = 4`, `rho_adm = 4`. **(R3-RGX-65)**: score weights `30/25/25/10/10`, damping `0.85`, recency half-life `8` epochs, `24` iterations. **(R3-RGX-66)**: signature algorithm and key custody (public-key signature in the engine, HMAC only in the vectors), the sealed monotonic counter, which registered file service persists the image. **(R3-RGX-67)**: hybrid execution of a BT fragment inside a CDA program (not provided). **(R3-RGX-68)**: equivalence of the model meter with the RM counter. **(R3-RGX-76)**: what a tenant and a job are, account age and the sybil rate limit, as defined by the host.

## 7.25 Learning the reverse lanes (strategy-tagged entries, RGX-LRN-CRL)

**Owner extension (2026-11-14, verbatim in substance):** extend the same learning mechanism to the **additional FSA built from part of the main states, in reverse, parsing the target in reverse** (the companion reverse lane of Section 7.17 and its look-ahead and stream variants of Sections 7.21, 7.22): the engine learns which tail fragments are overshoot-prone, arms the lane **eagerly at the start** when a compiled program contains a learned fragment, and learns when the lane was **not worth it** so that it stops re-arming it. Everything of Section 7.24 (snapshot, tamper-proofing, ranking, quorum, privacy, determinism) applies unchanged; this section adds the strategy-specific parts.

### 7.25.1 Entries of the reverse strategies

- **RGX-LRN-CRL-01** (MUST) **Strategy tags.** Every entry carries `strategy in { BT, CRL, CRL_LKA, SWL, CONV, CDA }` (RGX-LRN-03): `CRL` = reverse partial lane for overshoot-prone iteration (Section 7.17); `CRL_LKA` = reverse look-ahead verdict lane (Section 7.21, BOMB-35); `SWL` = stream window lane hints (Section 7.22, BOMB-36); `CDA` = **negative** entry (the CDA default, with a `NOT_WORTH` flag, RGX-LRN-CRL-10). Several entries with different tags may share one fragment hash; the router chooses by RGX-LRN-CRL-13.
- **RGX-LRN-CRL-02** (MUST) **Fragment and interface description.** The fragment of a `CRL` entry is the **canonical shape of the overshoot-prone tail** `T` (RGX-CRL-04), not the whole pattern: the alternation node that holds a prone loop plus everything reachable from it up to `Match`, canonicalised by RGX-LRN-08 with the **canonical node numbering** (pre-order of the canonical tree). The entry stores an **`Interface`** with: `rev_states` (bitmap of the tail states in canonical numbering), `rev_edges` (the **reversed** transition list `(q', q, class_symbol)` of the tail, already edge-reversed, in priority order of the forward successors), `iface` (canonical ids of the interface states `I_T`), `acc` (the canonical ids with an edge to `Match`), `block_hint_log2` (block size hint `B = 2^h`, clamped to `[4096, memory_budget / 8]`) and `checkpoint_words = |T|`. The fragment of a `CRL_LKA` entry is the **look-ahead body** with `rev_states`/`rev_edges`/`iface` of the body and `|A|`; of a `SWL` entry the whole stream program with `window_hint = Wn`.
- **RGX-LRN-CRL-03** (MUST) **Certificate per strategy.** `CRL`: **counter-free, regular, in-memory, with a non-empty proper tail** (RGX-CRL-01, 04), `degree = 0`, lane work bound `<= 2 * (L - pos_arm) * W_T` (RGX-CRL-14) and call bound `rescan + crl_planned <= 4 * L + 4096` (RGX-CRL-10); `CRL_LKA`: regular, capture-free, `max_len = infinity` look-ahead body, time `<= 2 * L * W_A`, space `2 * sqrt(m_mat * L * |A|)` bits (RGX-LKA-03); `SWL`: counter-free program with the eligibility of RGX-SWL-01, hints only. The class is derived from the **static analysis**, never from evidence.

### 7.25.2 Learning loop

- **RGX-LRN-CRL-04** (MUST) **Learning the `CRL`.** A call whose companion lane was **lazy-armed** (RGX-CRL-03) and **finished** (reached `exhausted`, RGX-CRL-17) is evaluated at its end by the **worth test** of RGX-LRN-CRL-05 on **logical counters**; if the lane was worth it the tail fragment (and its interface description) is submitted to the learner with strategy `CRL` (same evidence record as RGX-LRN-17 plus `rescan_avoided`, `crl_planned`, `arm_index k`). A lane cancelled by the main lane is **not** evidence for the positive set (it feeds RGX-LRN-CRL-10).
- **RGX-LRN-CRL-05** (MUST) **Worth test.** `rescan_avoided = rescan_forward_model - rescan_at_arm` where `rescan_forward_model` is the forward-only rescan of the call computed by the **model meter** from the counters of RGX-CRL-02 (a pure function of the program and the haystack) and `rescan_at_arm` the rescan before the arm; the lane is **worth it** iff `rescan_avoided >= 4 * crl_planned` (`crl_worth = 4`, PENDING R3-RGX-69). Both sides are logical counters: **the same test gives the same answer on every machine** (TV-RB01a..RB04a: for `a+b|a` over `a^(2^20)` the lane was armed after match `1`, avoided `549 754 241 025` reads against a planned `2 097 150`).
- **RGX-LRN-CRL-06** (MUST) **Admission gate.** As RGX-LRN-19 with **(G1)** the sound static eligibility analysis of RGX-LRN-CRL-03 (counter-free, in-memory, regular, a non-empty proper tail `T`): **ineligible programs are never admitted as `CRL`**: counted repetitions, back-references (RM), streams, programs with no prone loop, programs whose tail is the whole program (eager backward mode of RGX-BMB-02 applies instead), look-ahead with captures (TV-RD05..RD12); **(G2)** the simulated cost: the learner generates the overshoot pattern of the fragment (a haystack of the loop class of length `2^12, 2^16, 2^20`) and checks the planned lane charge `<= 4 * L + 4096`, `rescan_avoided >= 4 * crl_planned` on all three sizes; (G3), (G4) as RGX-LRN-19. Trial success only ranks.
- **RGX-LRN-CRL-07** (MUST) **Learning `CRL_LKA`.** When a look-ahead verdict lane (RGX-LKA-01) completes within its time bound and the saved resource (verdict-bit memory `L` bits vs the lane's `2 * sqrt(L * |A|)` bits, or sub-run work `L * W_A` repeated) exceeds `4 *` its cost, the look-ahead body is submitted as `CRL_LKA` after the static gate (regular, capture-free, `max_len = infinity`).
- **RGX-LRN-CRL-08** (MUST) **`SWL` hints.** The window lane (Section 7.22) needs no learned eligibility (RGX-SWL-01 is static); learned `SWL` entries store only **hints** (`window_hint` in `[2 * max_match_len, memory_budget / 4]`) obtained from the observed rescan ratio; a hint outside the range is ignored. Hints change speed only (RGX-SWL-02: results do not depend on `Wn`).

### 7.25.3 Direct (eager) arming and negative learning

- **RGX-LRN-CRL-09** (MUST) **Routing at start (eager arm).** At compile time a program with a hit on a `CRL` fragment (RGX-LRN-12), that passes the static eligibility of the **whole** program, gets `arm_k = 0` and `eager = true` in its compiled form (with `route_epoch`, RGX-LRN-12): the first iterating search **arms the lane at once**, with no counter wait and no forward rescans: the lane is borrowed from the pool, its **reversed tail tables are instantiated from the entry** (canonical ids mapped to the program's state ids and class symbols mapped to its class sets, `O(|T| + classes)`, no reversal pass and no re-analysis), and the main lane switches to lookups after the **planned logical tick** `t_star = ceil(L_remaining / crl_speed)` (RGX-CRL-08). Programs with a hit on a `CRL_LKA` fragment arm the look-ahead lane at once (RGX-LKA-11, mode `lka`). A tenant with `companion_lane = false` never arms (RGX-CRL-18).
- **RGX-LRN-CRL-10** (MUST) **Negative learning (`NOT_WORTH`).** When the main lane cancels the lane for **density, small remaining region or cost** (RGX-CRL-09 (i)-(iii)) the call records a **strike** for the fragment: `strikes += 1`, `ttl = min(64, 8 * 2^(strikes - 1))` epochs, `until = epoch + ttl`; while `epoch < until` a program with a hit does **not** arm eagerly (it falls back to lazy arming under the hysteresis of RGX-CRL-03, so the first arm is still counter-driven). An external cancel (clone scale-down, steal, job cancel, RGX-CRL-09 (iv)) creates **no** strike. A lazy run that was worth it **clears** the strikes. The state is shape-level and per tenant; the global set holds a `CDA`-tagged `NOT_WORTH` entry only after the quorum of RGX-LRN-22 (TV-RN01..RN06). It **complements** the arm/cancel hysteresis (`crl_max_arms = 3`, thresholds `x4`): hysteresis bounds thrash inside one call, `NOT_WORTH` across calls.
- **RGX-LRN-CRL-11** (MUST) **Eager arm that no longer pays.** An eager arm cancelled for density or cost counts a strike like a lazy one; its logical cost is bounded by `crl_planned <= 2 * L` charged once (RGX-CRL-10), so a wrong eager arm costs at most `2 * L + L / crl_speed` reads and then the lazy discipline applies (register BOMB-64).
- **RGX-LRN-CRL-12** (MUST) **Stale snapshot.** Eager arming reads the snapshot pinned at compile time; if the entry was quarantined since, the **re-check at the next search** (RGX-LRN-13) clears `eager`; a program compiled with an entry that is later evicted keeps working (the lane tables were instantiated, nothing refers to the entry).

### 7.25.4 Precedence among strategies and combination

- **RGX-LRN-CRL-13** (MUST) **Precedence for one program.** Candidate strategies come from the fragment hits (RGX-LRN-12) and the static analyses; the router of RGX-CONV-12 chooses by the **weighted cost** `J` of RGX-CONV-11 among the eligible ones; **tie-break** `CDA > CRL > BT > CONV` (the most robust first). `BT` and `CRL` are **mutually exclusive on one program**: the BT executor needs the sequential order of one lane and runs the **whole** program (RGX-FRZ-01); a BT fragment (it contains a counted run) makes the program non-counter-free, which excludes `CRL` by RGX-LRN-CRL-03 (TV-RE07). `CRL` (tail) and `CRL_LKA` (look-ahead body) on **disjoint regions** may be combined: up to `crl_lanes_max = 2` lanes (modes `tail` and `lka` of RGX-LKA-11), budgets added in the unified budget (RGX-CRL-10); `CRL` and `CONV` are alternatives on the same fragment (an iterating call over an overshoot-prone program is charged `(L + 1)^2 / 2` on `CONV`, RGX-CONV-11); `SWL` applies to streams only, `CRL` to in-memory haystacks only (TV-RE09).
- **RGX-LRN-CRL-14** (MUST) **Chosen by the cost model.** When two lane strategies are both eligible the lower `J` wins; equal `J` goes by the tie-break; the choice is a pure function of declared parameters, the snapshot and the learned gains (RGX-CONV-13), recorded in `strategy`.

### 7.25.5 Reverse-direction details

- **RGX-LRN-CRL-15** (MUST) **The partial reverse automaton.** Let `T` be the tail (RGX-CRL-04) of the forward program graph `G` and `I_T` its interface. The **reversed tail** `R_T` has the states `T ∪ { ACC }`, where `ACC` stands for `Match`; for every forward edge `q -c-> q'` with `q, q' in T` (or `q' = Match`, `q' = ACC`) it has the **reversed edge** `q' -c-> q` (epsilon edges are reversed too); **start and accept are swapped**: the reverse run starts at `ACC` and *accepts* at the states of `I_T`; head states (outside `T`) are not reversed and cost nothing. The lane **evaluates** `R_T` right to left with the recurrence of RGX-BMB-02: `B_p[q]` = the end of the best path of the tail from `q` at position `p`; **`B_p[e]` for `e in I_T` is the interface value** used by the main lane at the entry (RGX-CRL-06). The forward states keep their identity (the reversed program of RGX-NFA-10 is not used); a learned entry stores `R_T` already reversed in canonical numbering (RGX-LRN-CRL-02) so that nothing is derived at start.
- **RGX-LRN-CRL-16** (MUST) **Priority (leftmost-first) in reverse.** The reversed evaluation does **not** reorder alternatives: for each `q` the value `B_p[q]` is the end of the **first successful path in forward priority order** (successors of `q` examined in the priority order of RGX-SEM-01, the first defined value wins, RGX-BMB-02); this is the all-matches summary semantics of RGX-BMB-02/03, so the main lane resolves every entry with a lookup and reports exactly the matches of the forward iteration (RGX-CRL-12). Empty-match and adjacency handling stay in the unchanged iteration loop (RGX-CRL-15).
- **RGX-LRN-CRL-17** (MUST) **Parsing the target in reverse (blocks, scalars, checkpoints).** The lane walks **right to left** over blocks of `B` bytes; a block boundary is always moved **left to the nearest scalar start** (a byte with `(b & 0xC0) != 0x80`, at most 3 bytes back), so a block never splits a UTF-8 scalar; a scalar ending at `p` is decoded by stepping back over at most 3 continuation bytes (a `str` is valid UTF-8 by construction; in bytes mode every byte is a scalar). The lane stores the **checkpoint** (`|T|` words) at each block boundary, recomputes the interface table `B_p[e]` of one block from its checkpoint on demand and keeps at most `m_mat = 2` materialised blocks (RGX-CRL-05, RGX-LKA-02).
- **RGX-LRN-CRL-18** (MUST) **Messages and logical time.** The lanes talk through the two SPSC rings of RGX-CRL-07 with `(epoch, block)`: **demand** (main to lane: the next block needed), **summary** (lane to main: a block's interface table, a late summary of an old epoch is dropped, RGX-CRL-11), **cancel** (main to lane: stop at the next block boundary and flush, RGX-CRL-09), **failed**. With an **eager arm** the arm tick is `t_arm = 0` and the planned completion tick `t_star = ceil((L - pos) / crl_speed)`; the main lane keeps iterating forward only until `t_star` (overlap reads `<= (L - pos) / crl_speed`), then reads only lookups. Nothing depends on wall-clock time.
- **RGX-LRN-CRL-19** (MUST) **Benefit term for the ranking.** `B_f` of RGX-LRN-26 for `CRL` is `rescan_avoided - crl_planned` (bytes of rescan avoided minus the lane's own planned reads), for `CRL_LKA` it is `L - 2 * sqrt(L * |A|)` bits of verdict memory saved plus the sub-run work avoided, for `SWL` the avoided rescans; all in logical units accumulated per epoch, `log`-normalised.
- **RGX-LRN-CRL-20** (MUST) **Shorter startup.** An eager arm costs `O(|T| + classes)` to instantiate the cached reversed tables (no reachability pass, no reversal, no `T`/`I_T` analysis), the lane object comes from the **pool** with generation tags (RGX-CRL-13), the checkpoint slab is sized from the entry's `block_hint_log2`; the flush rules are unchanged: **flush on cancel** at the next block boundary (freed and zero-filled on reuse, RGX-CRL-13) and the per-search reuse rules of RGX-CRL-13 apply (no residue between searches or tenants).

### 7.25.6 Safety, determinism, interplay

- **RGX-LRN-CRL-21** (MUST) **Determinism.** Eager arm, lazy arm, `companion_lane` off, a lane cancelled at **any** block boundary or tick, the eager backward mode, the forward iteration, and **any learner state** (empty, seeded, random, quarantined) yield **identical** matches, order, empty-match handling, captures, errors and budget-error decisions (RGX-CRL-12 extended; tests RGX-TST-40: TV-RA01..RA13). The budget decision follows the model meter of RGX-LRN-32: a call fails with a budget error iff the eager backward mode does not fit `memory_budget` and the forward rescan exceeds `4 * L + 4096`, a function of the program, the haystack and the options only (RGX-CRL-10, 21): an eager arm never raises a budget error where the lazy call or the lane-off call succeeds, because on refusal the main lane falls back to the eager backward mode when it fits.
- **RGX-LRN-CRL-22** (MUST) **Epoch change.** A program compiled without a `CRL` entry that is published at the next epoch is re-checked at its next search (RGX-LRN-13) and arms eagerly from then on; a program whose entry was quarantined returns to lazy arming; both keep their results (TV-RF01..RF08).
- **RGX-LRN-CRL-23** (MUST) **Ranking, admission, privacy, poisoning unchanged.** Per-tenant quarantine and private sets, the `k`-anonymity quorum for the global set, rate limits, shape-level storage, TrustRank scoring with the strategy benefit term of RGX-LRN-CRL-19, eviction with probation, demotion when the benefit degrades (bail-out replaced by the not-worth rate `strikes / arms`) are those of RGX-LRN-19..30; fake `CRL` fragments of a sybil ring receive rank `0` (TV-LR03).
- **RGX-LRN-CRL-24** (MUST) **Self-clone and chunks.** Unchanged from RGX-CRL-19: a clone owns its lane; chunk-local iterations never arm; only the coordinator's sequential iteration (and its repair) arms, eagerly or lazily.
- **RGX-LRN-CRL-25** (MUST) **Machine.** The lane machine `regex_crl_fsm` of Section 8.11 is unchanged except that the event `arm` of the transition `idle -> armed` carries the field `origin in { lazy, eager }` and the new coordinator event `crl_eager_arm` (C27) is a self-loop of `running`; the trial race uses `regex_trial_fsm` (Section 8.14).
- **RGX-LRN-CRL-26** (MUST) **Options and statistics.** `RegexOptions`: `crl_learn: bool <- true`, `crl_worth: u32 <- 4`, `crl_notworth_ttl: u32 <- 8`, `crl_notworth_cap: u32 <- 64`, `crl_lanes_max: u8 <- 2`; statistics: `crl_eager_arms`, `crl_lazy_arms`, `crl_not_worth_blocks`, `crl_strikes`, `crl_instantiate_units`.
- **RGX-LRN-CRL-27** (MUST) **No new unsoundness.** A learned `CRL` entry can only change **when** the lane arms; the lane's output is the unchanged recurrence of RGX-BMB-02; a wrong, stale or hostile entry therefore costs at most the planned charge of RGX-LRN-CRL-11 and never a wrong result (property RGX-TST-40 (c)).
- **RGX-LRN-CRL-28** (MUST) **Look-ahead details.** For `CRL_LKA` the reversed body `R_A` is built the same way (RGX-LRN-CRL-15) with `ACC` = accepting states of `A`; the verdict `v[p] = [start in R_p]` is computed right to left with block checkpoints (RGX-LKA-02); negative look-ahead inverts the bit; look-ahead with captures is not eligible.

> **PENDING CONVENTION (R3-RGX-69)**: `crl_worth = 4`, `NOT_WORTH` TTL `8..64` epochs with doubling, `crl_lanes_max = 2`, eager arm only when the whole program passes the static eligibility. **(R3-RGX-70)**: certificates of `CRL_LKA` and the hint-only role of `SWL` entries.

## 7.26 The conventional strategy CONV (lean sequential backtracking)

**Owner extension (2026-11-14, verbatim in substance):** extend the learned set to the **conventional old way**, "just like Python's `re` library", which for some patterns and targets is cheaper in compute, memory or time than every method above: tiny patterns, short targets, one-shot use (the compile of the CDA costs more than the whole match), literal-prefix and charset-first patterns, single-token repeats (tight loops), simple anchored patterns. **Conflict handled explicitly:** Section 7.23 states that the BT-FSA lane is the only place where a backtracking executor exists. This section **adds a second scoped exception**: backtracking exists in exactly **two** executors, the **BT-FSA lane** (memoising, FSA-based, RGX-FRZ-07) and the **CONV lane** (lean, opcode VM, no automaton, no memo); both run only where RGX-FRZ-01 / RGX-CONV-01 allow, both under a deterministic step budget with bail-out to the CDA. Everywhere else the earlier rules ("no backtracking") hold.

### 7.26.1 The engine

- **RGX-CONV-01** (MUST) **Scope and override.** The strategy `CONV` runs a **compact opcode program** with an **explicit stack** (no recursion) and fast paths, in the style of CPython `re` (`sre`). It is used only when the router (RGX-CONV-12) chooses it, or `Engine::Conv` forces it; it is eligible only where it is **safe** (RGX-CONV-06). It implements the semantics of the Vetra default dialect; under the Python dialect its **observable behaviour is exactly CPython's** (RGX-CONV-16). `Engine::Conv` on an ineligible program or input is `ERR_RE_UNSUPPORTED_FEATURE` at compile time or call time; the router never returns an error for a program it cannot route to CONV (it chooses another strategy).
- **RGX-CONV-02** (MUST) **Opcode set.** `LITERAL c`, `NOT_LITERAL c`, `ANY`, `IN set` (class bitmap for ASCII plus a sorted range table for other scalars; case folding as in the CDA), `AT kind` (`BEGINNING`, `BEGINNING_STRING`, `END`, `END_STRING`, `BOUNDARY`, `NON_BOUNDARY`), `SPLIT target` (push an alternative) with `JUMP target` (BRANCH is a chain of `SPLIT`/`JUMP`), `REPEAT_ONE lo hi set` and `MIN_REPEAT_ONE lo hi set` (**tight loops** for single-token bodies: the greedy form scans the maximal run, then backs off one position at a time; the lazy form extends one position at a time), the general loop `REPEAT_INIT r`, `REPEAT_CHECK r lo hi greedy exit`, `REPEAT_NEXT r head` (counters in registers `r`; an iteration that consumed nothing ends the loop), `MARK n` (capture boundary), `GROUPREF g`, `ASSERT exit` / `ASSERT_NOT exit` with `ASSERT_END` (look-ahead, run in a barrier frame on the same stack), `SUCCESS`; failure is the empty stack. Listings of 15 patterns with step counts: TV-CV01..CV15.
- **RGX-CONV-03** (MUST) **Compilation is `O(pattern size)` with no automaton.** The compiler is one pass over the AST emitting opcodes; it builds **no** NFA/DFA, performs **no** `k_static`/fork/entry-class analysis, allocates **no** fork store, volatile memory or trace and only performs the cheap safety check of RGX-CONV-06 and the info block of RGX-CONV-04. Setup cost `S_conv = 8 * ops` units against `S_cda = 4096 + 64 * nodes + 8 * k_words` (RGX-CONV-11): `S_conv << S_cda`.
- **RGX-CONV-04** (MUST) **Info block and search fast paths.** The program header holds the **literal prefix** (leading `LITERAL`s), the **first-byte set** (first op `IN`/`LITERAL`/`REPEAT_ONE` with `lo >= 1`), `min_width` / `max_width`, and the anchor flag. `search` skips candidate starts with: a prefix `find` (Boyer-Moore-Horspool style, one logical step per 16 bytes skipped), else the first-byte set scan (one step per 8 bytes), and starts only at position `0` for `AT BEGINNING`; the `REPEAT_ONE` loop uses the **next-literal shortcut** (when the next op is a `LITERAL`, backing off stops only at positions holding that literal). These are optimisations: they never change which match is reported.
- **RGX-CONV-05** (MUST) **Executor (stack, trail, steps).** The VM keeps a **choice stack** of frames (`ALT { pc, pos }`, `REP1 { pc_next, pos_min, pos_cur }`, `MIN1 { pc_next, pos_cur, limit }`) and a **trail** of undo records for capture marks and loop registers (the reference simulator snapshots them per frame; the engine uses the trail); a failure pops the top frame and restores the marks and registers; **every executed opcode, every scanned byte of a tight loop, every frame pop is one logical step** (counter `conv_steps`); the first successful path in priority order is the result (leftmost, then the priority of RGX-SEM-01/02). Peak memory is the stack depth: `<= conv_stack_cap = 2^20` frames (exceeding it is a bail-out, RGX-CONV-07).
- **RGX-CONV-06** (MUST) **Safety certificate and tiny-input guard.** CONV may run only if **(a)** the program has the **CONV certificate**: no nested unbounded loops (F1), every unbounded loop body is an unambiguous code (F2) and, inside loops, alternations have disjoint first sets (F4) (the conditions of RGX-FRZ-02 that exclude exponential and polynomial-degree `>= 3` backtracking; without the memo, `beta` of RGX-FRZ-04 is replaced by RGX-CONV-11), at most `u_max = 6` unresolved choices outside loops (F6), **no unbounded loop with a nullable body** (the empty-iteration rule of a lean VM is not shared by all dialect corners, so these loops are not CONV-eligible, vectors TV-CE08), back-references only over groups bounded in length (F7), **or (b)** the call is under the **tiny-input guard**: `L <= conv_tiny_len = 4096` bytes and `ops <= conv_tiny_ops = 256` (an **uncertified** program, for example `(a+)+$`, may run on CONV only for such an input, and then **always** under the budget of RGX-CONV-07); in both cases the budget and the bail-out are **always active**. Exponential paths therefore cannot cost more than the budget (TV-CN01..CN10). Programs with features CONV does not implement (look-behind, conditionals `(?(n)..)`, atomic groups, possessive quantifiers, `\K`, recursion, case-folding corners marked unsupported) are **never** CONV-eligible: they run on the CDA/RM as before.
- **RGX-CONV-07** (MUST) **Step budget and bail-out.** `conv_budget = ceil(conv_kappa * beta_u * (L + 1)) + 4 * beta_u` with `conv_kappa = 4` and `beta_u = beta(P)` of RGX-FRZ-04 for a certified program, `2 * nodes` for an uncertified one (guard); a pure function of declared parameters and `L`. When `conv_steps` would exceed it, or the stack exceeds `conv_stack_cap`, the lane **abandons deterministically at that step** (`conv_bailouts++`, `bailed_out`), **flushes at once** (RGX-CONV-28) and the **CDA runs the search from scratch** (setup `S_cda` is paid then): **total cost `<= conv_budget + S_cda + C_cda`**. A bail-out is **not an error**. For an iterating call the budget is per call, so an overshoot-prone iteration (quadratic on CONV) bails out (TV-CX06).
- **RGX-CONV-08** (MUST) **Result invariance (invariant and tests).** For every input on which CONV completes, matches, spans, captures, order and errors are **identical** to the CDA and to the PikeVM oracle (default dialect) and to CPython `re` (Python dialect, where the semantics coincide); the lane differs from the CDA only in cost. Verified on `7088` random pattern/text comparisons against CPython (TV-CE01..CE09, mismatches `0`) and on long inputs (TV-CL01..CL06); the property is RGX-TST-41.
- **RGX-CONV-09** (MUST) **Counters.** `conv_steps` (logical), `conv_stack_peak`, `conv_setup_units`, `conv_bailouts`, `conv_routed`; the logical step counter is **independent of the fast paths** only in the sense that skip steps are counted by the formulas of RGX-CONV-04 (a pure function of program and haystack).

### 7.26.2 Cost model and router

- **RGX-CONV-10** (MUST) **Cost vector.** Every strategy `s` has a **cost vector** `C_s = (S_s, U_s, M_s)`: **setup/compile units** `S`, **work units** `U` (logical steps; for the CDA `(L + 1) * W`), **peak memory words** `M`; an optional **latency class** is the constraint `U_s <= deadline_units` (RGX-AS-12) applied as an eligibility filter, not a weight. The **declared weights** `cost_weights = (w_s, w_u, w_m)` (defaults `(1, 1, 16)`: one word of peak memory is worth 16 work units; valid range `[0, 1000]`, else `ERR_RE_CONFLICTING_FLAGS`) and the declared `expected_calls n >= 1` (default `1`, the number of searches that share one setup) define the **weighted cost** `J_s = w_s * S_s / n + w_u * U_s + w_m * M_s`.
- **RGX-CONV-11** (MUST) **Model formulas (declared constants, no measured hardware).** With `nodes` = AST nodes, `ops` = opcodes, `W` = the per-byte work of RGX-AK-05, `k_words` = the sparse fork words, `beta` of RGX-FRZ-04, `pf` = **prefix factor** (`16` if the literal prefix has `>= 2` bytes, `4` if the first-byte set has `<= 26` symbols, else `1`), `rr` = **rerun term** (the sum of the finite bounds `hi > 1` of counted runs that follow an unbounded loop in the same sequence: each backtrack point of the loop re-runs them; `0` if none): **CDA** `S = 4096 + 64 * nodes + 8 * k_words`, `U = (L + 1) * W`, `M = 8 * nodes + 2 * k_words + 1024`; **CONV** `S = 8 * ops`, `U = (L + 1) * (beta_u + min(rr, L)) / pf` (an **iterating** call over an overshoot-prone program: `U = (L + 1)^2 / 2`), `M = 64 + 4 * ops`; **BT-FSA** `S = 512 + 16 * nodes`, `U = (L + 1) * beta`, `M = 1024 + 8 * nodes`; **CRL** (iterating, eligible) `S = 4096 + 64 * nodes`, `U = (L + 1) * W + 2 * L * W * |T| / nodes`, `M = 8 * nodes + 1024 + 4 * sqrt(L * |T|)`. Strategy-specific eligibility: `CONV` iff certified or under the guard; `BT` iff a fragment hit and the whole-program classifier and cost model of RGX-FRZ-04 accept; `CRL` iff RGX-LRN-CRL-03 and an iterating call; `CDA` always. The tables of TV-CC01..CC07 and TV-CX01..CX07 are computed from these formulas.
- **RGX-CONV-12** (MUST) **Selection algorithm and tie-break.** Input: the eligible set `E` (those with `U_s <= deadline_units`), the weights, `n`, the **learned gains** `g_s` of RGX-CONV-20 (default `1`), the **margin** `route_margin = 1.25`. Compute `J'_s = g_s * J_s`. The result is `CDA` unless some other `s` in `E` has `route_margin * J'_s <= J'_CDA`; among those the lowest `J'` wins and **ties go by the order `CDA > CRL > BT > CONV`** (robustness first). The margin makes the router prefer the default unless the gain is clear (and absorbs model error).
- **RGX-CONV-13** (MUST) **Declared versus learned parameters.** **Declared** values (weights, `n`, `conv_tiny_len`, `conv_tiny_ops`, margin, budgets, `deadline_units`, memory limits) may change **eligibility** and routing and are inputs of the model meter's `W`; **learned** values (the gains `g_s`, the snapshot) may influence **only the choice among eligible strategies**, i.e. speed. Neither changes a result, an error or a budget-error decision (RGX-LRN-31, 32).
- **RGX-CONV-14** (MUST) **Determinism.** Strategy choice, learning state, exploration, caches and the compile cache never change a result, an error choice, a diagnostic order or a budget-error decision; budget errors use the model meter of RGX-LRN-32; the property **"results identical for CONV forced / CDA forced / BT forced / CRL forced / router-chosen on every vector"** is RGX-TST-41.
- **RGX-CONV-15** (MUST) **One-shot calls and lazy compilation.** A call on a **not-yet-compiled pattern** (`Pattern.match(p, s)` style, `re.match(p, s)`) takes the **cheap path**: parse, compute the static features (`O(pattern size)`: `ops`, prefix, first set, certificate, fragment hashes), run the router with `n = 1` and the **declared** `L` of the haystack, then compile **only what the chosen strategy needs** (CONV: the opcode program; CDA: the full analysis; BT/CRL: their lane tables); a later call with a different `n` or `L` may recompile for another strategy, bounded by the compile cache. The **compile cache** is keyed by `(pattern hash, flags, dialect, options hash, route epoch class, tenant)` (RGX-CONV-25). One-shot examples: TV-CO01..CO06 (`\d{3}-\d{4}` on `555-1234`: CDA `4686` units, CONV `47` units, `98` times cheaper).
- **RGX-CONV-16** (MUST) **Python dialect.** Many `pyre` patterns route to CONV (a lean sequential matcher is how CPython works). Under the Python dialect CONV's observable behaviour equals CPython's: same priority, group capture semantics, empty-match rules, `$`/`\Z`/`\b`; this is tested against CPython 3.14.4 (TV-CE, TV-CL); nullable unbounded loops, look-behind, conditionals and atomic forms are not CONV-eligible and keep the RM path (PENDING R3-RGX-74).
- **RGX-CONV-17** (MUST) **Precedence and combination.** `BT-FSA` and `CONV` are both backtracking: `CONV` is the **lean** variant (no FSA, no memo, no run cache, tiny setup), `BT-FSA` the **memoising** variant (large counted runs, `RUN` macro, recurrent cache): the router chooses by `J'`, and a program is never run by both except as a **race** (RGX-LRN-16). `CRL`/`CRL_LKA`/`SWL` and `CONV` are **alternatives on the same fragment** (RGX-LRN-CRL-13); streams never use `CONV` (they need the window lane or the budgeted route); `CONV` is not chunk-splittable (RGX-CONV-18).
- **RGX-CONV-18** (MUST) **Self-clone.** `CONV` is sequential: class `SEQ` for one haystack (RGX-CLONE-15 (i)): **one clone per haystack**; batches of haystacks may use clones (RGX-CLONE-31); the lane's private memory (stack, trail) counts in `M_clone` (RGX-AS-05).
- **RGX-CONV-19** (MUST) **Hyper-async classes.** A CONV search over an in-memory haystack is COMPUTE with **preemption points** (cooperative `$yield` every `1 MiB` of input or `65 536` steps) and **cancellation points** every `4096` steps and at every tight-loop scan of `65 536` bytes (RGX-ASY-04, 05); the `*_parallel` batch entry points are ASYNC; there is no SYNC-GATE.

### 7.26.3 Learning the strategy and crossover

- **RGX-CONV-20** (MUST) **What is learned.** For every fragment/shape class the learner records **which strategy won and by how much**: an evidence record carries the **cost vector ratio** `r_s = (observed J_s) / (model J_s)` for the strategy that ran (and for the alternative when explored, RGX-CONV-21) with `L_bucket` and `n`. From the records it learns a small **gain** `g_s` per `(shape class, strategy)` (fixed point Q8.8, clipped to `[1/4, 4]`): the geometric mean of the observed ratios of the epoch window. The **crossover thresholds** (pattern size, target length, repeat shape where CONV beats the others) are not stored as numbers: they **emerge** as the points where `g_conv * J_conv = g_alt * J_alt` and move as the gains are learned (TV-CQ01..CQ08).
- **RGX-CONV-21** (MUST) **Bounded exploration policy.** A limited fraction of the **eligible** calls is **shadow-run on the alternative strategy under the same safety budget** (the race protocol of RGX-LRN-16: two lanes, logical-time messages, loser cancelled and flushed, result identical): **epsilon-greedy** with `explore_rate = 1/32` decided by a **deterministic PRF** `prf(seed, call_index) < explore_rate` (production seed = keyed hash of `(program hash, tenant key, epoch key)`, test mode: the test seed, RGX-LRN-33); only when the model is **uncertain**, i.e. `|ln(J'_a / J'_b)| <= ln(2.5)` (outside that band the choice is clear and nothing is explored); with a **hard cap on overhead**: the exploration spend `<= 3 %` of the work done so far (`explore_cap = 0.03`, a token bucket in logical units), no exploration when a spawn slot or memory for the second lane is not available. Measured in the reference run: exploration overhead `<= 2.8 %` over 512 calls (TV-CQ01..CQ09).
- **RGX-CONV-22** (MUST) **Updates batched at epochs.** Gains are updated only at the learner epoch (RGX-LRN-28) from the evidence of the epoch, never inside a call; per-tenant gain tables are private; the global gain of a `(fragment, strategy)` is published only with the quorum of RGX-LRN-22; a gain moves by at most a factor `2` per epoch (damping).
- **RGX-CONV-23** (MUST) **Trial trigger for CONV.** (i) **At first use** of an unknown pattern with a known-small target the router applies the static model and may start with `CONV` directly (it needs no snapshot hit: the certificate or the tiny-input guard plus `J` decides); (ii) when the CDA's **logical setup or cost counter** exceeds the trial threshold (`c_cda >= trial_floor` and `J_conv * g_conv * route_margin <= J_cda * g_cda`) a **CONV race** starts on a second lane (RGX-LRN-16); (iii) when CONV finishes within its budget and the certificate or the guard holds, the shape is **submitted** to the learner with strategy `CONV` and its cost-vector ratio.
- **RGX-CONV-24** (MUST) **Admission gate.** As RGX-LRN-19 with **(G1)** the CONV certificate of RGX-CONV-06 (the tiny-input guard is a **call-time** condition and is not stored: an entry exists only for certified shapes) and **(G2)** the simulated cost at three reference sizes with the strategy's model; evidence only ranks.
- **RGX-CONV-25** (MUST) **Compile cache.** Bounded: `compile_cache_entries = 4096` entries, `compile_cache_bytes = 16 MiB`, per-tenant quota `256` entries; eviction by LRU on a **logical clock** (calls), own entries of the flooding tenant first; the key is `(pattern hash, flags, dialect, options hash, route epoch class, tenant)`; a cached program contains no data of another tenant; a flood of distinct patterns evicts only the flooder's entries (TV-CK01). A cache hit never changes a result.
- **RGX-CONV-26** (MUST) **Ranking benefit and demotion.** `B_f` of RGX-LRN-26 for `CONV` = **compile units + steps + memory saved** against the best alternative, `log`-normalised; the entry is demoted when `g_conv >= 1 / route_margin` (the strategy stopped paying), quarantined by the bail-out rate (`conv_bailouts / conv_routed > 1/16` over `>= 64` uses), evicted by the score. Quorum, `k`-anonymity, rate limits, shape-level storage, privacy are those of RGX-LRN-22, 24.
- **RGX-CONV-27** (MUST) **Declared weights cannot change results.** Setting `cost_weights` to extremes (`(0, 1, 0)`, `(1, 0, 100)`), or `expected_calls`, changes the routing only (TV-CK04).
- **RGX-CONV-28** (MUST) **Flush.** On accept, fail, bail-out and cancel the lane **pops every frame, clears marks, registers and trail at once** (no sweep), with the discipline of RGX-FRZ-14; the program object (opcodes) is immutable and shared.
- **RGX-CONV-29** (MUST) **Machine.** `regex_conv_fsm` of Section 8.15 (`idle -> compiled -> running -> backtracking -> accepted | failed | bailed_out -> flushed -> idle`, each state its own `$struct: $state_*`, E4001); coordinator events `conv_route` (C25), `conv_bailout` (C26).
- **RGX-CONV-30** (MUST) **Options and statistics.** `RegexOptions`: `engine: Engine` gains `Conv = 7`; `conv_mode: ConvMode {Off, On} <- On`, `conv_tiny_len: u32 <- 4096`, `conv_tiny_ops: u32 <- 256`, `conv_kappa: f32 <- 4.0`, `conv_stack_cap: u32 <- 1048576`, `cost_weights: CostWeights <- (1, 1, 16)`, `expected_calls: u32 <- 1`, `route_margin: f32 <- 1.25`, `explore_rate: f32 <- 0.03125`, `explore_cap: f32 <- 0.03`, `compile_cache_entries: u32 <- 4096`, `compile_cache_bytes: u64 <- 16777216`; statistics `conv_routed`, `conv_steps`, `conv_stack_peak`, `conv_setup_units`, `conv_bailouts`, `explore_started`, `explore_overhead_units`, `compile_cache_hits`, `compile_cache_misses`, `compile_cache_evictions`, `gain_conv`.
- **RGX-CONV-31** (MUST) **Dialect differences between CONV and the CDA.** The CDA decides by sets of states, CONV by one path; they agree on spans, captures and order **by the priority rule** (RGX-SEM-01, 02); the known corner classes where a lean VM could differ are excluded from eligibility (nullable unbounded loops, look-behind, conditionals, atomic and possessive forms, `\K`); a new corner found by the equivalence tests is added to the exclusion list (never to the routing) until fixed (register BOMB-74).
- **RGX-CONV-32** (MUST) **Statement of the guarantee.** The worst case of any call with the router is `min` over its eligible strategies bounded by `conv_budget + S_cda + C_cda` for CONV and `bt_budget + C_cda` for BT; the CDA bound of RGX-GEN-03 is never worse because both lanes bail out to it.
- **RGX-CONV-33** (MUST) **Supersession.** RGX-FRZ-01 ("the only executor") is amended by the first paragraph of this section: **two** executors; RGX-GEN-03 and every "no backtracking" statement read "outside the FROZEN lane and the CONV lane".

> **PENDING CONVENTION (R3-RGX-71)**: CONV defaults (`conv_tiny_len = 4096`, `conv_tiny_ops = 256`, `conv_kappa = 4`, `conv_stack_cap = 2^20`, `route_margin = 1.25`). **(R3-RGX-72)**: the cost-model constants and the weights `(1, 1, 16)`, the prefix factors, the rerun term. **(R3-RGX-73)**: exploration (`explore_rate = 1/32`, cap `3 %`, band `2.5`) and whether exploration is on by default. **(R3-RGX-74)**: Python-dialect corners excluded from CONV. **(R3-RGX-75)**: lazy compilation for one-shot calls and the compile-cache sizes.

---

# 8. THE FSA AND `$stmac` RULES

Nine machines describe the engine, its facade, the self-cloning job, the fork life cycle and the companion reverse lane (the last three of the table are new: Sections 8.8-8.10). Three come from the documents (`regex_automaton_fsm`, `AsyncRegexEngineFSM`, `regex_search_lifecycle_fsm`, all amended here where they had gaps) and two are derived from the engine text and are new (`regex_ladder_fsm` from the strategy ladder of engine 17.1, `regex_stream_fsm` from the streaming rules of engine 11, 14.3 and 17.2).

| Machine | Model | Defined in | Instance lifetime | Drives |
| :-- | :-- | :-- | :-- | :-- |
| `regex_automaton_fsm` | `regular-expressions` | 8.2 (engine 10, amended) | one compile, then one per search/target | compile pipeline and the divergent scan |
| `regex_ladder_fsm` | `finite-state-machines` | 8.3 (new) | one per search | strategy choice and fall-through |
| `regex_stream_fsm` | `finite-state-machines` | 8.4 (new) | one per stream | chunked, resumable matching |
| `AsyncRegexEngineFSM` | `finite-state-machines` | 8.5 (engine 14.6, amended) | one per scan job | queueing, pacing, ReDoS hand-off |
| `regex_search_lifecycle_fsm` | `regular-expressions` | 8.6 (library 10, amended) | one per facade call | the library's compile/search/substitute life |
| `regex_clone_coordinator_fsm` | `finite-state-machines` | 8.8 (new) | one per parallel job | scale-up, ordered merge, drain, fault, fallback |
| `regex_clone_fsm` | `finite-state-machines` | 8.9 (new) | one per clone | spawned, warming, working, draining, terminated |
| `regex_fork_fsm` | `finite-state-machines` | 8.10 (new) | one per fork (data-parallel lanes) | spawned, stepping, flushed, accepted |
| `regex_crl_fsm` | `finite-state-machines` | 8.11 (new) | one per armed lane (pooled) | idle, armed, running, cancelled, exhausted, flushed |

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
| 1 | `$state_regex_ast_built` | lex, parse, validate, simplify, analyze done | AST valid per RGX-GRM-*; group table final; `facts` computed (RGX-AST-04); RM/NS constructs gated (RGX-SUP-02) |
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
| 5 | `$state_rladder_rm_acc` | rung 5: VRM dense mode (bit-parallel, exact `O(m * n / 64)` words) |
| 6 | `$state_rladder_cda` | rung 6: CDA (default linear engine; never fails) |
| 7 | `$state_rladder_rm_full` | rung 8: recurrent-memory matcher for RM constructs |
| 8 | `$state_rladder_resolving_captures` | captures on a known span (RGX-LAD-06) |
| 9 | `$state_rladder_done` | terminal: result known (match, no match) |
| 10 | `$state_rladder_failed` | terminal: `RegexError` (budget, depth, cancel) |

| Id | From | To | Guard | Note |
| :-: | :-- | :-- | :-- | :-- |
| L01 | planned | literal | `selected == RUNG_LITERAL` | `selected` is one-hot (exclusive by construction, RGX-LAD-07) |
| L02 | planned | prefilter | `selected == RUNG_PREFILTER` | |
| L03 | planned | onepass | `selected == RUNG_ONEPASS` | anchored + captures + one-pass |
| L04 | planned | lazydfa | `selected == RUNG_LAZYDFA` | regular program |
| L05 | planned | rm_full | `selected == RUNG_RM_FULL` | RM construct and `RecurrentMemory` on |
| L06 | planned | cda | `selected == RUNG_CDA` | forced `Engine::Cda` (alias `PikeVm`), or no cheaper rung eligible |
| L07 | literal | done | `result_known` | never falls through |
| L08 | prefilter | done | `no_candidate` | absence test (RGX-PRE-05) |
| L09 | prefilter | lazydfa | `candidate_found && verify == RUNG_LAZYDFA` | verification of candidates |
| L10 | prefilter | onepass | `candidate_found && verify == RUNG_ONEPASS` | |
| L11 | prefilter | cda | `(candidate_found && verify == RUNG_CDA) \|\| prefilter_disabled` | `W_RGX_PREFILTER_USELESS` recorded when disabled |
| L12 | onepass | done | `result_known` | |
| L13 | onepass | rm_acc | `!one_pass_ok && dense_fits` | |
| L14 | onepass | cda | `!one_pass_ok && !dense_fits` | |
| L15 | lazydfa | resolving_captures | `span_found && captures_requested` | |
| L16 | lazydfa | done | `(span_found && !captures_requested) \|\| no_match` | |
| L17 | lazydfa | rm_acc | `(quit \|\| dfa_capped) && dense_fits` | RGX-DFA-06, RGX-DFA-17 |
| L18 | lazydfa | cda | `(quit \|\| dfa_capped) && !dense_fits` | |
| L19 | rm_acc | done | `result_known` | cannot exhaust a budget (RGX-RMM-15) |
| L20 | cda | done | `result_known` | |
| L21 | rm_full | done | `result_known` | |
| L22 | rm_full | failed | `budget_exhausted \|\| depth_exceeded` | `ERR_RE_COST_BUDGET_EXCEEDED` / `ERR_RE_MEMORY_BUDGET_EXCEEDED` |
| L23 | rm_full | cda | `cost_exhausted && program_regular` | hand-off (RGX-RMM-16) |
| L28 | rm_acc | cda | `cost_exhausted && program_regular` | hand-off (RGX-RMM-16); rung 5 of a regular program may exhaust a cost budget below `rm_cost_ceiling` |
| L24 | resolving_captures | done | `captures_resolved` | |
| L25 | done | planned | `rearm` | next search of the same call (iterators) |
| L26 | failed | planned | `rearm` | |
| L27 | each of states 1..8 | failed | `cancel_requested` | `ERR_RE_CANCELLED`; eight explicit edges in the code |

- **RGX-FSM-11** (MUST) **Ladder invariants.** (1) Rungs are visited in non-decreasing rung order except `onepass -> rm_acc`/`cda`, `lazydfa -> rm_acc`/`cda`, `rm_acc -> cda` (cost exhaustion of a regular program, RGX-RMM-16) and `rm_full -> cda`; a rung is never revisited within one search. (2) `cda` is never left except to `done`/`failed` (cancel). (3) Every path from `planned` reaches `done` or `failed`; for a regular program without cancel `failed` is unreachable (`cda` cannot fail), which is the linear-time guarantee (RGX-GEN-03). (4) The final value of `done` equals the value the CDA would give (RGX-LAD-01); fall-through carries the already-computed facts (end offset, quit position) and never discards a determined result (RGX-LAD-04). (5) The state flags `dense_fits`, `quit`, `dfa_capped`, `one_pass_ok` are set only by the rung that owns them.

```vetra
$struct: $state_rladder_planned          { $id: 0;  $name: "LADDER_PLANNED";           $desc: "Plan computed; no rung started"; }
$struct: $state_rladder_literal          { $id: 1;  $name: "LADDER_LITERAL";           $desc: "memmem / Teddy / Aho-Corasick"; }
$struct: $state_rladder_prefilter        { $id: 2;  $name: "LADDER_PREFILTER";         $desc: "Candidate positions; verification by a later rung"; }
$struct: $state_rladder_onepass          { $id: 3;  $name: "LADDER_ONEPASS";           $desc: "Anchored one-pass DFA with captures"; }
$struct: $state_rladder_lazydfa          { $id: 4;  $name: "LADDER_LAZY_DFA";          $desc: "Forward lazy DFA, reverse DFA for the start"; }
$struct: $state_rladder_rm_acc    { $id: 5;  $name: "LADDER_RM_ACC";     $desc: "VRM dense mode (bit-parallel)"; }
$struct: $state_rladder_cda           { $id: 6;  $name: "LADDER_CDA";            $desc: "CDA: the default linear engine"; }
$struct: $state_rladder_rm_full     { $id: 7;  $name: "LADDER_RM_FULL";      $desc: "Recurrent-memory matcher (RM) for RM constructs"; }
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
    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_rm_full, $guard <- (selected == RUNG_RM_FULL)) {
        $current_state <- &$state_rladder_rm_full;
    }
    $transition: ($from <- &$state_rladder_planned, $to <- &$state_rladder_cda, $guard <- (selected == RUNG_CDA)) {
        $current_state <- &$state_rladder_cda;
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
    $transition: ($from <- &$state_rladder_prefilter, $to <- &$state_rladder_cda, $guard <- ((candidate_found == true && verify == RUNG_CDA) || prefilter_disabled == true)) {
        $current_state <- &$state_rladder_cda;
    }

    $transition: ($from <- &$state_rladder_onepass, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_onepass, $to <- &$state_rladder_rm_acc, $guard <- (one_pass_ok == false && dense_fits == true)) {
        $current_state <- &$state_rladder_rm_acc;
    }
    $transition: ($from <- &$state_rladder_onepass, $to <- &$state_rladder_cda, $guard <- (one_pass_ok == false && dense_fits == false)) {
        $current_state <- &$state_rladder_cda;
    }

    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_resolving_captures, $guard <- (span_found == true && captures_requested == true)) {
        $current_state <- &$state_rladder_resolving_captures;
    }
    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_done, $guard <- ((span_found == true && captures_requested == false) || no_match == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_rm_acc, $guard <- ((quit == true || dfa_capped == true) && dense_fits == true)) {
        $current_state <- &$state_rladder_rm_acc;
    }
    $transition: ($from <- &$state_rladder_lazydfa, $to <- &$state_rladder_cda, $guard <- ((quit == true || dfa_capped == true) && dense_fits == false)) {
        $current_state <- &$state_rladder_cda;
    }

    $transition: ($from <- &$state_rladder_rm_acc, $to <- &$state_rladder_cda, $guard <- (cost_exhausted == true && program_regular == true)) {
        $current_state <- &$state_rladder_cda;
    }
    $transition: ($from <- &$state_rladder_rm_acc, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_cda, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_rm_full, $to <- &$state_rladder_done, $guard <- (result_known == true)) {
        $current_state <- &$state_rladder_done;
    }
    $transition: ($from <- &$state_rladder_rm_full, $to <- &$state_rladder_failed, $guard <- (cost_exhausted == true || memory_exhausted == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_rm_full, $to <- &$state_rladder_cda, $guard <- (cost_exhausted == true && program_regular == true)) {
        $current_state <- &$state_rladder_cda;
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
    $transition: ($from <- &$state_rladder_rm_acc, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_cda, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rladder_failed;
    }
    $transition: ($from <- &$state_rladder_rm_full, $to <- &$state_rladder_failed, $guard <- (cancel_requested == true)) {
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

Guard exclusivity: at `rm_full` the three guards `result_known`, `cost_exhausted || memory_exhausted` and `cost_exhausted && program_regular` are exclusive because `cost_exhausted && program_regular` is raised only for a regular program (which has no budget error, RGX-RMM-16) and `cost_exhausted || memory_exhausted` only for a RM program; the cancel edges are exclusive with them by the run-to-completion rule (a cancel is observed at the next step boundary, never mid-guard). At `lazydfa` the guards are exclusive because `span_found`, `no_match` and `quit || dfa_capped` are set by mutually exclusive events of one scan.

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
| 6 | `$state_aregex_catastrophic_redos_fault` | the recurrent-memory lanes are frozen (threshold tripped) |
| 7 | `$state_aregex_sync_cda_fallback` | CDA in plain mode in lock-step (not a gate: pure-local, preemptible, RGX-ASY-03) |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| A01 | idle | waitlisted | `scan_surge` | |
| A02 | waitlisted | lookahead_prearmed | `lookahead_prearm` | |
| A03 | lookahead_prearmed | rate_throttled | `cpu_pressure_detected` | |
| A04 | lookahead_prearmed | async_matching | `tokens_available` | |
| A05 | rate_throttled | async_matching | `tokens_replenished` | |
| A06 | async_matching | near_miss_reused | `alternation_diverged` | |
| A07 | near_miss_reused | async_matching | `adjacent_state_reused` | |
| A08 | async_matching | catastrophic_redos_fault | `cost_threshold_tripped` | only for a recurrent-memory run of a regular program (forced `Engine::RecurrentMemory`, or rung 5) that exhausts `cost_budget` (RGX-RMM-16); a RM program fails with `ERR_RE_COST_BUDGET_EXCEEDED` through A12 |
| A09 | catastrophic_redos_fault | sync_cda_fallback | `engage_sync_cda` | |
| A10 | sync_cda_fallback | idle | `linear_match_completed` | |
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
    u64 cost_units;
}
$struct: $state_aregex_sync_cda_fallback {
    u64 scan_job_id;
    bool lock_step_active;
}

$stmac: ($name <- "AsyncRegexEngineFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_aregex_idle, $struct:$state_aregex_waitlisted, $struct:$state_aregex_lookahead_prearmed,
              $struct:$state_aregex_rate_throttled, $struct:$state_aregex_async_matching, $struct:$state_aregex_near_miss_reused,
              $struct:$state_aregex_catastrophic_redos_fault, $struct:$state_aregex_sync_cda_fallback];
    $init: $struct:$state_aregex_idle;

    $transition: (from: $state_aregex_idle, to: $state_aregex_waitlisted, on: "scan_surge");
    $transition: (from: $state_aregex_waitlisted, to: $state_aregex_lookahead_prearmed, on: "lookahead_prearm");
    $transition: (from: $state_aregex_lookahead_prearmed, to: $state_aregex_rate_throttled, on: "cpu_pressure_detected");
    $transition: (from: $state_aregex_lookahead_prearmed, to: $state_aregex_async_matching, on: "tokens_available");
    $transition: (from: $state_aregex_rate_throttled, to: $state_aregex_async_matching, on: "tokens_replenished");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_near_miss_reused, on: "alternation_diverged");
    $transition: (from: $state_aregex_near_miss_reused, to: $state_aregex_async_matching, on: "adjacent_state_reused");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_catastrophic_redos_fault, on: "cost_threshold_tripped");
    $transition: (from: $state_aregex_catastrophic_redos_fault, to: $state_aregex_sync_cda_fallback, on: "engage_sync_cda");
    $transition: (from: $state_aregex_sync_cda_fallback, to: $state_aregex_idle, on: "linear_match_completed");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_idle, on: "scan_completed");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_idle, on: "scan_failed");
    $transition: (from: $state_aregex_waitlisted, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_lookahead_prearmed, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_rate_throttled, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_async_matching, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_near_miss_reused, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_catastrophic_redos_fault, to: $state_aregex_idle, on: "cancel");
    $transition: (from: $state_aregex_sync_cda_fallback, to: $state_aregex_idle, on: "cancel");
}
```

- **RGX-FSM-18** (MUST) **Job invariants.** (1) At most one job per machine instance; `idle` is the only state from which a job starts and the only state in which a job ends. (2) `waitlisted` holds exactly one `__pipeline__` slot; the slot commit is `O(1)`, non-allocating and is the only gate of the job (RGX-ASY-02); the slot is released on every edge into `idle`. (3) `lookahead_prearmed`, `rate_throttled` and `near_miss_reused` are **performance states**: removing them (skipping to `async_matching`) MUST NOT change the delivered spans (RGX-ASY-16). (4) `catastrophic_redos_fault -> sync_cda_fallback` is reachable only for a regular program (RGX-RMM-16). (5) Within `sync_cda_fallback` the lock-step PikeVM remains preemptible at chunk boundaries (`$yield`) and is never executed inside a gate. (6) The events `scan_completed`, `scan_failed` and `cancel` complete the job's `$handle` exactly once.
- **RGX-FSM-19** (MUST) Event exclusivity at `async_matching`: `alternation_diverged`, `cost_threshold_tripped`, `scan_completed`, `scan_failed` and `cancel` are mutually exclusive outcomes of one run-to-completion step; `cancel` and `scan_failed` take precedence when raised during the step.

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
| `*_parallel` entry points | `regex_clone_coordinator_fsm` (one per job), `regex_clone_fsm` (one per clone), `regex_ladder_fsm` per `Search` call inside a clone, `regex_stream_fsm` in the coordinator for stream jobs, `AsyncRegexEngineFSM` for the job's waitlist slot |
| every search (divergent states) | `regex_fork_fsm` as the lane life cycle of each fork (RGX-CDA-FLUSH-10) |
| iterating calls of `iter_mode = Assisted` | `regex_crl_fsm` (lane), coordinator events `crl_arm`, `crl_switch`, `crl_cancel` (RGX-FSM-25) |

- **RGX-FSM-21** (MUST) Transition coverage: the test suite exercises every transition of Sections 8.2 to 8.6 at least once, every terminal state, and every guard-exclusivity argument above (RGX-TST-18).

## 8.8 `regex_clone_coordinator_fsm` (self-cloning job)

The coordinator of a parallel job (Section 13). One instance per job; it is owned by the job's routine; clones never share it. `scaled_down` is the normal terminal state and carries the job outcome; its only outgoing edge is `rearm` (job object reuse, RGX-FSM-05).

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_rcoord_idle` | initial; plan not yet made |
| 1 | `$state_rcoord_scaling_up` | clones requested from `$vetra_host_ctrl` (asynchronous, RGX-CLONE-10); work continues without waiting |
| 2 | `$state_rcoord_running` | chunks dispatched, memo entries merged in order (RGX-CLONE-26) |
| 3 | `$state_rcoord_draining` | scale-down protocol (RGX-CLONE-45) or cancellation drain |
| 4 | `$state_rcoord_scaled_down` | terminal: job finished, clones released, outcome delivered |
| 5 | `$state_rcoord_faulted` | a clone was lost; its chunk is being re-run (RGX-CLONE-48) |
| 6 | `$state_rcoord_fallback` | deterministic synchronous fallback on one clone (RGX-CLONE-49) |

| Id | From | To | Guard | Note |
| :-: | :-- | :-- | :-- | :-- |
| C01 | idle | scaling_up | `plan_ready && clones_wanted > 1` | the planner chose clones (RGX-CLONE-40, 41) |
| C02 | idle | running | `plan_ready && clones_wanted == 1` | sequential plan: one clone, the coordinator itself |
| C03 | scaling_up | running | `spawn_settled` | `>= 1` clone warmed, or none granted (silent degradation) |
| C04 | scaling_up | faulted | `spawn_failed && require_mode` | `ERR_RGX_CLONE_SPAWN_FAILED` is delivered at `scaled_down` |
| C05 | running | scaling_up | `queue_pressure_up && !os_pressure && spawn_allowed` | elastic growth bounded by `clone_cap` (RGX-AS-01, 08, 11) |
| C06 | running | draining | `chunks_exhausted \|\| scale_down_trigger \|\| cancel_requested` | normal end, idle, OS pressure, mispredict, cancel |
| C07 | draining | running | `drain_done && work_remaining && !cancel_requested` | partial scale-down, the survivors continue |
| C08 | draining | scaled_down | `drain_done && (!work_remaining \|\| cancel_requested)` | outcome: results, or `ERR_RE_CANCELLED` after the delivered prefix |
| C09 | running | faulted | `clone_lost` | |
| C10 | faulted | running | `rerun_scheduled` | chunk re-run on another clone or inline (idempotent) |
| C11 | faulted | fallback | `retries_exhausted \|\| catastrophic` | `Sequential` policy |
| C12 | running | fallback | `catastrophic` | pool or host fault (RGX-CLONE-49) |
| C13 | fallback | scaled_down | `sequential_done` | |
| C14 | faulted | scaled_down | `retries_exhausted && fail_policy` | `ERR_RGX_CLONE_LOST` |
| C15 | each of 1, 2, 3, 5, 6 | draining or scaled_down | `cancel_requested` | `scaling_up`, `running`, `faulted` -> `draining`; `fallback` -> `scaled_down` at the next safepoint |
| C16 | scaled_down | idle | `rearm` | |
| C17 | running | running | `crl_arm_event` | the main lane armed a companion reverse lane (RGX-CRL-03) |
| C18 | running | running | `crl_switch_event` | logical tick `t_star` reached, lookups begin (RGX-CRL-08) |
| C19 | running | running | `crl_cancel_event` | the main lane cancelled and flushed the lane (RGX-CRL-09) |
| C20 | running | running | `spawn_granted` | a spawn was granted within `clone_cap` and the rate token (RGX-AS-01, 06) |
| C21 | running | running | `spawn_denied` | denied by budget, rate or fair share: the job continues with the clones it has (RGX-AS-03) |
| C22 | running | running | `degrade_by_cap` | `clone_cap` fell below the worker count: graceful scale-down (RGX-AS-08) |
| C23 | running | running | `frozen_route` | the search was routed to the FROZEN lane (RGX-FRZ-04) |
| C24 | running | running | `bt_bailout` | the FROZEN lane exceeded `bt_budget`; the CDA runs the search (RGX-FRZ-12) |
| C25 | running | running | `conv_route` | the search was routed to the CONV lane (RGX-CONV-12) |
| C26 | running | running | `conv_bailout` | the CONV lane exceeded `conv_budget`; the CDA runs the search (RGX-CONV-07) |
| C27 | running | running | `crl_eager_arm` | the companion lane was armed at the start by a learned fragment (RGX-LRN-CRL-09) |
| C28 | running | running | `route_recheck` | the route was re-checked against a new snapshot epoch (RGX-LRN-13) |
| C29 | running | running | `trial_race_start` | a trial or exploration race started on a second lane (RGX-LRN-16, RGX-CONV-21) |
| C30 | running | running | `explore_start` | an exploration shadow run was granted within the overhead cap (RGX-CONV-21) |

```vetra
$struct: $state_rcoord_idle        { $id: 0; $name: "COORD_IDLE";        $desc: "Plan not yet made"; }
$struct: $state_rcoord_scaling_up  { $id: 1; $name: "COORD_SCALING_UP";  $desc: "Clones requested asynchronously"; }
$struct: $state_rcoord_running     { $id: 2; $name: "COORD_RUNNING";     $desc: "Chunks dispatched, ordered merge"; }
$struct: $state_rcoord_draining    { $id: 3; $name: "COORD_DRAINING";    $desc: "Scale-down or cancel drain"; }
$struct: $state_rcoord_scaled_down { $id: 4; $name: "COORD_SCALED_DOWN"; $desc: "Terminal: job finished, clones released"; }
$struct: $state_rcoord_faulted     { $id: 5; $name: "COORD_FAULTED";     $desc: "Clone lost, chunk re-run pending"; }
$struct: $state_rcoord_fallback    { $id: 6; $name: "COORD_FALLBACK";    $desc: "Deterministic synchronous single-clone fallback"; }

$stmac: ($name <- "regex_clone_coordinator_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rcoord_idle;

    $transition: ($from <- &$state_rcoord_idle, $to <- &$state_rcoord_scaling_up, $guard <- (plan_ready == true && clones_wanted_gt_1 == true)) {
        $current_state <- &$state_rcoord_scaling_up;
    }
    $transition: ($from <- &$state_rcoord_idle, $to <- &$state_rcoord_running, $guard <- (plan_ready == true && clones_wanted_gt_1 == false)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_scaling_up, $to <- &$state_rcoord_running, $guard <- (spawn_settled == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_scaling_up, $to <- &$state_rcoord_faulted, $guard <- (spawn_failed == true && require_mode == true)) {
        $current_state <- &$state_rcoord_faulted;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_scaling_up, $guard <- (queue_pressure_up == true && os_pressure == false && spawn_allowed == true)) {
        $current_state <- &$state_rcoord_scaling_up;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_draining, $guard <- (chunks_exhausted == true || scale_down_trigger == true || cancel_requested == true)) {
        $current_state <- &$state_rcoord_draining;
    }
    $transition: ($from <- &$state_rcoord_draining, $to <- &$state_rcoord_running, $guard <- (drain_done == true && work_remaining == true && cancel_requested == false)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_draining, $to <- &$state_rcoord_scaled_down, $guard <- (drain_done == true && (work_remaining == false || cancel_requested == true))) {
        $current_state <- &$state_rcoord_scaled_down;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_faulted, $guard <- (clone_lost == true)) {
        $current_state <- &$state_rcoord_faulted;
    }
    $transition: ($from <- &$state_rcoord_faulted, $to <- &$state_rcoord_running, $guard <- (rerun_scheduled == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_faulted, $to <- &$state_rcoord_fallback, $guard <- (retries_exhausted == true && fail_policy == false)) {
        $current_state <- &$state_rcoord_fallback;
    }
    $transition: ($from <- &$state_rcoord_faulted, $to <- &$state_rcoord_scaled_down, $guard <- (retries_exhausted == true && fail_policy == true)) {
        $current_state <- &$state_rcoord_scaled_down;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_fallback, $guard <- (catastrophic == true)) {
        $current_state <- &$state_rcoord_fallback;
    }
    $transition: ($from <- &$state_rcoord_fallback, $to <- &$state_rcoord_scaled_down, $guard <- (sequential_done == true)) {
        $current_state <- &$state_rcoord_scaled_down;
    }
    # companion reverse lane events (RGX-FSM-25): self-loops of running
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (crl_arm_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (crl_switch_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (crl_cancel_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (spawn_granted_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (spawn_denied_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (degrade_by_cap_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (frozen_route_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (bt_bailout_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (conv_route_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (conv_bailout_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (crl_eager_arm_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (route_recheck_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (trial_race_start_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    $transition: ($from <- &$state_rcoord_running, $to <- &$state_rcoord_running, $guard <- (explore_start_event == true)) {
        $current_state <- &$state_rcoord_running;
    }
    # cancellation (C15): scaling_up, running, faulted drain; fallback stops at the next safepoint
    $transition: ($from <- &$state_rcoord_scaling_up, $to <- &$state_rcoord_draining, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rcoord_draining;
    }
    $transition: ($from <- &$state_rcoord_faulted, $to <- &$state_rcoord_draining, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rcoord_draining;
    }
    $transition: ($from <- &$state_rcoord_fallback, $to <- &$state_rcoord_scaled_down, $guard <- (cancel_requested == true)) {
        $current_state <- &$state_rcoord_scaled_down;
    }
    $transition: ($from <- &$state_rcoord_scaled_down, $to <- &$state_rcoord_idle, $guard <- (rearm == true)) {
        $current_state <- &$state_rcoord_idle;
    }
}
```

- **RGX-FSM-22** (MUST) **Coordinator invariants.** (1) Guards of each state are pairwise exclusive (C01/C02 by `clones_wanted_gt_1`; C07/C08 by `work_remaining`/`cancel_requested`; C10/C11/C14 by `retries_exhausted` and `fail_policy`; cancel guards take precedence over every other guard of a step, RGX-FSM-07); (2) the job holds exactly one `__pipeline__` waitlist slot from `idle -> ...` to `scaled_down` (RGX-FSM-18); (3) `scaled_down` is reached on every path (normal, error, cancel, fallback); (4) the delivered matches at `scaled_down` are a prefix of the sequential result (RGX-CLONE-51); (5) the coordinator machine integrates with the existing machines: its `running` state is the `async_matching` state of `AsyncRegexEngineFSM`, a stream job runs one `regex_stream_fsm` inside it, and every `Search` call of a clone is one `regex_ladder_fsm` instance (Section 8.7).

## 8.9 `regex_clone_fsm` (one clone)

One instance per clone. `terminated` is terminal and the clone object is not reused (a new clone is a new instance).

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_rclone_spawned` | lease requested from the host; nothing mapped yet |
| 1 | `$state_rclone_warming` | host image mapped read-only, private slab and CoW seed mapped (RGX-CLONE-05..07) |
| 2 | `$state_rclone_working` | executing chunk-local searches (one `regex_ladder_fsm` per call), memo entries produced |
| 3 | `$state_rclone_draining` | stop accepting chunks; finish or checkpoint at a safepoint; hand over memo (RGX-CLONE-45) |
| 4 | `$state_rclone_terminated` | terminal: tiers and caches released, slab returned to `$clone_warm_pool` |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| K01 | spawned | warming | `lease_granted` | |
| K02 | warming | working | `image_mapped` | |
| K03 | working | working | `chunk_done` | self-loop: next chunk from the PB-FCFE queue |
| K04 | working | draining | `stop_requested` | scale-down, idle timeout, cancel, OS pressure |
| K05 | draining | terminated | `drained` | memo handed over, `secure_zero`, released |
| K06 | spawned | terminated | `lease_denied` | cap, memory or tenant limit |
| K07 | warming | terminated | `spawn_aborted` | cancel or abort during warm-up |
| K08 | working | terminated | `fault` | lost clone: lease revoked, chunk re-run elsewhere (RGX-CLONE-48) |
| K09 | draining | terminated | `cancel` | forced end; drain deadline exceeded (`ERR_RGX_SCALE_DOWN_TIMEOUT` event) |

```vetra
$struct: $state_rclone_spawned    { u32 clone_id; u64 lease_deadline_us; }
$struct: $state_rclone_warming    { u32 clone_id; u64 slab_bytes; u32 seed_epoch; }
$struct: $state_rclone_working    { u32 clone_id; u32 chunk_index; u64 bytes_scanned; u32 forks_live; }
$struct: $state_rclone_draining   { u32 clone_id; u64 drain_deadline_us; u32 memo_entries; }
$struct: $state_rclone_terminated { u32 clone_id; u8 reason; }

$stmac: ($name <- "regex_clone_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_rclone_spawned, $struct:$state_rclone_warming, $struct:$state_rclone_working,
              $struct:$state_rclone_draining, $struct:$state_rclone_terminated];
    $init: $struct:$state_rclone_spawned;

    $transition: (from: $state_rclone_spawned, to: $state_rclone_warming, on: "lease_granted");
    $transition: (from: $state_rclone_warming, to: $state_rclone_working, on: "image_mapped");
    $transition: (from: $state_rclone_working, to: $state_rclone_working, on: "chunk_done");
    $transition: (from: $state_rclone_working, to: $state_rclone_draining, on: "stop_requested");
    $transition: (from: $state_rclone_draining, to: $state_rclone_terminated, on: "drained");
    $transition: (from: $state_rclone_spawned, to: $state_rclone_terminated, on: "lease_denied");
    $transition: (from: $state_rclone_warming, to: $state_rclone_terminated, on: "spawn_aborted");
    $transition: (from: $state_rclone_working, to: $state_rclone_terminated, on: "fault");
    $transition: (from: $state_rclone_draining, to: $state_rclone_terminated, on: "cancel");
}
```

- **RGX-FSM-23** (MUST) **Clone invariants.** Every path from `spawned` reaches `terminated`; `terminated` has no outgoing edge; a clone in `working` holds at most one chunk; its private memory (RGX-CLONE-06) is released exactly on the edges into `terminated`; the machine never reads another clone's state.

## 8.10 `regex_fork_fsm` (one fork of a divergent state)

One instance per **fork** of the volatile recurrent memory (Section 7.15). Forks are created in bulk at a state transition and advanced in lock-step; the machine is the per-fork view of RGX-CDA-FLUSH-10. `flushed` and `accepted` are terminal.

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_fork_spawned` | exit chosen (counter, offset, rank); entry allocated in `V` or about to be tested |
| 1 | `$state_fork_stepping` | alive: advanced once per vector step |
| 2 | `$state_fork_flushed` | terminal: entry freed, lane compacted, never advanced again |
| 3 | `$state_fork_accepted` | terminal: reached the accepting state with the highest live priority |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| X01 | spawned | stepping | `lane_assigned` | |
| X02 | spawned | flushed | `fail_on_spawn` | fails on its first scalar (RGX-CDA-FLUSH-01) |
| X03 | stepping | stepping | `step_ok` | consumed the scalar, continuation alive |
| X04 | stepping | flushed | `step_failed` | cannot take its next transition (flush on fail) |
| X05 | stepping | flushed | `lower_priority` | a higher-priority fork accepted (RGX-CDA-FLUSH-03a) |
| X06 | stepping | flushed | `merged` | identical future of a higher-priority fork (FLUSH-03b) |
| X07 | stepping | flushed | `cancel` | cancellation safepoint (FLUSH-09) |
| X08 | stepping | accepted | `reached_accept` | |

```vetra
$struct: $state_fork_spawned  { u32 fork_id; u32 parent_state_id; u32 counter; u32 rank; u64 offset; }
$struct: $state_fork_stepping { u32 fork_id; u32 pc; u64 offset; u32 rank; }
$struct: $state_fork_flushed  { u32 fork_id; u8 reason; }
$struct: $state_fork_accepted { u32 fork_id; u64 end_offset; u32 rank; }

$stmac: ($name <- "regex_fork_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_fork_spawned, $struct:$state_fork_stepping, $struct:$state_fork_flushed, $struct:$state_fork_accepted];
    $init: $struct:$state_fork_spawned;

    $transition: (from: $state_fork_spawned, to: $state_fork_stepping, on: "lane_assigned");
    $transition: (from: $state_fork_spawned, to: $state_fork_flushed, on: "fail_on_spawn");
    $transition: (from: $state_fork_stepping, to: $state_fork_stepping, on: "step_ok");
    $transition: (from: $state_fork_stepping, to: $state_fork_flushed, on: "step_failed");
    $transition: (from: $state_fork_stepping, to: $state_fork_flushed, on: "lower_priority");
    $transition: (from: $state_fork_stepping, to: $state_fork_flushed, on: "merged");
    $transition: (from: $state_fork_stepping, to: $state_fork_flushed, on: "cancel");
    $transition: (from: $state_fork_stepping, to: $state_fork_accepted, on: "reached_accept");
}
```

- **RGX-FSM-24** (MUST) **Fork invariants.** At most one terminal state is reached per fork; every event of a step is applied to all stepping forks in rank order, with `reached_accept` of the highest-priority forking lane applied **first** so that `lower_priority` flushes of the same step see it; `step_failed` and `lower_priority` are exclusive (a fork that fails is not counted twice); the machine is **data-parallel**: the per-fork instances are the lanes of one vector step and are not individually scheduled; the machine is a specification of the lane life cycle, not one object per fork at run time.

## 8.11 `regex_crl_fsm` (companion reverse lane)

One instance per armed lane (Section 7.17); the lane object is pooled and its machine returns to `idle` after every use. `flushed` is the end of a use; its only outgoing edge returns the lane to the pool (`idle`).

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_crl_idle` | initial and final: the lane is in the pool, zeroed, generation-tagged |
| 1 | `$state_crl_armed` | borrowed by the main lane at the trigger (RGX-CRL-03); waiting for `demand` |
| 2 | `$state_crl_running` | producing tail summaries block by block, right to left (RGX-CRL-05, 07) |
| 3 | `$state_crl_cancelled` | `cancel` or `failed` seen: stopping at the next block boundary |
| 4 | `$state_crl_exhausted` | all demanded blocks are done; summaries are held for the main lane until it releases them |
| 5 | `$state_crl_flushed` | checkpoints, tables and live tail forks freed at once (RGX-CRL-09, 13) |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| R01 | idle | armed | `crl_arm` | trigger and budget check passed |
| R02 | armed | running | `demand_received` | `demand(epoch, a, b)` |
| R03 | running | running | `block_done` | publishes `summary(epoch, j)`, block `j` decreasing |
| R04 | running | exhausted | `all_blocks_done` | publishes `exhausted(epoch)` |
| R05 | running | cancelled | `cancel_received` | `cancel(epoch, below)`; also external (RGX-CRL-09 (iv)) |
| R06 | armed | cancelled | `cancel_received` | |
| R07 | running | cancelled | `lane_failed` | memory or planned-charge failure; publishes `failed` |
| R08 | exhausted | flushed | `release` | the main lane finished the call or no longer needs the summaries |
| R09 | exhausted | cancelled | `cancel_received` | cancel after completion |
| R10 | cancelled | flushed | `flush_done` | memory returned at once |
| R11 | flushed | idle | `return_to_pool` | zero-filled, generation advanced |

```vetra
$struct: $state_crl_idle      { u64 generation; }
$struct: $state_crl_armed     { u64 epoch; u64 pos_arm; u64 planned_charge; }
$struct: $state_crl_running   { u64 epoch; u64 block; u64 blocks_total; u64 bytes_processed; }
$struct: $state_crl_cancelled { u64 epoch; u64 below_block; u8 reason; }
$struct: $state_crl_exhausted { u64 epoch; u64 blocks_held; }
$struct: $state_crl_flushed   { u64 epoch; u64 flushed_bytes; }

$stmac: ($name <- "regex_crl_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_crl_idle, $struct:$state_crl_armed, $struct:$state_crl_running,
              $struct:$state_crl_cancelled, $struct:$state_crl_exhausted, $struct:$state_crl_flushed];
    $init: $struct:$state_crl_idle;

    $transition: (from: $state_crl_idle, to: $state_crl_armed, on: "crl_arm");
    $transition: (from: $state_crl_armed, to: $state_crl_running, on: "demand_received");
    $transition: (from: $state_crl_running, to: $state_crl_running, on: "block_done");
    $transition: (from: $state_crl_running, to: $state_crl_exhausted, on: "all_blocks_done");
    $transition: (from: $state_crl_running, to: $state_crl_cancelled, on: "cancel_received");
    $transition: (from: $state_crl_armed, to: $state_crl_cancelled, on: "cancel_received");
    $transition: (from: $state_crl_running, to: $state_crl_cancelled, on: "lane_failed");
    $transition: (from: $state_crl_exhausted, to: $state_crl_flushed, on: "release");
    $transition: (from: $state_crl_exhausted, to: $state_crl_cancelled, on: "cancel_received");
    $transition: (from: $state_crl_cancelled, to: $state_crl_flushed, on: "flush_done");
    $transition: (from: $state_crl_flushed, to: $state_crl_idle, on: "return_to_pool");
}
```

- **RGX-FSM-25** (MUST) **CRL invariants and coordinator events.** (1) Every path from `armed` reaches `flushed` and then `idle`; no state is a sink (`flushed -> idle` is the pool return); (2) the events of one step are exclusive: `cancel_received` takes precedence over `block_done` when both are pending (a cancel is observed at the next block boundary, RGX-CRL-11); (3) a message with a stale `epoch` causes no transition; (4) the **coordinator** machine of Section 8.8 gains three self-loop events of `running`: `crl_arm` (the main lane armed a lane, RGX-CRL-03), `crl_switch` (the logical tick `t_star` was reached and the lookup began, RGX-CRL-08), `crl_cancel` (the main lane cancelled, RGX-CRL-09); every edge into `draining` (C06, C15) and the clone states `draining` / `terminated` send `cancel(epoch, infinity)` to the lane first; (5) the lane machine runs inside a clone or the coordinator's `$worker_pool`, one lane per clone (RGX-CRL-13); each state is its own `$struct: $state_*` (E4001); the machine is a lifecycle specification and does not add a gate.

## 8.12 `regex_bt_fsm` (the FROZEN lane's backtracking executor)

One instance per FROZEN search (Section 7.23); the lane object is pooled. `accepted`, `failed` and `bailed_out` are the three outcomes; every outcome flushes (RGX-FRZ-14).

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_bt_idle` | initial and final: lane in the pool, zeroed, generation-tagged |
| 1 | `$state_bt_armed` | the program is routed FROZEN (RGX-FRZ-04, 05); frames, trail, memo borrowed |
| 2 | `$state_bt_exploring` | going forward along the highest-priority untried path |
| 3 | `$state_bt_backtracking` | backward state transition: popping a frame, undoing the trail, taking the next alternative |
| 4 | `$state_bt_accepted` | terminal outcome: `Match` reached |
| 5 | `$state_bt_failed` | terminal outcome: the stack is empty for every start, or cancelled |
| 6 | `$state_bt_bailed_out` | terminal outcome: `bt_budget` exceeded; the CDA runs from scratch (RGX-FRZ-12) |
| 7 | `$state_bt_flushed` | frames popped, trail undone, volatile memory cleared at once |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| B01 | idle | armed | `frozen_routed` | |
| B02 | armed | exploring | `search_started` | |
| B03 | exploring | exploring | `step_ok` | consumed a token, pushed a frame or a trail record |
| B04 | exploring | backtracking | `choice_failed` | a branch failed |
| B05 | backtracking | exploring | `alternative_taken` | next alternative in priority order |
| B06 | backtracking | backtracking | `frame_popped` | the frame had no alternative left |
| B07 | exploring | accepted | `match_reached` | |
| B08 | backtracking | failed | `stack_empty` | no start succeeded (the unanchored loop advanced past the last start) |
| B09 | exploring | bailed_out | `budget_exceeded` | logical steps `> bt_budget` |
| B10 | backtracking | bailed_out | `budget_exceeded` | |
| B11 | armed | failed | `cancel_requested` | |
| B12 | exploring | failed | `cancel_requested` | |
| B13 | backtracking | failed | `cancel_requested` | |
| B14 | accepted | flushed | `flush_done` | |
| B15 | failed | flushed | `flush_done` | |
| B16 | bailed_out | flushed | `flush_done` | |
| B17 | flushed | idle | `return_to_pool` | |

```vetra
$struct: $state_bt_idle        { u64 generation; }
$struct: $state_bt_armed       { u64 program_hash; u32 catalog_version; u64 bt_budget; }
$struct: $state_bt_exploring   { u64 position; u32 pc; u32 stack_depth; u64 bt_steps; }
$struct: $state_bt_backtracking { u64 position; u32 stack_depth; u32 trail_depth; u64 bt_steps; }
$struct: $state_bt_accepted    { u64 start; u64 end; u64 bt_steps; }
$struct: $state_bt_failed      { u8 reason; u64 bt_steps; }
$struct: $state_bt_bailed_out  { u64 bt_steps; u64 bt_budget; }
$struct: $state_bt_flushed     { u64 flushed_frames; u64 flushed_memo_bytes; }

$stmac: ($name <- "regex_bt_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_bt_idle, $struct:$state_bt_armed, $struct:$state_bt_exploring, $struct:$state_bt_backtracking,
              $struct:$state_bt_accepted, $struct:$state_bt_failed, $struct:$state_bt_bailed_out, $struct:$state_bt_flushed];
    $init: $struct:$state_bt_idle;

    $transition: (from: $state_bt_idle, to: $state_bt_armed, on: "frozen_routed");
    $transition: (from: $state_bt_armed, to: $state_bt_exploring, on: "search_started");
    $transition: (from: $state_bt_exploring, to: $state_bt_exploring, on: "step_ok");
    $transition: (from: $state_bt_exploring, to: $state_bt_backtracking, on: "choice_failed");
    $transition: (from: $state_bt_backtracking, to: $state_bt_exploring, on: "alternative_taken");
    $transition: (from: $state_bt_backtracking, to: $state_bt_backtracking, on: "frame_popped");
    $transition: (from: $state_bt_exploring, to: $state_bt_accepted, on: "match_reached");
    $transition: (from: $state_bt_backtracking, to: $state_bt_failed, on: "stack_empty");
    $transition: (from: $state_bt_exploring, to: $state_bt_bailed_out, on: "budget_exceeded");
    $transition: (from: $state_bt_backtracking, to: $state_bt_bailed_out, on: "budget_exceeded");
    $transition: (from: $state_bt_armed, to: $state_bt_failed, on: "cancel_requested");
    $transition: (from: $state_bt_exploring, to: $state_bt_failed, on: "cancel_requested");
    $transition: (from: $state_bt_backtracking, to: $state_bt_failed, on: "cancel_requested");
    $transition: (from: $state_bt_accepted, to: $state_bt_flushed, on: "flush_done");
    $transition: (from: $state_bt_failed, to: $state_bt_flushed, on: "flush_done");
    $transition: (from: $state_bt_bailed_out, to: $state_bt_flushed, on: "flush_done");
    $transition: (from: $state_bt_flushed, to: $state_bt_idle, on: "return_to_pool");
}
```

- **RGX-FSM-26** (MUST) **BT lane invariants.** (1) every path from `armed` reaches `flushed` and `idle`; (2) the three outcomes are exclusive per search; `budget_exceeded` takes precedence over `choice_failed` in the same step and `cancel_requested` over both; (3) a `bailed_out` search is always followed by a CDA run of the same search (RGX-FRZ-12), never by a result of the lane; (4) the **coordinator** gains self-loop events `frozen_route` (C23) and `bt_bailout` (C24); (5) the machine is the specification of the **only** backtracking executor of the engine (RGX-FRZ-01); each state is its own `$struct: $state_*` (E4001).

## 8.13 `regex_learner_fsm` (the learner of the frozen set)

One instance per host (Section 7.24); the learner is a low-priority component outside the call path (RGX-LRN-07). It collects evidence, validates and admits candidates, ranks, and publishes one snapshot per epoch.

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_learner_idle` | between epochs, nothing pending |
| 1 | `$state_learner_collecting` | evidence records are accepted into the bounded rings (RGX-LRN-17, 22) |
| 2 | `$state_learner_validating` | static gate and simulated cost of every candidate (RGX-LRN-19) |
| 3 | `$state_learner_admitting` | quorum, rate and capacity checks; private or global set (RGX-LRN-22) |
| 4 | `$state_learner_ranking` | TrustRank and score; eviction down to the hysteresis level (RGX-LRN-26..28) |
| 5 | `$state_learner_publishing` | sign, atomic file replace, pointer swap (RGX-LRN-02, 05) |
| 6 | `$state_learner_backoff` | resource budget exhausted: paused until the next epoch (RGX-LRN-25) |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| L01 | learner_idle | learner_collecting | `submission_received` | first record of an epoch |
| L02 | learner_collecting | learner_collecting | `submission_received` | accepted, dropped or rate-limited |
| L03 | learner_collecting | learner_validating | `epoch_closed` | `epoch_submissions` reached or the epoch tick |
| L04 | learner_validating | learner_validating | `candidate_validated` | per candidate, accept or reject |
| L05 | learner_validating | learner_admitting | `validation_done` |  |
| L06 | learner_admitting | learner_ranking | `admission_done` |  |
| L07 | learner_ranking | learner_publishing | `ranking_done` |  |
| L08 | learner_publishing | learner_idle | `published` | epoch + 1 installed |
| L09 | learner_publishing | learner_idle | `publish_failed` | the previous snapshot stays installed (RGX-LRN-05) |
| L10 | learner_collecting | learner_backoff | `budget_exhausted` |  |
| L11 | learner_validating | learner_backoff | `budget_exhausted` |  |
| L12 | learner_backoff | learner_collecting | `next_epoch` |  |
| L13 | learner_idle | learner_idle | `tick` | idle housekeeping |

```vetra
$struct: $state_learner_idle   { u64 epoch; }
$struct: $state_learner_collecting { u64 epoch; u32 accepted; }
$struct: $state_learner_validating { u64 epoch; u32 done; u32 total; }
$struct: $state_learner_admitting { u64 epoch; u32 admitted; u32 rejected; }
$struct: $state_learner_ranking { u64 epoch; u32 iteration; }
$struct: $state_learner_publishing { u64 epoch; u8 root[32]; }
$struct: $state_learner_backoff { u64 epoch; u8 reason; }

$stmac: ($name <- "regex_learner_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_learner_idle, $struct:$state_learner_collecting, $struct:$state_learner_validating, $struct:$state_learner_admitting, $struct:$state_learner_ranking, $struct:$state_learner_publishing, $struct:$state_learner_backoff];
    $init: $struct:$state_learner_idle;

    $transition: (from: $state_learner_idle, to: $state_learner_collecting, on: "submission_received");
    $transition: (from: $state_learner_collecting, to: $state_learner_collecting, on: "submission_received");
    $transition: (from: $state_learner_collecting, to: $state_learner_validating, on: "epoch_closed");
    $transition: (from: $state_learner_validating, to: $state_learner_validating, on: "candidate_validated");
    $transition: (from: $state_learner_validating, to: $state_learner_admitting, on: "validation_done");
    $transition: (from: $state_learner_admitting, to: $state_learner_ranking, on: "admission_done");
    $transition: (from: $state_learner_ranking, to: $state_learner_publishing, on: "ranking_done");
    $transition: (from: $state_learner_publishing, to: $state_learner_idle, on: "published");
    $transition: (from: $state_learner_publishing, to: $state_learner_idle, on: "publish_failed");
    $transition: (from: $state_learner_collecting, to: $state_learner_backoff, on: "budget_exhausted");
    $transition: (from: $state_learner_validating, to: $state_learner_backoff, on: "budget_exhausted");
    $transition: (from: $state_learner_backoff, to: $state_learner_collecting, on: "next_epoch");
    $transition: (from: $state_learner_idle, to: $state_learner_idle, on: "tick");
}
```

- **RGX-FSM-27** (MUST) **Learner invariants.** (1) every path from `learner_collecting` reaches `learner_idle` (publication or failure) or `learner_backoff` and then `learner_collecting`; (2) at most one epoch is in flight; the installed epoch increases by exactly one per `published` and never otherwise (RGX-LRN-05); (3) `publish_failed` leaves the installed snapshot, queues and private sets unchanged; (4) no state is reachable from user code: the only inputs are the submission ring, the epoch tick and the resource gauge (RGX-LRN-02, 07); (5) each state is its own `$struct: $state_*` (E4001).

## 8.14 `regex_trial_fsm` (the race lane of a trial or an exploration)

One instance per race (Sections 7.24 and 7.26, RGX-LRN-16, RGX-CONV-21): the second lane started by the trial trigger or by an exploration decision; the field `strategy` is `BT`, `CONV` or `CRL`.

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_trial_idle` | initial and final |
| 1 | `$state_trial_watching` | a CDA search of an eligible unknown program is watched at block boundaries (RGX-LRN-15) |
| 2 | `$state_trial_racing` | two lanes run in lockstep logical time |
| 3 | `$state_trial_cda_won` | the CDA finished first in logical time; the other lane is cancelled |
| 4 | `$state_trial_alt_won` | the alternative finished first within its budget: evidence is submitted (RGX-LRN-17) |
| 5 | `$state_trial_alt_bailed` | the alternative exceeded its budget; the CDA continues |
| 6 | `$state_trial_cancelled` | the job was cancelled |
| 7 | `$state_trial_flushed` | both lanes flushed at once (RGX-FRZ-14, RGX-CDA-FLUSH-01) |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| T01 | trial_idle | trial_watching | `search_started` | program eligible and not routed |
| T02 | trial_watching | trial_watching | `block_boundary` | trigger not met |
| T03 | trial_watching | trial_racing | `trial_trigger` | RGX-LRN-15 or RGX-CONV-23 (ii) |
| T04 | trial_racing | trial_racing | `lane_message` | demand, progress, finished, cancel (logical ticks) |
| T05 | trial_racing | trial_cda_won | `cda_finished_first` | ties go to the CDA |
| T06 | trial_racing | trial_alt_won | `alt_finished_first` |  |
| T07 | trial_racing | trial_alt_bailed | `alt_budget_exceeded` | not an error |
| T08 | trial_racing | trial_cancelled | `cancel_requested` |  |
| T09 | trial_watching | trial_flushed | `search_finished` | no race was needed |
| T10 | trial_cda_won | trial_flushed | `flush_done` |  |
| T11 | trial_alt_won | trial_flushed | `flush_done` | evidence submitted before |
| T12 | trial_alt_bailed | trial_flushed | `flush_done` |  |
| T13 | trial_cancelled | trial_flushed | `flush_done` |  |
| T14 | trial_flushed | trial_idle | `return_to_pool` |  |

```vetra
$struct: $state_trial_idle     { u64 generation; }
$struct: $state_trial_watching { u64 position; u64 c_cda; }
$struct: $state_trial_racing   { u8 strategy; u64 t_cda; u64 t_alt; u64 budget; }
$struct: $state_trial_cda_won  { u64 t_cda; }
$struct: $state_trial_alt_won  { u8 strategy; u64 t_alt; u32 ratio_q; }
$struct: $state_trial_alt_bailed { u8 strategy; u64 steps; }
$struct: $state_trial_cancelled { u8 reason; }
$struct: $state_trial_flushed  { u64 flushed_units; }

$stmac: ($name <- "regex_trial_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_trial_idle, $struct:$state_trial_watching, $struct:$state_trial_racing, $struct:$state_trial_cda_won, $struct:$state_trial_alt_won, $struct:$state_trial_alt_bailed, $struct:$state_trial_cancelled, $struct:$state_trial_flushed];
    $init: $struct:$state_trial_idle;

    $transition: (from: $state_trial_idle, to: $state_trial_watching, on: "search_started");
    $transition: (from: $state_trial_watching, to: $state_trial_watching, on: "block_boundary");
    $transition: (from: $state_trial_watching, to: $state_trial_racing, on: "trial_trigger");
    $transition: (from: $state_trial_racing, to: $state_trial_racing, on: "lane_message");
    $transition: (from: $state_trial_racing, to: $state_trial_cda_won, on: "cda_finished_first");
    $transition: (from: $state_trial_racing, to: $state_trial_alt_won, on: "alt_finished_first");
    $transition: (from: $state_trial_racing, to: $state_trial_alt_bailed, on: "alt_budget_exceeded");
    $transition: (from: $state_trial_racing, to: $state_trial_cancelled, on: "cancel_requested");
    $transition: (from: $state_trial_watching, to: $state_trial_flushed, on: "search_finished");
    $transition: (from: $state_trial_cda_won, to: $state_trial_flushed, on: "flush_done");
    $transition: (from: $state_trial_alt_won, to: $state_trial_flushed, on: "flush_done");
    $transition: (from: $state_trial_alt_bailed, to: $state_trial_flushed, on: "flush_done");
    $transition: (from: $state_trial_cancelled, to: $state_trial_flushed, on: "flush_done");
    $transition: (from: $state_trial_flushed, to: $state_trial_idle, on: "return_to_pool");
}
```

- **RGX-FSM-28** (MUST) **Race invariants.** (1) every path from `trial_racing` reaches `trial_flushed` and `trial_idle`; (2) the outcomes `cda_won`, `alt_won`, `alt_bailed`, `cancelled` are exclusive per race and `cancel_requested` precedes the others in the same tick; (3) the **result of the call is the same in every outcome** (RGX-FRZ-08, RGX-CONV-08); the winner decides only the statistics and the evidence; (4) a race is skipped when a spawn slot or memory is not available (RGX-LRN-35); (5) each state is its own `$struct: $state_*` (E4001).

## 8.15 `regex_conv_fsm` (the CONV lane)

One instance per CONV search (Section 7.26); the lane object is pooled. `accepted`, `failed` and `bailed_out` are the three outcomes; every outcome flushes (RGX-CONV-28).

| Id | Struct | Role |
| :-: | :-- | :-- |
| 0 | `$state_conv_idle` | initial and final: lane in the pool, zeroed, generation-tagged |
| 1 | `$state_conv_compiled` | the opcode program is routed CONV (RGX-CONV-12); stack and trail borrowed |
| 2 | `$state_conv_running` | executing opcodes forward |
| 3 | `$state_conv_backtracking` | popping a frame and restoring marks and registers |
| 4 | `$state_conv_accepted` | terminal outcome: `SUCCESS` reached |
| 5 | `$state_conv_failed` | terminal outcome: stack empty for every start, or cancelled |
| 6 | `$state_conv_bailed_out` | terminal outcome: `conv_budget` or `conv_stack_cap` exceeded; the CDA runs from scratch (RGX-CONV-07) |
| 7 | `$state_conv_flushed` | frames popped, marks cleared at once |

| Id | From | To | Event | Note |
| :-: | :-- | :-- | :-- | :-- |
| V01 | conv_idle | conv_compiled | `conv_routed` |  |
| V02 | conv_compiled | conv_running | `search_started` |  |
| V03 | conv_running | conv_running | `step_ok` | opcode executed or tight-loop byte scanned |
| V04 | conv_running | conv_backtracking | `choice_failed` |  |
| V05 | conv_backtracking | conv_running | `alternative_taken` |  |
| V06 | conv_backtracking | conv_backtracking | `frame_popped` |  |
| V07 | conv_running | conv_accepted | `match_reached` |  |
| V08 | conv_backtracking | conv_failed | `stack_empty` | no start succeeded |
| V09 | conv_running | conv_bailed_out | `budget_exceeded` | steps or stack |
| V10 | conv_backtracking | conv_bailed_out | `budget_exceeded` |  |
| V11 | conv_compiled | conv_failed | `cancel_requested` |  |
| V12 | conv_running | conv_failed | `cancel_requested` |  |
| V13 | conv_backtracking | conv_failed | `cancel_requested` |  |
| V14 | conv_accepted | conv_flushed | `flush_done` |  |
| V15 | conv_failed | conv_flushed | `flush_done` |  |
| V16 | conv_bailed_out | conv_flushed | `flush_done` |  |
| V17 | conv_flushed | conv_idle | `return_to_pool` |  |

```vetra
$struct: $state_conv_idle      { u64 generation; }
$struct: $state_conv_compiled  { u64 program_hash; u64 conv_budget; }
$struct: $state_conv_running   { u64 position; u32 pc; u32 stack_depth; u64 conv_steps; }
$struct: $state_conv_backtracking { u64 position; u32 stack_depth; u64 conv_steps; }
$struct: $state_conv_accepted  { u64 start; u64 end; u64 conv_steps; }
$struct: $state_conv_failed    { u8 reason; u64 conv_steps; }
$struct: $state_conv_bailed_out { u64 conv_steps; u64 conv_budget; }
$struct: $state_conv_flushed   { u64 flushed_frames; }

$stmac: ($name <- "regex_conv_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_conv_idle, $struct:$state_conv_compiled, $struct:$state_conv_running, $struct:$state_conv_backtracking, $struct:$state_conv_accepted, $struct:$state_conv_failed, $struct:$state_conv_bailed_out, $struct:$state_conv_flushed];
    $init: $struct:$state_conv_idle;

    $transition: (from: $state_conv_idle, to: $state_conv_compiled, on: "conv_routed");
    $transition: (from: $state_conv_compiled, to: $state_conv_running, on: "search_started");
    $transition: (from: $state_conv_running, to: $state_conv_running, on: "step_ok");
    $transition: (from: $state_conv_running, to: $state_conv_backtracking, on: "choice_failed");
    $transition: (from: $state_conv_backtracking, to: $state_conv_running, on: "alternative_taken");
    $transition: (from: $state_conv_backtracking, to: $state_conv_backtracking, on: "frame_popped");
    $transition: (from: $state_conv_running, to: $state_conv_accepted, on: "match_reached");
    $transition: (from: $state_conv_backtracking, to: $state_conv_failed, on: "stack_empty");
    $transition: (from: $state_conv_running, to: $state_conv_bailed_out, on: "budget_exceeded");
    $transition: (from: $state_conv_backtracking, to: $state_conv_bailed_out, on: "budget_exceeded");
    $transition: (from: $state_conv_compiled, to: $state_conv_failed, on: "cancel_requested");
    $transition: (from: $state_conv_running, to: $state_conv_failed, on: "cancel_requested");
    $transition: (from: $state_conv_backtracking, to: $state_conv_failed, on: "cancel_requested");
    $transition: (from: $state_conv_accepted, to: $state_conv_flushed, on: "flush_done");
    $transition: (from: $state_conv_failed, to: $state_conv_flushed, on: "flush_done");
    $transition: (from: $state_conv_bailed_out, to: $state_conv_flushed, on: "flush_done");
    $transition: (from: $state_conv_flushed, to: $state_conv_idle, on: "return_to_pool");
}
```

- **RGX-FSM-29** (MUST) **CONV lane invariants.** (1) every path from `conv_compiled` reaches `conv_flushed` and `conv_idle`; (2) the three outcomes are exclusive per search; `budget_exceeded` takes precedence over `choice_failed` in the same step and `cancel_requested` over both; (3) a `conv_bailed_out` search is always followed by a CDA run of the same search (RGX-CONV-07), never by a result of the lane; (4) the coordinator gains the self-loop events `conv_route` (C25) and `conv_bailout` (C26) and the events C27..C30 of this revision; (5) the machine is the specification of the second, lean backtracking executor of the engine (RGX-CONV-01); each state is its own `$struct: $state_*` (E4001).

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
| `*_parallel` entry points (`find_iter_parallel`, `find_all_parallel`, `replace_all_parallel`, `split_parallel`, `is_match_parallel`, `PatternSet` equivalents, batches) | ASYNC (`$handle[..]`) | clone creation and chunk scans run off the caller (RGX-CLONE-58) |
| clone creation, scale-up and scale-down | ASYNC | request to `$vetra_host_ctrl`, warm-pool pointer flip; no regex gate (RGX-CLONE-10) |
| fork flush / lane compaction | not a gate | pure-local, part of the step (RGX-CDA-FLUSH-01) |
| CRL block production, `demand`/`cancel`/`summary` rings | ASYNC (production), COMPUTE (lookup); no SYNC-GATE | in-process SPSC rings with `(epoch, block)` logical time; the job's one `__pipeline__` slot covers both lanes (RGX-CRL-07, 16) |
| `__pipeline__` waitlist slot commit | SYNC-GATE | `O(1)`, non-allocating |
| `$stmac` active-state-pointer commit | SYNC-GATE | single CAS (state-machines 1.6.2) |
| program publication | not a gate | one atomic release store of an immutable value |
| ReDoS hand-off to PikeVM | not a gate | pure-local deterministic mode |
| `$spec_predict` pre-arming, `$rate_limiter` pacing | ASYNC (interrupt/tick driven) | non-semantic |

- **RGX-ASY-01** (MUST) Every operation of the engine and library has exactly the class of the table; an implementation MUST NOT make an ASYNC operation block its caller or a COMPUTE operation park.
- **RGX-ASY-02** (MUST) **Minimal gates.** Exactly three synchronous gates exist in the regex subsystem: the arbitration-cell publication (RGX-DIV-08), the `__pipeline__` waitlist slot commit, and the `$stmac` state-pointer commit (RGX-FSM-04). Each is `O(1)` and allocation-free. Compilation, program publication, memo access, the lazy-DFA fill, PikeVM stepping and the ReDoS hand-off are never executed inside a gate. The library owns no gate of its own (library 1.1); the mmap page-table commit of library 9 is the engine's gate.
- **RGX-ASY-03** (MUST) **COMPUTE facade over ASYNC engine.** A library call such as `Pattern.compile` is the inline await of `regex_compile` on the calling routine: it runs to completion without suspension; its cost is bounded by RGX-LIM-* (`O(pattern length + program size)`); the immutable result is published by one atomic release store so that other routines observe either no program or a complete one.
- **RGX-ASY-04** (MUST) **Cancellation.** Cancellation is cooperative through the `CancelToken` / routine stop token. It is checked: between compile stages and every `64 KiB` of program growth; at every chunk boundary of a stream; every `1 MiB` of haystack in a COMPUTE search; at every lane-step boundary of a divergent window; between iterations of `find_iter`/`findall`/`sub`/`split`; every `65 536` steps of the recurrent-memory matcher. A cancelled operation stops at the next check, raises `ERR_RE_CANCELLED` once, publishes no program, leaves no cache or memo entry in an inconsistent state, and delivers no match after the cancel point; matches delivered before it stay valid.
- **RGX-ASY-05** (MUST) **Preemption.** A COMPUTE search over a haystack larger than `4 MiB` inserts a cooperative `$yield` every `1 MiB` (library 1.1); a PikeVM/recurrent-memory matcher hand-off run longer than that is likewise preemptible at chunk boundaries (RGX-PIK-07). A compile inserts a `$yield` between stages when the pattern exceeds `64 KiB` or the program exceeds `1 MiB`.
- **RGX-ASY-06** (MUST) **Determinism.** The result of a call (spans, captures, errors other than `ERR_RE_CANCELLED`) is a function of `(program, haystack, search start, flags, limits)` only. It MUST NOT depend on: SIME vs MIME vs scalar emulation, lane count (`16`/`32`/`64`/warp), thread count, clone count, flush on or off (RGX-CDA-FLUSH-04), ISA, GPU or CPU, prefilter on or off, strategy (ladder rung), cache state or clears, memo hits, per-process hash seed, chunk partition, scheduling order, pre-arming, rate limiting or pipelining. Only latency, throughput and memory may differ.
- **RGX-ASY-07** (MUST) **Window splitting.** A scan window is at most `2^40 - 1` bytes (RGX-DIV-08); longer haystacks are split into overlapped windows with the merge rule of RGX-DIV-15 and the same results.
- **RGX-ASY-08** (MUST) **Streaming chunk boundaries.** The rules of RGX-FSM-12..17 apply; an implementation MUST NOT require chunks to be scalar-aligned or to end at a match boundary.
- **RGX-ASY-09** (MUST) **Required carry.** The retained window at a chunk end is `max(max_lookbehind, required_lookbehind, 4, span from the earliest live thread start to the stream end)` bytes, where `max_lookbehind` is the argument of `StreamMatcher.new` (default `256`), `required_lookbehind` is the program fact of RGX-AST-04 (look-behind body length, `\b` previous scalar, line-anchor byte), `4` covers a partial scalar plus the previous scalar for `\b`, and the live-thread span makes unbounded and long matches resumable. A user value below the program's requirement is raised to it (never an error).
- **RGX-ASY-10** (MUST) **Unbounded matches in streams.** A match whose length would exceed `max_match_len` (default `65 536`) is, in the default (non-strict) mode of a regular program, **cut** at `max_match_len` (strict is the default for RM programs, and `max_match_len` is at most `memory_budget / 4`, RGX-BMB-22) and reported as a span ending there, `bytes_consumed` then exceeds the span end and a `$std::log` warning is recorded; in strict mode it raises `ERR_RE_STREAM_WINDOW_OVERFLOW`. This is the single declared deviation from RGX-FSM-13; patterns with a finite maximal match length at most `max_match_len` never deviate; in-memory scans (`ParallelRegexWorkerPool`, `Pattern.search`) never cut.
- **RGX-ASY-11** (MUST) Delivered spans are in ascending start order, non-overlapping, never repeated, and obey the adjacency rule of RGX-SEM-07 across chunk and window boundaries.
- **RGX-ASY-12** (MUST) **Thread-safety of compiled programs.** A compiled `Pattern`, `BytePattern`, `PatternSet` and `CompiledRegex` are immutable after publication and `Send + Sync`; any number of routines may search concurrently without locks. `MatchIterator`, `StreamMatcher` and `GrepEngine` are `Send` only (they own cursor state). Publication uses an atomic release store and acquire loads.
- **RGX-ASY-13** (MUST) **Per-thread scratch.** Capped lazy-DFA tables, the CDA's `N` and `V` (fork memory, `n_div * k` words), recurrent-memory sub-run stacks and capture arrays live in a per-program pool of scratch checked out lock-free (a clone owns its own, RGX-CLONE-06); a `$worker_pool` of `N` workers holds at most `N` caches; a cache is never used by two searches at once; checking a cache out resets it as needed (RGX-DFA-15).
- **RGX-ASY-14** (MUST) **Allocation.** `is_match`, `find` and `captures` allocate nothing on the hot path beyond the checked-out scratch; the haystack is borrowed; owned `Match` values copy matched text unless a `*_views` entry point is used (valid until the next `next()`); capture slots are `O(groups)` per search.
- **RGX-ASY-15** (MUST) **Interrupt handlers.** `$intr` / `$intr_cycle` handlers of the regex runtime only dispatch (enqueue a chunk continuation, tick the pacing counters); they MUST NOT run the matcher inline, allocate, or block.
- **RGX-ASY-16** (MUST) **Performance features are semantically inert.** `$spec_predict` pre-arming, near-miss reuse, `$rate_limiter`, pipelining, memoization, prefilters and `persistancedepth` MUST NOT change any result (RGX-ASY-06); an implementation MUST be able to disable each of them in test builds and the conformance suite MUST pass with each disabled (RGX-TST-04).
- **RGX-ASY-17** (MUST) **Grep ordering.** Within one file `GrepEngine` delivers lines strictly in order; across files of a parallel directory search the order is non-deterministic (library 7.2); `threads <- 1` or a sorting sink gives a deterministic order. The pattern semantics inside every line are those of this rule book.

---

# 10. CONFORMANCE SUITE

## 10.1 How to read the vectors

- **RGX-TST-01** (MUST) The tables of Sections 10.2 to 10.7 are normative test vectors: **288** in total (with the additions of Sections 10.10 to 10.15, which are normative too and bring the suite to **1554** vectors: 94 parallel/clone vectors, 334 Python-compat vectors, 53 counting vectors, 30 recurrent-memory vectors, 8 budget vectors, 94 structural-bound vectors (Section 10.16, including 40 eligibility/budget vectors) and 64 companion-reverse-lane vectors (Section 10.16.11), 193 adaptive-k / adaptive-spawn / work-ceiling / look-ahead / stream-window vectors (Sections 10.16.12-10.16.16) and 80 FROZEN-lane vectors (Section 10.16.17), 93 learned-set vectors (Section 10.16.18), 56 learned-reverse-lane vectors (Section 10.16.19) and 74 CONV vectors (Section 10.16.20), 23 flush-trace vectors and 30 k-bomb vectors) (165 core vectors in 10.2, 19 string-layer vectors, 15 split/substitute vectors, 59 diagnostic vectors, 18 Unicode/byte vectors, 12 streaming vectors). A conforming implementation produces exactly the stated result in the stated mode; the vectors are part of the rule book and are cited as `TV-<group><nn>`.
- **RGX-TST-02** (MUST) Conventions of the tables. *Pattern* is the pattern **value** written as a raw string (Section 2). *Flags*: inline letters or API flags; `-` = none. *Haystack* is written as a plain-string literal (`\U{..}` for non-ASCII or invisible scalars; the engine compares the resulting scalars). *Expected*: `find:` the span of the first match as `[start,end)` in **byte offsets**, followed by `; i=span` for each capture group `i` when captures are listed (`-` = unset); `iter:` the spans of `find_iter` per RGX-SEM-07; `no match` = `None`. *Mode*: `L` default linear engines; `LL` = `LeftmostLongest`; `RM` = `RecurrentMemory` enabled (in the default engine every `RM` vector fails with `ERR_RE_UNSUPPORTED_FEATURE` at the offset of the RM construct). *Src*: `P` = reproduced with Python `re` (below); `H` = derived by hand from the rules.
- **RGX-TST-03** (MUST) **Provenance of `P` vectors.** Python 3.14 `re` reproduced every `P` row through a mechanical translation: flag letters `i m s x a` map to `re.I re.M re.S re.X re.A`; Vetra `$` (no `m`) is Python `\Z` and Vetra `\z` is Python `\Z`; Vetra `\Z` is `(?=\n?\Z)`; `(?<n>..)` and `(?'n'..)` are `(?P<n>..)`; `\x{..}` and `\U{..}` are the literal scalar; `\Q..\E` is the escaped text; `\p{..}`, `[[:..:]]`, `\h`, `\R`, `\N` and the set operators `&& -- ~~` are the equivalent explicit classes; `\b{start}` is `\b(?=\w)` and `\b{end}` is `(?<=\w)\b`; a mid-pattern flag directive is a scoped group; `find_iter` is the algorithm of RGX-SEM-07 run over `Pattern.search(text, pos)` (so context assertions see the text before `pos`, as `find_at` requires); offsets are converted from code-point indexes to UTF-8 byte offsets. **Where Python differs** the row is `H`: `$` and `\Z` before a final newline; the adjacent empty match (`re.sub("x*","-","abxd")`); simple **lower-casing** instead of CaseFolding C+S (`(?i)i` matches U+0130, `(?i)ı` matches `I` in Python); `\w` and combining marks; set operations and nested classes; variable-width look-behind; `LeftmostLongest` (the `ll` rows were computed by brute force over `fullmatch(text, start, end)` for the leftmost start and the longest end); POSIX classes; `\X`; the byte-mode and diagnostic vectors.
- **RGX-TST-04** (MUST) **Strategy matrix.** Every `L`/`LL` vector MUST pass on: the PikeVM oracle; every eligible rung of the ladder forced by `Engine::{Dfa, PikeVm, OnePass, RecurrentMemory}` where the engine accepts the pattern; with the prefilter on and off; with the divergent accelerator on (SIME, MIME and scalar emulation) and off; with the simplifier on and off; with the minimizer on and off for eager programs; with `to_bytes`/`from_bytes` round trip; and, for the `find` and `iter` rows, through the streaming matcher with every partition of the haystack into at most three chunks. Every `RM` vector MUST pass on rung 8 and, when the table is a bit set (empty signature, RGX-RMM-05), also on rung 5. Test hooks `find_pikevm`, `find_divergent` and forced-rung entry points are the ones named in [`regex-parser-engine.md`](../engines/regex-parser-engine.md) (`regex_find_forced`, PENDING R2-AFIX-01).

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

### 10.2.8 Recurrent-memory matcher constructs (RM mode)

| ID | Pattern | Flags | Haystack | Expected (byte offsets) | Mode | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-: | :-- |
| TV-H01 | `r"(a)\1"` | - | `"xaa"` | find: [1,3) | RM | P | RM |
| TV-H02 | `r"(?P<q>[\x27\x22]).*?(?P=q)"` | - | `"say \"hi\" ok"` | find: [4,8) | RM | P | RM; quote class written with \x27 and \x22 because a raw string cannot hold a double quote |
| TV-H03 | `r"(?<q>a)\k<q>"` | - | `"aa"` | find: [0,2) | RM | P | RM |
| TV-H04 | `r"a(?=b)"` | - | `"ab"` | find: [0,1) | RM | P | RM |
| TV-H05 | `r"a(?!b)"` | - | `"ab ac"` | find: [3,4) | RM | P | RM |
| TV-H06 | `r"(?<=a)b"` | - | `"ab"` | find: [1,2) | RM | P | RM |
| TV-H07 | `r"(?<!a)b"` | - | `"ab cb"` | find: [4,5) | RM | P | RM |
| TV-H08 | `r"(?>a+)b"` | - | `"aab"` | find: [0,3) | RM | P | RM |
| TV-H09 | `r"(?>a+)ab"` | - | `"aaab"` | find: no match | RM | P | RM |
| TV-H10 | `r"a++b"` | - | `"aab"` | find: [0,3) | RM | P | RM |
| TV-H11 | `r"a*+a"` | - | `"aaa"` | find: no match | RM | P | RM |
| TV-H12 | `r"(?i)(a)\1"` | - | `"aA"` | find: [0,2) | RM | P | RM; backreference compares under case folding |
| TV-H13 | `r"(?=(a+))a*b\1"` | - | `"baaabac"` | find: [3,6) | RM | P | RM |
| TV-H14 | `r"(\w)\w*\1"` | - | `"abca"` | find: [0,4) | RM | P | RM |
| TV-H15 | `r"(?<=\d{3})x"` | - | `"123x"` | find: [3,4) | RM | P | RM; bounded lookbehind |
| TV-H16 | `r"(?<=a\|bc)d"` | - | `"bcd"` | find: [2,3) | RM | H | RM; bounded alternation lookbehind (Python rejects: differing widths) |
| TV-H17 | `r"(?<![a-z])\d"` | - | `"a1 2"` | find: [3,4) | RM | P | RM |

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

Default engine, text mode, default limits unless the Mode column says otherwise (`RM` = `RecurrentMemory` on, default `cost_budget` and `memory_budget`). `offset` is RGX-GEN-08. `ERR_RE_PATTERN_SYNTAX_ERROR` is abbreviated `SYNTAX`.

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
| TV-I30 | `r"(?<=a+)b"` | L | `ERR_RE_UNSUPPORTED_FEATURE (with RM: ERR_RE_LOOKBEHIND_UNBOUNDED)` | `0` | RGX-GEN-07, RGX-SUP-04 |
| TV-I31 | `r"a{4294967295}"` | L | `ERR_RE_QUANTIFIER_OVERFLOW` | `1` | RGX-LIM-04 |
| TV-I32 | `r"(a{1000}){1000}"` | L | accepted (two counting states, RGX-CNT-14) | - | RGX-LIM-05, RGX-CNT-15 |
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
| TV-I52 | `r"a{4294967294}"` | L | accepted | - | RGX-LIM-04 |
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
| TV-K11 | `r"(?<=a)b"` | - | `["a", "b"]` | [1,2) | RM mode; carry window holds the look-behind byte |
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
- **RGX-TST-16** (MUST) **Budget laws.** For regular patterns the PikeVM thread count never exceeds `m`, the number of steps never exceeds `m * (n + 1)`, and the DFA never exceeds `dfa_size_limit`; for RM programs the cost and the exhaustion point of a fixed search are identical on every target (RGX-RMM-11).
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
- **RGX-TST-21** (MUST) **ReDoS corpus.** Each row is run in the default engine; the check is on **work counters** (PikeVM steps, DFA states built, recurrent-memory matcher steps), not on wall-clock time, with the bound `work <= c * m * (n + 1)` for a fixed small `c`, and doubling `n` at most doubles the work (plus the lazy-DFA warm-up). The same patterns with `RecurrentMemory` and a back-reference appended must terminate with a result or `ERR_RE_COST_BUDGET_EXCEEDED`, never hang.

| Pattern | Haystack family | Why it is hard for backtrackers (and cheap for the recurrent-memory matcher, which memoises them) |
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

## 10.10 Parallel (clone) vectors (Section 13)

**RGX-TST-01a** (MUST) The vectors of Sections 10.10 to 10.15 are normative additions to the 288 of RGX-TST-01; the totals are stated in RGX-TST-01. Conventions: *Cuts* are requested byte offsets (`requested -> effective` when a cut inside a scalar is moved forward, RGX-CLONE-19); *Expected* is the `iter:` span list of the **sequential** run, which every clone count and every partition MUST reproduce (RGX-CLONE-02); `PC` = the expected value was computed with CPython `re` through the iteration of RGX-SEM-07 and the chunk model of Section 13 (the merge of RGX-CLONE-26 with memo intervals and repair) was reproduced by the script `.dmp/.oth/round3/tools/regex_clone_check.py` for the stated cuts **and for every partition into at most four chunks, each with complete, empty and one-entry-truncated traces** (RGX-CLONE-25); the script also ran 800 random pattern/haystack cases in both dialects.

### 10.10.1 Partition vectors (`find_iter` under chunk merge)

| ID | Pattern | Flags | Haystack | Cuts | Expected | Src | Note |
| :-- | :-- | :-: | :-- | :-- | :-- | :-: | :-- |
| TV-P01 | `\d{6}` | - | `ab123456cd` | [5] | [2,8) | PC | match straddles the cut |
| TV-P02 | `\d{6}` | - | `ab123456cd` | [3, 4, 6, 7] | [2,8) | PC | four cuts inside one match |
| TV-P03 | `ab+c` | - | `xabbbbcxabc` | [4, 9] | [1,7) [8,11) | PC | two straddling matches |
| TV-P04 | `ab+c` | - | `xabbbbcxabc` | [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] | [1,7) [8,11) | PC | one byte chunks |
| TV-P05 | `[a-z]+@[a-z]+\.com` | - | `mail bob@site.com now` | [9] | [5,17) | PC | cut inside the local part |
| TV-P06 | `\w+` | - | `alpha beta gamma` | [3, 8, 13] | [0,5) [6,10) [11,16) | PC | words split by cuts |
| TV-P07 | `(?:ab)+` | - | `xababababy` | [4] | [1,9) | PC | repetition straddles |
| TV-P08 | `a.*b` | - | `a1b\nxa22b` | [2, 7] | [0,3) [5,9) | PC | `.` stops at newline |
| TV-P09 | `a.*b` | s | `a1\n22b a` | [3] | [0,6) | PC | dot-all unbounded run crosses the cut |
| TV-P10 | `\s+` | - | `a  b   c` | [2, 5] | [1,3) [4,7) | PC | runs of white space |
| TV-P11 | `x{3,5}` | - | `xxxxxxxxxx` | [4] | [0,5) [5,10) | PC | bounded repeat, two matches |
| TV-P12 | `(a\|ab)(c\|bcd)` | - | `abcdabcd` | [1, 5] | [0,4) [4,8) | PC | priority across cuts |
| TV-P13 | `abc\|bcd` | - | `abcd` | [1] | [0,3) | PC | hidden start: chunk 1 finds [1,4) but [0,3) hides it (repair) |
| TV-P14 | `abc\|bcd\|cde` | - | `abcde` | [1, 2] | [0,3) | PC | two hidden starts |
| TV-P15 | `ab\|bcd` | - | `abcd` | [1] | [0,2) | PC | hidden start, repair finds nothing earlier |
| TV-P16 | `aba\|bab` | - | `ababab` | [1, 2, 3] | [0,3) [3,6) | PC | overlapping candidates in every chunk |
| TV-P17 | `x*` | - | `abxd` | [3] | [0,0) [1,1) [2,3) [4,4) | PC | empty match adjacent to previous match at the cut |
| TV-P18 | `x*` | - | `abxd` | [2] | [0,0) [1,1) [2,3) [4,4) | PC | cut before the match |
| TV-P19 | `x*` | - | `xxab` | [1] | [0,2) [3,3) [4,4) | PC | adjacent empty match skipped |
| TV-P20 | `x*` | - | `xxab` | [2] | [0,2) [3,3) [4,4) | PC | cut exactly at the match end |
| TV-P21 | `\b` | - | `ab cd` | [1, 3] | [0,0) [2,2) [3,3) [5,5) | PC | zero-width boundary matches |
| TV-P22 | `(?m)^` | m | `a\nb\n` | [2] | [0,0) [2,2) [4,4) | PC | line start at the cut |
| TV-P23 | `(?m)$` | m | `a\nb\n` | [2] | [1,1) [3,3) [4,4) | PC | line end before the cut |
| TV-P24 | `` | - | `\xe9` | [1] -> [] | [0,0) [2,2) | PC | cut inside a scalar moves to byte 2 |
| TV-P25 | `` | - | `a\xe9b` | [2, 3] -> [3, 3] | [0,0) [1,1) [3,3) [4,4) | PC | two cuts inside / after a two-byte scalar |
| TV-P26 | `\B` | - | `abc` | [1] | [1,1) [2,2) | PC | non-boundary at the cut |
| TV-P27 | `.` | - | `a\xe9b\u20acc` | [2, 4, 5] -> [3, 4, 7] | [0,1) [1,3) [3,4) [4,7) [7,8) | PC | cuts inside two- and three-byte scalars |
| TV-P28 | `[^\W\d_]+` | - | `h\xe9llo w\xf6rld` | [2, 9] -> [3, 10] | [0,6) [7,13) | PC | letters, cut inside a scalar |
| TV-P29 | `€+` | - | `x\u20ac\u20acy\u20ac` | [2, 5, 6] -> [4, 7, 7] | [1,7) [8,11) | PC | repeated three-byte scalar |
| TV-P30 | `(?m)^\w+$` | m | `foo\nbar baz\nqux` | [2, 5, 9] | [0,3) [12,15) | PC | line-anchored, cuts inside lines |
| TV-P31 | `(?m)^#.*$` | m | `#a\nb\n#c d\n#e` | [1, 3, 6] | [0,2) [5,9) [10,12) | PC | comment lines |
| TV-P32 | `\Afoo` | - | `foofoo` | [3] | [0,3) | PC | start anchor never matches in chunk 1 |
| TV-P33 | `foo\Z` | - | `foofoo` | [3] | [3,6) | PC | end anchor only in the last chunk |
| TV-P34 | `\bfoo\b` | - | `foo foobar foo` | [1, 5, 12] | [0,3) [11,14) | PC | word boundary at the cuts |
| TV-P35 | `(?m)^x` | m | `ax\nxb\nx` | [2, 3, 6] | [3,4) [6,7) | PC | line start seen through the cut |
| TV-P36 | `(?i)ab` | i | `AbaBab` | [1, 3] | [0,2) [2,4) [4,6) | PC | case folding |
| TV-P37 | `(?s)a.b` | s | `a\nbxa\nb` | [2, 5] | [0,3) [4,7) | PC | dot-all |
| TV-P38 | `a b # c` | x | `abab` | [1] | [0,2) [2,4) | PC | extended mode |
| TV-P39 | `a\|ab` | - | `abab` | [1, 3] | [0,1) [2,3) | PC | leftmost-first |
| TV-P40 | `a+?` | - | `aaaa` | [2] | [0,1) [1,2) [2,3) [3,4) | PC | lazy quantifier: one match per byte |
| TV-P41 | `(a+)(b+)?` | - | `aabaaab` | [2, 4] | [0,3) [3,7) | PC | captures: group 0 spans listed |
| TV-P42 | `(?:a\|ab)(?:c\|bcd)?` | - | `abcdabcd` | [2, 4] | [0,4) [4,8) | PC | optional tail |
| TV-P43 | `a{2}` | - | `aaaaa` | [1, 3] | [0,2) [2,4) | PC | exact repeat |
| TV-P44 | `\d+(?:\.\d+)?` | - | `3.14 and 2.71 and 42` | [2, 6, 13] | [0,4) [9,13) [18,20) | PC | decimal numbers |
| TV-P45 | `[A-Z][a-z]+` | - | `Alpha Beta Gamma` | [3, 9] | [0,5) [6,10) [11,16) | PC | capitalised words |
| TV-P46 | `(?:\r?\n)+` | - | `a\r\n\r\nb\nc` | [2, 3, 5] | [1,5) [6,7) | PC | line breaks |
| TV-P47 | `\w+(?=,)` | - | `ab,cd,ef` | [1, 4] | [0,2) [3,5) | PC | look-ahead (RM program, partition only when rm_poly, RGX-RMM-20) |
| TV-P48 | `(?<=,)\w+` | - | `ab,cd,ef` | [3, 4, 6] | [3,5) [6,8) | PC | look-behind (RM program, rm_poly) |
| TV-P49 | `(\w)\1` | - | `aabbcdde` | [1, 3, 5] | [0,2) [2,4) [5,7) | PC | back-reference: never partitioned (RGX-CLONE-30); the model run only shows equality |

### 10.10.2 Batch vectors (RGX-CLONE-31)

Each haystack is searched whole by one clone; the result list is in input order and each element equals the individual call.

| ID | Pattern | Flags | Haystacks | Expected per haystack (`iter:`) | Note |
| :-- | :-- | :-: | :-- | :-- | :-- |
| TV-Q01 | `\d+` | - | `a1b22` ; `""` ; `no` ; `333` ; `4 5 6` | [1,2) [3,5) ; (none) ; (none) ; [0,3) ; [0,1) [2,3) [4,5) | five haystacks, three clones |
| TV-Q02 | `x*` | - | `abxd` ; `""` ; `x` | [0,0) [1,1) [2,3) [4,4) ; [0,0) ; [0,1) | empty-match rules per haystack |
| TV-Q03 | `(a\|ab)(c\|bcd)` | - | `abcd` ; `abcdabcd` ; `zz` | [0,4) ; [0,4) [4,8) ; (none) | priority per haystack |
| TV-Q04 | `\bfoo\b` | - | `foo` ; `a foo b` ; `foofoo` ; ` foo foo ` | [0,3) ; [2,5) ; (none) ; [1,4) [5,8) | boundaries per haystack |
| TV-Q05 | `(?m)^\w` | m | `a\nb` ; `\n` ; `x` | [0,1) [2,3) ; (none) ; [0,1) | anchors never see the other haystacks |

### 10.10.3 Python-dialect iteration under chunk merge (RGX-PYC-07, RGX-CLONE-27)

| ID | Pattern | Flags | Haystack | Expected (`finditer`, CPython) | Src | Note |
| :-- | :-- | :-: | :-- | :-- | :-: | :-- |
| TV-R01 | `x*` | - | `abxd` | [0,0) [1,1) [2,3) [3,3) [4,4) | PC | adjacent empty match reported |
| TV-R02 | `(?:\|a)` | - | `a` | [0,0) [0,1) [1,1) | PC | the empty path is rejected at the same position, then `a` matches |
| TV-R03 | `^\|\w+` | m | `foo bar` | [0,0) [0,3) [4,7) | PC | empty then non-empty at the same start |
| TV-R04 | `\b` | - | `ab cd` | [0,0) [2,2) [3,3) [5,5) | PC | zero width |
| TV-R05 | `a*` | - | `baac` | [0,0) [1,3) [3,3) [4,4) | PC | empty before and after a run |
| TV-R06 | `\s*` | - | `a b` | [0,0) [1,2) [2,2) [3,3) | PC | empty and non-empty |
| TV-R07 | `(?:\|a)+?` | - | `aa` | [0,0) [0,1) [1,1) [1,2) [2,2) | PC | lazy nullable |

### 10.10.4 Policy vectors (RGX-CLONE-22, RGX-CLONE-41)

Computed by the formulas of the rules (`min_chunk_bytes = 262 144`, `max_chunk_bytes = 64 MiB`, `align_up` to 64).

| ID | Quantity | Inputs | Result | Note |
| :-- | :-- | :-- | :-: | :-- |
| TV-PS01 | chunk size | `n = 67108864`, clones `8`, `oversubscribe = 4` | `2097152` | 32 chunks |
| TV-PS02 | chunk size | `n = 4194304`, clones `4`, `oversubscribe = 4` | `262144` | 16 chunks |
| TV-PS03 | chunk size | `n = 1073741824`, clones `16`, `oversubscribe = 4` | `16777216` | 64 chunks |
| TV-PS04 | chunk size | `n = 10485760`, clones `2`, `oversubscribe = 4` | `1310720` | 8 chunks |
| TV-PS05 | chunk size | `n = 1073741824`, clones `1`, `oversubscribe = 4` | `67108864` | 16 chunks |
| TV-PS06 | chunk size | `n = 100`, clones `8`, `oversubscribe = 4` | `262144` | 1 chunks |
| TV-PS07 | chunk size | `n = 314572800`, clones `4`, `oversubscribe = 4` | `19660800` | 16 chunks |
| TV-PS08 | chunk size | `n = 5242881`, clones `3`, `oversubscribe = 4` | `436928` | 12 chunks |
| TV-PS09 | clone count | `Depth = 8`, `theta = 8`, `Pool_base = 1`, `Pool_max = 16` | `1` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |
| TV-PS10 | clone count | `Depth = 9`, `theta = 8`, `Pool_base = 1`, `Pool_max = 16` | `2` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |
| TV-PS11 | clone count | `Depth = 16`, `theta = 8`, `Pool_base = 1`, `Pool_max = 16` | `2` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |
| TV-PS12 | clone count | `Depth = 17`, `theta = 8`, `Pool_base = 1`, `Pool_max = 16` | `4` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |
| TV-PS13 | clone count | `Depth = 64`, `theta = 8`, `Pool_base = 1`, `Pool_max = 16` | `8` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |
| TV-PS14 | clone count | `Depth = 1000`, `theta = 8`, `Pool_base = 1`, `Pool_max = 16` | `16` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |
| TV-PS15 | clone count | `Depth = 100`, `theta = 8`, `Pool_base = 2`, `Pool_max = 16` | `16` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |
| TV-PS16 | clone count | `Depth = 100`, `theta = 8`, `Pool_base = 2`, `Pool_max = 64` | `32` | `min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` |

### 10.10.5 Planning vectors (RGX-CLONE-14, RGX-CLONE-15)

| ID | Program | Setting | Class | Reason |
| :-- | :-- | :-- | :-- | :-- |
| TV-PL01 | `\d+` | default | `PS_LINE` | `\n` is a barrier byte (RGX-CLONE-17); chunks independent, no repair |
| TV-PL02 | `a.*b` with `s` | default | `PS` (shared) | unbounded run-out limited by `runout_limit` (RGX-CLONE-23) |
| TV-PL03 | `\bfoo\b` | copy mode, `ctx_back = 4` | `PS_COPY` | bounded context (RGX-CLONE-21) |
| TV-PL04 | `(a)\1` | default, `RecurrentMemory` on | `SEQ` (a) | back-reference (RGX-CLONE-15(a)) |
| TV-PL05 | `(?<=a)b` | `RecurrentMemory` on, `cost_budget >= rm_cost_ceiling` | `PS` (`rm_poly`) | RGX-RMM-20 |
| TV-PL06 | `(?<=a)b` | `RecurrentMemory` on, `cost_budget = 1000` | `SEQ` (b) | a chunk-local search could exhaust a budget the sequential run would not |
| TV-PL07 | `\G\d` | default | `SEQ` (c) | `\G` depends on the search start (RGX-SUP-09) |
| TV-PL08 | `\X` | shared mode | `PS` (shared only) | `needs_unbounded_context` |
| TV-PL09 | `\X` | copy mode | `SEQ` (e) | unbounded context cannot be copied |
| TV-PL10 | `(?m)^x` | copy mode, window without `ctx_back` | `SEQ` (e) | context-dependent anchor without context bytes |
| TV-PL11 | `a+b` | forced `Engine::RecurrentMemory` | `SEQ` (f) | ReDoS-guarded program (RGX-RMM-16) |
| TV-PL12 | `(?>a+)b` | `RecurrentMemory` on, ample budget | `PS` (`rm_poly`) | atomic group, empty signature |
| TV-PL13 | `PatternSet` of 3 literals | default | `PS` | combined DFA composed by RGX-CLONE-29 |
| TV-PL14 | `(a|b)*a(a|b){20}` | default | `PS` (linear class, `k = 1`) | CDA program, `m_cda = 7` |
| TV-PL15 | `^|\w+` (Python dialect) | `PythonRe` | `PS` | `adv` in the memo key (RGX-CLONE-24) |
| TV-PL16 | `(\w)\1` over a batch of 8 haystacks | default, `RecurrentMemory` on | `SEQ` per haystack, **batch parallel** | RGX-CLONE-31: each search is whole |
| TV-PL17 | `\d+` over 1 MiB | default | `SEQ` (g) | below `min_parallel_bytes = 4 MiB` (RGX-CLONE-40) |

## 10.11 Parallel properties and fault injection

- **RGX-TST-24** (MUST) **Clone-count and partition invariance.** Every vector of Sections 10.2-10.7 and 10.10-10.14 is run through the parallel entry points with clone counts `1..8` and with every partition of the haystack into at most four chunks (all cut sets, including cuts inside scalars): spans, captures, order, errors and diagnostics MUST equal the sequential run (RGX-CLONE-02, RGX-CLONE-56).
- **RGX-TST-25** (MUST) **Truncation, loss and cancellation.** The property of RGX-TST-24 holds when each chunk trace is complete, empty or truncated after one entry (RGX-CLONE-25), when a clone is lost at a random chunk and the chunk is re-run (RGX-CLONE-48), when the job falls back to one clone at a random step (RGX-CLONE-49) and when a cancel arrives at a random safepoint (the delivered matches are the prefix of the sequential result, then `ERR_RE_CANCELLED` once, RGX-CLONE-50).
- **RGX-TST-26** (MUST) **Counting oracle.** For every pattern with counted bounds `n <= 64` the CDA result (spans, captures, order) equals that of the **expansion semantics** (`m` copies then `n - m` nested optionals) computed by the oracle (RGX-CNT-25), and equals CPython `re` on the common subset.
- **RGX-TST-27** (SHOULD) **Benchmarks** (informational, RGX-CLONE-57, RGX-CDA-29): `rgx_find_all_parallel_1gib` with 1, 2, 4, 8, 16 clones; `rgx_cda_linear_scaling` (time over `L = 2^10..2^26` must fit `a * L + b`); `rgx_kbomb_k20` (`(a|b)*a(a|b){20}` over 64 MiB: time within a small factor of `a+`, no more than `m_cda = 7` states, flush on versus flush off); `rgx_batch_throughput`.
- **RGX-TST-28** (MUST) **Flush equivalence.** With flush enabled and disabled (RGX-CDA-FLUSH-04) every vector gives identical results, and for every search the flush-on high-water mark of the volatile recurrent memory is `<=` the flush-off one and equals the maximum number of live forks (RGX-CDA-FLUSH-12); the counters satisfy the identity of RGX-CDA-FLUSH-11.
- **RGX-TST-29** (MUST) **Linear-work law.** For every pattern of the linear class the work counter of a search satisfies `work <= L * (c1 + m_nd + n_div * k)` with `c1` fixed by the implementation, and doubling `L` at most doubles the work (counter-based, like RGX-TST-21); the engine and the PikeVM oracle agree on every vector (RGX-CDA-21).
- **RGX-TST-30** (MUST) **Dialect conformance.** The vectors of Section 10.12 equal the CPython results recorded with `sys.version`; vectors tagged `P14` are 3.14-only; the dialect passes the strategy matrix of RGX-TST-04 (CDA, forced engines, flush on/off, clone counts).

```vetra
$test: "rgx_prop_clone_count_invariance" {
    for (case in corpus("rgx_tv_core")) {
        $own CompiledRegex re <- (await regex_compile(case.pat, case.flags, RegexLimits::default())).unwrap();
        $var: $list[MatchSpan] seq <- regex_find_iter(&re, case.text).collect();
        for (clones in 1..9) {
            $var: ParallelPolicy pol <- ParallelPolicy { mode: ParallelMode::Require, min_clones: clones, max_clones: clones, min_parallel_bytes: 0u64, chunk_bytes: 4096u64 };
            $var: $list[MatchSpan] par <- (await regex_find_all_parallel(&re, case.text, pol)).unwrap();
            assert_eq(par, seq);                               # RGX-CLONE-02
        }
    }
}

$test: "rgx_tv_p13_hidden_start_repair" {
    $var: Pattern p <- Pattern.must_compile(r"abc|bcd", RegexFlags::None);
    $var: ParallelPolicy pol <- ParallelPolicy { mode: ParallelMode::Require, min_clones: 2u32, max_clones: 2u32, min_parallel_bytes: 0u64, chunk_bytes: 4096u64 };
    $var: ParallelResult[$list[Match]] r <- await p.find_all_parallel("abcd", pol);
    assert_eq(r.value.len(), 1u64);                            # [0,3): the chunk-local [1,4) is hidden (TV-P13)
    assert(r.stats.memo_misses >= 1u64);                        # the coordinator repaired
}

$test: "rgx_prop_flush_equivalence" {
    for (case in corpus("rgx_tv_cda")) {
        $own CompiledRegex re <- (await regex_compile(case.pat, case.flags, RegexLimits::default())).unwrap();
        $var: SearchTrace on <- regex_find_traced(&re, case.text, FlushMode::On);
        $var: SearchTrace off <- regex_find_traced(&re, case.text, FlushMode::Off);
        assert_eq(on.result, off.result);                      # RGX-CDA-FLUSH-04
        assert(on.forks_live_peak <= off.forks_live_peak);     # RGX-CDA-FLUSH-12
        assert_eq(on.forks_spawned, on.forks_flushed_fail + on.forks_flushed_dominated + on.forks_flushed_lower_priority + on.forks_accepted + on.forks_cancelled);
    }
}

$bench: "rgx_find_all_parallel_1gib"(iterations: 3, warmup: 1) { /? GB/s with 1, 2, 4, 8, 16 clones; repair_ratio on a log file ?/ }
$bench: "rgx_kbomb_k20_64mib"(iterations: 5, warmup: 1)       { /? (a|b)*a(a|b){20}: linear, 7 states, flush on/off ?/ }
```

## 10.12 Python `re` compatibility vectors (Section 14)

Every row was **generated by running CPython** (`sys.version` = `3.14.4 (main, Aug 20 2026, 10:41:58) [GCC 15.2.0]`) through `.dmp/.oth/round3/tools/gen_pyc_vectors.py`; no expectation was computed by hand. Columns: *Cat* (A anchors, B empty matches, C groups, D escapes, E inline flags and flags, F `str`/`bytes`, G Unicode classes, H case-insensitive, I quantifiers, J look-around, K conditionals, L substitution templates, M `split`/`findall`, N `escape`, O Match API, P `pos`/`endpos`, Q errors, R FutureWarning); *Op* the CPython call; *Subject* the subject string (`repr`) with extra arguments after `;`; *Expected* the CPython result: a Match as `[start,end) 'text' gN=..` (code point indexes, `None`, `-` unset), `error: <re.error.msg> @<pos>`, or `<ExceptionType>: <message>`, with `; warn: <message>` when CPython warns. Tag `P` = CPython 3.14.4 result, which is also the 3.13 result by the release notes except where tagged `P14` (3.14-only). Rows whose Vetra result intentionally differs (deviations D1-D10 of RGX-PYC-32) are: the `\N{..}` row of category D (D2), `re.L` rows of categories E and F (D3), and the `{4294967295}` rows (CPython raises `OverflowError`, mapped to `ERR_RE_QUANTIFIER_OVERFLOW`, RGX-PYC-18).

| ID | Cat | Op | Pattern | Flags | Subject | Expected (CPython) | Src |
| :-- | :-: | :-- | :-- | :-: | :-- | :-- | :-: |
| TV-Y001 | A | search | `a$` | `-` | `'a\n'` | `[0,1) 'a'` | P |
| TV-Y002 | A | search | `a$` | `-` | `'a\n\n'` | `None` | P |
| TV-Y003 | A | search | `a$` | `M` | `'a\nb'` | `[0,1) 'a'` | P |
| TV-Y004 | A | search | `a\Z` | `-` | `'a\n'` | `None` | P |
| TV-Y005 | A | search | `a\Z` | `-` | `'a'` | `[0,1) 'a'` | P |
| TV-Y006 | A | search | `\Aa` | `-` | `'ba'` | `None` | P |
| TV-Y007 | A | search | `$` | `-` | `'abc\n'` | `[3,3) ''` | P |
| TV-Y008 | A | search | `^` | `M` | `'a\nb\n'` | `[0,0) ''` | P |
| TV-Y009 | A | search | `$` | `M` | `'a\nb'` | `[1,1) ''` | P |
| TV-Y010 | A | search | `a$\n` | `-` | `'a\n'` | `[0,2) 'a\n'` | P |
| TV-Y011 | A | search | `(?m)^b$` | `-` | `'a\nb\nc'` | `[2,3) 'b'` | P |
| TV-Y012 | A | findall | `$` | `-` | `'abc\n'` | `['', '']` | P |
| TV-Y013 | A | findall | `^` | `M` | `'a\nb\n'` | `['', '', '']` | P |
| TV-Y014 | A | fullmatch | `a$` | `-` | `'a\n'` | `None` | P |
| TV-Y015 | A | fullmatch | `a\Z` | `-` | `'a'` | `[0,1) 'a'` | P |
| TV-Y016 | A | search | `a\z` | `-` | `'a'` | `[0,1) 'a'` | P14 |
| TV-Y017 | A | search | `a\z` | `-` | `'a\n'` | `None` | P14 |
| TV-Y018 | B | findall | `x*` | `-` | `'abxd'` | `['', '', 'x', '', '']` | P |
| TV-Y019 | B | finditer | `x*` | `-` | `'abxd'` | `[0,0) [1,1) [2,3) [3,3) [4,4)` | P |
| TV-Y020 | B | findall | `(?:\|a)` | `-` | `'a'` | `['', 'a', '']` | P |
| TV-Y021 | B | finditer | `(?:\|a)` | `-` | `'a'` | `[0,0) [0,1) [1,1)` | P |
| TV-Y022 | B | findall | `\b` | `-` | `'ab cd'` | `['', '', '', '']` | P |
| TV-Y023 | B | finditer | `\b` | `-` | `'ab cd'` | `[0,0) [2,2) [3,3) [5,5)` | P |
| TV-Y024 | B | findall | `(?=a)` | `-` | `'aa'` | `['', '']` | P |
| TV-Y025 | B | finditer | `(?=a)` | `-` | `'aa'` | `[0,0) [1,1)` | P |
| TV-Y026 | B | findall | `a*?` | `-` | `'baac'` | `['', '', 'a', '', 'a', '', '']` | P |
| TV-Y027 | B | finditer | `a*?` | `-` | `'baac'` | `[0,0) [1,1) [1,2) [2,2) [2,3) [3,3) [4,4)` | P |
| TV-Y028 | B | findall | `^\|\w+` | `-` | `'foo bar'` | `['', 'foo', 'bar']` | P |
| TV-Y029 | B | finditer | `^\|\w+` | `-` | `'foo bar'` | `[0,0) [0,3) [4,7)` | P |
| TV-Y030 | B | findall | `\s*` | `-` | `'a b'` | `['', ' ', '', '']` | P |
| TV-Y031 | B | finditer | `\s*` | `-` | `'a b'` | `[0,0) [1,2) [2,2) [3,3)` | P |
| TV-Y032 | B | sub | `x*` | `-` | `'abxd' ; repl='-'` | `'-a-b--d-'` | P |
| TV-Y033 | B | subn | `x*` | `-` | `'abxd' ; repl='-'` | `('-a-b--d-', 5)` | P |
| TV-Y034 | B | sub | `$` | `-` | `'a\n' ; repl='-'` | `'a-\n-'` | P |
| TV-Y035 | B | sub | `(?:\|a)` | `-` | `'a' ; repl='-'` | `'---'` | P |
| TV-Y036 | B | sub | `^` | `M` | `'a\nb' ; repl='>'` | `'>a\n>b'` | P |
| TV-Y037 | B | sub | `\b` | `-` | `'ab cd' ; repl='\|'` | `'\|ab\| \|cd\|'` | P |
| TV-Y038 | B | split | `x*` | `-` | `'axbc'` | `['', 'a', '', 'b', 'c', '']` | P |
| TV-Y039 | B | split | `\b` | `-` | `'a b'` | `['', 'a', ' ', 'b', '']` | P |
| TV-Y040 | B | split | `x*` | `-` | `'axbc' ; maxsplit=2` | `['', 'a', 'bc']` | P |
| TV-Y041 | B | split | `(?:)` | `-` | `'ab'` | `['', 'a', 'b', '']` | P |
| TV-Y042 | B | sub | `x*` | `-` | `'abxd' ; repl='-' count=2` | `'-a-bxd'` | P |
| TV-Y043 | B | sub | `a\|` | `-` | `'baac' ; repl='_'` | `'_b___c_'` | P |
| TV-Y044 | C | api | `(?P<y>\d{4})-(?P<m>\d{2})` | `-` | `'2026-11' ; (m.groupdict(), m.lastgroup, m.lastindex)` | `({'y': '2026', 'm': '11'}, 'm', 2)` | P |
| TV-Y045 | C | search | `(?P<c>.)(?P=c)` | `-` | `'abccd'` | `[2,4) 'cc' g1='c'` | P |
| TV-Y046 | C | search | `(?<n>a)` | `-` | `'a'` | `error: unknown extension ?<n @1` | P |
| TV-Y047 | C | search | `(?'n'a)` | `-` | `'a'` | `error: unknown extension ?' @1` | P |
| TV-Y048 | C | search | `(?P<n>a)(?P<n>b)` | `-` | `'ab'` | `error: redefinition of group name 'n' as group 2; was group 1 @12` | P |
| TV-Y049 | C | search | `(?P<1a>x)` | `-` | `'x'` | `error: bad character in group name '1a' @4` | P |
| TV-Y050 | C | search | `(?P<é>x)(?P=é)` | `-` | `'xx'` | `[0,2) 'xx' g1='x'` | P |
| TV-Y051 | C | search | `\k<n>(?P<n>a)` | `-` | `'aa'` | `error: bad escape \k @0` | P |
| TV-Y052 | C | search | `(?P>n)` | `-` | `'a'` | `error: unknown extension ?P> @1` | P |
| TV-Y053 | C | search | `(a)\|(b)` | `-` | `'b'` | `[0,1) 'b' g1=None g2='b'` | P |
| TV-Y054 | C | api | `(a)\|(b)` | `-` | `'b' ; (m.groups(), m.groups("-"), m.lastindex, m.regs)` | `((None, 'b'), ('-', 'b'), 2, ((0, 1), (-1, -1), (0, 1)))` | P |
| TV-Y055 | C | search | `(?P=x)` | `-` | `'a'` | `error: unknown group name 'x' @4` | P |
| TV-Y056 | C | search | `(a)\2` | `-` | `'aa'` | `error: invalid group reference 2 @4` | P |
| TV-Y057 | C | search | `(a\1)` | `-` | `'aa'` | `error: cannot refer to an open group @2` | P |
| TV-Y058 | C | search | `(?:(a)\|b)*\1` | `-` | `'ba'` | `None` | P |
| TV-Y059 | C | search | `(?P<n>a)\g<n>` | `-` | `'aa'` | `error: bad escape \g @8` | P |
| TV-Y060 | D | search | `\q` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \q @0` | P |
| TV-Y061 | D | search | `\p{L}` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \p @0` | P |
| TV-Y062 | D | search | `\X` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \X @0` | P |
| TV-Y063 | D | search | `\G` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \G @0` | P |
| TV-Y064 | D | search | `\K` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \K @0` | P |
| TV-Y065 | D | search | `\R` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \R @0` | P |
| TV-Y066 | D | search | `\h` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \h @0` | P |
| TV-Y067 | D | search | `\Q.\E` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \Q @0` | P |
| TV-Y068 | D | search | `\e` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: bad escape \e @0` | P |
| TV-Y069 | D | search | `\N{LATIN SMALL LETTER A}` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[6,7) 'a'` | P |
| TV-Y070 | D | search | `\u00e9` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[4,5) 'é'` | P |
| TV-Y071 | D | search | `\U0001F600` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[5,6) '😀'` | P |
| TV-Y072 | D | search | `\x41` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[0,1) 'A'` | P |
| TV-Y073 | D | search | `\0` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `None` | P |
| TV-Y074 | D | search | `\012` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[1,2) '\n'` | P |
| TV-Y075 | D | search | `\101` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[0,1) 'A'` | P |
| TV-Y076 | D | search | `\a` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[3,4) '\x07'` | P |
| TV-Y077 | D | search | `\v` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[2,3) '\x0b'` | P |
| TV-Y078 | D | search | `\-` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[7,8) '-'` | P |
| TV-Y079 | D | search | `\_` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[8,9) '_'` | P |
| TV-Y080 | D | search | `\ ` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `[9,10) ' '` | P |
| TV-Y081 | D | search | `\8` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: invalid group reference 8 @1` | P |
| TV-Y082 | D | search | `\1` | `-` | `'A\n\x0b\x07é😀a-_ 8'` | `error: invalid group reference 1 @1` | P |
| TV-Y083 | D | search | `\u0041` | `-` | `'A'` | `[0,1) 'A'` | P |
| TV-Y084 | D | compile | `\z` | `-` | `''` | `ok flags=32 groups=0` | P14 |
| TV-Y085 | E | search | `a(?i)b` | `-` | `'aB'` | `error: global flags not at the start of the expression @1` | P |
| TV-Y086 | E | search | `(?i)(?s)a.b` | `-` | `'A\nB'` | `[0,3) 'A\nB'` | P |
| TV-Y087 | E | search | `(?i:a)b` | `-` | `'Ab'` | `[0,2) 'Ab'` | P |
| TV-Y088 | E | search | `(?i:a)b` | `-` | `'AB'` | `None` | P |
| TV-Y089 | E | search | `a(?-i:b)` | `I` | `'AB'` | `None` | P |
| TV-Y090 | E | search | `a(?-i:b)` | `I` | `'Ab'` | `[0,2) 'Ab'` | P |
| TV-Y091 | E | search | `(?i-s:a.)` | `S` | `'A\n'` | `None` | P |
| TV-Y092 | E | search | `(?a:\w)` | `-` | `'é'` | `None` | P |
| TV-Y093 | E | search | `(?u:\w)` | `-` | `'é'` | `[0,1) 'é'` | P |
| TV-Y094 | E | search | `(?x) a b # c` | `-` | `'ab'` | `[0,2) 'ab'` | P |
| TV-Y095 | E | search | ` a b # c` | `X` | `'ab'` | `[0,2) 'ab'` | P |
| TV-Y096 | E | search | `(?imsx)A b` | `-` | `'a\nB'` | `None` | P |
| TV-Y097 | E | search | `(?)` | `-` | `''` | `error: unknown extension ?) @1` | P |
| TV-Y098 | E | search | `(?z)` | `-` | `''` | `error: unknown extension ?z @1` | P |
| TV-Y099 | E | search | `(?i` | `-` | `''` | `error: missing -, : or ) @3` | P |
| TV-Y100 | E | search | `(?i-i:a)` | `-` | `'a'` | `error: bad inline flags: flag turned on and off @5` | P |
| TV-Y101 | E | search | `(?-a:b)` | `-` | `'b'` | `error: bad inline flags: cannot turn off flags 'a', 'u' and 'L' @4` | P |
| TV-Y102 | E | search | `(?-u:b)` | `-` | `'b'` | `error: bad inline flags: cannot turn off flags 'a', 'u' and 'L' @4` | P |
| TV-Y103 | E | search | `(?ia)b` | `-` | `'B'` | `[0,1) 'B'` | P |
| TV-Y104 | E | search | `(?x:a b)` | `-` | `'ab'` | `[0,2) 'ab'` | P |
| TV-Y105 | E | search | `(?i:` | `-` | `''` | `error: missing ), unterminated subpattern @0` | P |
| TV-Y106 | E | search | `(?i-:a)` | `-` | `'A'` | `error: missing flag @4` | P |
| TV-Y107 | E | search | `(?a-i:a)` | `I` | `'A'` | `None` | P |
| TV-Y108 | E | search | `(?L)a` | `-` | `'a'` | `error: bad inline flags: cannot use 'L' flag with a str pattern @3` | P |
| TV-Y109 | E | search | `(?au)a` | `-` | `'a'` | `error: bad inline flags: flags 'a', 'u' and 'L' are incompatible @4` | P |
| TV-Y110 | E | compile | `a` | `AU` | `''` | `ValueError: ASCII and UNICODE flags are incompatible` | P |
| TV-Y111 | E | compile | `a` | `L` | `''` | `ValueError: cannot use LOCALE flag with a str pattern` | P |
| TV-Y112 | E | compile | `a` | `IMSXA` | `''` | `ok flags=346 groups=0` | P |
| TV-Y113 | E | compile | `a` | `-` | `''` | `ok flags=32 groups=0` | P |
| TV-Y114 | E | compile | `a` | `U` | `''` | `ok flags=32 groups=0` | P |
| TV-Y115 | F | expr | `re.findall(rb'\w+', 'é1_'.encode())` | `-` | `-` | `[b'1_']` | P |
| TV-Y116 | F | expr | `re.findall(rb'\d', b'1\xd9\xa3')` | `-` | `-` | `[b'1']` | P |
| TV-Y117 | F | expr | `re.search('a', b'a')` | `-` | `-` | `TypeError: cannot use a string pattern on a bytes-like object` | P |
| TV-Y118 | F | expr | `re.search(rb'a', 'a')` | `-` | `-` | `TypeError: cannot use a bytes pattern on a string-like object` | P |
| TV-Y119 | F | expr | `re.compile(rb'(?u)a')` | `-` | `-` | `error: bad inline flags: cannot use 'u' flag with a bytes pattern @3` | P |
| TV-Y120 | F | expr | `re.compile(rb'a', re.U)` | `-` | `-` | `ValueError: cannot use UNICODE flag with a bytes pattern` | P |
| TV-Y121 | F | expr | `re.compile(rb'\w', re.L).flags` | `-` | `-` | `4` | P |
| TV-Y122 | F | expr | `re.compile(rb'\N{DIGIT ONE}')` | `-` | `-` | `error: bad escape \N @0` | P |
| TV-Y123 | F | expr | `re.search(rb'(?i)k', b'K')` | `-` | `-` | `<re.Match object; span=(0, 1), match=b'K'>` | P |
| TV-Y124 | F | expr | `re.compile(rb'a').flags` | `-` | `-` | `0` | P |
| TV-Y125 | F | expr | `re.compile('a').flags` | `-` | `-` | `32` | P |
| TV-Y126 | G | search | `\w` | `-` | `'é'` | `[0,1) 'é'` | P |
| TV-Y127 | G | search | `\w` | `-` | `'́'` | `None` | P |
| TV-Y128 | G | search | `\w` | `-` | `'_'` | `[0,1) '_'` | P |
| TV-Y129 | G | search | `\w` | `-` | `'²'` | `[0,1) '²'` | P |
| TV-Y130 | G | search | `\w` | `-` | `'ª'` | `[0,1) 'ª'` | P |
| TV-Y131 | G | search | `\d` | `-` | `'٣'` | `[0,1) '٣'` | P |
| TV-Y132 | G | search | `\d` | `-` | `'²'` | `None` | P |
| TV-Y133 | G | search | `\s` | `-` | `'\x1c'` | `[0,1) '\x1c'` | P |
| TV-Y134 | G | search | `\s` | `-` | `'\xa0'` | `[0,1) '\xa0'` | P |
| TV-Y135 | G | search | `\s` | `-` | `'\u200b'` | `None` | P |
| TV-Y136 | G | search | `\s` | `-` | `'\u2028'` | `[0,1) '\u2028'` | P |
| TV-Y137 | G | search | `\w` | `-` | `'Ⅰ'` | `[0,1) 'Ⅰ'` | P |
| TV-Y138 | G | search | `\b` | `-` | `'é'` | `[0,0) ''` | P |
| TV-Y139 | G | search | `\W` | `-` | `'́'` | `[0,1) '́'` | P |
| TV-Y140 | G | search | `\D` | `-` | `'٣'` | `None` | P |
| TV-Y141 | G | search | `\S` | `-` | `'\x85'` | `None` | P |
| TV-Y142 | G | search | `.` | `-` | `'\r'` | `[0,1) '\r'` | P |
| TV-Y143 | G | search | `.` | `-` | `'\n'` | `None` | P |
| TV-Y144 | G | search | `.` | `-` | `'\u2028'` | `[0,1) '\u2028'` | P |
| TV-Y145 | G | search | `\w` | `A` | `'é'` | `None` | P |
| TV-Y146 | G | search | `\d` | `A` | `'٣'` | `None` | P |
| TV-Y147 | G | search | `\s` | `A` | `'\xa0'` | `None` | P |
| TV-Y148 | G | search | `\b` | `A` | `'é'` | `None` | P |
| TV-Y149 | H | search | `i` | `I` | `'İ'` | `[0,1) 'İ'` | P |
| TV-Y150 | H | search | `ı` | `I` | `'I'` | `[0,1) 'I'` | P |
| TV-Y151 | H | search | `k` | `I` | `'K'` | `[0,1) 'K'` | P |
| TV-Y152 | H | search | `s` | `I` | `'ſ'` | `[0,1) 'ſ'` | P |
| TV-Y153 | H | search | `ß` | `I` | `'ẞ'` | `[0,1) 'ẞ'` | P |
| TV-Y154 | H | search | `ß` | `I` | `'SS'` | `None` | P |
| TV-Y155 | H | search | `σ` | `I` | `'ς'` | `[0,1) 'ς'` | P |
| TV-Y156 | H | search | `ǆ` | `I` | `'ǅ'` | `[0,1) 'ǅ'` | P |
| TV-Y157 | H | search | `[a-z]` | `I` | `'K'` | `[0,1) 'K'` | P |
| TV-Y158 | H | search | `[^k]` | `I` | `'K'` | `None` | P |
| TV-Y159 | H | search | `µ` | `I` | `'μ'` | `[0,1) 'μ'` | P |
| TV-Y160 | H | search | `θ` | `I` | `'ϑ'` | `[0,1) 'ϑ'` | P |
| TV-Y161 | H | search | `ΐ` | `I` | `'ΐ'` | `[0,1) 'ΐ'` | P |
| TV-Y162 | H | search | `st` | `I` | `'ﬆ'` | `None` | P |
| TV-Y163 | H | search | `ǰ` | `I` | `'J̌'` | `None` | P |
| TV-Y164 | H | search | `(a)\1` | `I` | `'aA'` | `[0,2) 'aA' g1='a'` | P |
| TV-Y165 | H | search | `s` | `AI` | `'ſ'` | `None` | P |
| TV-Y166 | H | search | `k` | `AI` | `'K'` | `None` | P |
| TV-Y167 | H | search | `[à-ý]` | `I` | `'À'` | `[0,1) 'À'` | P |
| TV-Y168 | H | search | `[\u0100-\u0101]` | `I` | `'Ā'` | `[0,1) 'Ā'` | P |
| TV-Y169 | I | search | `a{,3}` | `-` | `'aaaa'` | `[0,3) 'aaa'` | P |
| TV-Y170 | I | search | `a{2,1}` | `-` | `'a'` | `error: min repeat greater than max repeat @2` | P |
| TV-Y171 | I | search | `a{4294967295}` | `-` | `'a'` | `OverflowError: the repetition number is too large` | P |
| TV-Y172 | I | search | `a{4294967296}` | `-` | `'a'` | `OverflowError: the repetition number is too large` | P |
| TV-Y173 | I | search | `a{ 1}` | `-` | `'a{ 1}'` | `[0,5) 'a{ 1}'` | P |
| TV-Y174 | I | search | `a{1,2}{3}` | `-` | `'aaaaaa'` | `error: multiple repeat @6` | P |
| TV-Y175 | I | search | `a**` | `-` | `'a'` | `error: multiple repeat @2` | P |
| TV-Y176 | I | search | `a*+` | `-` | `'aaa'` | `[0,3) 'aaa'` | P |
| TV-Y177 | I | search | `a++a` | `-` | `'aaa'` | `None` | P |
| TV-Y178 | I | search | `(?>a+)a` | `-` | `'aaa'` | `None` | P |
| TV-Y179 | I | search | `*a` | `-` | `'a'` | `error: nothing to repeat @0` | P |
| TV-Y180 | I | search | `a\|*` | `-` | `'a'` | `error: nothing to repeat @2` | P |
| TV-Y181 | I | search | `(?:)*` | `-` | `'a'` | `[0,0) ''` | P |
| TV-Y182 | I | search | `()*` | `-` | `'a'` | `[0,0) '' g1=''` | P |
| TV-Y183 | I | search | `a{,}` | `-` | `'a{,}'` | `[0,1) 'a'` | P |
| TV-Y184 | I | search | `a{1` | `-` | `'a{1'` | `[0,3) 'a{1'` | P |
| TV-Y185 | I | search | `a{1,x}` | `-` | `'a{1,x}'` | `[0,6) 'a{1,x}'` | P |
| TV-Y186 | I | search | `a?+a` | `-` | `'a'` | `None` | P |
| TV-Y187 | I | search | `a{2}+` | `-` | `'aaa'` | `[0,2) 'aa'` | P |
| TV-Y188 | I | search | `^*` | `-` | `'a'` | `error: nothing to repeat @1` | P |
| TV-Y189 | I | search | `\b+` | `-` | `'a'` | `error: nothing to repeat @2` | P |
| TV-Y190 | I | search | `(?=a)*` | `-` | `'a'` | `[0,0) ''` | P |
| TV-Y191 | I | search | `a{3}?` | `-` | `'aaa'` | `[0,3) 'aaa'` | P |
| TV-Y192 | I | search | `a+?` | `-` | `'aaa'` | `[0,1) 'a'` | P |
| TV-Y193 | I | search | `x{0}` | `-` | `'x'` | `[0,0) ''` | P |
| TV-Y194 | I | search | `a{1000000}` | `-` | `'a'` | `None` | P |
| TV-Y195 | J | search | `(?<=ab\|c)d` | `-` | `'abd'` | `error: look-behind requires fixed-width pattern @None` | P |
| TV-Y196 | J | search | `(?<=a\|b)c` | `-` | `'bc'` | `[1,2) 'c'` | P |
| TV-Y197 | J | search | `(?<=a+)b` | `-` | `'aab'` | `error: look-behind requires fixed-width pattern @None` | P |
| TV-Y198 | J | search | `(?<!a)b` | `-` | `'ab'` | `None` | P |
| TV-Y199 | J | search | `(?<!a)b` | `-` | `'cb'` | `[1,2) 'b'` | P |
| TV-Y200 | J | search | `(?=a)a` | `-` | `'a'` | `[0,1) 'a'` | P |
| TV-Y201 | J | search | `(?!a)b` | `-` | `'b'` | `[0,1) 'b'` | P |
| TV-Y202 | J | search | `(?<=\b)a` | `-` | `'a'` | `[0,1) 'a'` | P |
| TV-Y203 | J | search | `(?<=(a))b` | `-` | `'ab'` | `[1,2) 'b' g1='a'` | P |
| TV-Y204 | J | search | `(?<=a(?=b))b` | `-` | `'ab'` | `[1,2) 'b'` | P |
| TV-Y205 | J | search | `(?<=^)a` | `-` | `'a'` | `[0,1) 'a'` | P |
| TV-Y206 | J | search | `(?<=\d{2})x` | `-` | `'12x'` | `[2,3) 'x'` | P |
| TV-Y207 | J | search | `(?<=(?:a\|bc))d` | `-` | `'bcd'` | `error: look-behind requires fixed-width pattern @None` | P |
| TV-Y208 | J | search | `(?<=a{1,2})b` | `-` | `'ab'` | `error: look-behind requires fixed-width pattern @None` | P |
| TV-Y209 | J | api | `(?=(a))a` | `-` | `'a' ; m.groups()` | `('a',)` | P |
| TV-Y210 | J | api | `(?!(a))b` | `-` | `'b' ; m.groups()` | `(None,)` | P |
| TV-Y211 | K | search | `(a)?(?(1)b\|c)` | `-` | `'ab'` | `[0,2) 'ab' g1='a'` | P |
| TV-Y212 | K | search | `(a)?(?(1)b\|c)` | `-` | `'c'` | `[0,1) 'c' g1=None` | P |
| TV-Y213 | K | search | `(a)?(?(1)b\|c)` | `-` | `'ac'` | `[1,2) 'c' g1=None` | P |
| TV-Y214 | K | search | `(a)?(?(1)b)` | `-` | `'x'` | `[0,0) '' g1=None` | P |
| TV-Y215 | K | search | `(?(1)a)` | `-` | `'a'` | `error: invalid group reference 1 @3` | P |
| TV-Y216 | K | search | `(?P<n>a)?(?(n)b\|c)` | `-` | `'ab'` | `[0,2) 'ab' g1='a'` | P |
| TV-Y217 | K | search | `(a)?(?(1)b\|c\|d)` | `-` | `'ab'` | `error: conditional backref with more than two branches @12` | P |
| TV-Y218 | K | search | `(a)?(?(1)b` | `-` | `'ab'` | `error: missing ), unterminated subpattern @4` | P |
| TV-Y219 | K | search | `(a)?(?(2)b\|c)` | `-` | `'ab'` | `error: invalid group reference 2 @7` | P |
| TV-Y220 | K | search | `(?(n)a)` | `-` | `'a'` | `error: unknown group name 'n' @3` | P |
| TV-Y221 | K | search | `(?:(a)\|b)(?(1)c\|d)` | `-` | `'bd'` | `[0,2) 'bd' g1=None` | P |
| TV-Y222 | K | search | `(a)?(?(1)(?:b\|c))d` | `-` | `'bd'` | `[1,2) 'd' g1=None` | P |
| TV-Y223 | L | sub | `(a)(b)` | `-` | `'ab' ; repl='\\1'` | `'a'` | P |
| TV-Y224 | L | sub | `(a)(b)` | `-` | `'ab' ; repl='\\g<1>-\\g<2>'` | `'a-b'` | P |
| TV-Y225 | L | sub | `(?P<n>a)` | `-` | `'a' ; repl='\\g<n>'` | `'a'` | P |
| TV-Y226 | L | sub | `a` | `-` | `'a' ; repl='\\g<0>\\g<0>'` | `'aa'` | P |
| TV-Y227 | L | sub | `a` | `-` | `'a' ; repl='\\n\\t'` | `'\n\t'` | P |
| TV-Y228 | L | sub | `a` | `-` | `'a' ; repl='\\q'` | `error: bad escape \q @0` | P |
| TV-Y229 | L | sub | `a` | `-` | `'a' ; repl='\\g<9>'` | `error: invalid group reference 9 @3` | P |
| TV-Y230 | L | sub | `(?P<n>a)` | `-` | `'a' ; repl='\\g<x>'` | `IndexError: unknown group name 'x'` | P |
| TV-Y231 | L | sub | `(a)` | `-` | `'a' ; repl='$1'` | `'$1'` | P |
| TV-Y232 | L | sub | `(a)` | `-` | `'a' ; repl='\\1abc'` | `'aabc'` | P |
| TV-Y233 | L | sub | `(a)` | `-` | `'a' ; repl='\\10'` | `error: invalid group reference 10 @1` | P |
| TV-Y234 | L | sub | `(a)` | `-` | `'a' ; repl='\\g<1'` | `error: missing >, unterminated name @3` | P |
| TV-Y235 | L | sub | `(a)` | `-` | `'a' ; repl='\\g<-1>'` | `error: bad character in group name '-1' @3` | P |
| TV-Y236 | L | sub | `a` | `-` | `'a' ; repl='\\\\'` | `'\\'` | P |
| TV-Y237 | L | sub | `a` | `-` | `'a' ; repl='\\0'` | `'\x00'` | P |
| TV-Y238 | L | sub | `a` | `-` | `'a' ; repl='\\012'` | `'\n'` | P |
| TV-Y239 | L | sub | `(a)\|b` | `-` | `'b' ; repl='\\1'` | `''` | P |
| TV-Y240 | L | sub | `(a)\|b` | `-` | `'b' ; repl='\\g<1>'` | `''` | P |
| TV-Y241 | L | sub | `a` | `-` | `'a' ; repl='\\x41'` | `error: bad escape \x @0` | P |
| TV-Y242 | L | sub | `a` | `-` | `'a' ; repl='\\a\\b\\f\\v'` | `'\x07\x08\x0c\x0b'` | P |
| TV-Y243 | L | sub | `(a)` | `-` | `'a' ; repl='\\8'` | `error: invalid group reference 8 @1` | P |
| TV-Y244 | L | sub | `a` | `-` | `'a' ; repl='\\'` | `error: bad escape (end of pattern) @0` | P |
| TV-Y245 | L | sub | `a` | `-` | `'aaa' ; repl='b' count=2` | `'bba'` | P |
| TV-Y246 | L | subn | `a` | `-` | `'aaa' ; repl='b' count=2` | `('bba', 2)` | P |
| TV-Y247 | L | sub | `(?P<n>a)` | `-` | `'aa' ; repl='<\\g<n>>'` | `'<a><a>'` | P |
| TV-Y248 | L | sub | `\d+` | `-` | `'a1b22' ; repl='#'` | `'a#b#'` | P |
| TV-Y249 | M | split | `,` | `-` | `'a,b,,c'` | `['a', 'b', '', 'c']` | P |
| TV-Y250 | M | split | `(,)` | `-` | `'a,b'` | `['a', ',', 'b']` | P |
| TV-Y251 | M | split | `(,)\|(;)` | `-` | `'a,b;c'` | `['a', ',', None, 'b', None, ';', 'c']` | P |
| TV-Y252 | M | split | `,` | `-` | `'a,b,c' ; maxsplit=1` | `['a', 'b,c']` | P |
| TV-Y253 | M | split | `\d` | `-` | `'1a2'` | `['', 'a', '']` | P |
| TV-Y254 | M | split | `` | `-` | `'abc'` | `['', 'a', 'b', 'c', '']` | P |
| TV-Y255 | M | findall | `\d` | `-` | `'a1b2'` | `['1', '2']` | P |
| TV-Y256 | M | findall | `(\d)` | `-` | `'a1b2'` | `['1', '2']` | P |
| TV-Y257 | M | findall | `(\d)(\w)?` | `-` | `'1a2'` | `[('1', 'a'), ('2', '')]` | P |
| TV-Y258 | M | findall | `(a)\|(b)` | `-` | `'ab'` | `[('a', ''), ('', 'b')]` | P |
| TV-Y259 | M | findall | `a*` | `-` | `'baac'` | `['', 'aa', '', '']` | P |
| TV-Y260 | M | findall | `(a)(b)(c)` | `-` | `'abcabc'` | `[('a', 'b', 'c'), ('a', 'b', 'c')]` | P |
| TV-Y261 | N | escape | `` | `-` | `'a b.c-d_e'` | `'a\\ b\\.c\\-d_e'` | P |
| TV-Y262 | N | escape | `` | `-` | `'\x00'` | `'\x00'` | P |
| TV-Y263 | N | escape | `` | `-` | `'()[]{}?*+-\|^$\\.&~# \t\n\r\x0b\x0c'` | `'\\(\\)\\[\\]\\{\\}\\?\\*\\+\\-\\\|\\^\\$\\\\\\.\\&\\~\\#\\ \\\t\\\n\\\r\\\x0b\\\x0c'` | P |
| TV-Y264 | N | escape | `` | `-` | `'é😀'` | `'é😀'` | P |
| TV-Y265 | N | escape | `` | `-` | `'/:@!%=,;<>"\'''` | `'/:@!%=,;<>"\'''` | P |
| TV-Y266 | O | api | `(?P<a>x)(y)?` | `-` | `'zxw' ; (m.span(), m.span(1), m.span(2), m.start("a"), m.end(2), m.string, m.pos, m.endpos, m.regs)` | `((1, 2), (1, 2), (-1, -1), 1, -1, 'zxw', 0, 3, ((1, 2), (1, 2), (-1, -1)))` | P |
| TV-Y267 | O | api | `(\d)(\d)` | `-` | `'a12' ; (m[0], m[1], m.group(1,2), m.group(), m.groups())` | `('12', '1', ('1', '2'), '12', ('1', '2'))` | P |
| TV-Y268 | O | api | `(?P<a>\d)-(?P<b>\d)` | `-` | `'1-2' ; m.expand(r"\g<b>:\g<a>")` | `'2:1'` | P |
| TV-Y269 | O | api | `(a)(b)?` | `-` | `'a' ; (m.lastindex, m.lastgroup, m.group(2), m.group(2) is None)` | `(1, None, None, True)` | P |
| TV-Y270 | O | api | `a` | `-` | `'a' ; (p.flags, p.groups, dict(p.groupindex), p.pattern)` | `(32, 0, {}, 'a')` | P |
| TV-Y271 | O | api | `(?P<n>a)(b)` | `-` | `'ab' ; (p.flags, p.groups, dict(p.groupindex))` | `(32, 2, {'n': 1})` | P |
| TV-Y272 | O | api | `(a)` | `-` | `'a' ; m.group(2)` | `IndexError: no such group` | P |
| TV-Y273 | O | api | `(a)` | `-` | `'a' ; m.group("n")` | `IndexError: no such group` | P |
| TV-Y274 | O | api | `(a)(b)(c)(d)(e)(f)(g)(h)(i)(j)(k)` | `-` | `'abcdefghijk' ; (m.lastindex, m.group(11))` | `(11, 'k')` | P |
| TV-Y275 | O | api | `(?:(a)\|(b))+` | `-` | `'ab' ; (m.groups(), m.lastindex)` | `(('a', 'b'), 2)` | P |
| TV-Y276 | O | api | `((a)\|(b))+` | `-` | `'ab' ; (m.groups(), m.lastindex)` | `(('b', 'a', 'b'), 1)` | P |
| TV-Y277 | P | search | `^a` | `-` | `'ba' ; pos,endpos=(1,)` | `None` | P |
| TV-Y278 | P | search | `a$` | `-` | `'ab' ; pos,endpos=(0, 1)` | `[0,1) 'a'` | P |
| TV-Y279 | P | match | `a` | `-` | `'ba' ; pos,endpos=(1,)` | `[1,2) 'a'` | P |
| TV-Y280 | P | search | `\ba` | `-` | `'ba' ; pos,endpos=(1,)` | `None` | P |
| TV-Y281 | P | search | `(?<=b)a` | `-` | `'ba' ; pos,endpos=(1,)` | `[1,2) 'a'` | P |
| TV-Y282 | P | search | `\Aa` | `-` | `'ba' ; pos,endpos=(1,)` | `None` | P |
| TV-Y283 | P | fullmatch | `a` | `-` | `'ab' ; pos,endpos=(0, 1)` | `[0,1) 'a'` | P |
| TV-Y284 | P | search | `a` | `-` | `'ab' ; pos,endpos=(5,)` | `None` | P |
| TV-Y285 | P | search | `a` | `-` | `'ab' ; pos,endpos=(-3,)` | `[0,1) 'a'` | P |
| TV-Y286 | P | search | `b$` | `-` | `'abc' ; pos,endpos=(0, 2)` | `[1,2) 'b'` | P |
| TV-Y287 | P | search | `(?m)^a` | `-` | `'b\na' ; pos,endpos=(1,)` | `[2,3) 'a'` | P |
| TV-Y288 | P | search | `a\b` | `-` | `'ab' ; pos,endpos=(0, 1)` | `[0,1) 'a'` | P |
| TV-Y289 | P | search | `$` | `-` | `'abc' ; pos,endpos=(0, 2)` | `[2,2) ''` | P |
| TV-Y290 | P | search | `` | `-` | `'abc' ; pos,endpos=(3,)` | `[3,3) ''` | P |
| TV-Y291 | P | search | `` | `-` | `'abc' ; pos,endpos=(4,)` | `[3,3) ''` | P |
| TV-Y292 | P | match | `` | `-` | `'abc' ; pos,endpos=(2, 1)` | `[2,2) ''` | P |
| TV-Y293 | Q | compile | `(` | `-` | `''` | `error: missing ), unterminated subpattern @0` | P |
| TV-Y294 | Q | compile | `[a` | `-` | `''` | `error: unterminated character set @0` | P |
| TV-Y295 | Q | compile | `\\` | `-` | `''` | `ok flags=32 groups=0` | P |
| TV-Y296 | Q | compile | `\` | `-` | `''` | `error: bad escape (end of pattern) @0` | P |
| TV-Y297 | Q | compile | `(?P<n` | `-` | `''` | `error: missing >, unterminated name @4` | P |
| TV-Y298 | Q | compile | `(?P=x)` | `-` | `''` | `error: unknown group name 'x' @4` | P |
| TV-Y299 | Q | compile | `\1` | `-` | `''` | `error: invalid group reference 1 @1` | P |
| TV-Y300 | Q | compile | `[z-a]` | `-` | `''` | `error: bad character range z-a @1` | P |
| TV-Y301 | Q | compile | `)` | `-` | `''` | `error: unbalanced parenthesis @0` | P |
| TV-Y302 | Q | compile | `(?` | `-` | `''` | `error: unexpected end of pattern @2` | P |
| TV-Y303 | Q | compile | `(?#` | `-` | `''` | `error: missing ), unterminated comment @0` | P |
| TV-Y304 | Q | compile | `{` | `-` | `''` | `ok flags=32 groups=0` | P |
| TV-Y305 | Q | compile | `a{2,1}` | `-` | `''` | `error: min repeat greater than max repeat @2` | P |
| TV-Y306 | Q | compile | `[]` | `-` | `''` | `error: unterminated character set @0` | P |
| TV-Y307 | Q | compile | `[]]` | `-` | `''` | `ok flags=32 groups=0` | P |
| TV-Y308 | Q | compile | `[^]` | `-` | `''` | `error: unterminated character set @0` | P |
| TV-Y309 | Q | compile | `(?P<n>a)(?P=n` | `-` | `''` | `error: missing ), unterminated name @12` | P |
| TV-Y310 | Q | compile | `(?<` | `-` | `''` | `error: unexpected end of pattern @3` | P |
| TV-Y311 | Q | compile | `(?<=` | `-` | `''` | `error: missing ), unterminated subpattern @0` | P |
| TV-Y312 | Q | compile | `(?:` | `-` | `''` | `error: missing ), unterminated subpattern @0` | P |
| TV-Y313 | Q | compile | `a)` | `-` | `''` | `error: unbalanced parenthesis @1` | P |
| TV-Y314 | Q | compile | `x*?*` | `-` | `''` | `error: multiple repeat @3` | P |
| TV-Y315 | Q | compile | `(?P` | `-` | `''` | `error: unexpected end of pattern @3` | P |
| TV-Y316 | Q | compile | `[a-\d]` | `-` | `''` | `error: bad character range a-\d @1` | P |
| TV-Y317 | Q | compile | `\b{start}` | `-` | `''` | `ok flags=32 groups=0` | P |
| TV-Y318 | Q | compile | `(?i)(?-i)a` | `-` | `''` | `error: missing : @8` | P |
| TV-Y319 | Q | compile | `\c` | `-` | `''` | `error: bad escape \c @0` | P |
| TV-Y320 | Q | compile | `\xZ` | `-` | `''` | `error: incomplete escape \x @0` | P |
| TV-Y321 | Q | compile | `\x4` | `-` | `''` | `error: incomplete escape \x4 @0` | P |
| TV-Y322 | Q | compile | `\u12` | `-` | `''` | `error: incomplete escape \u12 @0` | P |
| TV-Y323 | Q | compile | `\U0011FFFF` | `-` | `''` | `error: bad escape \U0011FFFF @0` | P |
| TV-Y324 | Q | compile | `(?P<n>a)\|(?P<n>b)` | `-` | `''` | `error: redefinition of group name 'n' as group 2; was group 1 @13` | P |
| TV-Y325 | R | search | `[[:alpha:]]` | `-` | `'a'` | `None ; warn: Possible nested set at position 1` | P |
| TV-Y326 | R | search | `[[:alpha:]]` | `-` | `'['` | `None` | P |
| TV-Y327 | R | search | `[a&&b]` | `-` | `'&'` | `[0,1) '&' ; warn: Possible set intersection at position 2` | P |
| TV-Y328 | R | search | `[a\|\|b]` | `-` | `'\|'` | `[0,1) '\|' ; warn: Possible set union at position 2` | P |
| TV-Y329 | R | search | `[a~~b]` | `-` | `'~'` | `[0,1) '~' ; warn: Possible set symmetric difference at position 2` | P |
| TV-Y330 | R | search | `[a--b]` | `-` | `'-'` | `error: bad character range a-- @1 ; warn: Possible set difference at position 2` | P |
| TV-Y331 | R | search | `[[a]` | `-` | `'['` | `[0,1) '[' ; warn: Possible nested set at position 1` | P |
| TV-Y332 | R | search | `[a-z&&[^b]]` | `-` | `'c'` | `None ; warn: Possible set intersection at position 4` | P |
| TV-Y333 | R | search | `[\p{L}]` | `-` | `'p'` | `error: bad escape \p @1` | P |
| TV-Y334 | R | search | `[[.a.]]` | `-` | `'.'` | `None ; warn: Possible nested set at position 1` | P |

## 10.13 Counting-automaton and recurrent-memory vectors (Sections 7.10, 7.14, 7.15)

### 10.13.1 Counting vectors (RGX-CNT-*)

Expected results verified by running CPython `re` (exact subject for rows tagged `P`; rows tagged `P*` have a conformance size that CPython cannot finish for the backtracking bombs: the expected value was verified with CPython at the **reduced size** named in the Note and extends analytically, `[0, N)` for a full run, `no match` for a failing tail; for the Vetra-only separator syntax `{100_000}` the expected value is that of `{100000}`). Subjects are written as `"x" * N`. The conformance size of every bomb row is `N = 100000` and the engine MUST finish each row with work counters within the bound of RGX-CDA-06 (RGX-TST-29).

| ID | Pattern | Flags | Haystack | Expected | Src | Note |
| :-- | :-- | :-: | :-- | :-- | :-: | :-- |
| TV-N01 | `a{100000}` | - | `"a" * 100000` | `[0,100000)` | P | one counting state, one run entry; 100000 table steps |
| TV-N02 | `a{100000}` | - | `"a" * 99999` | `no match` | P | one token short: no exit at the minimum |
| TV-N03 | `a{100000}` | - | `"a" * 250000` | `[0,100000) [100000,200000)` | P | two matches, remainder shorter than the bound |
| TV-N04 | `a{100_000}` | - | `"a" * 100000` | `[0,100000)` | P* | digit separator (Vetra syntax, RGX-CNT-05); same as the previous row |
| TV-N05 | `a{100,000}` | - | `"a" * 5` | `SYNTAX: min repeat greater than max repeat` | P | `min 100, max 0`: `m > n` is a syntax error at offset 1 (PENDING R3-RGX-26) |
| TV-N06 | `a{2,5}b` | - | `"aaab"` | `[0,4)` | P | exit at counter 3 |
| TV-N07 | `a{2,5}b` | - | `"aaaaab"` | `[0,6)` | P | exit at the maximum |
| TV-N08 | `a{2,5}b` | - | `"aaaaaaab"` | `[2,8)` | P | match starts after five `a` of the run are skipped (leftmost start 2) |
| TV-N09 | `a{2,5}b` | - | `"ab"` | `no match` | P | below the minimum: no transition out of S_j |
| TV-N10 | `(?:a{2,5})a{2}b` | - | `"aaaaab"` | `[0,6)` | P | exit set: counters 5, 4 fail downstream, 3 succeeds (RGX-CNT-27) |
| TV-N11 | `(?:a{2,5})a{2}b` | - | `"aaaab"` | `[0,5)` | P | exit set: only counter 2 succeeds |
| TV-N12 | `a{2,5}?b` | - | `"aaaab"` | `[0,5)` | P | lazy: ascending exits, the first that succeeds is c = 4 |
| TV-N13 | `a{2,5}?a{2}` | - | `"aaaaaaa"` | `[0,4)` | P | lazy exit at the minimum |
| TV-N14 | `a{3,}` | - | `"aaaaa"` | `[0,5)` | P | unbounded: counter saturates at m |
| TV-N15 | `a{3,}` | - | `"aa"` | `no match` | P | unbounded, below the minimum |
| TV-N16 | `a{3,}?` | - | `"aaaaa"` | `[0,3)` | P | unbounded lazy |
| TV-N17 | `a{50}` | - | `"a" * 200` | `[0,50) [50,100) [100,150) [150,200)` | P | four consecutive run entries |
| TV-N18 | `(a{1000}){1000}` | - | `"a" * 1000000` | `[0,1000000) g1=[999000,1000000)` | P | two counting states, one entry per `pc`; counters are ranges, never a product of copies |
| TV-N19 | `(a{1000}){1000}` | - | `"a" * 999999` | `no match` | P | outer counter stops at 999 |
| TV-N20 | `(a\|b){5,100000}c` | - | `"ab" * 5000 + "c"` | `[0,10001) g1=[9999,10000)` | P | `(a|b)` is the class `[ab]`; one run entry |
| TV-N21 | `(a\|b){5,100000}c` | - | `"abab"` | `no match` | P | below the minimum |
| TV-N22 | `(ab){2,3}` | - | `"ababab"` | `[0,6) g1=[4,6)` | P | capture of the last iteration |
| TV-N23 | `(ab){2,}` | - | `"abababab"` | `[0,8) g1=[6,8)` | P | unbounded, last iteration captured |
| TV-N24 | `(?:a\|ab){2,3}c` | - | `"aabc"` | `[0,4)` | P | ambiguous body, counter ranges |
| TV-N25 | `(?:a\|ab){2,3}c` | - | `"ababc"` | `[0,5)` | P | ambiguous body, two different decompositions |
| TV-N26 | `(a{1,3}){1,3}b` | - | `"a" * 8 + "b"` | `[0,9) g1=[6,8)` | P | nested ambiguous counters (ranges) but states = 2 nodes |
| TV-N27 | `(a{1,3}){1,3}b` | - | `"a" * 10 + "b"` | `[1,11) g1=[7,10)` | P | nested: nine is the largest total, leftmost start 1 |
| TV-N28 | `(?:a{1,2}){3,4}b` | - | `"aaaaab"` | `[0,6)` | P | nested ranges |
| TV-N29 | `(a*){3}b` | - | `"b"` | `[0,1) g1=[0,0)` | P | nullable body: empty iterations count up to m |
| TV-N30 | `(a*){3}` | - | `"aa"` | `[0,2) g1=[2,2)` | P | nullable body, captures of the last iteration |
| TV-N31 | `(a?){2,4}b` | - | `"aab"` | `[0,3) g1=[2,2)` | P | optional body, counter range |
| TV-N32 | `a{0}b` | - | `"ab"` | `[1,2)` | P | `e{0}` is empty |
| TV-N33 | `(a){0}b` | - | `"b"` | `[0,1) g1=-` | P | group of `e{0}` stays unset |
| TV-N34 | `[ab]{3,6}c` | - | `"abababc"` | `[0,7)` | P | class run, exits 6 .. 3 |
| TV-N35 | `\d{4,}-\d{2}` | - | `"x2026-11 20261-1 123-45 99999-99"` | `[1,8) [24,32)` | P | two counting states in sequence (RGX-CNT-28) |
| TV-N36 | `x{4294967294}` | - | `"x"` | `no match` | P | largest finite bound is accepted (counter width u32; `0xFFFFFFFF` is the unbounded sentinel) |
| TV-N37 | `x{4294967295}` | - | `"x"` | `QUANTIFIER_OVERFLOW: the repetition number is too large` | P | the sentinel value is not a finite bound: ERR_RE_QUANTIFIER_OVERFLOW (CPython: OverflowError) |
| TV-N38 | `a{4294967296}` | - | `"a"` | `QUANTIFIER_OVERFLOW: the repetition number is too large` | P | above u32: ERR_RE_QUANTIFIER_OVERFLOW |
| TV-N39 | `a{1000000}` | - | `"a" * 10` | `no match` | P | huge minimum, short haystack: no match, no allocation proportional to the bound |
| TV-N40 | `a{2,5}+a` | - | `"aaaaa"` | `no match` | P | possessive collapses the k exits to one (c = 5): no match |
| TV-N41 | `a{2,5}+b` | - | `"aaab"` | `[0,4)` | P | possessive, exit at the reached counter |
| TV-N42 | `(?>a{2,5})a` | - | `"aaaaaa"` | `[0,6)` | P | atomic group over a counting state |
| TV-N43 | `(a+)+$` | - | `"a" * 100000 + "!"` | `no match` | P* | bomb: conformance size 100000; Python-verified at N=20; work O(N), A = 1 |
| TV-N44 | `(a+)+$` | - | `"a" * 100000` | `[0,100000)` | P* | bomb with a match: [0,N); Python-verified at N=20 |
| TV-N45 | `(a\|aa)+$` | - | `"a" * 100000 + "!"` | `no match` | P* | overlapping alternatives; Python-verified at N=20 |
| TV-N46 | `(a\|a?)+$` | - | `"a" * 100000 + "!"` | `[100001,100001) g1=[100001,100001)` | P* | empty branch in a loop; Python-verified at N=18 |
| TV-N47 | `(x+x+)+y` | - | `"x" * 100000` | `no match` | P* | adjacent runs; Python-verified at N=20 |
| TV-N48 | `(x+x+)+y` | - | `"x" * 100000 + "y"` | `[0,100001)` | P* | adjacent runs with a match; Python-verified at N=20 |
| TV-N49 | `(a*)*b` | - | `"a" * 100000` | `no match` | P* | nullable body; Python-verified at N=20 |
| TV-N50 | `(?:a?){30}a{30}` | - | `"a" * 30` | `[0,30)` | P* | classic `a?^n a^n`; Python-verified at n=15 (`(?:a?){15}a{15}`) |
| TV-N51 | `([a-z]+)*[0-9]` | - | `"a" * 100000 + "!"` | `no match` | P* | star over plus; Python-verified at N=20 |
| TV-N52 | `(.*a){20}` | - | `"a" * 20` | `[0,20) g1=[19,20)` | P | counted star-then-literal: two counting states, `A = 1` |
| TV-N53 | `^(([a-z])+.)+[A-Z]([a-z])+$` | - | `"a" * 30` | `no match` | P | multi-level nesting, no match; Python-verified at N=30 (finishes) |

### 10.13.2 Recurrent-memory (RM mode) semantic vectors

Mode `RM`; expected values from CPython `re` (`P`), group spans listed as `gN=[s,e)`.

| ID | Pattern | Flags | Haystack | Mode | Expected | Src | Note |
| :-- | :-- | :-: | :-- | :-: | :-- | :-: | :-- |
| TV-M01 | `(\w+) \1` | - | `say hello hello now` | RM | `[4,15) g1=[4,9)` | P | back-reference to a word |
| TV-M02 | `(a\|b)\1` | - | `ab aa` | RM | `[3,5) g1=[3,4)` | P | signature = span of group 1: `ab` fails, `aa` matches |
| TV-M03 | `(a*)b\1` | - | `aabaa` | RM | `[0,5) g1=[0,2)` | P | greedy group then reference |
| TV-M04 | `(a*)(a*)\2$` | - | `aaaa` | RM | `[0,4) g1=[0,4) g2=[4,4)` | P | signature case: two paths reach the same `pc` and position with different spans of group 2; an identity without the signature would drop the winner |
| TV-M05 | `(a*)(a*)\2$` | - | `aaaaa` | RM | `[0,5) g1=[0,5) g2=[5,5)` | P | signature case, odd length |
| TV-M06 | `(a\|ab)(c\|bcd)\2` | - | `abcdbcd` | RM | `[0,7) g1=[0,1) g2=[1,4)` | P | reference to the second group |
| TV-M07 | `(?:(a)\|b)\1` | - | `ba` | RM | `no match` | P | reference to an unset group fails |
| TV-M08 | `(?:(a)\|b)\1` | - | `aa` | RM | `[0,2) g1=[0,1)` | P | reference to a set group |
| TV-M09 | `(a)\1\1` | - | `aaaa` | RM | `[0,3) g1=[0,1)` | P | repeated reference |
| TV-M10 | `(.)\1` | - | `abccd` | RM | `[2,4)` | P | doubled characters, iteration |
| TV-M11 | `(?i)(a)\1` | i | `aA` | RM | `[0,2) g1=[0,1)` | P | case-folded reference |
| TV-M12 | `(a+)b\1` | - | `aabaa aba` | RM | `[0,5) [6,9)` | P | two matches, different spans of group 1 |
| TV-M13 | `(\d+)-\1` | - | `12-12 7-8 3-3` | RM | `[0,5) [10,13)` | P | numeric reference |
| TV-M14 | `\b(\w+)\s+\1\b` | - | `the the cat sat sat down` | RM | `[0,7) [12,19)` | P | doubled word detector |
| TV-M15 | `(?=(a+))a*b\1` | - | `aaab` | RM | `no match` | P | look-ahead capture reused by a back-reference |
| TV-M16 | `\w+(?=,)` | - | `ab,cd,ef` | RM | `[0,2) [3,5)` | P | positive look-ahead |
| TV-M17 | `\w+(?!,)\b` | - | `ab,cd,ef` | RM | `[6,8)` | P | negative look-ahead |
| TV-M18 | `(?<=,)\w+` | - | `ab,cd,ef` | RM | `[3,5) [6,8)` | P | bounded look-behind |
| TV-M19 | `(?<!,)\b\w` | - | `ab,cd,ef` | RM | `[0,1)` | P | negative look-behind |
| TV-M20 | `(?<=\d{2})x` | - | `12x 1x 123x` | RM | `[2,3) [10,11)` | P | look-behind with a counting state |
| TV-M21 | `(?=\d{3})\d{2}` | - | `12 123 1234` | RM | `[3,5) [7,9)` | P | look-ahead then a shorter run |
| TV-M22 | `(?>a+)a` | - | `aaa` | RM | `no match` | P | atomic group never gives back: no match |
| TV-M23 | `(?>a+)b` | - | `aaab` | RM | `[0,4)` | P | atomic group, match |
| TV-M24 | `a++a` | - | `aaa` | RM | `no match` | P | possessive quantifier: no match |
| TV-M25 | `a*+b` | - | `aaab` | RM | `[0,4)` | P | possessive, match |
| TV-M26 | `(?>a\|ab)c` | - | `abc` | RM | `no match` | P | atomic commits to the first alternative `a`: no match |
| TV-M27 | `(?:(?>a\|ab)\|ab)c` | - | `abc` | RM | `[0,3)` | P | atomic then alternative |
| TV-M28 | `((a)\|b)+\2` | - | `aba` | RM | `[0,3) g1=[1,2) g2=[0,1)` | P | reference to a group set in an earlier iteration |
| TV-M29 | `(a+)+\1` | - | `aaaaaaaaaaaaaaaaaaaa` | RM | `[0,20) g1=[18,19)` | P | nested quantifier plus reference; finishes within the default budgets; Python-verified at N=20 |
| TV-M30 | `(a*)*\1b` | - | `aaaaaaaaaaaaaaaaaa` | RM | `no match` | P | nullable nested plus reference: no match, no blow-up (VRM entries deduplicated on the signature) |

### 10.13.3 Budget and determinism vectors (RGX-RMM-09..16)

`H` = derived from the cost model of RGX-RMM-09 (the stated inequality holds for every program of that kind); exact cost values are implementation-independent only through the law of RGX-RMM-11.

| ID | Pattern | Options | Haystack | Expected | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-- |
| TV-RB01 | `(\w+)\s\1` | `RecurrentMemory`, `cost_budget = 1` | `hello world hello` | `ERR_RE_COST_BUDGET_EXCEEDED` | H | the first entry update and allocation cost `1 + 4 > 1` (RGX-RMM-09) |
| TV-RB02 | `(\w+)\s\1` | `RecurrentMemory`, `cost_budget = 0` (unlimited) | `hello hello` | `[0,11) g1=[0,5)` | P | same pattern, no budget |
| TV-RB03 | `(a+)\1` | `RecurrentMemory`, `memory_budget = 48` | `aaaaaaaaaa` | `ERR_RE_MEMORY_BUDGET_EXCEEDED` | H | a search needs at least two live entries (start and loop) = 96 bytes (RGX-RMM-09) |
| TV-RB04 | `a+b` | forced `Engine::RecurrentMemory`, `cost_budget = 1` | `aab` | `[0,3)` | P | regular program: the exhausted budget hands over to the plain CDA, not an error (RGX-RMM-16) |
| TV-RB05 | `(a)\1` | `RecurrentMemory`, `cost_budget = 1` | `aa` | `ERR_RE_COST_BUDGET_EXCEEDED` | H | RM program: no hand-off |
| TV-RB06 | `(a)\1` | `RecurrentMemory` off | `aa` | `ERR_RE_UNSUPPORTED_FEATURE`, offset `3` | H | RGX-SUP-02: error at the construct `\1` |
| TV-RB07 | `(?=a)a` | `cost_budget = rm_cost_ceiling(program, n)` | `a` | `[0,1)` | P | the ceiling makes exhaustion impossible (RGX-RMM-15) |
| TV-RB08 | `(\w+)\s\1` | same as TV-RB01, clone counts `1` and `8` | `hello world hello` | the same error at the same `(cost, position)` | H | deterministic exhaustion (RGX-RMM-11) |

## 10.14 K-th-from-last family and the lazy-DFA state bomb (RGX-CDA-12, RGX-CDA-19)

The pattern `(?:a|b)*a(?:a|b){k}` matches (as a full match) exactly the strings over `{a, b}` whose `(k + 1)`-th character from the end is `a`. A lazy DFA needs `2^(k+1)` states; the CDA has `m_cda = 7` states for **every** `k`, one divergent state `(a|b)*` and one fixed counting state of `span = k + 1` (`k_fork = ceil((k + 1) / 64)` fork groups, `1` for `k <= 63`). Both haystacks of a row have `k + 3` characters; the positive one has an `a` at position `k + 1` from the end, the negative one a `b`. Expected values were verified with CPython `fullmatch` (`P`). The last two columns are facts for the implementation: the subset-state count (`2^(k+1)`) and the number of live non-divergent plus divergent states needed (`k + 1`, counters of the fixed state; at most `k + 1` live forks, usually fewer thanks to RGX-CDA-FLUSH-01).

| ID | Pattern | Positive haystack | Result | Negative haystack | Result | DFA states `2^(k+1)` | max live forks `k + 1` | Src |
| :-- | :-- | :-- | :-- | :-- | :-- | --: | --: | :-: |
| TV-KB01 | `(?:a\|b)*a(?:a\|b){1}` | `abab` | match `[0,4)` | `abbb` | no match | 4 | 2 | P |
| TV-KB02 | `(?:a\|b)*a(?:a\|b){2}` | `ababa` | match `[0,5)` | `abbba` | no match | 8 | 3 | P |
| TV-KB03 | `(?:a\|b)*a(?:a\|b){3}` | `ababab` | match `[0,6)` | `abbbab` | no match | 16 | 4 | P |
| TV-KB04 | `(?:a\|b)*a(?:a\|b){4}` | `abababa` | match `[0,7)` | `abbbaba` | no match | 32 | 5 | P |
| TV-KB05 | `(?:a\|b)*a(?:a\|b){5}` | `abababab` | match `[0,8)` | `abbbabab` | no match | 64 | 6 | P |
| TV-KB06 | `(?:a\|b)*a(?:a\|b){6}` | `ababababa` | match `[0,9)` | `abbbababa` | no match | 128 | 7 | P |
| TV-KB07 | `(?:a\|b)*a(?:a\|b){7}` | `ababababab` | match `[0,10)` | `abbbababab` | no match | 256 | 8 | P |
| TV-KB08 | `(?:a\|b)*a(?:a\|b){8}` | `abababababa` | match `[0,11)` | `abbbabababa` | no match | 512 | 9 | P |
| TV-KB09 | `(?:a\|b)*a(?:a\|b){9}` | `abababababab` | match `[0,12)` | `abbbabababab` | no match | 1024 | 10 | P |
| TV-KB10 | `(?:a\|b)*a(?:a\|b){10}` | `ababababababa` | match `[0,13)` | `abbbababababa` | no match | 2048 | 11 | P |
| TV-KB11 | `(?:a\|b)*a(?:a\|b){11}` | `ababababababab` | match `[0,14)` | `abbbababababab` | no match | 4096 | 12 | P |
| TV-KB12 | `(?:a\|b)*a(?:a\|b){12}` | `abababababababa` | match `[0,15)` | `abbbabababababa` | no match | 8192 | 13 | P |
| TV-KB13 | `(?:a\|b)*a(?:a\|b){13}` | `abababababababab` | match `[0,16)` | `abbbabababababab` | no match | 16384 | 14 | P |
| TV-KB14 | `(?:a\|b)*a(?:a\|b){14}` | `ababababababababa` | match `[0,17)` | `abbbababababababa` | no match | 32768 | 15 | P |
| TV-KB15 | `(?:a\|b)*a(?:a\|b){15}` | `ababababababababab` | match `[0,18)` | `abbbababababababab` | no match | 65536 | 16 | P |
| TV-KB16 | `(?:a\|b)*a(?:a\|b){16}` | `abababababababababa` | match `[0,19)` | `abbbabababababababa` | no match | 131072 | 17 | P |
| TV-KB17 | `(?:a\|b)*a(?:a\|b){17}` | `abababababababababab` | match `[0,20)` | `abbbabababababababab` | no match | 262144 | 18 | P |
| TV-KB18 | `(?:a\|b)*a(?:a\|b){18}` | `ababababababababababa` | match `[0,21)` | `abbbababababababababa` | no match | 524288 | 19 | P |
| TV-KB19 | `(?:a\|b)*a(?:a\|b){19}` | `ababababababababababab` | match `[0,22)` | `abbbababababababababab` | no match | 1048576 | 20 | P |
| TV-KB20 | `(?:a\|b)*a(?:a\|b){20}` | `abababababababababababa` | match `[0,23)` | `abbbabababababababababa` | no match | 2097152 | 21 | P |
| TV-KB21 | `(?:a\|b)*a(?:a\|b){21}` | `abababababababababababab` | match `[0,24)` | `abbbabababababababababab` | no match | 4194304 | 22 | P |
| TV-KB22 | `(?:a\|b)*a(?:a\|b){22}` | `ababababababababababababa` | match `[0,25)` | `abbbababababababababababa` | no match | 8388608 | 23 | P |
| TV-KB23 | `(?:a\|b)*a(?:a\|b){23}` | `ababababababababababababab` | match `[0,26)` | `abbbababababababababababab` | no match | 16777216 | 24 | P |
| TV-KB24 | `(?:a\|b)*a(?:a\|b){24}` | `abababababababababababababa` | match `[0,27)` | `abbbabababababababababababa` | no match | 33554432 | 25 | P |
| TV-KB25 | `(?:a\|b)*a(?:a\|b){25}` | `abababababababababababababab` | match `[0,28)` | `abbbabababababababababababab` | no match | 67108864 | 26 | P |
| TV-KB26 | `(?:a\|b)*a(?:a\|b){26}` | `ababababababababababababababa` | match `[0,29)` | `abbbababababababababababababa` | no match | 134217728 | 27 | P |
| TV-KB27 | `(?:a\|b)*a(?:a\|b){27}` | `ababababababababababababababab` | match `[0,30)` | `abbbababababababababababababab` | no match | 268435456 | 28 | P |
| TV-KB28 | `(?:a\|b)*a(?:a\|b){28}` | `abababababababababababababababa` | match `[0,31)` | `abbbabababababababababababababa` | no match | 536870912 | 29 | P |
| TV-KB29 | `(?:a\|b)*a(?:a\|b){29}` | `abababababababababababababababab` | match `[0,32)` | `abbbabababababababababababababab` | no match | 1073741824 | 30 | P |
| TV-KB30 | `(?:a\|b)*a(?:a\|b){30}` | `ababababababababababababababababa` | match `[0,33)` | `abbbababababababababababababababa` | no match | 2147483648 | 31 | P |

Long inputs (conformance size, work counter bound of RGX-TST-29, no state growth): `(a|b)*a(a|b){20}` over `("ab" * 524288)` (1 MiB) -> full match iff the 21st character from the end is `a` (here: position `len - 21` is `b`, **no match**); over the same haystack with that character replaced by `a` -> `[0, 1048576)`; `(a|b)*a(a|b){4000}` over `("ab" * 524288)` is in the linear class with `k_static = 63` and finishes in `O(L)`; `(a|b)*a(a|b){5000}` is rejected in `StrictLinear` (`k_static = 79 > 64 = k_max`, RGX-CDA-13) and fails with a deterministic budget error or succeeds under `Budgeted` within `memory_budget`.

## 10.15 Immediate-flush trace vectors (RGX-CDA-FLUSH-13)

For `X{m,n}B` (`X` a single-token class, `B` a literal) the fork model of RGX-CDA-FLUSH-13 was implemented in the script `.dmp/.oth/round3/tools/gen_flush_cda_vectors.py`, which also asserts that flush on and flush off give the same result and that both equal CPython `re.match`. Columns: *Run* is the greedy run length `r`; *Spawned* the number of forks (`k0 = r - m + 1`); *Live per step* the number of live forks after each of the `len(B)` lock-step steps; *Fail* the forks flushed on fail; *Lower* the forks flushed as lower priority at the accept; *Peak* the live high-water mark of the flush-off engine (`k0`; the flush-on peak is `k0` at spawn and falls with the *Live* column); *Result* the span at offset 0 (`[0, e)`).

| ID | Pattern | Haystack | Run | Spawned | Live per step | Fail | Lower | Peak (flush off) | Result | Src | Note |
| :-- | :-- | :-- | --: | --: | :-- | --: | --: | --: | :-- | :-: | :-- |
| TV-FL01 | `a{1,8}b` | `aaaab` | 4 | 4 | `1` | 3 | 0 | 4 | [0,5) | P | 4 exits spawned; flushed on fail: 3; flushed as lower priority after the accept: 0; winner exit 4 (greedy, descending ranks) |
| TV-FL02 | `a{1,8}b` | `aaaac` | 4 | 4 | `0` | 4 | 0 | 4 | no match | P | all 4 forks are flushed (last at step 1); the divergent state dies and frees its counter and fork words |
| TV-FL03 | `a{1,8}bc` | `aaaabc` | 4 | 4 | `1 1` | 3 | 0 | 4 | [0,6) | P | 4 exits spawned; flushed on fail: 3; flushed as lower priority after the accept: 0; winner exit 4 (greedy, descending ranks) |
| TV-FL04 | `a{1,8}bc` | `aaaabd` | 4 | 4 | `1 0` | 4 | 0 | 4 | no match | P | all 4 forks are flushed (last at step 2); the divergent state dies and frees its counter and fork words |
| TV-FL05 | `a{2,6}ab` | `aaaaab` | 5 | 4 | `3 1` | 3 | 0 | 4 | [0,6) | P | 4 exits spawned; flushed on fail: 3; flushed as lower priority after the accept: 0; winner exit 4 (greedy, descending ranks) |
| TV-FL06 | `a{2,6}ab` | `aaaaaac` | 6 | 5 | `4 0` | 5 | 0 | 5 | no match | P | all 5 forks are flushed (last at step 2); the divergent state dies and frees its counter and fork words |
| TV-FL07 | `[ab]{2,10}ab` | `abababab` | 8 | 7 | `3 3` | 4 | 2 | 7 | [0,8) | P | 7 exits spawned; flushed on fail: 4; flushed as lower priority after the accept: 2; winner exit 6 (greedy, descending ranks) |
| TV-FL08 | `[ab]{2,10}ab` | `bbbbbbab` | 8 | 7 | `1 1` | 6 | 0 | 7 | [0,8) | P | 7 exits spawned; flushed on fail: 6; flushed as lower priority after the accept: 0; winner exit 6 (greedy, descending ranks) |
| TV-FL09 | `[ab]{3,10}abab` | `ababababab` | 10 | 8 | `3 3 2 2` | 6 | 1 | 8 | [0,10) | P | 8 exits spawned; flushed on fail: 6; flushed as lower priority after the accept: 1; winner exit 6 (greedy, descending ranks) |
| TV-FL10 | `[ab]{3,10}abab` | `abababbbab` | 10 | 8 | `2 2 0 0` | 8 | 0 | 8 | no match | P | all 8 forks are flushed (last at step 3); the divergent state dies and frees its counter and fork words |
| TV-FL11 | `[ab]{1,12}ba` | `abababababab` | 12 | 12 | `6 5` | 7 | 4 | 12 | [0,11) | P | 12 exits spawned; flushed on fail: 7; flushed as lower priority after the accept: 4; winner exit 9 (greedy, descending ranks) |
| TV-FL12 | `a{3,9}a` | `aaaaaaa` | 7 | 5 | `4` | 1 | 3 | 5 | [0,7) | P | 5 exits spawned; flushed on fail: 1; flushed as lower priority after the accept: 3; winner exit 6 (greedy, descending ranks) |
| TV-FL13 | `a{3,9}aa` | `aaaaaaaa` | 8 | 6 | `5 4` | 2 | 3 | 6 | [0,8) | P | 6 exits spawned; flushed on fail: 2; flushed as lower priority after the accept: 3; winner exit 6 (greedy, descending ranks) |
| TV-FL14 | `a{1,5}a` | `aaaaa` | 5 | 5 | `4` | 1 | 3 | 5 | [0,5) | P | 5 exits spawned; flushed on fail: 1; flushed as lower priority after the accept: 3; winner exit 4 (greedy, descending ranks) |
| TV-FL15 | `a{2,6}?ab` | `aaaaab` | 5 | 4 | `3 1` | 3 | 0 | 4 | [0,6) | P | 4 exits spawned; flushed on fail: 3; flushed as lower priority after the accept: 0; winner exit 4 (lazy, ascending ranks) |
| TV-FL16 | `a{1,6}?a` | `aaaaaa` | 6 | 6 | `5` | 1 | 4 | 6 | [0,2) | P | 6 exits spawned; flushed on fail: 1; flushed as lower priority after the accept: 4; winner exit 1 (lazy, ascending ranks) |
| TV-FL17 | `[ab]{2,10}?ab` | `abababab` | 8 | 7 | `3 3` | 4 | 2 | 7 | [0,4) | P | 7 exits spawned; flushed on fail: 4; flushed as lower priority after the accept: 2; winner exit 2 (lazy, ascending ranks) |
| TV-FL18 | `a{2,6}?b` | `aab` | 2 | 1 | `1` | 0 | 0 | 1 | [0,3) | P | 1 exits spawned; flushed on fail: 0; flushed as lower priority after the accept: 0; winner exit 2 (lazy, ascending ranks) |
| TV-FL19 | `a{4,9}b` | `aaab` | 3 | 0 | `-` | 0 | 0 | 0 | no match | P | no fork is spawned: the run stops below the minimum |
| TV-FL20 | `a{0,5}b` | `b` | 0 | 1 | `1` | 0 | 0 | 1 | [0,1) | P | 1 exits spawned; flushed on fail: 0; flushed as lower priority after the accept: 0; winner exit 0 (greedy, descending ranks) |
| TV-FL21 | `x{1,30}y` | `xxx..(31)..xxy` | 30 | 30 | `1` | 29 | 0 | 30 | [0,31) | P | 30 exits spawned; flushed on fail: 29; flushed as lower priority after the accept: 0; winner exit 30 (greedy, descending ranks) |
| TV-FL22 | `x{1,30}y` | `xxx..(31)..xxz` | 30 | 30 | `0` | 30 | 0 | 30 | no match | P | all 30 forks are flushed (last at step 1); the divergent state dies and frees its counter and fork words |
| TV-FL23 | `[xy]{1,24}xy` | `xyx..(24)..yxy` | 24 | 24 | `11 11` | 13 | 10 | 24 | [0,24) | P | 24 exits spawned; flushed on fail: 13; flushed as lower priority after the accept: 10; winner exit 22 (greedy, descending ranks) |

Coverage of the cases of RGX-CDA-FLUSH-01..03: a fork that dies at the first byte (TV-FL01, TV-FL02, TV-FL03), mid-run (TV-FL09, TV-FL10, TV-FL11), at the last byte before accept (TV-FL04), all forks die and the divergent state dies (TV-FL02, TV-FL04, TV-FL06, TV-FL22), lower-priority forks flushed after the accept (TV-FL12, TV-FL13, TV-FL14, TV-FL16), no fork at all (TV-FL19), lazy order (TV-FL15..TV-FL18), thirty simultaneous forks (TV-FL21, TV-FL22). Flushes as *dominated* never occur in this family (`forks_flushed_dominated = 0`); the merge case is covered by the property RGX-TST-28 on `(a|b){5,100000}c` and `(a|aa)+$`.

## 10.16 Structural-bound vectors (Section 7.16)

How the rows were produced: `P` = expected value from CPython `re` (host CPython 3.14.4); `PM` = `P`, and the M-array iteration of RGX-BMB-02 (anchored match end per start, moving pointer, no rescan) was reproduced and compared with the sequential iteration of RGX-SEM-07 / RGX-PYC-07 by `.dmp/.oth/round3/tools/gen_bmb_vectors.py` (the script asserts equality for every row); `H` = computed by the formulas of the rules (script), not a Python result.

### 10.16.1 Iteration without rescan (RGX-BMB-01, RGX-BMB-02)

| ID | Pattern | Flags | Dialect | Haystack | Expected (`iter:`) | Src | Note |
| :-- | :-- | :-: | :-- | :-- | :-- | :-: | :-- |
| TV-IT01 | `a+b\|a` | - | default | `aaaaaaaaaaaa` | [0,1) [1,2) [2,3) [3,4) [4,5) [5,6) [6,7) [7,8) [8,9) [9,10) [10,11) [11,12) | PM | overshoot storm: forward iteration rescans (quadratic); backward mode reads once |
| TV-IT02 | `a+b\|a` | - | default | `aaaaaaaaabaaa` | [0,10) [10,11) [11,12) [12,13) | PM | the overshoot succeeds once |
| TV-IT03 | `(?:a\|ab)(?:c\|bcd)?` | - | default | `abcdabcdab` | [0,4) [4,8) [8,9) | PM | unbounded-free, bounded program: class Bounded |
| TV-IT04 | `x*` | - | default | `abxd` | [0,0) [1,1) [2,3) [4,4) | PM | empty-match adjacency from the M array |
| TV-IT05 | `x*` | - | Python | `abxd` | [0,0) [1,1) [2,3) [3,3) [4,4) | PM | Python dialect: adjacent empty match reported (`M_adv`) |
| TV-IT06 | `(?:\|a)` | - | Python | `aa` | [0,0) [0,1) [1,1) [1,2) [2,2) | PM | Python dialect: the empty parse is rejected at the same position |
| TV-IT07 | `^\|\w+` | m | Python | `foo bar` | [0,0) [0,3) [4,7) | PM | empty then non-empty at the same start |
| TV-IT08 | `\bfoo\b\|\w` | - | default | `foo foobar foo` | [0,3) [4,5) [5,6) [6,7) [7,8) [8,9) [9,10) [11,14) | PM | boundary assertions read the real text |
| TV-IT09 | `(a\|ab)(c\|bcd)` | - | default | `abcdabcd` | [0,4) [4,8) | PM | priority order kept |
| TV-IT10 | `.*z\|.` | s | default | `abcdef` | [0,1) [1,2) [2,3) [3,4) [4,5) [5,6) | PM | unbounded overshoot to the end for every start |
| TV-IT11 | `(?:a\|b)*c\|b` | - | default | `bbbbbbbb` | [0,1) [1,2) [2,3) [3,4) [4,5) [5,6) [6,7) [7,8) | PM | second alternative after a failing unbounded first one |
| TV-IT12 | `a*?b\|a` | - | default | `aaaaaaa` | [0,1) [1,2) [2,3) [3,4) [4,5) [5,6) [6,7) | PM | lazy unbounded then literal |
| TV-IT13 | `\d+\.\d*\|\d` | - | default | `1234567` | [0,1) [1,2) [2,3) [3,4) [4,5) [5,6) [6,7) | PM | digits only: `\d+\.\d*` fails at the end, `\d` wins |
| TV-IT14 | `[a-z]+@\|[a-z]` | - | default | `abcdefgh` | [0,1) [1,2) [2,3) [3,4) [4,5) [5,6) [6,7) [7,8) | PM | no `@`: every search overshoots |

### 10.16.2 `k_static`, fork forms and the acceptance rule (RGX-BMB-05, RGX-BMB-06)

`k_hard = 65 536`. *Entry*: dense (interval, `k = 1`), once (`k = 1`), sparse (bit set, `ceil(span / 64)` words) or list (`|e| * (n_b + 1)` entries).

| ID | Pattern | Entry | `m_b` | `n_b` | Form | `k_static` | `StrictLinear` | Src |
| :-- | :-- | :-: | --: | --: | :-- | --: | :-- | :-: |
| TV-KS01 | `a{100000}` | dense | 100000 | 100000 | interval | `1` | accepted | H |
| TV-KS02 | `[ab]{5,100000}c` | dense | 5 | 100000 | interval | `1` | accepted | H |
| TV-KS03 | `\Aa{100000}` | once | 100000 | 100000 | interval | `1` | accepted | H |
| TV-KS04 | `\b\w{5,100000}` | sparse | 5 | 100000 | bit set | `1563` | accepted | H |
| TV-KS05 | `(a\|b)*a(a\|b){20}` | sparse | 20 | 20 | bit set | `1` | accepted | H |
| TV-KS06 | `(a\|b)*a(a\|b){4000}` | sparse | 4000 | 4000 | bit set | `1` | accepted | H |
| TV-KS07 | `(a\|b)*a(a\|b){5000}` | sparse | 5000 | 5000 | bit set | `1` | accepted | H |
| TV-KS08 | `(a\|b)*a(a\|b){4194304}` | sparse | 4194304 | 4194304 | bit set | `1` | accepted | H |
| TV-KS09 | `(a\|b)*a(a\|b){4194305}` | sparse | 4194305 | 4194305 | bit set | `1` | accepted | H |
| TV-KS10 | `(a\|b)*a(a\|b){4000000000}` | sparse | 4000000000 | 4000000000 | bit set | `1` | accepted | H |
| TV-KS11 | `\d{4}-\d{2}` | sparse | 2 | 2 | bit set | `1` | accepted | H |
| TV-KS12 | `x*a{1000}` | sparse | 1000 | 1000 | bit set | `1` | accepted | H |
| TV-KS13 | `a{3,}` | dense | 3 | unbounded | interval | `1` | accepted | H |
| TV-KS14 | `b+a{2,}` | sparse | 2 | unbounded | bit set | `1` | accepted | H |
| TV-KS15 | `(?:a\|ab){1000}` | list | 1 | 1000 | list (`|e| = 2`) | `2002` | accepted | H |
| TV-KS16 | `(?:a\|ab\|abc\|abcd){1000}` | list | 1 | 1000 | list (`|e| = 8`) | `8008` | accepted | H |
| TV-KS17 | `(?:a\|aa){3000}` | list | 1 | 3000 | list (`|e| = 3`) | `9003` | accepted | H |
| TV-KS18 | `((?:a\|aa){1,300}){1,300}` | list | 1 | 300 | list (`|e| = 3`) | `903` | accepted | H |

### 10.16.3 Eager DFA cap (RGX-BMB-11)

`dfa_state_cap_eager = 8 * m_cda + 64 = 120` for the one-member set of `m_cda = 7` states.

| ID | Set | Eager DFA states | Cap | Decision | Src |
| :-- | :-- | --: | --: | :-- | :-: |
| TV-ED01 | `PatternSet` of `.*a.{1}` (one member, `m_cda = 7`) | `4` | `120` | eager DFA built | H |
| TV-ED02 | `PatternSet` of `.*a.{2}` (one member, `m_cda = 7`) | `8` | `120` | eager DFA built | H |
| TV-ED03 | `PatternSet` of `.*a.{3}` (one member, `m_cda = 7`) | `16` | `120` | eager DFA built | H |
| TV-ED04 | `PatternSet` of `.*a.{4}` (one member, `m_cda = 7`) | `32` | `120` | eager DFA built | H |
| TV-ED05 | `PatternSet` of `.*a.{5}` (one member, `m_cda = 7`) | `64` | `120` | eager DFA built | H |
| TV-ED06 | `PatternSet` of `.*a.{6}` (one member, `m_cda = 7`) | `128` | `120` | eager DFA refused: multi-CDA | H |
| TV-ED07 | `PatternSet` of `.*a.{7}` (one member, `m_cda = 7`) | `256` | `120` | eager DFA refused: multi-CDA | H |
| TV-ED08 | `PatternSet` of `.*a.{8}` (one member, `m_cda = 7`) | `512` | `120` | eager DFA refused: multi-CDA | H |
| TV-ED09 | `PatternSet` of `.*a.{9}` (one member, `m_cda = 7`) | `1024` | `120` | eager DFA refused: multi-CDA | H |
| TV-ED10 | `PatternSet` of `.*a.{10}` (one member, `m_cda = 7`) | `2048` | `120` | eager DFA refused: multi-CDA | H |
| TV-ED11 | `PatternSet` of `.*a.{11}` (one member, `m_cda = 7`) | `4096` | `120` | eager DFA refused: multi-CDA | H |
| TV-ED12 | `PatternSet` of `.*a.{12}` (one member, `m_cda = 7`) | `8192` | `120` | eager DFA refused: multi-CDA | H |

### 10.16.4 Job budgets (RGX-BMB-14)

| ID | Case | Per-search `cost_budget_eff` | Job `job_cost_budget` | Src |
| :-- | :-- | --: | --: | :-: |
| TV-JB01 | haystack `L = 1000`, `cost_budget = 10000000`, `cost_per_byte = 64` | `10064000` | `40064000` | H |
| TV-JB02 | haystack `L = 1000000`, `cost_budget = 10000000`, `cost_per_byte = 64` | `74000000` | `104000000` | H |
| TV-JB03 | haystack `L = 100000000`, `cost_budget = 10000000`, `cost_per_byte = 64` | `6410000000` | `6440000000` | H |
| TV-JB04 | haystack `L = 1073741824`, `cost_budget = 10000000`, `cost_per_byte = 64` | `68729476736` | `68759476736` | H |

| ID | Case | Effect | Decision | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-JB05 | `find_all` of `(\w+)\s\1` over `10^6` searches of 10 000 000 units each | needs `10^13` units | job budget `4 * 10^7 + 64 * L` stops the call with `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-JB06 | `PatternSet` of 17 RM members | - | `ERR_RE_SET_TOO_LARGE` (`max_rm_members = 16`) | H |

### 10.16.5 Capture trace (RGX-BMB-15)

Rows 1-5 give the segment arithmetic (`B_t = ceil(sqrt(len))` for `len > 4096`, replay `2 * len * W` steps); rows 6-13 are capture results verified with CPython.

| ID | Case | Segment length | Segments | Cost | Space | Src |
| :-- | :-- | --: | --: | :-- | :-- | :-: |
| TV-TR01 | `len(match) = 100` | `100` | `1` | replay `2 * 100 = 200` steps x `W` | checkpoints `1` lists + one segment of `100` positions | H |
| TV-TR02 | `len(match) = 4096` | `4096` | `1` | replay `2 * 4096 = 8192` steps x `W` | checkpoints `1` lists + one segment of `4096` positions | H |
| TV-TR03 | `len(match) = 10000` | `100` | `100` | replay `2 * 10000 = 20000` steps x `W` | checkpoints `100` lists + one segment of `100` positions | H |
| TV-TR04 | `len(match) = 1000000` | `1000` | `1000` | replay `2 * 1000000 = 2000000` steps x `W` | checkpoints `1000` lists + one segment of `1000` positions | H |
| TV-TR05 | `len(match) = 1000000000` | `31623` | `31623` | replay `2 * 1000000000 = 2000000000` steps x `W` | checkpoints `31623` lists + one segment of `31623` positions | H |

| ID | Pattern | Haystack | Expected (`[start,end)` and groups) | Src | Note |
| :-- | :-- | :-- | :-- | :-: | :-- |
| TV-TR06 | `(a)(b)?` | `ab` | `[0,2) g1=[0,1) g2=[1,2)` | P | groups of a short match |
| TV-TR07 | `((a)\|(b))+` | `ababab..(200)..ababab` | `[0,200) g1=[199,200) g2=[198,199) g3=[199,200)` | P | last participating iteration over 200 positions |
| TV-TR08 | `(a\|ab)(c\|bcd)(d*)` | `abcddd..(304)..dddddd` | `[0,304) g1=[0,1) g2=[1,4) g3=[4,304)` | P | three groups, long tail |
| TV-TR09 | `(\w+)@(\w+)\.com` | `xxxxxx..(1005)..yy.com` | `[0,1005) g1=[0,500) g2=[501,1001)` | P | long groups |
| TV-TR10 | `(?:(a)\|b)+` | `ababab..(1000)..ababab` | `[0,1000) g1=[998,999)` | P | repeated group, 1000 positions |
| TV-TR11 | `(a*)(a*)(a*)` | `aaaaaa..(1000)..aaaaaa` | `[0,1000) g1=[0,1000) g2=[1000,1000) g3=[1000,1000)` | P | three greedy groups |
| TV-TR12 | `(.*?)(\d+)$` | `letter..(705)..s12345` | `[0,705) g1=[0,700) g2=[700,705)` | P | lazy then digits |
| TV-TR13 | `((?:ab)*)(c?)` | `ababab..(801)..bababc` | `[0,801) g1=[0,800) g2=[800,801)` | P | nested repeat |

### 10.16.6 Output limits (RGX-BMB-23)

| ID | Case | Sizes | Decision | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-OL01 | `x*` `replace_all` with a literal template of `1` x `ab` over `L = 100 MiB` | instance `2` bytes; output `314572802` bytes; limit `8 * L + 16 MiB = 855638016` | accepted | H |
| TV-OL02 | `x*` `replace_all` with a literal template of `4` x `ab` over `L = 100 MiB` | instance `8` bytes; output `943718408` bytes; limit `8 * L + 16 MiB = 855638016` | ERR_RE_OUTPUT_LIMIT_EXCEEDED (before allocation) | H |
| TV-OL03 | `x*` `replace_all` with a literal template of `8` x `ab` over `L = 100 MiB` | instance `16` bytes; output `1782579216` bytes; limit `8 * L + 16 MiB = 855638016` | ERR_RE_OUTPUT_LIMIT_EXCEEDED (before allocation) | H |
| TV-OL04 | `x*` `replace_all` with a literal template of `16` x `ab` over `L = 100 MiB` | instance `32` bytes; output `3460300832` bytes; limit `8 * L + 16 MiB = 855638016` | ERR_RE_OUTPUT_LIMIT_EXCEEDED (before allocation) | H |
| TV-OL05 | `x*` `find_all` over `L = 1 GiB` | spans `16 * (L + 1) = 17179869200` bytes | `max_matches = L + 1`; the list is not materialised by `find_iter` | H |
| TV-OL06 | `a` `replace_all("b" * 5000)` | one instance is 5000 bytes `> 4096` | `ERR_RE_OUTPUT_LIMIT_EXCEEDED` (`E14219`) before any allocation | H |
| TV-OL07 | `a` `replace_all("bb")` over `"a" * 10^6` | output `2 * 10^6 <= 8 * L + 16 MiB` | accepted | H |
| TV-OL08 | `.` `replace_all("b" * 4000)` over `"a" * 10^6` | output `4 * 10^9 > 8 * 10^6 + 16 MiB` | `ERR_RE_OUTPUT_LIMIT_EXCEEDED` | H |

### 10.16.7 Grapheme-safe cuts (RGX-BMB-24)

*Requested cut* and *effective cut* are byte offsets; a safe position follows a Control, CR or LF character or the text start.

| ID | Text | Requested cut | Effective cut | Note | Src |
| :-- | :-- | --: | :-- | :-- | :-: |
| TV-GC01 | `line1\nline2\nline3` | `7` | `12` | cut after the next `\n` | H |
| TV-GC02 | `abcdef` | `3` | `no cut` | no control in the slack: no cut | H |
| TV-GC03 | `a\r\nb\r\nc` | `2` | `2` | cut moved past `\r\n` (after LF) | H |
| TV-GC04 | `x\U0001f1e9\U0001f1ea\U0001f1e9\U0001f1ea\U0001f1e9\U0001f1ea\U0001f1e9\U0001f1ea\U0001f1e9\U0001f1ea\U0001f1e9\U0001f1ea\nyz` | `13` | `50` | regional-indicator run: cut only after the `\n` | H |
| TV-GC05 | `e\u0301e\u0301e\u0301e\u0301e\u0301\ttab` | `4` | `16` | combining marks: cut after the control `\t` | H |
| TV-GC06 | `\nab` | `1` | `1` | cut already at a safe position | H |
| TV-GC07 | `ab\u200d\U0001f468\nz` | `5` | `10` | ZWJ sequence: no cut inside, after `\n` | H |

### 10.16.8 Aho-Corasick over any number of literals (RGX-BMB-07)

| ID | Program | Haystack | Result | Src | Note |
| :-- | :-- | :-- | :-- | :-: | :-- |
| TV-AC01 | alternation of `46` distinct literals of length `4` (seed 11, order shuffled) | haystack of `400` characters over `abcd` | `39` matches; first `[3,7) [27,31) [38,42)`; last `[391,395)` | P | leftmost-first by alternation order; rung 1 (Aho-Corasick) for any count (RGX-BMB-07) |
| TV-AC02 | alternation of `182` distinct literals of length `5` (seed 11, order shuffled) | haystack of `1500` characters over `abcd` | `153` matches; first `[13,18) [24,29) [36,41)`; last `[1490,1495)` | P | leftmost-first by alternation order; rung 1 (Aho-Corasick) for any count (RGX-BMB-07) |
| TV-AC03 | alternation of `864` distinct literals of length `6` (seed 11, order shuffled) | haystack of `3000` characters over `abcd` | `300` matches; first `[3,9) [19,25) [27,33)`; last `[2986,2992)` | P | leftmost-first by alternation order; rung 1 (Aho-Corasick) for any count (RGX-BMB-07) |
| TV-AC04 | alternation of `64` distinct literals of length `3` (seed 11, order shuffled) | haystack of `800` characters over `abcd` | `266` matches; first `[0,3) [3,6) [6,9)`; last `[795,798)` | P | leftmost-first by alternation order; rung 1 (Aho-Corasick) for any count (RGX-BMB-07) |

### 10.16.9 Look-around under the companion automata (RGX-BMB-16)

| ID | Pattern | Haystack | Expected (`iter:`) | Src | Note |
| :-- | :-- | :-- | :-- | :-: | :-- |
| TV-LB01 | `(?<=ab\|cd)x` | `abxcdxefx` | [2,3) [5,6) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB02 | `(?<!ab)x` | `abxcxdx` | [4,5) [6,7) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB03 | `(?<=\d\d)x` | `12x1x123x` | [2,3) [8,9) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB04 | `(?<=,)\w+` | `ab,cd,ef` | [3,5) [6,8) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB05 | `\w+(?=,)` | `ab,cd,ef` | [0,2) [3,5) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB06 | `\w+(?!,)\b` | `ab,cd,ef` | [6,8) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB07 | `(?=.*x)a` | `aaxbab` | [0,1) [1,2) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB08 | `a(?!.*x)` | `axaab` | [2,3) [3,4) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB09 | `(?<=a)(?=b)` | `ab ab ba` | [1,1) [4,4) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB10 | `(?<=[a-c])(?=[x-z])` | `axbycz` | [1,1) [3,3) [5,5) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB11 | `(?<=a{3})b` | `aaab aab` | [3,4) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |
| TV-LB12 | `(?=(a+))a*b\1` | `aaab` | (none) | P | companion automaton result equals the sub-run result (RGX-BMB-16) |

### 10.16.10 Eligibility of the backward mode and the budgeted route (RGX-BMB-01, 02, 03; owner decision R3-RGX-50)

Counter-free forms: `?`, `*`, `+`, `{0}`, `{0,0}`, `{1}`, `{1,1}`, `{0,1}`, `{0,}`, `{1,}`. Everything else counted, every RM construct, `\G` and `\X` make an unbounded program class (c). Class labels were computed by the script `.dmp/.oth/round3/tools/gen_bmb_vectors2.py` (a classifier of the stated rule; boundedness from CPython `re._parser.parse(...).getwidth()`), tag `H`; results tagged `P` / `PM` come from CPython 3.14.4 (`PM`: the M-array iteration without rescan reproduced the sequential one on the first 300 characters).

| ID | Pattern | Class | Reason | Guarantee | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-EL01 | `a+b\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL02 | `(a\|b)*c` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL03 | `x?y*z+` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL04 | `a{1,}b\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL05 | `a{0,1}b+\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL06 | `a{0}b+\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL07 | `a{1}b*c\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL08 | `a{0,}b\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL09 | `(?:ab)+c\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL10 | `a*?b\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL11 | `a{2,5}b\|a` | Bounded (a) | max_len = 6 | `O(L * W * (1 + max_len))` | H |
| TV-EL12 | `(a{3})+b\|a` | Budgeted (c) | counted repetition | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL13 | `a{2,}b\|a` | Budgeted (c) | counted repetition | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL14 | `a{2}b+\|a` | Budgeted (c) | counted repetition | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL15 | `a{1,2}b\|a` | Bounded (a) | max_len = 3 | `O(L * W * (1 + max_len))` | H |
| TV-EL16 | `(?:a\|b){3}c+\|a` | Budgeted (c) | counted repetition | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL17 | `\X+a\|\X` | Budgeted (c) | `\X` | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL18 | `(a)\1+\|a` | Budgeted (c) | RM construct | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL19 | `\Ga+\|a` | Budgeted (c) | `\G` | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL20 | `(?>a+)b\|a` | Budgeted (c) | RM construct | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL21 | `a++b\|a` | Budgeted (c) | RM construct | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-EL22 | `(?=a)a+b\|a` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL23 | `(?<=a)b+c\|b` | Backward (b) | unbounded, counter-free regular | `<= 2 * L * W`, no rescan | H |
| TV-EL24 | `(a)?(?(1)b\|c)+\|a` | Budgeted (c) | RM construct | `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED` | H |

Whole-iteration results on long inputs for the eligible (`Backward`) patterns (non-empty matches only, so the default-dialect and CPython iteration coincide):

| ID | Pattern | Haystack | Class | Result | Src | Note |
| :-- | :-- | :-- | :-- | :-- | :-: | :-- |
| TV-EI01 | `a+b\|a` | `aaaaaaaaaaaa...` (3000 chars) | Backward (b) | `find_all`: `3000` matches, first `[0,1)`, last `[2999,3000)`; `replace_all("#")` length `3000`; `split` `3001` pieces | PM | find_all, replace_all, split verified on the full input with CPython; M-array iteration verified on the first 300 characters |
| TV-EI02 | `(a\|b)*c\|b` | `abababababab...` (3000 chars) | Backward (b) | `find_all`: `1500` matches, first `[1,2)`, last `[2999,3000)`; `replace_all("#")` length `3000`; `split` `3001` pieces | PM | find_all, replace_all, split verified on the full input with CPython; M-array iteration verified on the first 300 characters |
| TV-EI03 | `x?y*z+\|x` | `xxxxxxxxxxxx...` (3000 chars) | Backward (b) | `find_all`: `2499` matches, first `[0,1)`, last `[2998,3000)`; `replace_all("#")` length `2499`; `split` `2500` pieces | PM | find_all, replace_all, split verified on the full input with CPython; M-array iteration verified on the first 300 characters |
| TV-EI04 | `a+b\|a` | `aaaaaaaaaaaa...` (2460 chars) | Backward (b) | `find_all`: `60` matches, first `[0,41)`, last `[2419,2460)`; `replace_all("#")` length `60`; `split` `61` pieces | PM | find_all, replace_all, split verified on the full input with CPython; M-array iteration verified on the first 300 characters |
| TV-EI05 | `(?:ab)+c\|a` | `abababababab...` (2400 chars) | Backward (b) | `find_all`: `1200` matches, first `[0,1)`, last `[2398,2399)`; `replace_all("#")` length `2400`; `split` `1201` pieces | PM | find_all, replace_all, split verified on the full input with CPython; M-array iteration verified on the first 300 characters |
| TV-EI06 | `[a-z]+@\|[a-z]` | `abcdefghabcd...` (2400 chars) | Backward (b) | `find_all`: `2400` matches, first `[0,1)`, last `[2399,2400)`; `replace_all("#")` length `2400`; `split` `2401` pieces | PM | find_all, replace_all, split verified on the full input with CPython; M-array iteration verified on the first 300 characters |

Budgeted route: forward iteration of `X|a` over `a^N` where `X` stays alive to the end (`(a{3})+b` and `a{2,}b` do); the search at `pos` reports `[pos, pos+1)` after scanning to `N` and rereads `N - pos - 1` bytes; the call fails when the cumulative reread exceeds `4 * N + 4096` (model in the script; bounded cousins need no budget):

| ID | Pattern | Haystack | Class | Budget | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-- | :-: |
| TV-EB01 | `(a{3})+b\|a` | `"a" * 50` | Budgeted (c) | `rescan_budget = 4 * 50 + 4096 = 4296` | all `50` matches `[k,k+1)` (CPython-verified); rescanned `1225 <= 4296` | H |
| TV-EB02 | `(a{3})+b\|a` | `"a" * 100` | Budgeted (c) | `rescan_budget = 4 * 100 + 4096 = 4496` | `69` matches `[0,1)..[68,69)` then `ERR_RE_COST_BUDGET_EXCEEDED` at offset `69` (rescanned `4515 > 4496`) | H |
| TV-EB03 | `(a{3})+b\|a` | `"a" * 200` | Budgeted (c) | `rescan_budget = 4 * 200 + 4096 = 4896` | `26` matches `[0,1)..[25,26)` then `ERR_RE_COST_BUDGET_EXCEEDED` at offset `26` (rescanned `5022 > 4896`) | H |
| TV-EB04 | `(a{3})+b\|a` | `"a" * 1000` | Budgeted (c) | `rescan_budget = 4 * 1000 + 4096 = 8096` | `8` matches `[0,1)..[7,8)` then `ERR_RE_COST_BUDGET_EXCEEDED` at offset `8` (rescanned `8955 > 8096`) | H |
| TV-EB05 | `a{2,}b\|a` | `"a" * 50` | Budgeted (c) | `rescan_budget = 4 * 50 + 4096 = 4296` | all `50` matches `[k,k+1)` (CPython-verified); rescanned `1225 <= 4296` | H |
| TV-EB06 | `a{2,}b\|a` | `"a" * 100` | Budgeted (c) | `rescan_budget = 4 * 100 + 4096 = 4496` | `69` matches `[0,1)..[68,69)` then `ERR_RE_COST_BUDGET_EXCEEDED` at offset `69` (rescanned `4515 > 4496`) | H |
| TV-EB07 | `a{2,}b\|a` | `"a" * 200` | Budgeted (c) | `rescan_budget = 4 * 200 + 4096 = 4896` | `26` matches `[0,1)..[25,26)` then `ERR_RE_COST_BUDGET_EXCEEDED` at offset `26` (rescanned `5022 > 4896`) | H |
| TV-EB08 | `a{2,}b\|a` | `"a" * 1000` | Budgeted (c) | `rescan_budget = 4 * 1000 + 4096 = 8096` | `8` matches `[0,1)..[7,8)` then `ERR_RE_COST_BUDGET_EXCEEDED` at offset `8` (rescanned `8955 > 8096`) | H |
| TV-EB09 | `a{2,5}b\|a` | `"a" * 1000` | Bounded (a) | overshoot `<= max_len = 6` per match, no budget needed | all `1000` matches `[k,k+1)` (CPython-verified) | P |
| TV-EB10 | `a{2,5}?b\|a` | `"a" * 1000` | Bounded (a) | overshoot `<= max_len = 6` per match, no budget needed | all `1000` matches `[k,k+1)` (CPython-verified) | P |

- **RGX-TST-31** (MUST) **Structural-bound properties.** (a) Iteration closure: for every vector of Sections 10.2-10.7 and 10.16.1 the iteration read from the `M` array (RGX-BMB-02) equals the sequential iteration, in both dialects, with clone counts `1..8`; (b) work laws: the work counter of a search satisfies `work <= W * (L + 1)` (RGX-BMB-09) and the rescanned bytes of a class-(c) iteration satisfy `rescanned <= 4 * L + 4096` (RGX-BMB-03); (c) eager DFA construction never exceeds `8 * m_cda + 64` states; (d) the trace of RGX-BMB-15 returns the captures of the oracle for every vector with captures and every segment length from `1` to `len`; (e) flush with monotone cost gives the same exhaustion point on flush on and off for RM programs is NOT required (cost counts spawns), only equal results.

### 10.16.11 Companion reverse lane vectors and properties (Section 7.17)

Tags: `P` = CPython 3.14.4; `PS` = `P` plus the **protocol simulation** of `.dmp/.oth/round3/tools/gen_crl_vectors.py` (the main lane iterates forward, arms after a chosen number of matches, switches to lookups of the `M` blocks after a chosen number of further matches, the lane is stopped after any block boundary or never, and the result is compared with the sequential iteration; the script asserts equality for every combination); `H` = computed from the rules by the script. Trigger defaults: `crl_theta = 2`, `crl_c = 4096`, `crl_min_remaining = 262 144`, `crl_speed = 4`, `crl_max_arms = 3`, `crl_density_window = 16`.

Property rows (results identical with the lane off, on, and cancelled at every block boundary, RGX-CRL-12):

| ID | Pattern | Haystack | Combinations | Points tested | Result | Src |
| :-- | :-- | :-- | :-- | --: | :-- | :-: |
| TV-CP01 | `a+b\|a` | `aaaaaaaaaaaaaaaaaaaaaaa` (23 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `432` points | 23 matches identical to the sequential iteration | PS |
| TV-CP02 | `x*y\|x` | `xxxxxxxxxxxxxxxxxzxxyxxyxxy` (27 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `496` points | 20 matches identical to the sequential iteration | PS |
| TV-CP03 | `(a\|b)*c\|a` | `abababababababababa` (19 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `384` points | 10 matches identical to the sequential iteration | PS |
| TV-CP04 | `a+b\|a` | `aaabaaaaaaaaaacaab` (18 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `384` points | 12 matches identical to the sequential iteration | PS |
| TV-CP05 | `(?:ab)+c\|a` | `ababababababababab` (18 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `384` points | 9 matches identical to the sequential iteration | PS |
| TV-CP06 | `[a-z]+@\|[a-z]` | `abcdefghijabcdefghij` (20 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `416` points | 20 matches identical to the sequential iteration | PS |
| TV-CP07 | `x*y\|x` | `xyxxyx` (6 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `208` points | 3 matches identical to the sequential iteration | PS |
| TV-CP08 | `(a\|b)*c\|b` | `bbbabbbab` (9 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `256` points | 7 matches identical to the sequential iteration | PS |
| TV-CP09 | `a*b\|a` | `aaaabaaa` (8 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `256` points | 4 matches identical to the sequential iteration | PS |
| TV-CP10 | `\d+\.\|\d` | `123456789` (9 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `256` points | 9 matches identical to the sequential iteration | PS |
| TV-CP11 | `a+b\|c+d\|a` | `aaaacccaab` (10 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `272` points | 5 matches identical to the sequential iteration | PS |
| TV-CP12 | `x(?:y*z\|y)` | `xyyyyxyyzxy` (11 chars) | block sizes 2, 4, 8; arm after 0..3 matches; switch after 0..3 matches; lane stopped after every block boundary and never / at once | `272` points | 3 matches identical to the sequential iteration | PS |

Trigger and unified-budget rows (RGX-CRL-03, 10); the model is forward iteration of `X|a` over `a^N` where `X` stays alive to the end (match `k` rereads `N - k - 1` bytes):

| ID | Case | Decision | Src |
| :-- | :-- | :-- | :-: |
| TV-CT01 | `a+b\|a` over `"a" * 1000` (no `b`) | no arm: `L - pos < crl_min_remaining = 262144` at every match; the call runs forward under the rescan budget `4 * 1000 + 4096 = 8096` | H |
| TV-CT02 | `a+b\|a` over `"a" * 100000` (no `b`) | no arm: `L - pos < crl_min_remaining = 262144` at every match; the call runs forward under the rescan budget `4 * 100000 + 4096 = 404096` | H |
| TV-CT03 | `a+b\|a` over `"a" * 262144` (no `b`) | no arm: `L - pos < crl_min_remaining = 262144` at every match; the call runs forward under the rescan budget `4 * 262144 + 4096 = 1052672` | H |
| TV-CT04 | `a+b\|a` over `"a" * 262145` (no `b`) | armed after match `1` (`rescan = 262144 > 2 * 1 + 4096`), `crl_planned = 524288`, unified check `262144 + 524288 <= 1052676`: armed; logical completion tick `t_star = t_arm + 65536` | H |
| TV-CT05 | `a+b\|a` over `"a" * 262146` (no `b`) | armed after match `1` (`rescan = 262145 > 2 * 1 + 4096`), `crl_planned = 524290`, unified check `262145 + 524290 <= 1052680`: armed; logical completion tick `t_star = t_arm + 65537` | H |
| TV-CT06 | `a+b\|a` over `"a" * 524288` (no `b`) | armed after match `1` (`rescan = 524287 > 2 * 1 + 4096`), `crl_planned = 1048574`, unified check `524287 + 1048574 <= 2101248`: armed; logical completion tick `t_star = t_arm + 131072` | H |
| TV-CT07 | `a+b\|a` over `"a" * 1000000` (no `b`) | armed after match `1` (`rescan = 999999 > 2 * 1 + 4096`), `crl_planned = 1999998`, unified check `999999 + 1999998 <= 4004096`: armed; logical completion tick `t_star = t_arm + 250000` | H |
| TV-CT08 | `a+b\|a` over `"a" * 10000000` (no `b`) | armed after match `1` (`rescan = 9999999 > 2 * 1 + 4096`), `crl_planned = 19999998`, unified check `9999999 + 19999998 <= 40004096`: armed; logical completion tick `t_star = t_arm + 2500000` | H |
| TV-CT09 | `a+b\|a` over `("aaab" * 100000)` | every search ends at its match: `rescan = 0 <= 2 * adv + 4096`: never armed, pays nothing | H |
| TV-CT10 | `x*y\|x` over `"x" * 262144 + "y"` | the match is the whole run: `rescan = 0` after it: never armed | H |

Cancel criteria on synthetic counters (RGX-CRL-09):

| ID | Counters | Criteria | Decision | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-CD01 | overshoot continues: 16 matches with `rescan_delta = 16 * 10^6`, `adv_delta = 16` | density `false`, small region `false` | keep the lane | H |
| TV-CD02 | overshoot subsided: 16 matches with `rescan_delta = 0` | density `holds`, small region `false` | cancel + immediate flush | H |
| TV-CD03 | window shorter than 16 matches: no density decision | density `false`, small region `false` | keep the lane | H |
| TV-CD04 | remaining region small: `L - pos = 262143` | density `false`, small region `holds` | cancel + immediate flush | H |
| TV-CD05 | remaining region exactly 262144 | density `false`, small region `false` | keep the lane | H |
| TV-CD06 | second arm (`k = 1`): thresholds `8 * adv + 16384`, `rescan_delta = 16 * 100 <= 8 * 640 + 16384` | density `holds`, small region `false` | cancel + immediate flush | H |

Hysteresis (RGX-CRL-03, 22):

| ID | Arm | Thresholds | Decision | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-CH01 | arm index `k = 0` | `crl_theta_k = 2`, `crl_c_k = 4096` | arm allowed if `rescan > 2 * adv + 4096` and the unified budget check passes | H |
| TV-CH02 | arm index `k = 1` | `crl_theta_k = 8`, `crl_c_k = 16384` | arm allowed if `rescan > 8 * adv + 16384` and the unified budget check passes | H |
| TV-CH03 | arm index `k = 2` | `crl_theta_k = 32`, `crl_c_k = 65536` | arm allowed if `rescan > 32 * adv + 65536` and the unified budget check passes | H |
| TV-CH04 | arm index `k = 3` | - | refused: `crl_max_arms = 3`; the call continues forward under the unified budget | H |

Overshoot-prone tail analysis (RGX-CRL-04; node counts of the CPython `re` parse tree stand for AST nodes; `H`):

| ID | Pattern | Prone loop | Tail | Total nodes | Mode | Src |
| :-- | :-- | :-- | :-- | --: | :-- | :-: |
| TV-CA01 | `a+b\|a` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `3` | `5` | Assisted: lazy CRL over the tail | H |
| TV-CA02 | `x*y\|x` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `3` | `5` | Assisted: lazy CRL over the tail | H |
| TV-CA03 | `(a\|b)*c\|a` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `4` | `6` | Assisted: lazy CRL over the tail | H |
| TV-CA04 | `foo(?:a+b\|a)` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `3` | `8` | Assisted: lazy CRL over the tail | H |
| TV-CA05 | `a+b` | no overshoot-prone loop | `T` empty | `3` | never armed (plain forward iteration) | H |
| TV-CA06 | `a*` | no overshoot-prone loop | `T` empty | `2` | never armed (plain forward iteration) | H |
| TV-CA07 | `(?:ab)+c\|a` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `4` | `6` | Assisted: lazy CRL over the tail | H |
| TV-CA08 | `\d+\.\|\d` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `3` | `5` | Assisted: lazy CRL over the tail | H |
| TV-CA09 | `[a-z]+@\|[a-z]` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `3` | `5` | Assisted: lazy CRL over the tail | H |
| TV-CA10 | `x(?:y*z\|y)w` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `3` | `7` | Assisted: lazy CRL over the tail | H |
| TV-CA11 | `a+b\|c+d\|a` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `6` | `8` | Assisted: lazy CRL over the tail | H |
| TV-CA12 | `a\|ab` | no overshoot-prone loop | `T` empty | `3` | never armed (plain forward iteration) | H |
| TV-CA13 | `b*c\|d*e\|f` | prone: an earlier alternative holds an unbounded loop followed by a mandatory element | tail nodes `6` | `8` | Assisted: lazy CRL over the tail | H |

Programs and settings for which the lane is never armed (RGX-CRL-01):

| ID | Pattern | Reason | Lane | Route | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-CK01 | `(a{3})+b\|a` | counted repetition | never armed | budgeted forward route | H |
| TV-CK02 | `a{2,}b\|a` | counted repetition | never armed | budgeted forward route | H |
| TV-CK03 | `(a)\1+\|a` | RM construct | never armed | budgeted forward route | H |
| TV-CK04 | `(?>a+)b\|a` | RM construct (atomic) | never armed | budgeted forward route | H |
| TV-CK05 | `\Ga+\|a` | `\G` | never armed | budgeted forward route | H |
| TV-CK06 | `\X+a\|\X` | `\X` | never armed | budgeted forward route | H |
| TV-CK07 | `a{2,5}b\|a` | bounded program (`max_len = 6`) | never armed | class Bounded: overshoot `<= max_len` | H |
| TV-CK08 | `a+b\|a` | stream (`StreamMatcher`) | never armed | budgeted forward route (streams never use the lane) | H |
| TV-CK09 | `a+b\|a` | `companion_lane = false` | never armed | eager backward mode (RGX-BMB-02) | H |
| TV-CK10 | `a+b` | no alternation: no overshoot-prone loop | never armed | plain forward iteration | H |

Long inputs, eligible patterns (`find_all` verified with CPython on the full input):

| ID | Pattern | Haystack | Result | Src | Note |
| :-- | :-- | :-- | :-- | :-: | :-- |
| TV-CL01 | `a+b\|a` | `aaaaaaaaaa...` (20000 chars) | `find_all`: `20000` matches, first `[0,1)`, last `[19999,20000)`; identical with the CRL off, on and cancelled | PS | CPython-verified on the full input; protocol simulation on the first 200 characters |
| TV-CL02 | `x*y\|x` | `xxxxxxxxxx...` (20000 chars) | `find_all`: `20000` matches, first `[0,1)`, last `[19999,20000)`; identical with the CRL off, on and cancelled | PS | CPython-verified on the full input; protocol simulation on the first 200 characters |
| TV-CL03 | `(a\|b)*c\|a` | `ababababab...` (20000 chars) | `find_all`: `10000` matches, first `[0,1)`, last `[19998,19999)`; identical with the CRL off, on and cancelled | PS | CPython-verified on the full input; protocol simulation on the first 200 characters |
| TV-CL04 | `a+b\|a` | `aaaaaaaaaa...` (20010 chars) | `find_all`: `20000` matches, first `[0,1)`, last `[20008,20009)`; identical with the CRL off, on and cancelled | PS | CPython-verified on the full input; protocol simulation on the first 200 characters |
| TV-CL05 | `[a-z]+@\|[a-z]` | `abcdefghab...` (20000 chars) | `find_all`: `20000` matches, first `[0,1)`, last `[19999,20000)`; identical with the CRL off, on and cancelled | PS | CPython-verified on the full input; protocol simulation on the first 200 characters |

Cancel, flush and reuse sequence on one pooled lane (RGX-CRL-13; the script's pool object raises on a stale generation):

| ID | Step | Blocks | Flushed | Residue check | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-CF01 | H1: `a+b\|a` over `"a" * 10^6`, armed, `T_n = 3`, cancelled after 5 blocks | block size `B = 65536`, blocks `16`, produced `5` | `crl_flushed_bytes = 144` (`8 * T_n * (produced + 1)`) | generation `1`; reading generation `0` raises (no residue) | H |
| TV-CF02 | H2: `x*y\|x` over `"x" * 10^6`, armed, runs to completion, released | block size `B = 65536`, blocks `16`, produced `16` | `crl_flushed_bytes = 408` (`8 * T_n * (produced + 1)`) | generation `2`; reading generation `1` raises (no residue) | H |
| TV-CF03 | H3: `(a{3})+b\|a` (counted) | no lane borrowed | `crl_flushed_bytes = 0` | pool untouched | H |
| TV-CF04 | H4: `(a\|b)*c\|a` over `("ab" * 500000)`, armed, completes | block size `B = 65536`, blocks `16`, produced `16` | `crl_flushed_bytes = 680` (`8 * T_n * (produced + 1)`) | generation `3`; reading generation `2` raises (no residue) | H |

- **RGX-TST-32** (MUST) **CRL properties.** (a) **Result invariance:** for every vector of Sections 10.2-10.7 and 10.16 whose program is `Backward` class, the iteration is identical with `companion_lane` off, on, forced to cancel at every block boundary and every tick, and at every lane speed, with clone counts `1..8` (RGX-CRL-12); (b) **budget law:** `rescan + crl_planned <= 4 * L + 4096` at every step and the total reads of a call never exceed `5 * L + 4096` (RGX-CRL-10); (c) **no residue:** a lane reused after any cancel reads no byte of the previous haystack (generation check, RGX-CRL-13); (d) **never armed:** ineligible programs, streams and `companion_lane = false` never create a lane (`crl_started = 0`); (e) **thrash bound:** `crl_started <= crl_max_arms` per call (RGX-CRL-22).

### 10.16.12 Adaptive-k vectors (Section 7.18)

Tags: `H` = computed by the formula of RGX-AK-03 in `.dmp/.oth/round3/tools/gen_adaptive_vectors.py`; `PS` = CPython 3.14.4 plus a simulation of the rule; profiles: tiny (`memory_budget = 1 MiB`, `w_cap = 4096`), default (64 MiB, 65 536), large (1 GiB, `2^20`), huge (16 GiB, `2^24`); target classes 1 MiB, 1 GiB, 16 GiB; the tiny profile cannot even hold the auxiliary memory `M_aux` (`rho = 0`).

| ID | Pattern | Profile | `k_static` per state | Result per target class | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-AK01 | `(a\|b)*a(a\|b){5000}` | tiny | `k_static = 1/79` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0` | H |
| TV-AK02 | `(a\|b)*a(a\|b){5000}` | default | `k_static = 1/79` | 1 MiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112`; 1 GiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112`; 16 GiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112` | H |
| TV-AK03 | `(a\|b)*a(a\|b){5000}` | large | `k_static = 1/79` | 1 MiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112`; 1 GiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112`; 16 GiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112` | H |
| TV-AK04 | `(a\|b)*a(a\|b){5000}` | huge | `k_static = 1/79` | 1 MiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112`; 1 GiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112`; 16 GiB: accept, `k_cap = 1/79`, fork memory `640 B`, `W = 112` | H |
| TV-AK05 | `(?:a\|ab\|abc){2000}` | tiny | `k_static = 12006` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0` | H |
| TV-AK06 | `(?:a\|ab\|abc){2000}` | default | `k_static = 12006` | 1 MiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046`; 1 GiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046`; 16 GiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046` | H |
| TV-AK07 | `(?:a\|ab\|abc){2000}` | large | `k_static = 12006` | 1 MiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046`; 1 GiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046`; 16 GiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046` | H |
| TV-AK08 | `(?:a\|ab\|abc){2000}` | huge | `k_static = 12006` | 1 MiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046`; 1 GiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046`; 16 GiB: accept, `k_cap = 12006`, fork memory `576288 B`, `W = 12046` | H |
| TV-AK09 | `((?:a\|aa){1,300}){1,300}` | tiny | `k_static = 903/1505` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0` | H |
| TV-AK10 | `((?:a\|aa){1,300}){1,300}` | default | `k_static = 903/1505` | 1 MiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444`; 1 GiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444`; 16 GiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444` | H |
| TV-AK11 | `((?:a\|aa){1,300}){1,300}` | large | `k_static = 903/1505` | 1 MiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444`; 1 GiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444`; 16 GiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444` | H |
| TV-AK12 | `((?:a\|aa){1,300}){1,300}` | huge | `k_static = 903/1505` | 1 MiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444`; 1 GiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444`; 16 GiB: accept, `k_cap = 903/1505`, fork memory `115584 B`, `W = 2444` | H |
| TV-AK13 | `a{100000}` | tiny | `k_static = 1` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0` | H |
| TV-AK14 | `a{100000}` | default | `k_static = 1` | 1 MiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21`; 1 GiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21`; 16 GiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21` | H |
| TV-AK15 | `a{100000}` | large | `k_static = 1` | 1 MiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21`; 1 GiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21`; 16 GiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21` | H |
| TV-AK16 | `a{100000}` | huge | `k_static = 1` | 1 MiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21`; 1 GiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21`; 16 GiB: accept, `k_cap = 1`, fork memory `8 B`, `W = 21` | H |
| TV-AK17 | `\b\w{5,100000}` | tiny | `k_static = 1563` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0` | H |
| TV-AK18 | `\b\w{5,100000}` | default | `k_static = 1563` | 1 MiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587`; 1 GiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587`; 16 GiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587` | H |
| TV-AK19 | `\b\w{5,100000}` | large | `k_static = 1563` | 1 MiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587`; 1 GiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587`; 16 GiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587` | H |
| TV-AK20 | `\b\w{5,100000}` | huge | `k_static = 1563` | 1 MiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587`; 1 GiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587`; 16 GiB: accept, `k_cap = 1563`, fork memory `12504 B`, `W = 1587` | H |
| TV-AK21 | `(a\|b)*a(a\|b){4194304}` | tiny | `k_static = 1/65536` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0` | H |
| TV-AK22 | `(a\|b)*a(a\|b){4194304}` | default | `k_static = 1/65536` | 1 MiB: reject (`rho = 0.9995`), Budgeted `k_cap = 1/65504`; 1 GiB: reject (`rho = 0.9995`), Budgeted `k_cap = 1/65504`; 16 GiB: reject (`rho = 0.9995`), Budgeted `k_cap = 1/65504` | H |
| TV-AK23 | `(a\|b)*a(a\|b){4194304}` | large | `k_static = 1/65536` | 1 MiB: accept, `k_cap = 1/65536`, fork memory `524296 B`, `W = 65569`; 1 GiB: accept, `k_cap = 1/65536`, fork memory `524296 B`, `W = 65569`; 16 GiB: accept, `k_cap = 1/65536`, fork memory `524296 B`, `W = 65569` | H |
| TV-AK24 | `(a\|b)*a(a\|b){4194304}` | huge | `k_static = 1/65536` | 1 MiB: accept, `k_cap = 1/65536`, fork memory `524296 B`, `W = 65569`; 1 GiB: accept, `k_cap = 1/65536`, fork memory `524296 B`, `W = 65569`; 16 GiB: accept, `k_cap = 1/65536`, fork memory `524296 B`, `W = 65569` | H |
| TV-AK25 | `(a\|b)*a(a\|b){100000000}` | tiny | `k_static = 1/1562500` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0` | H |
| TV-AK26 | `(a\|b)*a(a\|b){100000000}` | default | `k_static = 1/1562500` | 1 MiB: reject (`rho = 0.04192`), Budgeted `k_cap = 1/65504`; 1 GiB: reject (`rho = 0.04192`), Budgeted `k_cap = 1/65504`; 16 GiB: reject (`rho = 0.04192`), Budgeted `k_cap = 1/65504` | H |
| TV-AK27 | `(a\|b)*a(a\|b){100000000}` | large | `k_static = 1/1562500` | 1 MiB: reject (`rho = 0.6711`), Budgeted `k_cap = 1/1048544`; 1 GiB: reject (`rho = 0.6711`), Budgeted `k_cap = 1/1048544`; 16 GiB: reject (`rho = 0.6711`), Budgeted `k_cap = 1/1048544` | H |
| TV-AK28 | `(a\|b)*a(a\|b){100000000}` | huge | `k_static = 1/1562500` | 1 MiB: reject (`rho = 1`), Budgeted `k_cap = 1/1562500`; 1 GiB: reject (`rho = 1`), Budgeted `k_cap = 1/1562500`; 16 GiB: reject (`rho = 1`), Budgeted `k_cap = 1/1562500` | H |
| TV-AK29 | `(?:a\|ab\|abc\|abcd){10000}` | tiny | `k_static = 80008` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0` | H |
| TV-AK30 | `(?:a\|ab\|abc\|abcd){10000}` | default | `k_static = 80008` | 1 MiB: reject (`rho = 0.8184`), Budgeted `k_cap = 65480`; 1 GiB: reject (`rho = 0.8184`), Budgeted `k_cap = 65480`; 16 GiB: reject (`rho = 0.8184`), Budgeted `k_cap = 65480` | H |
| TV-AK31 | `(?:a\|ab\|abc\|abcd){10000}` | large | `k_static = 80008` | 1 MiB: accept, `k_cap = 80008`, fork memory `3840384 B`, `W = 80064`; 1 GiB: accept, `k_cap = 80008`, fork memory `3840384 B`, `W = 80064`; 16 GiB: accept, `k_cap = 80008`, fork memory `3840384 B`, `W = 80064` | H |
| TV-AK32 | `(?:a\|ab\|abc\|abcd){10000}` | huge | `k_static = 80008` | 1 MiB: accept, `k_cap = 80008`, fork memory `3840384 B`, `W = 80064`; 1 GiB: accept, `k_cap = 80008`, fork memory `3840384 B`, `W = 80064`; 16 GiB: accept, `k_cap = 80008`, fork memory `3840384 B`, `W = 80064` | H |
| TV-AK33 | `x*a{1000}` | tiny | `k_static = 1/16` | 1 MiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 1 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0`; 16 GiB: reject (`rho = 0`), Budgeted `k_cap = 0/0` | H |
| TV-AK34 | `x*a{1000}` | default | `k_static = 1/16` | 1 MiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45`; 1 GiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45`; 16 GiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45` | H |
| TV-AK35 | `x*a{1000}` | large | `k_static = 1/16` | 1 MiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45`; 1 GiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45`; 16 GiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45` | H |
| TV-AK36 | `x*a{1000}` | huge | `k_static = 1/16` | 1 MiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45`; 1 GiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45`; 16 GiB: accept, `k_cap = 1/16`, fork memory `136 B`, `W = 45` | H |

`k_eff` trajectories with hysteresis (`k_cap = 1024`, `k_start = 64`, grow at `3/4`, shrink at `1/8` after 4096 scalars):

| ID | Demand trace | Parameters | Result | Comparison | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-AKT01 | ramp: demand rises `1 -> 1024` in steps of 16 every 256 scalars | `k_cap = 1024`, `k_start = 64`, `hold = 4096` | grows `4`, shrinks `0`, holds `0`, peak `1024`, final `1024` | without hysteresis (`hold = 1`): grows `4`, shrinks `0` | H |
| TV-AKT02 | oscillation at the grow threshold: `0.74 * k_eff` / `0.76 * k_eff` alternating every 100 scalars | `k_cap = 1024`, `k_start = 64`, `hold = 4096` | grows `1`, shrinks `0`, holds `0`, peak `128`, final `128` | without hysteresis (`hold = 1`): grows `1`, shrinks `0` | H |
| TV-AKT03 | burst then idle: demand 900 for 5000 scalars then 3 | `k_cap = 1024`, `k_start = 64`, `hold = 4096` | grows `4`, shrinks `4`, holds `0`, peak `1024`, final `64` | without hysteresis (`hold = 1`): grows `4`, shrinks `4` | H |
| TV-AKT04 | steady low: demand 5 | `k_cap = 1024`, `k_start = 64`, `hold = 4096` | grows `0`, shrinks `0`, holds `0`, peak `64`, final `64` | without hysteresis (`hold = 1`): grows `0`, shrinks `0` | H |
| TV-AKT05 | burst, short dip below `shrink_lo`, burst: hysteresis holds the capacity | `k_cap = 1024`, `k_start = 64`, `hold = 4096` | grows `4`, shrinks `0`, holds `0`, peak `1024`, final `1024` | without hysteresis (`hold = 1`): grows `8`, shrinks `4` | H |

Capacity errors at the same byte (`(a|b)*a(a|b){K}`; live demand words from the exact counter set; forced `k_cap`):

| ID | Pattern | Input | Forced capacity | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-AKC01 | `(a\|b)*a(a|b){5000}` | random `a`/`b` text, seed `1`, 6000 characters | forced `k_cap = 8` words (`k_static = 79`) | `ERR_RE_MEMORY_BUDGET_EXCEEDED` at byte `513` (first byte whose live demand `9` exceeds `8`); identical on every machine | H |
| TV-AKC02 | `(a\|b)*a(a|b){5000}` | random `a`/`b` text, seed `1`, 6000 characters | forced `k_cap = 40` words (`k_static = 79`) | `ERR_RE_MEMORY_BUDGET_EXCEEDED` at byte `2561` (first byte whose live demand `41` exceeds `40`); identical on every machine | H |
| TV-AKC03 | `(a\|b)*a(a|b){5000}` | random `a`/`b` text, seed `1`, 6000 characters | forced `k_cap = 79` words (`k_static = 79`) | no error: peak demand `79 <= 79` | H |
| TV-AKC04 | `(a\|b)*a(a|b){5000}` | random `a`/`b` text, seed `2`, 6000 characters | forced `k_cap = 16` words (`k_static = 79`) | `ERR_RE_MEMORY_BUDGET_EXCEEDED` at byte `1025` (first byte whose live demand `17` exceeds `16`); identical on every machine | H |
| TV-AKC05 | `(a\|b)*a(a|b){1000}` | random `a`/`b` text, seed `3`, 6000 characters | forced `k_cap = 4` words (`k_static = 16`) | `ERR_RE_MEMORY_BUDGET_EXCEEDED` at byte `257` (first byte whose live demand `5` exceeds `4`); identical on every machine | H |
| TV-AKC06 | `(a\|b)*a(a|b){1000}` | random `a`/`b` text, seed `3`, 6000 characters | forced `k_cap = 16` words (`k_static = 16`) | no error: peak demand `16 <= 16` | H |
| TV-AKC07 | `(a\|b)*a(a|b){200}` | random `a`/`b` text, seed `4`, 6000 characters | forced `k_cap = 2` words (`k_static = 4`) | `ERR_RE_MEMORY_BUDGET_EXCEEDED` at byte `129` (first byte whose live demand `3` exceeds `2`); identical on every machine | H |
| TV-AKC08 | `(a\|b)*a(a|b){200}` | random `a`/`b` text, seed `4`, 6000 characters | forced `k_cap = 4` words (`k_static = 4`) | no error: peak demand `4 <= 4` | H |

Identical results for every forced `k_eff` (lane batches of the fork model of RGX-CDA-FLUSH-13):

| ID | Pattern | Haystack | Forced capacities | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-AKF01 | `a{1,40}b` | `aaaaaaaaaaaaaaaaaaaaaaaaaaaaaab` | forced capacity `k_eff` in `{1, 2, 3, 5, 7, 8, 64, 1024}` | identical result `[0,31)` for every capacity | PS |
| TV-AKF02 | `[ab]{2,50}ab` | `abababababababababababababababababababab` | forced capacity `k_eff` in `{1, 2, 3, 5, 7, 8, 64, 1024}` | identical result `[0,40)` for every capacity | PS |
| TV-AKF03 | `a{3,60}aa` | `aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa` | forced capacity `k_eff` in `{1, 2, 3, 5, 7, 8, 64, 1024}` | identical result `[0,50)` for every capacity | PS |
| TV-AKF04 | `[xy]{1,30}xy` | `xyxyxyxyxyxyxyxyxyxy` | forced capacity `k_eff` in `{1, 2, 3, 5, 7, 8, 64, 1024}` | identical result `[0,20)` for every capacity | PS |
| TV-AKF05 | `a{2,9}b` | `aab` | forced capacity `k_eff` in `{1, 2, 3, 5, 7, 8, 64, 1024}` | identical result `[0,3)` for every capacity | PS |

Monotonicity and portability:

| ID | Pattern | Grid | Property | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-AKM01 | `(a\|b)*a(a\|b){5000}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM02 | `(?:a\|ab\|abc){2000}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM03 | `((?:a\|aa){1,300}){1,300}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM04 | `a{100000}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM05 | `\b\w{5,100000}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM06 | `(a\|b)*a(a\|b){4194304}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM07 | `(a\|b)*a(a\|b){100000000}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM08 | `(?:a\|ab\|abc\|abcd){10000}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |
| TV-AKM09 | `x*a{1000}` | grid of memory, work budget and target size (`243` points) | `rho` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size` | PS |

| ID | Case | Detected hardware | Result | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-AKP01 | `(a\|b)*a(a|b){5000}`, default profile, `L = 1 GiB` | detected hardware `cores = 1`, SIMD `128` bit, free memory `1 GiB`, clock `0.1 s` | accept, `k_cap = 1/79`, `W = 112`, `rho = 1`: bit-identical to the other profiles | PS |
| TV-AKP02 | `(a\|b)*a(a|b){5000}`, default profile, `L = 1 GiB` | detected hardware `cores = 8`, SIMD `256` bit, free memory `8 GiB`, clock `7.5 s` | accept, `k_cap = 1/79`, `W = 112`, `rho = 1`: bit-identical to the other profiles | PS |
| TV-AKP03 | `(a\|b)*a(a|b){5000}`, default profile, `L = 1 GiB` | detected hardware `cores = 64`, SIMD `512` bit, free memory `64 GiB`, clock `999.0 s` | accept, `k_cap = 1/79`, `W = 112`, `rho = 1`: bit-identical to the other profiles | PS |

- **RGX-TST-33** (MUST) **Adaptive-k properties.** (a) identical results for every trajectory of `k_eff` between `1` and `k_cap` when no capacity error occurs (forced values included); (b) `rho` and `k_cap` non-decreasing in `memory_budget` and `work_budget_units`, non-increasing in `target_size`; (c) **portability:** the same declared parameters under different detected hardware (cores, SIMD width, free memory, clock) give bit-identical `k_static`, `k_cap`, acceptance, results and error offsets (RGX-AK-08); (d) no thrash: at most one grow or shrink per `ak_hold` scalars per state in steady state; (e) the capacity error is raised at the same byte on every machine.

### 10.16.13 Adaptive-spawn vectors (Section 7.19)

`H` = formulas of RGX-AS-04, 05, 07 (script); `PS` = the chunk-merge model of `.dmp/.oth/round3/tools/regex_clone_check.py` under random schedules.

Worked situations (`min_parallel_bytes = 4 MiB`, hard ceilings job 8, tenant 8, host 16; extra-clone shares from the weighted max-min rule):

| ID | Situation | Inputs | Terms | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-AS01 | tiny haystack (256 KiB) | `n = 262144`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 1073741824`, cores `16`, pressure `20`, fair extra `15` | `C_pay = 1`, `C_mem = 257`, `C_cpu = 14`, `C_fair = 16`, `C_hard = 8` | **`clone_cap = 1`** | H |
| TV-AS02 | 1 GiB haystack, 16-core host, 1 tenant | `n = 1073741824`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 4294967296`, cores `16`, pressure `20`, fair extra `15` | `C_pay = 154`, `C_mem = 257`, `C_cpu = 14`, `C_fair = 16`, `C_hard = 8` | **`clone_cap = 8`** | H |
| TV-AS03 | memory-starved host (headroom 10 MiB, clone state 16 MiB) | `n = 1073741824`, `w = 64`, `M_clone = 16777216`, headroom tenant/host `10485760 / 10485760`, cores `16`, pressure `20`, fair extra `15` | `C_pay = 123`, `C_mem = 1`, `C_cpu = 14`, `C_fair = 16`, `C_hard = 8` | **`clone_cap = 1`** | H |
| TV-AS04 | 64 tenants each asking for 8 extra clones, pool 16 (tenant 0 shown) | `n = 1073741824`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 4294967296`, cores `16`, pressure `20`, fair extra `1` | `C_pay = 154`, `C_mem = 257`, `C_cpu = 14`, `C_fair = 2`, `C_hard = 8` | **`clone_cap = 2`** | H |
| TV-AS05 | 64 tenants (tenant 63 shown) | `n = 1073741824`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 4294967296`, cores `16`, pressure `20`, fair extra `0` | `C_pay = 154`, `C_mem = 257`, `C_cpu = 14`, `C_fair = 1`, `C_hard = 8` | **`clone_cap = 1`** | H |
| TV-AS06 | high-priority job (priority 255) against 7 tenants at priority 0, pool 16 | `n = 1073741824`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 4294967296`, cores `16`, pressure `20`, fair extra `8` | `C_pay = 154`, `C_mem = 257`, `C_cpu = 14`, `C_fair = 9`, `C_hard = 8` | **`clone_cap = 8`** | H |
| TV-AS07 | same, one low-priority tenant | `n = 1073741824`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 4294967296`, cores `16`, pressure `20`, fair extra `2` | `C_pay = 154`, `C_mem = 257`, `C_cpu = 14`, `C_fair = 3`, `C_hard = 8` | **`clone_cap = 3`** | H |
| TV-AS08 | non-parallel-safe pattern (back-reference) | `n = 1073741824`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 4294967296`, cores `16`, pressure `20`, fair extra `15` | `C_pay = 1`, `C_mem = 257`, `C_cpu = 14`, `C_fair = 16`, `C_hard = 8` | **`clone_cap = 1`** | H |
| TV-AS09 | host under pressure (`os_pressure = 200`, 16 cores) | `n = 1073741824`, `w = 64`, `M_clone = 4194304`, headroom tenant/host `1073741824 / 4294967296`, cores `16`, pressure `200`, fair extra `15` | `C_pay = 154`, `C_mem = 257`, `C_cpu = 3`, `C_fair = 16`, `C_hard = 8` | **`clone_cap = 3`** | H |

Payoff boundary:

| ID | Case | Result | Src |
| :-- | :-- | :-: | :-: |
| TV-ASB01 | smallest `n` with `C_pay >= 2` (`w = 64`, `M_clone = 4 MiB`, `rho = 0.05`) | `n >= 2 * mu * (S + G) / ((1 - rho) * w) = 90543` bytes (before the input threshold `min_parallel_bytes = 4 MiB`) | H |
| TV-ASB02 | `n = 4194304`, `w = 64`, `M_clone = 4 MiB` | `C_pay = 10` | H |
| TV-ASB03 | `n = 16777216`, `w = 64`, `M_clone = 4 MiB` | `C_pay = 19` | H |
| TV-ASB04 | `n = 67108864`, `w = 64`, `M_clone = 4 MiB` | `C_pay = 39` | H |
| TV-ASB05 | `n = 268435456`, `w = 64`, `M_clone = 4 MiB` | `C_pay = 77` | H |
| TV-ASB06 | `n = 1073741824`, `w = 64`, `M_clone = 4 MiB` | `C_pay = 154` | H |
| TV-ASB07 | `n = 4294967296`, `w = 64`, `M_clone = 4 MiB` | `C_pay = 308` | H |
| TV-ASB08 | `n = 17179869184`, `w = 64`, `M_clone = 4 MiB` | `C_pay = 616` | H |
| TV-ASB09 | `n = 2^30`, `w = 64`, serial fraction `rho = 0.5` (observed repair ratio) | `C_pay = 112` (floor 0.02 not binding) | H |
| TV-ASB10 | `n = 2^30`, `w = 64`, clone state 1 GiB | `C_pay = 22` (spawn cost grows with `M_clone`) | H |

Fairness (weighted max-min, largest-remainder rounding, ties by id):

| ID | Case | Result | Src |
| :-- | :-- | :-- | :-: |
| TV-ASF01 | 3 tenants, equal weights, demands 2, 8, 20, pool 16 | shares (extra clones) `t0: 2, t1: 7, t2: 7`; total `16 <= 16` | H |
| TV-ASF02 | 3 tenants, priorities 0, 0, 255 (weights 1, 1, 8.97), demands 16 each, pool 16 | shares (extra clones) `t0: 2, t1: 1, t2: 13`; total `16 <= 16` | H |
| TV-ASF03 | recency discount: tenant 1 used 60 % of the clone-time (weight x 0.4), demands 8 each, pool 8 | shares (extra clones) `t0: 6, t1: 2`; total `8 <= 8` | H |
| TV-ASF04 | pool larger than total demand: pool 16, demands 3 and 4 | shares (extra clones) `t0: 3, t1: 4`; total `7 <= 16` | H |
| TV-ASF05 | 1000 tenants equal weight demand 8, pool 16: 16 tenants get 1 (ties by id) | shares (extra clones) `t0: 1, t1: 1, t2: 1, t3: 1, t4: 1, t5: 1 ...`; total `16 <= 16` | H |

Adversarial submission (bounds of RGX-AS-09):

| ID | Load | Bounds | Src |
| :-- | :-- | :-- | :-: |
| TV-ASD01 | `1000` jobs, `1` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 8` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.000 s`), clone memory `<= 128 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD02 | `1000` jobs, `100` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 16` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.031 s`), clone memory `<= 256 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD03 | `1000` jobs, `1000` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 16` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.031 s`), clone memory `<= 256 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD04 | `10000` jobs, `1` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 8` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.000 s`), clone memory `<= 128 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD05 | `10000` jobs, `100` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 16` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.031 s`), clone memory `<= 256 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD06 | `10000` jobs, `10000` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 16` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.031 s`), clone memory `<= 256 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD07 | `100000` jobs, `1` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 8` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.000 s`), clone memory `<= 128 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD08 | `100000` jobs, `100` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 16` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.031 s`), clone memory `<= 256 MiB`; jobs without a grant run on the coordinator alone | H |
| TV-ASD09 | `100000` jobs, `100000` tenants submitted at once, each job asks for 8 extra clones | peak extra clones `<= 16` (host ceiling), per tenant `<= 8`, spawn rate `<= 256 / s` (time to reach the peak `0.031 s`), clone memory `<= 256 MiB`; jobs without a grant run on the coordinator alone | H |

Hysteresis and memory-starved fallback:

| ID | Signal | With hysteresis | Without | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-ASH01 | cap alternates `8, 2` every tick | with hysteresis (`as_hold = 8`, `as_cooldown = 16`): spawns `29`, terminates `26`, suppressed `186` | without: spawns `200`, terminates `199` | H |
| TV-ASH02 | cap alternates `8, 4` every 3 ticks | with hysteresis (`as_hold = 8`, `as_cooldown = 16`): spawns `20`, terminates `18`, suppressed `208` | without: spawns `72`, terminates `70` | H |
| TV-ASH03 | cap steady 8 after one dip | with hysteresis (`as_hold = 8`, `as_cooldown = 16`): spawns `4`, terminates `1`, suppressed `15` | without: spawns `4`, terminates `1` | H |

| ID | Case | Property or result | Src |
| :-- | :-- | :-- | :-: |
| TV-ASM01 | grid of cores, `os_pressure`, memory headroom, input size (`374` points) | `C_cpu` non-increasing in pressure and non-decreasing in cores; `C_mem` non-decreasing in headroom; `C_pay` non-decreasing in `n`: more memory or cores never lowers the cap, higher pressure never raises it | PS |
| TV-ASM02 | memory-starved: headroom `10485760`, clone state `16777216` | `C_mem = 1`: the job runs on its coordinator alone, no error, no lost work | H |
| TV-ASM03 | memory-starved: headroom `0`, clone state `4194304` | `C_mem = 1`: the job runs on its coordinator alone, no error, no lost work | H |
| TV-ASM04 | memory-starved: headroom `3145728`, clone state `4194304` | `C_mem = 1`: the job runs on its coordinator alone, no error, no lost work | H |

Result identity for every spawn schedule (clone counts `1..8`, random chunk cuts, random truncation or loss of chunk traces):

| ID | Pattern | Schedules | Result | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-ASI01 | `a+b\|a` | random haystacks (<= 40 chars), clone counts `1..8` (`4 * clones` chunks), random cuts, random truncation or loss of chunk traces (degradation) | `960` schedules: identical to the single-clone iteration | PS |
| TV-ASI02 | `x*y\|x` | random haystacks (<= 40 chars), clone counts `1..8` (`4 * clones` chunks), random cuts, random truncation or loss of chunk traces (degradation) | `960` schedules: identical to the single-clone iteration | PS |
| TV-ASI03 | `(a\|b)*c\|a` | random haystacks (<= 40 chars), clone counts `1..8` (`4 * clones` chunks), random cuts, random truncation or loss of chunk traces (degradation) | `960` schedules: identical to the single-clone iteration | PS |
| TV-ASI04 | `abc\|bcd` | random haystacks (<= 40 chars), clone counts `1..8` (`4 * clones` chunks), random cuts, random truncation or loss of chunk traces (degradation) | `960` schedules: identical to the single-clone iteration | PS |
| TV-ASI05 | `x*` | random haystacks (<= 40 chars), clone counts `1..8` (`4 * clones` chunks), random cuts, random truncation or loss of chunk traces (degradation) | `960` schedules: identical to the single-clone iteration | PS |
| TV-ASI06 | `\b` | random haystacks (<= 40 chars), clone counts `1..8` (`4 * clones` chunks), random cuts, random truncation or loss of chunk traces (degradation) | `960` schedules: identical to the single-clone iteration | PS |

- **RGX-TST-34** (MUST) **Adaptive-spawn properties.** (a) results, error variants, error offsets and diagnostic order are identical for every spawn schedule, forced clone counts `1..N` and random grow, shrink and degradation schedules (RGX-AS-03); (b) `clone_cap` is non-decreasing in memory headroom, cores, pool size and `n`, non-increasing in `os_pressure` (RGX-AS-05); (c) under `J` jobs and `T` tenants submitted at once the peak extra clones, the spawn rate and the clone memory stay within the bounds of RGX-AS-09 for `J, T` up to `10^5`; (d) spawn denial never raises an error and never drops work; (e) hysteresis: at most one grow or shrink per `as_tick` per job; (f) measured inputs may differ between runs without changing results.

### 10.16.14 Adaptive work ceiling vectors (Section 7.20)

| ID | Case | Result | Src |
| :-- | :-- | :-- | :-: |
| TV-AW01 | pattern with `10000` leaf positions (`w_pat = 40018`) | tiny (`w_cap = 4096`): reject / Budgeted; default (`w_cap = 65536`): accept; large (`w_cap = 1048576`): accept; huge (`w_cap = 16777216`): accept | H |
| TV-AW02 | pattern with `20000` leaf positions (`w_pat = 80018`) | tiny (`w_cap = 4096`): reject / Budgeted; default (`w_cap = 65536`): reject / Budgeted; large (`w_cap = 1048576`): accept; huge (`w_cap = 16777216`): accept | H |
| TV-AW03 | pattern with `50000` leaf positions (`w_pat = 200018`) | tiny (`w_cap = 4096`): reject / Budgeted; default (`w_cap = 65536`): reject / Budgeted; large (`w_cap = 1048576`): accept; huge (`w_cap = 16777216`): accept | H |
| TV-AW04 | pattern with `100000` leaf positions (`w_pat = 400018`) | tiny (`w_cap = 4096`): reject / Budgeted; default (`w_cap = 65536`): reject / Budgeted; large (`w_cap = 1048576`): accept; huge (`w_cap = 16777216`): accept | H |
| TV-AW05 | `10000` leaf positions, fixed absolute `work_budget_units = 2^36`, declared target class 1 MiB | `w_cap = 2^36 / 1 MiB = 65536`: accept | H |
| TV-AW06 | `10000` leaf positions, fixed absolute `work_budget_units = 2^36`, declared target class 1 GiB | `w_cap = 2^36 / 1 GiB = 64`: reject (smaller class, same absolute budget accepts more) | H |
| TV-AW07 | `100000` leaf positions, fixed absolute `work_budget_units = 2^36`, declared target class 1 MiB | `w_cap = 2^36 / 1 MiB = 65536`: reject (smaller class, same absolute budget accepts more) | H |
| TV-AW08 | `100000` leaf positions, fixed absolute `work_budget_units = 2^36`, declared target class 1 GiB | `w_cap = 2^36 / 1 GiB = 64`: reject (smaller class, same absolute budget accepts more) | H |
| TV-AW09 | Budgeted mode, `w_pat = 400018 > w_cap = 65536`, haystack `L = 10000` | `search_work_budget = w_cap * (L + 1) + 4 * w_cap = 655687680`; the search stops with `ERR_RE_COST_BUDGET_EXCEEDED` when the logical work counter crosses it | H |
| TV-AW10 | Budgeted mode, `w_pat = 400018 > w_cap = 65536`, haystack `L = 1000000` | `search_work_budget = w_cap * (L + 1) + 4 * w_cap = 65536327680`; the search stops with `ERR_RE_COST_BUDGET_EXCEEDED` when the logical work counter crosses it | H |
| TV-AW11 | alias `max_work_per_byte = 4096`, `target_size = 2^30` | `work_budget_units = 4398046511104`, `w_cap = 4096` | H |
| TV-AW12 | alias `max_work_per_byte = 65536`, `target_size = 2^30` | `work_budget_units = 70368744177664`, `w_cap = 65536` | H |
| TV-AW13 | alias `max_work_per_byte = 1048576`, `target_size = 2^30` | `work_budget_units = 1125899906842624`, `w_cap = 1048576` | H |
| TV-AW14 | pure alternation of `1587` literals (exempt from `w_cap`, Aho-Corasick) | haystack `5000` characters: `654` matches, first `[6,12)` | P |
| TV-AW15 | pure alternation of `4348` literals (exempt from `w_cap`, Aho-Corasick) | haystack `8000` characters: `831` matches, first `[4,11)` | P |

- **RGX-TST-35** (MUST) **Work-ceiling properties.** (a) `w_cap` non-decreasing in `work_budget_units` and non-increasing in `target_size`; (b) acceptance computed from declared values only (portability test of RGX-TST-33(c)); (c) a `Budgeted` search raises `ERR_RE_COST_BUDGET_EXCEEDED` at the same logical work count on every machine; (d) pure literal alternations are accepted for every `w_cap`.

### 10.16.15 Look-ahead checkpointing vectors (Section 7.21)

`PS`: a reference NFA built from the CPython parse tree, the right-to-left reverse-state recurrence of RGX-LKA-01, checkpoints at block boundaries and block recomputation as in RGX-LKA-02, compared with CPython `(?=body)` at every position for every block size.

| ID | Look-ahead body | Haystack | Block sizes | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-LKA01 | look-ahead body `.*x` | `abxabcxx` (8 chars) | block sizes `bp = 1..10` (every size) | verdict vector identical to CPython `(?=.*x)` at every position (`10` block sizes) | PS |
| TV-LKA02 | look-ahead body `a*b` | `aaabaab` (7 chars) | block sizes `bp = 1..9` (every size) | verdict vector identical to CPython `(?=a*b)` at every position (`9` block sizes) | PS |
| TV-LKA03 | look-ahead body `(a\|b)*c` | `abcabab` (7 chars) | block sizes `bp = 1..9` (every size) | verdict vector identical to CPython `(?=(a\|b)*c)` at every position (`9` block sizes) | PS |
| TV-LKA04 | look-ahead body `[ab]+x` | `abxbbaax` (8 chars) | block sizes `bp = 1..10` (every size) | verdict vector identical to CPython `(?=[ab]+x)` at every position (`10` block sizes) | PS |
| TV-LKA05 | look-ahead body `x.*y` | `xaybxxy` (7 chars) | block sizes `bp = 1..9` (every size) | verdict vector identical to CPython `(?=x.*y)` at every position (`9` block sizes) | PS |
| TV-LKA06 | look-ahead body `(?:ab)*c` | `ababcabc` (8 chars) | block sizes `bp = 1..10` (every size) | verdict vector identical to CPython `(?=(?:ab)*c)` at every position (`10` block sizes) | PS |
| TV-LKA07 | look-ahead body `.*x.*y` | `xaybxx` (6 chars) | block sizes `bp = 1..8` (every size) | verdict vector identical to CPython `(?=.*x.*y)` at every position (`8` block sizes) | PS |
| TV-LKA08 | look-ahead body `[^x]*x` | `aabxcc` (6 chars) | block sizes `bp = 1..8` (every size) | verdict vector identical to CPython `(?=[^x]*x)` at every position (`8` block sizes) | PS |

| ID | Parameters | Result | Comparison | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-LKB01 | `L = 1048576`, `|A| = 8` states, `m_mat = 1` | `bp = 2944`, blocks `357`, checkpoint bits `2856`, block bits `2944`, total `5800` bits = `725` bytes | plain vector `L / 8 = 131072` bytes; ratio `0.005531`; time `<= 2 * L * W_A` | H |
| TV-LKB02 | `L = 1048576`, `|A| = 64` states, `m_mat = 1` | `bp = 8192`, blocks `129`, checkpoint bits `8256`, block bits `8192`, total `16448` bits = `2056` bytes | plain vector `L / 8 = 131072` bytes; ratio `0.015686`; time `<= 2 * L * W_A` | H |
| TV-LKB03 | `L = 67108864`, `|A| = 8` states, `m_mat = 1` | `bp = 23232`, blocks `2889`, checkpoint bits `23112`, block bits `23232`, total `46344` bits = `5793` bytes | plain vector `L / 8 = 8388608` bytes; ratio `0.000691`; time `<= 2 * L * W_A` | H |
| TV-LKB04 | `L = 67108864`, `|A| = 64` states, `m_mat = 1` | `bp = 65536`, blocks `1025`, checkpoint bits `65600`, block bits `65536`, total `131136` bits = `16392` bytes | plain vector `L / 8 = 8388608` bytes; ratio `0.001954`; time `<= 2 * L * W_A` | H |
| TV-LKB05 | `L = 1073741824`, `|A| = 8` states, `m_mat = 1` | `bp = 92736`, blocks `11579`, checkpoint bits `92632`, block bits `92736`, total `185368` bits = `23171` bytes | plain vector `L / 8 = 134217728` bytes; ratio `0.000173`; time `<= 2 * L * W_A` | H |
| TV-LKB06 | `L = 1073741824`, `|A| = 64` states, `m_mat = 1` | `bp = 262144`, blocks `4097`, checkpoint bits `262208`, block bits `262144`, total `524352` bits = `65544` bytes | plain vector `L / 8 = 134217728` bytes; ratio `0.000488`; time `<= 2 * L * W_A` | H |
| TV-LKB07 | `L = 17179869184`, `|A| = 8` states, `m_mat = 1` | `bp = 370752`, blocks `46338`, checkpoint bits `370704`, block bits `370752`, total `741456` bits = `92682` bytes | plain vector `L / 8 = 2147483648` bytes; ratio `0.000043`; time `<= 2 * L * W_A` | H |
| TV-LKB08 | `L = 17179869184`, `|A| = 64` states, `m_mat = 1` | `bp = 1048576`, blocks `16385`, checkpoint bits `1048640`, block bits `1048576`, total `2097216` bits = `262152` bytes | plain vector `L / 8 = 2147483648` bytes; ratio `0.000122`; time `<= 2 * L * W_A` | H |

| ID | Case | Result | Src |
| :-- | :-- | :-- | :-: |
| TV-LKB09 | `r = 1` unbounded look-aheads with `|A_i| = 8` each, `L = 2^30` | shared `bp = sqrt(L * sum|A_i| / r) = 92681`, stored bits `2 * sqrt(r * L * sum|A_i|) = 185363` (`22` KiB) | H |
| TV-LKB10 | `r = 2` unbounded look-aheads with `|A_i| = 8` each, `L = 2^30` | shared `bp = sqrt(L * sum|A_i| / r) = 92681`, stored bits `2 * sqrt(r * L * sum|A_i|) = 370727` (`45` KiB) | H |
| TV-LKB11 | `r = 4` unbounded look-aheads with `|A_i| = 16` each, `L = 2^30` | shared `bp = sqrt(L * sum|A_i| / r) = 131072`, stored bits `2 * sqrt(r * L * sum|A_i|) = 1048576` (`128` KiB) | H |
| TV-LKB12 | `r = 8` unbounded look-aheads with `|A_i| = 16` each, `L = 2^30` | shared `bp = sqrt(L * sum|A_i| / r) = 131072`, stored bits `2 * sqrt(r * L * sum|A_i|) = 2097152` (`256` KiB) | H |
| TV-LKB13 | prefetch `m_mat = 1`, `L = 2^30`, `|A| = 8` | `bp = 92681`, stored bits `185363` | H |
| TV-LKB14 | prefetch `m_mat = 2`, `L = 2^30`, `|A| = 8` | `bp = 65536`, stored bits `262144` | H |

| ID | Pattern | Haystack | Result | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-LKC01 | `(?=.*x)a` | `aaxbab` | `iter:` [0,1) [1,2); identical for every `bp`, `m_mat in {1, 2}` and cancel point (the lane falls back to sub-runs) | P |
| TV-LKC02 | `a(?!.*x)` | `axaab` | `iter:` [2,3) [3,4); identical for every `bp`, `m_mat in {1, 2}` and cancel point (the lane falls back to sub-runs) | P |
| TV-LKC03 | `(?=.*x.*y)\w` | `axbyc` | `iter:` [0,1) [1,2); identical for every `bp`, `m_mat in {1, 2}` and cancel point (the lane falls back to sub-runs) | P |
| TV-LKC04 | `(?!.*b)a` | `aaabaa` | `iter:` [4,5) [5,6); identical for every `bp`, `m_mat in {1, 2}` and cancel point (the lane falls back to sub-runs) | P |
| TV-LKC05 | `(?=[ab]+x)\w` | `abxbbx` | `iter:` [0,1) [1,2) [3,4) [4,5); identical for every `bp`, `m_mat in {1, 2}` and cancel point (the lane falls back to sub-runs) | P |
| TV-LKC06 | `(?=.*x)a` over `"a" * 10^6 + "x"` (no cancel) | `matches = 10^6`; stored bits `~ 2 * sqrt(L * |A|)` instead of `L` | H |
| TV-LKC07 | same, lane cancelled at block 3 | checkpoints, blocks flushed; sub-runs under the job budget finish the search; same result | H |
| TV-LKC08 | look-ahead that does not fit `memory_budget` | evaluated by sub-runs (RGX-RMM-08) under the job budget; same result or the deterministic budget error | H |

- **RGX-TST-36** (MUST) **Look-ahead properties.** (a) results identical for every block size `bp`, `m_mat in {1, 2}` and cancel point; (b) stored bits `<= 2 * sqrt(m_mat * r * L * sum|A_i|)` and time `<= 2 * L * W_A`; (c) the lane never reads a block of a previous generation.

### 10.16.16 Stream window lane vectors (Section 7.22)

`PS`: the window model of the script (windows defined by stream positions, finality by the absence of any extension of length at most 2 that changes the result, advance rule, doubling) compared with the one-shot iteration and with CPython.

| ID | Pattern | Stream | Window | Chunkings | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-- | :-: |
| TV-SWL01 | `a+b\|a` | `aaaaaaaaba...` (90 chars) | `Wn = 8`; `25` random chunkings | `12` matches identical to the one-shot iteration; windows `8`, doublings `1` | PS |
| TV-SWL02 | `a+b\|a` | `aaaaaaaaba...` (90 chars) | `Wn = 16`; `25` random chunkings | `12` matches identical to the one-shot iteration; windows `7`, doublings `0` | PS |
| TV-SWL03 | `a+b\|a` | `aaaaaaaaba...` (90 chars) | `Wn = 32`; `25` random chunkings | `12` matches identical to the one-shot iteration; windows `4`, doublings `0` | PS |
| TV-SWL04 | `a+b\|a` | `aaaaaaaaba...` (90 chars) | `Wn = 64`; `25` random chunkings | `12` matches identical to the one-shot iteration; windows `2`, doublings `0` | PS |
| TV-SWL05 | `x*y\|x` | `xxxxxxyxxx...` (75 chars) | `Wn = 8`; `25` random chunkings | `42` matches identical to the one-shot iteration; windows `8`, doublings `1` | PS |
| TV-SWL06 | `x*y\|x` | `xxxxxxyxxx...` (75 chars) | `Wn = 16`; `25` random chunkings | `42` matches identical to the one-shot iteration; windows `7`, doublings `0` | PS |
| TV-SWL07 | `x*y\|x` | `xxxxxxyxxx...` (75 chars) | `Wn = 32`; `25` random chunkings | `42` matches identical to the one-shot iteration; windows `3`, doublings `0` | PS |
| TV-SWL08 | `x*y\|x` | `xxxxxxyxxx...` (75 chars) | `Wn = 64`; `25` random chunkings | `42` matches identical to the one-shot iteration; windows `2`, doublings `0` | PS |
| TV-SWL09 | `(a\|b)*c\|a` | `ababababca...` (90 chars) | `Wn = 8`; `25` random chunkings | `6` matches identical to the one-shot iteration; windows `6`, doublings `2` | PS |
| TV-SWL10 | `(a\|b)*c\|a` | `ababababca...` (90 chars) | `Wn = 16`; `25` random chunkings | `6` matches identical to the one-shot iteration; windows `5`, doublings `1` | PS |
| TV-SWL11 | `(a\|b)*c\|a` | `ababababca...` (90 chars) | `Wn = 32`; `25` random chunkings | `6` matches identical to the one-shot iteration; windows `3`, doublings `0` | PS |
| TV-SWL12 | `(a\|b)*c\|a` | `ababababca...` (90 chars) | `Wn = 64`; `25` random chunkings | `6` matches identical to the one-shot iteration; windows `2`, doublings `0` | PS |
| TV-SWL13 | `[a-z]+@\|[a-z]` | `abcdefgh@a...` (74 chars) | `Wn = 8`; `25` random chunkings | `39` matches identical to the one-shot iteration; windows `7`, doublings `1` | PS |
| TV-SWL14 | `[a-z]+@\|[a-z]` | `abcdefgh@a...` (74 chars) | `Wn = 16`; `25` random chunkings | `39` matches identical to the one-shot iteration; windows `6`, doublings `0` | PS |
| TV-SWL15 | `[a-z]+@\|[a-z]` | `abcdefgh@a...` (74 chars) | `Wn = 32`; `25` random chunkings | `39` matches identical to the one-shot iteration; windows `3`, doublings `0` | PS |
| TV-SWL16 | `[a-z]+@\|[a-z]` | `abcdefgh@a...` (74 chars) | `Wn = 64`; `25` random chunkings | `39` matches identical to the one-shot iteration; windows `2`, doublings `0` | PS |
| TV-SWL17 | `a*b\|a` | `aaaaaaaaaa...` (76 chars) | `Wn = 8`; `25` random chunkings | `8` matches identical to the one-shot iteration; windows `6`, doublings `2` | PS |
| TV-SWL18 | `a*b\|a` | `aaaaaaaaaa...` (76 chars) | `Wn = 16`; `25` random chunkings | `8` matches identical to the one-shot iteration; windows `5`, doublings `1` | PS |
| TV-SWL19 | `a*b\|a` | `aaaaaaaaaa...` (76 chars) | `Wn = 32`; `25` random chunkings | `8` matches identical to the one-shot iteration; windows `4`, doublings `0` | PS |
| TV-SWL20 | `a*b\|a` | `aaaaaaaaaa...` (76 chars) | `Wn = 64`; `25` random chunkings | `8` matches identical to the one-shot iteration; windows `2`, doublings `0` | PS |

| ID | Pattern | Stream | Window | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-SWLL01 | `a+b\|a` | `aaaaaaaaaa...` (2320 chars) | `Wn = 256`, windows `10`, doublings `0` | `find_all`: `60` matches, first `[0,38)`, last `[2319,2320)`, identical to CPython | PS |
| TV-SWLL02 | `x*y\|x` | `xxxxxxxxxx...` (2280 chars) | `Wn = 256`, windows `10`, doublings `0` | `find_all`: `1040` matches, first `[0,31)`, last `[2278,2279)`, identical to CPython | PS |
| TV-SWLL03 | `(a\|b)*c\|a` | `ababababab...` (2240 chars) | `Wn = 256`, windows `10`, doublings `0` | `find_all`: `55` matches, first `[0,41)`, last `[2239,2240)`, identical to CPython | PS |

| ID | Case | Parameters | Result | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-SWLA01 | overshoot ratio `0.6` for 12 windows | `max_match_len = 65536`, `Wn0 = 262144`, `memory_budget / 4 = 4 MiB`, `swl_hold = 4` | final `Wn = 2097152`; events double at window 4 -> 524288, double at window 8 -> 1048576, double at window 12 -> 2097152 | H |
| TV-SWLA02 | ratio `0.05` for 12 windows | `max_match_len = 65536`, `Wn0 = 262144`, `memory_budget / 4 = 4 MiB`, `swl_hold = 4` | final `Wn = 131072`; events halve at window 4 -> 131072 | H |
| TV-SWLA03 | ratio alternating `0.6, 0.05` (hysteresis: no change) | `max_match_len = 65536`, `Wn0 = 262144`, `memory_budget / 4 = 4 MiB`, `swl_hold = 4` | final `Wn = 262144`; events none | H |
| TV-SWLA04 | ratio `0.3` (dead band) | `max_match_len = 65536`, `Wn0 = 262144`, `memory_budget / 4 = 4 MiB`, `swl_hold = 4` | final `Wn = 262144`; events none | H |
| TV-SWLA05 | ratio `0.6` for 40 windows (growth stops at `memory_budget / 4`) | `max_match_len = 65536`, `Wn0 = 262144`, `memory_budget / 4 = 4 MiB`, `swl_hold = 4` | final `Wn = 4194304`; events double at window 4 -> 524288, double at window 8 -> 1048576, double at window 12 -> 2097152, double at window 16 -> 4194304 | H |
| TV-SWLA06 | advance rule: window `Wn = 1024`, unresolved region 700 bytes | slide advances `1024 - 700 = 324 < Wn / 2 = 512`: the lane doubles the window (RGX-SWL-04) | H |
| TV-SWLA07 | advance rule: unresolved region 100 bytes | slide advances `924 >= 512`: no change | H |
| TV-SWLA08 | cost: `consumed = 10^9`, `Wn = 262144`, `W = 100` | total `<= 4 * consumed * W + 2 * Wn * W = 400052428800` word operations | H |

| ID | Program | Route | Src |
| :-- | :-- | :-- | :-: |
| TV-SWLA09 | stream program `(a{3})+b\|a (counted)` | no window lane: budgeted route `rescan <= 4 * consumed + 4096`, else `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-SWLA10 | stream program `(a)\1+\|a (RM)` | no window lane: budgeted route `rescan <= 4 * consumed + 4096`, else `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-SWLA11 | stream program `\Ga+\|a` | no window lane: budgeted route `rescan <= 4 * consumed + 4096`, else `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-SWLA12 | stream program `\X+a\|\X` | no window lane: budgeted route `rescan <= 4 * consumed + 4096`, else `ERR_RE_COST_BUDGET_EXCEEDED` | H |
| TV-SWLA13 | stream program `a+b\|a with companion_lane = false` | no window lane: budgeted route `rescan <= 4 * consumed + 4096`, else `ERR_RE_COST_BUDGET_EXCEEDED` | H |

- **RGX-TST-37** (MUST) **Stream window properties.** (a) the same stream bytes split into any chunks give identical matches, errors and diagnostics (windows are defined by stream positions); (b) results equal the one-shot iteration for every window size; (c) total work `<= 4 * consumed * W + 2 * Wn * W`; (d) the window size trajectory depends only on declared values and logical counters.

### 10.16.17 FROZEN lane vectors (Section 7.23)

`H` = the classifier and the cost model of `.dmp/.oth/round3/tools/gen_frz_vectors.py` (every row asserts the expected outcome); `PS` = the backtracking VM simulator of the script (macro `RUN` instruction, choice-point stack, failed-state memo, run cache, recurrent cache) compared with CPython 3.14.4 and with a naive backtracker; **step numbers are simulator numbers, not measurements of an implementation**; the script hashes with BLAKE2b-128 where the engine specifies BLAKE3-128.

Classification (frozen / not frozen, with the negative exponential examples):

| ID | Pattern | Class | Reason | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-FZ01 | `(a\|b)*a(a\|b){5000}` | FROZEN | catalog shape `f5c12ede`, `W = 30`, `beta = 8`, `gamma * beta = 16 <= W` | H |
| TV-FZ02 | `(a\|b)*a(a\|b){100000}` | FROZEN | catalog shape `f5c12ede`, `W = 30`, `beta = 8`, `gamma * beta = 16 <= W` | H |
| TV-FZ03 | `key=[a-z]*:\d{5000}` | FROZEN | catalog shape `32a50188`, `W = 46`, `beta = 11`, `gamma * beta = 22 <= W` | H |
| TV-FZ04 | `\b\w{5,100000}\b` | FROZEN | catalog shape `cdbd0bd0`, `W = 1583`, `beta = 5`, `gamma * beta = 10 <= W` | H |
| TV-FZ05 | `id=\w{5000}!` | FROZEN | catalog shape `21dc7421`, `W = 37`, `beta = 9`, `gamma * beta = 18 <= W` | H |
| TV-FZ06 | `(a\|b)*a(a\|b){200}` | not frozen | not in catalog v1 or cost model refuses (`W = 30`, `beta = 8`, signature `986af0a3`) | H |
| TV-FZ07 | `a{100000}` | not frozen | not in catalog v1 or cost model refuses (`W = 21`, `beta = 5`, signature `71369b4b`) | H |
| TV-FZ08 | `(a+)+$` | not frozen | F1 nested unbounded loops; F2 loop body is not an unambiguous code | H |
| TV-FZ09 | `(a\|aa)+$` | not frozen | F2 loop body is not an unambiguous code | H |
| TV-FZ10 | `(a\|a?)+$` | not frozen | F2 loop body is not an unambiguous code; F4 overlapping alternation inside a loop | H |
| TV-FZ11 | `(x+x+)+y` | not frozen | F1 nested unbounded loops; F2 loop body is not an unambiguous code; F3 consecutive overlapping loops | H |
| TV-FZ12 | `(a*)*b` | not frozen | F1 nested unbounded loops; F2 loop body is not an unambiguous code | H |
| TV-FZ13 | `(.*a){20}` | not frozen | F5 counted multi-token body | H |
| TV-FZ14 | `([a-z]+)*[0-9]` | not frozen | F1 nested unbounded loops; F2 loop body is not an unambiguous code | H |
| TV-FZ15 | `^(([a-z])+.)+[A-Z]([a-z])+$` | not frozen | F1 nested unbounded loops; F2 loop body is not an unambiguous code | H |
| TV-FZ16 | `(a\|ab)*c` | not frozen | F2 loop body is not an unambiguous code | H |
| TV-FZ17 | `a*a*b` | not frozen | F3 consecutive overlapping loops | H |
| TV-FZ18 | `\w+\d+x` | not frozen | F3 consecutive overlapping loops | H |
| TV-FZ19 | `(?:a\|ab\|abc){2000}` | not frozen | F5 counted multi-token body | H |
| TV-FZ20 | `((?:a\|aa){1,300}){1,300}` | not frozen | F5 counted multi-token body | H |
| TV-FZ21 | `(?:a?){30}a{30}` | not frozen | F5 counted multi-token body | H |
| TV-FZ22 | `(\w+)\s\1` | not frozen | F7 back-reference group unbounded | H |
| TV-FZ23 | `a+b\|a` | not frozen | not in catalog v1 or cost model refuses (`W = 29`, `beta = 14`, signature `a53b4c8d`) | H |
| TV-FZ24 | `x*y\|x` | not frozen | not in catalog v1 or cost model refuses (`W = 29`, `beta = 14`, signature `82764129`) | H |
| TV-FZ25 | `\d{4}-\d{2}` | not frozen | not in catalog v1 or cost model refuses (`W = 30`, `beta = 7`, signature `fd144a6d`) | H |
| TV-FZ26 | `foo(?:a+b\|a)` | not frozen | not in catalog v1 or cost model refuses (`W = 41`, `beta = 20`, signature `3aaa632e`) | H |
| TV-FZ27 | `[ab]+x` | not frozen | not in catalog v1 or cost model refuses (`W = 25`, `beta = 6`, signature `c2a37373`) | H |
| TV-FZ28 | `(?:ab)+c` | not frozen | not in catalog v1 or cost model refuses (`W = 29`, `beta = 7`, signature `820ec606`) | H |
| TV-FZ29 | `(a\|b)\1` | not frozen | F7 back-reference group unbounded | H |
| TV-FZ30 | `a*b+c*` | not frozen | not in catalog v1 or cost model refuses (`W = 31`, `beta = 7`, signature `0e275744`) | H |

Shape signatures (RGX-FRZ-06):

| ID | Pattern | Pattern | Signatures | Relation | Src |
| :-- | :-- | :-- | :-- | :-- | :-: |
| TV-FZ31 | `(a\|b)*a(a\|b){5000}` | `(x\|y)*x(x\|y){7000}` | signatures `f5c12ede` / `f5c12ede` | same shape | H |
| TV-FZ32 | `(a\|b)*a(a\|b){5000}` | `(a\|b)*a(a\|b){100000}` | signatures `f5c12ede` / `f5c12ede` | same shape | H |
| TV-FZ33 | `(a\|b)*a(a\|b){5000}` | `(a\|b)*a(a\|b){200}` | signatures `f5c12ede` / `986af0a3` | different shape | H |
| TV-FZ34 | `key=[a-z]*:\d{5000}` | `xyz=[a-z]*#\d{9000}` | signatures `32a50188` / `32a50188` | same shape | H |
| TV-FZ35 | `key=[a-z]*:\d{5000}` | `key=[a-z]*:\d{50}` | signatures `32a50188` / `6061623f` | different shape | H |
| TV-FZ36 | `\b\w{5,100000}\b` | `\b\w{9,50000}\b` | signatures `cdbd0bd0` / `cdbd0bd0` | same shape | H |
| TV-FZ37 | `\b\w{5,100000}\b` | `\b\d{5,100000}\b` | signatures `cdbd0bd0` / `cdbd0bd0` | same shape | H |
| TV-FZ38 | `(a\|b)*a(a\|b){5000}` | `(a\|b)*b(a\|b){5000}` | signatures `f5c12ede` / `f5c12ede` | same shape | H |

BT lane, naive backtracker and CPython agree (RGX-FRZ-08):

| ID | Pattern | Inputs | Result | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-FZE01 | `(a\|b)*c` | `250` random inputs over `abc` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE02 | `a+b+c` | `250` random inputs over `abcx` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE03 | `x*y` | `250` random inputs over `xyz` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE04 | `[ab]*a[ab]{3}` | `250` random inputs over `ab` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE05 | `(a\|b)*a(a\|b){4}` | `250` random inputs over `ab` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE06 | `a[ab]{2,5}b` | `250` random inputs over `ab` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE07 | `\b\w{3,6}\b` | `250` random inputs over `ab c` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE08 | `(?:ab)+c` | `250` random inputs over `abc` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE09 | `a+b\|a` | `250` random inputs over `ab` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE10 | `x*y\|x` | `250` random inputs over `xy` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE11 | `a*?b` | `250` random inputs over `ab` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE12 | `[^a]*a` | `250` random inputs over `ab` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE13 | `\d+\.\d*` | `250` random inputs over `1.a` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |
| TV-FZE14 | `(foo\|bar)+x` | `250` random inputs over `fobarx ` (<= 30 chars) | BT lane (macro + memo) = naive backtracker = CPython `re` (`finditer`) on every input | PS |

Cost: BT lane versus CDA on the BOMB-12 family and the effect of the memo; negative examples:

| ID | Case | BT lane | CDA / comparison | Note | Basis | Src |
| :-- | :-- | :-- | :-- | :-- | :-- | :-: |
| TV-FZC01 | `(a\|b)*a(a\|b){20}` over `L = 10000` random `a`/`b` (match `[0,10000)`) | BT lane `10073` logical steps (`1.01` per byte) | CDA `W = 34`, `(L + 1) * W = 340034` word operations | ratio `33.8` | simulator numbers | PS |
| TV-FZC02 | `(a\|b)*a(a\|b){200}` over `L = 10000` random `a`/`b` (match `[0,10000)`) | BT lane `10700` logical steps (`1.07` per byte) | CDA `W = 37`, `(L + 1) * W = 370037` word operations | ratio `34.6` | simulator numbers | PS |
| TV-FZC03 | `(a\|b)*a(a\|b){2000}` over `L = 10000` random `a`/`b` (match `[0,10000)`) | BT lane `17003` logical steps (`1.70` per byte) | CDA `W = 65`, `(L + 1) * W = 650065` word operations | ratio `38.2` | simulator numbers | PS |
| TV-FZC04 | `(a\|b)*a(a\|b){5000}` over `L = 10000` random `a`/`b` (match `[0,9999)`) | BT lane `27500` logical steps (`2.75` per byte) | CDA `W = 112`, `(L + 1) * W = 1120112` word operations | ratio `40.7` | simulator numbers | PS |
| TV-FZC05 | `(a\|b)*c` over `"a" * 500` (no `c`: every start fails) | with the failed-state memo `2003` steps (`4.01` per byte), without memo `252503` steps (`505.0` per byte, quadratic) | same result: no match | simulator numbers | PS |
| TV-FZC06 | `(a\|b)*c` over `"a" * 3000` (no `c`: every start fails) | with the failed-state memo `12003` steps (`4.00` per byte), without memo `9015003` steps (`3005.0` per byte, quadratic) | same result: no match | simulator numbers | PS |
| TV-FZC07 | negative example `(a+)+$` over `12` characters, naive backtracker | `85799` steps | not frozen (RGX-FRZ-03): exponential growth, the classifier never routes it | simulator numbers | H |
| TV-FZC08 | negative example `(a+)+$` over `16` characters, naive backtracker | `1375941` steps | not frozen (RGX-FRZ-03): exponential growth, the classifier never routes it | simulator numbers | H |
| TV-FZC09 | negative example `(a\|aa)+$` over `16` characters, naive backtracker | `99171` steps | not frozen (RGX-FRZ-03): exponential growth, the classifier never routes it | simulator numbers | H |
| TV-FZC10 | negative example `(x+x+)+y` over `14` characters, naive backtracker | `261534` steps | not frozen (RGX-FRZ-03): exponential growth, the classifier never routes it | simulator numbers | H |

Bail-out (deterministic logical step):

| ID | Case | Result | Note | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-FZB01 | `(a\|b)*c` over `"a" * 3000` (no `c`), memo + run cache on | `12003` logical steps `<= bt_budget = 96064`: no bail-out | `beta = 8`, `bt_budget = ceil(4 * beta * (L + 1)) + 4 * beta` | PS |
| TV-FZB02 | same, failed-state memo **disabled** (eviction model) | `bt_steps` crosses `bt_budget = 96064` at logical step `96065`: **deterministic bail-out**, the CDA runs the search from scratch (result `None`, same as CPython) | total cost `<= bt_budget + C_cda` | PS |
| TV-FZB03 | same, `bt_memo_cap = 0` (cleared by generation when full, clears `1`) | completes in `12003` steps, result `None` | cap affects steps only, never results | PS |
| TV-FZB04 | same, `bt_memo_cap = 1` (cleared by generation when full, clears `0`) | completes in `12003` steps, result `None` | cap affects steps only, never results | PS |
| TV-FZB05 | same, `bt_memo_cap = 64` (cleared by generation when full, clears `0`) | completes in `12003` steps, result `None` | cap affects steps only, never results | PS |
| TV-FZB06 | `(a\|b)*c` over `"a" * 3000`, `bt_budget = 100` (forced tiny) | bail-out at logical step `101` (the first step above the budget); identical on every machine | CDA from scratch | PS |
| TV-FZB07 | `(a\|b)*c` over `"a" * 3000`, `bt_budget = 1000` | bail-out at logical step `1001` (the first step above the budget); identical on every machine | CDA from scratch | PS |

Recurrent memory (persistent cache across target strings):

| ID | Case | Result | Note | Src |
| :-- | :-- | :-- | :-- | :-: |
| TV-FZR01 | first target string (`720` characters, repeated 120-character block) | logical steps `27240`, executed `4800`, cache hits `561` | `bt_steps = 27240`, `bt_steps_saved = 22440` | PS |
| TV-FZR02 | second target string with the same repeated content | logical steps `27240` (identical to a cold run: `27240`), executed `0` (cold: `4800`), hits `681` | cache saves executed steps only; results identical | PS |
| TV-FZR03 | `rm_cache_cap = 50` entries, first target string | executed `27240`, hits `0`, evictions `631` (deterministic: least `last_used`, ties by key) | results identical | PS |
| TV-FZR04 | same run repeated in a second cache object | identical `(executed, hits, evictions) = (27240, 0, 631)`: eviction is a function of the logical clock | deterministic | PS |
| TV-FZR05 | program recompiled with `catalog_version = 2` (or changed limits) | new cache, executed `4800`, hits from the old entries `0` (key includes `program_hash`, `limits_hash`, `catalog_version`) | invalidation | PS |
| TV-FZR06 | tenant B searches the same text after tenant A warmed its cache | tenant B executed `4800` = cold run `4800`, hits from tenant A `0`: no cross-tenant sharing | isolation | PS |
| TV-FZR07 | `rm_cache = PerCall`: volatile memory only, nothing persists | second search executes `4800` = first `4800` steps (hits only within one search) | side-channel option | PS |
| TV-FZR08 | digest facts (`l > 64`): `Q = 2^40` lookups, `N = 2^20` live entries, 128-bit keyed digest | collision probability `<= Q * N / 2^128 = 2^-68` per program lifetime; plus first/last 16-byte check; facts with `l <= 64` store the exact bytes (no collision) | H |
| TV-FZR09 | digest facts (`l > 64`): `Q = 2^50` lookups, `N = 2^20` live entries, 128-bit keyed digest | collision probability `<= Q * N / 2^128 = 2^-58` per program lifetime; plus first/last 16-byte check; facts with `l <= 64` store the exact bytes (no collision) | H |
| TV-FZR10 | digest facts (`l > 64`): `Q = 2^30` lookups, `N = 2^16` live entries, 128-bit keyed digest | collision probability `<= Q * N / 2^128 = 2^-82` per program lifetime; plus first/last 16-byte check; facts with `l <= 64` store the exact bytes (no collision) | H |
| TV-FZR11 | `[ab]{40}` `find_all` on both strings | `18` and `18` matches, identical to CPython `re` and independent of cache state | P |

- **RGX-TST-38** (MUST) **FROZEN properties.** (a) **soundness:** no pattern of the negative list of RGX-FRZ-03 (and no generated pattern with a nested or overlapping unbounded loop, an ambiguous loop body or a counted multi-token alternation) is ever classified FROZEN; (b) **equivalence:** BT lane = CDA = PikeVM oracle = CPython `re` (where semantics coincide) on random inputs, for every frozen pattern, with the memo on, off and at every capacity, with the recurrent cache cold, warm, evicted and invalidated; (c) **cost:** logical steps `<= bt_budget`, bail-out at the same logical step on every machine, total cost `<= bt_budget + C_cda`; (d) **cache:** state never changes a result or error; `bt_steps` (logical) is independent of the cache, `bt_steps_saved` is not; no cross-tenant hit; (e) **catalog:** a program keeps its routing until recompiled; a serialised program of a newer catalog version is `ERR_RGX_CATALOG_VERSION`; every catalog entry passes (a)-(c) offline.




### 10.16.18 Frozen-set vectors with online learning (Section 7.24)

Tags: `PS` = CPython 3.14.4 plus the simulations of `.dmp/.oth/round3/tools/gen_lrn_vectors.py`; `H` = computed from the rules by that script (fragment hashes use BLAKE2b-128 and SHA-256 in the script, the engine specifies BLAKE3-128 and SHA-256; the hash **values** are therefore script values, the **equalities and outcomes** are normative). `93` vectors.

Seed-set routing and fragment hashes (routing needs a fragment hit **and** the whole-program classifier **and** the cost model of RGX-FRZ-04):

| ID | Pattern | Fragment hashes (L0, 8 hex) | Route | Reason | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-LS01 | `(a\|b)*a(a\|b){5000}` | `f5c12ede` | BT | fragment f5c12ede | H |
| TV-LS02 | `key=[a-z]*:\d{5000}` | `838d1724` | BT | fragment 838d1724 | H |
| TV-LS03 | `\b\w{5,100000}\b` | `4f8c48e9` | BT | fragment 4f8c48e9 | H |
| TV-LS04 | `id=\w{5000}!` | `d2d0f2fc` | BT | fragment d2d0f2fc | H |
| TV-LS05 | `(x\|y)*x(x\|y){9000}` | `f5c12ede` | BT | fragment f5c12ede | H |
| TV-LS06 | `tag=[0-9]*#[a-f]{5000}` | `838d1724` | BT | fragment 838d1724 | H |
| TV-LS07 | `(0\|1)*1(0\|1){4500}` | `f5c12ede` | BT | fragment f5c12ede | H |
| TV-LS08 | `id=\d{6000}!` | `95701430` | CDA | no fragment in the set | H |
| TV-LS09 | `[a-f]*;[a-f]{8000}` | `01b9352d` | CDA | no fragment in the set | H |
| TV-LS10 | `(a\|b)*a(a\|b){200}` | `(none)` | CDA | no fragment in the set | H |
| TV-LS11 | `(a+)+$` | `(none)` | CDA | no fragment in the set | H |

Canonicalisation: literals are abstracted, the Venn pattern and the magnitude class are kept (RGX-LRN-08, 10):

| ID | Patterns | Fragment hashes | Result | Reason | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-LC01 | `(a\|b)*a(a\|b){5000}` vs `(x\|y)*x(x\|y){9000}` | `f5c12ede` / `f5c12ede` | same fragment | literals abstracted | H |
| TV-LC02 | `key=[a-z]*:\d{5000}` vs `tag=[0-9]*#[a-f]{5000}` | `838d1724` / `838d1724` | same fragment | literals abstracted | H |
| TV-LC03 | `key=[a-z]*:\d{5000}` vs `key=[a-z]*:[a-z]{5000}` | `838d1724` / `01b9352d` | different fragments | Venn pattern or magnitude differs | H |
| TV-LC04 | `(a\|b)*a(a\|b){5000}` vs `(a\|b)*a(a\|b){200}` | `f5c12ede` / `-` | different fragments | Venn pattern or magnitude differs | H |
| TV-LC05 | `id=\w{5000}!` vs `ID=\w{5000}!` | `d2d0f2fc` / `d2d0f2fc` | same fragment | literals abstracted | H |
| TV-LC06 | `a{5000}` vs `b{5000}` | `71369b4b` / `71369b4b` | same fragment | literals abstracted | H |
| TV-LC07 | `a{5000}` vs `a{5000}b` | `71369b4b` / `71369b4b` | same fragment | literals abstracted | H |
| TV-LC08 | `\d{5000}` vs `\w{5000}` | `e2726fa8` / `e2726fa8` | same fragment | literals abstracted | H |
| TV-LC09 | `a[ab]{5000}` vs `a[bc]{5000}` | `d2d0f2fc` / `95701430` | different fragments | Venn pattern or magnitude differs | H |
| TV-LC10 | `[ab]*a[ab]{5000}` vs `[ab]*b[ab]{5000}` | `3375dc86` / `3375dc86` | same fragment | literals abstracted | H |

Trial trigger, race, evidence and admission for unknown patterns (CDA counter `(p + 1) * W`, BT counter `(L + 1) * beta`, ties to the CDA; RGX-LRN-15..19):

| ID | Pattern | Target size | Trial and race | Evidence, gate, next compile | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-LT01a | `[a-f]*;[a-f]{8000}` | `2^22` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `29360135` ticks, CDA remaining `121528320` ticks: **BT wins**; `bt_budget = 117440568` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT01b | `[a-f]*;[a-f]{8000}` | `2^26` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `469762055` ticks, CDA remaining `2008965120` ticks: **BT wins**; `bt_budget = 1879048248` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT02a | `x[a-z]*y[a-z]{6000}` | `2^22` | CDA (not in the set); trial condition `W >= tau * beta` not met (`W = 34`, `beta = 9`, `tau = 4`) | no race, no evidence, nothing submitted | H |
| TV-LT02b | `x[a-z]*y[a-z]{6000}` | `2^26` | CDA (not in the set); trial condition `W >= tau * beta` not met (`W = 34`, `beta = 9`, `tau = 4`) | no race, no evidence, nothing submitted | H |
| TV-LT03a | `\s*\w{5000}\s` | `2^22` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `29360135` ticks, CDA remaining `121528320` ticks: **BT wins**; `bt_budget = 117440568` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT03b | `\s*\w{5000}\s` | `2^26` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `469762055` ticks, CDA remaining `2008965120` ticks: **BT wins**; `bt_budget = 1879048248` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT04a | `(?:ab)*c\d{5000}` | `2^22` | race starts at byte `126976` (`4317218` units), `W = 34`, `beta = 8`; BT lane `33554440` ticks, CDA remaining `138289152` ticks: **BT wins**; `bt_budget = 134217792` | evidence ratio `4.25`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT04b | `(?:ab)*c\d{5000}` | `2^26` | race starts at byte `126976` (`4317218` units), `W = 34`, `beta = 8`; BT lane `536870920` ticks, CDA remaining `2277384192` ticks: **BT wins**; `bt_budget = 2147483712` | evidence ratio `4.25`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT05a | `a*b[ab]{5000}` | `2^22` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `29360135` ticks, CDA remaining `121528320` ticks: **BT wins**; `bt_budget = 117440568` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT05b | `a*b[ab]{5000}` | `2^26` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `469762055` ticks, CDA remaining `2008965120` ticks: **BT wins**; `bt_budget = 1879048248` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT06a | `[a-z]+=[a-z]{9000}` | `2^22` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `29360135` ticks, CDA remaining `121528320` ticks: **BT wins**; `bt_budget = 117440568` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |
| TV-LT06b | `[a-z]+=[a-z]{9000}` | `2^26` | race starts at byte `143360` (`4300830` units), `W = 30`, `beta = 7`; BT lane `469762055` ticks, CDA remaining `2008965120` ticks: **BT wins**; `bt_budget = 1879048248` | evidence ratio `4.29`; gate: static classifier passes, admitted to the tenant set; next compile: **BT** | H |

Negative admission: a lucky trial never admits an exponential-risk shape (the static gate decides), and the budget bounds a mis-certified entry (RGX-LRN-18, 19, 20):

| ID | Pattern | Situation | Classifier or cost | Outcome | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-LN01 | `(a+)+$` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F1; F2 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN02 | `(a\|aa)+$` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F2 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN03 | `(x+x+)+y` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F1; F2; F3 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN04 | `(a*)*b` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F1; F2 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN05 | `a*a*b` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F3 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN06 | `\w+\d+x` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F3 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN07 | `(a\|ab)*c` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F2 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN08 | `(?:a\|ab\|abc){2000}` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F5 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN09 | `(.*a){20}` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F5 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN10 | `([a-z]+)*[0-9]` | lucky trial: BT lane finishes first on `a^64` (no `x`), BT steps `131` | classifier: F1; F2 | **never admitted** (no fragment is stored, evidence discarded) | H |
| TV-LN11 | `(a+)+$` | later input `a^16 b` | backtracking would need `131071` steps | even if admitted, the lane stops at `bt_budget = ceil(4 * beta * (L + 1)) + 4 * beta` and the CDA runs: total `<= bt_budget + C_cda` | H |
| TV-LN12 | `(a+)+$` | later input `a^20 b` | backtracking would need `2097151` steps | even if admitted, the lane stops at `bt_budget = ceil(4 * beta * (L + 1)) + 4 * beta` and the CDA runs: total `<= bt_budget + C_cda` | H |
| TV-LN13 | `(a+)+$` | later input `a^24 b` | backtracking would need `33554431` steps | even if admitted, the lane stops at `bt_budget = ceil(4 * beta * (L + 1)) + 4 * beta` and the CDA runs: total `<= bt_budget + C_cda` | H |

Poisoning simulations (`N_q = 3`, `J_q = 8`, 4 counted jobs per tenant, age floor 16 epochs, 2 distinct epochs, delay `PRF mod 8`; RGX-LRN-22):

| ID | Scenario | Outcome | Effect | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-LP01 | 3 honest tenants, 3 jobs each, 2 epochs | admitted to the GLOBAL set at epoch `15` (quorum reached at epoch 11, delay 3) | enters the global set | H |
| TV-LP02 | 1 tenant, 1000 submissions | stays in the private set(s); tenants 1/3, jobs 4/8, epochs 1/2 | no global entry | H |
| TV-LP03 | 2 tenants, 4 jobs each | stays in the private set(s); tenants 2/3, jobs 8/8, epochs 2/2 | no global entry | H |
| TV-LP04 | 100 fresh sybil tenants (age 0) | stays in the private set(s); tenants 0/3, jobs 0/8, epochs 0/2 | no global entry | H |
| TV-LP05 | 100 sybil tenants aged 15 epochs (below the age floor 16) | stays in the private set(s); tenants 0/3, jobs 0/8, epochs 0/2 | no global entry | H |
| TV-LP06 | 3 aged tenants, all in one epoch | stays in the private set(s); tenants 3/3, jobs 12/8, epochs 1/2 | no global entry | H |
| TV-LP07 | 3 aged tenants, 1 job each | stays in the private set(s); tenants 3/3, jobs 3/8, epochs 3/2 | no global entry | H |
| TV-LP08 | sybil farm of 100 aged-16 tenants (account creation is rate limited: at most 2 new tenants per epoch) | stays in the private set(s); tenants 6/3, jobs 6/8, epochs 3/2 | no global entry | H |

TrustRank on small graphs (Q32.32 fixed point, `d = 0.85`, 24 iterations, `r_0 = t`; RGX-LRN-27). Scores are exact in the script; the engine must reproduce the raw integers:

| ID | Graph | Edges | Scores | Raw sum | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-LR01 | G1 chain | f1->f2 w1; f2->f3 w1 | f1 = 0.184417, f2 = 0.341171, f3 = 0.474412 | `4294967258` (sum `2^32 = 4294967296`) | H |
| TV-LR02 | G2 hub (3 patterns reuse the fragment f0) | g1->f0 w1; g2->f0 w1; g3->f0 w1 | f0 = 0.541979, g1 = 0.152674, g2 = 0.152674, g3 = 0.152674 | `4294967246` (sum `2^32 = 4294967296`) | H |
| TV-LR03 | G3 TrustRank (seed s; sybil ring z1-z2-z3 reuse each other, teleport only to s) | s->a w1; z1->z2 w3; z2->z3 w3; z3->z1 w3 | s = 0.549837, a = 0.450163, z1 = 0.000000, z2 = 0.000000, z3 = 0.000000 | `4294967289` (sum `2^32 = 4294967296`) | H |
| TV-LR04 | G4 two seeds with a shared child | s1->c w2; s2->c w1 | s1 = 0.274918, s2 = 0.274918, c = 0.450163 | `4294967276` (sum `2^32 = 4294967296`) | H |
| TV-LR05 | G5 dangling sink | p->q w1 | p = 0.350877, q = 0.649123 | `4294967274` (sum `2^32 = 4294967296`) | H |
| TV-LR06 | G6 sybil ring with edge weights capped (per-tenant cap 1) | s->a w1; z1->z2 w1; z2->z1 w1 | s = 0.549837, a = 0.450163, z1 = 0.000000, z2 = 0.000000 | `4294967289` (sum `2^32 = 4294967296`) | H |

Score formula of RGX-LRN-26 (exact rational arithmetic, rounded to 6 decimals):

| ID | Case | Inputs | Score | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-LK01 | hot, certified, never bails | `PR^ = 1, U^ = 1, B^ = 1, age 0 epochs, C^ = 1, bail 0` | `S = 1.000000` | H |
| TV-LK02 | rare, old, certified | `PR^ = 1/10, U^ = 1/20, B^ = 1/10, age 24 epochs, C^ = 1, bail 0` | `S = 0.180000` | H |
| TV-LK03 | hot but bails 1 in 16 | `PR^ = 1, U^ = 1, B^ = 1, age 0 epochs, C^ = 1, bail 1/16` | `S = 0.000000` | H |
| TV-LK04 | hot, bails 1 in 32 | `PR^ = 1, U^ = 1, B^ = 1, age 0 epochs, C^ = 1, bail 1/32` | `S = 0.500000` | H |
| TV-LK05 | new, high benefit, weak certificate | `PR^ = 1/5, U^ = 1/5, B^ = 1, age 0 epochs, C^ = 1/2, bail 0` | `S = 0.510000` | H |

Eviction, probation, pinning (RGX-LRN-28):

| ID | Situation | Rule | Outcome | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-LE01 | capacity `6`, 8 entries (`e5` age 1 and `e8` age 0 on probation) | evict down to `5` | evicted `e7, e4, e6` (lowest scores among non-probation entries); `e5`, `e8` kept although they rank below | H |
| TV-LE02 | seed entries with score `-` (pinned) | any capacity | never evicted; counted in the capacity | H |
| TV-LE03 | entry quarantined by the bail-out rate (`> 1/16` over `>= 64` uses) | any score | excluded from routing at the next epoch, removed two epochs later if still above | H |
| TV-LE04 | eviction with ties | equal scores | lower `fragment hash` is evicted first (total order, RGX-LRN-28) | H |

Snapshot integrity (Merkle root over `SHA-256(0x00 || entry)` leaves, HMAC-SHA-256 signature in the script; the roots are the script values for its fixed entry bytes; RGX-LRN-03, 05):

| ID | Case | Root | Verdict | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-LI01 | epoch 0: the seed set (`4` entries) | root `ed7062dc176aca41` | `ok` (genesis, parent all-zero) | H |
| TV-LI02 | epoch 1 = epoch 0 + 1 entry, parent = root(0) | root `d4812fb0aaf4c514` | `ok` | H |
| TV-LI03 | epoch 2 = epoch 1 + 1 entry | root `37af8c8bce72573e` | `ok` | H |
| TV-LI04 | epoch 2 with one flipped bit in entry 0 | root recomputed `f3f7f101b11c8bab` | `ERR_RGX_SNAPSHOT_INTEGRITY` | H |
| TV-LI05 | replay of the epoch 1 snapshot while the engine is at epoch 2 | correctly signed | `ERR_RGX_SNAPSHOT_ROLLBACK` | H |
| TV-LI06 | fork: epoch 2 whose parent is root(0), not root(1) | correctly signed | `ERR_RGX_SNAPSHOT_INTEGRITY` | H |
| TV-LI07 | epoch 2 with a zero signature | root correct | `ERR_RGX_SNAPSHOT_INTEGRITY` | H |
| TV-LI08 | load failure of every kind | any | the engine keeps the previous snapshot, or the built-in seed set at start; **no compile or search ever fails because of it** | H |

Determinism across learner states (RGX-LRN-31, 32, 33); results from CPython `re`:

| ID | Pattern or case | Input | Learner states | Outcome | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-LD01 | `(a\|b)*a(a\|b){30}` | `abababababababababababab...` | empty set; seed set; learned set containing the fragment; random learned set (seed 7); fragment quarantined; trial race forced | identical `[(0, 79)]` in all 6 learner states (engine choice differs only in `bt_steps` / `engine_in_use`) | PS |
| TV-LD02 | `a{40}b` | `aaaaaaaaaaaaaaaaaaaaaaaa...` | empty set; seed set; learned set containing the fragment; random learned set (seed 14); fragment quarantined; trial race forced | identical `[(0, 41)]` in all 6 learner states (engine choice differs only in `bt_steps` / `engine_in_use`) | PS |
| TV-LD03 | `[a-f]*;[a-f]{20}` | `abc;aaaaaaaaaaaaaaaaaaaa...` | empty set; seed set; learned set containing the fragment; random learned set (seed 21); fragment quarantined; trial race forced | identical `[(0, 24)]` in all 6 learner states (engine choice differs only in `bt_steps` / `engine_in_use`) | PS |
| TV-LD04 | `x[a-z]*y[a-z]{25}` | `xabcdyqqqqqqqqqqqqqqqqqq...` | empty set; seed set; learned set containing the fragment; random learned set (seed 28); fragment quarantined; trial race forced | identical `[(0, 31)]` in all 6 learner states (engine choice differs only in `bt_steps` / `engine_in_use`) | PS |
| TV-LD05 | `\s*\w{30}\s` | `   wwwwwwwwwwwwwwwwwwwww...` | empty set; seed set; learned set containing the fragment; random learned set (seed 35); fragment quarantined; trial race forced | identical `[(0, 34)]` in all 6 learner states (engine choice differs only in `bt_steps` / `engine_in_use`) | PS |
| TV-LD06 | `(?:ab)*c\d{20}` | `ababc7777777777777777777...` | empty set; seed set; learned set containing the fragment; random learned set (seed 42); fragment quarantined; trial race forced | identical `[(0, 25)]` in all 6 learner states (engine choice differs only in `bt_steps` / `engine_in_use`) | PS |
| TV-LD07 | `ERR_RE_COST_BUDGET_EXCEEDED` decision | `L = 2^30`, `W = 30`, `search_work_budget = 2^30` | model meter `(p_end + 1) * W = 3.2 * 10^10 > budget` | error raised identically whether the BT lane, the CDA or the race produced the result position `p_end` | H |
| TV-LD08 | diagnostics order | any | identical across learner states: routing is never part of a diagnostic | - | H |
| TV-LD09 | `Engine::Cda` forced vs `Auto` with a learned set | any | identical results; `engine_in_use` differs | - | H |
| TV-LD10 | deterministic test mode (seed 42, epochs advanced only by `learner_step`) | two runs | identical snapshot root after the same submission script | - | PS |

Side-channel and privacy bounds (RGX-LRN-24):

| ID | Case | Observation | Measured | Bound | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-LX01 | delay `d_f = PRF(epoch_key, fragment) mod 8` for 16 fragments, epoch key 1 | histogram of delays 0..7 | `[2, 3, 0, 3, 1, 3, 1, 3]` | the observer cannot infer the submission epoch of a fragment from its admission epoch better than a uniform 8-epoch window | H |
| TV-LX02 | delay `d_f = PRF(epoch_key, fragment) mod 8` for 16 fragments, epoch key 2 | histogram of delays 0..7 | `[3, 2, 0, 2, 3, 4, 1, 1]` | the observer cannot infer the submission epoch of a fragment from its admission epoch better than a uniform 8-epoch window | H |
| TV-LX03 | delay `d_f = PRF(epoch_key, fragment) mod 8` for 16 fragments, epoch key 3 | histogram of delays 0..7 | `[1, 4, 0, 1, 5, 4, 0, 1]` | the observer cannot infer the submission epoch of a fragment from its admission epoch better than a uniform 8-epoch window | H |
| TV-LX04 | membership leak of the global set | an observer learns "fragment f is in the global set" from speed | the entry exists only if `>= N_q = 3` qualified tenants produced it: **`k`-anonymity with `k = 3`**, at most 1 bit per fragment per epoch | - | H |
| TV-LX05 | private sets | tenant A routing differs from B | the difference is visible to A only; no cross-tenant lookup (RGX-LRN-24) | - | H |
| TV-LX06 | `learn_mode = Off` and `rm_cache = PerCall` | caller treats timing as secret | no submission, no persistent cache hit: search time independent of other tenants | - | H |

- **RGX-TST-39** (MUST) **Learned-set properties.** (a) **determinism:** results, captures, order, errors, diagnostics and budget-error decisions are identical with the empty set, the seed set, the set with the fragment, random learned sets, quarantined fragments and a forced trial race, for every vector of this rule book (RGX-LRN-31, 32); (b) **immutability:** the public API contains no operation that writes the set; fuzzed patterns, options and haystacks never change `root_hash` or `epoch` (RGX-LRN-02); (c) **snapshot:** every tampered, replayed, forked or unsigned image is rejected without any effect on compile or search (TV-LI04..LI08); (d) **soundness of admission:** no pattern of the negative list of RGX-FRZ-03 and no generated pattern with a nested or overlapping unbounded loop is ever admitted, whatever the trial outcome (TV-LN); (e) **poisoning:** below quorum no fragment enters the global set (TV-LP02, LP04, LP05); sybil rings have rank `0` (TV-LR03, LR06); (f) **ranking:** scores bit-identical on every machine (TV-LR); (g) **overhead:** the race costs at most `c_cda(remaining)` extra ticks, total `<= 2 * C_cda`, and starts only after `trial_floor` units (RGX-LRN-16); (h) **privacy:** two tenants never observe private entries of other tenants, and the global entry exists only with `N_q` qualified tenants (TV-LX).

### 10.16.19 Learned reverse-lane vectors (Section 7.25)

Tags as in 10.16.18; the CRL protocol simulation is that of Section 10.16.11 (`gen_crl_vectors.py`). `56` vectors.

Eager (learned), lazy, off and cancelled lane give the same matches (protocol simulation of `gen_crl_vectors.py`, block size 4, arm after 2 matches, switch after 1, cancel at block 2; results equal CPython):

| ID | Pattern | Haystack | Modes | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-RA01 | `a+b\|a` | `aaaaaaaaaaaaaaaaaaaabaaaaa` | off / lazy / eager (learned) / cancelled mid-way | `6` matches identical in all four modes | PS |
| TV-RA02 | `x*y\|x` | `xxxxxxxxxxxzxxyxxyxxy` | off / lazy / eager (learned) / cancelled mid-way | `14` matches identical in all four modes | PS |
| TV-RA03 | `(a\|b)*c\|a` | `abababababababaabc` | off / lazy / eager (learned) / cancelled mid-way | `1` matches identical in all four modes | PS |
| TV-RA04 | `(?:ab)+c\|a` | `ababababababa` | off / lazy / eager (learned) / cancelled mid-way | `7` matches identical in all four modes | PS |
| TV-RA05 | `[a-z]+@\|[a-z]` | `abcdefabcdefabcdef@` | off / lazy / eager (learned) / cancelled mid-way | `1` matches identical in all four modes | PS |
| TV-RA06 | `a*b\|a` | `aaaabaaa` | off / lazy / eager (learned) / cancelled mid-way | `4` matches identical in all four modes | PS |
| TV-RA07 | `\d+\.\|\d` | `12345.678` | off / lazy / eager (learned) / cancelled mid-way | `4` matches identical in all four modes | PS |
| TV-RA08 | `a+b\|c+d\|a` | `aaaacccaab` | off / lazy / eager (learned) / cancelled mid-way | `5` matches identical in all four modes | PS |

Look-ahead verdict lane (`CRL_LKA`): the verdict bits gate the forward lane; results equal CPython:

| ID | Pattern | Haystack | Method | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-RL01 | `(?=.*x)a` | `aaaxbaaa` | verdict bits `v[p]` of the look-ahead body (reverse lane) gate the forward lane; lane off = CPython | `[(0, 1), (1, 2), (2, 3)]` identical | PS |
| TV-RL02 | `a(?=.*x)` | `aabaxbaa` | verdict bits `v[p]` of the look-ahead body (reverse lane) gate the forward lane; lane off = CPython | `[(0, 1), (1, 2), (3, 4)]` identical | PS |
| TV-RL03 | `(?!.*x)a` | `aaxaaa` | verdict bits `v[p]` of the look-ahead body (reverse lane) gate the forward lane; lane off = CPython | `[(3, 4), (4, 5), (5, 6)]` identical | PS |
| TV-RL04 | `(?=.*y)b+` | `bbbybbbb` | verdict bits `v[p]` of the look-ahead body (reverse lane) gate the forward lane; lane off = CPython | `[(0, 3)]` identical | PS |
| TV-RL05 | `\w(?=.*;)` | `ab;cd` | verdict bits `v[p]` of the look-ahead body (reverse lane) gate the forward lane; lane off = CPython | `[(0, 1), (1, 2)]` identical | PS |

Learning loop for the `CRL` with logical counters (`crl_theta = 2`, `crl_c = 4096`, `crl_min_remaining = 262144`, `crl_speed = 4`; worth iff `rescan_avoided >= 4 * crl_planned`):

| ID | Case | Counters | Learning outcome | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-RB01a | `a+b\|a` over `a^(2^20)`, run 1 (lazy) | armed after match `1` with `rescan = 1048575`; lane planned `2097150`; call total `3407868` reads (forward-only would be `549755289600`) | rescan avoided `549754241025` >= 4 * planned `2097150`: **worth** -> submitted `(CRL, fragment a53b4c8d)` | H |
| TV-RB01b | same pattern, run 2 (snapshot has the entry) | **armed at start** (`arm_k = 0` in the compiled program, no counter wait) | forward rescan before the lane `0` (run 1: `1048575`); lane `2097150` + lookups `1048576` = `2097152`; saved `1310716` reads against run 1 | H |
| TV-RB02a | `a+b\|a` over `a^(2^22)`, run 1 (lazy) | armed after match `1` with `rescan = 4194303`; lane planned `8388606`; call total `13631484` reads (forward-only would be `8796090925056`) | rescan avoided `8796086730753` >= 4 * planned `8388606`: **worth** -> submitted `(CRL, fragment a53b4c8d)` | H |
| TV-RB02b | same pattern, run 2 (snapshot has the entry) | **armed at start** (`arm_k = 0` in the compiled program, no counter wait) | forward rescan before the lane `0` (run 1: `4194303`); lane `8388606` + lookups `4194304` = `8388608`; saved `5242876` reads against run 1 | H |
| TV-RB03a | `a+b\|a` over `a^(2^24)`, run 1 (lazy) | armed after match `1` with `rescan = 16777215`; lane planned `33554430`; call total `54525948` reads (forward-only would be `140737479966720`) | rescan avoided `140737463189505` >= 4 * planned `33554430`: **worth** -> submitted `(CRL, fragment a53b4c8d)` | H |
| TV-RB03b | same pattern, run 2 (snapshot has the entry) | **armed at start** (`arm_k = 0` in the compiled program, no counter wait) | forward rescan before the lane `0` (run 1: `16777215`); lane `33554430` + lookups `16777216` = `33554432`; saved `20971516` reads against run 1 | H |
| TV-RB04a | `a+b\|a` over `a^(2^26)`, run 1 (lazy) | armed after match `1` with `rescan = 67108863`; lane planned `134217726`; call total `218103804` reads (forward-only would be `2251799780130816`) | rescan avoided `2251799713021953` >= 4 * planned `134217726`: **worth** -> submitted `(CRL, fragment a53b4c8d)` | H |
| TV-RB04b | same pattern, run 2 (snapshot has the entry) | **armed at start** (`arm_k = 0` in the compiled program, no counter wait) | forward rescan before the lane `0` (run 1: `67108863`); lane `134217726` + lookups `67108864` = `134217728`; saved `83886076` reads against run 1 | H |

Static eligibility and negative admission for `CRL` entries (RGX-LRN-CRL-03, 06):

| ID | Pattern | Static eligibility | Admission | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-RD01 | `a+b\|a` | static eligibility: **eligible** | admitted as CRL after a worthwhile run (strategy CRL) | H |
| TV-RD02 | `x*y\|x` | static eligibility: **eligible** | admitted as CRL after a worthwhile run (strategy CRL) | H |
| TV-RD03 | `foo(?:a+b\|a)` | static eligibility: **eligible** | admitted as CRL after a worthwhile run (strategy CRL) | H |
| TV-RD04 | `(a\|b)*c\|a` | static eligibility: **eligible** | admitted as CRL after a worthwhile run (strategy CRL) | H |
| TV-RD05 | `(a\|b){3}c\|a` | static eligibility: not eligible | never admitted as CRL: counted repetition; no overshoot-prone loop | H |
| TV-RD06 | `(a+)\1b\|a` | static eligibility: not eligible | never admitted as CRL: back-reference (RM); no overshoot-prone loop | H |
| TV-RD07 | `abc\|a` | static eligibility: not eligible | never admitted as CRL: no overshoot-prone loop | H |
| TV-RD08 | `a+b` | static eligibility: not eligible | never admitted as CRL: no overshoot-prone loop | H |
| TV-RD09 | `a{3,}b\|a` | static eligibility: not eligible | never admitted as CRL: counted repetition | H |
| TV-RD10 | `a+b\|a` (stream) | static eligibility: not eligible | never admitted as CRL: stream (SWL route) | H |
| TV-RD11 | `x(?:y*z\|y)` | static eligibility: **eligible** | admitted as CRL after a worthwhile run (strategy CRL) | H |
| TV-RD12 | `(?=(a+)b)a` | static eligibility: not eligible | never admitted as CRL: no overshoot-prone loop | H |

`NOT_WORTH` strikes with TTL decay (RGX-LRN-CRL-10):

| ID | Case | Trace or situation | Rule | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-RN01 | single strike | epoch 10: compile -> eager arm ; epoch 10: lane cancelled (not worth), strike 1, TTL 8, no eager arm until epoch 18 ; epoch 11: compile -> CDA/lazy (NOT-WORTH active) ; epoch 18: compile -> eager arm ; epoch 19: compile -> eager arm | - | H |
| TV-RN02 | two strikes | epoch 10: lane cancelled (not worth), strike 1, TTL 8, no eager arm until epoch 18 ; epoch 18: compile -> eager arm ; epoch 19: compile -> eager arm ; epoch 19: lane cancelled (not worth), strike 2, TTL 16, no eager arm until epoch 35 ; epoch 34: compile -> CDA/lazy (NOT-WORTH active) ; epoch 35: compile -> eager arm | - | H |
| TV-RN03 | strikes capped at 64 | epoch 0: lane cancelled (not worth), strike 1, TTL 8, no eager arm until epoch 8 ; epoch 8: lane cancelled (not worth), strike 2, TTL 16, no eager arm until epoch 24 ; epoch 24: lane cancelled (not worth), strike 3, TTL 32, no eager arm until epoch 56 ; epoch 56: lane cancelled (not worth), strike 4, TTL 64, no eager arm until epoch 120 ; epoch 120: lane cancelled (not worth), strike 5, TTL 64, no eager arm until epoch 184 ; epoch 184: compile -> eager arm ; epoch 185: compile -> eager arm | - | H |
| TV-RN04 | worth after a strike clears | epoch 5: lane cancelled (not worth), strike 1, TTL 8, no eager arm until epoch 13 ; epoch 14: compile -> eager arm ; epoch 14: lazy run was worth it -> strikes cleared ; epoch 15: compile -> eager arm | - | H |
| TV-RN05 | cancel reasons | density, small remaining region, budget | each creates a strike; an external cancel (clone scale-down, steal, job cancel) creates **no** strike (RGX-LRN-CRL-10) | H |
| TV-RN06 | NOT-WORTH is shape-level | two tenants, the same fragment | each tenant keeps its own NOT-WORTH state; the global set holds a NOT-WORTH entry only after the same quorum as positive entries | H |

Precedence among strategies of one program (RGX-LRN-CRL-13, 14):

| ID | Case | Inputs | Choice | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-RE01 | tie 100 = 100 | `C_bt = 100`, `C_crl = 100`, `C_cda = 400` | **CRL (tie goes to the lane that never backtracks)** | H |
| TV-RE02 | BT cheaper 90 < 100 | `C_bt = 90`, `C_crl = 100`, `C_cda = 400` | **BT** | H |
| TV-RE03 | CRL cheaper 100 < 120 | `C_bt = 120`, `C_crl = 100`, `C_cda = 400` | **CRL (tie goes to the lane that never backtracks)** | H |
| TV-RE04 | only a BT fragment | `C_bt = 90`, `C_crl = 0`, `C_cda = 400` | **BT** | H |
| TV-RE05 | only a CRL fragment | `C_bt = 0`, `C_crl = 100`, `C_cda = 400` | **CRL** | H |
| TV-RE06 | no fragment | `C_bt = 0`, `C_crl = 0`, `C_cda = 400` | **CDA** | H |
| TV-RE07 | BT fragment and CRL fragment on disjoint regions of one program | the BT executor runs the **whole** program in sequential order | combination refused: one strategy per program (the BT lane never runs a lane beside it) | H |
| TV-RE08 | CRL tail fragment and CRL-LKA fragment on disjoint regions | both lane modes of RGX-LKA-11 | allowed: two lanes (`crl_lanes_max = 2`), budgets added in the unified budget | H |
| TV-RE09 | CRL fragment on a stream program | SWL route (RGX-SWL) | the CRL entry is ignored; SWL hints apply | H |

Epoch change, re-routing, isolation, hints (RGX-LRN-13, RGX-LRN-CRL-12, 22):

| ID | Situation | Trigger | Outcome | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-RF01 | program compiled at epoch 3 (no entry); epoch 4 publishes the CRL fragment | next search starts | route re-check at search start (`route_epoch 3 != 4`): **eager arm**, `route_epoch := 4`, re-check cost `O(pattern size)` once | H |
| TV-RF02 | program compiled at epoch 5 with an eager CRL; epoch 6 quarantines the fragment | next search | re-check: lazy arming (CRL counters), the pooled lane is released | H |
| TV-RF03 | two searches inside one epoch | any | the route is re-checked at most once per epoch and per program | H |
| TV-RF04 | program serialised at epoch 7 with a routing record | `from_bytes` at epoch 9 | routing recomputed from the stored fragment hashes against the current snapshot; the record is a hint, never trusted | H |
| TV-RF05 | tenant A learned a private CRL fragment | tenant B compiles the same pattern | B does not see it (no cross-tenant hit) until the quorum publishes it | H |
| TV-RF06 | quarantined fragment | any | routing never uses it; results unchanged | H |
| TV-RF07 | CRL-LKA entry `(?=.*x)a` shape | compile of `(?=.*y)b` | same canonical fragment (literals abstracted): **LKA lane armed at start** | H |
| TV-RF08 | SWL hint entry (window `B`) | stream of the same shape | `swl_window` hint adopted only if it lies in `[2 * max_match_len, memory_budget / 4]`; otherwise ignored | H |

- **RGX-TST-40** (MUST) **Learned reverse-lane properties.** (a) **equivalence:** eager, lazy, off and cancelled (at every block boundary and tick) CRL, the eager backward mode and the forward iteration give identical matches on every eligible vector (TV-RA01..RA08, TV-RL01..RL05) and with every learner state; (b) **admission:** an ineligible program (counted, back-reference, stream, no prone loop, tail = whole program, look-ahead with captures) is never admitted as `CRL` or `CRL_LKA` (TV-RD05..RD12); (c) **no new unsoundness:** random and hostile `CRL` entries injected into the snapshot of a test build change only the arming time and the statistics, never a result (RGX-LRN-CRL-27); (d) **NOT-WORTH:** the strike/TTL trace is a pure function of the event sequence (TV-RN01..RN04); (e) **epoch change:** re-routing at the next search, at most once per epoch, never changes a result (TV-RF01..RF08); (f) the worth test gives the same answer on every machine (TV-RB).

### 10.16.20 CONV vectors (Section 7.26)

Tags: `P` = CPython 3.14.4; `PS` = CPython plus the reference VM and the router of `.dmp/.oth/round3/tools/gen_conv_vectors.py` (step counts and costs are **simulator and model numbers**, not measurements); `H` = computed from the cost model. `74` vectors.

Opcode listings, info block and step counts of the reference VM (steps are simulator numbers; spans equal CPython):

| ID | Pattern | Haystack | Opcodes | Info block | Steps | Result | Src |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| TV-CV01 | `abc` | `xxabcx` | `LITERAL 'a'; LITERAL 'b'; LITERAL 'c'; SUCCESS` | prefix `abc` | `5` | `span (2, 5)` | PS |
| TV-CV02 | `a+b` | `caaab` | `REPEAT_ONE 1..inf {1}; LITERAL 'b'; SUCCESS` | first-set `1` symbols | `7` | `span (1, 5)` | PS |
| TV-CV03 | `[a-z]+@[a-z]+\.com` | `me@host.com` | `REPEAT_ONE 1..inf {26}; LITERAL '@'; REPEAT_ONE 1..inf {26}; LITERAL '.'; LITERAL 'c'; LITERAL 'o'; LITERAL 'm'; SUCCESS` | first-set `26` symbols | `15` | `span (0, 11)` | PS |
| TV-CV04 | `(a\|b)*c` | `ababc` | `REPEAT_INIT; REPEAT_CHECK r0 0..inf greedy ->6; MARK 0; IN {2}; MARK 1; REPEAT_NEXT r0 ->1; LITERAL 'c'; SUCCESS` | none | `27` | `span (0, 5)` | PS |
| TV-CV05 | `^\d{3}-\d{4}$` | `555-1234` | `AT BEGINNING; REPEAT_ONE 3..3 {10}; LITERAL '-'; REPEAT_ONE 4..4 {10}; AT END; SUCCESS` | none | `13` | `span (0, 8)` | PS |
| TV-CV06 | `x*y` | `xxxz` | `REPEAT_ONE 0..inf {1}; LITERAL 'y'; SUCCESS` | none | `22` | `no match` | PS |
| TV-CV07 | `(a+)(b+)` | `aabbb` | `MARK 0; REPEAT_ONE 1..inf {1}; MARK 1; MARK 2; REPEAT_ONE 1..inf {1}; MARK 3; SUCCESS` | none | `12` | `span (0, 5)` | PS |
| TV-CV08 | `a.*?c` | `abcbc` | `LITERAL 'a'; MIN_REPEAT_ONE 0..inf {96}; LITERAL 'c'; SUCCESS` | prefix `a` | `7` | `span (0, 3)` | PS |
| TV-CV09 | `(?:ab){2,3}c` | `ababc` | `REPEAT_INIT; REPEAT_CHECK r0 2..3 greedy ->5; LITERAL 'a'; LITERAL 'b'; REPEAT_NEXT r0 ->1; LITERAL 'c'; SUCCESS` | none | `14` | `span (0, 5)` | PS |
| TV-CV10 | `\bfoo\b` | `a foo b` | `AT BOUNDARY; LITERAL 'f'; LITERAL 'o'; LITERAL 'o'; AT BOUNDARY; SUCCESS` | none | `10` | `span (2, 5)` | PS |
| TV-CV11 | `(a\|b)\1` | `bb` | `MARK 0; IN {2}; MARK 1; GROUPREF 1; SUCCESS` | none | `6` | `span (0, 2)` | PS |
| TV-CV12 | `a(?=b)` | `ab` | `LITERAL 'a'; ASSERT ->4; LITERAL 'b'; ASSERT_END; SUCCESS` | prefix `a` | `6` | `span (0, 1)` | PS |
| TV-CV13 | `a(?!b)` | `ac` | `LITERAL 'a'; ASSERT_NOT ->4; LITERAL 'b'; ASSERT_END; SUCCESS` | prefix `a` | `5` | `span (0, 1)` | PS |
| TV-CV14 | `[^x]+x` | `abx` | `REPEAT_ONE 1..inf {96}; LITERAL 'x'; SUCCESS` | first-set `96` symbols | `6` | `span (0, 3)` | PS |
| TV-CV15 | `(ab\|a)(bc\|c)?` | `abc` | `MARK 0; LITERAL 'a'; SPLIT ->5; LITERAL 'b'; JUMP ->5; MARK 1; REPEAT_INIT; REPEAT_CHECK r0 0..1 greedy ->16; MARK 2; SPLIT ->13; LITERAL 'b'; LITERAL 'c'; JUMP ->14; LITERAL 'c'; MARK 3; REPEAT_NEXT r0 ->7; SUCCESS` | none | `17` | `span (0, 3)` | PS |

Equivalence with CPython `re` on random pattern/text pairs (`gen_conv_vectors.py`, seed 11; span and groups of `search`):

| ID | Group | Comparisons | Result | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-CE01 | random literal/class patterns (seed 11, text over `aabbc1 `, length 0..14) | `304` pattern x text pairs: span and groups of `search` | identical to CPython `re` in all `304` (mismatches `0`) | PS |
| TV-CE02 | random alternation patterns (seed 11, text over `aabbc1 `, length 0..14) | `476` pattern x text pairs: span and groups of `search` | identical to CPython `re` in all `476` (mismatches `0`) | PS |
| TV-CE03 | random repeat patterns (seed 11, text over `aabbc1 `, length 0..14) | `2156` pattern x text pairs: span and groups of `search` | identical to CPython `re` in all `2156` (mismatches `0`) | PS |
| TV-CE04 | random group patterns (seed 11, text over `aabbc1 `, length 0..14) | `1308` pattern x text pairs: span and groups of `search` | identical to CPython `re` in all `1308` (mismatches `0`) | PS |
| TV-CE05 | random backref patterns (seed 11, text over `aabbc1 `, length 0..14) | `268` pattern x text pairs: span and groups of `search` | identical to CPython `re` in all `268` (mismatches `0`) | PS |
| TV-CE06 | random look-ahead patterns (seed 11, text over `aabbc1 `, length 0..14) | `1916` pattern x text pairs: span and groups of `search` | identical to CPython `re` in all `1916` (mismatches `0`) | PS |
| TV-CE07 | random anchor patterns (seed 11, text over `aabbc1 `, length 0..14) | `660` pattern x text pairs: span and groups of `search` | identical to CPython `re` in all `660` (mismatches `0`) | PS |
| TV-CE08 | patterns refused by the CONV compiler | `144` of the generated patterns | nullable unbounded loop: 144 | PS |
| TV-CE09 | total | `7088` comparisons | `7088` identical, `0` different | PS |

Long inputs (CPython `re` agrees; model steps per byte):

| ID | Pattern | Size | Result | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-CL01 | `[a-z]+@[a-z]+\.com` | `60011` bytes | span `(0, 60011)` identical to CPython; `60015` model steps (`1.000` per byte) | PS |
| TV-CL02 | `(a\|b)*c` | `60001` bytes | span `(0, 60001)` identical to CPython; `300007` model steps (`5.000` per byte) | PS |
| TV-CL03 | `a+b` | `50001` bytes | span `(0, 50001)` identical to CPython; `50004` model steps (`1.000` per byte) | PS |
| TV-CL04 | `(\d+)-(\d+)` | `40008` bytes | span `(40000, 40008)` identical to CPython; `80015` model steps (`2.000` per byte) | PS |
| TV-CL05 | `\bfoo\b` | `60003` bytes | span `(60000, 60003)` identical to CPython; `90006` model steps (`1.500` per byte) | PS |
| TV-CL06 | `x*y` | `60001` bytes | span `(0, 60001)` identical to CPython; `60003` model steps (`1.000` per byte) | PS |

Crossover grid for a single search (router of RGX-CONV-12; `n = 1`, margin `1.25`, weights `(1, 1, 16)`, seed set only, no learned gains; the last row is an iterating `find_all`):

| ID | Pattern | L = 16 | L = 1024 | L = 65536 | L = 2^20 | L = 2^26 | Src |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| TV-CX01 | `abc` | `CONV` | `CONV` | `CONV` | `CONV` | `CONV` | H |
| TV-CX02 | `\d{3}-\d{4}` | `CONV` | `CONV` | `CONV` | `CONV` | `CONV` | H |
| TV-CX03 | `[a-z]+@[a-z]+\.com` | `CONV` | `CONV` | `CONV` | `CONV` | `CONV` | H |
| TV-CX04 | `(a\|b)*a(a\|b){5000}` | `CONV` | `BT` | `BT` | `BT` | `BT` | H |
| TV-CX05 | `(a+)+$` | `CONV` | `CONV` | `CDA` | `CDA` | `CDA` | H |
| TV-CX06 | `a+b\|a` (find_all) | `CONV` | `CDA` | `CDA` | `CDA` | `CDA` | H |
| TV-CX07 | `key=[a-z]*:\d{5000}` | `CONV` | `BT` | `BT` | `BT` | `BT` | H |

Cost vectors `S, U, M` and weighted cost `J` of the eligible strategies (RGX-CONV-10, 11):

| ID | Pattern | Parameters | Cost vectors | Choice | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-CC01 | `abc` | `L = 16`, `n_calls = 1` | CDA: S=4288 U=476 M=1048 J=21532; CONV: S=32 U=7 M=80 J=1319 | **CONV** | H |
| TV-CC02 | `\d{3}-\d{4}` | `L = 1024`, `n_calls = 1` | CDA: S=4416 U=30750 M=1064 J=52190; CONV: S=32 U=1793 M=80 J=3105 | **CONV** | H |
| TV-CC03 | `[a-z]+@[a-z]+\.com` | `L = 65536`, `n_calls = 1` | CDA: S=4672 U=3014702 M=1096 J=3036910; CONV: S=64 U=180226 M=96 J=181826 | **CONV** | H |
| TV-CC04 | `(a\|b)*a(a\|b){5000}` | `L = 1048576`, `n_calls = 1` | CDA: S=4544 U=31457310 M=1080 J=31479134; CONV: S=112 U=5251273616 M=120 J=5251275648; BT: S=624 U=8388616 M=1080 J=8406520 | **BT** | H |
| TV-CC05 | `(a\|b)*a(a\|b){5000}` | `L = 64`, `n_calls = 1` | CDA: S=4544 U=1950 M=1080 J=23774; CONV: S=112 U=4680 M=120 J=6712; BT: S=624 U=520 M=1080 J=18424 | **CONV** | H |
| TV-CC06 | `abc` | `L = 67108864`, `n_calls = 1000` | CDA: S=4288 U=1879048220 M=1048 J=1879064992; CONV: S=32 U=29360128 M=80 J=29361408 | **CONV** | H |
| TV-CC07 | `a+b\|a` | `L = 65536`, `n_calls = 1` | CDA: S=4416 U=1900573 M=1064 J=1922013; CONV: S=48 U=2147549184 M=88 J=2147550640; CRL: S=4416 U=4181225 M=2836 J=4231017 | **CDA** | H |

One-shot calls (`re.match(p, s)` style, RGX-CONV-15):

| ID | One-shot call | Cost | Choice | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-CO01 | one-shot `re.match`-style: `\d{3}-\d{4}` on `555-1234` | CDA setup `4416` + search `270` = `4686` units; CONV setup `32` + steps `15` = `47` units | **CONV** (CONV is `98.1` times cheaper) | H |
| TV-CO02 | one-shot `re.match`-style: `[a-z]+@[a-z]+\.com` on `mail me@host.com now` | CDA setup `4672` + search `966` = `5638` units; CONV setup `64` + steps `57` = `121` units | **CONV** (CONV is `46.3` times cheaper) | H |
| TV-CO03 | one-shot `re.match`-style: `abc` on `xxabcxx` | CDA setup `4288` + search `224` = `4512` units; CONV setup `32` + steps `3` = `35` units | **CONV** (CONV is `127.1` times cheaper) | H |
| TV-CO04 | one-shot `re.match`-style: `(ab\|a)(bc\|c)?` on `abc` | CDA setup `4736` + search `144` = `4880` units; CONV setup `136` + steps `36` = `172` units | **CONV** (CONV is `28.4` times cheaper) | H |
| TV-CO05 | one-shot `re.match`-style: `^hello` on `hello world` | CDA setup `4480` + search `432` = `4912` units; CONV setup `56` + steps `108` = `164` units | **CONV** (CONV is `30.0` times cheaper) | H |
| TV-CO06 | one-shot `re.match`-style: `(a\|b)*c` on `ababc` | CDA setup `4352` + search `150` = `4502` units; CONV setup `64` + steps `36` = `100` units | **CONV** (CONV is `45.0` times cheaper) | H |

Exponential-risk patterns: CONV only under the tiny-input guard, always under the budget (`beta_u = 2 * nodes`, `conv_budget = ceil(4 * beta_u * (L + 1)) + 4 * beta_u`; RGX-CONV-06, 07):

| ID | Pattern and input | Certificate and guard | Behaviour | Bound and choice | Src |
| :-- | :-- | :-- | :-- | :-- | :-- |
| TV-CN01a | `(a+)+$` on `a^16 b` (`L = 17`) | certificate: **none** (F1, F2); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~131072` vs `conv_budget = 760`: **bail-out at step 760**, then the CDA runs (`396` units) | total `<= 5572` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN01b | `(a+)+$` on `a^22 b` (`L = 23`) | certificate: **none** (F1, F2); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~8388608` vs `conv_budget = 1000`: **bail-out at step 1000**, then the CDA runs (`528` units) | total `<= 5944` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN02a | `(a\|aa)+$` on `a^16 b` (`L = 17`) | certificate: **none** (F2); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~131072` vs `conv_budget = 912`: **bail-out at step 912**, then the CDA runs (`450` units) | total `<= 5842` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN02b | `(a\|aa)+$` on `a^22 b` (`L = 23`) | certificate: **none** (F2); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~8388608` vs `conv_budget = 1200`: **bail-out at step 1200**, then the CDA runs (`600` units) | total `<= 6280` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN03a | `(x+x+)+y` on `a^16 b` (`L = 17`) | certificate: **none** (F1, F2, F3); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~131072` vs `conv_budget = 1064`: **bail-out at step 1064**, then the CDA runs (`558` units) | total `<= 6166` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN03b | `(x+x+)+y` on `a^22 b` (`L = 23`) | certificate: **none** (F1, F2, F3); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~8388608` vs `conv_budget = 1400`: **bail-out at step 1400**, then the CDA runs (`744` units) | total `<= 6688` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN04a | `(a*)*b` on `a^16 b` (`L = 17`) | certificate: **none** (F1, F2); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~131072` vs `conv_budget = 760`: **bail-out at step 760**, then the CDA runs (`468` units) | total `<= 5644` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN04b | `(a*)*b` on `a^22 b` (`L = 23`) | certificate: **none** (F1, F2); tiny-input guard `L <= 4096`: inside the guard | exponential steps `~8388608` vs `conv_budget = 1000`: **bail-out at step 1000**, then the CDA runs (`624` units) | total `<= 6040` (bound `conv_budget + C_cda`); router choice without a learned gain: **CONV** | H |
| TV-CN09 | any uncertified pattern with `L = 5000 > conv_tiny_len` | guard fails | CONV is **not eligible**; never routed (router and forced `Engine::Conv` give `ERR_RE_UNSUPPORTED_FEATURE`) | - | H |
| TV-CN10 | `(a+)+$` forced `Engine::Conv` with `L = 4000` | guard holds, budget active | result identical to the CDA (including `None`), bail-out cost bounded | - | H |

Exploration and learning of a crossover (deterministic PRF seed 42, epoch = 64 calls, `explore_rate = 1/32`, overhead cap 3 %, true CONV cost `0.4` of the model; RGX-CONV-20..22):

| ID | Setting | Learned | Router and overhead | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-CQ01 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 1 (call 64) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **BT**; exploration overhead so far `1.44%` of the work | PS |
| TV-CQ02 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 2 (call 128) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **CONV**; exploration overhead so far `1.56%` of the work | PS |
| TV-CQ03 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 3 (call 192) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **CONV**; exploration overhead so far `2.70%` of the work | PS |
| TV-CQ04 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 4 (call 256) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **CONV**; exploration overhead so far `2.46%` of the work | PS |
| TV-CQ05 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 5 (call 320) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **CONV**; exploration overhead so far `2.64%` of the work | PS |
| TV-CQ06 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 6 (call 384) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **CONV**; exploration overhead so far `2.76%` of the work | PS |
| TV-CQ07 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 7 (call 448) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **CONV**; exploration overhead so far `2.37%` of the work | PS |
| TV-CQ08 | seed 42, `key=[a-z]*:\d{5000}`, `L = 1024`, epoch 8 (call 512) | learned gains `BT=1.00, CONV=0.40` | router choice of the next epoch: **CONV**; exploration overhead so far `2.08%` of the work | PS |
| TV-CQ09 | determinism | two runs with seed 42 | identical trace; a run with seed 7 reaches the same final choice `CONV` with overhead `2.71%` | PS |
| TV-CQ10 | demotion | CONV learned gain `0.40`, then the target mix changes so that the observed ratio is `3.2` | after two epochs the gain is `>= 1 / margin` and the router returns to the strategy chosen by the model, here BT (the entry is demoted by the ranking benefit term) | H |

Compile cache, learned gains and weight gaming (RGX-CONV-25, 27):

| ID | Situation | Condition | Outcome | Src |
| :-- | :-- | :-- | :-- | :-- |
| TV-CK01 | compile cache (cap `1024`, per-tenant quota `256`): tenant A compiles 10000 distinct patterns, tenant B holds 200 | after the flood | A keeps its last `256` entries (own entries evicted first); B keeps `200` of 200 | H |
| TV-CK02 | cache key | `(pattern, flags, dialect, snapshot epoch)` | an epoch change misses once per program, then hits; the key never contains tenant data of another tenant | H |
| TV-CK03 | learned gains are shape-level | two tenants | each tenant has a private gain table; the global table needs the quorum of RGX-LRN-22 per `(fragment, strategy)` | H |
| TV-CK04 | weight gaming | caller sets `cost_weights = (0, 1, 0)` or `(1, 0, 100)` | routing changes, results and errors do not (property RGX-CONV-30); weights outside `[0, 1000]` are `ERR_RE_CONFLICTING_FLAGS` | H |

- **RGX-TST-41** (MUST) **CONV properties.** (a) **equivalence:** CONV = CDA = PikeVM oracle = CPython `re` (where semantics coincide) on random inputs, for every pattern the CONV compiler accepts (RGX-CONV-08; the generator found `0` mismatches in `7088` comparisons); (b) **forced strategies:** results, errors and diagnostics are identical for `Engine::Conv`, `Engine::Cda`, `Engine::Frozen`, a forced CRL and the router, on every vector of this rule book where the strategy is eligible (RGX-CONV-14); (c) **bound:** for every pattern, certified or under the guard, the total cost is `<= conv_budget + S_cda + C_cda`, and the bail-out step is identical on every machine (TV-CN); (d) **router:** a pure function of declared parameters, the snapshot and the learned gains; monotone in the weights; ties by `CDA > CRL > BT > CONV` (RGX-CONV-12); (e) **exploration:** overhead `<= 3 %`, no exploration outside the uncertainty band, identical trace for equal seeds (TV-CQ); (f) **cache:** a flood of one tenant evicts only its own entries (TV-CK01).

---

# 11. COMPARISON WITH OTHER ENGINES

Upstream facts are stated for the current stable releases at the time of writing and are informative; "Vetra" is normative. "opt" = available only through an option or a separate engine.

## 11.1 Feature matrix

| Aspect | RE2 | PCRE2 | Rust `regex` | Java `util.regex` | Python `re` | ECMAScript | POSIX BRE/ERE | .NET | Go `regexp` | **Vetra** |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| Algorithm | DFA / NFA / one-pass / bit-state | backtracking (+JIT); `pcre2_dfa_match` opt | lazy DFA, PikeVM, bounded backtracker, one-pass | backtracking | backtracking | backtracking | NFA / DFA | backtracking; `NonRecurrentMemorying` opt | NFA / one-pass / recurrent-memory matcher | ladder of RGX-LAD-02; recurrent-memory matcher opt |
| Worst case | `O(m n)` | exponential (match limits) | `O(m n)` | exponential | exponential | exponential | `O(m n)` typical | exponential; linear in opt mode | `O(m n)` | `O(m n)` default; budgeted opt |
| Default match semantics | leftmost-first | leftmost-first | leftmost-first | leftmost-first | leftmost-first | leftmost-first | leftmost-longest | leftmost-first | leftmost-first | leftmost-first |
| Leftmost-longest | `longest_match` opt | no (DFA function: longest) | no (library level only) | no | no | no | yes | no | `Longest()` opt | `LeftmostLongest` flag |
| Back-references | no | yes | no | yes | yes | yes | BRE yes | yes | no | RM only |
| Look-ahead / look-behind | no | yes (look-behind: bounded alternatives) | no | yes (bounded look-behind) | yes (fixed width) | yes (variable look-behind) | no | yes (variable) | no | RM only; bounded look-behind |
| Atomic / possessive | no | yes | no | yes | 3.11+ | no | no | atomic only | no | RM only |
| Conditionals / recursion / `\K` / verbs | no | yes | no | no | conditionals only | no | no | conditionals, balancing groups | no | not supported (conditionals: RM in `Dialect::PythonRe`) |
| Time / space for a fixed pattern | `O(len)` / state-cache bound | exponential worst case (match limits) | `O(len)` / bounded | exponential | exponential | exponential | `O(len)` typical | exponential; linear opt | `O(len)` | **`O(len(target))` / `O(m + n_div * k)`** (CDA, RGX-CDA-06/07); k-th-from-last `(a|b)*a(a|b){k}`: 7 states for every `k` |
| Backtracking | none (DFA/NFA) | yes | none | yes | yes | yes | n/a | yes (opt: none) | none | **none outside the FROZEN lane and the CONV lane** (a scoped backtracking executor for catalogued shapes with a sound classifier, a step budget and a bail-out to the CDA, Section 7.23; RM mode uses forks, RGX-CDA-23) |
| State-count bomb `(a\|b)*a(a\|b){k}` | `2^k` DFA states (cache cleared) | n/a | `2^k` lazy DFA states, cache cleared | n/a | n/a | n/a | n/a | n/a | n/a | `7` states; the capped DFA accelerator disables itself (RGX-CDA-19) |
| Dialect selector | none | none | none | none | native | native | native | native | none | `Dialect::PythonRe` (Section 14) |
| Parallel self-cloning | none | none | none | none | none | none | none | none | none | clones with memoised search and graceful degradation (Section 13) |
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
| Repetition bound | 1000 (expanded) | 65535 | size limit (expanded) | large | `2^32 - 1` (counters) | none | `RE_DUP_MAX` | `int` | 1000 (expanded) | `2^32 - 2` (`max_repeat`; counting states, no expansion, RGX-CNT-22) |
| Inline flag scope | rest of group | rest of group | rest of group | rest of group | global at start; scoped `(?i:)` | scoped (recent) | none | rest of group | rest of group | rest of group |
| Pattern set | `RE2::Set` | no | `RegexSet` | no | no | no | no | no | no | `PatternSet` |
| Streaming | no | partial-match modes | no | `Scanner` (limited) | no | no | no | no | `RuneReader` | `StreamMatcher`, `regex_find_stream` |
| Nest / size limits | depth, `max_mem` | recursion, `match_limit` | `nest_limit` 250, `size_limit` 10 MiB | stack | none | engine-defined | `RE_DUP_MAX` | timeout | depth, size | `nest_limit` 250, `size_limit` 10 MiB, 1 MiB pattern, `cost_budget` / `memory_budget` for the recurrent memory |

## 11.2 What Vetra adopts, and from where

| Decision | Adopted from | Rule |
| :-- | :-- | :-- |
| leftmost-first priority semantics by thread order | Perl, RE2, Rust | RGX-SEM-01, RGX-SEM-02 |
| linear-time default engine; no silent backtracking; states proportional to the pattern | RE2, Rust, Go; counting-set automata (Turonova et al.) for counters | RGX-GEN-03, RGX-CDA-* |
| counted repetition as one counting state | counting automata, Python `sre` counters | RGX-CNT-* |
| CPython `re` compatibility dialect | CPython 3.13 `re` | RGX-PYC-* |
| clones with ordered merge and graceful degradation | none upstream | RGX-CLONE-* |
| opt-in recurrent-memory matcher with a cost budget (replaces the backtracker) | PCRE2 `match_limit`, Java, Python as constructs; RE2 BitState and the Rust bounded backtracker for the visited bit set (which is the empty-signature table of RGX-RMM-05) | RGX-RMM-* |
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
| **R3-RGX-01** | The engine band `E9290..E9299` is full (ten members) and had no member for "repetition bound above `max_repeat`"; **resolved**: the member `ERR_RGX_QUANTIFIER_OVERFLOW` continues in the overflow band (Section 13.9). | now also an engine member through the owner-approved overflow band (R3-REG-04); the std-level `ERR_RE_QUANTIFIER_OVERFLOW` is unchanged | LIM-04 |
| **R3-RGX-02** | Lint and warning identifiers have no registry rows: `regex_plain_string_escape`, `W_RGX_PREFILTER_USELESS`. | symbolic names, default levels as stated | ESC-07, PRE-09 |
| **R3-RGX-03** | Which registered compile-time diagnostic carries a `RegexError` when `regex_compile_const` / a `$const` pattern fails? | message carries the variant and offset; code PENDING | LIM-14 |
| **R3-RGX-04** | [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) 1.2 and 4.5 state that `\w` is ASCII and classes are Unicode-aware "only when the `$unicode` flag is set"; the engine, the library syntax table and the rule book make Unicode the default. | Unicode default (RGX-UNI-03); the conventions owner must align those two sentences | UNI-03 |
| **R3-RGX-05** | Capture semantics under `LeftmostLongest` (POSIX sub-expression rules). | only group 0 guaranteed; other groups form some valid parse | SEM-03 |
| **R3-RGX-06** | Enable `(?(n)yes\|no)` and `\K` in the recurrent-memory matcher (the engine table said yes, the library said no). | not supported | SUP-12 |
| **R3-RGX-07** | Full case folding (`ß` / `ss`, Turkic `i`) as an opt-in. | not provided | FLG-02 |
| **R3-RGX-08** | `$regex_str` / `$fmt_str` literal types (R2-A6-04) would turn the `\d`/`\s` consumer choice into a compile-time check. | rules independent of them | ESC-04 |
| **R3-RGX-09** | Exactness of the 64-bit memo fingerprint against adversarial input; require storing the run for exact comparison? | seeded fingerprint, debug sampling | DIV-14 |
| **R3-RGX-10** | Possessive quantifiers and atomic groups over single-token classes are expressible without backtracking; make them FSA? | RM only | SUP-05 |
| **R3-RGX-11** | Exact POSIX BRE/ERE details (GNU extensions `\w \s \< \> \+ \? \|`, `REG_ICASE` mapping). | POSIX.1 syntax only | GRM-14 |
| **R3-RGX-12** | Strictness choices: quantified assertion (`^*`) is an error; unescaped `{` that is not a quantifier is an error; ambiguous hyphen (`[a-z-9]`) is an error. | strict | LEX-05, LEX-06, LEX-12 |
| **R3-RGX-13** | Variable-length look-behind beyond the bounded form (PCRE2 10.43, .NET, ECMAScript). | bounded, at most 65 535 bytes | SUP-04 |
| **R3-RGX-14** | Complete list of supported binary properties and `\p{^X}` form. | minimum set in LEX-14, no `^` form | LEX-14 |
| **R3-RGX-15** | Divergent engine: fork wavefront restricted to single-token class bodies (engine 2.1 classifies every quantifier as divergent but 4.1 forks by token count). | restriction (RGX-DIV-02); other quantifiers use the ladder | DIV-02 |
| **R3-RGX-16** | The two `RegexFlags` enums were merged into the library enum; engine-only flags `Bytes`, `PosixBasic`, `PosixExtended` were added with new bits. | merged | FLG-01 |
| **R3-RGX-17** | `StreamMatcher` default: cut an over-long match at `max_match_len` (library) versus strict error. | cut, strict opt-in | ASY-10 |
| **R3-RGX-18** | UAX #29 word boundaries (`\b{wb}`), sentence and line-break classes. | not supported | GRM-09, UNI-01 |
| **R3-RGX-19** | DFA thrash thresholds (`3` clears, `10` bytes per state). | **retired** by the capped accelerator (RGX-CDA-19: no clear/thrash cycle) | DFA-17 |
| **R3-RGX-20** | Reverse-inner and reverse-suffix start finding (as in Rust) is unsound for leftmost-first in general; only skip-ahead and the absence test are allowed. | restricted | PRE-08 |
| **R3-RGX-21** | The owner wording "recurrent memory": realised as the **volatile, short, precise memory of live forks updated at each match step** (the VRM, RGX-CNT-09); an earlier memo-table reading was withdrawn. Is the VRM also what `recmemdep`/`comemsz` (RGX-DIV-14) should become? | VRM defined; DIV-14 memo unchanged | RMM-*, CNT-09 |
| **R3-RGX-22** | Enable conditionals `(?(n)yes\|no)` in the **default** dialect (they are RM in `PythonRe`). | not enabled | SUP-12, PYC-24 |
| **R3-RGX-23** | Interpretation of the RM opt-in: should `RecurrentMemory` be **on by default** under the default budgets? | off (opt-in) | RMM-17 |
| **R3-RGX-24** | Same question as R3-RGX-23 stated for untrusted patterns (library 12.2). | off | RMM-17, SUP-02 |
| **R3-RGX-25** | `\N{name}` (Unicode names) in the Python dialect: needs a name database. | rejected (deviation D2) | PYC-10 |
| **R3-RGX-26** | Syntax of large bounds: `{100000}` / `{100_000}`; `{100,000}` reads as `min 100, max 0` and is an error. | separator `_`, comma form rejected | CNT-05 |
| **R3-RGX-27** | RM / `SEQ` batches: one whole haystack per clone allowed. | allowed | CLONE-31 |
| **R3-RGX-28** | Policy defaults of the clone planner (thresholds, caps, `theta`, budgets). | engineering proposals | CLONE-40..43 |
| **R3-RGX-29** | `ParallelMode::Auto` as the default. | Auto | CLONE-04 |
| **R3-RGX-30** | Re-run the Python-compat generator under CPython 3.13 (vectors were generated with 3.14.4); selector `PythonRe313` rejecting `\z`. | 3.14.4 run, `P14` tags | PYC |
| **R3-RGX-31** | Lazy DFA kept only as a **capped optional accelerator** (`4 * m_cda + 8` states) versus removed from the ladder. | capped accelerator | CDA-19 |
| **R3-RGX-32** | `k_max` default (`64` fork groups) and the capture scheme (Trace default, `Slots` alternative). | `k_max = 64`, Trace | CDA-11, CDA-20 |
| **R3-RGX-33..43** | Blow-up register findings (Section 15): iteration APIs not proven linear (33), `k_static` interval criterion (34), PRE-07 versus CDA-18 (35), eager DFA cap (36), cache bytes (37), output limits (38), `m_cda` bound statement (39), clone memo/reorder/digest bounds (40), RM per-job budgets and `pyre` opt-in (41), DIV-15 duplicate (42), `\X` parity back-scan (43). | see Section 15.1 and 15.2 | GEN-03, CDA-06, CDA-09, PRE-07, DFA-19, CLONE-25 |
| **R3-RGX-44** | `max_work_per_byte` (default `65 536`, RGX-BMB-07) rejects patterns with more than about 16 000 leaf positions or huge sparse counters in `StrictLinear`; pure literal alternations are exempt (Aho-Corasick for any count). | rejection is a compatibility trade-off against an explicit time constant | BMB-07 |
| **R3-RGX-45** | Backward all-matches mode: **DECIDED 2026-11-13** (owner): counter-free programs only; every other unbounded program and every stream uses the forward rescan with `rescan_budget = 4 * L + 4096` and the deterministic `ERR_RE_COST_BUDGET_EXCEEDED`. | decided | BMB-02, BMB-03 |
| **R3-RGX-46** | Defaults of the new caps: `k_hard 65536`, `cache_bytes 64 MiB`, `memo_cap 65536`, `reorder_cap 64 MiB`, `job_max_clones 8`, `cost_per_byte 64`, `max_rm_members 16`, `max_output_bytes 8 * L + 16 MiB`, `max_template_expansion 4096`, `compile_work_budget`. | engineering proposals | BMB-* |
| **R3-RGX-47** | Single-token capture-free look-around as FSA assertions (no `RecurrentMemory` needed): changes support-matrix rows 21 and 22 for that sub-case. | adopted | BMB-17 |
| **R3-RGX-48** | Capture trace: `O(len)` time with `O(sqrt(len))` space (adopted) versus `O(len log len)` time with `O(log len)` space. | sqrt space | BMB-15 |
| **R3-RGX-50** | Backward all-matches mode counter lowering and epsilon-cycle cut: **DECIDED 2026-11-13** (owner): restrict to counter-free programs; the lowering text is withdrawn, the cycle cut is kept with the simple argument of RGX-BMB-02 (counter-free case only). | decided | BMB-02 |
| **R3-RGX-51** | Companion reverse lane defaults: `crl_theta = 2`, `crl_c = 4096`, `crl_min_remaining = 262144`, `crl_speed = 4`, `crl_max_arms = 3`, `crl_density_window = 16`, rings of 8 messages, block size formula. | engineering proposals | CRL-03, 08, 09, 11 |
| **R3-RGX-52** | `companion_lane` defaults to on for eligible programs (owner agreed in chat; the default value is an engineering choice). | on | CRL-18, 20 |
| **R3-RGX-53** | Chunk-local iterations of a clone never arm a lane; only the coordinator's sequential iteration and repair do. | adopted | CRL-19 |
| **R3-RGX-54** | Machine-dependent limits (memory budget from free RAM, `k_cap` from detected SIMD) are **not implemented** (they would make results non-portable); an opt-in `Machine` profile recorded in the result is the possible exception. | not implemented | AK-08 |
| **R3-RGX-55** | Defaults of the adaptive-k function (`phi`, `M_aux`, `grow_hi 3/4`, `shrink_lo 1/8`, `hold 4096`, `K_ABS 2^20`, `target_size 2^32`). | engineering proposals | AK-02..06 |
| **R3-RGX-56** | `k_cap` is non-increasing in the declared target size (auxiliary memory grows with `L_decl`). | adopted | AK-04 |
| **R3-RGX-57** | Defaults of the adaptive spawn function (payoff constants, weights, windows, buckets, hysteresis). | engineering proposals | AS-04..08 |
| **R3-RGX-58** | Admission control for the number of simultaneously running jobs (coordinators are not bounded by the clone limits). | left to the host controller | AS-09 |
| **R3-RGX-59** | Timing side channel of the per-tenant spawn denials and the recency discount. | counters per tenant only | AS-07 |
| **R3-RGX-60** | **Is backtracking allowed beyond FROZEN patterns?** | **ANSWERED** (2026-11-14): only frozen-set fragments (including learned and certified ones), the bounded trial and the CONV lane under its certificate or tiny-input guard | FRZ-01, LRN-01, CONV-01 |
| **R3-RGX-61** | Defaults of the FROZEN function (`k_la 1`, `gamma 2`, `kappa 4`, `u_max 6`, `bt_memo_cap`, `rm_cache_cap`, `bt_backref_cap 4096`, `frozen_mode Catalog`). | engineering proposals | FRZ-02..19 |
| **R3-RGX-62** | FROZEN catalog v1 content and the rule that a pattern outside the set is never routed (`frozen_mode = Analyzed` is the opt-in). | the catalog is the seed set of the learned set; learning adds fragments after the static gate | FRZ-05, LRN-04 |
| **R3-RGX-63** | Learner defaults: quorum `N_q = 3` qualified tenants, `J_q = 8` jobs over `2` epochs, `4` counted jobs per tenant, `tenant_min_age = 16` epochs, epoch size `4096` submissions, admission delay modulus `8`, submission rate limits, capacities (`65 536` entries global, `1024` per tenant). | engineering proposals | LRN-19, 22, 28 |
| **R3-RGX-64** | Trial and admission thresholds: `trial_floor = 2^22`, `trial_tau = 4`, `rho_adm = 4` (seed entries `8`). | engineering proposals | LRN-15, 19 |
| **R3-RGX-65** | Ranking: weights `30/25/25/10/10`, damping `0.85`, recency half-life `8` epochs, `24` fixed iterations, TrustRank teleport mix `1/2 + 1/2`. | engineering proposals | LRN-26, 27 |
| **R3-RGX-66** | Snapshot signature algorithm and key custody (public-key signature in the engine, HMAC-SHA-256 only in the vectors), sealed monotonic counter, which registered file service persists the image, BLAKE3-128 for fragment hashes. | as described; no SYNC-GATE of its own | LRN-03, 05 |
| **R3-RGX-67** | Hybrid execution: the BT lane on one fragment inside a CDA program. | not provided; a hit in a non-eligible program routes to the CDA | LRN-14 |
| **R3-RGX-68** | Equivalence of the engine-independent model meter `(p_end + 1) * W` with the existing RM cost counter of RGX-RMM-*. | the meter decides budget errors; RM keeps its counter for its own steps | LRN-32 |
| **R3-RGX-69** | Reverse-lane learning defaults: `crl_worth = 4`, `NOT_WORTH` TTL `8..64` epochs with doubling, `crl_lanes_max = 2`, eager arm only when the whole program passes the static eligibility. | engineering proposals | LRN-CRL-05, 10, 13 |
| **R3-RGX-70** | Certificates of `CRL_LKA` entries and the hint-only role of `SWL` entries. | static analysis only; hints change speed | LRN-CRL-03, 08 |
| **R3-RGX-71** | CONV defaults: `conv_tiny_len = 4096`, `conv_tiny_ops = 256`, `conv_kappa = 4`, `conv_stack_cap = 2^20`, `route_margin = 1.25`. | engineering proposals | CONV-06, 07, 12 |
| **R3-RGX-72** | Cost-model constants (`S_cda = 4096 + 64 nodes + ...`, `S_conv = 8 ops`, prefix factors `16/4/1`, rerun term) and default weights `(1, 1, 16)`. | engineering proposals, calibrated by the learned gains | CONV-10, 11 |
| **R3-RGX-73** | Exploration: `explore_rate = 1/32`, cap `3 %`, uncertainty band `2.5`; on by default? | on, capped, deterministic PRF | CONV-21 |
| **R3-RGX-74** | Python-dialect corners excluded from CONV (nullable unbounded loops, look-behind, conditionals, atomic and possessive forms, `\K`). | excluded; RM path unchanged | CONV-16, 31 |
| **R3-RGX-75** | Lazy compilation for one-shot calls and the compile-cache sizes (`4096` entries, `16 MiB`, quota `256`). | as described | CONV-15, 25 |
| **R3-RGX-76** | What a tenant and a job are, account age and the new-tenant rate limit (host-defined); without them the quorum and sybil rules of RGX-LRN-22 reduce to per-process identities. | host provides `tenant_token`, `job_token`, `tenant_age` | LRN-22, 24 |
| **R3-RGX-49** | `pyre.compile` enables RM by default (`rm <- true`), an exception to the opt-in rule RGX-RMM-17(3). | explicit parameter, default true | BMB-17 |

---

# 13. SELF-CLONING, PARTITIONING AND GRACEFUL DEGRADATION

This section is the normative account of how one compiled pattern (`Pattern`, `BytePattern`, `PatternSet` / `RegexSet`, `CompiledRegex`) may **clone itself** to process a large haystack, many haystacks or a stream in parallel, and how the clones **degrade themselves gracefully** when the load, the host or a fault asks for it. It keeps the hard invariant of RGX-ASY-06 and states it as RGX-CLONE-02: **the observable result never depends on the number of clones.** The section is placed after the open questions to keep the numbering of Sections 1-12 stable. Rule ids `RGX-CLONE-nn`; names reused from the execution engine and memory-safety documents (`$vetra_host_ctrl`, `$got_shard_clone`, `$tc`, `$worker_pool`, `$clone_warm_pool`, `$clone_despawn_solo_wm`, `$clone_despawn_cooldown_ms`, PB-FCFE, `$rate_limiter`, `$traffic_controller`, `__pipeline__`) keep their meaning there.

## 13.1 Scope, definitions and the hard invariant

- **RGX-CLONE-01** (MUST) **Definitions.** The **host image** of a program is its immutable compiled form (AST facts, NFA, UTF-8 automata, byte classes, prefilters, DFA seed tables) held once per host by the singleton `$vetra_host_ctrl`. A **clone** is an asynchronous worker (a `$micro_routine` of a `$worker_pool`, scheduled under `$tc`) that executes searches over the host image with private mutable state. The **coordinator** is the routine that owns the job (the caller's routine or the `AsyncRegexEngineFSM` job); it never blocks waiting for clones (RGX-CLONE-10). A **chunk** is a half-open byte range `[c_i, c_{i+1})` of one haystack (RGX-CLONE-18). **`Search(p, adv)`** is the pure function of RGX-CLONE-24. `parallel` operations are the `*_parallel` entry points of library 17; every sequential entry point stays valid and unchanged.
- **RGX-CLONE-02** (MUST) **HARD INVARIANT.** For every program, haystack, search start, flags, limits and **every clone count `1..N` and every partition the planner or a test can produce**, the matches, their spans, the captures, the order of delivery, the errors (variant, offset, message) and the diagnostics of a parallel call are **identical** to those of the single-clone sequential call. An implementation that cannot guarantee this for a program MUST NOT clone it (RGX-CLONE-15). The only declared exceptions are those of cancellation (RGX-CLONE-50) and the `ParallelStats` counters, which are not results.
- **RGX-CLONE-03** (MUST) **What may depend on the clone count:** latency, throughput, memory in use, the timing of delivery (never its order), `ParallelStats`, telemetry, the `$std::log` events of RGX-CLONE-53. **What may not:** everything of RGX-CLONE-02, the cost and exhaustion point of an RM search (RGX-RMM-11), the strategy-independent results of RGX-ASY-06.
- **RGX-CLONE-04** (MUST) **Policy-driven, never mandatory.** Cloning is chosen by the planner from the policy of RGX-CLONE-42 and the triggers of RGX-CLONE-40; `ParallelMode::Off` (and every call below the input threshold, RGX-CLONE-40) runs on one clone with the sequential algorithm; the default mode is `Auto`. A user never names, creates or destroys a clone and never touches `__pipeline__` (RGX-CLONE-10, RGX-CLONE-12).

## 13.2 The clone model: shared image, copy-on-write state, caches

- **RGX-CLONE-05** (MUST) **Shared immutable program.** The host image is mapped **read-only** into every clone (`Send + Sync`, RGX-ASY-12): the AST facts, the NFA and counting instructions, UTF-8 automata, byte-class map, prefilter tables and the **DFA seed tables** (RGX-CLONE-08). No clone ever writes to an image page; a write attempt is a capability fault (the existing `$vmem` trap), not a data race.
- **RGX-CLONE-06** (MUST) **Per-clone mutable state** (all private, none shared): PikeVM thread lists and the VRM entry buffers (RGX-CNT-09), capture buffers, RM interned signatures and stacks (RGX-RMM-14), lazy-DFA caches (RGX-CLONE-08), reverse-DFA caches, scan cursors, the clone's memo of chunk-local searches (RGX-CLONE-25) and its output buffer. They are carved from the clone's slab of `$clone_warm_pool` and placed in `$vmem` tiers: caches and VRM buffers in `$vmem.$tier0_cache` (spilling to `$tier2_dram`), memos and output in `$vmem.$tier2_dram`, haystack views in `$tier2_dram` or a file mapping in `$tier5_storage`; clone-private buffers are `secure_zero`ed on despawn (memory-safety 9.4).
- **RGX-CLONE-07** (MUST) **Copy-on-write from the host singleton.** Clone state that starts non-empty is created **copy-on-write** from the host singleton: the DFA seed pages, the prefilter scratch templates and the zero-filled templates of the thread lists are mapped shared; the first write by a clone copies the page into the clone's slab (`__vetragot__` re-anchor, no write reaches the host image or a sibling). A clone created from the warm pool therefore costs a pointer flip, not an allocation (execution engine 5.9, memory-safety 9.7).
- **RGX-CLONE-08** (MUST) **Cache rule: per-clone private caches over a frozen seed; no shared mutable cache.** Each clone owns a **private** lazy-DFA cache, seeded copy-on-write from the host's **frozen seed** (a snapshot of hot states, immutable once published, epoch-numbered). A **sharded shared mutable cache** is **forbidden**: it would need atomics or locks on the fill path (violating RGX-ASY-02), and cache-local state ids, clear counters and thrash decisions would become schedule-dependent. **Determinism consequences:** state *ids* and clear counters are clone-local and never leave the clone; states cross clones only by their **canonical identity** (the triple of RGX-DFA-01: ordered NFA list, look-behind flags, look-ahead requirements), compared exactly (a 128-bit digest is a lookup key, never a proof of equality); filling is a pure function (RGX-DFA-11) so every clone computes the same transitions; thrash fall-through (RGX-DFA-17) is per clone and changes no result (RGX-LAD-01). Hence results, and the error of any search, are independent of which clone ran it.
- **RGX-CLONE-09** (MUST) **Cache harvest.** At scale-down (RGX-CLONE-45) the coordinator MAY **harvest** clone caches into a **new frozen seed epoch**: the union of the clones' states ordered by (visit count descending, canonical digest ascending), truncated to `dfa_size_limit`, published by one atomic release store (not a gate: a pure publication of an immutable value, RGX-ASY-02). Harvest only speeds up later jobs; running clones keep the seed they started with; results never depend on it.
- **RGX-CLONE-10** (MUST) **Creation is ASYNC.** Clone creation is a request enqueued (lock-free MPSC) to `$vetra_host_ctrl`, answered through a `$handle`; the host grants a lease from `$clone_warm_pool`; the coordinator **never waits**: it starts or continues the job on the clones it already has, including itself, and attaches new clones as they become `working` (work-conserving, RGX-CLONE-26). The only synchronous gates on the path are those that already exist and are minimal: the `__pipeline__` waitlist slot commit of the job (RGX-ASY-02, RGX-FSM-18) and the `$stmac` state-pointer commit of each machine step (RGX-FSM-04); the regex subsystem adds **no new gate**. The user never touches `__pipeline__`.
- **RGX-CLONE-11** (MUST) **Tenancy.** A clone belongs to the tenant (`task_namespace_id`) of the job's owner; its memory is charged to that tenant (RGX-CLONE-43). The host image of a program is shared across tenants only if it was published as `@shared_immutable` under the tenant ACL (memory-safety 9.5); clone state is never shared across tenants.
- **RGX-CLONE-12** (MUST) **Clone identity and assignment.** A clone has a dense `clone_id: u32` unique within the job. The assignment of chunks to clones is a scheduling decision, is **not observable** and MUST NOT influence any result; chunks are dispatched in PB-FCFE order (RGX-CLONE-44).

## 13.3 Parallel-safety classes

- **RGX-CLONE-13** (MUST) **Planner facts.** The analysis stage (RGX-AST-04) adds: `barrier_bytes` (the set of bytes that **no** match can contain: the complement of the union of every byte consumed by any instruction; assertions consume nothing), `line_closed` (`\n` is in `barrier_bytes`), `ctx_back` (`max(required_lookbehind, 4)` bytes), `ctx_ahead` (bytes beyond a match end an assertion can read: `1` scalar for `$`, `\b`, `\z`; `0` otherwise), `needs_unbounded_context` (true for `\X`, which depends on an unbounded run of regional indicators; cuts are moved to grapheme-safe positions, RGX-BMB-24), `max_len` (RGX-AST-04, `infinity` allowed), `has_G` (the program contains `\G`) and, from Sections 7.10 and 7.14, `has_rm_construct`, `rm_poly`, `counter_deterministic`. They are conservative (an over-approximated `max_len`, an under-approximated `barrier_bytes` are safe).
- **RGX-CLONE-14** (MUST) **Parallel-safe programs.** A program is **parallel-safe** (class `PS`) iff it is regular (RGX-SUP-07) or `rm_poly` under RGX-RMM-20, has no `\G`, and every operation it is asked to perform has a rule in 13.6. Parallel-safe are: literal / prefilter+verify programs (rungs 1-2), lazy-DFA and one-pass programs, PikeVM and VRM programs with counting states (RGX-CNT-*), the divergent SIME/MIME accelerators **inside** a clone, `LeftmostLongest`, programs with captures (captures are resolved per accepted match, RGX-CLONE-34), programs with `^ $ \A \z \Z \b \B \b{start} \b{end}` (context is real, RGX-CLONE-21), `\X` (shared-haystack mode only), `PatternSet` of FSA members, and the Python dialect (RGX-CLONE-39). Sub-classes: `PS_LINE` (`line_closed`: no match crosses a newline: chunks are independent, no repair), `PS_SHARED` (needs the real haystack for context, copy mode refused), `PS_COPY` (bounded `ctx_back`/`ctx_ahead`/`max_len`: may run on copied windows).
- **RGX-CLONE-15** (MUST) **Programs that MUST degrade to one clone** (class `SEQ`; they run the sequential algorithm on one clone, exactly as without cloning), with the rule that forces it: **(a)** programs with a **back-reference** (RGX-SUP-08, RGX-GRM-13: the signature makes `Search` start-dependent through the VRM budget, RGX-RMM-20); **(b)** every other **RM program** unless `rm_poly` and `cost_budget >= rm_cost_ceiling` (RGX-RMM-20) (the **former bounded-backtracker programs**); **(c)** programs with `\G` (RGX-SUP-09: its meaning depends on the start of the current search); **(d)** constructs the rule book rejects (`\K`, recursion, verbs, branch reset, callouts; conditionals in the default dialect: RGX-SUP-03, RGX-SUP-12) never reach the planner (they fail at compile time); an opcode the planner does not know is `SEQ` (RGX-CLONE-16); **(e)** **context-dependent anchors without context bytes**: a program with `^` under `Multiline`, `\b`, `\B`, `\b{..}`, look-behind or `\X` run in **copy mode** whose window lacks the required `ctx_back`/`ctx_ahead` bytes, and `\X` in any copy mode (RGX-CLONE-21, RGX-FSM-15); **(f)** **ReDoS-guarded programs**: a forced `Engine::RecurrentMemory` run, a search whose rung-5 run tripped `cost_threshold_tripped`, and any program the caller forced onto one engine with side effects on counters (`Engine::OnePass` is anchored only) (RGX-RMM-16, RGX-LAD-05); **(g)** a stream with `strict` window overflow and a haystack below the threshold of RGX-CLONE-40; **(h)** a clone count `1` granted by the host (RGX-CLONE-47); **(i)** a program routed to the **FROZEN lane** (its backtracking stack is sequential: one clone per haystack, batches may still use clones, RGX-FRZ-13).
- **RGX-CLONE-16** (MUST) **Fail-safe and `Require`.** The planner proves a program `PS` from facts; if a fact is missing, stale or unknown the program is `SEQ`. Under `ParallelMode::Require` a `SEQ` program is `ERR_RGX_NOT_PARALLEL_SAFE`; under `Auto` it silently runs sequentially and `ParallelStats.degraded_reason = NotParallelSafe`.
- **RGX-CLONE-17** (MUST) **Barrier bytes and line-closed programs.** If `barrier_bytes` contains a byte `b`, no match span contains `b`; a cut placed immediately **after** an occurrence of `b` therefore cannot be straddled by any match, and a match-free boundary gives independent chunks (no repair). `line_closed` holds whenever `\n` is a barrier byte, which is the case for every pattern whose `.`, classes and escapes cannot match `\n` (no `s` flag, no `\s`, `\R`, `\n`, `[^x]`).

## 13.4 Partitioning a haystack

- **RGX-CLONE-18** (MUST) **Chunks and ownership.** A partition of a haystack of `n` bytes is `0 = c_0 < c_1 < ... < c_k = n`; chunk `i` is `[c_i, c_{i+1})`. A match **belongs to the chunk that contains its start**; an empty match at position `p` belongs to the chunk containing `p`, and the empty match at `n` belongs to the last chunk. A chunk is **responsible** for the matches that belong to it; it MAY read bytes outside its range (context before, run-out after, RGX-CLONE-21, RGX-CLONE-23).
- **RGX-CLONE-19** (MUST) **Cut positions.** In **text mode** every cut is moved **forward** to the next scalar boundary (at most 3 bytes; a cut that reaches `n` is dropped); a cut never lies inside a UTF-8 scalar (RGX-SEM-08); chunks of zero length are dropped. In **byte mode** with Unicode atoms off (`(?-u)`) a cut may be at any byte; with Unicode atoms on (`(?u)`) it is moved to the next position where a well-formed scalar starts (RGX-UNI-06). A requested cut inside a scalar is therefore never an error (TV-P24, TV-P25, TV-P27).
- **RGX-CLONE-20** (MUST) **Preferred cuts (efficiency only; correctness never depends on them).** Within a slack of `min(chunk_bytes / 8, 64 KiB)` after the nominal cut the planner prefers, in this order: (1) for a `line_closed` program the position right after the first `\n` (or other barrier byte) - the chunks are then independent (RGX-CLONE-17); (2) when the program has multiline anchors (`(?m)^`, `(?m)$`, `\A`-free line assertions) the position right after `\n`; (3) when it has word-boundary assertions a position whose previous and next scalar are both non-word; (4) when it has look-behind of length `L` a position that leaves `ctx_back` bytes available. If no preferred position exists in the slack the nominal (scalar-aligned) cut is used.
- **RGX-CLONE-21** (MUST) **Context bytes and the two modes.** **Shared mode** (the haystack is one immutable buffer mapped read-only by all clones: the default for in-memory haystacks and files): every assertion sees the whole text exactly as RGX-SEM-05 requires, so `^`, `\b`, look-behind, `$` and `\X` need no copying. **Copy mode** (haystack parts live in another memory domain or host, GPU `$tier1_vram`, a stream, a remote shard): the clone receives the window `[c_i - ctx_back, c_{i+1} + runout)` and a chunk whose program has `needs_unbounded_context` or whose window cannot supply `ctx_back`/`ctx_ahead` is refused (class `SEQ`, RGX-CLONE-15(e)). The first byte of the window is a scalar boundary; the carry rule of RGX-ASY-09 is the same rule.
- **RGX-CLONE-22** (MUST) **Chunk size selection.** `chunk_bytes = clamp(align_up(max(ceil(n / (clones * oversubscribe)), min_chunk_bytes), 64), min_chunk_bytes, max_chunk_bytes)` with `align_up` to 64 bytes (a cache line) and then to the scalar rule of RGX-CLONE-19; the defaults are `min_chunk_bytes = 262 144` (256 KiB, fits L2 with the transition table, engine 11), `max_chunk_bytes = 64 MiB`, `oversubscribe = 4` (four chunks per clone for load balancing under work stealing). An explicit `ParallelPolicy.chunk_bytes` overrides the formula but not the floor `4096` (RGX-CLONE-42). TV-PS01..TV-PS08 are examples.
- **RGX-CLONE-23** (MUST) **Run-out and overlap windows.** A chunk-local scan MAY read beyond `c_{i+1}` to finish a match that starts in the chunk. For a program with finite `max_len` the **overlap window** is `max_len - 1 + ctx_ahead` bytes: every match that starts in the chunk lies wholly inside `[c_i, c_{i+1} + max_len - 1 + ctx_ahead)`, so the local result is complete. For `max_len = infinity` the run-out is bounded by `runout_limit` (default `max(4 * chunk_bytes, 1 MiB)`); a scan that would exceed it **truncates the chunk's trace** at the last completed search (RGX-CLONE-25) and the coordinator completes the rest (RGX-CLONE-26): truncation is always safe.

## 13.5 Algorithms that keep leftmost-first correct across chunk boundaries

- **RGX-CLONE-24** (MUST) **`Search` is a pure function; memo intervals.** For a program, a haystack and a dialect, `Search(p, adv)` is the leftmost-first (or leftmost-longest) match with start `>= p` found by one search call (RGX-SEM-05), where `adv` is the `must_advance` bit of the Python dialect (always `false` in the default dialect; RGX-PYC-07). It depends only on `(program, haystack, p, adv)`. **Interval lemma:** if `Search(p, adv_p) = m` with start `s` (or `None`, `s = infinity`), then for every `q` with `p < q <= s`, `Search(q, any) = m` - except when `m` is empty, `q = s` and `adv_q` is set (the empty match at `q` is rejected) - and for `q = p` the answer is `m` when `adv_q = adv_p`, or when `adv_p = false`, `adv_q = true` and `m` is not the empty match at `p`. *Proof:* no start in `[p, s)` has a match, so the leftmost start `>= q` is `s`; the priority order among matches starting at `s` does not depend on `p`.
- **RGX-CLONE-25** (MUST) **Chunk-local iteration and truncation.** For chunk `[a, b)` a clone runs the iteration of RGX-SEM-07 (or RGX-PYC-07) starting at `pos = a`, `adv = false`, with `Search` read through the real haystack (context from the whole text) and records every call as a **memo entry** `((pos, adv) -> match | None)`. It stops when `Search` returns `None` or a match with start `>= b`. A clone MUST truncate its trace when it holds `memo_cap` entries (default `65 536`, RGX-BMB-19) and MAY **truncate** it at any other completed call (run-out budget, cancellation, a lost clone, a safepoint of RGX-CLONE-45); a truncated or missing trace is always completed by the coordinator.
- **RGX-CLONE-26** (MUST) **Ordered merge and repair (the `find_all` algorithm).** The coordinator runs the **sequential iteration of RGX-SEM-07** (default dialect) or RGX-PYC-07 (Python dialect) over `(pos, adv, last_end)`, but obtains each `Search(pos, adv)` from the clones' memo entries by the interval lemma when an entry covers `(pos, adv)` (a **hit**) and **computes it itself** otherwise (a **miss**, the *repair*). Because every memo entry is an exact value of the pure function `Search`, the output is by construction the sequential output; clones only change the cost. Consequences, stated as the ordered merge rule: (a) a match found in an earlier chunk that **extends into the next chunk suppresses every match that starts inside it** - the coordinator's `pos` jumps to the match end and entries that start before `pos` are not used; (b) the **earliest start wins**: `Search(pos)` returns the smallest start `>= pos`; (c) **tie-break**: among matches with the same start the leftmost-first priority (or the longest span under `LeftmostLongest`) of RGX-SEM-02/03 decides, never the chunk index or the clone that found it; (d) no match is reported twice and delivery is in ascending start order (RGX-TST-09); (e) the coordinator waits for chunk `i` only when `pos` reaches it, and **steals** the chunk (cancels it in the queue and runs it inline) when its clone has not produced entries yet.
- **RGX-CLONE-27** (MUST) **Empty matches in the merge.** In the default dialect the coordinator applies RGX-SEM-07 verbatim: an empty match whose end equals `last_end` is discarded and `pos` becomes `end + 1` scalar; for a chunk that starts at a cut equal to the previous match end, an empty match at the cut is **discarded** exactly as it is in the sequential run (TV-P17, TV-P19, TV-P20); the empty match at `n` is reported once unless adjacent. In the Python dialect the memo key contains `adv` and the interval lemma of RGX-CLONE-24 applies (TV-R01..TV-R07).
- **RGX-CLONE-28** (MUST) **Cost bound and mispredict degradation.** Let `W_seq` be the work of the sequential run. The parallel work is at most `2 * W_seq + O(k)` (each byte is scanned once by a chunk-local search and at most once more by a repair), and the elapsed time at most `W_seq + O(k)` plus the parallel phase. The coordinator tracks `repair_ratio = repaired_bytes / scanned_bytes` over a sliding window of `8` chunks; when it exceeds `repair_ratio_max` (default `0.25`) the job scales down to one clone (`degraded_reason = Mispredict`, RGX-CLONE-45). Results are unaffected.
- **RGX-CLONE-29** (MUST) **Speculative DFA state-transition composition (parallel prefix).** For **DFA-class** operations without restarts - `is_match`, `shortest_match`, the end of the first match, `PatternSet` membership - a chunk is run as **lanes**: from the **start-state class** that matches the real previous byte (the five classes of RGX-DFA-05) and from a bounded set of speculated boundary states (the states seen at that boundary by earlier searches, at most `compose_lanes = 16`, plus sampled states). Lane `q` of chunk `j` yields the **transition map** `F_j(q) = (q', last_match_end, dead_at)` over **canonical states** (RGX-CLONE-08). Lanes that reach the same canonical state at the same position **coalesce** and are run once; every `4096` bytes the lane records a state digest as a **coalescence checkpoint** and keeps only the last `64` (RGX-BMB-21). The coordinator composes the maps in chunk order (`s_{j+1} = F_j(s_j)`), which is **associative**, so complete maps compose in `O(log k)` rounds (parallel prefix); when `s_j` is not a lane of `F_j` the coordinator **repairs**: it runs the chunk from `s_j` until the running state equals a lane's recorded digest at a checkpoint (coalescence), then takes the rest of that lane's result (matches recorded before the checkpoint come from the repair, those after it from the lane). The result is a function of the DFA alone and equals the sequential scan (RGX-DFA-11). Counter sets cross chunks as affine maps (RGX-CNT-23).
- **RGX-CLONE-30** (MUST) **RM programs are not split.** A program with `has_rm_construct` is never chunk-split unless `rm_poly` and `cost_budget >= rm_cost_ceiling` (RGX-RMM-20); otherwise it runs whole-haystack on **one clone** (the cost and exhaustion point of RGX-RMM-11 must be those of the sequential run).
- **RGX-CLONE-31** (MUST) **Multi-haystack batches.** A batch of haystacks is **embarrassingly parallel**: each haystack is searched **whole** by one clone (or chunked when it is itself large and `PS`), results are returned in **input order**, and each element equals the result of the individual call, including its error (a failing element does not change the others). RM and `SEQ` programs are therefore allowed in batches (each haystack is one whole search). Anchors and context never see another haystack of the batch (TV-Q05).
- **RGX-CLONE-32** (MUST) **Start recovery (reverse scan retired, RGX-BMB-04).** The default path takes the start from the `origin` of the winning thread; the following reverse-scan text applies only inside the capped accelerator: when an end `e` of the leftmost-first match is found by a DFA scan (a composed scan of RGX-CLONE-29 or a chunk-local search), the start is recovered by the **reverse DFA run backwards from `e`** over the real haystack (RGX-DFA-18), **across chunk boundaries** into earlier chunks, bounded below by the current `pos` and, for finite `max_len`, by `e - max_len`; its result is the smallest start at which a match state is observed. The reverse scan reads the shared haystack (shared mode) or the window's `ctx_back + max_len` bytes (copy mode); a start outside the window makes the chunk `SEQ`.
- **RGX-CLONE-33** (MUST) **Streaming.** For `StreamMatcher` / `regex_find_stream` chunk scanning MAY be pipelined across clones: a clone scans chunk `j` speculatively from the start-state class of the previous byte (the carry window), the coordinator owns the single `regex_stream_fsm` and verifies the true resume state of RGX-FSM-12 against the speculation (state equality of canonical identity at the first checkpoint, else repair), and **emits in order** (finality rule of RGX-FSM-14 is evaluated only by the coordinator, in the `emitting` state). The retained state is exactly that of RGX-FSM-12 plus the VRM entries of RGX-CNT-33; partition invariance (RGX-FSM-13) and the error of an overlong match (RGX-ASY-10) are unchanged.

## 13.6 Operations

- **RGX-CLONE-34** (MUST) **`find_iter` / `find_all` / `captures_iter`.** Spans by RGX-CLONE-26; **captures** are resolved only for **accepted** matches, in a second parallel phase over the accepted matches (embarrassingly parallel, results written to disjoint output slots in match order): RGX-LAD-06 on `[start, end]` per match.
- **RGX-CLONE-35** (MUST) **`replace_all` / `sub`.** Spans by RGX-CLONE-26, then templates are expanded per match in parallel into **length-first** buffers (a pass that computes each replacement length, an exclusive prefix sum, a pass that writes into disjoint ranges of the output), so the output is byte-identical to the sequential `sub`; the callback form `sub_func` is **not** parallelised (a user callback is run sequentially in match order on the caller's clone). `count` limits the number of replacements exactly as RGX-SEM-09: the coordinator stops at the first `count` matches in order and cancels the work beyond them (RGX-CLONE-50).
- **RGX-CLONE-36** (MUST) **`split`.** Spans by RGX-CLONE-26, pieces by RGX-SEM-09 (`max_split` stops the merge at the `max_split`-th match, the remainder is the tail, `x*` over `"axb"` is `["", "a", "b", ""]`); in the Python dialect empty matches split (RGX-PYC-22).
- **RGX-CLONE-37** (MUST) **`is_match`, `find`, `shortest_match`.** `is_match` is true iff some chunk finds a match (any chunk's `Search` result is a real match): the first success cancels the other chunks; `false` requires every chunk, including truncated ones after repair, to report none. `find` equals `Search(0)`: the earliest chunk's result wins, `shortest_match` uses the composition of RGX-CLONE-29. The reported value is independent of which clone succeeded first.
- **RGX-CLONE-38** (MUST) **`PatternSet` / `RegexSet`.** The multi-pattern DFA of RGX-LAD-09 is composed by RGX-CLONE-29 (membership sets are unioned in chunk order, a set is a monotone union so order does not matter); RM members are run whole (RGX-CLONE-30) and may be placed on different clones per member.
- **RGX-CLONE-39** (MUST) **Python dialect.** `Dialect::PythonRe` programs are `PS` when their constructs are (RGX-PYC-31; `\X` cuts only at grapheme-safe positions, RGX-BMB-24); the memo key includes `adv`; `pos`/`endpos` of a call define the haystack window `[pos, endpos)` of the job (assertions see the real text before `pos` and nothing after `endpos`, RGX-PYC-26) and chunks are cut inside it; a `Scanner` is single-use sequential.

## 13.7 Triggers and policy

- **RGX-CLONE-40** (MUST) **Triggers.** The planner clones a job only when all hold: the program is `PS` (RGX-CLONE-14); the work estimate `n` (haystack bytes, or the batch total) is at least `min_parallel_bytes` (default `4 MiB`, the preemption threshold of RGX-ASY-05) or the batch has at least `min_parallel_haystacks` (default `8`) elements; the `$tc` telemetry allows it: `os_pressure` below `os_pressure_max` (default `160` of `255`), the clone pool has spare capacity, and the job's queue depth `Depth` (chunks waiting) exceeds `theta`; and the policy mode is not `Off`. Otherwise the job runs on one clone.
- **RGX-CLONE-41** (MUST) **Elastic clone count (demand signal; the limit is `clone_cap`, RGX-AS-01).** The target clone count is the elastic pool formula of the runtime: `clones = min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` with `Depth / theta` rounded up to at least `1` (so `clones >= Pool_base`), `Pool_base = min_clones`, `Pool_max = min(max_clones, clone_max_per_host, tenant_max_clones)` and `theta = 8` chunks per clone by default; spawning doubles (`n -> min(2n, Pool_max)`) when the EWMA of the queue fill is at least `0.75` and rising (memory-safety 9.7), de-spawning halves (RGX-CLONE-46). TV-PS09..TV-PS14 are examples.
- **RGX-CLONE-42** (MUST) **`ParallelPolicy`** (library 17.1): `mode: ParallelMode {Off, Auto, Require}`, `min_clones` (default `1`), `max_clones` (`0` = automatic), `min_parallel_bytes`, `min_parallel_haystacks`, `chunk_bytes` (`0` = automatic; floor `4096`), `min_chunk_bytes`, `max_chunk_bytes`, `oversubscribe`, `runout_limit`, `clone_memory_budget` (default `16 MiB` per clone), `tenant_max_clones` (default `8`), `job_max_clones` (default `8`), `memo_cap` (default `65 536`), `reorder_cap` (default `64 MiB`), `priority` (`u8`, default `128`), `idle_timeout_ms` (default `500`), `repair_ratio_max`, `theta`, `verify: VerifyMode {None, Sampled, Full}`, `fallback: FallbackPolicy {Sequential, Fail}`, `drain_deadline_ms` (default `50`). A policy with `min_clones > max_clones`, `oversubscribe == 0`, `chunk_bytes` in `1..4095` under `Require`, or `min_chunk_bytes > max_chunk_bytes` is `ERR_RGX_PARALLEL_POLICY_INVALID` (below the floor under `Auto` the value is raised to the floor and `ERR_RGX_PARTITION_TOO_SMALL` is reported only under `Require`).
- **RGX-CLONE-43** (MUST) **Caps and budgets (dynamic, RGX-AS-01..13).** The clone count is bounded by the dynamic `clone_cap(job)` whose hard ceilings are the **per-job cap** `job_max_clones`, the **per-tenant cap** `tenant_max_clones` (weighted fair share, RGX-BMB-20), the planning check of RGX-BMB-19, the **host cap** `clone_max_per_host = min(16, physical_cores / 2)` and the **per-clone memory budget** `clone_memory_budget`: a clone whose private state (caches, VRM, memo, output) would exceed it is not created (`Auto`: fewer clones, `degraded_reason = MemoryBudget`; `Require`: `ERR_RGX_CLONE_BUDGET_EXCEEDED`). A host that grants fewer clones than `min_clones` is `ERR_RGX_CLONE_SPAWN_FAILED` under `Require` and a silent degradation otherwise (`SpawnDenied`, `TenantCap`).
- **RGX-CLONE-44** (MUST) **Priority, pacing and fairness.** Chunk tasks are dispatched on the `$worker_pool` in **PB-FCFE** order (the job's `priority`, then FIFO); the `$rate_limiter` paces dispatch under CPU/bandwidth pressure (the job waits in `rate_throttled`, RGX-FSM-18); `$spec_predict` MAY pre-arm the next chunk's DFA rows; all three are **semantically inert** (RGX-ASY-16).

## 13.8 Self-graceful degradation

- **RGX-CLONE-45** (MUST) **Scale-down protocol** (coordinator state `draining`, clone state `draining`, Section 8.8/8.9): (1) the coordinator **stops dispatching** chunks to the clones that are to leave (it selects the most recently spawned half, memory-safety 9.7); (2) each such clone **finishes or checkpoints its current search at a safepoint** (the next `256 KiB` boundary or the end of the current `Search` call, whichever is first; a search that cannot finish within `drain_deadline_ms` is truncated, RGX-CLONE-25); (3) it **hands its memo entries and any finished results to the coordinator** (the memo is the whole state: nothing else is needed to continue); (4) it **releases** its `$vmem` tiers and caches (after the optional harvest of RGX-CLONE-09), `secure_zero`s its private buffers and returns its slab to `$clone_warm_pool`; (5) it **terminates**. Nothing is lost: undelivered work is reassigned or done by the coordinator (RGX-CLONE-51).
- **RGX-CLONE-46** (MUST) **Idle timeout and hysteresis.** A clone that has had no chunk for `idle_timeout_ms`, or a job whose queue fill stays below `$clone_despawn_solo_wm` (`0.25`) for `$clone_despawn_cooldown_ms` (`500 ms`), scales down by halves toward one clone (`IdleTimeout`); scale-up is suppressed for `250 us` after a scale-down (anti-thrash cooldown, memory-safety 5.8).
- **RGX-CLONE-47** (MUST) **OS pressure.** When `$tc` reports `os_pressure >= os_pressure_max` or the OS-fairness giveaway (`$traffic_controller`) is yielding, the job scales down to **one clone** (`degraded_reason = OsPressure`) and the remaining clone yields micro-quanta cooperatively; it never starves host processes. Scale-up resumes only after the pressure has stayed below the low mark for `idle_timeout_ms`.
- **RGX-CLONE-48** (MUST) **Faults.** A clone that misses its heartbeat (`< 50 us` watchdog of the host) or terminates abnormally is **lost**: its lease is revoked and its in-flight chunk is **re-run** - chunk scans are **idempotent** (a pure function with no externally visible effect), so the re-run is on another clone or on the coordinator and yields the same entries. A chunk is retried at most `2` times; then the coordinator completes it sequentially (`Sequential`) or the call fails with `ERR_RGX_CLONE_LOST` (`Fail`). A clone that exceeds its memory budget is lost the same way.
- **RGX-CLONE-49** (MUST) **Catastrophic fault: deterministic synchronous fallback.** On an unrecoverable fault of the clone pool or the host (the `L4`/`L5` ladder, an interrupt storm, execution engine 16.8) the job enters the coordinator state `fallback`: all clones are drained, and the coordinator **continues the same job on a single clone in lock-step** from its current `pos` (the memo and the delivered prefix make this seamless: no restart); the fallback is pure-local, preemptible and not a gate. A fault of the coordinator's own host is reported as the existing engine fault, never as a wrong result.
- **RGX-CLONE-50** (MUST) **Cancellation propagation.** `cancel` on the job's `CancelToken` is propagated by the coordinator to every clone (they check at every chunk boundary and every `256 KiB`, RGX-ASY-04); the job delivers the **ordered prefix** of matches that precede the cancel point, then `ERR_RE_CANCELLED` once; clones drain without handing over further results; no clone outlives the job. The matches delivered before the cancel are those the sequential run would have delivered before a cancel at the same point.
- **RGX-CLONE-51** (MUST) **No result loss; delivery order.** At every degradation, fault re-run or cancellation the set of delivered matches is a **prefix** of the sequential result; undelivered work is always completed (or the call ends with its error) and never dropped or duplicated. Delivery to the caller is in ascending start order even when chunks finish out of order (a reorder buffer, `$rob`).
- **RGX-CLONE-52** (MUST) **Error determinism.** An error that the sequential run raises (an ill-formed byte in text mode, `ERR_RE_CANCELLED`, an RM budget error) is raised by the parallel run **at the same offset with the same variant and message**, after exactly the matches that precede it. When several chunks detect errors the one with the smallest offset wins; an error in a chunk beyond the point where a first-match operation (`is_match`, `find`) stops is **not** reported (the sequential scan never reaches it). Text-mode haystacks given as byte buffers are validated as RGX-UNI-05 requires **before** cloning, so ill-formed input is rejected before any clone exists.
- **RGX-CLONE-53** (MUST) **Diagnostics.** The clone and partition failures use the variants of Section 13.9; every degradation also records a `$std::log` event `regex.clone.degrade` with the `degraded_reason`; none of them changes a result.
- **RGX-CLONE-54** (MUST) **Checkpoints.** A parallel job is resumable from the single-slot task checkpoint of the runtime (`$ckpt_interval_ms`): the checkpointed state is the delivered prefix, `pos`, `adv`, `last_end` and the memo entries not yet consumed; clone-private caches are not checkpointed.
- **RGX-CLONE-55** (MUST) **Statistics.** `ParallelStats` (library 17.1) reports counters (`clones_spawned`, `clones_peak`, `chunks`, `chunks_rerun`, `memo_hits`, `memo_misses`, `repaired_bytes`, `repair_ratio`, `degraded_reason`, `fallback_engaged`, phase times); they are not results and may differ between runs.
- **RGX-CLONE-56** (MUST) **Equivalence obligations.** The conformance suite (Section 10.11) checks RGX-CLONE-02 for every vector of Sections 10.2-10.7 under clone counts `1..8` and every partition into at most four chunks (RGX-TST-24), with truncated traces and injected clone loss (RGX-TST-25).
- **RGX-CLONE-57** (SHOULD) **Benchmarks.** `$bench` guides of RGX-TST-27: scaling of `find_all` on a 1 GiB log with 1, 2, 4, 8, 16 clones, repair ratio on adversarial boundaries, composition of `is_match` on a 1 GiB haystack, batch throughput; informational, never conformance.
- **RGX-CLONE-58** (MUST) **Sync classes.** `*_parallel` entry points are **ASYNC** (`$handle[..]`, completion via `$intr_cycle`); the sequential entry points keep their COMPUTE class; clone creation is ASYNC; the gates are exactly those of RGX-ASY-02 (RGX-CLONE-10).

## 13.9 Diagnostics for clone and partition failures

The failures below are members of `RegexEngineError`. Its band `E9290..E9299` is full, so the members (`E1-929000000..E1-929000013`: eleven clone/partition/counting members, the engine memory-budget member, the bound-violation member and the output-limit member) continue in the **overflow band** approved by the owner (registry rule R3-REG-04, `error-handling-and-diagnostics.md` 8.5.6): `@error_band("E9290..E9299", overflow: "E1-929000000..E1-929000019")`, the mirror of `lo = 9290` (`E1-<lo * 100000>`); the underlying type is `u64`. The std-level `RegexError` carries them through `RegexError::from_engine`. Codes are those of engine 19.

| Variant | Code | Raised when | Mode |
| :-- | :-: | :-- | :-- |
| `ERR_RGX_CLONE_SPAWN_FAILED` | `E1-929000000` | the host refused or could not provide `min_clones` (cap, memory, `E8311`) | `Require` only; otherwise silent degradation |
| `ERR_RGX_CLONE_LOST` | `E1-929000001` | a clone was lost and the chunk exhausted its retries with `FallbackPolicy::Fail` | `Fail` only |
| `ERR_RGX_CLONE_BUDGET_EXCEEDED` | `E1-929000002` | a clone would exceed `clone_memory_budget` or the tenant cap | `Require` only |
| `ERR_RGX_NOT_PARALLEL_SAFE` | `E1-929000003` | `Require` on a `SEQ` program (RGX-CLONE-15, RGX-CLONE-16) | `Require` |
| `ERR_RGX_PARALLEL_POLICY_INVALID` | `E1-929000004` | an invalid `ParallelPolicy` (RGX-CLONE-42) | always |
| `ERR_RGX_PARTITION_INVALID` | `E1-929000005` | a computed partition violates RGX-CLONE-18/19 (internal check); the job falls back to one clone, the error is reported when `verify` is not `None` | internal |
| `ERR_RGX_PARTITION_TOO_SMALL` | `E1-929000006` | an explicit `chunk_bytes` below the floor `4096` | `Require` only |
| `ERR_RGX_MERGE_CONFLICT` | `E1-929000007` | two memo entries disagree on `Search(p, adv)` (a determinism bug, found by the overlap cross-check of `verify`) | `verify` |
| `ERR_RGX_CLONE_DIVERGENCE` | `E1-929000008` | `verify = Full` and the parallel result differs from the sequential one (the sequential result is returned) | `verify` |
| `ERR_RGX_SCALE_DOWN_TIMEOUT` | `E1-929000009` | a drain exceeded `drain_deadline_ms` and was forced to truncate; reported as a warning event, never as a result | event |
| `ERR_RGX_QUANTIFIER_OVERFLOW` | `E1-929000010` | a counted bound above `max_repeat` (RGX-LIM-04; resolves R3-RGX-01 for the engine) | compile |
| `ERR_RGX_BOUND_VIOLATED` | `E1-929000012` | the run-time bound assertion of RGX-BMB-09 failed (a defect of the static analysis, never a result) | internal |
| `ERR_RGX_OUTPUT_LIMIT_EXCEEDED` | `E1-929000013` | output or match-count limit (RGX-BMB-23); std counterpart `ERR_RE_OUTPUT_LIMIT_EXCEEDED` | compile / call |
| `ERR_RGX_MEMORY_BUDGET_EXCEEDED` | `E1-929000011` | live bytes of the volatile recurrent memory above `memory_budget` (RGX-RMM-10); engine counterpart of `ERR_RE_MEMORY_BUDGET_EXCEEDED` | RM programs |

## 13.10 State machines

The two machines of Sections 8.8 and 8.9 (`regex_clone_coordinator_fsm`, `regex_clone_fsm`) describe the lifecycle: coordinator `idle -> scaling_up -> running -> draining -> scaled_down` plus `faulted` and `fallback`; clone `spawned -> warming -> working -> draining -> terminated`. Each clone runs one `regex_ladder_fsm` instance per `Search` call inside `working`; a stream job runs the single `regex_stream_fsm` in the coordinator; the job holds one `__pipeline__` waitlist slot (`AsyncRegexEngineFSM`, RGX-FSM-18).

> **PENDING CONVENTION (R3-RGX-27)**: RM programs and batches (RGX-CLONE-15(a),(b), RGX-CLONE-31): the rule book lets batches of RM/`SEQ` programs run one whole haystack per clone (each search is whole, so cost and error points are those of the sequential call). The owner may prefer that every `SEQ` program uses exactly one clone per call. Only RGX-CLONE-31 would change.

> **PENDING CONVENTION (R3-RGX-28)**: defaults of the policy (`min_parallel_bytes = 4 MiB`, `min_chunk_bytes = 256 KiB`, `oversubscribe = 4`, `theta = 8`, `os_pressure_max = 160`, `clone_memory_budget = 16 MiB`, `tenant_max_clones = 8`) are engineering proposals taken from the existing constants of the runtime (RGX-ASY-05, engine 11, memory-safety 9.7); owner to confirm.

> **PENDING CONVENTION (R3-RGX-29)**: `ParallelMode::Auto` is the default (the planner may clone any call above the threshold); a more conservative default would be `Off` (opt-in). Only RGX-CLONE-04 would change.

---

# 14. PYTHON `re` COMPATIBILITY DIALECT

This section specifies the **Python compatibility dialect** `Dialect::PythonRe`: a mode of the compiler and of the library facade in which patterns, flags, iteration, substitution, splitting and the Match object behave as the observable behaviour of the CPython `re` module. Rule ids `RGX-PYC-nn`. The section is placed after Section 13 to keep Sections 1-12 stable.

- **Target version.** The dialect targets **CPython `re` 3.13** (the `sre` engine of 3.13, including the 3.11 additions: atomic groups, possessive quantifiers, the "global flags only at the start" error, and the 3.7 empty-match rules). Differences of **3.14** are called out: `\z` (an absolute end-of-text assertion) exists only from 3.14 and is accepted by the dialect as an extension tagged `P14` in the vectors. **The conformance vectors of Section 10.12 were generated by running CPython 3.14.4** (`sys.version` = `3.14.4 (main, Aug 20 2026, 10:41:58) [GCC 15.2.0]`), the only interpreter available to the author; no 3.13 interpreter was available, so every vector whose result is known to differ between 3.13 and 3.14 is tagged `P14` and the others are asserted to be 3.13-identical by the version notes of the CPython release documentation (PENDING R3-RGX-30: re-run the generator `.dmp/.oth/round3/tools/gen_pyc_vectors.py` under 3.13 before the dialect is declared frozen).
- **Selector.** The dialect is selected by the flag `RegexFlags::PythonRe` (bit `0x80000`, the same family as the front-end flags `PosixBasic` / `PosixExtended`, RGX-GRM-14; engine and library 3), by `RegexOptions.dialect <- Dialect::PythonRe`, or implicitly by the module `$std::regex::pyre` (library 18). `PythonRe` conflicts with `PosixBasic`, `PosixExtended` and `LeftmostLongest` (`ERR_RE_CONFLICTING_FLAGS`).

## 14.1 Selector and the switch table

- **RGX-PYC-01** (MUST) **Dialect and program identity.** `Dialect::PythonRe` is part of the compiled program: it selects the parser, the assertion definitions, the class definitions, the case-folding table and the iteration algorithm described below; `to_bytes` records it; two programs of different dialects are never equal. The default dialect (`Dialect::Vetra`) is unchanged by this section.
- **RGX-PYC-02** (MUST) **Scope.** In the Python dialect **every** difference between the default dialect and CPython that is listed in Section 11.1 is switched to the CPython behaviour; the table below is exhaustive for Section 11.1 and each row names the rule. A construct that CPython does not recognise is rejected or treated literally exactly as CPython 3.13 does (RGX-PYC-11, RGX-PYC-15).

| # | Aspect (Section 11.1 row) | Default dialect | `Dialect::PythonRe` | Rule |
| :-: | :-- | :-- | :-- | :-: |
| 1 | `$` without `m` | end of text only | end of text **or before a final `\n`** | PYC-04 |
| 2 | `\Z` | before a final newline (`(?=\n?\z)`) | **absolute end of text** (opposite meaning) | PYC-05 |
| 3 | `\z` | absolute end | absolute end, accepted as the 3.14 extension (`P14`) | PYC-05 |
| 4 | empty match adjacent to the previous match | skipped | **reported** (3.7 rules, `must_advance`) | PYC-07 |
| 5 | named groups | `(?P<n>)`, `(?<n>)`, `(?'n')` | **only** `(?P<n>..)` and `(?P=n)` | PYC-09 |
| 6 | back-reference spelling | `\1 \k<n> \k{n} (?P=n)` | `\1`..`\99`, `(?P=n)`, octal `\0dd`, `\ddd` | PYC-10 |
| 7 | conditionals | not supported | `(?(id/name)yes\|no)` (RM) | PYC-24 |
| 8 | unknown ASCII-letter escapes | `\q` is an error only where RGX-LEX says so | **every** unknown `\<ASCII letter>` is an error (`bad escape`) | PYC-11 |
| 9 | inline flag scope | rest of group, anywhere | global flags **only at the start**; scoped `(?i:..)` / `(?-i:..)` | PYC-12 |
| 10 | flags | `i m s x a u U R ...` | `re.A I L M S X U DEBUG NOFLAG` | PYC-13 |
| 11 | `\d \w \s \b` | Unicode properties (RGX-UNI-03) | Python's `str.isdecimal` / `isalnum` / `isspace` definitions | PYC-20 |
| 12 | case folding | simple folding C+S | `str.lower` of one scalar plus the `sre` equivalence table | PYC-19 |
| 13 | `\p{..}`, `\X`, `\G`, `\K`, `\R`, `\h`, `\Q..\E`, set operations, POSIX classes | supported (or NS) | **not recognised** (error or literal, with FutureWarning-equivalent) | PYC-15 |
| 14 | look-behind | bounded, alternatives of different lengths | **fixed width** (all alternatives the same width) | PYC-16 |
| 15 | atomic groups, possessive quantifiers | RM | RM, accepted (3.11) | PYC-17 |
| 16 | repetition bound | `max_repeat` (policy) | `2^32 - 2`, no `_` separator, `{,n}` is `{0,n}` | PYC-18 |
| 17 | `sub` template | `$1 ${name}` and `\1` forms | CPython template only: `\1 \g<1> \g<name> \g<0>` and escapes | PYC-21 |
| 18 | `split` | no captures; empty matches per RGX-SEM-09 | captures included, `None` for unset, empty matches split (3.7) | PYC-22 |
| 19 | `findall` | list of matches | list of strings / group / tuples (shape by group count) | PYC-22 |
| 20 | `escape` | RGX-ESC-08 set | CPython 3.7 set | PYC-23 |
| 21 | Match API | byte spans, `Match` of library 4.2 | `group/groups/groupdict/span/...` with **code point** indexes | PYC-25 |
| 22 | `pos` / `endpos` | `find_at` | CPython semantics | PYC-26 |
| 23 | errors | `RegexError` variants | `re.error` message and position mapped to the same variants | PYC-28 |
| 24 | `LeftmostLongest`, POSIX | allowed | forbidden | selector |
| 25 | counted repeat `{m,n}` expansion | counting state, no expansion (RGX-CNT-*) | the same; the CPython bound is natural | PYC-18, CNT-24 |

## 14.2 Anchors, iteration and groups

- **RGX-PYC-03** (MUST) **Version selector.** `Dialect::PythonRe` accepts the 3.14 extension `\z`; the stricter selector `Dialect::PythonRe313` (`RegexOptions.dialect`) rejects it as `bad escape \z` (RGX-PYC-05); both otherwise behave as CPython 3.13 and differ from each other only in the constructs added in 3.14 (PENDING R3-RGX-30).
- **RGX-PYC-04** (MUST) **`$`.** Without `Multiline`, `$` matches at the end of the text **or immediately before a `\n` that is the last character** (CPython: `re.search('a$', 'a\n')` matches, `'a\n\n'` does not). With `Multiline`, `$` matches before every `\n` and at the end of the text. `^` without `Multiline` matches only at the start, with `Multiline` at the start and after every `\n`. `\A` is the start of the text.
- **RGX-PYC-05** (MUST) **`\Z` and `\z`.** `\Z` matches **only at the absolute end of the text** (CPython; the opposite of the default dialect's `\Z` = "before a final newline"). `\z` is accepted as the same assertion (CPython 3.14; vectors tagged `P14`); in 3.13 `\z` is `bad escape \z` and the dialect, when the target is declared `3.13`, reports it as such (a selector `Dialect::PythonRe313` rejects `\z`; PENDING R3-RGX-30).
- **RGX-PYC-06** (MUST) **Dot and newlines.** `.` matches any character except `\n` (also not `\r`-special); `DotAll` (`S`) makes it match `\n`; `\r\n` is two characters. The dialect has no `CrLf` mode.
- **RGX-PYC-07** (MUST) **Iteration and empty matches (3.7+).** `finditer`, `findall`, `sub`, `subn`, `split` and the scanner iterate with the state `(pos, must_advance)`: initially `pos = pos0`, `must_advance = false`. Each step performs `Search(pos, must_advance)` (RGX-CLONE-24): the leftmost-first match with start `>= pos` **in which, when `must_advance` is set, the empty parse that starts and ends at `pos` is rejected** (the matcher continues with the other parses of the same start and then with later starts - it is a path-level rejection, not a discard of the final match, so `(?:|a)` over `"a"` yields `''`, `'a'`, `''`). After a match `m`: `pos = m.end`, `must_advance = (m is empty)`. The iteration ends when `Search` returns none or `pos` exceeds the text. Consequently an **empty match adjacent to the previous match is reported** (`re.sub('x*', '-', 'abxd')` is `-a-b--d-`; the default dialect gives `-a-b-d-`, RGX-SEM-07). TV-Y013..TV-Y040 are the vectors; TV-R01..TV-R07 check the same iteration under the chunk merge.
- **RGX-PYC-08** (MUST) **Captures.** A group inside a repetition keeps the last participating iteration (RGX-CAP-03, as CPython); a reference to an unset group fails; `m.lastindex` is the index of the **last matched group in closing order** (`((a)|(b))+` over `"ab"`: `lastindex = 1`), `m.lastgroup` its name.
- **RGX-PYC-09** (MUST) **Named groups.** Only `(?P<name>...)` defines a name and only `(?P=name)` references one; `(?<n>..)`, `(?'n'..)` and `\k<n>` are errors (`unknown extension ?<n`, `bad escape \k`); `(?<=`, `(?<!` are look-behind. A name MUST be a valid identifier (`str.isidentifier`, Unicode allowed); a redefinition is an error (`redefinition of group name`); a reference to an unknown name is an error (`unknown group name`).
- **RGX-PYC-10** (MUST) **Numeric escapes.** `\1` to `\99` are group references (an error when the group does not exist or is still open: `invalid group reference`, `cannot refer to an open group`); `\0` and `\0dd` (up to two more octal digits) and a three-digit `\ddd` whose first digit is `0`-`3` and all digits are octal are **octal character escapes**; `\x41`, `A`, `\U00000041` are code point escapes (`\u`/`\U` only in `str` patterns); `\N{name}` is a Unicode-name escape in `str` patterns (not available: PENDING R3-RGX-25, deviation D2).
- **RGX-PYC-11** (MUST) **Escapes.** An unknown escape of an **ASCII letter** (and the digits that are not group references or octal) is an error `bad escape \x` at the backslash; an escape of a non-letter is that character (`\-`, `\_`, `\ `). The valid letter escapes are `\A \Z \b \B \d \D \s \S \w \W \a \f \n \r \t \v \x \u \U \N` (`\a` BEL, `\v` VT: `\x0b`); everything else (`\e \h \H \R \X \G \K \p \P \Q \E \z`(3.13) `\k \c \o \l`) is an error. In a class `\b` is a backspace.

## 14.3 Flags and the str/bytes rules

- **RGX-PYC-12** (MUST) **Inline flags.** A **global** flag group `(?aiLmsux)` is allowed only at the very start of the pattern (consecutive global groups, `(?i)(?s)a`, are allowed); elsewhere it is an error `global flags not at the start of the expression`. **Scoped** groups `(?aiLmsux-imsx:...)` and `(?-i:...)` apply to the group. Errors: `(?)` (`missing flag`), an unknown letter (`unknown flag`), `(?i-i:..)` (`bad inline flags: flag turned on and off`), turning off `a`, `u` or `L` (`cannot turn off flags 'a', 'u' and 'L'`), `(?i` / `(?i:` (`missing -, : or )`, `missing ), unterminated subpattern`), `(?au)` (`flags 'a', 'u' and 'L' are incompatible`), `(?L)` in a `str` pattern (`cannot use 'L' flag with a str pattern`), `(?u)` in a `bytes` pattern.
- **RGX-PYC-13** (MUST) **Flags.** The flag set is `re.A` (`ASCII`: `\w \d \s \b` and case folding ASCII-only), `re.I`, `re.L` (**not supported**: for a `str` pattern it is `ERR_RE_CONFLICTING_FLAGS` ("cannot use LOCALE flag with a str pattern"), for a `bytes` pattern `ERR_RE_UNSUPPORTED_FEATURE` because no locale-dependent matching exists), `re.M`, `re.S`, `re.X` (verbose: white space and `#` comments outside classes are ignored), `re.U` (default for `str`; for a `bytes` pattern `ERR_RE_CONFLICTING_FLAGS`), `re.DEBUG` (no semantic effect; the compiled program is logged at debug level through `$std::log`), `re.NOFLAG` (`0`); `A` with `U` and `A` with `L` are incompatible (`ASCII and UNICODE flags are incompatible`, `ERR_RE_CONFLICTING_FLAGS`). `Pattern.flags` reports CPython's integers: `I = 2`, `L = 4`, `M = 8`, `S = 16`, `U = 32`, `DEBUG = 128`, `X = 64`, `A = 256`, and `U` (32) is added for every `str` pattern that has no `A`.
- **RGX-PYC-14** (MUST) **`str` versus `bytes`.** A `str` pattern applies to a `string`, a `bytes` pattern (`BytePattern`) to a `$buf[u8]`; Vetra is statically typed, so the CPython `TypeError` for a mix is a **compile-time type error**, not a run-time failure. In a `bytes` pattern `\w \d \s \b` are ASCII-only, case folding is ASCII-only, `\u`, `\U`, `\N` are errors, `(?u)` and `re.U` are errors, the dot matches one byte.
- **RGX-PYC-15** (MUST) **Not recognised (CPython 3.13 behaviour).** `\p{..} \P{..}` -> `bad escape \p`; `\X`, `\G`, `\K`, `\R`, `\h`, `\Q..\E` -> `bad escape`; the POSIX class `[[:alpha:]]` is a class `[[:alph]` followed by the literal `a]` with a **FutureWarning** `Possible nested set at position 1`; set operations `[a&&b]`, `[a||b]`, `[a~~b]` and `[a--b]` are plain classes with a FutureWarning (`Possible set intersection/union/symmetric difference/difference`); a nested `[` inside a class is a literal. The dialect emits the same warning text through the lint `regex_possible_nested_set` (default level warn, symbolic name, PENDING R3-RGX-02 style) and compiles the same program as CPython.
- **RGX-PYC-16** (MUST) **Look-behind.** The body of `(?<=..)` and `(?<!..)` MUST have a **fixed width**: all alternatives of equal width; `a+`, `a*`, `a{1,2}` and unequal alternatives are the error `look-behind requires fixed-width pattern` at the construct. (The default dialect allows bounded variable widths, RGX-SUP-04.) Look-around is an RM construct (RGX-RMM-08).
- **RGX-PYC-17** (MUST) **Atomic groups and possessive quantifiers** `(?>..)`, `*+ ++ ?+ {m,n}+` are accepted (CPython 3.11+) and are RM constructs with the semantics of RGX-SUP-05 and RGX-RMM-07.
- **RGX-PYC-18** (MUST) **Counted repetition.** `{m}`, `{m,n}`, `{m,}` and `{,n}` (= `{0,n}`) are quantifiers; `{`, `{ 1}`, `{1,x}`, `{,}` and `{1` are literal text; the digit separator `_` of RGX-CNT-05 is **not** accepted (`a{1_0}` is literal text); `m > n` is the error `min repeat greater than max repeat`; the largest finite bound is `2^32 - 2` (CPython raises `OverflowError: the repetition number is too large` for `4294967295` and above; the dialect reports `ERR_RE_QUANTIFIER_OVERFLOW`); counted repetition is one counting state (RGX-CNT-01), so CPython's bound is natural and the earlier deviation "expansion beyond `size_limit`" does not exist (RGX-CNT-24). `a**`, `a{1,2}{3}` ... follow CPython (`multiple repeat`, `nothing to repeat` errors at the second quantifier).
- **RGX-PYC-19** (MUST) **Case-insensitive matching.** `re.I` compares `lower(c)` where `lower` is the simple (one scalar to one scalar) Unicode lower-casing of `str.lower`, extended by the `sre` equivalence table (`i`, `ı`, `ſ`, `s`, `K`, `k`, `µ`, `μ`, `σ`, `ς`, `ϑ`, `θ`, ... the groups of CPython's `_equivalences`), and a class `[a-z]` under `I` matches every scalar whose lower-case lies in the class (so `K` U+212A matches `[a-z]`); `ß` does **not** match `SS` (no full folding) but matches `ẞ` U+1E9E. Under `A` only ASCII letters fold. The default dialect's CaseFolding C+S is not used. (TV-Y190..TV-Y209.)
- **RGX-PYC-20** (MUST) **Class definitions in `str` patterns.** `\d` = `str.isdecimal()` (Unicode category Nd, `٣` matches, `²` does not); `\w` = `str.isalnum()` or `_` (letters L*, numbers Nd, Nl, No - so `²` and `ª` match; combining marks Mn such as U+0301 do **not**); `\s` = `str.isspace()` (includes `\x1c`-`\x1f`, `\x85`, ` `, ` `; excludes `​`); `\b` is the boundary between a `\w` and a non-`\w` scalar or the edge; `\D \W \S \B` complements. Under `A` they are the ASCII sets. The dialect uses these definitions instead of RGX-UNI-03 and RGX-UNI-10 (deviation of the definitions, not of the engine: the classes are compiled to UTF-8 automata as any class).

## 14.4 Library behaviours

- **RGX-PYC-21** (MUST) **`sub` / `subn` templates.** A template string is processed as CPython: `\1`..`\99`, `\g<1>`, `\g<name>`, `\g<0>`, the escapes `\n \t \r \a \f \v \b`(backspace) `\\`, octal `\0` / `\0dd` / `\ddd` and `\xhh`; an unknown ASCII-letter escape is an error `bad escape \q` (`ERR_RE_INVALID_TEMPLATE`); `\g<9>` for a missing group is `invalid group reference 9` and `\g<x>` an unknown name (`ERR_RE_INVALID_CAPTURE_GROUP`); `$1` is literal text; a reference to an unset group yields the empty string (3.5+); `count` limits replacements (`0` = all); a callable replacement receives the Match and returns the text (`sub_func`); empty matches are replaced per RGX-PYC-07 (`re.sub('x*', '-', 'abxd')` = `-a-b--d-`).
- **RGX-PYC-22** (MUST) **`split` and `findall` shapes.** `split(string, maxsplit)` returns the pieces between matches **and the text of every capturing group** (`None` for an unset group, so the list element type is `Option[string]`), splits on empty matches (3.7: `re.split(r'\b', 'a b')` = `['', 'a', ' ', 'b', '']`), and `maxsplit` stops after that many splits. `findall` returns a list of **strings** with no group, **the group** with one group (`''` when unset), **tuples of the groups** with two or more (`''` for unset). `finditer` yields Match objects. (TV-Y043..TV-Y120.)
- **RGX-PYC-23** (MUST) **`escape`.** `escape(s)` (3.7+) prefixes with `\` exactly the characters `( ) [ ] { } ? * + - | ^ $ \ . & ~ #` and white space (space, tab, newline, carriage return, vertical tab, form feed); `\x00` is `\000`; every other character is unchanged (no escaping of `_`, `/`, `:`, `@`, `!`, `%`, `=`, `,`, `;`, `<`, `>`, `"`, `'`, `` ` ``, non-ASCII). (TV-Y255..TV-Y259.)
- **RGX-PYC-24** (MUST) **Conditionals.** `(?(id)yes|no)` and `(?(name)yes|no)` match `yes` when the group has **participated**, else `no` (an omitted `no` matches empty); the group MUST exist (`invalid group reference`, `unknown group name`); more than two branches is the error `conditional backref with more than two branches`; an unterminated conditional is `missing ), unterminated subpattern`. A conditional is an **RM** construct (status table 4.9, row 23): the referenced group is in `R` (RGX-RMM-04) and the instruction costs one work unit (RGX-RMM-21).
- **RGX-PYC-25** (MUST) **Match object and offsets.** `pyre.Match` offers `group(*args)` (names or indexes; `None` for an unset group; several arguments give a tuple), `m[i]`, `groups(default)`, `groupdict(default)`, `start/end/span(group)` (`(-1, -1)` for unset), `expand(template)`, `lastindex`, `lastgroup`, `pos`, `endpos`, `string`, `re`, `regs`. **Offsets are code point indexes** for `str` subjects (byte indexes for `bytes`): the facade converts the engine's byte spans through a lazily built, cached index map (`O(n)` once per subject, `O(1)` per lookup after, `O(log n)` for non-ASCII subjects); the engine itself always works in bytes (RGX-GEN-06). `Pattern` exposes `pattern`, `flags`, `groups`, `groupindex` (an immutable mapping).
- **RGX-PYC-26** (MUST) **`pos` and `endpos`.** `search/match/fullmatch/finditer/findall/sub/split(string, pos, endpos)`: the search begins at `pos` (`pos` beyond the length behaves as the length; negative counts as `0`); **`endpos` truncates the haystack** as if it were that long: every assertion (`$`, `\Z`, `\b`'s next side, look-ahead) sees the end at `endpos`, and `endpos < pos` gives no match. `^` and `\A` still refer to the **real** start of the string and `\b`, look-behind and `(?m)^` see the real text before `pos` (CPython: `re.compile('^a').search('ba', 1)` is `None`; `match(pattern, string, pos)` anchors **at `pos`**, not at `^`). (TV-Y275..TV-Y290.)
- **RGX-PYC-27** (MUST) **Scanner.** `Pattern.scanner(string, pos, endpos)` returns a single-use `Scanner` with `match()` and `search()`: successive calls follow the iteration of RGX-PYC-07 (the first call has `must_advance = false`, later calls inherit it from the previous match); a `Scanner` is sequential and never cloned (RGX-CLONE-39).
- **RGX-PYC-28** (MUST) **`re.error` mapping.** A CPython `re.error` (`msg`, `pattern`, `pos`, `lineno`, `colno`) corresponds to a `RegexDiagnostic` (`kind`, `offset` in bytes, `length`, `message` = CPython's message text, `pattern`); `lineno`/`colno` are derived from the offset. The variant: `redefinition of group name` -> `ERR_RE_DUPLICATE_GROUP_NAME`; `invalid group reference` / `unknown group name` in a **template** -> `ERR_RE_INVALID_CAPTURE_GROUP`; `bad escape` in a **template** and malformed templates -> `ERR_RE_INVALID_TEMPLATE`; `the repetition number is too large` -> `ERR_RE_QUANTIFIER_OVERFLOW`; flag incompatibilities -> `ERR_RE_CONFLICTING_FLAGS`; `look-behind requires fixed-width pattern` -> `ERR_RE_PATTERN_SYNTAX_ERROR`; every other `re.error` -> `ERR_RE_PATTERN_SYNTAX_ERROR`. No numeric code is introduced (Section 1.4). The offset is CPython's `pos` converted from a code point index to a byte offset.
- **RGX-PYC-29** (MUST) **Module functions.** `compile`, `match`, `search`, `fullmatch`, `split`, `findall`, `finditer`, `sub`, `subn`, `escape`, `purge`, the class names `Pattern`, `Match`, the exception `error` (`PatternError`), the flags; a bounded cache of compiled patterns (`512` entries, `re._MAXCACHE`) and `purge()`. `pyre.match(p, s)` is `compile(p).match(s)`.

## 14.5 Execution classes and compatibility statement

- **RGX-PYC-30** (MUST) **FSA versus RM in the dialect.** On the **FSA (linear-time) path**: literals, classes, `.`, quantifiers (greedy, lazy, counted: counting states), alternation, groups (capturing, named, non-capturing), scoped flags, `^ $ \A \Z \b \B`, verbose mode, and everything not listed next. On the **recurrent-memory (VRM) path** (RGX-RMM-*, opt-in `RecurrentMemory`, which the module `$std::regex::pyre` enables explicitly through its parameter `rm <- true`, RGX-BMB-17; budgeted per search and per job, RGX-BMB-14): back-references (`\1`, `(?P=n)`), look-ahead, look-behind, conditionals, atomic groups and possessive quantifiers. A pattern in the supported subset behaves as CPython on both paths; on the RM path a budget error replaces CPython's possible non-termination.
- **RGX-PYC-31** (MUST) **Clone and partition rules.** Python-dialect programs follow RGX-CLONE-14/15 (`PS` unless they contain a back-reference or a non-`rm_poly` RM construct); the iteration key carries `must_advance` (RGX-CLONE-24, RGX-CLONE-27); the empty-match ordering under the chunk merge is that of RGX-PYC-07 and is checked by TV-R01..TV-R07; `pos`/`endpos` define the job's window (RGX-CLONE-39).
- **RGX-PYC-32** (MUST) **Compatibility statement.** For every pattern and input in the **supported subset** (the constructs of the dialect that are not rejected by RGX-PYC-11, RGX-PYC-15, RGX-PYC-16), the dialect returns the span, the group spans, the iteration sequence, the substitution, the split and the error message that CPython `re` returns, **except** the intentional deviations of the table below. Vectors that fail on a conforming implementation are bugs of the implementation; vectors that fail because of a row of the table are listed there.

| Id | Deviation from CPython | Reason |
| :-: | :-- | :-- |
| D1 | none for repetition bounds any more (counting states, RGX-CNT-24); `ERR_RE_SIZE_LIMIT_EXCEEDED` still applies to a pattern longer than 1 MiB | superseded |
| D2 | `\N{LATIN SMALL LETTER A}` (Unicode character names) is rejected with `ERR_RE_PATTERN_SYNTAX_ERROR` (CPython 3.8+ accepts it) | no Unicode name database in the pinned data (PENDING R3-RGX-25) |
| D3 | `re.L` is not supported (see RGX-PYC-13) | no locale-dependent matching in Vetra |
| D4 | an RM pattern whose search would not terminate in CPython raises `ERR_RE_COST_BUDGET_EXCEEDED` / `ERR_RE_MEMORY_BUDGET_EXCEEDED` | ReDoS defence (RGX-RMM-10) |
| D5 | the Unicode version of `\w`, `\d`, `\s`, case folding is the pinned version of RGX-UNI-10, not the interpreter's | data version |
| D6 | `str`/`bytes` mixing is a compile-time type error, not a `TypeError` | static typing |
| D7 | Python's recursion limit and `RecursionError` do not exist | no recursion in the matchers |
| D8 | `re.DEBUG` logs through `$std::log` instead of printing to stdout | no hidden stdout |
| D9 | match offsets are code point indexes only in the `pyre` facade; the engine API stays in bytes | RGX-GEN-06 |
| D10 | `\z` under a `3.13` target is rejected (selector `PythonRe313`); under the default target it is accepted (`P14`) | version difference |

---

# 15. BLOW-UP REGISTER (REGEX ENGINE, LIBRARY AND CLONES), REVISION 2

This register is **informative**, not normative. Revision 2 lists, for every blow-up of revision 1 (`BOMB-01..32`) and for the new rows (`BOMB-33..75`), the fix that was written into the rules (Section 7.16, rules `RGX-BMB-nn`, and the amended rules named per row), the bound that is stated, and the holes that remain. **CLOSED means a structural bound is stated in the rules with a proof sketch; no implementation exists yet and the vectors check semantics and formulas, not run-time complexity.** The last column is **empty on purpose** for the owner's next review. Numbering is stable.

**Hand edits are overwritten when the generator is re-run** (`.dmp/.oth/round3/tools/gen_blowup_register.py`), **except non-empty cells of the last column**, which the generator reads from the existing files and writes back to the same `BOMB` id. Change anything else in the generator data (or edit the files BEFORE a re-run only if you accept losing the edit).

**One-line complexity statement.** For a pattern accepted in `StrictLinear` one search over `L` scalars takes at most `W * (L + 1)` word operations with the explicit constant `W <= 65 536` (RGX-BMB-07) and `O(m + n_div * k)` space independent of `L` and of the repetition bounds; the whole iteration family (`find_all`, `replace_all`, `split`, `captures_all`) is `O(L * W)` for bounded programs and for unbounded regular programs without large counters (RGX-BMB-01, 02), otherwise bounded by the rescan budget; captures cost `O(len(match))` extra time and `O(sqrt(len(match)))` space (RGX-BMB-15); back-reference programs are polynomial and bounded by per-search and per-job budgets (RGX-BMB-14); backtracking exists only in the FROZEN lane (frozen-set fragments, memoised) and the CONV lane (lean, certified or tiny inputs), both under a deterministic step budget with bail-out to the CDA (BOMB-49, 50, 71).

## 15.1 Before / after status

| Status | Before (revision 1, 32 rows) | After (revision 2, 75 rows) |
| :-- | --: | --: |
| CLOSED | 5 | 47 (BOMB-01, BOMB-02, BOMB-03, BOMB-04, BOMB-05, BOMB-07, BOMB-09, BOMB-10, BOMB-11, BOMB-12, BOMB-13, BOMB-14, BOMB-16, BOMB-17, BOMB-18, BOMB-22, BOMB-23, BOMB-24, BOMB-25, BOMB-27, BOMB-30, BOMB-31, BOMB-32, BOMB-33, BOMB-34, BOMB-35, BOMB-36, BOMB-37, BOMB-39, BOMB-40, BOMB-42, BOMB-44, BOMB-45, BOMB-46, BOMB-49, BOMB-52, BOMB-54, BOMB-56, BOMB-58, BOMB-59, BOMB-61, BOMB-63, BOMB-65, BOMB-67, BOMB-68, BOMB-72, BOMB-73) |
| BOUNDED-BY-BUDGET | 12 | 26 (BOMB-06, BOMB-08, BOMB-15, BOMB-19, BOMB-20, BOMB-21, BOMB-26, BOMB-28, BOMB-29, BOMB-38, BOMB-41, BOMB-43, BOMB-47, BOMB-50, BOMB-51, BOMB-53, BOMB-55, BOMB-57, BOMB-60, BOMB-62, BOMB-64, BOMB-66, BOMB-69, BOMB-70, BOMB-71, BOMB-74) |
| OPEN | 15 | 2 (BOMB-48, BOMB-75) |
| **Total** | **32** | **75** (of which new rows: BOMB-33, BOMB-34, BOMB-35, BOMB-36, BOMB-37, BOMB-38, BOMB-39, BOMB-40, BOMB-41, BOMB-42, BOMB-43, BOMB-44, BOMB-45, BOMB-46, BOMB-47, BOMB-48, BOMB-49, BOMB-50, BOMB-51, BOMB-52, BOMB-53, BOMB-54, BOMB-55, BOMB-56, BOMB-57, BOMB-58, BOMB-59, BOMB-60, BOMB-61, BOMB-62, BOMB-63, BOMB-64, BOMB-65, BOMB-66, BOMB-67, BOMB-68, BOMB-69, BOMB-70, BOMB-71, BOMB-72, BOMB-73, BOMB-74, BOMB-75) |

**What is still not linear or not proved** (read before relying on a CLOSED row): BOMB-08 class (c) iteration fails with a deterministic error instead of running slowly; BOMB-33 is closed by restricting the backward mode to counter-free programs (R3-RGX-50 decided); the companion reverse lane (BOMB-37..42) is an optimisation with no asymptotic gain; the BOUNDED-BY-BUDGET rows (BOMB-06, BOMB-08, BOMB-15, BOMB-19, BOMB-20, BOMB-21, BOMB-26, BOMB-28, BOMB-29, BOMB-38, BOMB-41, BOMB-43, BOMB-47, BOMB-50, BOMB-51, BOMB-53, BOMB-55, BOMB-57, BOMB-60, BOMB-62, BOMB-64, BOMB-66, BOMB-69, BOMB-70, BOMB-71, BOMB-74) are stopped by a deterministic budget and error, not by a proof of low cost; the OPEN rows (BOMB-48, BOMB-75) depend on host policy (job admission control, tenant model) and carry options for the owner.

## 15.2 Register

| ID | Blow-up (what grows) | Example pattern and input | OLD guard (before the CDA redesign) | CURRENT guard (rule ids) | Proven bound (assumptions) | Residual risk / HOLE | Status (before -> after) | What was changed (rule) | Owner ideas / decision |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-: | :-- | :-- |
| BOMB-01 | **Counted repetition**: states, memory, compile time (old); fork memory (new) | `(a{1000}){1000}` or `a{100000}` on `"a" * 100000` | expanded into n copies; `max_repeat` 1000, `size_limit` 10 MiB (RGX-LIM-04, RGX-LIM-05, RGX-NFA-07 old text); `(a{1000}){1000}` rejected | dense/once/sparse entry classes decide the fork form; `k_static` closed form; rejection threshold `k_hard = 65 536` (RGX-BMB-05, 06); counting state (RGX-CNT-01, 15) | program `O(\|pattern\|)`; `a{100000}`: interval, `k = 1`, `O(1)` per byte; sparse `(a\|b)*a(a\|b){k}`: `ceil((k+1)/64)` words per byte; every search `O(L * W)` with `W <= 65 536` | A sparse counter above `4 194 304` (`(a\|b)*a(a\|b){4000000000}`) is rejected in `StrictLinear` (it needs `62.5 M` words); `Budgeted` runs it under `memory_budget`. The dense/once/sparse analysis is proved only as a sketch (an assertion before the counting state makes the entry sparse, which is the safe direction). | OPEN -> **CLOSED** | RGX-BMB-05 defines the entry class and `k_static`; RGX-BMB-06 moves the rejection threshold from `k_max` (now the lane width) to `k_hard`; RGX-CDA-11, 12, 13 rewritten |  |
| BOMB-02 | **Lazy DFA state explosion**: states, memory, rebuild time | `(a\|b)*a(a\|b){20}` on random `a`/`b` text (needs `2^21` subset states) | `dfa_size_limit` cache cleared when full, thrash fallback after 3 clears (RGX-DFA-14, RGX-DFA-17); PikeVM fallback | capped accelerator `4 * m_cda + 8` states, permanent disable by an atomic one-way flag; DFA state = CDA configuration (identity hand-over); accelerator produces no spans (RGX-CDA-19, RGX-BMB-04, 26) | accelerator `O(m_cda * stride)` space, `O(L)` time; CDA `O(L * W)` | None beyond the proof sketch that an ordered NFA state set equals the CDA set `N` (true for programs without counting states, which are excluded). | CLOSED -> **CLOSED** | RGX-BMB-26 specifies the atomic flag and the identity hand-over; RGX-CDA-19 amended (no spans, no reverse scan) |  |
| BOMB-03 | **Large Unicode classes**: states, compile time, per-byte constant | `\p{L}` or `[^a]` under `(?i)`, repeated 1000 times as `(?:\p{L}){1000}` | class items `<= 65535` (RGX-LIM-08); UTF-8 automaton charged to `size_limit` (RGX-UTF-08); repetition multiplied the class automaton | exact states statement `m_cda <= 2 * \|AST\| + c0 + class automata`; identical classes hash-consed; live states `<= 4 * leaves` (RGX-BMB-13, 07); `size_limit`, `max_work_per_byte` | states per class `O(ranges)`; live per position `<= 4` per class; `W <= 65 536`; compile `O(items log items)` | A pattern with more than about `16 000` class positions is rejected by `max_work_per_byte` (R3-RGX-44). | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-CDA-02 restated (exact states and live bound); RGX-BMB-13 (hash-consing), RGX-BMB-07 (per-byte ceiling) |  |
| BOMB-04 | **Literal prefilters (build and memory)**: memory, compile time | alternation of 64 long literals; `(a\|b)(c\|d)(e\|f)...` whose literal cross product is exponential before the 64 cap | literal sets `<= 64` (RGX-PRE-04), build error `ERR_RGX_PREFILTER_BUILD` (RGX-PRE-06), prefilter disabled when useless (RGX-PRE-09) | prefilter extraction is incremental and fails closed at 64 strings (RGX-BMB-10); Aho-Corasick rung for any number of literals (RGX-BMB-07) | extraction `O(\|AST\| * 64)`; tables `O(sum of literal lengths)` | None identified. | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-BMB-10 (incremental cut), RGX-BMB-07 (rung 1 extended to any literal count); RGX-PRE-04 read accordingly |  |
| BOMB-05 | **Nesting, pattern length, group count**: parse time, AST memory, capture arrays, per-byte constant | 1 MiB pattern of 250 nested groups; 65534 capture groups; 4096 alternatives each with a counting state | 1 MiB pattern, `nest_limit` 250, 65534 groups (RGX-LIM-01..03) | analysis passes `O(\|AST\| log \|AST\|)` with closed forms; `compile_work_budget`; `max_div_states`; `W <= max_work_per_byte` (RGX-BMB-13, 07, RGX-LIM-15) | parse `O(\|pattern\|)`; analysis `O(\|AST\| log \|AST\|)`; per-byte constant `<= 65 536` | The complexity of each analysis pass is a normative claim; no implementation exists to confirm it. | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-BMB-13 (analysis complexity and compile work budget), RGX-BMB-07 (explicit per-byte constant) |  |
| BOMB-06 | **Back-references and look-ahead**: time and memory (polynomial of degree `2r`), per call and per job | `(a*)*\1b` on `"a" * 100000`; or `(\w+)\s\1` run by `find_all` over 1 GiB | bounded backtracker: step budget 10 000 000, depth 1024, visited bitset (RGX-BKT-*) | RM budgets per search AND per job: `cost_budget_eff = cost_budget + cost_per_byte * L`, `job_cost_budget = 4 * cost_budget + cost_per_byte * L`; companion automata for look-around (RGX-BMB-14, 16); signature bound (RGX-RMM-06) | RM time for the whole call `<= 4 * cost_budget + 64 * L` units; per search polynomial of degree `2r` under the budget | Degree-`2r` signature growth can still consume a whole job budget (deterministic error); the default `cost_per_byte = 64` allows signatures of about 64 live entries per byte. | OPEN -> **BOUNDED-BY-BUDGET** | RGX-BMB-14 adds the job budget and the per-byte scaling; RGX-RMM-10 read with it; RGX-BMB-16 companion automata |  |
| BOMB-07 | **Nested-quantifier bombs (`(a+)+$`)**: time (exponential in backtrackers) | `(a+)+$` on `"a" * 100000 + "!"`; also `(a\|aa)+$`, `(x+x+)+y`, `(a\|a?)+$` | backtracker with budget plus PikeVM hand-off (RGX-RMM-16 old text, RGX-BKT-09) | unchanged mechanism (CDA); now also linear over the iteration family (RGX-CNT-30, RGX-BMB-01, 02) | one search `O(L * W)`; whole `find_all` `O(L * W)` | The conformance size `N = 100000` was not run (no implementation exists). | CLOSED -> **CLOSED** | no rule change; the closure of BOMB-08 removes the iteration caveat |  |
| BOMB-08 | **Iteration APIs rescan the overshoot (`find_all`, `replace_all`, `split`, `captures_all`)**: time (quadratic) | `a+b\|a` with `find_all` on `"a" * 100000` (no `b`): every search scans to the end to learn that `a+b` fails, then returns `[i, i+1)`; next search restarts at `i+1` | same quadratic behaviour (as RE2 and Rust document); hidden by the claim "linear" | class `Bounded` (`max_len` finite, any program: overshoot `<= max_len + ctx_ahead`), class `Backward` (**counter-free** unbounded programs only), executed eagerly (right-to-left all-matches pass) or **assisted by the lazy companion reverse lane (CRL)**: forward iteration, lane armed only when `rescan > theta_k * adv + c_k`, tail-only summaries, cancel + immediate flush when not worth it (RGX-BMB-01, 02, RGX-CRL-01..22); class `Budgeted` (every other unbounded program and every stream): forward rescan budget `4 * L + 4096` (RGX-BMB-03) | bounded and counter-free-backward classes: whole iteration `O(L * W)` (eager `<= 2 * L * W`; assisted: lane `<= 2 * (L - pos_arm) * W_T`, whole call within the unified budget `rescan + crl_planned <= 4 * L + 4096`); budgeted class: `<= 5 * L` reads or a deterministic `ERR_RE_COST_BUDGET_EXCEEDED` | Unbounded programs with a counted repetition other than `? * + {0} {1} {0,1} {0,} {1,}`, with RM constructs, `\G`, `\X`, and every stream use the budgeted class (never slow, never wrong; example `(a{3})+b\|a` over `a`^100 fails after 69 matches, TV-EB02). The CRL gives **no asymptotic gain** over the eager backward mode (its dependency is sequential: it must reach the left end of the needed region first); its gains are memory, laziness and early cancellation. | OPEN -> **BOUNDED-BY-BUDGET** | RGX-BMB-01..03 (counter-free backward mode, budgeted route); RGX-CRL-01..22 new (optimisation on top, owner design 2026-11-13); RGX-GEN-03 and RGX-CDA-06 unchanged |  |
| BOMB-09 | **Capture memory `O(m * slots)`**: memory (thread slot tables, up to 65534 groups = 131 070 slots) | `(a)(b)...` with 65534 groups on a 1 MiB match, PikeVM threads each with a slot table | PikeVM copy-on-write slot tables `O(m * slots)` per list (RGX-PIK-04 old text) | checkpointed parent-pointer trace: one replay with checkpoints every `ceil(sqrt(len))` positions, winning chain followed segment by segment (RGX-BMB-15); `origin` tracking; PikeVM oracle only | time `<= 2 * len(match) * W` = `O(len(match))`; space `O(sqrt(len(match)) * W + groups)`; no slot tables | The target `O(len)` is met for time; space is `O(sqrt(len))` instead of `O(log len)` (the tight tradeoff for the checkpoint/segment product). The parent-pointer chain through interval forks and run exits is specified in prose only. `Slots` still has `O(m_nd * groups)` for non-divergent states. | CLOSED -> **CLOSED** | RGX-BMB-15 replaces the divide-and-conquer trace of RGX-CDA-20; RGX-CDA-07, 29 amended; R3-RGX-32 resolved, R3-RGX-48 logged |  |
| BOMB-10 | **Eager DFA construction (`PatternSet`, `to_bytes`, comptime)**: states, memory, compile time (exponential) | `PatternSet` of `.*a.{k}` members; a `$const` pattern evaluated at compile time | combined multi-pattern DFA (RGX-LAD-09), Hopcroft minimisation of eager forms (RGX-DFA-19); `size_limit` bounds the NFA program only (RGX-LIM-09) | every eager construction (PatternSet combined DFA, `to_bytes` tables, `$comptime`, minimisation) is capped at `8 * m_cda + 64` states and 8 MiB; fallback multi-CDA / Aho-Corasick; set accepted only if the sum of members' `W <= max_work_per_byte` (RGX-BMB-11) | eager construction `O(cap * stride)`; fallback per byte `O(sum of live states)` with `sum W <= 65 536` | A set that exceeds both the eager cap and the summed ceiling is rejected (`ERR_RE_SET_TOO_LARGE`), not sped up. | OPEN -> **CLOSED** | RGX-BMB-11 new; RGX-DFA-19 and RGX-LAD-09 amended; R3-RGX-36 resolved |  |
| BOMB-11 | **Divergent-fork windows and tiers**: time (quadratic), memory | `a{1,100000}b` with the old windows of 64 counts | windows of `MAX_PARALLEL_LANES = 64`, `ceil((n - min + 1) / k)` tiers, tail subgraphs, `persistancedepth` (RGX-DIV-03..05, 10, 11) | tiers retired (RGX-CDA-15); RGX-DIV-15 retired and Section 13 is the only partitioning scheme (RGX-BMB-25); memo cache verified on every hit (RGX-DIV-14) | one pass, no tiers; memo hit verified by comparing at most 64 KiB of tokens | None identified. | CLOSED -> **CLOSED** | RGX-BMB-25 retires RGX-DIV-15 and fixes RGX-DIV-14; R3-RGX-42 resolved |  |
| BOMB-12 | **`k_static` overflow**: rejection (StrictLinear) or run-time memory/time (Budgeted) | `(a\|b)*a(a\|b){5000}` (`k_static = 79`), `(?:a\|ab\|abc){2000}`, `((?:a\|aa){1,300}){1,300}` | counts above 1000 were rejected; counts `<= 1000` accepted by expansion (copies of any body) | adaptive `k`: `k_cap_j = ceil(rho * k_static_j)` from declared `memory_budget`, `target_size`, `work_budget_units` (RGX-AK-01..05); run-time `k_eff` doubles at 3/4 demand and halves below 1/8 with hysteresis (RGX-AK-06, 07); `k_abs = 2^20` sanity bound (RGX-AK-03); `Budgeted` mode under budgets (RGX-CDA-11) | accepted patterns: structural bound of BOMB-01; `StrictLinear` accepts iff `rho = 1`; `Budgeted`: polynomial under `memory_budget`; `k_eff` is capacity only (results independent, RGX-AK-07) | The limit is a pure function of **declared** values (portable, RGX-AK-12, owner rule: measured hardware changes speed only). A haystack longer than the declared `target_size` is covered by the budgets, not by a larger `k` (BOMB-43). | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-AK-01..20 new (adaptive k); RGX-BMB-06 threshold `k_hard` is now the alias of `k_abs`; RGX-CDA-11, 12, 13 rewritten |  |
| BOMB-13 | **Growth of the volatile recurrent memory and cost accounting**: memory `n_div * k * 48` bytes; time per byte | 4096 divergent states each with `k = 64`: 12.6 MB per search per clone | visited bitset `m * (n + 1)` bits (RGX-BKT-03 old) | run-time bound assertion `work <= W * (L + 1) + 4 * W` with internal error `ERR_RGX_BOUND_VIOLATED` (RGX-BMB-09); monotone cost (RGX-BMB-18); static bound is checked at compile time | space `O(m + n_div * k)`; work `<= W * (L + 1)`; cost monotone | The assertion is per scalar and costs one counter increment; it detects, it does not repair. | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-BMB-09 and RGX-BMB-18 new; RGX-CDA-FLUSH-06 and RGX-RMM-09 amended (cost never credited); new engine member `ERR_RGX_BOUND_VIOLATED` (`E1-929000012`) |  |
| BOMB-14 | **Fork flush / compaction cost**: time per byte, allocation churn | `[ab]{1,4000}c` on text where every position spawns 4000 exits that die at the first byte | n/a (new mechanism) | merge by bitwise OR / hash scan `O(live)`, dirty-flag compaction, first-scalar test before allocation (RGX-BMB-18) | per step `O(live)`; churn `O(1)` per spawned fork | Churn of `k` spawns per position is still allowed by the bound (priced by `W`). | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-BMB-18 specifies the algorithms; RGX-CDA-FLUSH-01 first-scalar test becomes a MUST |  |
| BOMB-15 | **Self-clone memory multiplication**: memory (clones x private state), reorder buffer, memo entries | 16 clones on `x*` over 1 GiB: memo entries and output are about one entry per byte per chunk | `ParallelRegexWorkerPool` windows (RGX-DIV-15), unbounded results | `memo_cap = 65 536` entries per chunk (truncate), `reorder_cap = 64 MiB` (back-pressure), planning check against `clone_memory_budget` (RGX-BMB-19) | per-clone private state `<= 8 * k_words + 48 * k_list + tables + 65 536 * 32 B + output cap`, refused if above `clone_memory_budget`; reorder buffer `<= 64 MiB` | A program whose fork memory alone exceeds `clone_memory_budget` (16 MiB) cannot be cloned unless the policy raises the budget. | OPEN -> **BOUNDED-BY-BUDGET** | RGX-BMB-19 new; RGX-CLONE-25 (MUST truncate at `memo_cap`), RGX-CLONE-42 (new fields) amended; R3-RGX-40 resolved |  |
| BOMB-16 | **Chunk-merge cost and repair**: time (repair), serialisation | adversarial cuts where every chunk starts inside a match that hides the next chunk start (`abc\|bcd` at every byte) | overlap windows `L - 1` (RGX-DIV-15) | sorted interval memo `O(log M)`, two-chunk probe before the full pool; work `<= 2 * O(L)` (RGX-BMB-21, RGX-BMB-01) | parallel work `<= 2 * L * W`; merge `O(M log M)` | No speedup guarantee on adversarial cuts (never worse than 2x the work). | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-BMB-21 (sorted memo, probe); RGX-CLONE-28 now rests on a linear `W_seq` |  |
| BOMB-17 | **Speculative DFA-state composition**: memory (lane digests), time (repair) | `is_match` over 1 GiB with 16 lanes per chunk | n/a (new) | digest stride `4096` bytes, only the last 64 digests kept, lanes `<= 16` (RGX-BMB-21) | lane digests `<= chunk / 16` bytes per chunk; lanes multiply scan work by `<= 16` | Lane work (up to 16x) is a speed cost, bounded. | OPEN -> **CLOSED** | RGX-BMB-21; RGX-CLONE-29 stride changed from 64 to 4096 bytes |  |
| BOMB-18 | **Denial of service by clone spawning**: workers, clones, host memory | a tenant submits thousands of parallel jobs; each requests clones | none | adaptive spawn: `clone_cap = clamp(1, min(C_pay, C_mem, C_cpu, C_fair), C_hard)`; payoff model, weighted max-min fairness, token buckets 8/64/256 per second, hysteresis hold 8 and cooldown 16 (RGX-AS-01..13); `job_max_clones`, `tenant_max_clones`, host ceiling stay as hard ceilings (RGX-BMB-20) | clones `<= host_clone_ceiling` globally, `<= job cap` per job; spawn rate `<= 8 / 64 / 256` per second (job / tenant / host); results never depend on the clone count | Spawn limits MAY use measured load and hardware (they change speed only); what stays outside the rules is job admission control (BOMB-48) and the timing side channel (BOMB-47). | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-AS-01..13 new (adaptive spawn); RGX-BMB-20 and RGX-CLONE-43 amended |  |
| BOMB-19 | **Chunk-boundary carry and copy-mode windows**: memory (window copies), stream carry | copy mode with `runout_limit = max(4 * chunk, 1 MiB)` on 64 MiB chunks; stream `a.*b` with no `b` | carry window `max(max_lookbehind, 4, span of earliest live thread)` (RGX-ASY-09) | runout `max_len + ctx_ahead` (bounded) or `min(chunk, runout_limit)`; `max_match_len <= memory_budget / 4`; strict streams for RM programs (RGX-BMB-22) | copy window `<= 2 * chunk + ctx_back`; carry `<= max_match_len + ctx_back + n_div * k` | The default cut of RGX-ASY-10 for regular streams changes the result (declared deviation). | BOUNDED-BY-BUDGET -> **BOUNDED-BY-BUDGET** | RGX-BMB-22 new; RGX-ASY-10 amended; RGX-CLONE-23 read accordingly |  |
| BOMB-20 | **Python-dialect constructs that force RM**: time, memory; availability | `(?<=a)b`, `(a)\1`, `(a)?(?(1)b\|c)`, `(?>a+)b` on a 100 MB log | n/a (Python itself is exponential or slow) | `pyre.compile(..., rm <- true)` is the explicit opt-in; job budgets; single-token look-around lowered to FSA assertions (RGX-BMB-17, 14, 16) | RM bound of BOMB-06 for the whole call; single-token look-around `O(1)` per byte, no RM | The `pyre` opt-in is an exception to RGX-RMM-17 item 3 (stated). Other RM constructs remain budgeted. | OPEN -> **BOUNDED-BY-BUDGET** | RGX-BMB-17 new; RGX-PYC-30 and library 18 amended; support-matrix rows 21 and 22 gain an FSA sub-case; R3-RGX-41 resolved, R3-RGX-47, 49 logged |  |
| BOMB-21 | **`PatternSet` / `RegexSet` size and member budgets**: time (sum over members), memory | 4096 members each with a back-reference; or 4096 FSA members run by the multi-CDA | `max_set_patterns` 4096, combined `size_limit` (RGX-LIM-09), "O(n) independent of the number of patterns" (library 5.2) | one shared job budget; `max_rm_members = 16`; eager cap; summed per-byte ceiling for FSA members (RGX-BMB-14, 11) | FSA members `sum W <= 65 536` per byte; RM members under the job budget | The library claim "`O(n)` independent of the number of patterns" holds for literal members only (restated). | OPEN -> **BOUNDED-BY-BUDGET** | RGX-BMB-14 (shared job budget, `max_rm_members`), RGX-BMB-11 (summed ceiling); RGX-LAD-09 amended |  |
| BOMB-22 | **Case-insensitive folding and set operations**: class size, compile time | `(?i)[^\p{L}&&\p{Greek}]`, `(?i)` on a 1 MiB literal | class items `<= 65535` counted syntactically (RGX-LIM-08) | unchanged | folding multiplies a class by a small constant | None identified. | CLOSED -> **CLOSED** | no change |  |
| BOMB-23 | **Prefilter false-positive storms (verification cost)**: time (quadratic) | pattern `a.*b` (prefilter literal `a`) on `"a" * 1000000` with no `b` | candidates verified by running the program at each candidate with the whole haystack visible (RGX-PRE-07) | RGX-PRE-07 retired; the prefilter is a skip-ahead inside the single pass (RGX-BMB-10, RGX-CDA-18) | whole search `O(L * W)` regardless of candidate storms | None identified. | OPEN -> **CLOSED** | RGX-BMB-10 new; RGX-PRE-07 rewritten as a retirement notice; R3-RGX-35 resolved |  |
| BOMB-24 | **Compile-time cost of adversarial patterns**: compile time, memory | deep alternations `(a\|(a\|(a\|...)))`, 1 MiB literal alternation, huge classes, `k_static` analysis of `{4000000000}` | limits of RGX-LIM-01..05, 08 | compile work budget, `O(\|AST\| log \|AST\|)` analysis, hash-consed classes (RGX-BMB-13); compile stays COMPUTE with cooperative `$yield` | compile work `<= 64 * \|pattern\| + 1 000 000` units, then `ERR_RE_SIZE_LIMIT_EXCEEDED` | The compile blocks the calling routine for at most the budgeted work (a bounded stall). | OPEN -> **CLOSED** | RGX-BMB-13 new (shared with BOMB-05) |  |
| BOMB-25 | **Compiled-pattern cache**: memory | a service compiles 512 distinct 10 MiB patterns through the top-level `search` | bounded LRU of 512 entries (library 8) | `cache_bytes = 64 MiB` LRU by bytes, programs above 1 MiB not cached (RGX-BMB-12) | cache memory `<= 64 MiB + one program` | None identified. | OPEN -> **CLOSED** | RGX-BMB-12 new; library 8 `cache_info` returns bytes; R3-RGX-37 resolved |  |
| BOMB-26 | **Streaming and carry window growth**: memory, results | `a.*b` in a stream that never contains `b` | carry = max(..., span of earliest live thread) (RGX-ASY-09) | `max_match_len <= memory_budget / 4`; strict default for RM streams; live forks only in the carry (RGX-BMB-22, RGX-CDA-FLUSH-08) | carry `<= max_match_len + ctx_back + n_div * k` | The cut of regular streams still changes the reported match (declared). | BOUNDED-BY-BUDGET -> **BOUNDED-BY-BUDGET** | RGX-BMB-22 new |  |
| BOMB-27 | **`\X` grapheme and Unicode tables**: time (quadratic), table loading | `\X` over a run of 1 000 000 regional-indicator scalars; `\p{Script_Extensions=...}` compiled repeatedly | `\X` needs UAX #29 context (RGX-SUP-10); property tables pinned (RGX-UNI-10) | no search starts inside a cluster; grapheme-safe cuts after Control/CR/LF; grapheme state carried by the iteration (RGX-BMB-24) | `\X` iteration `O(L * W)`, sequential and parallel; `find_at` mid-cluster pays one `O(cluster)` scan per call | A user loop of `find_at` calls inside one long cluster is quadratic at the user level (each call is `O(cluster)`). | OPEN -> **CLOSED** | RGX-BMB-24 new; RGX-CLONE-13 and 20 amended; R3-RGX-43 resolved |  |
| BOMB-28 | **Output blow-up in `replace_all`, `split`, `find_all`**: memory (output size), time | `x*` with `replace_all("$0$0$0$0...(1000 refs)")` over 100 MB; `find_all("x*")` over 1 GiB (n + 1 spans); `split` on empty matches | none | `max_output_bytes = 8 * L + 16 MiB`, `max_matches`, `max_template_expansion = 4096`; error `ERR_RE_OUTPUT_LIMIT_EXCEEDED` (`E14219`) before allocation; streaming APIs never materialise (RGX-BMB-23) | output `<= max_output_bytes`; spans `<= max_matches * 16` bytes | The `RegexError` band `E14200..E14219` is now full; further members need the overflow mirror. | OPEN -> **BOUNDED-BY-BUDGET** | RGX-BMB-23 new; new codes `E14219` and `E1-929000013`; R3-RGX-38 resolved |  |
| BOMB-29 | **RM look-behind and per-position offset loops**: time (factor of the look-behind length) | `(?<=a{1,65535})b` over 1 GiB | bounded look-behind `<= 65535` bytes (RGX-SUP-04), evaluated at `p - k` for every `k` (RGX-BKT-05) | forward companion recognizer for regular capture-free look-behind (`O(W_body)` per byte); reverse companion pass for unbounded regular look-ahead (1 bit per position, in blocks); sub-runs only with captures (RGX-BMB-16) | look-behind `O(W_body * L)` independent of its length; unbounded look-ahead `O(W_body * L)` and `L / 8` bytes | Look-around with captures or RM bodies still pays the sub-run cost under the job budget. | BOUNDED-BY-BUDGET -> **BOUNDED-BY-BUDGET** | RGX-BMB-16 new; RGX-RMM-08 amended |  |
| BOMB-30 | **Per-byte constant: very large programs**: time (huge constant), throughput | alternation of 100 000 distinct 100-byte literals with an adversarial text of repeated prefixes | `O(m * n)` PikeVM bound (RGX-GEN-03 old) | static ceiling `W <= max_work_per_byte = 65 536`; Aho-Corasick for literal alternations of any size (RGX-BMB-07) | time `<= 65 536 * L` | Patterns above the ceiling are rejected (compatibility trade-off, R3-RGX-44). | OPEN -> **CLOSED** | RGX-BMB-07 new; RGX-GEN-03, RGX-CDA-06 state the constant |  |
| BOMB-31 | **Reverse-CDA start recovery**: time | pattern with a long non-matching reverse prefix, `find_all` on long input | reverse DFA from the end (RGX-DFA-18) | start taken from the `origin` of the winning thread; no reverse scan in the default path (RGX-BMB-04) | no scan back past a match start | The reverse scan survives only inside the accelerator for `shortest_match` bounds. | OPEN -> **CLOSED** | RGX-BMB-04 new; RGX-CDA-19 and RGX-CLONE-32 amended |  |
| BOMB-32 | **Fork memory re-reads behind the frontier**: time, cache misses | `a{1,4000}.*z` where 4000 exits each run `.*` at different offsets | n/a | continuation of exit `c` spawned at the frontier; all threads at one offset; behind-the-frontier lanes optional for `max_len <= 4096` (RGX-BMB-08) | continuations `O(m_nd)` per byte (no factor `k`) | None identified. | BOUNDED-BY-BUDGET -> **CLOSED** | RGX-BMB-08 new; RGX-CDA-14 amended |  |
| BOMB-33 | **Backward all-matches mode: side memory (counter-free only)**: memory (checkpoint vectors, side table) | `a+b\|a` `find_all` on 1 GiB with `m_cda = 100 000` | n/a (new in revision 1) | the mode exists only for counter-free programs (`? * + {0} {1} {0,1} {0,} {1,}`); blocks of `B = max(65536, ceil(sqrt(L * m_cda)))`; falls back to the budgeted class when the side memory exceeds `memory_budget` (RGX-BMB-02) | time `<= 2 * L * W`; space `O(sqrt(L * m_cda))` words | None open: the unproved counter lowering no longer exists (owner decision 2026-11-13) and the epsilon-cycle cut is proved for the counter-free case by the visited rule (a priority path never repeats `(state, position)`, RGX-PIK-05). Very large `L * m_cda` falls back to the budgeted class (deterministic error), not to a slower route. | (new) -> **CLOSED** | RGX-BMB-02 rewritten: eligibility = counter-free, counter-lowering text removed, cycle-cut argument stated; R3-RGX-50 and R3-RGX-45 DECIDED |  |
| BOMB-34 | **Per-byte ceiling rejects large valid patterns**: availability (compile-time rejection) | a 20 000-position pattern of classes under `StrictLinear` | n/a | adaptive ceiling `w_cap = work_budget_units / target_size` (default `65 536`), declared by the caller; `StrictLinear` accepts iff `W <= w_cap`; `Budgeted` runs under `search_work_budget = w_cap * (L + 1) + 4 * w_cap`; literal alternations exempt (RGX-AW-01..06) | accepted patterns run at `<= w_cap * (L + 1)`; a larger legitimate pattern is accepted by declaring a larger `work_budget_units` | None open: rejection is a deterministic function of declared values (RGX-AW-02) and the owner can raise the budget. | (new) -> **CLOSED** | RGX-AW-01..06 new (adaptive work ceiling); RGX-BMB-07 amended; R3-RGX-44 resolved by parameterisation |  |
| BOMB-35 | **Unbounded look-ahead verdict bits**: memory (1 bit per input position), time | `(?=.*x)a` over 1 GiB | n/a | look-ahead checkpointing on the companion lane: block checkpoints of `\|A\|` bits, one block recomputed on demand, `bp = sqrt(L * \|A\|)` (RGX-LKA-01..11) | time `<= 2 * L * W_A`; space `2 * sqrt(m_mat * L * \|A\|)` bits (about 1.3 MiB per look-ahead of 100 states for 1 GiB); `r` look-aheads `2 * sqrt(r * L * sum \|A_i\|)` | Above `memory_budget` the call fails with `ERR_RE_MEMORY_BUDGET_EXCEEDED` (deterministic); results are identical for every block size and cancel point (RGX-LKA-09). | (new) -> **CLOSED** | RGX-LKA-01..11 new; RGX-BMB-16 refined; learned `CRL_LKA` entries arm the lane at start (RGX-LRN-CRL-07, 09) |  |
| BOMB-36 | **Stream iteration rescans the overshoot inside the carry window**: time (quadratic, bounded by the window) | `StreamMatcher` for `a+b\|a` over a stream of `a` | carry window `max_match_len` (RGX-ASY-09, 10) | stream window lane: windows defined by stream positions, advance `>= Wn / 2`, companion lane right to left over the buffered window, window doubling/halving with hysteresis; budgeted route for programs the lane cannot serve (RGX-SWL-01..09, RGX-BMB-03, 22) | counter-free programs: total work `<= 4 * consumed * W + 2 * Wn * W`; others: rescan `<= 4 * consumed + 4096` then a deterministic error | Programs with counters or back-references on streams keep the budgeted route (deterministic error instead of slow progress); results are identical for every chunking (RGX-SWL-02). | (new) -> **CLOSED** | RGX-SWL-01..09 new; learned `SWL` hints (RGX-LRN-CRL-08) |  |
| BOMB-37 | **CRL protocol races and determinism**: wrong or non-deterministic results, stalls | a late `summary` after a `cancel`; lane faster or slower than the main lane; cancel at every block boundary | n/a (new) | messages carry `(epoch, block)`, stale epochs are dropped, the switch-over is at the logical tick `t_star`, every decision uses counters only, no new gate, in-process SPSC rings of 8 messages (RGX-CRL-07, 08, 11, 12) | results identical with the lane off, on and cancelled at every point (property over all cancel points, TV-CP01..CP12); main waits at most for the lane's own work `2 * (L - pos_arm) * W_T` | Verified by a protocol SIMULATION only (the script); no implementation of the rings exists. At `t_star` the main lane may wait (ASYNC, no reads) for a slow lane: a latency, bounded by the lane work, not a blow-up. | (new) -> **CLOSED** | RGX-CRL-07, 08, 11, 12 new; RGX-FSM-25 (machine invariants) |  |
| BOMB-38 | **CRL tail summary memory**: memory (checkpoints and interface tables per clone) | `a+b\|a` over 1 GiB with a tail of `\|T\| = 3` states | n/a | tail states only; block size `B = max(65536, ceil(sqrt(L * \|T\|)))`; the lane is not armed if it does not fit `memory_budget` / `clone_memory_budget` (RGX-CRL-05, 13) | `O(sqrt(L * \|T\|) + \|I_T\| * B)` words per clone; pool of one lane per clone | A tail equal to the whole program uses the eager mode (no saving). The interface tables are `\|I_T\| * B` words per demanded block (recomputed, not kept). | (new) -> **BOUNDED-BY-BUDGET** | RGX-CRL-05 (tail-only tables), RGX-CRL-13 (pool of one, fit check) |  |
| BOMB-39 | **CRL lane pool residue**: information leak between haystacks, wrong results | a lane reused for a second haystack after a cancel | n/a | generation tags on every table, zero-fill on allocation and return, `secure_zero` for secret haystacks, immediate flush (RGX-CRL-13, RGX-CDA-FLUSH-01) | no read of a previous generation is possible (the pool object of the script raises on a stale tag, TV-CF01..CF04) | None identified. | (new) -> **CLOSED** | RGX-CRL-13 new |  |
| BOMB-40 | **CRL cancel storms and arm/cancel thrash**: time and memory churn (repeated arm, flush) | a stream of matches that alternates overshoot and dense stretches | n/a | hysteresis: thresholds `theta * 4^k`, `c * 4^k`, at most `crl_max_arms = 3` arms, cumulative planned charge inside the budget `4 * L + 4096` (RGX-CRL-03, 09, 10, 22) | `crl_started <= 3` per call; arm cost `2 * (L - pos_arm)` each, never above the unified budget | Mis-tuned defaults can waste planned charge (not refunded); the charge is conservative by design. | (new) -> **CLOSED** | RGX-CRL-03, 22 new |  |
| BOMB-41 | **CRL threshold mis-tuning and wasted overlap reads**: time (forward reads between arm and switch-over) | arm early on a pattern whose overshoot ends soon after | n/a | overlap reads `<= (L - pos_arm) / crl_speed`, density cancel after 16 matches, small-region cancel, unified budget (RGX-CRL-08, 09, 10) | extra forward reads `<= (L - pos_arm) / 4` per arm, inside the unified budget | The defaults (`crl_theta = 2`, `crl_c = 4096`, `crl_speed = 4`, window 16) are engineering proposals (R3-RGX-51); a bad choice costs constant factors, never correctness. | (new) -> **BOUNDED-BY-BUDGET** | RGX-CRL-08, 09, 10; R3-RGX-51 logged |  |
| BOMB-42 | **Assisted mode could fail where the eager mode succeeds (found while designing the CRL)**: result divergence at the budget boundary | `a+b\|a` with `companion_lane` on, a second arm refused by the budget check | n/a | on refusal, lane failure or budget-driven cancel the main lane switches to the eager backward mode when it fits `memory_budget`; only otherwise forward under the remaining budget (RGX-CRL-10, 21) | an `Assisted` call never fails where the eager mode succeeds; results identical with the lane off (RGX-CRL-12) | If both the lane and the eager mode do not fit `memory_budget`, the call is class (c) and fails deterministically (same as with the lane off). | (new) -> **CLOSED** | RGX-CRL-10 and 21 amended in this revision |  |
| BOMB-43 | **Adaptive k: haystack larger than the declared target size**: memory and time (`k_cap` computed for `L_decl`, actual `L` larger) | `target_size = 2^30` declared, a `2^36` haystack arrives | n/a | `M_aux` and `w_cap` use `L_decl`; the actual length is charged to `memory_budget` and `search_work_budget` as the call proceeds (RGX-AK-02, RGX-AW-04); `Budgeted` errors are deterministic | work `<= w_cap * (L + 1)` for any `L`; memory is checked, not assumed | A call may fail with `ERR_RE_MEMORY_BUDGET_EXCEEDED` or `ERR_RE_COST_BUDGET_EXCEEDED` when the declaration was too small (by design). | (new) -> **BOUNDED-BY-BUDGET** | RGX-AK-02, RGX-AK-14 new |  |
| BOMB-44 | **Adaptive k: `k_eff` thrash and slab reallocation**: time (repeated growth and shrink of the fork slab) | a demand that oscillates around the 3/4 and 1/8 thresholds | n/a | hysteresis: doubling at 3/4, halving only after `ak_hold = 4096` scalars below 1/8, slab re-sized by whole doublings, total re-slab work `<= 2 * k_cap` per direction change (RGX-AK-06, 07) | at most `log2(k_cap)` doublings per `4096` scalars; re-slab `O(k_cap)` | None open. | (new) -> **CLOSED** | RGX-AK-06, 07 new |  |
| BOMB-45 | **Adaptive k: determinism and portability**: correctness (a limit that depends on the machine would make accept/reject machine-dependent) | the same pattern on a 4-core and a 128-core host | n/a | all inputs of `k_cap` are declared values; measured hardware changes speed only; `calibrate` lives outside the engine and returns plain values (RGX-AK-12, 13; RGX-TST-33) | identical acceptance, results, errors on every machine | None open. | (new) -> **CLOSED** | RGX-AK-12, 13 new |  |
| BOMB-46 | **Adaptive spawn: controller ties and starvation**: availability (a tenant never gets a clone) | two equal-priority tenants, one host ceiling | n/a | weighted max-min fair share with recency discount, minimum one clone per admitted job, deterministic tie-break by job id (RGX-AS-03..05) | every admitted job gets `>= 1` clone; a tenant never exceeds `tenant_max_clones` | None open for admitted jobs. | (new) -> **CLOSED** | RGX-AS-03..05 new |  |
| BOMB-47 | **Adaptive spawn: timing side channel**: confidentiality (spawn speed reveals the load of other tenants) | a tenant measures its own clone count over time | n/a | token buckets are per job / tenant / host; the granted `clone_cap` of a tenant depends on its own weight and a coarse host pressure class (RGX-AS-06, 09); tests: leakage bound in RGX-AS-11 | the observable is the host pressure class (`<= 3` levels) per `as_tick` | The pressure class remains observable (coarse, 3 levels). | (new) -> **BOUNDED-BY-BUDGET** | RGX-AS-09, 11 new; R3-RGX-59 |  |
| BOMB-48 | **Adaptive spawn: job admission control**: availability (unbounded number of admitted jobs under one host ceiling) | 10 000 jobs submitted at once | n/a | each admitted job still has `>= 1` clone (the sequential path) so work proceeds; the regex rules do not limit the number of jobs (RGX-AS-13) | work per job unchanged; clones `<= host_clone_ceiling` | The number of concurrently admitted jobs is a host policy (R3-RGX-58); the regex rules stay silent. | (new) -> **OPEN** | RGX-AS-13 new; R3-RGX-58 |  |
| BOMB-49 | **FROZEN: classifier unsoundness**: time (a pattern classified frozen that is exponential or polynomial on backtracking) | `(a+)+$`, `(a\|aa)+$`, `(x+x+)+y` (the negative list) | n/a | conservative classifier F1..F7 (RGX-FRZ-02, 03) plus the always-on step budget with bail-out (RGX-FRZ-12, RGX-LRN-20); property RGX-TST-38 (a) on generated nested/overlapping loops | a mis-classified pattern costs `<= bt_budget + C_cda` | A bug in the classifier costs at most the budget (never a wrong result). | (new) -> **CLOSED** | RGX-FRZ-02, 03, 12 new |  |
| BOMB-50 | **FROZEN: backtracking cost before bail-out**: time | a frozen program on an adversarial haystack | n/a | `bt_budget = ceil(4 * beta * (L + 1)) + 4 * beta`, bail-out to the CDA at the same logical step on every machine (RGX-FRZ-12) | total `<= bt_budget + C_cda` (`<= 5 * C_bt-bound + C_cda`) | Up to `4 * beta * (L + 1)` steps are wasted before a bail-out. | (new) -> **BOUNDED-BY-BUDGET** | RGX-FRZ-12 new |  |
| BOMB-51 | **FROZEN: persistent (recurrent) memory growth, poisoning, thrash, timing**: memory and confidentiality | a tenant fills the recurrent cache with distinct digests | n/a | bounded cache (`rm_cache_cap`, `rm_cache_bytes`), per-tenant and per-program isolation, deterministic logical-clock eviction, keyed 128-bit digests, `rm_cache = PerCall` for timing-sensitive callers (RGX-FRZ-10, 11, RGX-LRN-24) | memory `<= rm_cache_bytes` per program; no cross-tenant hit; cache state never changes a result | Hit/miss timing is observable by the tenant that owns the cache (own data only). | (new) -> **BOUNDED-BY-BUDGET** | RGX-FRZ-10, 11 new |  |
| BOMB-52 | **FROZEN: set staleness and versioning**: correctness of routing (an old or newer snapshot) | a program compiled at epoch 3 run at epoch 9; a serialised program from a newer engine | n/a | route recorded with `route_epoch`, re-checked once per epoch (RGX-LRN-13); a serialised routing is a hint recomputed by `from_bytes`; `ERR_RGX_CATALOG_VERSION` for a newer format (RGX-FRZ-05, 20) | results unchanged; routing at most one epoch stale | None open. | (new) -> **CLOSED** | RGX-LRN-13 new; RGX-FRZ-05 superseded |  |
| BOMB-53 | **FROZEN: digest collisions**: correctness (a collision in the recurrent cache returns a wrong fact) | `Q` lookups against `N` entries of one program | n/a | exact bytes up to 64, keyed 128-bit digest above (RGX-FRZ-10) | collision probability `<= Q * N / 2^128` per program | A collision (probability above) would return a wrong cached fact. | (new) -> **BOUNDED-BY-BUDGET** | RGX-FRZ-10 new |  |
| BOMB-54 | **FROZEN: interaction with adaptive k and spawn**: correctness of the cost model | a learned fragment whose `W` changes with the declared budgets | n/a | the router recomputes `W` and `k_cap` at compile time; entries store only `w_ref` for ranking; a race lane counts in `M_clone` and obeys `clone_cap` (RGX-LRN-35) | no stale cost is trusted | None open. | (new) -> **CLOSED** | RGX-LRN-35 new |  |
| BOMB-55 | **Learner poisoning (fake fragments, fake evidence)**: integrity of the set | a tenant submits many fragments or fake cost ratios | n/a | static gate G1 and simulated cost G2 decide admission (evidence only ranks); rate limits; `k`-anonymity quorum `N_q = 3` qualified tenants before the global set; private set meanwhile; quarantine on bail-out rate (RGX-LRN-19, 22, 23); TV-LP01..LP08 | a fragment enters the global set only with `>= 3` qualified tenants and passes the static gate: a poisoned entry costs at most `bt_budget + C_cda` per search (RGX-LRN-20) | Three colluding qualified tenants can place a sound, certified but useless fragment (costs capacity, not correctness). | (new) -> **BOUNDED-BY-BUDGET** | RGX-LRN-19, 22, 23 new; R3-RGX-63 |  |
| BOMB-56 | **Rank gaming (PageRank-style manipulation)**: integrity of the ranking (a fake fragment ranks above useful ones) | a ring of mutually referencing fake fragments, inflated usage | n/a | TrustRank: teleport only to seed and quorum-admitted entries, per-tenant caps on usage and edges, fixed 24 iterations in integer arithmetic (RGX-LRN-26, 27); TV-LR03, LR06 | a ring without a path from a trusted node has rank `0`; usage of one tenant counts at most `16` per epoch | A fragment reachable from a trusted node gains rank through it (intended). | (new) -> **CLOSED** | RGX-LRN-26, 27 new |  |
| BOMB-57 | **Learner privacy side channel**: confidentiality (speed reveals that another tenant uses a shape) | a tenant times compile and search of a probe pattern | n/a | shape-level global set, `k = 3` anonymity, admission delay `PRF mod 8`, isolated private sets and caches, same lookup cost on hit and miss (RGX-LRN-22, 24); TV-LX01..LX06 | at most 1 bit per fragment per epoch, and only for shapes produced by `>= 3` qualified tenants | A shape that three tenants use is learnable by a fourth (by design: shape-level). | (new) -> **BOUNDED-BY-BUDGET** | RGX-LRN-24 new; R3-RGX-59 |  |
| BOMB-58 | **Snapshot staleness, rollback and tampering**: integrity | replay of an old signed image; a forked chain; a flipped bit | n/a | Merkle root, signature, monotone epoch with a sealed counter, parent-root chain; a bad image is dropped and the previous snapshot kept (RGX-LRN-03, 05); TV-LI01..LI08 | no accepted image can lower the epoch or fork the chain | The sealed counter and the signing key custody belong to the host (R3-RGX-66). | (new) -> **CLOSED** | RGX-LRN-03, 05 new; R3-RGX-66 |  |
| BOMB-59 | **Learner resource exhaustion**: CPU and memory of the engine host | a flood of submissions or of expensive candidates | n/a | learner CPU share 2 %, memory 64 MiB, validation work `<= 2^28` units per epoch, drop-oldest rings, throttle until the next epoch; learning never blocks searching (RGX-LRN-21, 25) | learner cost `<= 2 %` CPU and `64 MiB` | None open. | (new) -> **CLOSED** | RGX-LRN-21, 25 new |  |
| BOMB-60 | **Canonicalisation collisions and false routing**: time (a different shape routed by a colliding fragment) | two shapes with equal canonical form but different cost | n/a | the canonical form keeps the Venn pattern, magnitude class and structure; entries are admitted at a level only if the certificate holds for **every** shape of the level (RGX-LRN-10); the whole-program classifier and cost model always run at routing (RGX-LRN-12); keyed 128-bit hash | a false route costs at most `bt_budget + C_cda`; hash collision `<= 2^-128 * Q * N` | A shape class of a level may be cheaper in some members than in others (speed only). | (new) -> **BOUNDED-BY-BUDGET** | RGX-LRN-08..12 new |  |
| BOMB-61 | **Frozen-set growth**: memory | unbounded stream of useful fragments | n/a | capacity `65 536` entries / `64 MiB` global, `1024` / `1 MiB` per tenant, eviction by score to 90 %, probation 2 epochs (RGX-LRN-28, 29) | memory `<= 64 MiB + tenants * 1 MiB` | None open. | (new) -> **CLOSED** | RGX-LRN-28, 29 new |  |
| BOMB-62 | **Trial race cost overhead**: time (the second lane duplicates work) | an unknown eligible pattern over a long haystack | n/a | trigger after `trial_floor` units and `W >= tau * beta`; lockstep lanes; loser cancelled and flushed; total `<= 2 * C_cda` (RGX-LRN-15, 16) | extra work `<= c_cda(remaining)` | Up to a factor 2 on the remaining work in the worst case, once per unknown fragment per tenant until admitted. | (new) -> **BOUNDED-BY-BUDGET** | RGX-LRN-15, 16 new; R3-RGX-64 |  |
| BOMB-63 | **Learner interplay with adaptive k and spawn**: correctness of limits | a race lane exceeds `clone_cap` or memory | n/a | a race lane counts in `M_clone` and obeys `clone_cap`; the trial is skipped when the cap or memory does not allow it (RGX-LRN-35) | no limit is exceeded | None open. | (new) -> **CLOSED** | RGX-LRN-35 new |  |
| BOMB-64 | **Eager arming of the reverse lane that no longer pays**: time (planned lane charge wasted) | an eagerly armed `a+b\|a` over data that does not overshoot | n/a | eager arm costs `crl_planned <= 2 * L` once, cancel by density or small region, strike and TTL (RGX-LRN-CRL-10, 11); results unaffected | wasted work `<= 2 * L + L / crl_speed` per call before the lazy discipline | One wasted arm per fragment per TTL window. | (new) -> **BOUNDED-BY-BUDGET** | RGX-LRN-CRL-09..11 new; R3-RGX-69 |  |
| BOMB-65 | **Stale snapshot for an eager `CRL` entry**: time | an entry quarantined after the program was compiled | n/a | re-check at the next search clears `eager`; instantiated tables do not depend on the entry (RGX-LRN-CRL-12) | at most one epoch of eager arms | None open. | (new) -> **CLOSED** | RGX-LRN-CRL-12 new |  |
| BOMB-66 | **NOT_WORTH oscillation**: time (arm/cancel across calls) | a fragment that alternates between worth and not worth | n/a | strikes with TTL `min(64, 8 * 2^(strikes - 1))` epochs, cleared only by a worthwhile lazy run; hysteresis inside a call (RGX-CRL-03, 09, RGX-LRN-CRL-10) | eager arms per fragment `<= 1` per TTL window | A pattern that flips every few epochs pays one wasted arm per window. | (new) -> **BOUNDED-BY-BUDGET** | RGX-LRN-CRL-10 new |  |
| BOMB-67 | **Tail-fragment canonicalisation collisions**: time | two tails with equal canonical shape but different overshoot behaviour | n/a | the entry is admitted at a level only if the static eligibility holds for every shape of the level; whole-program eligibility is re-run at routing (RGX-LRN-CRL-06, 09) | a mis-route costs `<= crl_planned` | None open beyond the speed cost. | (new) -> **CLOSED** | RGX-LRN-CRL-06 new |  |
| BOMB-68 | **Reverse-lane memory residue between searches and tenants**: confidentiality (stale tables or checkpoints) | a pooled lane reused by another tenant | n/a | generation tags, zero-fill on reuse, flush on cancel, per-tenant pools (RGX-CRL-13, RGX-LRN-CRL-20) | no byte of a previous search is readable | None open. | (new) -> **CLOSED** | RGX-LRN-CRL-20 new |  |
| BOMB-69 | **CONV: wrong routing from learned gains**: time | a gain learned on one target mix applied to another | n/a | gains bounded `[1/4, 4]`, damped by 2 per epoch, margin `1.25`, demotion when `g >= 1 / margin`, bail-out quarantine (RGX-CONV-12, 22, 26) | a wrong choice costs at most the margin and the budget: `<= conv_budget + S_cda + C_cda` | Speed loss up to a factor `~4` until the next epoch. | (new) -> **BOUNDED-BY-BUDGET** | RGX-CONV-12, 20, 22 new; R3-RGX-71, 72 |  |
| BOMB-70 | **CONV: exploration overhead**: time | exploration on every uncertain call | n/a | epsilon `1/32` by a deterministic PRF, only in the uncertainty band, hard cap 3 % of the work so far, skipped when no second lane is available (RGX-CONV-21) | overhead `<= 3 %`; measured `2.8 %` over 512 calls (TV-CQ) | None above the cap. | (new) -> **BOUNDED-BY-BUDGET** | RGX-CONV-21 new; R3-RGX-73 |  |
| BOMB-71 | **CONV: exponential backtracking and bail-out cost**: time | `(a+)+$` routed to CONV under the tiny-input guard | n/a | certificate or tiny-input guard (`L <= 4096`, `ops <= 256`), always-on `conv_budget`, bail-out to the CDA (RGX-CONV-06, 07); TV-CN01..CN10 | total `<= conv_budget + S_cda + C_cda`; for `L <= 4096` at most `4 * 2 * nodes * 4097` steps wasted | The wasted steps before the bail-out (bounded, small for tiny `L`). | (new) -> **BOUNDED-BY-BUDGET** | RGX-CONV-06, 07 new; R3-RGX-71 |  |
| BOMB-72 | **CONV: compile-cache growth and poisoning**: memory and availability | a tenant compiles 10 000 distinct patterns | n/a | bounded cache (4096 entries, 16 MiB), per-tenant quota 256, logical-clock LRU, own entries evicted first, key without foreign data (RGX-CONV-25); TV-CK01 | memory `<= 16 MiB`; other tenants keep their entries | None open. | (new) -> **CLOSED** | RGX-CONV-25 new |  |
| BOMB-73 | **CONV: multi-objective weight gaming**: time (a caller sets weights to force a bad strategy for itself or others) | `cost_weights = (0, 1, 0)` | n/a | weights are declared per call, range checked, affect only the caller's routing; results unchanged (RGX-CONV-13, 27; RGX-TST-41) | no effect on other tenants or on results | None open. | (new) -> **CLOSED** | RGX-CONV-13, 27 new |  |
| BOMB-74 | **CONV: dialect differences with the CDA**: correctness (a corner where the lean VM and the CDA differ) | empty-iteration rules of nullable loops, look-behind, atomic forms | n/a | the corner classes are excluded from eligibility (RGX-CONV-06, 16, 31); equivalence tests against CPython and the oracle: `7088` comparisons, `0` differences (TV-CE); a new corner is added to the exclusion list, never to the routing | results identical on every eligible program (RGX-CONV-08) | An undiscovered corner would show as a difference in the equivalence tests; the CDA remains the oracle. | (new) -> **BOUNDED-BY-BUDGET** | RGX-CONV-08, 31 new; R3-RGX-74 |  |
| BOMB-75 | **Tenant model of the learner is host-defined**: integrity (quorum and sybil rules need tenants, jobs and account age) | a host without tenant tokens | n/a | the learner needs `tenant_token`, `job_token`, `tenant_age` from the host; without them the rules degrade to per-process identities and the global quorum is `N_q` processes (RGX-LRN-22) | private sets and the static gate hold regardless | Without a real tenant model the sybil resistance of the quorum is weak (the static gate and budgets still bound the cost). | (new) -> **OPEN** | RGX-LRN-22, 24 new; R3-RGX-76 |  |

## 15.3 Options for the rows that are OPEN or weakly bounded

Each option is a choice for the owner; **recommended** marks the author's recommendation. Nothing outside the listed rules was changed.

**BOMB-08 (Iteration APIs rescan the overshoot (`find_all`, `replace_all`, `split`, `captures_all`), BOUNDED-BY-BUDGET)**

- A: keep (decided): counter-free backward mode with the lazy CRL on top, budgeted route for the rest
- B: later: prove a counter-window backward mode for counted programs (research; not planned)
- C: let class (c) fall back to the plain quadratic forward iteration with a warning event instead of an error

**BOMB-38 (CRL tail summary memory, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: keep interface tables for two blocks only (smaller, more recompute)
- C: spill checkpoints to `$tier4_zram` when above 8 MiB

**BOMB-41 (CRL threshold mis-tuning and wasted overlap reads, BOUNDED-BY-BUDGET)**

- A: keep the proposed defaults (current)
- B: self-tune `crl_speed` from the measured lane rate (non-deterministic: not allowed)
- C: arm only when `rescan > 8 * adv + 65536` (fewer arms, more forward rescan)

**BOMB-43 (Adaptive k: haystack larger than the declared target size, BOUNDED-BY-BUDGET)**

- A: keep (declare `target_size` per call class)
- B: re-derive `k_cap` at run time from the actual length (non-portable)
- C: refuse haystacks above `4 * target_size`

**BOMB-47 (Adaptive spawn: timing side channel, BOUNDED-BY-BUDGET)**

- A: keep the 3-level pressure class (current)
- B: remove host pressure from the controller (fair share and budget only)
- C: add random-but-deterministic jitter per tenant epoch

**BOMB-48 (Adaptive spawn: job admission control, OPEN)**

- A: delegate admission control to the host scheduler (recommended: it owns the queue)
- B: add `max_jobs_per_tenant` to the regex options
- C: reject new jobs when the host pressure class is the highest

**BOMB-50 (FROZEN: backtracking cost before bail-out, BOUNDED-BY-BUDGET)**

- A: keep `frozen_kappa = 4` (current)
- B: lower to 2 (less waste, more bail-outs)
- C: adaptive kappa from the learned bail-out rate (speed only)

**BOMB-51 (FROZEN: persistent (recurrent) memory growth, poisoning, thrash, timing, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: disable the persistent cache by default
- C: per-call cache only for tenants flagged timing-sensitive

**BOMB-53 (FROZEN: digest collisions, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: verify a hit by comparing the stored bytes (exact, more memory)
- C: 256-bit digest

**BOMB-55 (Learner poisoning (fake fragments, fake evidence), BOUNDED-BY-BUDGET)**

- A: keep `N_q = 3` (current)
- B: raise `N_q` to 5
- C: require owner approval for global admission

**BOMB-57 (Learner privacy side channel, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: add `learn_mode = Private` as the default for sensitive tenants
- C: global set from seed and offline vetting only

**BOMB-60 (Canonicalisation collisions and false routing, BOUNDED-BY-BUDGET)**

- A: keep three levels (current)
- B: only `L0` entries
- C: verify the shape on a hit (exact tree comparison, `O(fragment)`)

**BOMB-62 (Trial race cost overhead, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: race only a fraction of the lane speed (`1/4`)
- C: trial only on explicit request

**BOMB-64 (Eager arming of the reverse lane that no longer pays, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: eager only when the learned benefit ratio exceeds 16
- C: never arm eagerly (lazy only)

**BOMB-66 (NOT_WORTH oscillation, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: exponential TTL without cap
- C: permanent NOT_WORTH after 5 strikes (needs owner override to clear)

**BOMB-69 (CONV: wrong routing from learned gains, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: per-`L` bucket gains
- C: gains only from the global set (slower to adapt)

**BOMB-70 (CONV: exploration overhead, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: exploration off by default (learning only from races)
- C: cap 1 %

**BOMB-71 (CONV: exponential backtracking and bail-out cost, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: certified patterns only (no guard route)
- C: lower `conv_tiny_len` to 1024

**BOMB-74 (CONV: dialect differences with the CDA, BOUNDED-BY-BUDGET)**

- A: keep (current)
- B: run CONV and CDA as a race on the first call of each pattern (cross-check)
- C: restrict CONV to the certified, corner-free subset

**BOMB-75 (Tenant model of the learner is host-defined, OPEN)**

- A: the host provides tenant tokens and account age (recommended)
- B: global set from seed and offline vetting only (no online global admission)
- C: proof-of-work or deposit per tenant

## 15.4 Decisions the owner must make

| Id | Decision | Row |
| :-- | :-- | :-: |
| R3-RGX-50 | DECIDED 2026-11-13: backward mode only for counter-free programs; rest on the forward rescan budget | BOMB-33, BOMB-08 |
| R3-RGX-44 | the per-byte ceiling `max_work_per_byte` (65 536) and the rejection of larger patterns | BOMB-30, BOMB-34 |
| R3-RGX-46 | defaults of the new caps (`k_hard`, `cache_bytes`, `memo_cap`, `reorder_cap`, `job_max_clones`, `cost_per_byte`, `max_rm_members`, output limits) | many |
| R3-RGX-49 | `pyre.compile` enables RM by default (exception to RGX-RMM-17 item 3) | BOMB-20 |
| R3-RGX-51 | companion reverse lane defaults (`crl_theta`, `crl_c`, `crl_min_remaining`, `crl_speed`, `crl_max_arms`, window 16) | BOMB-37..42 |
| R3-RGX-52 | `companion_lane` default on for eligible programs | BOMB-08 |
| R3-RGX-53 | chunk-local iterations never arm a lane | BOMB-08, BOMB-38 |
| R3-RGX-54 | machine-dependent limits are not implemented (measured values only through `calibrate`) | BOMB-12, BOMB-43..45 |
| R3-RGX-58 | job admission control (host policy) | BOMB-48 |
| R3-RGX-59 | timing side channels of spawn and of the learned set | BOMB-47, BOMB-57 |
| R3-RGX-60 | ANSWERED: backtracking only for frozen-set fragments, the bounded trial and the CONV lane under certificate or guard | BOMB-49..52, BOMB-71 |
| R3-RGX-63..66 | learner defaults, trial thresholds, ranking constants, snapshot signature and key custody | BOMB-55..62 |
| R3-RGX-69 | reverse-lane learning defaults | BOMB-64..68 |
| R3-RGX-71..75 | CONV defaults, cost-model constants, exploration, dialect corners, compile cache | BOMB-69..74 |
| R3-RGX-76 | tenant model of the learner | BOMB-75 |
| R3-RGX-48 | capture trace `O(len)` time with `O(sqrt(len))` space versus `O(len log len)` with `O(log len)` | BOMB-09 |
| R3-RGX-47 | single-token look-around as FSA assertions (changes support-matrix rows 21 and 22) | BOMB-20, BOMB-29 |

