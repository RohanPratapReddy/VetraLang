# STANDARD REGEX & SYSTEMS GREP LIBRARY SPECIFICATION ($std::regex / $std::re)

- **NOTE**: This specification defines the complete Standard Regular Expression & Systems Grep Library (`$std::regex`, aliased as `$std::re`). Built on top of the Divergent Greedy Parallel, Pipelined & Recurrent-Cached Automata Engine, it unifies the capabilities of Python `re`, Java `java.util.regex`, Go `regexp`, and Linux systems utilities (`grep`, `vgrep`, `igrep`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::regex` provides a unified, production-grade text scanning, pattern matching, substitution, and high-throughput systems search library:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::regex::compile`** | Pattern compilation, regex flags, D-FSA state table synthesis, literal prefix extraction | `$vmem.$tier0_cache` |
| **`$std::regex::match`** | High-level search, match, fullmatch, findall, and named capture group extraction | `$vmem.$tier2_dram` |
| **`$std::regex::stream`** | Zero-copy streaming iterators (`finditer`), continuous pipelined token scanning | `$vmem.$tier2_dram` |
| **`$std::regex::grep`** | Linux line matching, inverted search (`vgrep`), case-insensitive (`igrep`), context line extraction | `$vmem.$tier5_storage` (mmap) |
| **`$std::regex::replace`** | Template substitutions, dynamic lambda callbacks (`sub_func`), in-place buffer patching | `$vmem.$tier2_dram` |

---

# 2. REGEX FLAGS & CONFIGURATION OPTIONS ($std::regex::compile)

Compilation and matching behaviors are governed by the bitflag enumeration `RegexFlags`:

```vetra
$enum: RegexFlags {
    None             <- 0x0000,
    IgnoreCase       <- 0x0001,  # 'i' flag: Case-insensitive ASCII and Unicode matching
    Multiline        <- 0x0002,  # 'm' flag: '^' and '$' anchor to newline boundaries
    DotAll           <- 0x0004,  # 's' flag: '.' matches any character including newline
    Extended         <- 0x0008,  # 'x' flag: Ignore whitespace and allow '#' comments
    AsciiOnly        <- 0x0010,  # 'a' flag: Restrict \w, \d, \s to standard ASCII range
    Unicode          <- 0x0020,  # 'u' flag: Full Unicode case folding and property support
    InvertMatch      <- 0x0040,  # 'v' flag: Invert match logic (Linux vgrep mode)
    LineNumbers      <- 0x0080,  # 'n' flag: Track and report 1-based line numbers
    CountOnly        <- 0x0100,  # 'c' flag: Output only total matching count
    MemoryMapped     <- 0x0200   # Direct kernel-bypass memory mapping for large files
}
```

---

# 3. CORE STRUCTS, CAPTURE GROUPS & MATCH OBJECTS

## 1. Capture Group Descriptor
Tracks submatch byte offsets and named group bindings:
```vetra
$struct: CaptureGroup {
    u32 index;                  # 1-based capture group index (0 = full match)
    string name;                # Named group identifier from (?P<name>...)
    u64 start_byte;             # Inclusive starting byte offset
    u64 end_byte;               # Exclusive ending byte offset
    string value;               # Extracted string content
}
```

## 2. Match Object (Synthesizing Python `re.Match`, Java `MatchResult`, Go Submatches)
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

    $fn:"group"(u32 index) -> Option<string> {
        if (index == 0) {
            $ret Some(matched_text);
        }
        for (g in groups) {
            if (g.index == index) {
                $ret Some(g.value);
            }
        }
        $ret None;
    }

    $fn:"group_by_name"(string name) -> Option<string> {
        if (named_groups.contains_key(name)) {
            $ret Some(named_groups.get(name).value);
        }
        $ret None;
    }

    $fn:"all_groups"() -> $list<string> {
        $list<string>: result <- [];
        for (g in groups) {
            result.push(g.value);
        }
        $ret result;
    }

    $fn:"to_dict"() -> $dict<string, string> {
        $dict<string, string>: map <- {};
        for ((k, v) in named_groups) {
            map.insert(k, v.value);
        }
        $ret map;
    }
}
```

---

# 4. THE `Pattern` CLASS (COMPILED D-FSA OBJECT)

The `Pattern` class encapsulates a precompiled D-FSA with SIMD literal prefix fast-paths and tuning hooks:

```vetra
$class: "Pattern" {
    $field: string pattern_string;
    $field: RegexFlags flags;
    $field: *void compiled_dfsa_handle;
    $field: string literal_prefix;     # Initial fixed literal prefix for fast SIMD skipping

    # Compilation methods
    $fn:"compile"(string pattern, RegexFlags flags) -> Result[Pattern, string];
    $fn:"must_compile"(string pattern, RegexFlags flags) -> Pattern;

    # Matching & Search routines
    $fn:"search"(string text, u64 start_pos) -> Option<Match>;
    $fn:"match_prefix"(string text) -> Option<Match>;
    $fn:"fullmatch"(string text) -> Option<Match>;
    $fn:"findall"(string text) -> $list<Match>;
    $fn:"finditer"(string text) -> MatchIterator;
    $fn:"split"(string text, u32 max_split) -> $list<string>;

    # String & Buffer Substitution
    $fn:"sub"(string replacement, string text, u32 count) -> string;
    $fn:"sub_func"(fn(Match) -> string callback, string text) -> string;

    # Engine Tuning Hooks (Integrating regex-parser-engine.md)
    $fn:"set_recmemdep"(u32 depth) -> void;
    $fn:"set_comemsz"(u32 size_bytes) -> void;
    $fn:"set_persistancedepth"(u32 threshold) -> void;
}
```

---

# 5. ZERO-COPY STREAMING ITERATOR (`MatchIterator`)

Provides memory-efficient, forward-only traversal over massive files and network streams:

```vetra
$class: "MatchIterator" {
    $field: Pattern pattern;
    $field: *u8 stream_buffer_ptr;
    $field: u64 buffer_length;
    $field: u64 current_cursor;

    $fn:"has_next"() -> bool;
    $fn:"next"() -> Option<Match>;
}
```

---

# 6. SYSTEMS GREP UTILITY ENGINE (`GrepEngine`)

Provides high-throughput systems search modeled directly after Linux `grep`, `vgrep` (inverted), `igrep` (case-insensitive), and `ripgrep`:

## 1. Grep Configuration & Match Line Descriptor
```vetra
$struct: GrepConfig {
    RegexFlags flags;
    u32 before_context_lines;          # -B flag: Print lines before matching line
    u32 after_context_lines;           # -A flag: Print lines after matching line
    bool show_line_numbers;            # -n flag: Prepend 1-based line number
    bool count_only;                   # -c flag: Suppress output; return total count
    bool invert_match;                 # -v flag: Select non-matching lines (vgrep)
    bool colorize_output;              # Highlight matches with ANSI escape codes
}

$struct: GrepLineMatch {
    string file_path;
    u64 line_number;
    string line_content;
    bool is_match;                     # True if line matched pattern; False if context line
    $list[(u64, u64)]: highlight_spans;
}
```

## 2. The `GrepEngine` Class
```vetra
$class: "GrepEngine" {
    $field: Pattern pattern;
    $field: GrepConfig config;

    $fn:"new"(Pattern pattern, GrepConfig config) -> GrepEngine;
    $fn:"search_string"(string content) -> $list<GrepLineMatch>;
    $fn:"search_file"(string file_path) -> Result[$list<GrepLineMatch>, string];
    $fn:"search_directory"(string dir_path, bool recursive) -> Result[$list<GrepLineMatch>, string];
    $fn:"count_matches"(string file_path) -> Result[u64, string];
}
```

---

# 7. STANDALONE GLOBAL CONVENIENCE FUNCTIONS ($std::regex::*)

Provides top-level ergonomic functions matching Python `re` and Go `regexp`:

```vetra
# Standard regex operations
$fn:"search"(string pattern, string text, RegexFlags flags) -> Option<Match>;
$fn:"match_prefix"(string pattern, string text, RegexFlags flags) -> Option<Match>;
$fn:"fullmatch"(string pattern, string text, RegexFlags flags) -> Option<Match>;
$fn:"findall"(string pattern, string text, RegexFlags flags) -> $list<Match>;
$fn:"split"(string pattern, string text, u32 max_split, RegexFlags flags) -> $list<string>;
$fn:"sub"(string pattern, string replacement, string text, u32 count, RegexFlags flags) -> string;
$fn:"escape"(string raw_string) -> string;
$fn:"purge"() -> void;

# Linux Grep System Utilities
$fn:"grep"(string pattern, string file_path, RegexFlags flags) -> Result[$list<GrepLineMatch>, string];
$fn:"vgrep"(string pattern, string file_path) -> Result[$list<GrepLineMatch>, string]; # Inverted
$fn:"igrep"(string pattern, string file_path) -> Result[$list<GrepLineMatch>, string]; # Case-insensitive
```

---

# 8. DIRECT MEMORY-MAPPED NVME TRAVERSAL

For massive log files (>1GB) or network packet captures:
1. File descriptor is opened with `O_DIRECT` and mapped into `$vmem.$tier5_storage`.
2. SIMD literal prefix scanner evaluates 64 bytes per cycle using AVX-512 (`$std::simd::v512`).
3. Matching candidate lines are fed into the concurrent D-FSA pipeline at 100GB/s line rate.

---

# 9. FORMAL STATE MACHINE LIFECYCLE MODEL ($stmac)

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
}
```

---

# 10. HARDWARE SIMD LITERAL PREFIX & D-FSA PIPELINE ($pl)

```vetra
$pl: ($name <- "regex_simd_dfsa_pipeline"; $pipelining <- "parallel"; $parallelism <- "SIME") {
    $stage: "avx512_prefix_filter" { $pico_routine: "scan_literal_candidates_64b"() -> void {} }
    $stage: "dfsa_state_walk"      { $micro_routine: "advance_dfsa_transition_table"() -> void {} }
}
```

---

# 11. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        Pattern,
        MatchIterator,
        GrepEngine
    };
    $fn: {
        search,
        match_prefix,
        fullmatch,
        findall,
        split,
        sub,
        escape,
        purge,
        grep,
        vgrep,
        igrep
    };
    $struct: {
        CaptureGroup,
        Match,
        GrepConfig,
        GrepLineMatch,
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
        RegexFlags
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

# 12. PRACTICAL IMPLEMENTATION & INGESTION EXAMPLES

## 1. Python-Style Named Capture Groups & Callback Substitutions
```vetra
at $env:$path::$default <- "std.regex" get { "Pattern", "RegexFlags" }

$fn:"process_log_entry"(string log_line) -> string {
    # Named group regex pattern
    $var: Pattern pat <- Pattern.must_compile(
        r"(?P<date>\d{4}-\d{2}-\d{2})\s+(?P<level>[A-Z]+)\s+(?P<msg>.*)",
        RegexFlags.None
    );

    $var: Option<Match> m <- pat.search(log_line, 0);
    $match (m) {
        Some(match_obj) -> {
            string date <- match_obj.group_by_name("date").unwrap();
            string lvl  <- match_obj.group_by_name("level").unwrap();
            string msg  <- match_obj.group_by_name("msg").unwrap();
            $ret "Formatted: [{lvl}] on {date} -> {msg}";
        },
        None -> $ret "No Match"
    }
}

# Dynamic replacement with callback function
$fn:"mask_sensitive_data"(string text) -> string {
    $var: Pattern ssn_pat <- Pattern.must_compile(r"\d{3}-\d{2}-\d{4}", RegexFlags.None);
    $ret ssn_pat.sub_func(($fn(Match m) -> string { $ret "***-**-****"; }), text);
}
```

## 2. Linux `vgrep` & Context Line Search
```vetra
at $env:$path::$default <- "std.regex.grep" get { "GrepEngine", "GrepConfig", "RegexFlags" }

$fn:"audit_server_logs"(string log_file_path) -> void {
    # Create inverted vgrep engine with 2 lines before and after context
    $struct: GrepConfig cfg <- GrepConfig(
        flags: RegexFlags.InvertMatch | RegexFlags.LineNumbers,
        before_context_lines: 2,
        after_context_lines: 2,
        show_line_numbers: true,
        count_only: false,
        invert_match: true,     # Inverted matching: find lines without "HTTP/200"
        colorize_output: true
    );

    $var: Pattern pat <- Pattern.must_compile("HTTP/200 OK", RegexFlags.None);
    $class: GrepEngine engine <- GrepEngine.new(pat, cfg);

    $var: Result[$list<GrepLineMatch>, string] res <- engine.search_file(log_file_path);
    $match (res) {
        Ok(matches) -> {
            for (m in matches) {
                $std::io::println("Line {m.line_number}: {m.line_content}");
            }
        },
        Err(err) -> $std::io::eprintln("Grep failed: {err}")
    }
}
```

---

# 13. EXTENDED API REFERENCE: REDOS IMMUNITY, ERRORS, SAFETY & PARITY (`$std::regex`)

## 1. Complexity & ReDoS Immunity Guarantees

- **Linear-time D-FSA guarantee**: pure regular expressions (without backreferences) compile to a lazy/cached D-FSA guaranteeing **`O(n)` worst-case matching time** in input length `n`—completely immune to catastrophic backtracking (ReDoS) on adversarial inputs like `(a+)+b`.
- **Zero-width match advancement**: `findall`, `finditer`, `split`, and `sub` advance by at least 1 UTF-8 scalar value after a zero-width match (`""`) to guarantee termination.
- **UTF-8 boundary safety**: all `Match.span()` offsets `(start_byte, end_byte)` are guaranteed to lie on valid UTF-8 codepoint boundaries.

## 2. Error Codes (`ERR_RE_001`–`ERR_RE_008`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_RE_001` | `PATTERN_SYNTAX_ERROR` | Unmatched `(`, `[`, invalid quantifier `{5,2}`, or trailing `\` |
| `ERR_RE_002` | `CONFLICTING_FLAGS` | Both `RegexFlags.AsciiOnly` and `RegexFlags.Unicode` set simultaneously |
| `ERR_RE_003` | `DFA_STATE_LIMIT_EXCEEDED` | Compiled D-FSA exceeded `comemsz` memory budget |
| `ERR_RE_004` | `INVALID_CAPTURE_GROUP` | Unknown group index or `(?P<name>)` reference in `sub` replacement |
| `ERR_RE_005` | `BACKREF_DEPTH_EXCEEDED` | Backreference/lookaround recursion exceeded `recmemdep` limit |
| `ERR_RE_006` | `INVALID_UTF8_INPUT` | Non-UTF-8 byte sequence passed to string regex matcher |
| `ERR_RE_007` | `QUANTIFIER_OVERFLOW` | Repetition count `{n,m}` exceeds `u32::MAX` or `10_000` compiled state cap |
| `ERR_RE_008` | `GREP_FILE_OR_MMAP_ERROR` | `GrepEngine.search_file` / `search_directory` encountered OS I/O error |

## 3. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: compiled `Pattern` instances are immutable and **`Send + Sync`**; a single `Pattern` can be shared across all `$worker_pool` threads with zero locking (per-thread scratch state lives on the stack or thread-local `$tier0_cache`). `MatchIterator` and `GrepEngine` are `Send` only.
- **Pattern cache (`purge()`)**: top-level `search`/`match_prefix`/`findall` cache recently compiled patterns in a bounded thread-safe LRU; `purge()` clears this cache to reclaim memory.

| Feature | C (POSIX) | C++ | Python | Rust (`regex`) | Java | Vetra (`$std::regex`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ReDoS-safe linear DFA | – | No (backtracking) | No (backtracking) | Yes (`O(n)`) | No (backtracking) | Yes (D-FSA `O(n)`) |
| Named captures | – | – | `(?P<name>...)` | `(?P<name>...)` | `(?<name>...)` | `(?P<name>...)` |
| Streaming / mmap grep | `grep` (CLI) | – | – | `grep-searcher` | – | `GrepEngine`, `vgrep`, `igrep` |
| Callback substitution | – | – | `re.sub(fn, text)` | `Captures` closure | `Matcher.replaceAll` | `Pattern.sub_func` |

## 4. Test & Benchmark Guidance

- **ReDoS adversarial test**: match `Pattern.compile("(a+)+b", ...)` against `"a" * 100_000 + "c"` and assert completion in `< 5 ms`.
- **Throughput benchmark**: measure `GrepEngine.search_file` on a 1 GiB log file with `MemoryMapped` flag vs `ripgrep`.
