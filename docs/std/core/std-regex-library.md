# STANDARD REGEX & SYSTEMS GREP LIBRARY SPECIFICATION ($std::regex / $std::re)

- **NOTE**: This specification defines the complete Standard Regular Expression & Systems Grep Library (`$std::regex`, aliased as `$std::re`). Built on top of the Divergent Greedy Parallel, Pipelined & Recurrent-Cached Automata Engine ([`regex-parser-engine.md`](../../engines/regex-parser-engine.md)), it unifies the capabilities of Python `re`, Java `java.util.regex`, Rust `regex`, RE2, PCRE2, C++ `<regex>`, Go `regexp`, and Linux systems utilities (`grep`, `vgrep`, `igrep`, `ripgrep`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 3, owner redesigns)**: this library gained the **self-cloning parallel API** (chapter 17: `ParallelPolicy`, `find_iter_parallel`, `find_all_parallel`, `replace_all_parallel`, `split_parallel`, `is_match_parallel`, `PatternSet` equivalents, `ParallelStats`), the **Python `re` compatibility module** `$std::regex::pyre` (chapter 18, rule book Section 14), the **counting-state** repetition bound `2^32 - 2`, the **recurrent-memory matcher** with `cost_budget` / `memory_budget`, and the **immediate-flush** statistics. Renamed names keep deprecated aliases (rule book 7.10.1, 7.15.7).
- **NOTE (rule book)**: the pattern language, match semantics, limits, engine invariants and state-machine rules that this library relies on are normative in [`../../others/regex-rules.md`](../../others/regex-rules.md) (rule ids `RGX-<AREA>-<nn>`; chapter 16 below maps them to the chapters of this document). Where the two disagree the rule book governs.
- **NOTE (round 2)**: the **default engine is the counting divergent automaton (CDA)**: states are proportional to the pattern, matching a fixed pattern costs **`O(len(target))` time and `O(m + n_div * k)` space** independent of the target and of the repetition bounds (a counted repetition is one counting state; `a{4000000000}` costs one counter), with **no backtracking anywhere** (rule book 7.15). Features that are not regular (backreferences, look-around, atomic groups, possessive quantifiers) are available only through the opt-in **recurrent-memory matcher** (RM, `Engine::RecurrentMemory`, section 12.2), which runs the same fork mechanism on the volatile recurrent memory under an explicit **cost budget and memory budget**; the former bounded backtracker no longer exists; the earlier wording that promised `O(n)` for patterns with backreferences/look-around was incorrect and is replaced throughout. Patterns are written as raw strings (`r"..."`, [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md) section 4.2). Errors are the typed `$enum` `RegexError` (section 15.2).

## Table of contents

1. Architecture & sub-namespace layout (execution classes)
2. Pattern syntax reference (engine support per construct)
3. Regex flags, options & engines (`$std::regex::compile`)
4. Core structs, capture groups & match objects
5. The `Pattern` class (compiled D-FSA object), `PatternSet`, replacement templates
6. Zero-copy streaming iterator (`MatchIterator`) & chunked stream matching
7. Systems grep utility engine (`GrepEngine`)
8. Standalone global convenience functions
9. Direct memory-mapped / direct-I/O traversal of large files
10. Formal state machine lifecycle model (`$stmac`)
11. Hardware SIMD literal prefix & D-FSA pipeline (`$pl`)
12. Engine selection, match semantics & limits
13. Export declarations (`$export`)
14. Practical implementation & ingestion examples
15. Extended API reference: ReDoS immunity, errors, safety & parity
16. Rule book alignment (`regex-rules.md`)
17. Self-cloning parallel API (`ParallelPolicy`, `*_parallel`, statistics)
18. Python `re` compatibility module (`$std::regex::pyre`)
19. Adaptive limits and `calibrate`
20. The FROZEN lane and the recurrent cache
21. The frozen set with online learning (read-only API) and the learned reverse lanes
22. The conventional strategy CONV, the router and one-shot calls

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::regex` provides a unified, production-grade text scanning, pattern matching, substitution, and high-throughput systems search library:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::regex::compile`** | Pattern parsing, regex flags/options, D-FSA state table synthesis, literal prefix/required-substring extraction | `$vmem.$tier0_cache` |
| **`$std::regex::match`** | High-level search, match, fullmatch, findall, and named capture group extraction | `$vmem.$tier2_dram` |
| **`$std::regex::stream`** | Zero-copy streaming iterators (`finditer`), chunk-boundary-safe `StreamMatcher`, continuous pipelined token scanning | `$vmem.$tier2_dram` |
| **`$std::regex::grep`** | Linux line matching, inverted search (`vgrep`), case-insensitive (`igrep`), context line extraction, directory walking | `$vmem.$tier5_storage` (mmap / direct I/O) |
| **`$std::regex::replace`** | Template substitutions, dynamic lambda callbacks (`sub_func`), in-place buffer patching | `$vmem.$tier2_dram` |
| **`$std::regex::set`** | `PatternSet`: match thousands of patterns in one pass | `$vmem.$tier2_dram` |

## 1.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | `Pattern.compile*`, `is_match`, `find*`, `captures*`, `split*`, `sub*`, `escape`, iterators over in-memory text | runs on the calling routine; never parks, never locks (compiled patterns are immutable). A search over text larger than `4 MiB` inserts a cooperative `$yield` every `1 MiB` of input so a long scan never starves peers |
| **ASYNC (parallel)** | every `*_parallel` entry point of chapter 17 (`find_iter_parallel`, `find_all_parallel`, `replace_all_parallel`, `split_parallel`, `is_match_parallel`, `PatternSet` equivalents) | return `$handle[..]`; clones are created asynchronously by the host controller; the sequential entry points keep their COMPUTE class; no gate is added (rule book RGX-CLONE-10, RGX-CLONE-58) |
| **ASYNC** | everything touching storage or the network: `GrepEngine.search_file/search_directory/count_matches`, `grep`/`vgrep`/`igrep`, `Pattern.find_iter_file`, `StreamMatcher.feed_from` | return `$handle[...]`; the file is read through `io_uring`/IOCP (`$std::io`), completion via `$intr_cycle` |
| **SYNC-GATE** | none | the library owns no ISR, page-table commit, or durability fence; the mmap of section 9 is requested ASYNC and its page-table commit is the engine's gate |

---

# 2. PATTERN SYNTAX REFERENCE

Syntax is the Rust `regex`/RE2 dialect extended with the Perl/PCRE constructs that have a recurrent-memory implementation. Column "Engine" says where a construct is available: **L** = the linear CDA (default; the capped lazy DFA and the one-pass automaton are optional accelerators of it) and the recurrent-memory matcher; **B** = **RM** (recurrent-memory matcher) only (`RegexFlags.RecurrentMemory` or `Engine::RecurrentMemory`; a **B** construct under the default engine is `Err(ERR_RE_UNSUPPORTED_FEATURE)` at *compile* time, never a silent fallback; the letter `B` is kept for stable citations).

| Construct | Meaning | Engine |
| :--- | :--- | :-: |
| `abc`, `\.` | literal bytes/scalars; `\` escapes any ASCII punctuation | L |
| `.` | any scalar except `\n` (any scalar with `DotAll`) | L |
| `\d \D \w \W \s \S` | Unicode digit (`Nd`) / word (`Alphabetic + M + Nd + Pc + Join_Control`) / `White_Space`; ASCII-only with `AsciiOnly` | L |
| `\N` | any scalar except `\n`, independent of `DotAll` | L |
| `\h \H \v \V \R` | horizontal space / vertical space / any line break (`\r\n`, `\n`, `\x0B`, `\x0C`, `\r`, `\x85`, ` `, ` `) | L |
| `\x41 \x{1F600} \U{1F600} \n \r \t \f \a \0` | scalar escapes (`\x{...}` and `\U{...}` take 1 to 6 hex digits up to `10FFFF`; a surrogate or a larger value is `ERR_RE_PATTERN_SYNTAX_ERROR`; `\uXXXX` and `\UXXXXXXXX` do not exist, `\u` is the unsigned specifier; escape rules RGX-ESC-09, RGX-ESC-12) | L |
| `[abc] [^abc] [a-z]` | character classes; `-` literal at either end; `]` first is literal | L |
| `[[:alpha:]] [[:^digit:]]` | POSIX classes (`alnum alpha ascii blank cntrl digit graph lower print punct space upper word xdigit`) | L |
| `\p{L} \p{Lu} \p{Greek} \p{scx=Latn} \p{Script=Han} \pN \P{Nd}` | Unicode general category / script / script-extension / binary property (`Alphabetic`, `Emoji`, `White_Space`, ...); unknown name = `ERR_RE_UNKNOWN_UNICODE_PROPERTY` | L |
| `[a-z&&[^aeiou]] [\p{L}--\p{Greek}] [a-z~~0-9]` | class set operations: intersection `&&`, difference `--`, symmetric difference `~~`; nesting allowed | L |
| `^ $ \A \z \Z` | line/text anchors: `^`/`$` are text boundaries unless `Multiline`; `\A`/`\z` always text boundaries; `\Z` = before optional final `\n` | L |
| `\b \B \b{start} \b{end}` | word boundary / non-boundary / start- and end-of-word assertions (Unicode word definition) | L |
| `\G` | anchor at the search start offset (`find_at`) | L |
| `\X` | extended grapheme cluster (UAX #29) | L |
| `* + ? {n} {n,} {n,m}` | greedy repetition; one counting state each, counts up to `4294967294` (a bound above `RegexOptions.max_repeat` is `ERR_RE_QUANTIFIER_OVERFLOW`); bounds are written `{100000}` or `{100_000}` (rule book RGX-CNT-05) | L |
| `*? +? ?? {n,m}?` | lazy (non-greedy) repetition | L |
| `*+ ++ ?+ {n,m}+` | possessive repetition (no give-back) | B |
| `(...)` | numbered capture group (1-based, by opening parenthesis) | L |
| `(?:...)` | non-capturing group | L |
| `(?P<name>...)`, `(?<name>...)` | named capture; both spellings accepted; names are `[A-Za-z_][A-Za-z0-9_]{0,31}`, unique (`ERR_RE_DUPLICATE_GROUP_NAME`) | L |
| `(?i) (?-i) (?i:...) (?imsxaUuR-imsxaUuR:...)` | inline flag setting for the rest of the group / for the group | L |
| `(?>...)` | atomic group (no backtracking into it) | B |
| `\1 \2 (?P=name) \k<name> \k{name}` | backreference to an earlier group | B |
| `(?=...) (?!...) (?<=...) (?<!...)` | look-ahead / look-behind; look-behind bodies must be bounded (`ERR_RE_LOOKBEHIND_UNBOUNDED` otherwise) | B |
| `\| ` | alternation: leftmost-first (Perl) priority by default | L |
| `(?#comment)` | inline comment | L |
| `\Q...\E` | literal span (PCRE/Java) | L |
| `\K`, conditionals `(?(1)a\|b)`, recursion `(?R)`, `(*VERB)` | **not provided** (see section 15.3, Not provided) | - |

Extended mode (`Extended`, flag `x`): unescaped whitespace is ignored outside classes and `#` starts a comment to end of line. The pattern source is UTF-8; a non-UTF-8 pattern is `ERR_RE_INVALID_UTF8_INPUT`. Byte-mode patterns (`(?-u)` or `RegexFlags.AsciiOnly` on a `BytePattern`, section 6) match arbitrary bytes and permit `\xFF`.

---

# 3. REGEX FLAGS, OPTIONS & ENGINES ($std::regex::compile)

Compilation and matching behaviors are governed by the bitflag enumeration `RegexFlags`; inline letters are in the comment (`(?imsxaUuR)` syntax):

```vetra
$enum: RegexFlags {
    None             <- 0x0000,
    IgnoreCase       <- 0x0001,  # 'i' flag: case-insensitive matching (Unicode simple case folding CaseFolding C+S; ASCII folding under AsciiOnly)
    Multiline        <- 0x0002,  # 'm' flag: '^' and '$' anchor to newline boundaries
    DotAll           <- 0x0004,  # 's' flag: '.' matches any character including newline
    Extended         <- 0x0008,  # 'x' flag: Ignore whitespace and allow '#' comments
    AsciiOnly        <- 0x0010,  # 'a' flag: Restrict \w, \d, \s, \b to standard ASCII range
    Unicode          <- 0x0020,  # 'u' flag: Full Unicode case folding and property support
    InvertMatch      <- 0x0040,  # 'v' flag: Invert match logic (Linux vgrep mode)
    LineNumbers      <- 0x0080,  # 'n' flag: Track and report 1-based line numbers
    CountOnly        <- 0x0100,  # 'c' flag: Output only total matching count
    MemoryMapped     <- 0x0200,  # Direct kernel-bypass memory mapping for large files
    SwapGreed        <- 0x0400,  # 'U' flag: swap greedy/lazy meaning of quantifiers
    CrLf             <- 0x0800,  # 'R' flag: '^', '$' and '.' treat "\r\n" as one line terminator
    Literal          <- 0x1000,  # pattern text is a plain literal (no metacharacters)
    RecurrentMemory        <- 0x2000,  # force the recurrent-memory matcher (enables backrefs/look-around)
    LeftmostLongest  <- 0x4000,  # POSIX semantics: leftmost-longest instead of leftmost-first
    NoCaptures       <- 0x8000,  # skip capture bookkeeping (is_match/find only): 2-5x faster on large inputs
    Bytes            <- 0x10000, # byte mode: haystack is $buf[u8], atoms are bytes where Unicode is off (BytePattern)
    PosixBasic       <- 0x20000, # POSIX BRE front-end, implies LeftmostLongest
    PosixExtended    <- 0x40000, # POSIX ERE front-end, implies LeftmostLongest
    PythonRe         <- 0x80000  # Python re compatibility dialect (rule book Section 14, module $std::regex::pyre); conflicts with the POSIX flags and LeftmostLongest
}
```

`RegexFlags` composition uses the flag-enum operators (`|`, `&`, `contains`) of [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) section 4.3. Defaults: matching is **byte-offset based over UTF-8**; in text mode Unicode semantics are **on by default**: `\w \d \s \b` and case folding use the Unicode definitions, and `AsciiOnly` (or `(?a)`, `(?-u)`) restricts them to ASCII (regex-rules.md RGX-UNI-03; the earlier statement "ASCII-only unless `Unicode` is set" contradicted section 2 of this document and the engine, and is withdrawn); `Unicode` is the explicit spelling of the default; `Unicode` and `AsciiOnly` together are `ERR_RE_CONFLICTING_FLAGS`, as are `Literal` with `Extended`, `LeftmostLongest` with `RecurrentMemory`, and `PosixBasic` with `PosixExtended`. `Bytes`, `PosixBasic` and `PosixExtended` are the engine-level flags of the same enum (regex-rules.md RGX-FLG-01, RGX-GRM-14).

```vetra
$enum: Engine : u8 {
    Auto = 0,        # literal -> prefilter -> one-pass / capped lazy DFA (optional accelerators) -> CDA; RecurrentMemory only if the pattern needs it AND RecurrentMemory is allowed
    Dfa = 1,         # capped lazy-DFA accelerator only (no captures; ERR_RE_DFA_STATE_LIMIT_EXCEEDED when the cap is exceeded)
    PikeVm = 2,      # test alias: the PikeVM ORACLE (rule book RGX-CDA-21); `Cda` below is the production engine
    OnePass = 3,     # anchored one-pass DFA with captures (error if the pattern is ambiguous)
    RecurrentMemory = 4,   # recurrent-memory matcher on the CDA fork mechanism (backrefs, look-around, atomic, possessive; Python conditionals)
    Cda = 5,               # the counting divergent automaton forced (test and tuning)
    Frozen = 6,            # the FROZEN backtracking lane forced; ERR_RE_UNSUPPORTED_FEATURE when the pattern is not FROZEN (RGX-FRZ-01)
    Conv = 7               # the conventional lean backtracking lane forced; ERR_RE_UNSUPPORTED_FEATURE when not eligible (RGX-CONV-01)
}

$enum: FrozenMode : u8 { Off = 0, Seed = 1, Learned = 2, Analyzed = 3 }   # frozen-set routing (RGX-LRN-01); the former value Catalog is Seed
$enum: LearnMode : u8 { Off = 0, Private = 1, Shared = 2, Test = 3 }        # Test(seed) in test builds only (RGX-LRN-33)
$enum: ConvMode : u8 { Off = 0, On = 1 }
$struct: CostWeights { f32 w_setup; f32 w_work; f32 w_memory; }               # declared, each in [0, 1000], else ERR_RE_CONFLICTING_FLAGS (RGX-CONV-10)
$enum: RmCacheMode : u8 { Off = 0, On = 1, PerCall = 2 }
$struct: ComputeProfile { u32 lanes; u32 cores; u32 clones; }
$enum: Dialect : u8 { Vetra = 0, PythonRe = 1 }          # PythonRe == RegexFlags::PythonRe; also implied by $std::regex::pyre
$enum: LinearMode : u8 { StrictLinear = 0, Budgeted = 1 }  # rule book RGX-CDA-11
$enum: CaptureScheme : u8 { Trace = 0, Slots = 1 }         # rule book RGX-CDA-20

$struct: RegexOptions {
    RegexFlags flags <- RegexFlags::None;
    Engine engine <- Engine::Auto;
    u64 size_limit <- 10485760;          # compiled program bytes (10 MiB); exceeding = ERR_RE_SIZE_LIMIT_EXCEEDED
    u64 dfa_size_limit <- 2097152;       # table bytes of the capped lazy-DFA accelerator (2 MiB); the accelerator also has the state cap 4 * m + 8 and is then PERMANENTLY disabled (no clear, no thrash; rule book RGX-CDA-19)
    u32 nest_limit <- 250;               # parenthesis nesting depth (ERR_RE_NEST_LIMIT_EXCEEDED)
    u32 max_repeat <- 4294967294;        # largest counted-repetition bound: counting states do not expand, so this is a policy knob (RGX-CNT-22); lower it for untrusted patterns
    u64 cost_budget <- 10000000;         # recurrent-memory cost units per search (scaled with the haystack and shared per job: job_cost_budget = 4 * cost_budget + cost_per_byte * L, RGX-BMB-14) (entry updates + 4 per allocation, credited on flush); 0 = unlimited (ERR_RE_COST_BUDGET_EXCEEDED)
    u64 memory_budget <- 67108864;       # live bytes of the volatile recurrent memory and sub-run stack, 64 MiB; 0 = unlimited (ERR_RE_MEMORY_BUDGET_EXCEEDED)
    u32 k_max <- 64;                     # lane width of one vector step (RGX-CDA-11)
    u32 max_div_states <- 4096;          # divergent states per program (RGX-CDA-08)
    LinearMode linear_mode <- LinearMode::StrictLinear;   # outside the linear class: compile-time error (default) or budgeted run
    CaptureScheme capture_scheme <- CaptureScheme::Trace;
    Dialect dialect <- Dialect::Vetra;
    u32 k_hard <- 65536u32;               # rejection threshold of k_static in words or entries (rule book RGX-BMB-06); k_max stays the lane width
    u32 max_work_per_byte <- 65536u32;    # static per-byte work ceiling (RGX-BMB-07)
    u64 compile_work_budget <- 0u64;      # 0 = 64 * |pattern| + 1000000 (RGX-BMB-13)
    u32 rescan_factor <- 4u32;            # forward iteration rescan budget 4 * L + 4096 bytes per call (RGX-BMB-03)
    u32 cost_per_byte <- 64u32;           # RM budget per haystack byte (RGX-BMB-14)
    u32 max_rm_members <- 16u32;          # RM members per PatternSet
    u64 max_output_bytes <- 0u64;         # 0 = 8 * L + 16 MiB for replace/split/sub (RGX-BMB-23)
    u32 max_template_expansion <- 4096u32;
    u64 cache_bytes <- 67108864u64;       # bounded by BYTES: 64 MiB LRU, programs above 1 MiB are not cached (RGX-BMB-12)
    u64 target_size <- 4294967296u64;      # declared target-size class (RGX-AK-02)
    u64 work_budget_units <- 0u64;         # 0 = 65536 * target_size: declared logical work budget (RGX-AK-02, RGX-AW-01)
    ComputeProfile compute_profile <- ComputeProfile { lanes: 64u32, cores: 1u32, clones: 1u32 };   # DECLARED values, never detected hardware
    u32 k_abs <- 1048576u32;               # absolute sanity bound (alias k_hard, RGX-AK-03)
    f32 ak_grow_hi <- 0.75f32;  f32 ak_shrink_lo <- 0.125f32;  u32 ak_hold <- 4096u32;
    u64 swl_window <- 0u64;  u64 swl_latency_bytes <- 0u64;  u32 swl_hold <- 4u32;  u32 swl_rescan_ratio <- 2u32;   # stream window lane (RGX-SWL-09)
    u32 lka_block_bits <- 0u32;            # 0 = ceil(sqrt(L * |A|)) (RGX-LKA-02)
    LearnMode learn_mode <- LearnMode::Shared;  u64 trial_floor <- 4194304u64;  f32 trial_tau <- 4.0f32;     # learned set (RGX-LRN-39)
    bool crl_learn <- true;  u32 crl_worth <- 4u32;  u32 crl_notworth_ttl <- 8u32;  u32 crl_notworth_cap <- 64u32;  u8 crl_lanes_max <- 2u8;   # reverse lanes (RGX-LRN-CRL-26)
    ConvMode conv_mode <- ConvMode::On;  u32 conv_tiny_len <- 4096u32;  u32 conv_tiny_ops <- 256u32;  f32 conv_kappa <- 4.0f32;  u32 conv_stack_cap <- 1048576u32;   # CONV (RGX-CONV-30)
    CostWeights cost_weights <- CostWeights { w_setup: 1.0f32, w_work: 1.0f32, w_memory: 16.0f32 };  u32 expected_calls <- 1u32;  f32 route_margin <- 1.25f32;
    f32 explore_rate <- 0.03125f32;  f32 explore_cap <- 0.03f32;  u32 compile_cache_entries <- 4096u32;  u64 compile_cache_bytes <- 16777216u64;
    FrozenMode frozen_mode <- FrozenMode::Learned;  f32 frozen_gamma <- 2.0f32;  f32 frozen_kappa <- 4.0f32;  u8 k_la <- 1u8;  u8 u_max <- 6u8;
    u32 bt_memo_cap <- 65536u32;  u32 bt_backref_cap <- 4096u32;
    RmCacheMode rm_cache <- RmCacheMode::On;  u32 rm_cache_cap <- 1048576u32;  u64 rm_cache_bytes <- 16777216u64;   # recurrent cache of the FROZEN lane (RGX-FRZ-10)
    bool companion_lane <- true;          # lazy companion reverse lane for eligible iterating calls (RGX-CRL-18); results never depend on it
    u32 crl_theta <- 2u32;  u32 crl_c <- 4096u32;  u64 crl_min_remaining <- 262144u64;   # trigger: rescan > theta * advanced + c, thresholds x4 per re-arm
    u32 crl_speed <- 4u32;  u32 crl_max_arms <- 3u32;  u32 crl_density_window <- 16u32;
}
```

---

# 4. CORE STRUCTS, CAPTURE GROUPS & MATCH OBJECTS

## 4.1 Capture Group Descriptor
Tracks submatch byte offsets and named group bindings:
```vetra
$struct: CaptureGroup {
    u32 index;                  # 1-based capture group index (0 = full match)
    string name;                # Named group identifier from (?P<name>...) ("" if unnamed)
    u64 start_byte;             # Inclusive starting byte offset
    u64 end_byte;               # Exclusive ending byte offset
    string value;               # Extracted string content
    bool participated;          # false when the group did not take part in the match (e.g. the unused arm of an alternation)
}
```

## 4.2 Match Object (Synthesizing Python `re.Match`, Java `MatchResult`, Rust `Captures`, Go Submatches)
```vetra
$struct: Match {
    string matched_text;
    u64 start_byte;
    u64 end_byte;
    u64 line_number;
    $list[CaptureGroup]: groups;
    $dict[string, CaptureGroup]: named_groups;

    $fn:"span"() -> (u64, u64) {
        $ret (start_byte, end_byte);
    }

    $fn:"group"(u32 index) -> Option[string] {
        if (index == 0) {
            $ret Some(matched_text);
        }
        for (g in groups) {
            if (g.index == index && g.participated) {
                $ret Some(g.value);
            }
        }
        $ret None;
    }

    $fn:"group_span"(u32 index) -> Option[(u64, u64)];

    $fn:"group_by_name"(string name) -> Option[string] {
        if (named_groups.contains_key(name)) {
            $var: CaptureGroup g <- named_groups.get(name).unwrap();
            if (g.participated) { $ret Some(g.value); }
        }
        $ret None;
    }

    $fn:"all_groups"() -> $list[string] {
        $var: $list[string] result <- [];
        for (g in groups) {
            result.push(g.value);
        }
        $ret result;
    }

    $fn:"to_dict"() -> $dict[string, string] {
        $var: $dict[string, string] map <- {};
        for ((k, v) in named_groups) {
            if (v.participated) { map.insert(k, v.value); }
        }
        $ret map;
    }

    # template expansion: "$1-${name}" / "\1-\g<name>" -> text (see section 5.3)
    $fn:"expand"(string template) -> Result[string, RegexError];
}
```

`Match.start_byte`/`end_byte` are byte offsets into the searched text; `line_number` is `0` unless the search tracked lines (`LineNumbers`, grep). A group that did not participate has `participated == false`, `value == ""`, and `start_byte == end_byte == u64::MAX`; `group(i)` returns `None` for it (Python returns `None`, Java `null`; Rust `Option`).

---

# 5. THE `Pattern` CLASS (COMPILED D-FSA OBJECT)

The `Pattern` class encapsulates a precompiled counting divergent automaton (CDA; plus the optional one-pass and capped lazy-DFA accelerators and the RM program when needed) with SIMD literal prefix fast-paths and tuning hooks. `Pattern` is immutable after `compile`; per-search scratch (the CDA's live-state sets and volatile recurrent memory, `n_div * k` words, capture arrays) lives in a pooled per-thread `Cache` taken from a lock-free pool, so a shared `Pattern` is `Send + Sync` with no locking on the hot path.

```vetra
$struct: RegexDiagnostic {
    RegexError kind;
    u64 offset;           # byte offset of the offending token in the pattern
    u64 length;
    string message;       # e.g. "unclosed character class" ; always ASCII
    string pattern;       # echo of the source
}

$class: "Pattern" {
    $field: string pattern_string;
    $field: RegexFlags flags;
    $field: *void compiled_dfsa_handle;
    $field: string literal_prefix;     # Initial fixed literal prefix for fast SIMD skipping

    # Compilation methods
    $fn:"compile"(string pattern, RegexFlags flags) -> Result[Pattern, RegexError];
    $fn:"compile_with"(string pattern, RegexOptions options) -> Result[Pattern, RegexError];
    $fn:"compile_detailed"(string pattern, RegexOptions options) -> Result[Pattern, RegexDiagnostic];
    $fn:"must_compile"(string pattern, RegexFlags flags) -> Pattern;           # $panic on error; const-evaluable for literal patterns in a `$const` initialiser
    $fn:"escape"(string raw_string) -> string;

    # Matching & Search routines
    $fn:"is_match"(string text) -> bool;
    $fn:"search"(string text, u64 start_pos) -> Option[Match];                 # leftmost match at or after start_pos
    $fn:"find"(string text) -> Option[(u64, u64)];                             # span only (no capture bookkeeping)
    $fn:"find_at"(string text, u64 start_pos) -> Option[(u64, u64)];           # `^`/`\b` still see the text before start_pos
    $fn:"shortest_match"(string text) -> Option[u64];                          # end of the earliest-ending match
    $fn:"match_prefix"(string text) -> Option[Match];                          # anchored at offset 0 (Python re.match)
    $fn:"fullmatch"(string text) -> Option[Match];                             # must span the whole text (Python re.fullmatch)
    $fn:"findall"(string text) -> $list[Match];
    $fn:"finditer"(string text) -> MatchIterator;
    $fn:"finditer_views"(string text) -> MatchIterator;                        # Match.matched_text borrows the haystack (valid until next())
    $fn:"captures_len"() -> u32;                                               # number of groups including group 0
    $fn:"group_names"() -> $list[Option[string]];                              # index -> name
    $fn:"group_index"(string name) -> Option[u32];

    # Splitting
    $fn:"split"(string text, u32 max_split) -> $list[string];                  # max_split == 0: unlimited (Python semantics, captures NOT included)
    $fn:"split_keep_captures"(string text, u32 max_split) -> $list[string];    # Python re.split with capturing groups
    $fn:"splitn"(string text, u32 n) -> $list[string];                         # at most n pieces (Rust splitn)

    # String & Buffer Substitution
    $fn:"sub"(string replacement, string text, u32 count) -> Result[string, RegexError];   # template: $1 ${name} $$ / \1 \g<name> \\ ; count 0 = all
    $fn:"subn"(string replacement, string text, u32 count) -> Result[(string, u64), RegexError];   # also returns number of replacements
    $fn:"sub_func"(fn(Match) -> string callback, string text) -> string;
    $fn:"sub_literal"(string replacement, string text, u32 count) -> string;   # no template processing

    # Introspection / persistence
    $fn:"engine_in_use"() -> Engine;
    $fn:"memory_usage"() -> u64;                                               # compiled program + DFA cache bytes
    $fn:"to_bytes"() -> $buf[u8];                                              # serialized compiled form (version-tagged, checksum)
    $fn:"from_bytes"(&$buf[u8] data) -> Result[Pattern, RegexError];

    # Engine Tuning Hooks (Integrating regex-parser-engine.md)
    $fn:"set_recmemdep"(u32 depth) -> void;
    $fn:"set_comemsz"(u32 size_bytes) -> void;
    $fn:"set_persistancedepth"(u32 threshold) -> void;
}
```

Semantics:

- `search`, `find`, `finditer`, `findall`, `split`, `sub` report **non-overlapping** matches left to right; after an empty match the next search starts one UTF-8 scalar later and an empty match adjacent to the previous match end is skipped (the Rust/RE2/Go rule of regex-rules.md RGX-SEM-07: `"abc"` with `x*` has matches at `0,1,2,3`, `sub("-", "abc", 0)` yields `"-a-b-c-"`, and `"abxd"` with `x*` yields `-a-b-d-`). Python >= 3.7, Java, Perl and PCRE do the opposite and *report* the empty match adjacent to the previous one (`re.sub("x*", "-", "abxd")` is `-a-b--d-`).
- `fullmatch` equals `search` of `\A(?:pattern)\z` (it succeeds iff **some** parse spans the whole text, so `a|ab` fully matches `"ab"` although `search` returns `"a"`, RGX-SEM-04); `match_prefix` equals `\A(?:pattern)` (but is implemented as an anchored DFA run, not by rewriting).
- `find_at(text, p)` requires `p` on a UTF-8 boundary (`ERR_RE_INVALID_UTF8_INPUT` in `debug`, the next boundary in `release`).
- `shortest_match` runs the DFA forward only: it returns *an* end offset without resolving the leftmost-first match start, so it is the cheapest "is there a match and roughly where" probe.
- `to_bytes`/`from_bytes` serialise the *program* (not the lazy-DFA cache) with the library version and a CRC-32C; loading a blob built by a different layout version is `ERR_RE_PATTERN_SYNTAX_ERROR` with message `"incompatible compiled form"` (callers recompile).

## 5.2 `PatternSet`: many patterns, one pass

```vetra
$class: "PatternSet" {
    $fn:"new"($list[string] patterns, RegexOptions options) -> Result[PatternSet, RegexError];
    $fn:"is_match"(string text) -> bool;
    $fn:"matches"(string text) -> $list[u32];                  # indices of every pattern that matches somewhere (ascending)
    $fn:"matches_into"(string text, &mut $buf[bool] flags) -> void;   # allocation-free
    $fn:"len"() -> u64;
}
```
Implemented as one multi-pattern DFA (shared prefix literals through Aho-Corasick, [`std-algorithms-library.md`](std-algorithms-library.md) section 5): cost is `O(n)` independent of the number of patterns for the literal-prefix part, `O(n * k_active)` for the rest. It reports *which* patterns matched, not where; use `Pattern.search` on the selected patterns for spans (the `RegexSet` + re-match idiom of Rust).

## 5.3 Replacement templates

| Token | Meaning |
| :--- | :--- |
| `$1`, `${1}`, `\1`, `\g<1>` | text of numbered group (empty if it did not participate) |
| `${name}`, `\g<name>` | text of named group |
| `$0`, `\g<0>` | whole match |
| `$$`, `\\` | literal `$` / `\` |
| `\n \t \r` | newline / tab / CR (template escape, not an `sub_literal` feature) |

`$name` without braces extends over `[A-Za-z0-9_]`, so `"$1abc"` means group `1abc`: write `${1}abc` (a documented Rust-compatible pitfall; Python's `\1abc` is unambiguous). A reference to a group that does not exist is `Err(ERR_RE_INVALID_CAPTURE_GROUP)` at the *first* use; `sub_literal` never fails.

```vetra
$test: "sub_template_named_and_numbered" {
    $var: Pattern p <- Pattern.must_compile(r"(?P<y>\d{4})-(?P<m>\d{2})-(?P<d>\d{2})", RegexFlags::None);
    assert_eq(p.sub("${d}/${m}/${y}", "due 2026-11-13!", 0).unwrap(), "due 13/11/2026!");
    assert_eq(p.sub("$1$1", "2026-11-13", 0).unwrap(), "20262026");
    assert_eq(p.sub("${missing}", "2026-11-13", 0), Err(RegexError::ERR_RE_INVALID_CAPTURE_GROUP));
    $var: Pattern e <- Pattern.must_compile(r"x*", RegexFlags::None);
    assert_eq(e.sub("-", "abc", 0).unwrap(), "-a-b-c-");
}
```

---

# 6. ZERO-COPY STREAMING ITERATOR (`MatchIterator`) & CHUNKED STREAM MATCHING

Provides memory-efficient, forward-only traversal over massive files and network streams:

```vetra
$class: "MatchIterator" {
    $field: Pattern pattern;
    $field: *u8 stream_buffer_ptr;
    $field: u64 buffer_length;
    $field: u64 current_cursor;

    $fn:"has_next"() -> bool;
    $fn:"next"() -> Option[Match];
    $fn:"position"() -> u64;            # byte offset where the next search starts
}

$class: "BytePattern" {               # byte-oriented variant: text is $buf[u8], (?-u) semantics, may match invalid UTF-8
    $fn:"compile"(string pattern, RegexFlags flags) -> Result[BytePattern, RegexError];
    $fn:"find_iter"(&$buf[u8] data) -> $iter[(u64, u64)];
    $fn:"is_match"(&$buf[u8] data) -> bool;
}

# Pushes a stream through a pattern chunk by chunk; matches that straddle a chunk boundary are found exactly once.
$class: "StreamMatcher" {
    $fn:"new"(Pattern pattern, u64 max_lookbehind <- 256, u64 max_match_len <- 65536) -> StreamMatcher;
    $fn:"feed"(&$buf[u8] chunk) -> $list[(u64, u64)];          # spans in absolute stream offsets, in order
    $fn:"feed_from"(&mut dyn Reader src) -> $handle[Result[$list[(u64, u64)], RegexError]];   # ASYNC: reads until EOF
    $fn:"finish"() -> $list[(u64, u64)];                       # flush the tail window at EOF
    $fn:"bytes_consumed"() -> u64;
}
```

`StreamMatcher` keeps a carry window of `max(max_lookbehind, required_lookbehind, 4, span of the earliest live thread)` bytes (RGX-ASY-09; a `max_lookbehind` below the program's requirement is raised, not an error) (the lazy-DFA state is also retained, so no re-scan is needed for DFA-only patterns): memory is `O(window)`, independent of stream length. A pattern whose matches can be unbounded (`.*`) is reported only when it ends before `max_match_len`; beyond that the match is cut at `max_match_len` and reported as a span ending there (documented limit, see section 15.1). `MatchIterator` over an in-memory `string` is zero-copy: `Match.matched_text` is a borrowed view only when the caller opts into `finditer_views` (default `Match` owns copies).

---

# 7. SYSTEMS GREP UTILITY ENGINE (`GrepEngine`)

Provides high-throughput systems search modeled directly after Linux `grep`, `vgrep` (inverted), `igrep` (case-insensitive), and `ripgrep`. File and directory operations are **ASYNC**: they return `$handle` immediately and read through `io_uring`/IOCP; directory traversal runs on a `$worker_pool` with one `StreamMatcher` per worker.

## 7.1 Grep Configuration & Match Line Descriptor
```vetra
$struct: GrepConfig {
    RegexFlags flags;
    u32 before_context_lines;          # -B flag: Print lines before matching line
    u32 after_context_lines;           # -A flag: Print lines after matching line
    bool show_line_numbers;            # -n flag: Prepend 1-based line number
    bool count_only;                   # -c flag: Suppress output; return total count
    bool invert_match;                 # -v flag: Select non-matching lines (vgrep)
    bool colorize_output;              # Highlight matches with ANSI escape codes
    u64 max_count <- 0;                # -m: stop after N selected lines per file (0 = unlimited)
    bool only_matching <- false;       # -o: report each match, not the whole line
    bool word_regexp <- false;         # -w: match must be surrounded by non-word characters
    bool line_regexp <- false;         # -x: whole line must match
    bool fixed_strings <- false;       # -F: pattern is a literal
    bool files_with_matches <- false;  # -l
    bool files_without_match <- false; # -L
    bool binary_as_text <- false;      # -a (default: a file with NUL in the first 8 KiB is skipped and reported as BinaryFile)
    bool null_data <- false;           # -z: records are NUL-terminated instead of newline-terminated
    $list[string] include_globs;       # --include (gitignore-style globs)
    $list[string] exclude_globs;       # --exclude
    bool respect_ignore_files <- true; # honour .gitignore/.ignore (ripgrep behaviour)
    bool follow_symlinks <- false;
    u32 max_depth <- 0;                # 0 = unlimited
    u32 threads <- 0;                  # 0 = one per hardware thread in the pool
}

$struct: GrepLineMatch {
    string file_path;
    u64 line_number;
    string line_content;
    bool is_match;                     # True if line matched pattern; False if context line
    $list[(u64, u64)]: highlight_spans;
    u64 byte_offset;                   # absolute byte offset of the line start (grep -b)
}

$struct: GrepSummary {
    u64 files_searched;
    u64 files_matched;
    u64 files_skipped_binary;
    u64 bytes_searched;
    u64 lines_selected;
    u64 elapsed_ns;
}
```

## 7.2 The `GrepEngine` Class
```vetra
$class: "GrepEngine" {
    $field: Pattern pattern;
    $field: GrepConfig config;

    $fn:"new"(Pattern pattern, GrepConfig config) -> GrepEngine;
    $fn:"search_string"(string content) -> $list[GrepLineMatch];                                    # COMPUTE
    $fn:"search_file"(string file_path) -> $handle[Result[$list[GrepLineMatch], RegexError]];       # ASYNC
    $fn:"search_directory"(string dir_path, bool recursive) -> $handle[Result[$list[GrepLineMatch], RegexError]];   # ASYNC, parallel
    $fn:"search_directory_streaming"(string dir_path, bool recursive, &mut dyn GrepSink sink) -> $handle[Result[GrepSummary, RegexError]];   # ASYNC, bounded memory
    $fn:"count_matches"(string file_path) -> $handle[Result[u64, RegexError]];                     # ASYNC
}

$trait: GrepSink {
    $fn:"on_match"(&GrepLineMatch m) -> bool;     # return false to stop the whole search
    $fn:"on_file_begin"(str path) -> void;
    $fn:"on_file_end"(str path, u64 matches) -> void;
}
```

Behaviour: lines are split on `\n` (and `\r\n` with `CrLf`; NUL with `null_data`); the last line need not end with a terminator. Context lines never repeat when contexts of consecutive matches overlap; a `--` separator is emitted (as a `GrepLineMatch` with `line_number == 0`, `is_match == false`, `line_content == "--"`) between non-adjacent groups only when `before_context_lines + after_context_lines > 0`, exactly as GNU grep. `invert_match` with `only_matching` selects nothing (as grep). `word_regexp` is implemented as `(?:^|\W)(?:p)(?:\W|$)` evaluated without consuming the boundary characters (equivalent to GNU `-w` retry-on-failure semantics). Directory order from `search_directory` is *non-deterministic* across files (parallel); within one file lines are strictly ordered; use `search_directory_streaming` with a sink that sorts if a deterministic order is required, or set `threads <- 1`.

---

# 8. STANDALONE GLOBAL CONVENIENCE FUNCTIONS ($std::regex::*)

Provides top-level ergonomic functions matching Python `re` and Go `regexp`. Each call compiles through a bounded thread-safe LRU cache (default 512 entries and 64 MiB: bounded by bytes, RGX-BMB-12; keyed by `(pattern, flags)`), so repeated literal calls do not recompile:

```vetra
# Standard regex operations
$fn:"is_match"(string pattern, string text, RegexFlags flags) -> Result[bool, RegexError];
$fn:"search"(string pattern, string text, RegexFlags flags) -> Result[Option[Match], RegexError];
$fn:"match_prefix"(string pattern, string text, RegexFlags flags) -> Result[Option[Match], RegexError];
$fn:"fullmatch"(string pattern, string text, RegexFlags flags) -> Result[Option[Match], RegexError];
$fn:"findall"(string pattern, string text, RegexFlags flags) -> Result[$list[Match], RegexError];
$fn:"finditer"(string pattern, string text, RegexFlags flags) -> Result[MatchIterator, RegexError];
$fn:"split"(string pattern, string text, u32 max_split, RegexFlags flags) -> Result[$list[string], RegexError];
$fn:"sub"(string pattern, string replacement, string text, u32 count, RegexFlags flags) -> Result[string, RegexError];
$fn:"subn"(string pattern, string replacement, string text, u32 count, RegexFlags flags) -> Result[(string, u64), RegexError];
$fn:"escape"(string raw_string) -> string;
$fn:"purge"() -> void;
$fn:"cache_info"() -> (u64 hits, u64 misses, u64 size, u64 capacity, u64 bytes);
$fn:"set_cache_capacity"(u64 entries) -> void;

# Linux Grep System Utilities (ASYNC: file I/O)
$fn:"grep"(string pattern, string file_path, RegexFlags flags) -> $handle[Result[$list[GrepLineMatch], RegexError]];
$fn:"vgrep"(string pattern, string file_path) -> $handle[Result[$list[GrepLineMatch], RegexError]]; # Inverted
$fn:"igrep"(string pattern, string file_path) -> $handle[Result[$list[GrepLineMatch], RegexError]]; # Case-insensitive
```

The module-level functions return `Result` because the pattern string is runtime data (Python raises `re.error`; Rust `Regex::new` returns `Result`); a failing compile is never cached. `escape` quotes exactly the characters `\ . + * ? ( ) | [ ] { } ^ $ # & - ~` and whitespace (so the result is safe in `Extended` mode and inside classes), and leaves all other bytes, including non-ASCII, untouched.

---

# 9. DIRECT MEMORY-MAPPED / DIRECT-I/O TRAVERSAL OF LARGE FILES

For massive log files (>1GB) or network packet captures two traversal strategies exist; the choice is the `MemoryMapped` flag (mmap) or its absence (direct chunked I/O). The two are mutually exclusive per search (an `O_DIRECT` descriptor cannot be `mmap`ed coherently with the page cache):

1. **`MemoryMapped` (page-cache mmap)**: the file is mapped read-only into `$vmem.$tier5_storage` with `madvise(MADV_SEQUENTIAL | MADV_WILLNEED)` (`FILE_FLAG_SEQUENTIAL_SCAN` on Windows); worker routines scan disjoint 2 MiB-aligned slices, each extended by `max_match_len` into its neighbour and de-duplicated by start offset. Best when the file is already cached or the working set fits in RAM. A truncated file during the scan raises `SIGBUS`, which the engine converts to `Err(ERR_RE_GREP_FILE_OR_MMAP_ERROR)`.
2. **Direct chunked I/O (default for files > 1 GiB)**: the file is opened `O_DIRECT` and read in 1 MiB aligned chunks with an `io_uring` queue depth of 8 (double/triple buffering into `$tier2_dram` page-locked buffers); each chunk feeds a per-worker `StreamMatcher`, so memory is `O(queue_depth * chunk)`.

In both modes: a SIMD literal prefix/required-substring scanner (`$std::simd`, AVX-512 `vpcmpeqb` 64 bytes/step, AVX2 32, NEON 16) rejects non-candidate regions at memory-bandwidth speed, and only candidate *lines* are handed to the D-FSA pipeline. Throughput is bounded by the storage/memory system (about 3-7 GB/s per NVMe Gen4 device, 10+ GB/s on Gen5 or cached data), not by the matcher: the earlier "100 GB/s line rate" figure applied only to cached, SIMD-prefix-rejected input on a many-core host and is not a per-device guarantee.

---

# 10. FORMAL STATE MACHINE LIFECYCLE MODEL ($stmac)

The query compilation, stream priming, pipelined scanning, and substitution lifecycle is governed by **`regex_search_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_search_uninit {
    $id: 0;
    $name: "SEARCH_UNINITIALIZED";
    $desc: "Pattern and target unconfigured";
}

$struct: $state_search_compiling {
    $id: 1;
    $name: "SEARCH_COMPILING_PATTERN";
    $desc: "Compiling regex string into D-FSA state table";
}

$struct: $state_search_stream_primed {
    $id: 2;
    $name: "STREAM_PRIMED";
    $desc: "Target text or mmap file descriptor bound and ready";
}

$struct: $state_search_pipelined_scanning {
    $id: 3;
    $name: "PIPELINED_SCANNING";
    $desc: "Continuous multi-target concurrent scanning active";
}

$struct: $state_search_match_extracting {
    $id: 4;
    $name: "MATCH_EXTRACTING";
    $desc: "Accepting state reached; extracting capture groups and spans";
}

$struct: $state_search_replacement_buffering {
    $id: 5;
    $name: "REPLACEMENT_BUFFERING";
    $desc: "Applying dynamic sub_func callbacks and assembling result buffer";
}

$struct: $state_search_completed {
    $id: 6;
    $name: "SEARCH_COMPLETED";
    $desc: "Search/replace completed; results returned to caller";
}

$struct: $state_search_fault {
    $id: 7;
    $name: "SEARCH_FAULT";
    $desc: "Fatal error or unhandled parsing exception encountered";
}

# State machine declaration
$stmac: ($name <- "regex_search_lifecycle_fsm"; $model <- "regular-expressions") {
    $current_state: &$state_search_uninit;

    $transition: ($from <- &$state_search_uninit, $to <- &$state_search_compiling, $guard <- (pattern_provided == true)) {
        $current_state <- &$state_search_compiling;
    }

    $transition: ($from <- &$state_search_compiling, $to <- &$state_search_stream_primed, $guard <- (dfsa_ready == true)) {
        $current_state <- &$state_search_stream_primed;
    }

    $transition: ($from <- &$state_search_stream_primed, $to <- &$state_search_pipelined_scanning, $guard <- (scan_started == true)) {
        $current_state <- &$state_search_pipelined_scanning;
    }

    $transition: ($from <- &$state_search_pipelined_scanning, $to <- &$state_search_match_extracting, $guard <- (match_hit == true)) {
        $current_state <- &$state_search_match_extracting;
    }

    $transition: ($from <- &$state_search_match_extracting, $to <- &$state_search_replacement_buffering, $guard <- (sub_requested == true)) {
        $current_state <- &$state_search_replacement_buffering;
    }

    $transition: ($from <- &$state_search_match_extracting, $to <- &$state_search_completed, $guard <- (scan_finished == true)) {
        $current_state <- &$state_search_completed;
    }

    $transition: ($from <- &$state_search_replacement_buffering, $to <- &$state_search_completed, $guard <- (replacement_finished == true)) {
        $current_state <- &$state_search_completed;
    }

    $transition: ($from <- &$state_search_pipelined_scanning, $to <- &$state_search_fault, $guard <- (io_error == true)) {
        $current_state <- &$state_search_fault;
    }

    # Added by regex-rules.md RGX-FSM-20 (F09..F11): no call may stall
    $transition: ($from <- &$state_search_compiling, $to <- &$state_search_fault, $guard <- (compile_error == true)) {
        $current_state <- &$state_search_fault;
    }
    $transition: ($from <- &$state_search_pipelined_scanning, $to <- &$state_search_completed, $guard <- (scan_finished == true)) {
        $current_state <- &$state_search_completed;
    }
    $transition: ($from <- &$state_search_match_extracting, $to <- &$state_search_pipelined_scanning, $guard <- (more_matches == true)) {
        $current_state <- &$state_search_pipelined_scanning;
    }
}
```

---

# 11. HARDWARE SIMD LITERAL PREFIX & D-FSA PIPELINE ($pl)

Literal optimisations chosen at compile time (the first applicable one wins):

| Strategy | Condition | Implementation |
| :--- | :--- | :--- |
| Whole-pattern literal | pattern is one literal (`Literal` flag or no metacharacters) | `memmem`: Two-Way + SIMD first/last-byte filter (`vpcmpeqb` on rare-byte pair) |
| Literal alternation | `foo\|bar\|baz` (<= 64 literals) | Teddy-style SIMD multi-literal (PSHUFB fingerprint) / NEON `tbl`; > 64: Aho-Corasick |
| Prefix literal | pattern starts with a literal of >= 2 bytes (`literal_prefix`) | memchr/memmem to candidate start, then DFA anchored at the candidate |
| Required inner literal | a literal that every match contains (`\d+foo\d+`) | absence test, and skip-ahead to `q - W` when the part before the literal has finite maximal length `W` (RGX-PRE-08: a reverse DFA is **not** run from the literal, that is unsound for leftmost-first); the match start is recovered by the reverse DFA from the known end (RGX-DFA-18) |
| Anchored | starts with `\A` or `^` without `Multiline` | single DFA run at offset 0 |
| None | otherwise | lazy-DFA scan from every position (bounded per byte by DFA transition) |

```vetra
$pl: ($name <- "regex_simd_dfsa_pipeline"; $pipelining <- "parallel"; $parallelism <- "SIME") {
    $stage: "avx512_prefix_filter" { $pico_routine: "scan_literal_candidates_64b"() -> void {} }
    $stage: "dfsa_state_walk"      { $micro_routine: "advance_dfsa_transition_table"() -> void {} }
}
```

ISA selection is a runtime dispatch on CPUID/HWCAP (x86-64: AVX-512BW > AVX2 > SSE4.2 > scalar; ARM64: SVE2 > NEON > scalar); all paths return identical spans (verified by differential tests in section 15.4).

---

# 12. ENGINE SELECTION, MATCH SEMANTICS & LIMITS

## 12.1 Engines and when `Engine::Auto` picks them

| Operation | Primary engine | Fallback | Complexity |
| :--- | :--- | :--- | :--- |
| `is_match`, `find`, `shortest_match` | literal fast path, else the CDA (optionally accelerated by the capped lazy DFA; the reverse CDA recovers the start of `find`) | the CDA when the accelerator's state cap `4 * m + 8` is exceeded (permanent disable, RGX-CDA-19) | `O(n)` time for a fixed pattern, `O(m + n_div * k)` space |
| `search` / `captures` | the CDA finds `[start, end)`, then one-pass (if the pattern is one-pass) or the Trace scheme restricted to that span (RGX-CDA-20) | the CDA | `O(len(match) * log len(match))` extra for the capture phase |
| patterns with backreferences / look-around / atomic / possessive | `RecurrentMemory` (explicit opt-in) | none: budget exhaustion is an error | polynomial, **bounded** by `cost_budget` and `memory_budget` |
| `PatternSet` | multi-pattern CDA (capped DFA accelerator for the literal part) | per-pattern CDA | `O(n)` |

## 12.2 The recurrent-memory matcher

`Engine::RecurrentMemory` is the **recurrent-memory matcher** (RM): the CDA fork mechanism with an enriched fork identity (capture signature for back-references, look-around verdicts) on the **volatile recurrent memory** (a short memory of live forks, updated at each match step, flushed the instant a fork fails; rule book 7.10, 7.15). There is **no backtracking engine**. Cost is `work + 4 * allocations` (credited on flush) against `cost_budget`; live bytes against `memory_budget`; exhaustion returns `Err(ERR_RE_COST_BUDGET_EXCEEDED)` or `Err(ERR_RE_MEMORY_BUDGET_EXCEEDED)` at the same point for every clone count and platform. A regular program forced onto RM that exhausts its cost budget is handed to the plain CDA (not an error). The engine is never selected implicitly for untrusted patterns; code that accepts user-supplied patterns should leave `RecurrentMemory` off (the default), which keeps every search linear.

## 12.3 Match semantics

- **Leftmost-first** (default, Perl/Python/Java/Rust): among matches starting at the leftmost position, the alternation/quantifier priority order decides (`a|ab` on `"ab"` matches `"a"`). **Leftmost-longest** (`LeftmostLongest`, POSIX/RE2 `longest_match`): `a|ab` matches `"ab"`; greedy/lazy distinctions vanish.
- **Case folding**: simple case folding (Unicode `CaseFolding.txt` statuses C and S) with `IgnoreCase` (`Unicode` is the default and may be spelled out); full folding (`ß` <-> `ss`) is **not** applied (as Rust/RE2). ASCII-only folding under `AsciiOnly` (RGX-FLG-02, RGX-FLG-03). Turkish dotless/dotted `i` are not special-cased (no locale).
- **Unicode version**: tables follow the version pinned by the toolchain (Unicode 16 at the time of this spec); `\p{...}` names are case/underscore-insensitive and accept aliases (`Lu`, `Uppercase_Letter`).
- **Newlines**: `\n` is the only line terminator for `^ $ .` unless `CrLf`; `$` (non-multiline) matches only at the end of text (unlike Python/Perl `$`, which also matches before a final `\n`; use `\Z`).
- **Boundaries**: results always begin and end on UTF-8 scalar boundaries in `string` mode.

## 12.4 Limits (denial-of-service budget)

| Limit | Default | Error |
| :--- | :-: | :--- |
| pattern source length | 1 MiB | `ERR_RE_SIZE_LIMIT_EXCEEDED` |
| compiled program size (`size_limit`) | 10 MiB | `ERR_RE_SIZE_LIMIT_EXCEEDED` |
| group nesting (`nest_limit`) | 250 | `ERR_RE_NEST_LIMIT_EXCEEDED` |
| capture groups | 65,534 | `ERR_RE_SIZE_LIMIT_EXCEEDED` |
| repetition count (`max_repeat`) | 4294967294 (policy knob) | `ERR_RE_QUANTIFIER_OVERFLOW` |
| fork width (`k_hard`), divergent states (`max_div_states`), per-byte work (`max_work_per_byte`) | 65536 words or entries, 4096, 65536 | `ERR_RE_SIZE_LIMIT_EXCEEDED` in `StrictLinear` |
| recurrent memory (`cost_budget`, `memory_budget`) | 10 000 000 units, 64 MiB | `ERR_RE_COST_BUDGET_EXCEEDED`, `ERR_RE_MEMORY_BUDGET_EXCEEDED` (RM programs only) |
| lazy-DFA accelerator (`dfa_size_limit`, state cap `4 * m + 8`) | 2 MiB tables | accelerator permanently disabled, then CDA (never an error) |
| recurrent-memory matcher steps / depth | 10^7 / 1024 | `ERR_RE_COST_BUDGET_EXCEEDED` / `ERR_RE_MEMORY_BUDGET_EXCEEDED` |

Nested bounded repetition does **not** multiply program size: `(a{1000}){1000}` is two counting states (RGX-CNT-14); the only multiplications are in the live fork memory of ambiguous bodies, bounded by `k_max` (rule book RGX-CDA-09..13).

---

# 13. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy (one authoritative block):

```vetra
$export: {
    $obj: {
        Pattern,
        PatternSet,
        BytePattern,
        MatchIterator,
        StreamMatcher,
        GrepEngine,
        GrepSink
    };
    $fn: {
        is_match,
        search,
        match_prefix,
        fullmatch,
        findall,
        finditer,
        split,
        sub,
        subn,
        escape,
        purge,
        cache_info,
        set_cache_capacity,
        grep,
        vgrep,
        igrep
    };
    $struct: {
        CaptureGroup,
        Match,
        RegexOptions,
        RegexDiagnostic,
        GrepConfig,
        GrepLineMatch,
        GrepSummary,
        $state_search_uninit,
        $state_search_compiling,
        $state_search_stream_primed,
        $state_search_pipelined_scanning,
        $state_search_match_extracting,
        $state_search_replacement_buffering,
        $state_search_completed,
        $state_search_fault
    };
    $enum: {
        RegexFlags,
        Engine,
        RegexError
    };
    $stmac: {
        regex_search_lifecycle_fsm
    };
    $pl: {
        regex_simd_dfsa_pipeline
    }
}
```

---

# 14. PRACTICAL IMPLEMENTATION & INGESTION EXAMPLES

## 14.1 Python-Style Named Capture Groups & Callback Substitutions
```vetra
at $env:$path::$default <- "std.regex" get { "Pattern", "RegexFlags" }

$fn:"process_log_entry"(string log_line) -> string {
    # Named group regex pattern
    $var: Pattern pat <- Pattern.must_compile(
        r"(?P<date>\d{4}-\d{2}-\d{2})\s+(?P<level>[A-Z]+)\s+(?P<msg>.*)",
        RegexFlags::None
    );

    $var: Option[Match] m <- pat.search(log_line, 0);
    $match (m) {
        Some(match_obj) => {
            string date <- match_obj.group_by_name("date").unwrap();
            string lvl  <- match_obj.group_by_name("level").unwrap();
            string msg  <- match_obj.group_by_name("msg").unwrap();
            $ret "Formatted: [{lvl}] on {date} -> {msg}";
        },
        None => $ret "No Match"
    }
}

# Dynamic replacement with callback function
$fn:"mask_sensitive_data"(string text) -> string {
    $var: Pattern ssn_pat <- Pattern.must_compile(r"\d{3}-\d{2}-\d{4}", RegexFlags::None);
    $ret ssn_pat.sub_func($lambda(m): "***-**-****", text);
}
```

## 14.2 Linux `vgrep` & Context Line Search
```vetra
at $env:$path::$default <- "std.regex.grep" get { "GrepEngine", "GrepConfig", "RegexFlags" }

$async $fn:"audit_server_logs"(string log_file_path) -> void {
    # Create inverted vgrep engine with 2 lines before and after context
    $var: GrepConfig cfg <- GrepConfig {
        flags: RegexFlags::InvertMatch | RegexFlags::LineNumbers,
        before_context_lines: 2,
        after_context_lines: 2,
        show_line_numbers: true,
        count_only: false,
        invert_match: true,     # Inverted matching: find lines without "HTTP/200"
        colorize_output: true
    };

    $var: Pattern pat <- Pattern.must_compile("HTTP/200 OK", RegexFlags::None);
    $var: GrepEngine engine <- GrepEngine.new(pat, cfg);

    $var: Result[$list[GrepLineMatch], RegexError] res <- await engine.search_file(log_file_path);
    $match (res) {
        Ok(matches) => {
            for (m in matches) {
                $std::io::println("Line {m.line_number}: {m.line_content}");
            }
        },
        Err(err) => $std::io::eprintln("Grep failed: {err}")
    }
}
```

## 14.3 Untrusted pattern: bounded compile and linear-time search
```vetra
at $env:$path::$default <- "std.regex" get { "Pattern", "RegexOptions", "RegexFlags", "RegexDiagnostic" }

# User-supplied filter: leave RecurrentMemory off, tighten limits, report the exact error position
$fn:"compile_user_filter"(string user_pattern) -> Result[Pattern, string] {
    $var: RegexOptions opts <- RegexOptions {
        flags: RegexFlags::IgnoreCase | RegexFlags::Unicode,
        size_limit: 262144,
        nest_limit: 32,
        max_repeat: 100
    };
    $match (Pattern.compile_detailed(user_pattern, opts)) {
        Ok(p)  => $ret Ok(p),
        Err(d) => $ret Err("filter error at byte {d.offset}: {d.message}")
    }
}

$test: "redos_pattern_is_linear" {
    $var: Pattern p <- Pattern.must_compile(r"(a+)+b", RegexFlags::None);
    $var: string text <- "a".repeat(200000) + "c";
    assert_eq(p.is_match(text), false);                  # completes in a few ms: no catastrophic backtracking
    assert_eq(Pattern.compile(r"(a)\1", RegexFlags::None), Err(RegexError::ERR_RE_UNSUPPORTED_FEATURE));
    assert(Pattern.compile(r"(a)\1", RegexFlags::RecurrentMemory).is_ok());
}
```

## 14.4 Tokenizer with a `PatternSet` and a chunked file scan
```vetra
at $env:$path::$default <- "std.regex" get { "PatternSet", "StreamMatcher", "Pattern", "RegexFlags", "RegexOptions" }

$fn:"classify_line"(&PatternSet rules, string line) -> $list[u32] {
    $ret rules.matches(line);        # indices of every rule that matches, one DFA pass
}

$async $fn:"count_errors_in_stream"(&mut dyn Reader src) -> Result[u64, RegexError] {
    $var: Pattern p <- Pattern.compile(r"(?m)^ERROR\b", RegexFlags::None)?;
    $var: StreamMatcher sm <- StreamMatcher.new(p);
    $var: $list[(u64, u64)] spans <- await sm.feed_from(&mut src)?;
    $ret Ok(spans.len() as u64);
}
```

---

# 15. EXTENDED API REFERENCE: REDOS IMMUNITY, ERRORS, SAFETY & PARITY (`$std::regex`)

## 15.1 Complexity & ReDoS Immunity Guarantees

- **Linear-time guarantee**: patterns in the linear class (`k_static <= k_hard`, no backreferences / look-around / atomic / possessive) are matched in **`O(len(target))` time for a fixed pattern** for one search and for the whole iteration family (`find_all`, `replace_all`, `split`, `captures_all`) of bounded programs and of unbounded counter-free programs (`?`, `*`, `+`, `{0}`, `{1}`, `{0,1}`, `{0,}`, `{1,}` only; rule book RGX-BMB-01, 02); (for the unbounded counter-free programs a lazy **companion reverse lane** may assist the iteration, `companion_lane`, rule book Section 7.17; it never changes a result and gives no asymptotic gain, only less memory, no cost when not needed and early cancellation); every other iterating call (unbounded counted repetitions such as `(a{3})+b|a`, RM constructs, `\\G`, `\\X`, streams) is bounded by the rescan budget `4 * L + 4096` and fails with the deterministic `ERR_RE_COST_BUDGET_EXCEEDED` instead of running slowly (RGX-BMB-03) with the explicit constant `W <= max_work_per_byte = 65 536` word operations per byte and **`O(m + n_div * k)` space** independent of the target and of the repetition bounds (rule book RGX-CDA-06, RGX-CDA-07): no backtracking and no state explosion on adversarial inputs like `(a+)+b`, `(a|aa)+$`, `(x+x+)+y` or `(a|b)*a(a|b){20}` (7 states; a lazy DFA needs `2^21`). Per byte the cost is `O(live forks + m_nd)` thanks to the immediate flush of failed forks (RGX-CDA-FLUSH-01). Patterns outside the linear class are rejected at compile time (`StrictLinear`, `ERR_RE_SIZE_LIMIT_EXCEEDED` with the message `k_static <n> exceeds k_hard <k>`) or run under the budgets (`Budgeted`). Backreference/look-around patterns require `RecurrentMemory` and are polynomial and *budgeted* (cost and memory), never exponential.
- **Capture resolution** costs `O(m * len(match))` per reported match (the DFA first locates the span). `findall` on a text with `k` matches therefore costs `O(n + sum(m * len_i))`.
- **Zero-width match advancement**: `findall`, `finditer`, `split`, and `sub` advance by at least 1 UTF-8 scalar value after a zero-width match (`""`) to guarantee termination.
- **UTF-8 boundary safety**: all `Match.span()` offsets `(start_byte, end_byte)` are guaranteed to lie on valid UTF-8 codepoint boundaries (in `string` mode).
- **Stream matcher limit**: unbounded matches in `StreamMatcher` are cut at `max_match_len` (default 64 KiB); the cut is signalled by `bytes_consumed` exceeding the last reported span end and a `$std::log` warning; callers needing unbounded multi-line spans should use a bounded pattern (`[^\n]{0,65536}`) or `Pattern.search` on a mapped region.
- **Memory**: compiled program `O(m)`; lazy DFA at most `dfa_size_limit` per thread; captures `O(groups)` per search; `PatternSet` `O(sum m)`.

## 15.2 Error enum `RegexError` (`E14200..E14219`)

> **Registry note (was R2-C2-01)**: band `E14200..E14219` (`RegexError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E14200..E14219")
$enum: RegexError : u16 {
    ERR_RE_PATTERN_SYNTAX_ERROR = 14200,
    ERR_RE_CONFLICTING_FLAGS = 14201,
    ERR_RE_DFA_STATE_LIMIT_EXCEEDED = 14202,
    ERR_RE_INVALID_CAPTURE_GROUP = 14203,
    ERR_RE_MEMORY_BUDGET_EXCEEDED = 14204,
    ERR_RE_INVALID_UTF8_INPUT = 14205,
    ERR_RE_QUANTIFIER_OVERFLOW = 14206,
    ERR_RE_GREP_FILE_OR_MMAP_ERROR = 14207,
    ERR_RE_UNSUPPORTED_FEATURE = 14208,
    ERR_RE_SIZE_LIMIT_EXCEEDED = 14209,
    ERR_RE_NEST_LIMIT_EXCEEDED = 14210,
    ERR_RE_UNKNOWN_UNICODE_PROPERTY = 14211,
    ERR_RE_DUPLICATE_GROUP_NAME = 14212,
    ERR_RE_COST_BUDGET_EXCEEDED = 14213,
    ERR_RE_INVALID_TEMPLATE = 14214,
    ERR_RE_STREAM_WINDOW_OVERFLOW = 14215,
    ERR_RE_SET_TOO_LARGE = 14216,
    ERR_RE_LOOKBEHIND_UNBOUNDED = 14217,
    ERR_RE_CANCELLED = 14218,
    ERR_RE_OUTPUT_LIMIT_EXCEEDED = 14219     # max_output_bytes, max_matches or max_template_expansion exceeded (RGX-BMB-23)
}

$impl: RegexError {
    # lossless wrapper used by the engine API of regex-parser-engine.md section 19
    $fn:"from_engine"(RegexEngineError e) -> RegexError;       # table below; PREFILTER_BUILD maps to ERR_RE_SIZE_LIMIT_EXCEEDED
    $fn:"engine_code"() -> Option[u16];                    # the original E9290..E9298 code when the value came from the engine, else None
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_RE_001` | `ERR_RE_PATTERN_SYNTAX_ERROR` | Unmatched `(`, `[`, invalid quantifier `{5,2}`, trailing `\`, incompatible compiled blob |
| `ERR_RE_002` | `ERR_RE_CONFLICTING_FLAGS` | `AsciiOnly` with `Unicode`; `Literal` with `Extended`; `LeftmostLongest` with `RecurrentMemory`; `PosixBasic` with `PosixExtended`; `(?au)` in one inline directive |
| `ERR_RE_003` | `ERR_RE_DFA_STATE_LIMIT_EXCEEDED` | the lazy-DFA cache exceeded `dfa_size_limit` while the caller forbids the PikeVM fallback (`Engine::Dfa`); `comemsz` bounds only the memo cache |
| `ERR_RE_004` | `ERR_RE_INVALID_CAPTURE_GROUP` | Unknown group index or `(?P<name>)` reference in `sub` replacement |
| `ERR_RE_005` | `ERR_RE_MEMORY_BUDGET_EXCEEDED` | live bytes of the volatile recurrent memory exceeded `memory_budget` (redefined; earlier name `ERR_RE_BACKREF_DEPTH_EXCEEDED`) |
| `ERR_RE_006` | `ERR_RE_INVALID_UTF8_INPUT` | Non-UTF-8 byte sequence passed to string regex matcher; `find_at` offset inside a scalar; non-UTF-8 pattern |
| `ERR_RE_007` | `ERR_RE_QUANTIFIER_OVERFLOW` | Repetition count `{n,m}` exceeds `max_repeat` (default and maximum `4294967294`; `4294967295` is the unbounded sentinel) |
| `ERR_RE_008` | `ERR_RE_GREP_FILE_OR_MMAP_ERROR` | `GrepEngine.search_file` / `search_directory` encountered OS I/O error (including `SIGBUS` on a truncated mapping) |
| (new) | `ERR_RE_UNSUPPORTED_FEATURE` | backreference / look-around / atomic group / possessive quantifier without `RecurrentMemory`; `\K`, conditionals, recursion |
| (new) | `ERR_RE_SIZE_LIMIT_EXCEEDED` | pattern length, compiled program, or group count above the limit table of section 12.4 |
| (new) | `ERR_RE_NEST_LIMIT_EXCEEDED` | parenthesis nesting deeper than `nest_limit` |
| (new) | `ERR_RE_UNKNOWN_UNICODE_PROPERTY` | `\p{...}` names an unknown category/script/property |
| (new) | `ERR_RE_DUPLICATE_GROUP_NAME` | two groups share one name |
| (new) | `ERR_RE_COST_BUDGET_EXCEEDED` | recurrent-memory cost budget exhausted (earlier name `ERR_RE_STEP_BUDGET_EXCEEDED`, same code `E14213`); clone and partition failures are `RegexEngineError` members carried through `RegexError::from_engine` (rule book 13.9) |
| (new) | `ERR_RE_INVALID_TEMPLATE` | malformed replacement template (`${` unterminated, bad escape) |
| (new) | `ERR_RE_STREAM_WINDOW_OVERFLOW` | `StreamMatcher` window/`max_match_len` exceeded in strict mode (engine `ERR_RGX_STREAM_WINDOW_OVERFLOW`) |
| (new) | `ERR_RE_SET_TOO_LARGE` | `PatternSet` over the combined-automaton size limit (engine `ERR_RGX_SET_TOO_LARGE`) |
| (new) | `ERR_RE_LOOKBEHIND_UNBOUNDED` | look-behind body without a finite maximum length (formerly reported as a plain syntax error) |
| (new) | `ERR_RE_CANCELLED` | search/stream cancelled through the routine stop token (engine `ERR_RGX_CANCELLED`) |

Slot `E14219` is now used by `ERR_RE_OUTPUT_LIMIT_EXCEEDED`: **the band `E14200..E14219` is full**; further `RegexError` members would need the overflow mirror `E1-1420000000..` (declared when the first is added). The ordinals are names only (error document section 8.9).

**Engine bridge (follow-up from the engine documents).** [`regex-parser-engine.md`](../../engines/regex-parser-engine.md) section 19 reports engine-only conditions as `RegexEngineError` (band `E9290..E9299`) and wraps them with `RegexError::from_engine`; that function is specified here: `ERR_RGX_UNSUPPORTED_FEATURE` -> `ERR_RE_UNSUPPORTED_FEATURE`, `ERR_RGX_COST_BUDGET_EXCEEDED` -> `ERR_RE_COST_BUDGET_EXCEEDED`, `ERR_RGX_NEST_LIMIT` -> `ERR_RE_NEST_LIMIT_EXCEEDED`, `ERR_RGX_SIZE_LIMIT` and `ERR_RGX_PREFILTER_BUILD` -> `ERR_RE_SIZE_LIMIT_EXCEEDED`, `ERR_RGX_STREAM_WINDOW_OVERFLOW` -> `ERR_RE_STREAM_WINDOW_OVERFLOW`, `ERR_RGX_SET_TOO_LARGE` -> `ERR_RE_SET_TOO_LARGE`, `ERR_RGX_LOOKBEHIND_UNBOUNDED` -> `ERR_RE_LOOKBEHIND_UNBOUNDED`, `ERR_RGX_CANCELLED` -> `ERR_RE_CANCELLED`. The mapping is total and lossless (`engine_code()` returns the original `E929x`), so user code matches on the single std-level `RegexError` enum; the engine doc's wording that `RegexError` carries `regex_err_kind` is realised by the enum discriminant (`E142xx`) plus `engine_code()`. (Cross-file note: the engine document still points at this file's former section 13.2; the error table is now section 15.2.)

## 15.3 Thread-Safety, Memory Ownership, Parity & Migration

- **Thread-safety**: compiled `Pattern` instances are immutable and **`Send + Sync`**; a single `Pattern` can be shared across all `$worker_pool` threads with zero locking (per-thread scratch state lives in a pooled `Cache`: lock-free freelist, on `$tier0_cache`). `PatternSet` and `BytePattern` follow the same rule. `MatchIterator`, `StreamMatcher` and `GrepEngine` are `Send` only.
- **Pattern cache (`purge()`)**: top-level `search`/`match_prefix`/`findall` cache recently compiled patterns in a bounded thread-safe LRU; `purge()` clears this cache to reclaim memory; `cache_info()` reports hit/miss counters.
- **Ownership**: `Match`/`CaptureGroup` hold owned copies of the matched text; `finditer_views` lends views valid until the next `next()` call or the end of the haystack borrow.

| Feature | C (POSIX `regcomp`) | C++ `<regex>` | Python `re` | Rust (`regex`) | Java | PCRE2 | RE2 | Vetra (`$std::regex`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ReDoS-safe linear engine | No (backtracking in glibc for backrefs) | No (backtracking) | No (backtracking) | Yes (`O(n)`) | No (backtracking) | No (JIT, backtracking; match limits) | Yes | Yes (default CDA: `O(len)` time, `O(m + n_div * k)` space, no backtracking) |
| Backreferences / look-around | backrefs (BRE/ERE ext.) | ECMAScript backrefs | Yes | No (`fancy-regex` 3rd-party) | Yes | Yes | No | Opt-in `RecurrentMemory` (cost- and memory-budgeted, no backtracking) |
| Named captures | - | - | `(?P<name>...)` | `(?P<name>...)` / `(?<name>...)` | `(?<name>...)` | both | `(?P<name>...)` | `(?P<name>...)` and `(?<name>...)` |
| Unicode properties / classes | - | partial (locale) | `\w` Unicode default, no `\p{}` (`regex` 3rd-party) | `\p{...}`, set ops | `\p{...}` | `\p{...}` | `\pN` | `\p{...}`, `scx`, set ops, `\X` |
| Streaming / mmap grep | `grep` (CLI) | - | - | `grep-searcher` | - | `pcre2grep` | - | `GrepEngine`, `vgrep`, `igrep`, `StreamMatcher` |
| Multi-pattern set | - | - | - | `RegexSet` | - | - | `RE2::Set` | `PatternSet` |
| Callback substitution | - | `regex_replace` (format string) | `re.sub(fn, text)` | `replace_all` closure | `Matcher.replaceAll(Function)` | - | - | `Pattern.sub_func` |
| Precompiled serialisation | - | - | - | - | - | `pcre2_serialize_*` | - | `to_bytes` / `from_bytes` |

**Migration (equivalent -> Vetra):** Python `re.compile(p, re.I \| re.M)` -> `Pattern.compile(p, RegexFlags::IgnoreCase \| RegexFlags::Multiline)`; `re.match` -> `match_prefix`; `re.fullmatch` -> `fullmatch`; `re.sub(p, fn, s)` -> `sub_func`; `re.split` with groups -> `split_keep_captures`; `re.escape` -> `escape`; Rust `Regex::new(p)` -> `Pattern.compile(p, RegexFlags::None)`; `regex.captures_iter` -> `finditer`; `RegexSet::matches` -> `PatternSet.matches`; Java `Pattern.compile(p).matcher(s).find()` -> `Pattern.search`; Java `String.replaceAll` -> `sub`; C++ `std::regex_search` -> `search`; `std::sregex_iterator` -> `finditer`; PCRE2 `pcre2_match` with `PCRE2_ANCHORED` -> `match_prefix`; `grep -rn -C2 pat dir` -> `GrepEngine` with `show_line_numbers`, `before/after_context_lines <- 2`, `search_directory(dir, true)`.

**Not provided (N-A):** `\K`, conditional groups `(?(1)..)`, recursion `(?R)`/`(?1)`, backtracking control verbs `(*SKIP)(*FAIL)`, callouts (PCRE2) - they require an unbounded recursive VM and have no linear semantics (conditionals `(?(1)..)` exist in the Python dialect, chapter 18, as RM constructs); Python locale-dependent `re.LOCALE` (no locale-dependent matching); Java `Pattern.CANON_EQ` (canonical-equivalence matching: normalise with `$std::strings` NFC first); POSIX collating elements `[[.ch.]]` and equivalence classes `[[=a=]]`; C `regcomp` `REG_NEWLINE` quirks (use `Multiline`).

## 15.4 Test & Benchmark Guidance

- **ReDoS adversarial test**: match `Pattern.compile("(a+)+b", ...)` against `"a" * 100_000 + "c"` and assert completion in `< 5 ms`; same for `(x+x+)+y`, `(a|aa)+$`, `(.*a){20}`.
- **Differential testing**: every pattern x input pair of the corpus (RE2 `search_test`, Rust `regex` suite, PCRE2 testinput1 subset) is run through DFA, PikeVM, one-pass and recurrent-memory matcher; spans and captures must be identical; SIMD vs scalar literal scanners must agree on random inputs with planted matches at every alignment 0..63.
- **Property tests**: `sub_literal(p, r, t)` equals `join(r, split(p, t))`; `findall` spans are strictly increasing and non-overlapping; `fullmatch(x)` implies `search(x).start == 0` (and, under `LeftmostLongest`, `search(x).span == (0, len)`; under leftmost-first it need not: `a|ab` over `"ab"`).
- **Throughput benchmark**: measure `GrepEngine.search_file` on a 1 GiB log file with `MemoryMapped` flag vs `ripgrep` and report GB/s plus the cache-warm and cold variants.
- **Fuzzing**: `vetra fuzz` on `Pattern.compile_with` (arbitrary bytes as patterns, tiny limits) must never crash or exceed `size_limit` memory; every error carries an in-range `offset`.

```vetra
$test: "find_iter_zero_width_progress" {
    $var: Pattern p <- Pattern.must_compile(r"\b", RegexFlags::Unicode);
    $var: u64 n <- 0u64;
    for (m in p.finditer("héllo wörld")) { n += 1u64; }
    assert_eq(n, 4u64);                    # start/end of each of the two words
}

$test: "leftmost_first_vs_longest" {
    $var: Pattern a <- Pattern.must_compile("a|ab", RegexFlags::None);
    $var: Pattern b <- Pattern.must_compile("a|ab", RegexFlags::LeftmostLongest);
    assert_eq(a.search("ab", 0).unwrap().matched_text, "a");
    assert_eq(b.search("ab", 0).unwrap().matched_text, "ab");
}

$bench: "pattern_is_match_1mb_literal_prefix"(iterations: 200, warmup: 10) {
    $var: Pattern p <- Pattern.must_compile(r"needle\d{3}", RegexFlags::None);
    $var: string hay <- make_haystack(1048576u64, "needle", seed <- 3u64);
    black_box(p.is_match(hay));
}
```

---

# 16. RULE BOOK ALIGNMENT (`regex-rules.md`)

| Chapter of this document | Governing rules in [`regex-rules.md`](../../others/regex-rules.md) |
| :-- | :-- |
| 2 pattern syntax | grammar RGX-GRM-01..14; construct status table (FSA / RM / NS) RGX-SUP-01..12; lexing RGX-LEX-01..15; escapes RGX-ESC-01..13 |
| 3 flags, options, engines | RGX-FLG-01..10, RGX-UNI-03, RGX-LIM-12 (one knob set with the engine's `RegexLimits`) |
| 4 captures, match objects | RGX-CAP-01..10 |
| 5 `Pattern`, templates | RGX-SEM-04, RGX-SEM-07..09 (iteration, split, sub), RGX-LIM-11 (`to_bytes` layout), RGX-ESC-08 (`escape`) |
| 6 streaming | RGX-FSM-12..17, RGX-ASY-08..11 |
| 7 grep | RGX-ASY-17 (ordering), semantics of each line = rule book |
| 10 `regex_search_lifecycle_fsm` | RGX-FSM-20 (transitions F01..F11) |
| 11 literal prefixes and pipelines | RGX-PRE-01..10 |
| 12 engines, semantics, limits | RGX-LAD-*, RGX-DFA-*, RGX-RMM-*, RGX-SEM-*, RGX-UNI-*, RGX-LIM-* |
| 15 errors | Section 1.4 and RGX-GEN-07, RGX-GEN-08 (ordering and offsets); new clone/partition failures: 13.9 |
| 12 engines (CDA, counting states, RM, flush) | RGX-CDA-01..30, RGX-CDA-FLUSH-01..14, RGX-CNT-01..34, RGX-RMM-01..22 |
| 17 parallel API | RGX-CLONE-01..58, machines 8.8-8.10 |
| 18 `pyre` | RGX-PYC-01..32, vectors 10.12 |
| 19 adaptive limits | RGX-AK-01..20, RGX-AS-01..13, RGX-AW-01..06, RGX-LKA-01..11, RGX-SWL-01..09 |
| 20 FROZEN lane | RGX-FRZ-01..20, RGX-FSM-26 |
| 21 frozen set with online learning | RGX-LRN-01..40, RGX-LRN-CRL-01..28, RGX-FSM-27, 28 |
| 22 CONV, router, one-shot | RGX-CONV-01..33, RGX-FSM-29 |

Execution classes of this library (COMPUTE for in-memory calls, ASYNC for storage and stream calls, no gate owned by the library) are RGX-ASY-01 and RGX-ASY-02.

Corrections made to this document by the rule book:

1. `\w \d \s \b` and case folding are Unicode by default; `AsciiOnly` restricts (section 3 said the opposite; sections 2 and 12.3 and the engine already said Unicode by default);
2. one `RegexFlags` enum shared with the engine, with the engine-level flags `Bytes`, `PosixBasic`, `PosixExtended` added (the engine's `UPPER_SNAKE` copy was removed);
3. the empty-match adjacency rule is the Rust/RE2/Go rule and Python >= 3.7 differs (section 5 attributed it to Python);
4. the scalar escapes are `\U{h..h}` / `\x{h..h}` (a stray `\U0001F600` form was listed);
5. the named-group examples were corrupted to `(?P[name]...)` and are `(?P<name>...)` again (RGX-GRM-12);
6. the lazy DFA is a capped optional accelerator (`4 * m + 8` states, permanently disabled when exceeded, no clear/thrash cycle, RGX-CDA-19); `ERR_RE_003` refers to `dfa_size_limit`, not `comemsz`; `ERR_RE_005` to `memory_budget`, not `recmemdep`;
7. the "required inner literal" strategy is a skip-ahead and absence test, not a reverse scan from the literal (RGX-PRE-08);
8. the property "`fullmatch(x)` implies `search(x).span == (0, len)`" holds only under `LeftmostLongest`;
9. `regex_search_lifecycle_fsm` gained compile-failure, no-match-completion and next-match transitions;
10. the stream carry window is derived from the program (RGX-ASY-09).

---

# 17. SELF-CLONING PARALLEL API (`ParallelPolicy`, `*_parallel`, STATISTICS)

A compiled pattern may clone itself to process a large haystack, a batch or a stream in parallel and degrade itself gracefully (rule book Section 13, engine chapter 25). **Hard invariant (RGX-CLONE-02): matches, spans, captures, order, errors and diagnostics are identical to the sequential call for every clone count.** Every sequential method keeps its signature and class; the methods below are the opt-in parallel counterparts. All are **ASYNC**: they return a `$handle` and complete through `$intr_cycle`; clone creation is asynchronous and the caller never touches `__pipeline__`.

## 17.1 `ParallelPolicy` and `ParallelStats`

```vetra
$enum: ParallelMode : u8 { Off = 0, Auto = 1, Require = 2 }          # Off: one clone; Auto (default): the planner decides and degrades silently; Require: errors instead of degrading
$enum: FallbackPolicy : u8 { Sequential = 0, Fail = 1 }              # lost clone, retries exhausted: finish sequentially (default) or fail with ERR_RGX_CLONE_LOST
$enum: VerifyMode : u8 { None = 0, Sampled = 1, Full = 2 }           # compare with the sequential result (debug); the sequential result always wins
$enum: DegradeReason : u8 { None = 0, BelowThreshold = 1, NotParallelSafe = 2, PolicyOff = 3, SpawnDenied = 4, TenantCap = 5, MemoryBudget = 6,
                            OsPressure = 7, IdleTimeout = 8, Mispredict = 9, CloneFault = 10, CatastrophicFault = 11, Cancelled = 12 }

$struct: ParallelPolicy {
    ParallelMode mode <- ParallelMode::Auto;
    u32 min_clones <- 1u32;  u32 max_clones <- 0u32;  u32 job_max_clones <- 8u32;                   # 0 = automatic: min(Pool_max, clone_max_per_host, tenant_max_clones)
    u64 min_parallel_bytes <- 4194304u64;  u32 min_parallel_haystacks <- 8u32;     # input-size triggers (RGX-CLONE-40)
    u64 chunk_bytes <- 0u64;  u64 min_chunk_bytes <- 262144u64;  u64 max_chunk_bytes <- 67108864u64;   # 0 = rule of RGX-CLONE-22; explicit floor 4096
    u32 oversubscribe <- 4u32;  u32 theta <- 8u32;                     # chunks per clone; queue depth per clone (elastic formula)
    u64 runout_limit <- 0u64;                                          # 0 = max(4 * chunk_bytes, 1 MiB)
    u64 clone_memory_budget <- 16777216u64;  u32 tenant_max_clones <- 8u32;  u8 priority <- 128u8;
    u32 memo_cap <- 65536u32;  u64 reorder_cap <- 67108864u64;     # per-chunk trace entries and ordered-delivery buffer (RGX-BMB-19)
    u32 host_clone_ceiling <- 0u32;  u64 deadline_units <- 0u64;    # 0 = default min(16, cores / 2) declared once at host start; optional logical deadline (RGX-AS-02, 12)
    u32 as_tick <- 8u32;  u32 as_hold <- 8u32;  u32 as_cooldown <- 16u32;     # adaptive spawn control loop in chunk completions (RGX-AS-08)
    u32 spawn_rate_job <- 8u32;  u32 spawn_rate_tenant <- 64u32;  u32 spawn_rate_host <- 256u32;   # token buckets per second (RGX-AS-06)
    f32 payoff_margin <- 2.0f32;  f32 serial_fraction_floor <- 0.02f32;     # per-clone budget, per-tenant cap, PB-FCFE tier
    u32 idle_timeout_ms <- 500u32;  u32 drain_deadline_ms <- 50u32;  f32 repair_ratio_max <- 0.25f32;
    VerifyMode verify <- VerifyMode::None;  FallbackPolicy fallback <- FallbackPolicy::Sequential;
}

$struct: ParallelStats {                       # statistics, not results: they may differ between runs (RGX-CLONE-55)
    u32 clones_spawned;  u32 clones_peak;  u64 chunks;  u64 chunks_rerun;
    u64 memo_hits;  u64 memo_misses;  u64 repaired_bytes;  f32 repair_ratio;
    DegradeReason degraded_reason;  bool fallback_engaged;
    u64 forks_spawned;  u64 forks_flushed_fail;  u64 forks_flushed_dominated;      # immediate-flush counters (RGX-CDA-FLUSH-11)
    u64 forks_flushed_lower_priority;  u64 forks_live_peak;
    u64 crl_started;  u64 crl_blocks_demanded;  u64 crl_cancelled;  u64 crl_flushed_bytes;   # companion reverse lane (RGX-CRL-18)
    u32 k_static_max;  u32 k_cap;  u32 k_eff_peak;  u64 k_grow_events;  u64 k_shrink_events;  u64 k_hysteresis_holds;   # adaptive k (RGX-AK-16)
    u32 clone_cap;  u64 spawn_granted;  u64 spawn_denied_budget;  u64 spawn_denied_rate;  u64 spawn_denied_fair_share;  u64 clones_degraded;  u64 spawn_thrash_holds;   # adaptive spawn (RGX-AS-12)
    u32 w_pat;  u32 w_cap;  u32 w_eff_min;  u64 lka_checkpoints;  u32 lka_block_bits_used;   # work ceiling and look-ahead (RGX-AW-06, RGX-LKA-08)
    u64 swl_window_now;  f32 swl_rescan_ratio_obs;  u64 swl_windows;  u64 swl_doublings;  u64 swl_halvings;   # stream window lane (RGX-SWL-09)
    u64 snapshot_epoch;  u64 route_epoch;  u64 route_rechecks;  u64 learn_submitted;  u64 learn_submit_dropped;  u64 trial_started;  u64 trial_cda_won;  u64 trial_bt_won;  u64 trial_bailed;  u64 trial_overhead_units;  u64 fragment_hits;  u64 quarantined_hits;   # learned set (RGX-LRN-39)
    u64 crl_eager_arms;  u64 crl_lazy_arms;  u64 crl_not_worth_blocks;  u64 crl_strikes;  u64 crl_instantiate_units;   # learned reverse lanes (RGX-LRN-CRL-26)
    u64 conv_routed;  u64 conv_steps;  u32 conv_stack_peak;  u64 conv_setup_units;  u64 conv_bailouts;  u64 explore_started;  u64 explore_overhead_units;  u64 compile_cache_hits;  u64 compile_cache_misses;  u64 compile_cache_evictions;  u16 gain_conv_q8;   # CONV (RGX-CONV-30)
    u64 frozen_routed;  u64 bt_steps;  u64 bt_steps_saved;  u64 bt_bailouts;  u64 rm_cache_hits;  u64 rm_cache_evictions;  u64 rm_cache_bytes_used;   # FROZEN lane (RGX-FRZ-19)
}

$struct: ParallelResult[T] { T value; ParallelStats stats; }
```

Validation (RGX-CLONE-42): `min_clones > max_clones` (with `max_clones != 0`), `oversubscribe == 0`, `min_chunk_bytes > max_chunk_bytes`, or `chunk_bytes` in `1..4095` under `Require` is `ERR_RGX_PARALLEL_POLICY_INVALID` (carried by `RegexError::from_engine`). The planner clones only a program that is parallel-safe (RGX-CLONE-14): regular programs on the CDA (including counted repetition, `LeftmostLongest`, captures, context assertions, `\X` in shared mode, the Python dialect) and `rm_poly` programs with a non-exhaustible budget; **back-references, other RM programs, `\G`, context-dependent anchors without context bytes and ReDoS-guarded (forced `RecurrentMemory`) programs degrade to one clone** (RGX-CLONE-15); under `Require` they are `ERR_RGX_NOT_PARALLEL_SAFE`.

## 17.2 The parallel methods

```vetra
# Pattern (and BytePattern): same results as the sequential methods of section 5 / 6.
$fn:"is_match_parallel"(string text, ParallelPolicy policy) -> $handle[Result[ParallelResult[bool], RegexError]];
$fn:"find_iter_parallel"(string text, ParallelPolicy policy) -> $handle[Result[ParallelMatchStream, RegexError]];   # ordered MatchStream, deliveries in start order
$fn:"find_all_parallel"(string text, ParallelPolicy policy) -> $handle[Result[ParallelResult[$list[Match]], RegexError]];
$fn:"captures_all_parallel"(string text, ParallelPolicy policy) -> $handle[Result[ParallelResult[$list[Match]], RegexError]];   # spans first, captures in a second parallel phase (RGX-CLONE-34)
$fn:"replace_all_parallel"(string replacement, string text, u32 count, ParallelPolicy policy) -> $handle[Result[ParallelResult[string], RegexError]];   # template only; no callback form (RGX-CLONE-35)
$fn:"split_parallel"(string text, u32 max_split, ParallelPolicy policy) -> $handle[Result[ParallelResult[$list[string]], RegexError]];
$fn:"find_all_batch_parallel"($list[string] texts, ParallelPolicy policy) -> $handle[$list[Result[$list[Match], RegexError]]];     # input order, element-wise identical (RGX-CLONE-31)

# PatternSet (Rust RegexSet): membership is a monotone union, composed by RGX-CLONE-29.
$fn:"is_match_parallel"(string text, ParallelPolicy policy) -> $handle[Result[ParallelResult[bool], RegexError]];
$fn:"matches_parallel"(string text, ParallelPolicy policy) -> $handle[Result[ParallelResult[$list[u32]], RegexError]];
$fn:"matches_batch_parallel"($list[string] texts, ParallelPolicy policy) -> $handle[$list[Result[$list[u32], RegexError]]];

# Streams: a StreamMatcher may pipeline chunk scans across clones; emission stays ordered and final (RGX-CLONE-33).
$fn:"feed_from_parallel"(&mut dyn Reader src, ParallelPolicy policy) -> $handle[Result[$list[(u64, u64)], RegexError]];
```

Semantics: `replace_all_parallel` is byte-identical to `sub` (length-first parallel template expansion, `count` stops the merge at the `count`-th match); `split_parallel` equals `split` (`x*` over `"axb"` is `["", "a", "b", ""]`); `is_match_parallel` cancels the other chunks at the first success; `find_iter_parallel` yields matches in ascending start order even when chunks finish out of order; cancellation delivers the ordered prefix then `ERR_RE_CANCELLED` once; an RM pattern's cost/memory budget error is raised at the same point as in the sequential call.

```vetra
$test: "parallel_equals_sequential_boundary_straddle" {
    $var: Pattern p <- Pattern.must_compile(r"\d{6}", RegexFlags::None);
    $var: string hay <- "ab123456cd";
    $var: ParallelPolicy pol <- ParallelPolicy { mode: ParallelMode::Require, min_clones: 2u32, max_clones: 2u32, min_parallel_bytes: 0u64, chunk_bytes: 4096u64 };
    $var: ParallelResult[$list[Match]] r <- (await p.find_all_parallel(hay, pol)).unwrap();
    assert_eq(r.value.len(), 1u64);                             # TV-P01: [2,8) found once although a cut falls inside it
    assert_eq(r.value[0].start_byte, 2u64);
    assert_eq(r.stats.degraded_reason, DegradeReason::None);
}

$test: "parallel_empty_match_adjacency_across_cut" {
    $var: Pattern p <- Pattern.must_compile(r"x*", RegexFlags::None);
    $var: ParallelPolicy pol <- ParallelPolicy { mode: ParallelMode::Auto, min_parallel_bytes: 0u64, chunk_bytes: 4096u64 };
    $var: $list[Match] got <- (await p.find_all_parallel("abxd", pol)).unwrap().value;
    assert_eq(got.len(), 4u64);                                 # [0,0) [1,1) [2,3) [4,4): TV-P17, the empty match at the previous end is skipped
}

$test: "parallel_backreference_degrades" {
    $var: Pattern p <- Pattern.compile(r"(\w)\1", RegexFlags::RecurrentMemory).unwrap();
    $var: ParallelPolicy req <- ParallelPolicy { mode: ParallelMode::Require, min_parallel_bytes: 0u64 };
    assert_eq(await p.find_all_parallel("aabbcdde", req), Err(RegexError::from_engine(RegexEngineError::ERR_RGX_NOT_PARALLEL_SAFE)));
    $var: ParallelPolicy autop <- ParallelPolicy { mode: ParallelMode::Auto, min_parallel_bytes: 0u64 };
    $var: ParallelResult[$list[Match]] r <- (await p.find_all_parallel("aabbcdde", autop)).unwrap();
    assert_eq(r.stats.degraded_reason, DegradeReason::NotParallelSafe);   # RGX-CLONE-15(a): silently one clone
}

$bench: "find_all_parallel_log_1gib"(iterations: 3, warmup: 1) { /? GB/s with 1, 2, 4, 8, 16 clones; repair_ratio; degraded_reason ?/ }
```

## 17.3 Migration

| Other library | Parallel feature | Vetra |
| :-- | :-- | :-- |
| Rust `regex` + `rayon` | manual chunking, user merges boundaries | `find_all_parallel` (ordered merge, repair, identical results) |
| Python `re` + `multiprocessing` | split text yourself | `$std::regex::pyre` with `ParallelPolicy` (RGX-PYC-31) |
| Hyperscan | block/stream modes, no merge rule | `PatternSet.matches_parallel`, `StreamMatcher.feed_from_parallel` |
| Java `parallelStream` over lines | per-line search | `find_all_batch_parallel` (input-ordered batches) |

---

# 18. PYTHON `re` COMPATIBILITY MODULE (`$std::regex::pyre`)

`$std::regex::pyre` mirrors the Python `re` module with Vetra naming (rule book Section 14, rules `RGX-PYC-01..32`): it compiles with `RegexFlags::PythonRe` (`Dialect::PythonRe`) and returns `pyre.Pattern` / `pyre.Match` objects with Python semantics: `$` before a final newline, `\Z` = absolute end, empty matches adjacent to a previous match reported (3.7 rules), `(?P<n>..)` only, unknown ASCII-letter escapes are errors, global inline flags only at the start, fixed-width look-behind, atomic groups and possessive quantifiers (3.11), conditionals `(?(id)yes|no)`, Python's `\d \w \s \b` and case folding, CPython templates, `split`/`findall` shapes, `escape` (3.7+), **code point** offsets. > **PENDING CONVENTION (R3-RGX-30)**: the vectors were generated with CPython 3.14.4 (no 3.13 interpreter was available); re-run the generator under 3.13 before freezing. **PENDING CONVENTION (R3-RGX-25)**: `\N{name}` is not supported (deviation D2). **PENDING CONVENTION (R3-RGX-22)**: conditionals in the default dialect.

Target: CPython `re` 3.13; vectors generated with CPython 3.14.4 (tag `P14` for 3.14-only rows). `pyre.compile` takes `rm <- true`: **the module call is the explicit opt-in** to the recurrent-memory matcher (an exception to the global opt-in rule, RGX-BMB-17); budgets are per search and per job (RGX-BMB-14). Python constructs on the linear CDA path: everything except back-references, look-around, conditionals, atomic groups and possessive quantifiers, which use the recurrent-memory matcher under `cost_budget` / `memory_budget`. The same CDA core is used (RGX-CDA-28).

```vetra
$enum: PyFlags : u32 {                           # CPython's integer values (RGX-PYC-13)
    NOFLAG = 0, IGNORECASE = 2, LOCALE = 4, MULTILINE = 8, DOTALL = 16, UNICODE = 32, VERBOSE = 64, DEBUG = 128, ASCII = 256
}
# aliases: I = IGNORECASE, L = LOCALE (unsupported, RGX-PYC-13), M = MULTILINE, S = DOTALL, U = UNICODE, X = VERBOSE, A = ASCII

$class: "Match" {                                # pyre.Match: offsets are code point indexes (byte indexes for bytes subjects)
    $fn:"group"(args: $list[GroupRef]) -> $list[Option[string]];        # one argument gives one element; None for an unset group
    $fn:"groups"(Option[string] default <- None) -> $list[Option[string]];
    $fn:"groupdict"(Option[string] default <- None) -> $map[string, Option[string]];
    $fn:"span"(GroupRef g <- 0) -> (i64, i64);   $fn:"start"(GroupRef g <- 0) -> i64;   $fn:"end"(GroupRef g <- 0) -> i64;   # (-1, -1) for unset
    $fn:"expand"(string template) -> Result[string, RegexError];
    $fn:"lastindex"() -> Option[u32];  $fn:"lastgroup"() -> Option[string];  $fn:"regs"() -> $list[(i64, i64)];
    $fn:"pos"() -> i64;  $fn:"endpos"() -> i64;  $fn:"string"() -> string;  $fn:"re"() -> Pattern;
}

$class: "Pattern" {                              # pyre.Pattern
    $fn:"match_"(string s, i64 pos <- 0, Option[i64] endpos <- None) -> Option[Match];    # anchored at pos (Python re.match); named match_ because match is a keyword
    $fn:"search"(string s, i64 pos <- 0, Option[i64] endpos <- None) -> Option[Match];
    $fn:"fullmatch"(string s, i64 pos <- 0, Option[i64] endpos <- None) -> Option[Match];
    $fn:"findall"(string s, i64 pos <- 0, Option[i64] endpos <- None) -> PyFindall;       # shape by group count (RGX-PYC-22)
    $fn:"finditer"(string s, i64 pos <- 0, Option[i64] endpos <- None) -> $iter[Match];
    $fn:"split"(string s, u32 maxsplit <- 0u32) -> $list[Option[string]];                 # captures included, None for unset
    $fn:"sub"(Repl repl, string s, u32 count <- 0u32) -> Result[string, RegexError];      # Repl: template string or fn(Match) -> string
    $fn:"subn"(Repl repl, string s, u32 count <- 0u32) -> Result[(string, u64), RegexError];
    $fn:"scanner"(string s, i64 pos <- 0, Option[i64] endpos <- None) -> Scanner;         # single use, sequential
    $fn:"flags"() -> u32;  $fn:"groups"() -> u32;  $fn:"groupindex"() -> $map[string, u32];  $fn:"pattern"() -> string;
}

$fn:"compile"(string pattern, u32 flags <- 0u32, bool rm <- true) -> Result[Pattern, RegexError];   # rm: the explicit opt-in to the recurrent-memory matcher (RGX-BMB-17); rm <- false rejects back-references, look-around and conditionals with ERR_RE_UNSUPPORTED_FEATURE
$fn:"match_"(string pattern, string s, u32 flags <- 0u32) -> Result[Option[Match], RegexError];
$fn:"search"(string pattern, string s, u32 flags <- 0u32) -> Result[Option[Match], RegexError];
$fn:"fullmatch"(string pattern, string s, u32 flags <- 0u32) -> Result[Option[Match], RegexError];
$fn:"split"(string pattern, string s, u32 maxsplit <- 0u32, u32 flags <- 0u32) -> Result[$list[Option[string]], RegexError];
$fn:"findall"(string pattern, string s, u32 flags <- 0u32) -> Result[PyFindall, RegexError];
$fn:"finditer"(string pattern, string s, u32 flags <- 0u32) -> Result[$iter[Match], RegexError];
$fn:"sub"(string pattern, Repl repl, string s, u32 count <- 0u32, u32 flags <- 0u32) -> Result[string, RegexError];
$fn:"subn"(string pattern, Repl repl, string s, u32 count <- 0u32, u32 flags <- 0u32) -> Result[(string, u64), RegexError];
$fn:"escape"(string s) -> string;                # CPython 3.7+ character set (RGX-PYC-23)
$fn:"purge"() -> void;                           # clears the 512-entry cache (RGX-PYC-29)
```

`re.error` is `RegexError` with the message text and position of CPython (`RegexDiagnostic.offset` in bytes, converted from the code point `pos`); the variants are those of rule 14.4 (RGX-PYC-28). `Pattern.flags()` reports CPython's integers. Errors of the dialect: `\q` is `ERR_RE_PATTERN_SYNTAX_ERROR` (`bad escape \q`), `(?<n>a)` the same (`unknown extension ?<n`), `[[:alpha:]]` compiles with the FutureWarning-equivalent lint `regex_possible_nested_set`.

```vetra
$test: "pyre_matches_cpython_dollar_and_empty_matches" {
    assert_eq(pyre.search("a$", "a\n").unwrap().unwrap().span(0), (0i64, 1i64));       # TV-Y001: `$` before a final newline
    assert_eq(pyre.sub("x*", "-", "abxd", 0u32).unwrap(), "-a-b--d-");                  # TV-Y042-class: adjacent empty match reported
    assert_eq(pyre.escape("a b.c-d_e"), "a\\ b\\.c\\-d_e");                           # 3.7+ escape set
}

$test: "pyre_conditional_is_rm" {
    $var: pyre.Pattern p <- pyre.compile(r"(a)?(?(1)b|c)", 0u32).unwrap();
    assert(p.search("ab", 0i64).is_some());
    assert(p.search("c", 0i64).is_some());
    assert_eq(p.search("ac", 0i64).unwrap().span(0), (1i64, 2i64));                    # CPython: matches `c` at 1
}
```

## 18.1 Migration table (Python `re` -> `$std::regex::pyre` and `$std::regex`)

| Python `re` | `$std::regex::pyre` | Native `$std::regex` (default dialect) |
| :-- | :-- | :-- |
| `re.compile(p, re.I \| re.M)` | `pyre.compile(p, PyFlags::IGNORECASE \| PyFlags::MULTILINE)` | `Pattern.compile(p, RegexFlags::IgnoreCase \| RegexFlags::Multiline)` |
| `re.match(p, s)` | `pyre.match_(p, s)` | `match_prefix` |
| `re.search`, `re.fullmatch` | `pyre.search`, `pyre.fullmatch` | `search`, `fullmatch` |
| `re.findall`, `re.finditer` | `pyre.findall`, `pyre.finditer` (shapes of RGX-PYC-22) | `findall`, `finditer` |
| `re.sub(p, r, s)` / callable | `pyre.sub` (CPython template) / `fn(Match)` | `sub` (`$1 ${name}` and `\1`) / `sub_func` |
| `re.split(p, s)` | `pyre.split` (captures included) | `split` / `split_keep_captures` |
| `re.escape(s)` | `pyre.escape` | `Pattern.escape` (rule book set of RGX-ESC-08) |
| `$` before a final `\n`; `\Z` | native in the dialect | `\Z` (before a final newline) / `\z` |
| `m.span()`, `m.group()` (code points) | `Match.span`, `Match.group` | byte offsets (`Match.start_byte`) |
| `re.L` | `ERR_RE_UNSUPPORTED_FEATURE` / `ERR_RE_CONFLICTING_FLAGS` | not provided |
| `re.error` | `RegexError` with CPython's message and position | `RegexError` |
| `(?P<n>..)`, `(?(1)a\|b)`, `(?>..)`, `a++` | accepted (3.11 additions included) | `(?P<n>)` / `(?<n>)`; conditionals not supported in the default dialect (PENDING R3-RGX-22) |

---

# 19. ADAPTIVE LIMITS (`k`, spawn, work ceiling, look-ahead, stream windows) AND `calibrate`

Rule book Sections 7.18-7.22. The limits of the first revision are **functions of declared option values**; the determinism rule is: **everything that can change whether a call returns a match or an error is a pure function of the pattern, the haystack, the declared options (`memory_budget`, `target_size`, `work_budget_units`, `compute_profile`) and logical counters; measured hardware and load change only speed**. The one exception by design is the **clone limit** (`ParallelPolicy`, chapter 17): the clone count never changes a result, so measured load and free memory may drive it.

```vetra
# Non-normative helper OUTSIDE the engine: reads the machine ONCE and returns plain option values that the caller passes to every compile.
$fn:"calibrate"(CalibrateHint hint <- CalibrateHint::Default) -> RegexOptions;     # sets memory_budget, compute_profile, work_budget_units, target_size
$enum: CalibrateHint : u8 { Default = 0, Tiny = 1, Large = 2, Huge = 3 }
# Typical use: print the returned value, store it, and replay it later: results are then reproducible on any machine.
```

| Option | Default | Meaning |
| :-- | :-: | :-- |
| `target_size` | `2^32` | declared target-size class `L_decl`; enters `M_aux`, `w_cap` |
| `work_budget_units` | `65 536 * target_size` | declared logical work budget; `w_cap = work_budget_units / target_size`; alias `max_work_per_byte x` sets `x * target_size` |
| `compute_profile` | `{64, 1, 1}` | declared lanes, cores, clones for accounting (no detection) |
| `k_abs` (alias `k_hard`) | `2^20` | absolute sanity bound of `k_static` |
| `ak_grow_hi` / `ak_shrink_lo` / `ak_hold` | `0.75` / `0.125` / `4096` | `k_eff` hysteresis |
| `swl_window`, `swl_latency_bytes`, `swl_hold`, `swl_rescan_ratio` | `4 * max_match_len`, `= Wn`, `4`, `2` | stream window lane |
| `lka_block_bits` | `ceil(sqrt(L * \|A\|))` | look-ahead block size |

Statistics (`ParallelStats`): `k_static_max`, `k_cap`, `k_eff_peak`, `k_grow_events`, `k_shrink_events`, `k_hysteresis_holds`, `clone_cap`, `spawn_granted`, `spawn_denied_budget`, `spawn_denied_rate`, `spawn_denied_fair_share`, `clones_degraded`, `spawn_thrash_holds`, `w_pat`, `w_cap`, `w_eff_min`, `lka_checkpoints`, `swl_*`.

```vetra
$test: "adaptive_k_is_portable" {
    $var: RegexOptions opts <- RegexOptions { memory_budget: 67108864u64, target_size: 1073741824u64 };
    $var: Result[Pattern, RegexError] a <- Pattern.compile_with("(a|b)*a(a|b){5000}", opts);
    assert(a.is_ok());                          # accepted: k_static = 79 words, rho = 1 under the declared budgets, on every machine
    $var: RegexOptions tiny <- RegexOptions { memory_budget: 1048576u64 };
    assert_eq(Pattern.compile_with("(a|b)*a(a|b){5000}", tiny), Err(RegexError::ERR_RE_SIZE_LIMIT_EXCEEDED));   # rho = 0: auxiliary memory alone exceeds 1 MiB
}
```

---

# 20. THE FROZEN LANE (scoped backtracking) AND THE RECURRENT CACHE

Rule book Section 7.23. **Owner instruction:** for catalogued pattern shapes that explode the counting divergent automaton but are cheap for backtracking, the same compiled program runs on a sequential backtracking executor with backward state transitions (choice-point stack, trail), under a **sound static classifier**, a **versioned frozen catalog**, a **deterministic step budget with bail-out to the CDA**, a **volatile memory** (failed-state memo, run cache) and a **recurrent memory** (persistent cache of pure facts across target strings). This is a **scoped override** of "no backtracking": the FROZEN lane is the only place where backtracking exists; `Engine::Auto` routes to it by the cost model of RGX-FRZ-04 from declared values only; `Engine::Frozen` forces it (rejected for non-frozen patterns); `frozen_mode = Off | Catalog | Analyzed` (default `Catalog`).

```vetra
$test: "frozen_routing_and_equivalence" {
    $var: Pattern p <- Pattern.must_compile("(a|b)*a(a|b){5000}", RegexFlags::None);
    assert_eq(p.engine_in_use(), Engine::Frozen);                        # catalogued shape FC1, gamma * beta <= W
    $var: Pattern n <- Pattern.must_compile("(a+)+$", RegexFlags::None);
    assert(n.engine_in_use() != Engine::Frozen);                         # nested ambiguous loop: never frozen (RGX-FRZ-03)
    assert_eq(Pattern.compile_with("(a+)+$", RegexOptions { engine: Engine::Frozen }), Err(RegexError::ERR_RE_UNSUPPORTED_FEATURE));
    $var: string hay <- "ab".repeat(5003u64);
    assert_eq(p.find(hay), Pattern.compile_with("(a|b)*a(a|b){5000}", RegexOptions { engine: Engine::Cda }).unwrap().find(hay));   # identical to the CDA
}
```

Statistics: `frozen_routed`, `bt_steps` (logical, independent of the cache), `bt_steps_saved`, `bt_bailouts`, `rm_cache_hits`, `rm_cache_evictions`, `rm_cache_bytes_used`. Options: `frozen_mode`, `frozen_gamma` (2), `frozen_kappa` (4), `k_la` (1), `u_max` (6), `bt_memo_cap` (65 536), `bt_backref_cap` (4096), `rm_cache` (`Off | On | PerCall`, default `On`; `PerCall` keeps the volatile memory only, for callers that treat timing as secret), `rm_cache_cap` (`2^20` entries), `rm_cache_bytes` (16 MiB). Cache keys include the program hash, the limits hash and the catalog version; the cache is per program and per tenant and is never shared across tenants.

---

# 21. THE FROZEN SET WITH ONLINE LEARNING (read-only API)

Rule book Section 7.24. **Owner clarification (2026-11-14):** the frozen set is frozen **from users**; the engine learns, certifies, ranks and publishes it itself. User code can only **read** it and can only influence it through evidence records that contain no user bytes. Backtracking is allowed only for fragments of the set and the bounded trial.

```vetra
$struct: FrozenSetInfo { u64 epoch; [u8; 32] root_hash; u32 entries; u32 seed_entries; u32 tenant_entries; }
$fn:"frozen_set_info"() -> FrozenSetInfo;                                       # read-only view of the installed snapshot
$fn:"frozen_set_verify"(string image) -> Result[u64, RegexEngineError];         # verifies an image without installing it (ERR_RGX_SNAPSHOT_INTEGRITY / _ROLLBACK)
# There is no operation that adds, edits, reorders or deletes an entry, selects an epoch or reaches the learner (RGX-LRN-02).
```

| Option or statistic | Meaning |
| :-- | :-- |
| `frozen_mode` `Off / Seed / Learned / Analyzed` (default `Learned`) | which entries may route; `Seed` = the shipped set only (the former `Catalog`) |
| `learn_mode` `Off / Private / Shared` (default `Shared`) | whether the calls of the tenant submit evidence; never changes a result; `Test(seed)` in test builds |
| `trial_floor`, `trial_tau` | trial trigger: CDA logical cost `>= 2^22` units and `W >= 4 * beta` |
| `snapshot_epoch`, `route_epoch`, `route_rechecks`, `fragment_hits`, `quarantined_hits` | routing observations |
| `learn_submitted`, `learn_submit_dropped`, `trial_started`, `trial_cda_won`, `trial_bt_won`, `trial_bailed`, `trial_overhead_units` | learning and race observations |

```vetra
$test: "learned_set_changes_speed_only" {
    $var: string hay <- "ab".repeat(5003u64);
    $var: RegexOptions seed <- RegexOptions { frozen_mode: FrozenMode::Seed, learn_mode: LearnMode::Off };
    $var: RegexOptions learned <- RegexOptions { frozen_mode: FrozenMode::Learned };
    $var: Pattern a <- Pattern.compile_with("[a-f]*;[a-f]{8000}", seed).unwrap();
    $var: Pattern b <- Pattern.compile_with("[a-f]*;[a-f]{8000}", learned).unwrap();
    assert_eq(a.find(hay), b.find(hay));                 # identical results whatever the set contains (RGX-LRN-31)
    assert(frozen_set_info().seed_entries >= 4);
    assert(frozen_set_verify("garbage").is_err());        # a bad image is rejected, the installed set is untouched
}
```

Learned reverse lanes (Section 7.25): `crl_learn`, `crl_worth`, `crl_notworth_ttl`, `crl_notworth_cap`, `crl_lanes_max`; statistics `crl_eager_arms`, `crl_lazy_arms`, `crl_not_worth_blocks`, `crl_strikes`, `crl_instantiate_units`. A pattern whose overshoot-prone tail is learned arms the companion lane **at the start of the first iterating call**; results are identical with the lane eager, lazy, off or cancelled (RGX-TST-40).

---

# 22. THE CONVENTIONAL STRATEGY (CONV), THE ROUTER AND ONE-SHOT CALLS

Rule book Section 7.26. **Owner extension (2026-11-14):** the old conventional way (a lean opcode VM with an explicit stack, in the style of CPython `re`) is the cheapest strategy for tiny patterns, short targets and one-shot calls; it is a **second scoped backtracking executor** (with the FROZEN lane) and always runs under a **step budget with bail-out to the CDA**.

| Option | Default | Meaning |
| :-- | :-: | :-- |
| `engine` | `Auto` | `Auto` routes by the cost vector; `Conv` forces the lane (`ERR_RE_UNSUPPORTED_FEATURE` when not eligible); `Cda`, `Frozen` as before |
| `conv_mode` | `On` | `Off` never routes to CONV |
| `conv_tiny_len`, `conv_tiny_ops` | `4096`, `256` | tiny-input guard for uncertified patterns |
| `conv_kappa`, `conv_stack_cap` | `4.0`, `2^20` | step budget factor and stack cap (bail-out) |
| `cost_weights` | `(1, 1, 16)` | declared weights of setup units, work units, peak memory words (range `[0, 1000]`) |
| `expected_calls` | `1` | searches sharing one setup |
| `route_margin` | `1.25` | the default strategy wins unless another is cheaper by this factor |
| `explore_rate`, `explore_cap` | `1/32`, `3 %` | bounded exploration for learning the crossover |
| `compile_cache_entries`, `compile_cache_bytes` | `4096`, `16 MiB` | compile cache of one-shot calls (per-tenant quota `256`) |

Statistics: `conv_routed`, `conv_steps`, `conv_stack_peak`, `conv_setup_units`, `conv_bailouts`, `explore_started`, `explore_overhead_units`, `compile_cache_hits`, `compile_cache_misses`, `compile_cache_evictions`, `gain_conv_q8`.

```vetra
$test: "conv_one_shot_and_equivalence" {
    assert_eq(Pattern.compile("\\d{3}-\\d{4}", RegexFlags::None).unwrap().engine_in_use(), Engine::Conv);     # tiny pattern, short target: S_conv << S_cda
    $var: RegexOptions force_conv <- RegexOptions { engine: Engine::Conv };
    $var: RegexOptions force_cda <- RegexOptions { engine: Engine::Cda };
    assert_eq(Pattern.compile_with("(a|b)*c", force_conv).unwrap().find("ababc"), Pattern.compile_with("(a|b)*c", force_cda).unwrap().find("ababc"));      # identical (RGX-CONV-08)
    assert_eq(Pattern.compile_with("[a-z]+@[a-z]+\\.com", force_conv).unwrap().find("mail me@host.com now"), Pattern.compile_with("[a-z]+@[a-z]+\\.com", force_cda).unwrap().find("mail me@host.com now"));
    assert_eq(Pattern.compile_with("(ab|a)(bc|c)?", force_conv).unwrap().find("abc"), Pattern.compile_with("(ab|a)(bc|c)?", force_cda).unwrap().find("abc"));
    assert_eq(Pattern.compile_with("(?<=a)b", force_conv), Err(RegexError::ERR_RE_UNSUPPORTED_FEATURE));      # look-behind: never CONV
    $var: Pattern n <- Pattern.compile_with("(a+)+$", RegexOptions { engine: Engine::Conv }).unwrap();       # uncertified: allowed only for L <= 4096, budget always active
    assert_eq(n.find("a".repeat(22u64) + "b"), None);                       # bails out at conv_budget, the CDA answers
}
```

Router and learning: `J_s = w_setup * S / n + w_work * U + w_memory * M`, `route_margin * g_s * J_s <= g_CDA * J_CDA` with learned gains `g` (bounded exploration `1/32`, overhead cap 3 %, updates at learner epochs); the strategy and the gains change **speed only** (RGX-CONV-13, 14, RGX-TST-41). `Pattern.match(p, s)`-style one-shot calls classify first and compile only what the chosen strategy needs (RGX-CONV-15).


## Additional source libraries: random text utils (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `jmespath` | query language for json documents | json module path queries (stub) |
