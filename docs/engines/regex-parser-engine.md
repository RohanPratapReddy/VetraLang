# DIVERGENT GREEDY PARALLEL, PIPELINED & RECURRENT-CACHED REGEX ENGINE SPECIFICATION

- **NOTE**: This specification defines the architecture, compilation pipelines, formal automata models, SIME/MIME parallelization engines, concurrent pipelining, recurrent state memorization, and tail-subgraph fallback mechanisms for the native **Regex Parser & Execution Engine**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURAL MOTIVATION & THEORETICAL FOUNDATIONS

## 1.1 The Fundamental Bottlenecks in Conventional Regex Engines
Regular expression engines in modern runtime systems generally fall into two categories, both suffering from severe theoretical and operational compromises:
1. **Backtracking NFAs (Perl, PCRE, Python `re`, JavaScript V8, Java `java.util.regex`)**:
   - Rely on recursive depth-first trial-and-error backtracking.
   - On pathological patterns with nested quantifiers (e.g., `(a+)+b` or `a*a*b`), they incur **catastrophic backtracking**, causing $O(2^n)$ worst-case exponential explosion, process lockups, and Regular Expression Denial of Service (ReDoS) vulnerabilities.
2. **Standard DFAs (Thompson NFA, Google RE2, Go `regexp`)**:
   - Guarantee $O(n)$ linear time execution by compiling regexes into deterministic finite automata.
   - However, they cannot cleanly extract greedy submatch boundaries without exploding state space ($O(2^m)$ state blowup during compilation) and fail to exploit modern parallel SIMD/vector hardware.
3. **The Zero-Caching & Pipeline Idle Dilemma**:
   - Conventional engines re-evaluate repetitive sub-targets from scratch on every character, discarding historical evaluation results.
   - When evaluating downstream states, earlier states ($s_0 \dots s_{j-1}$) sit completely idle, wasting CPU register and execution pipeline bandwidth.

## 1.2 The Registrar Four-Pillar Solution
The Registrar Regex Engine resolves these compromises by combining four synergistic architectural innovations:
1. **Divergent-State Greedy Parallelization (`is_div`)**: Replaces sequential backtracking with forward parallel wavefront exploration across $k$ components ($n$ matches with $0$ left out, $n-1$ with $1$ left out, $\dots$, $n-k+1$ with $k-1$ left out).
2. **Cascading Tail-Subgraph Secondary FSA Fallbacks ($s_j \to s_{\text{end}}$)**: If the primary parallel window fails downstream, secondary/tertiary sub-automata evaluate lower match brackets ($\{n-k \dots n-2k+1\}$) strictly from the divergent state $s_j$ to $s_{\text{end}}$, omitting redundant preamble states and governed by `persistancedepth`.
3. **Concurrent Automaton Pipelining**: Backtracking-free execution allows preceding states ($s_0 \dots s_{j-1}$) to immediately ingest subsequent match targets like a CPU instruction pipeline, achieving 100% continuous stage utilization.
4. **Recurrent State Memorization (`recmemdep` & `comemsz`)**: State-level hash tables (`$ht`) and SIMD vector stores (`$arr`) cache verified targets, enabling $O(1)$ instant bypass evaluation on repeated inputs.

---

# 2. REGEX SYNTAX-TO-AUTOMATON PIPELINE

The compilation pipeline converts textual regular expressions into an augmented **Divergent Finite State Automaton (D-FSA)**:

```
[Regex Source String]
         │
         ▼ (Lexer & AST Parser)
[Augmented Regex AST]
         │
         ▼ (Divergence Classifier: is_div Assignment)
[Annotated State Topology]
         │
         ▼ (Thompson-Derived D-FSA Builder)
[Divergent Finite State Automaton (D-FSA)]
         │
    ┌────┴──────────────────────────┐
    ▼                               ▼
[SIME Vectorized Engine]     [MIME Distributed Grid Engine]
 (k <= 64 Vector Lanes)       (k > 64 Multi-Core Workers)
```

## 2.1 Divergence Classification Rule (`is_div`)
During AST construction, every node in the regex syntax tree is categorized into deterministic or divergent state types:
- **`is_div = false` (Deterministic Single-Step State)**:
  - Corresponds to exact single characters (`a`), fixed-length strings (`"registrar"`), single character classes (`[0-9]`), or non-repeating sub-expressions.
  - Consumes exactly 1 token (or fixed $L$ tokens) and transitions forward deterministically.
- **`is_div = true` (Divergent Quantified State)**:
  - Corresponds to variable-length quantifiers: `+` (one or more), `*` (zero or more), `?` (zero or one), and `{min, max}` ranges.
  - Can consume a variable number of tokens ($n \ge \text{min}$), representing a potential fork point in the greedy search space.

---

# 3. STATE STRUCT SPECIFICATIONS & FORMAL MEMORY LAYOUT

In strict compliance with language architectural invariants, **every individual state in the automaton MUST strictly be defined as an individual `$struct`**.

## 3.1 D-FSA Node Struct Definition
```vetra
$struct: $state_regex_node {
    u32 state_id;
    bool is_div;                    # True if state represents a variable-length quantifier
    u32 recmemdep;                  # Recurrent memory depth (history entry count)
    u32 comemsz;                    # Common memory size (storage allocation in bytes)
    u32 persistancedepth;           # Number of non-failing targets before fallback deallocation
    u32 persistence_counter;        # Consecutive non-failing target match counter
    *void fallback_secondary_fsa;   # Pointer to cached tail-subgraph FSA (sj -> send)
    $ht[u64, bool]: memo_cache;     # Hash table for O(1) exact target verification
    $arr[u32, [64]]: vector_store;  # 512-bit SIMD vector store for fingerprint matching
    u32 min_quantifier;             # Minimum required token repetitions
    u32 max_quantifier;             # Maximum allowed token repetitions (0xFFFFFFFF = unbounded)
    $arr[u8, 256]: character_bitmask; # 256-bit ASCII/byte membership lookup table
    $list[u32]: next_state_ids;     # Forward transition target state IDs
}
```

## 3.2 Divergent Fork Descriptor Struct
```vetra
$struct: $state_div_fork {
    u32 fork_id;
    u32 parent_state_id;
    u32 matched_count;              # Number of tokens consumed by this branch
    u32 left_out_count;             # Number of tokens left out for downstream consumption
    u64 stream_offset;              # Input stream byte offset after consumption
    bool reached_accept;            # True if this branch successfully reached $state_accept
}
```

## 3.3 Tail-Subgraph Fallback Descriptor ($s_j \to s_{\text{end}}$)
```vetra
$struct: $state_fallback_sub_fsa {
    u32 sub_fsa_id;
    u32 origin_divergent_state_id;  # Index of state sj where primary window exhausted
    u32 terminal_state_id;          # Index of send (accepting state)
    u32 match_window_start;         # Lower bound of matches (e.g., n - k)
    u32 match_window_end;           # Upper bound of matches (e.g., n - 2k + 1)
    $list[*$state_regex_node]: tail_states; # Strictly states sj through send (preamble omitted)
}
```

## 3.4 Concurrent Pipeline Stage Context
```vetra
$struct: $state_pipeline_stage {
    u32 stage_index;                # Corresponds to state index in automaton
    u32 current_target_id;          # Identifier of input token stream chunk
    u64 token_cursor;               # Current position in stream
    bool is_occupied;               # Stage occupancy flag
}
```

---

# 4. GREEDY PARALLELIZATION ALGORITHM ($n$ matches -> $k$ divergent components)

## 4.1 Mathematical Formulation of Branch Partitioning
When the input stream enters a divergent state $s_j$ (`is_div = true`):
1. State $s_j$ greedily scans forward, matching the maximal contiguous sequence of $n$ tokens that satisfy its character bitmask.
2. If $n < \text{min}$, the state immediately fails.
3. If $n \ge \text{min}$, let $k$ be the parallel window capacity ($k = \min(n - \text{min} + 1, \text{MAX\_PARALLEL\_LANES})$).
4. The engine forks $k$ parallel evaluation components in a single operation:

$$\text{Fork}_0: \text{consumes } n \text{ tokens } \implies 0 \text{ tokens left out for downstream states}$$
$$\text{Fork}_1: \text{consumes } n-1 \text{ tokens } \implies 1 \text{ token left out for downstream states}$$
$$\text{Fork}_2: \text{consumes } n-2 \text{ tokens } \implies 2 \text{ tokens left out for downstream states}$$
$$\dots$$
$$\text{Fork}_{k-1}: \text{consumes } n-k+1 \text{ tokens } \implies k-1 \text{ tokens left out for downstream states}$$

## 4.2 Parallel Wavefront Evaluation
Instead of trying $\text{Fork}_0$, failing, backtracking, and trying $\text{Fork}_1$ sequentially:
- All $k$ forks advance forward simultaneously to state $s_{j+1}$.
- If state $s_{j+1}$ is a deterministic state (`is_div = false`), all $k$ forks are evaluated against $s_{j+1}$ in a single SIMD vector instruction.
- Forks that fail at $s_{j+1}$ are marked invalid; forks that match advance towards $s_{\text{accept}}$.

---

# 5. CASCADING TAIL-SUBGRAPH FALLBACKS ($s_j \to s_{\text{end}}$) & PERSISTENCE DEPTH

## 5.1 The Need for Tiered Fallback
In scenarios where the downstream expression requires an exceptionally small prefix (e.g., a divergent run of $n=1000$ followed by a pattern requiring $n-200$ matches), the initial parallel window $k=64$ ($n \dots n-63$) will not contain the matching length. 
- Traditional engines backtrack character-by-character 64 times sequentially.
- Because our pipeline commits forward, we initiate **Cascading Tail-Subgraph FSAs**.

## 5.2 Tail-Subgraph Instantiation Architecture ($s_j \to s_{\text{end}}$)
To preserve memory and eliminate redundant processing:
- The fallback FSA is instantiated **strictly for the tail subgraph starting at state $s_j$ and terminating at $s_{\text{end}}$**.
- States $s_0 \dots s_{j-1}$ are already matched and committed; duplicating them would waste memory and introduce redundant re-evaluations.
- Upstream states ($s_0 \dots s_{j-1}$) continue processing incoming pipeline targets completely undisturbed.

| Fallback Tier | Evaluation Scope | Match Bracket Explored | Memory Footprint |
| :--- | :--- | :--- | :--- |
| **Primary D-FSA** | Full Automaton ($s_0 \to s_{\text{end}}$) | $n \dots n - k + 1$ | Base memory |
| **Tier 1 Tail-FSA** | Tail Subgraph ($s_j \to s_{\text{end}}$) | $n - k \dots n - 2k + 1$ | ~10-20% of full automaton |
| **Tier 2 Tail-FSA** | Tail Subgraph ($s_j \to s_{\text{end}}$) | $n - 2k \dots n - 3k + 1$ | Re-uses Tier 1 allocation |

## 5.3 Persistence Depth & Lifecycle Management (`persistancedepth`)
Allocating and tearing down tail-subgraph state tables on every failure causes heap fragmentation and allocation latency.

```vetra
$fn:"handle_fallback_lifecycle"(
    &$state_regex_node node,
    bool target_needed_fallback
) -> void {
    if (target_needed_fallback == true) {
        # Fallback was needed: reset counter to 0 to keep the instance hot in memory
        node.persistence_counter <- 0;
    } else {
        # Target matched in primary window: increment persistence counter
        if (node.fallback_secondary_fsa != null) {
            node.persistence_counter ++;
            if (node.persistence_counter >= node.persistancedepth) {
                # Threshold reached without any fallback triggers: safely de-instantiate
                dealloc(node.fallback_secondary_fsa);
                node.fallback_secondary_fsa <- null;
                node.persistence_counter <- 0;
            }
        }
    }
}
```

---

# 6. CONCURRENT AUTOMATON PIPELINING (ZERO-IDLE STATE RECYCLING)

## 6.1 Backtracking-Free Pipelining Principle
Because divergent states fork forward in parallel and catastrophic failures are handled via tail-subgraph instances, **an active match target never backtracks to earlier states ($s_0 \dots s_{j-1}$)**.

## 6.2 Hardware Instruction Pipeline Model
Once Target $T_1$ advances from state $s_i$ to $s_{i+1}$, state $s_i$ is completely freed. The engine immediately re-assigns $s_i$ to Candidate Target $T_2$ from the stream:

```
Cycle 0:  [s0: Target 1]  [s1: Idle    ]  [s2: Idle    ]  [s3: Idle    ]
Cycle 1:  [s0: Target 2]  [s1: Target 1]  [s2: Idle    ]  [s3: Idle    ]
Cycle 2:  [s0: Target 3]  [s1: Target 2]  [s2: Target 1]  [s3: Idle    ]
Cycle 3:  [s0: Target 4]  [s1: Target 3]  [s2: Target 2]  [s3: Target 1] (100% Saturation)
```

## 6.3 Structural Compatibility Constraint
Pipelining is active across identical compiled patterns or patterns sharing structural prefix subgraphs (such as multi-target `find_all`, continuous server log parsing, and DPDK network packet stream analysis).

---

# 7. RECURRENT STATE MEMORIZATION (`recmemdep` & `comemsz`)

## 7.1 Redundant Pattern Elimination
In high-throughput data streams, identical tokens (such as timestamps, IP addresses, log severity tags, and HTTP methods) repeatedly traverse the automaton states.

## 7.2 Recurrent Memory Architecture
Every state $s_j$ maintains local memory buffers:
- **`recmemdep`**: Maximum count of distinct historical match candidates cached (LRU eviction).
- **`comemsz`**: Allocated memory block in bytes within `$vmem.$tier0_cache`.
- **Dual Lookup Engine**:
  1. **Hash Table (`$ht[u64, bool]`)**: Direct 64-bit non-cryptographic hash (MetroHash/xxHash) lookup for exact submatch hits.
  2. **SIMD Vector Store (`$arr[u32, [64]]`)**: Packed 32-bit fingerprints broadcast to AVX-512 vector lanes for single-cycle membership testing.

```
Incoming Sub-Target at State sj
              │
              ▼
   [Query Memo Hash Table & Vector Store]
              │
       ┌──────┴──────┐
       ▼             ▼
   [Cache HIT]   [Cache MISS]
       │             │
       │             ├─► Execute Character Bitmask & Greedy Forking
       │             │
       │             └─► Insert Result into Memo Cache (LRU bounded by recmemdep)
       ▼
[Conclude TRUE Immediately: Advance to sj+1]
(Zero character testing, Zero divergence forks generated)
```

---

# 8. HARDWARE ACCELERATION: SIME VS. MIME EXECUTION

| Architecture Model | Primary Hardware Engine | Target Dispatch Scenario |
| :--- | :--- | :--- |
| **`SIME`** (Single Instruction Multiple Execution) | CPU AVX-512 / ARM SVE / GPU Warps | Primary parallel window ($k \le 64$ forks). Vector lanes execute bitmask match in lockstep. |
| **`MIME`** (Multiple Instruction Multiple Execution) | Multi-Core CPU Threads / Thread Pool | Large windows ($k > 64$), complex nested sub-expressions, or active tail-subgraph fallbacks. |

## 8.1 Dispatch Rule and Execution Classes

The dispatcher picks the model per scan window, not per pattern. `lanes = hw_lanes(target)` is `64` byte lanes (AVX-512BW mask register), `32` (AVX2), `16` (NEON/SSE), scalable on SVE/RVV, and the warp/wavefront width (`32`/`64`) on GPU.

| Condition (evaluated at window start) | Model | Why | Execution class |
| :--- | :--- | :--- | :--- |
| `k <= lanes` and all forks are byte-class transitions | `SIME` | one `vpshufb` nibble lookup (Teddy-style) or one table gather per lane | COMPUTE (no blocking; runs on the owning `$worker_pool` lane) |
| `lanes < k <= 64`, uniform tail | `SIME` in `ceil(k / lanes)` passes | masks are combined with `kandq`/`and` before arbitration | COMPUTE |
| `k > 64`, or any fork enters a tail-subgraph fallback | `MIME` | each fork group becomes one `$routine` on the `$worker_pool` | ASYNC (returns `$handle[Option[Match]]`, completes via `$intr_cycle`) |
| GPU target and window `>= 1 MiB` | `SIME` on device | blocks of 128 threads, one warp per fork group | ASYNC (kernel launch + completion IRQ) |
| Scalar-only target (`__comp_isa__` lacks SIMD) | scalar SIME emulation | SWAR over `u64` words, 8 lanes | COMPUTE |

No step in either model is a SYNC-GATE except the winner publication of Section 9 (one atomic `cmpxchg`-class commit of the best fork index into the shared `ArbitrationCell`, in the `__pipeline__` slot-commit class). Both models produce bit-identical results (Section 20, determinism); `MIME` only changes who computes which fork.

## 8.2 Upstream Parity

| Upstream | Vectorisation strategy | Vetra counterpart |
| :--- | :--- | :--- |
| RE2 | no SIMD in the DFA loop; `memchr`-style literal prefilter; bit-state and NFA fallbacks | prefilter ladder of Section 17.1; `SIME` replaces the scalar DFA loop only for the divergence window |
| Rust `regex` / `regex-automata` | Teddy (SSSE3/AVX2/NEON packed multi-literal) prefilter, `memchr` crate; lazy DFA is scalar | Teddy-class prefilter feeds the `SIME` window; lazy DFA is the `MIME` tail |
| PCRE2 | JIT (SLJIT) emits native code per pattern, SIMD only for first-character search (`pcre2_jit_*`) | Tier-2/3 JIT of [`interpreter-engine.md`](interpreter-engine.md); Vetra additionally vectorises the fork wavefront |
| Hyperscan/Vectorscan | bit-parallel NFA (Shift-And/LimEx), FDR/Teddy literal matchers, SIMD everywhere | the closest analogue of `SIME`; not a dependency |
| Java `java.util.regex` | pure backtracking, no SIMD (JIT may auto-vectorise `indexOf` literal scans) | not provided; ReDoS interception of Section 14.5 replaces it |
| Python `re` (sre) | backtracking bytecode interpreter; `memchr` for literal prefix | not provided |

## 8.3 Worked Example: Choosing the Model and Pinning It in a Test

```vetra
$test: "sime_and_mime_agree_on_wide_alternation" {
    # 96 alternatives sharing the prefix "id-": k = 96 > 64, so the engine must choose MIME.
    $var: str alts <- "";
    $var: u32 i <- 0u32;
    while (i < 96u32) {
        if (i > 0u32) { alts <- alts + "|"; }
        alts <- alts + "a" + i.to_str();
        i <- i + 1u32;
    }
    $own CompiledRegex re <- ($await regex_compile("id-(?:" + alts + ")", RegexFlags::DEFAULT, RegexLimits::default())).unwrap();
    $var: str text <- "xx id-a95 yy id-a3";

    $var: MatchPlan plan <- regex_plan(&re, text.len());               # pure query, no scan
    assert_eq(plan.model, ExecModel::MIME);
    assert_eq(plan.exec_class, ExecClass::ASYNC);

    $var: Option[MatchSpan] mime_run <- regex_find(&re, &text);
    $var: Option[MatchSpan] sime_ref <- regex_find_forced(&re, &text, ExecModel::SIME);   # scalar SIME emulation
    assert_eq(mime_run, sime_ref);                                      # determinism across execution models
    assert_eq(mime_run, Some(MatchSpan { start: 3u64, end: 9u64 }));    # "id-a95"
}
```

> **PENDING CONVENTION (R2-AFIX-01)**: `MatchPlan`, `regex_plan`, `regex_find_forced`, `ExecModel` and `ExecClass` are proposed names for the plan-introspection and test-forcing surface of the engine; see gap entry R2-AFIX-01 in `gaps/R2A-fix.md`.

---

# 9. OPTIMAL PATH SELECTION & GREEDY ARBITRATION

Across all parallel branches (including any active cascading tail-subgraph forks) that reach `$state_accept`:
$$\text{Winning Fork} = \operatorname{argmax}_{i} (\text{Fork}_i.\text{matched\_count}) \equiv \operatorname{argmin}_{i} (\text{Fork}_i.\text{left\_out\_count})$$

> **Scope of the formula**: `argmax matched_count` is the winner rule for one greedy divergent state. The general rule (priority-ordered forks, lazy quantifiers, alternation) is "the highest-priority fork that reaches `$state_accept`", specified in Section 16.1; for a single greedy quantifier the two coincide.

### Early Termination Pruning:
If $\text{Fork}_0$ ($0$ left out) successfully reaches `$state_accept`, it is mathematically impossible for any other fork to yield a larger greedy match. All lower forks ($\text{Fork}_1 \dots \text{Fork}_{k-1}$) and any queued secondary fallback FSAs are cancelled immediately.

## 9.1 Arbitration Protocol (Lock-Free)

1. Every fork `i` owns a priority `p_i` (lower number = higher priority; Section 16.1) and, on reaching `$state_accept`, proposes `(p_i, end_i)`.
2. Proposals are published into a single `ArbitrationCell { u64 best }` where `best = (p << 40) | end`; a proposal wins iff its packed value is numerically smaller (`p` dominates, `end` breaks no ties because priorities are unique per fork). Publication is a `fetch_min`-class CAS loop (`lock cmpxchg` on x86-64, `ldxr/stxr` or `casal`/`LSE` on AArch64); this is the single SYNC-GATE of the scan.
3. After each publish the cell is read back: every fork with `p_j > p_best` is cancelled at its next lane-step boundary (cancellation is cooperative, a flag check per chunk, not a signal).
4. When all forks have either rejected, been cancelled or proposed, `best` is final and the match is `[start, end)`; unmatched forks never touch capture slots, so captures are written once, by the winner only.

Cost: `O(k)` CAS operations worst case (all forks accept in descending-priority order); in the typical greedy case `Fork_0` accepts first, so one CAS and `k-1` cancellations.

## 9.2 Worked Trace: Lazy vs Greedy, Alternation Order

| Pattern on `"aaab"` | Fork priorities | First fork to accept | Reported match |
| :--- | :--- | :--- | :--- |
| `a+b` | `Fork_0 = a(aa)b`, `Fork_1 = a(a)..`, ... (greedy: most consumption first) | `Fork_0` | `[0,4)` |
| `a+?` | reversed: shortest first | `Fork_(k-1)` is promoted to priority 0 | `[0,1)` |
| `a\|aa` | alternation order, not length | alt 0 | `[0,1)` (leftmost-first; with `LEFTMOST_LONGEST` -> `[0,2)`) |

```vetra
$test: "arbitration_follows_priority_not_length" {
    $own CompiledRegex first <- regex_compile_const("a|aa", RegexFlags::DEFAULT);
    $own CompiledRegex longest <- regex_compile_const("a|aa", RegexFlags::LEFTMOST_LONGEST);
    $own CompiledRegex lazy <- regex_compile_const("a+?", RegexFlags::DEFAULT);
    assert_eq(regex_find(&first, "aa"), Some(MatchSpan { start: 0u64, end: 1u64 }));
    assert_eq(regex_find(&longest, "aa"), Some(MatchSpan { start: 0u64, end: 2u64 }));
    assert_eq(regex_find(&lazy, "aaa"), Some(MatchSpan { start: 0u64, end: 1u64 }));
}

$bench: "arbitration_cas_cost" {
    $measure: ["cas_per_match", "cancelled_forks", "ns_per_match"];
    $own CompiledRegex re <- regex_compile_const("(?:[a-z]+|[a-z]+[0-9])+!", RegexFlags::DEFAULT);
    $iter: regex_find(&re, "abc123 abc456 abc789!");
}
```

Upstream parity: RE2/Rust `regex` implement leftmost-first by thread priority in the PikeVM (thread list order) rather than by CAS; PCRE2/Java/Python get it for free from backtracking order; POSIX leftmost-longest (RE2 `longest_match`, Rust `regex-automata` `MatchKind::All` + overlap) corresponds to `LEFTMOST_LONGEST`.

---

# 10. FORMAL STATE MACHINE LIFECYCLE MODEL ($stmac)

The lifecycle of the divergent regex compilation and execution engine is modeled via **`regex_automaton_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_regex_uncompiled {
    $id: 0;
    $name: "REGEX_UNCOMPILED";
    $desc: "Raw pattern string unparsed";
}

$struct: $state_regex_ast_built {
    $id: 1;
    $name: "REGEX_AST_BUILT";
    $desc: "Abstract syntax tree constructed; divergence nodes identified";
}

$struct: $state_regex_fsa_constructed {
    $id: 2;
    $name: "REGEX_FSA_CONSTRUCTED";
    $desc: "D-FSA state table allocated with recmemdep and comemsz buffers";
}

$struct: $state_regex_pipelined_stage {
    $id: 3;
    $name: "PIPELINED_STAGE_ACTIVE";
    $desc: "Stream target ingested into active pipelined stage";
}

$struct: $state_regex_memo_checked {
    $id: 4;
    $name: "MEMO_CHECKED";
    $desc: "Recurrent memory queried; instant bypass evaluated on cache hit";
}

$struct: $state_regex_div_forked {
    $id: 5;
    $name: "DIV_FORKED";
    $desc: "State sj matching n tokens partitioned into k parallel branches";
}

$struct: $state_regex_tail_subgraph_fallback {
    $id: 6;
    $name: "TAIL_SUBGRAPH_FALLBACK";
    $desc: "Primary window exhausted; tail-subgraph secondary FSA (sj -> send) activated";
}

$struct: $state_regex_parallel_dispatched {
    $id: 7;
    $name: "PARALLEL_DISPATCHED";
    $desc: "Forks evaluated concurrently via SIME vector or MIME worker grid";
}

$struct: $state_regex_arbitrated_accept {
    $id: 8;
    $name: "ARBITRATED_ACCEPT";
    $desc: "Optimal greedy path selected; captures extracted and persisted";
}

$struct: $state_regex_match_failed {
    $id: 9;
    $name: "MATCH_FAILED";
    $desc: "All parallel branches and cascading fallbacks exhausted without match";
}

# State machine declaration
$stmac: ($name <- "regex_automaton_fsm"; $model <- "regular-expressions") {
    $current_state: &$state_regex_uncompiled;

    $transition: ($from <- &$state_regex_uncompiled, $to <- &$state_regex_ast_built, $guard <- (parse_success == true)) {
        $current_state <- &$state_regex_ast_built;
    }

    $transition: ($from <- &$state_regex_ast_built, $to <- &$state_regex_fsa_constructed, $guard <- (dfsa_compiled == true)) {
        $current_state <- &$state_regex_fsa_constructed;
    }

    $transition: ($from <- &$state_regex_fsa_constructed, $to <- &$state_regex_pipelined_stage, $guard <- (stream_ingested == true)) {
        $current_state <- &$state_regex_pipelined_stage;
    }

    $transition: ($from <- &$state_regex_pipelined_stage, $to <- &$state_regex_memo_checked, $guard <- (memo_active == true)) {
        $current_state <- &$state_regex_memo_checked;
    }

    # Memo hit bypasses directly to arbitrated accept
    $transition: ($from <- &$state_regex_memo_checked, $to <- &$state_regex_arbitrated_accept, $guard <- (memo_hit_valid == true)) {
        $current_state <- &$state_regex_arbitrated_accept;
    }

    # Memo miss proceeds to divergence forking
    $transition: ($from <- &$state_regex_memo_checked, $to <- &$state_regex_div_forked, $guard <- (memo_miss == true)) {
        $current_state <- &$state_regex_div_forked;
    }

    $transition: ($from <- &$state_regex_div_forked, $to <- &$state_regex_parallel_dispatched, $guard <- (primary_forks_ready == true)) {
        $current_state <- &$state_regex_parallel_dispatched;
    }

    # Primary forks exhausted -> activate tail-subgraph fallback
    $transition: ($from <- &$state_regex_parallel_dispatched, $to <- &$state_regex_tail_subgraph_fallback, $guard <- (primary_window_failed == true)) {
        $current_state <- &$state_regex_tail_subgraph_fallback;
    }

    $transition: ($from <- &$state_regex_tail_subgraph_fallback, $to <- &$state_regex_parallel_dispatched, $guard <- (sub_fsa_spawned == true)) {
        $current_state <- &$state_regex_parallel_dispatched;
    }

    $transition: ($from <- &$state_regex_parallel_dispatched, $to <- &$state_regex_arbitrated_accept, $guard <- (accept_state_reached == true)) {
        $current_state <- &$state_regex_arbitrated_accept;
    }

    $transition: ($from <- &$state_regex_parallel_dispatched, $to <- &$state_regex_match_failed, $guard <- (all_branches_failed == true)) {
        $current_state <- &$state_regex_match_failed;
    }
}
```

---

# 11. MULTI-SCALE ROUTINE DFA WORKER POOLS & PIPELINED SCANNING

Scales streaming regex matching across multi-core systems by partitioning large inputs into cache-sized chunks processed concurrently by `$micro_routine` and `$nano_routine` DFA workers under `$tc`:

- **`NanoDfaChunkScanner`**: Register-resident `$nano_routine` inner loop executing `SIME` / `MIME` transition table lookups and speculative fork arbitration over `$vmem.$tier0_cache` slabs.
- **`ParallelRegexWorkerPool`**: Distributes overlapped chunk windows across `$worker_pool` SMT siblings with `$pipelining: parallel`, reconciling boundary-spanning matches cleanly inside `$rob`-ordered match streams.

```vetra
$cls: "ParallelRegexWorkerPool" {
    $field: pool_name: str;
    $field: chunk_bytes: uint32;          # default 262144 (fits L2 together with the transition table)
    # ASYNC: splits the haystack into overlapped windows, one $micro_routine per window, results merged in order via $rob
    $mtd:"scan_parallel"(&self, &$buf[u8] haystack, &CompiledRegex re) -> $handle[Result[$list[MatchSpan], RegexError]];
}

# One dependent load per byte over a flat [state][256] table: next = transitions[(state << 8) | byte]
$nano_routine: "nano_dfa_step"(&$buf[uint32] transitions, uint32 current_state, uint8 byte_val) -> uint32 {
    $ret transitions[(current_state << 8) | (byte_val as uint32)];
}

$pl: DivergentRegexScanPipeline ($mode: $parallel, $topology: $SIME, $tc: "regex_dfa_tc") {
    $stage: MemoProbeStage ($routine: $pico_routine) -> bool;
    $stage: DivergentForkStage ($routine: $nano_routine) -> $state_div_fork;
    $stage: GreedyArbitrateStage ($routine: $micro_routine) -> MatchResult;
}
```

**Chunking rule.** For a pattern with bounded maximum match length `L`, adjacent windows overlap by `L - 1` bytes, so every match lies wholly inside at least one window and is attributed to the window that contains its start (duplicates removed by start offset). For unbounded patterns (`a+`, `.*`) each worker records, besides complete matches, an *open run* at its right edge (DFA state vector and start offset); the merge step continues the run into the next window's first bytes, so a match that spans any number of windows is emitted exactly once and in order. Results are reordered in the `$rob` by window index.


---

# 12. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        RegexCompiler,
        RegexMatcher,
        PipelineStreamMatcher,
        TailSubgraphFallbackManager,
        ParallelRegexWorkerPool
    };
    $fn: {
        compile_regex,
        match_stream,
        find_all_matches,
        nano_dfa_step
    };
    $struct: {
        RegexConfig,
        MatchResult,
        $state_regex_node,
        $state_div_fork,
        $state_fallback_sub_fsa,
        $state_pipeline_stage,
        $state_regex_uncompiled,
        $state_regex_ast_built,
        $state_regex_fsa_constructed,
        $state_regex_pipelined_stage,
        $state_regex_memo_checked,
        $state_regex_div_forked,
        $state_regex_tail_subgraph_fallback,
        $state_regex_parallel_dispatched,
        $state_regex_arbitrated_accept,
        $state_regex_match_failed
    };
    $stmac: {
        regex_automaton_fsm
    }
}
```

---

> **Naming note**: Chapter 23 adds the std-aligned entry points (`regex_compile`, `regex_find_iter`, `regex_find_stream`, ...). `compile_regex`, `find_all_matches` and `match_stream` above remain as thin aliases of them, and `RegexConfig` bundles a `RegexFlags` value with a `RegexLimits` value. The only authoritative `$export` surface for the std-facing functions is the additive block of Chapter 23.

# 13. PRACTICAL TRACE EXAMPLES

## 13.1 Pathological Stress Test: Pattern `"a+a+b"` on Input `"aaaaab"`
- **Input**: `"aaaaab"` (five `'a'`s followed by one `'b'`).
- **Conventional Backtracking Engine Trace**:
  - $s_0$ (`a+`) greedily consumes all 5 `'a'`s.
  - $s_1$ (`a+`) finds no `'a'`s remaining $\implies$ Fails.
  - Backtracks $s_0$ to 4 `'a'`s. $s_1$ consumes 1 `'a'`. $s_2$ (`b`) consumes `'b'`. Total steps: 12 sequential pointer movements and state stack pops.
- **Registrar Engine Execution**:
  - State $s_0$ matches $n = 5$ `'a'`s. Since `is_div = true`, it creates $k = 4$ parallel branches immediately:
    - $\text{Fork}_0$: $5$ `'a'`s ($0$ left out)
    - $\text{Fork}_1$: $4$ `'a'`s ($1$ left out)
    - $\text{Fork}_2$: $3$ `'a'`s ($2$ left out)
    - $\text{Fork}_3$: $2$ `'a'`s ($3$ left out)
  - Evaluated in parallel via SIME vector register lanes:
    - $\text{Fork}_0$ fails at $s_1$ (`a+` requires at least 1 `'a'`).
    - $\text{Fork}_1$ satisfies $s_1$ (consumes the 1 left out `'a'`), then $s_2$ consumes `'b'` $\implies$ **Reaches Acceptance**.
  - **Result**: Match resolved in **1 parallel clock step**! Zero backtracking.

## 13.2 Pipelining & Recurrent Memory Trace: Streaming Log Timestamp Parser
- **Pattern**: `"\d{4}-\d{2}-\d{2}T\w+"`
- **Stream**: 100,000 log entries, all starting with `"2026-11-11T"`.
- **Execution Trace**:
  - Entry 1 hits state $s_0$ (`\d{4}`): Computes hash of `"2026"`, validates, and stores into memo cache (`recmemdep = 128`, `comemsz = 4096`).
  - Entry 1 moves to $s_1$ (`-`); $s_0$ immediately ingests Entry 2's `"2026"` (Pipelined concurrency).
  - Entry 2 at $s_0$: Hash lookup hits in $O(1)$! Bypasses character verification, advancing Entry 2 to $s_1$ instantly.
  - Overall throughput reaches memory bus bandwidth limit (~40 GB/s) with 100% stage saturation.


---

# 14. HYPER-ASYNC STREAMING REGEX PARSING, MINIMAL SYNC GATES, RING-0 `__pipeline__` & RECURSION FALLBACK

The Vetra Regex Parser Engine ([`regex-parser-engine.md`](regex-parser-engine.md)) compiles and matches regular expressions using a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (only the atomic Ring-0 `__pipeline__` slot commit; DFA compilation, `is_div` validation and the ReDoS PikeVM linear-time fallback are ordinary computations, not gates), while **everything else**—streaming NFA/DFA match evaluation, SIMD chunk scanning, `$spec_predict` token staging, and `$rate_limiter` pacing—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 14.1 Non-Blocking Asynchronous Streaming Regex Execution
- **Non-Blocking Match Streaming**: Text inputs stream asynchronously through NFA/DFA match graphs, yielding match offsets and captures as asynchronous stream iterators without blocking the caller.
- **Immediate Async Future Handles**: Regex queries over multi-gigabyte logs return asynchronous match handles instantly while execution proceeds across SIMD vector lanes.

## 14.2 Ring-0 `__pipeline__` Regex Scan Waitlist Coordination
- Under massive concurrent text scanning requests or web crawling surges, pending pattern scans are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` operates within the Ring-0 supervisor boundary, strictly separated from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as prerequisite buffer chunks are ingested.

## 14.3 Asynchronous Multi-Step Lookahead Token Staging (`$spec_predict`)
- Anticipates character stream patterns $K$ steps in advance:
  - **DFA State Pre-Arming**: Pre-computes transitions for the next $K$ character classes into L1 cache tables.
  - **Memory Pre-Staging in Free `$vmem`**: Streams upcoming text chunks from storage into verified-free physical RAM slabs.
  - **Zero-Loss Near-Miss Locality Retention**: If a character mismatch occurs on an alternate branch, the pre-loaded DFA transition states and pre-fetched text chunks are immediately reused by subsequent alternation branches with zero cache eviction overhead.

## 14.4 Autonomous Regex Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter monitors CPU utilization and string buffer backpressure.
- It dynamically meters regex match thread allocations using non-blocking token buckets, avoiding CPU starvation of background system tasks.

## 14.5 Catastrophic ReDoS Interception & Synchronous Linear-Time Fallback
- If a pathological pattern with catastrophic backtracking or recursion explosion is encountered:
  1. The Regex Engine intercepts the exponential step count before stack overflow occurs.
  2. Degrades execution to a **deterministic synchronous linear-time fallback mode**: transitions from NFA backtracking to a strict PikeVM DFA simulation in lock-step.
  3. Guarantees $O(N \cdot M)$ worst-case execution time, extracts matches safely, and prevents thread hangs.

## 14.6 Formal Asynchronous Regex State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Regex State Machine Phase (E4001 compliance)
$struct: $state_aregex_idle {
    $field: timestamp: u64
}

$struct: $state_aregex_waitlisted {
    $field: scan_job_id: u64,
    $field: priority_tier: u8,
    $field: waitlist_depth: u32
}

$struct: $state_aregex_lookahead_prearmed {
    $field: scan_job_id: u64,
    $field: dfa_cached_states: u32
}

$struct: $state_aregex_rate_throttled {
    $field: cpu_load_pct: f32,
    $field: throttle_tokens: u32
}

$struct: $state_aregex_async_matching {
    $field: scan_job_id: u64,
    $field: stream_offset: u64
}

$struct: $state_aregex_near_miss_reused {
    $field: scan_job_id: u64,
    $field: reused_dfa_transitions: u32
}

$struct: $state_aregex_catastrophic_redos_fault {
    $field: scan_job_id: u64,
    $field: backtrack_count: u64
}

$struct: $state_aregex_sync_pikevm_fallback {
    $field: scan_job_id: u64,
    $field: lock_step_active: bool
}

$stmac: AsyncRegexEngineFSM {
    $states: [
        $state_aregex_idle,
        $state_aregex_waitlisted,
        $state_aregex_lookahead_prearmed,
        $state_aregex_rate_throttled,
        $state_aregex_async_matching,
        $state_aregex_near_miss_reused,
        $state_aregex_catastrophic_redos_fault,
        $state_aregex_sync_pikevm_fallback
    ]

    $transition: ($state_aregex_idle -> $state_aregex_waitlisted) on "scan_surge"
    $transition: ($state_aregex_waitlisted -> $state_aregex_lookahead_prearmed) on "lookahead_prearm"
    $transition: ($state_aregex_lookahead_prearmed -> $state_aregex_rate_throttled) on "cpu_pressure_detected"
    $transition: ($state_aregex_lookahead_prearmed -> $state_aregex_async_matching) on "tokens_available"
    $transition: ($state_aregex_rate_throttled -> $state_aregex_async_matching) on "tokens_replenished"
    $transition: ($state_aregex_async_matching -> $state_aregex_near_miss_reused) on "alternation_diverged"
    $transition: ($state_aregex_near_miss_reused -> $state_aregex_async_matching) on "adjacent_state_reused"
    $transition: ($state_aregex_async_matching -> $state_aregex_catastrophic_redos_fault) on "backtrack_threshold_tripped"
    $transition: ($state_aregex_catastrophic_redos_fault -> $state_aregex_sync_pikevm_fallback) on "engage_sync_pikevm"
    $transition: ($state_aregex_sync_pikevm_fallback -> $state_aregex_idle) on "linear_match_completed"
}
```

## 14.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **D-FSA Compile & Immutable Publication** | **`ASYNC` compute + pure-local atomic publish (not a gate)** | Compilation is an ordinary `O(M)` computation (`regex_compile` returns `$handle[...]`); the finished, immutable table is published with one atomic release store, so worker lanes either see no table or a complete one. No `SYNC-GATE` is needed because nothing is shared before publication. |
| **Ring-0 `__pipeline__` Slot Commit** | **Minimal Internal Sync Gate** | Commits the PB-FCFE scan waitlist slot (`cmpxchg16b`/`ldaxp`+`stlxp`/`casp`), `O(1)`, non-allocating. |
| **ReDoS Interception & PikeVM Lock-Step Fallback** | pure-local deterministic mode (not a gate) | On `backtrack_threshold_tripped` the backtracking lanes are frozen and the same routine runs the PikeVM simulation in lock-step; bounded by `O(N * M)`, may be long, hence it must remain preemptible at chunk boundaries (`$yield`) and is never executed inside a gate. |
| **Streaming Match Evaluation & SIMD Scanning** | **Hyper-Async (`$async`, `$handle[T]`)** | Chunked log scanning, divergent fork wavefronts, and recurrent-memory (`recmemdep`) captures stream non-blockingly via `$handle[MatchStream]`. |
| **Chunk Ingestion & Lookahead Pre-Arming** | **Interrupt-Driven (`$intr`, `$intr_cycle`)** | `$vmem`/NVMe chunk completions fire `$intr` DFA continuation callbacks; `$intr_cycle` drives `$spec_predict` L1 transition pre-arming and `$rate_limiter` pacing. |

```vetra
# Hyper-Async Regex Engine: handlers reach the runtime through typed handles, never engine dunders
$intr:"on_chunk_ready"(uint64 scan_job_id, uint32 chunk_idx) -> $void {
    $std::regex::runtime().dispatch_simd_dfa_chunk(scan_job_id, chunk_idx);
}

$intr_cycle:"regex_rate_and_prearm_tick"(uint64 tick_ns) -> $void {
    $std::regex::runtime().prearm_next_dfa_classes(tick_ns);
}

$async $fn:"scan_stream_async"(str pattern, $ref ByteStream input) -> Result[$handle[MatchStream], RegexError] {
    # Compilation is ordinary async compute; the table is published atomically when complete
    $own CompiledRegex dfa <- await regex_compile(pattern, RegexFlags::DEFAULT, RegexLimits::default())?;
    # Hyper-Async: stream matches non-blockingly across SIMD worker lanes
    $handle[MatchStream] matches <- dfa.match_stream_async(input);
    $ret Ok(matches);
}
```

**Failure & Stability Invariants**:
1. Worker lanes never observe a partially constructed D-FSA transition table because the immutable table is published with a single atomic release store after construction completes.
2. When `backtrack_threshold_tripped` fires, the lock-step PikeVM fallback bounds worst-case execution to $O(N \cdot M)$ without stack overflow.

---

# 15. REFERENCE SUPPLEMENT: REGEX API CONTRACTS, SYNTAX PARITY, EDGE CASES & BENCHMARK GUIDANCE

> The authoritative API reference is Chapter 18 (`ENG-API-SIG`); this chapter keeps the cross-language parity matrix and the edge-case catalogue.

## 15.1 Cross-Language Regex Engine Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`RegexEngine`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Standard regex | POSIX `regcomp`/`regexec` | `std::regex` (ECMAScript) | `re` / `regex` | `regex` crate (DFA/PikeVM) | `java.util.regex.Pattern` | Registrar D-FSA + PikeVM fallback |
| ReDoS immunity | NFA/DFA (varies) | backtracking (vulnerable) | backtracking (vulnerable) | linear-time `O(N*M)` | backtracking (vulnerable) | `O(N*M)` guaranteed via PikeVM fallback + SIME fork |
| SIMD / vector scan | PCRE2 JIT / Hyperscan | Hyperscan / RE2 | none | `regex-automata` + `memchr` | none | SIME / AVX-512 / SVE2 wavefront + `$einsum` parser |
| Streaming / chunked | Hyperscan stream | RE2 / Hyperscan | `re.finditer` (buffer) | `regex-automata` Stream | `Scanner` | Zero-wait async stream iterator + Ring-0 `__pipeline__` |
| Capture groups | `regmatch_t` | `std::smatch` | `Match.group()` | `Captures` | `Matcher.group()` | Zero-copy `MatchSpan` / `CaptureSet` borrowing input |
| Unicode properties | PCRE2 UCP | Boost.Regex | `regex` `\p{L}` | `unicode-case` / `\p{L}` | `\p{IsAlphabetic}` | Full UTF-8 + Unicode UCD category tables (`\p{...}`) |

## 15.2 API Reference
See Chapter 18 for `regex_compile`, `regex_is_match`, `regex_find`, `regex_captures`, `regex_find_stream` and the remaining entry points with execution classes, complexity, thread-safety and ownership.

## 15.3 Error Codes, Edge Cases & Required Behavior

1. **Invalid syntax (`ERR_RGX_PATTERN_SYNTAX`, std alias `ERR_RE_001` `PATTERN_SYNTAX_ERROR`)**: Unclosed `(`, `[`, invalid quantifier `{5,2}`, or dangling `\`, returns exact byte offset and diagnostic snippet at compile time (for `$const` patterns) or `Err` at runtime.
2. **Empty pattern `""` or empty match**: Matches at index `0` (`[0, 0)`); `find_all` / `find_stream` MUST advance by at least 1 UTF-8 codepoint after a zero-width match to avoid infinite loops.
3. **Catastrophic backtracking (`a+a+b`)**: Divergent greedy forks resolve in SIME parallel lanes; if divergence exceeds threshold, `AsyncRegexEngineFSM` engages `$state_aregex_sync_pikevm_fallback` (`O(N*M)` guaranteed).
4. **Invalid UTF-8 in byte mode vs. text mode**: Text mode (`$str`) validates UTF-8 boundaries and never splits multi-byte codepoints; `RegexFlags::BYTES` allows arbitrary binary scanning.
5. **Pattern size / DFA state explosion**: Caps compiled DFA cache at `comemsz`; excess states evict LRU cleanly without OOM.

## 15.4 Pure-Vetra Worked Example: Streaming Log Timestamp Extractor

```vetra
$struct: $state_scan_ready {
    $var: uint64 bytes_scanned;
}

$struct: $state_scan_matched {
    $var: uint64 match_start;
    $var: uint64 match_end;
}

$stmac: ($name <- "log_scan_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_scan_ready;
    $transition: ($from <- &$state_scan_ready, $to <- &$state_scan_matched, $guard <- (found == true)) {
        $current_state <- &$state_scan_matched;
    }
    $transition: ($from <- &$state_scan_matched, $to <- &$state_scan_ready, $guard <- (next_chunk == true)) {
        $current_state <- &$state_scan_ready;
    }
}

$fn:"extract_iso_timestamps"($ref str log_chunk) -> Result[uint64, RegexError] {
    $own CompiledRegex re <- await regex_compile("\\d{4}-\\d{2}-\\d{2}T\\w+", RegexFlags::DEFAULT, RegexLimits::default())?;
    Option[MatchSpan] hit = regex_find(&re, log_chunk);
    match (hit) {
        case Some(span): $ret Ok(span.end - span.start);
        case None: $ret Ok(0);
    }
}
```

## 15.5 Performance, Platform & Test Guidance

- **Performance notes**: Compile patterns once and share `&CompiledRegex` across worker threads; tune `recmemdep` / `comemsz` for repetitive log prefixes; use `regex_is_match` instead of `regex_captures` when capture offsets are not needed.
- **Platform notes**: x86-64 lowers character-class prefilters to AVX2/AVX-512 `VPCMPESTRI`/`VPTESTMB`; ARM64 uses NEON/SVE2 `CMEQ`/`MATCH`; fallback scalar PikeVM runs identically on all targets.
- **Test & benchmark guidance**: Include ReDoS pathological inputs (`(a+)+$`, `a?^30 a^30`) in `$test` suites with strict `< 1 ms` timeouts; benchmark GB/s throughput with `$bench`; fuzz pattern compiler with `$fuzz`.

## 15.6 Cross-Links
[`compilation-engine.md`](compilation-engine.md) · [`network-engine.md`](network-engine.md) · [`../conventions/strings-and-encoding.md`](../conventions/strings-and-encoding.md) · [`../conventions/state-machines.md`](../conventions/state-machines.md)

---

# 16. MATCH SEMANTICS, SYNTAX COVERAGE & FEATURE MATRIX

## 16.1 Match Semantics (Leftmost-First, Priority-Ordered Forks)

The engine implements **leftmost-first** semantics (Perl, PCRE2, Python `re`, Java, Rust `regex`, RE2 default): among all matches that start at the leftmost possible position, the reported one is the match the equivalent backtracking engine would find first. `RegexFlags::LEFTMOST_LONGEST` selects POSIX leftmost-longest instead (`regcomp`/`regexec`, RE2 `longest_match`).

- **Priority order**: every fork carries a priority vector. At a divergent state `s_j` with a greedy quantifier, `Fork_0` (consumes the most tokens) has the highest priority and `Fork_{k-1}` the lowest; for a lazy quantifier (`*?`, `+?`, `??`, `{n,m}?`) the order is reversed. Alternation `a|b` orders `a` before `b`. Nested divergent states concatenate their indices lexicographically.
- **Winner rule**: the winning fork is the **highest-priority fork that reaches `$state_accept`**. For a single greedy quantifier this coincides with the formula of Section 9 (`argmax matched_count`), and the early-termination pruning rule (`Fork_0` accepts => cancel all lower forks) is exactly "the highest-priority fork accepted". With lazy quantifiers or nested alternations the generalised rule above applies; it is what the PikeVM fallback computes by thread-list order, so both engines return identical captures.
- **Capture semantics**: captures record the last iteration of a repeated group (`(a|b)+` on `"ab"` captures `"b"`), unmatched groups are `None`, offsets are UTF-8 byte offsets on code point boundaries.
- **Empty matches**: `find_iter` advances by one scalar value after an empty match; an empty match immediately after a non-empty match at the same position is skipped (Rust `regex` / RE2 behaviour). Python 3.7+ `re.finditer` and Java `Matcher.find` do the opposite and *report* an empty match adjacent to the previous non-empty match (`re.sub("x*", "-", "abxd")` -> `"-a-b--d-"`); the Vetra engine follows the Rust rule, so a migration from Python/Java must account for this difference (see the cross-language table).

## 16.2 Supported Syntax

| Construct | Syntax | Linear-time engine (default) | Bounded-backtrack mode (`RegexFlags::BACKTRACK_BOUNDED`) | Notes / upstream parity |
| :--- | :--- | :---: | :---: | :--- |
| Literals, escapes | `a`, `\n \t \r \f \v \a \0`, `\xHH`, `\x{H..}`, `\U{H..}` | yes | yes | `\U{}` follows the Vetra scalar escape; C/PCRE `\x{}` accepted |
| Character classes | `[a-z]`, `[^..]`, `[[:alpha:]]`, class intersection `[a-z&&[^aeiou]]`, subtraction | yes | yes | POSIX classes as in `regcomp`; `&&` as in Java/Rust |
| Perl classes | `\d \D \w \W \s \S \h \R \N` | yes (Unicode-aware unless `ASCII_ONLY`) | yes | `\R` = any line break sequence |
| Unicode properties | `\p{L}`, `\p{Greek}`, `\p{Script=Latin}`, `\p{Nd}`, `\P{..}` | yes | yes | tables from `$std::strings` UCD |
| Anchors | `^ $ \A \z \Z \b \B \G` | yes (`\G` search-start only) | yes | `\b` is Unicode word boundary by default |
| Quantifiers greedy | `* + ? {n} {n,} {n,m}` | yes | yes | counted repetition compiled by state expansion, capped by `10_000` states (`ERR_RGX_SIZE_LIMIT`, std alias `ERR_RE_007`) |
| Quantifiers lazy | `*? +? ?? {n,m}?` | yes | yes | reverses fork priority (Section 16.1) |
| Quantifiers possessive / atomic groups | `*+ ++ ?+`, `(?>...)` | no (`ERR_RGX_UNSUPPORTED_FEATURE`) | yes | not regular in the leftmost-first capture model; RE2/Rust reject too |
| Groups | `(..)`, `(?:..)`, `(?P<n>..)`, `(?<n>..)`, `(?'n'..)` | yes | yes | all three named-group spellings accepted |
| Inline flags | `(?i) (?m) (?s) (?x) (?U) (?u) (?-i) (?i:..)` | yes | yes | `x` = extended/verbose (whitespace and `#` comments ignored) |
| Alternation | `a\|b` | yes | yes | ordered (leftmost-first) |
| Backreferences | `\1`, `\k<name>`, `(?P=name)` | no (not regular) | yes | enabling it forfeits the `O(N*M)` guarantee; bounded by the step budget |
| Lookahead | `(?=..)`, `(?!..)` | no | yes | RE2/Rust reject; DFA-incompatible with capture semantics |
| Lookbehind | `(?<=..)`, `(?<!..)` | no | yes (bounded length only) | unbounded -> `ERR_RGX_LOOKBEHIND_UNBOUNDED` |
| Conditionals / recursion / `\K` | `(?(1)a\|b)`, `(?R)`, `\K` | no | partial (`(?(1)..)` and `\K` yes; recursion no) | PCRE2 parity subset |
| Grapheme cluster | `\X` | yes (Unicode extended grapheme DFA) | yes | UAX #29 |
| Case folding | `(?i)` | simple case folding (1:1) | simple | full folding (`ß` <-> `ss`) is not applied; documented difference from ICU/Java `CANON_EQ` |
| Multi-pattern | `RegexSet` | yes (single pass, which patterns matched) | n/a | RE2::Set / Rust `RegexSet` / Hyperscan parity |

## 16.3 Upstream Engine Comparison

| Engine | Strategy | Backrefs | ReDoS-safe | SIMD | Vetra counterpart |
| :--- | :--- | :---: | :---: | :---: | :--- |
| PCRE2 (+JIT) | backtracking, JIT | yes | no (`match_limit`) | no | `BACKTRACK_BOUNDED` mode with step budget |
| RE2 | lazy DFA + NFA + one-pass | no | yes | no | default linear engine; `max_mem` = `dfa_size_limit` |
| Rust `regex` / `regex-automata` | literal prefilter + lazy DFA + PikeVM + bounded backtracker + one-pass | no | yes | `memchr`/Teddy | strategy ladder of Section 17.1 |
| Hyperscan / Vectorscan | multi-pattern NFA/DFA hybrid, Teddy, streaming | no | yes | AVX2/AVX-512/NEON | `RegexSet` + `MatchStream` + Teddy prefilter |
| Java `java.util.regex` | backtracking | yes | no | no | `BACKTRACK_BOUNDED` |
| Python `re` / `regex` | backtracking (`regex` adds fuzzy/recursion) | yes | no | no | `BACKTRACK_BOUNDED`; fuzzy matching not provided |
| C++ `std::regex` | backtracking (ECMAScript), also POSIX grammars | yes | no | no | ECMAScript escapes accepted; POSIX BRE/ERE via `RegexFlags::POSIX_BASIC`/`POSIX_EXTENDED` |
| POSIX `regcomp`/`regexec` | NFA/DFA, leftmost-longest | BRE only | varies | no | `LEFTMOST_LONGEST` + POSIX flags |
| ECMAScript (V8 Irregexp) | backtracking, experimental linear engine | yes | optional | no | same as Java row |
| Oniguruma / Ruby | backtracking, many encodings | yes | no | no | encodings outside UTF-8/bytes: Not provided |

# 17. MATCHING STRATEGY LADDER, PREFILTERS & MULTI-PATTERN SETS

## 17.1 Engine Selection

The compiler picks the cheapest correct engine per pattern and per haystack (decision is cached in `CompiledRegex`):

| Order | Engine | Chosen when | Per-byte cost | Memory |
| :--- | :--- | :--- | :--- | :--- |
| 1 | literal / `memmem` | pattern is one literal (or alternation of `<= 64` literals -> Teddy) | `~0.1`-`0.3 ns/B` (SIMD) | `O(L)` |
| 2 | prefilter + verify | a required literal (prefix, suffix or inner `memmem` anchor) exists; candidates verified by the engines below | skips non-candidate bytes | `O(L)` |
| 3 | one-pass DFA | pattern is unambiguous at every step (anchored) and captures are requested | `~1`-`2 ns/B` | `O(states * 256)` |
| 4 | lazy DFA (forward, then reverse for the start of the match) | no captures needed or only the overall span | `~1 ns/B` after warm-up | cache bounded by `dfa_size_limit` (default `2 MiB`), flushed when full; if it thrashes (`>= 1` flush per `10` bytes) fall through to 6 |
| 5 | bounded backtracker | `pattern_states * haystack_len <= 256 K` bits of visited set | fastest for tiny inputs with captures | visited bitset |
| 6 | PikeVM (lock-step NFA threads) | always correct fallback, captures, any size | `~20`-`60 ns/B` | `O(M)` threads |
| 7 | Divergent D-FSA (`SIME` wavefront / `MIME` grid) | pattern has `is_div` states and window `k >= 4` benefits from lanes (Sections 4-8) | lane-parallel | `k` fork records |
| 8 | backtracking (bounded) | only with `BACKTRACK_BOUNDED` and a feature the linear engines lack | exponential worst case, capped | step budget |

- **Prefilters**: required-literal extraction on the AST (prefix/suffix/inner literal sets up to `64` strings); single literal -> `memchr`/`memmem` (Two-Way with SIMD first-byte filter); `2`-`64` literals -> Teddy (`PSHUFB` nibble masks on x86-64 with SSSE3/AVX2, `TBL` on AArch64) with Aho-Corasick for larger sets. A prefilter whose candidate hit rate exceeds `1/16` bytes is disabled adaptively (`W_RGX_PREFILTER_USELESS`).
- **Reverse search**: leftmost-first start is found by running the reversed regex backwards from the end found by the forward DFA, so the lazy DFA never needs capture tracking.

## 17.2 `RegexSet` and Streaming

- `RegexSet::new(patterns)` compiles one combined automaton; `matches(text)` returns the set of pattern ids that matched (`$list[u32]`), `O(N)` independent of the number of patterns for the DFA path; `ERR_RGX_SET_TOO_LARGE` when the combined automaton exceeds `size_limit`.
- `MatchStream` consumes `Stream[uint8]` chunks; it keeps only the DFA state vector plus a boundary window of `persistancedepth` bytes (or the pattern's maximum match length when bounded), so memory is `O(window)` regardless of stream length. A match that spans a chunk boundary is emitted when it completes; matches are delivered in stream order through the `$rob` ordered reorder buffer.

# 18. API REFERENCE (`$std::regex` ENGINE SURFACE)

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); the regex engine surface is `$std::regex` ([`std-regex-library.md`](../std/core/std-regex-library.md)). User code never names a regex engine dunder.

```vetra
$enum: RegexFlags : u32 {
    DEFAULT = 0, IGNORE_CASE = 1, MULTILINE = 2, DOT_ALL = 4, EXTENDED = 8, UNGREEDY = 16,
    ASCII_ONLY = 32, BYTES = 64, LEFTMOST_LONGEST = 128, BACKTRACK_BOUNDED = 256,
    POSIX_BASIC = 512, POSIX_EXTENDED = 1024
}

$struct: RegexLimits {
    $field: size_limit: u64;            # compiled program bytes, default 10485760 (10 MiB)
    $field: dfa_size_limit: u64;        # lazy-DFA cache bytes, default 2097152 (2 MiB)
    $field: nest_limit: u32;            # parenthesis nesting, default 250
    $field: step_budget: u64;           # backtracking steps, default 10000000
    $field: max_set_patterns: u32;      # default 4096
}

$struct: MatchSpan { $field: start: u64; $field: end: u64; }            # [start, end) byte offsets

$fn:"regex_compile"(str pattern, RegexFlags flags, RegexLimits limits) -> $handle[Result[$own CompiledRegex, RegexError]];  # ASYNC (pure computation off the caller)
$fn:"regex_compile_const"(str pattern, RegexFlags flags) -> $own CompiledRegex;           # $comptime: compile error on syntax error
$fn:"regex_is_match"($ref CompiledRegex re, $ref str text) -> bool;                       # pure-local
$fn:"regex_find"($ref CompiledRegex re, $ref str text) -> Option[MatchSpan];              # pure-local
$fn:"regex_find_at"($ref CompiledRegex re, $ref str text, u64 start) -> Option[MatchSpan];
$fn:"regex_captures"($ref CompiledRegex re, $ref str text) -> Option[CaptureSet];
$fn:"regex_find_iter"($ref CompiledRegex re, $ref str text) -> $iter[MatchSpan];          # generator, $yld per match
$fn:"regex_replace"($ref CompiledRegex re, $ref str text, $ref str replacement, u32 limit) -> $own str;   # `$1`, `${name}` expansion
$fn:"regex_split"($ref CompiledRegex re, $ref str text, u32 limit) -> $list[$ref str];
$async $fn:"regex_find_stream"($ref CompiledRegex re, $ref Stream[uint8] chunks) -> Result[MatchStream, RegexError];
```

| API | Execution class | Complexity | Thread-safety | Ownership |
| :--- | :---: | :---: | :--- | :--- |
| `regex_compile` | `ASYNC` (compute); publication of the immutable program is one atomic release store, **not** a gate | `O(M)` parse + `O(M * counted)` expansion | result is `Send + Sync` | owns tables in `$tier2_dram` (hot rows in `$tier0_cache`) |
| `regex_compile_const` | compile time | `O(M)` | n/a | embedded in `.rodata` |
| `regex_is_match`/`find`/`captures` | pure-local | `O(N * M)` worst case, `O(N)` with DFA | lock-free concurrent reads, per-thread scratch | borrows `text`; no heap allocation on the hot path |
| `regex_find_stream` | `ASYNC` | `O(N)` streaming | async-safe | retains only the boundary window |
| `regex_replace`/`split` | pure-local | `O(N + out)` | thread-safe | allocates the result once, capacity estimated from match count |

- **Replacement syntax**: `$0`/`$1`/`${name}`, `$$` literal; an unknown group is `ERR_RE_004` (std-facade-only condition raised by `sub`/`expand`, no engine member). **Limits**: pattern length `<= size_limit`, nesting `<= nest_limit` (`ERR_RGX_NEST_LIMIT`), counted repetition `<= 1000` unless the expanded state count stays below `10_000`; exceeding `size_limit` is `ERR_RGX_SIZE_LIMIT`.
- **Thread-local scratch**: `Cache` objects (lazy-DFA state, PikeVM thread lists) are pooled per `CompiledRegex` and checked out lock-free; a `$worker_pool` of `N` workers holds at most `N` caches.

# 19. REGEX ENGINE ERROR REGISTRY (`RegexEngineError`)

User-visible std-level failures keep the `ERR_RE_001`-`ERR_RE_008` ids of [`std-regex-library.md`](../std/core/std-regex-library.md) §15.2 carried inside the std exception `RegexError` (`regex_err_kind` = that ordinal). Engine-only conditions use this enum (band `E9290..E9299` in the TOOLCHAIN block; registry row in error-handling §8.12). `RegexError.regex_err_kind` holds either an `ERR_RE_*` ordinal or a `RegexEngineError` code. **Prefix rule**: `ERR_RGX_*` is the real prefix of every engine enum member below; `ERR_RE_*` are retained only as *std-level aliases* (the alias table below gives the one-to-one mapping, and `from_engine` maps in both directions); `RegexError::from_engine(RegexEngineError) -> RegexError` builds the wrapper.

> **Registry**: `RegexEngineError` -> `E9290..E9299` has its row in §8.12 of the error registry (toolchain block).

```vetra
@error_band("E9290..E9299")
$enum: RegexEngineError : u16 {
    ERR_RGX_UNSUPPORTED_FEATURE,        # E9290: backref/lookaround/possessive/atomic in linear mode
    ERR_RGX_STEP_BUDGET_EXCEEDED,       # E9291: bounded backtracker hit step_budget
    ERR_RGX_NEST_LIMIT,                 # E9292
    ERR_RGX_SIZE_LIMIT,                 # E9293: compiled program exceeded size_limit
    ERR_RGX_PREFILTER_BUILD,            # E9294
    ERR_RGX_STREAM_WINDOW_OVERFLOW,     # E9295
    ERR_RGX_SET_TOO_LARGE,              # E9296
    ERR_RGX_LOOKBEHIND_UNBOUNDED,       # E9297
    ERR_RGX_CANCELLED,                  # E9298
    ERR_RGX_PATTERN_SYNTAX              # E9299: parser rejected the pattern (byte offset + snippet); std alias ERR_RE_001
}
```

| Std id (`std-regex-library.md`) | Engine counterpart | Mapping |
| :--- | :--- | :--- |
| `ERR_RE_001` `PATTERN_SYNTAX_ERROR` | `ERR_RGX_PATTERN_SYNTAX` (E9299) | exact byte offset + snippet |
| `ERR_RE_003` `DFA_STATE_LIMIT_EXCEEDED` | lazy-DFA cache | engine falls back to PikeVM first; error only if `size_limit` is also exceeded (`ERR_RGX_SIZE_LIMIT`) |
| `ERR_RE_005` `BACKREF_DEPTH_EXCEEDED` | bounded backtracker | `ERR_RGX_STEP_BUDGET_EXCEEDED` is reported instead when the budget, not the depth, triggers |
| `ERR_RE_006` `INVALID_UTF8_INPUT` | text-mode scan | byte mode (`BYTES`) never raises it |
| `ERR_RE_007` `QUANTIFIER_OVERFLOW` | `ERR_RGX_SIZE_LIMIT` (E9293) | `{n,m}` above `10_000` states |
| `ERR_RE_002` `CONFLICTING_FLAGS`, `ERR_RE_004` `INVALID_CAPTURE_GROUP`, `ERR_RE_008` `GREP_FILE_OR_MMAP_ERROR` | none (std facade only) | raised by `RegexBuilder`, `sub`, and `GrepEngine`; never produced by the matching engines |

# 20. DIVERGENT-ENGINE CONTRACTS AND ALGORITHMIC NOTES

- **Lane count `k`**: `k = min(n - min + 1, MAX_PARALLEL_LANES)`; `MAX_PARALLEL_LANES = 64` (one 512-bit register of 8-bit lane masks, or two `u32x16` registers), `32`/`64` per warp/wavefront on GPU, `16` on 128-bit NEON/SSE targets.
- **Complexity**: pure divergent wavefront costs `O(N * ceil(k / lanes))` per divergent state; tail fallback tiers cost `O((n/k) * |tail|)` worst case and total `O(N * M)` thanks to the PikeVM bound. Recurrent memoisation reduces repeated-prefix inputs to `O(1)` per hit (hit rate `h` gives expected cost `(1 - h) * miss_cost + h * hash_cost`).
- **Memoisation safety**: the `memo_cache` stores only *context-free* verified sub-matches (state id + fingerprint of the consumed tokens); entries are invalidated whenever a pattern with backreferences or lookaround is involved, and never cross a `CompiledRegex` boundary. The 64-bit fingerprint is non-cryptographic (xxHash/MetroHash) and a hit is re-verified on a 1/1024 sample in debug builds; adversarial collision resistance is obtained by seeding with a per-process key (`RegexLimits` seed from the CSPRNG) so crafted inputs cannot force collisions.
- **Determinism**: results are independent of lane count, chunking and thread count (the tests below enforce this); only timing differs.
- **Memory tiers**: transition tables of hot rows live in `$tier0_cache`, the remainder in `$tier2_dram`; patterns over `dfa_size_limit` never place tables on `$tier1_vram` (GPU scans use a compacted byte-class table of `<= 64 KiB` in shared memory).
- **Cancellation**: `MatchStream`/`regex_find_iter` check the `CancelToken` at chunk boundaries; `ERR_RGX_CANCELLED`.

# 21. WORKED EXAMPLES

## 21.1 Priority-Correct Lazy Quantifier

```vetra
$fn:"extract_tag_body"($ref str html) -> Option[$ref str] {
    # Lazy quantifier: Fork priorities are reversed, so the shortest body wins (leftmost-first)
    $own CompiledRegex re <- regex_compile_const("<b>(.*?)</b>", RegexFlags::DOT_ALL);
    Option[CaptureSet] caps = regex_captures(&re, html);
    match (caps) {
        case Some(c): $ret c.get(1);
        case None: $ret None;
    }
}
```

## 21.2 `RegexSet` Router and Async Log Stream

```vetra
$async $fn:"classify_lines"($ref Stream[uint8] log) -> Result[u64, RegexError] {
    $var: RegexSet set <- RegexSet::new(["ERROR\\b", "WARN\\b", "\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}"])?;
    $var: u64 hits <- 0u64;
    $var: MatchStream ms <- await regex_find_stream(&set.as_regex(), log)?;
    while (true) {
        Option[MatchSpan] m = await ms.next();
        match (m) {
            case Some(span): hits <- hits + 1u64;
            case None: $ret Ok(hits);
        }
    }
}
```

## 21.3 Safe Handling of Untrusted Patterns

```vetra
$fn:"compile_untrusted"(str pattern) -> $handle[Result[$own CompiledRegex, RegexError]] {
    # Linear engine only (no BACKTRACK_BOUNDED), tight limits: worst case O(N*M) with M <= 64 KiB
    $var: RegexLimits lim <- RegexLimits {
        size_limit: 65536u64, dfa_size_limit: 262144u64, nest_limit: 32u32,
        step_budget: 0u64, max_set_patterns: 1u32
    };
    $ret regex_compile(pattern, RegexFlags::DEFAULT, lim);
}
```

# 22. TESTS & BENCHMARKS

```vetra
$test: "rgx_aab_pathological_linear" {
    $own CompiledRegex re <- regex_compile_const("(a+)+b", RegexFlags::DEFAULT);
    $var: str hay <- "a".repeat(100000) + "c";
    $var: Instant t0 <- Instant::now();
    assert(!regex_is_match(&re, &hay));
    assert(t0.elapsed() < Duration::from_millis(5));
}

$test: "rgx_leftmost_first_equals_pikevm" {
    # Differential test: divergent D-FSA vs PikeVM must return identical spans and captures
    for (case in corpus("rgx_cases")) {
        $own CompiledRegex re <- await regex_compile(case.pat, case.flags, RegexLimits::default()).unwrap();
        assert_eq(find_divergent(&re, &case.text), find_pikevm(&re, &case.text));
    }
}

$test: "rgx_lazy_vs_greedy_priority" {
    $own CompiledRegex g <- regex_compile_const("a+(a*)", RegexFlags::DEFAULT);
    $own CompiledRegex l <- regex_compile_const("a+?(a*)", RegexFlags::DEFAULT);
    assert_eq(regex_captures(&g, "aaaa").unwrap().get(1), Some(""));      # a+ is greedy: takes all four, (a*) is empty
    assert_eq(regex_captures(&l, "aaaa").unwrap().get(1), Some("aaa"));   # a+? takes 1 'a', (a*) takes the rest
    assert_eq(regex_find(&g, "aaaa"), Some(MatchSpan { start: 0u64, end: 4u64 }));
}

$test: "rgx_empty_match_advances" {
    $own CompiledRegex re <- regex_compile_const("x*", RegexFlags::DEFAULT);
    assert_eq(regex_find_iter(&re, "aa").count(), 3u64);                  # positions 0, 1, 2
}

$test: "rgx_chunk_boundary_match_streamed" {
    # a match split across two chunks is emitted exactly once, in order
    assert_eq(stream_matches("\\d{6}", ["12", "34", "56"]), [MatchSpan { start: 0u64, end: 6u64 }]);
}

$test: "rgx_backref_requires_bounded_mode" {
    assert_eq(await regex_compile("(a)\\1", RegexFlags::DEFAULT, RegexLimits::default()),
              Err(RegexError::from_engine(RegexEngineError::ERR_RGX_UNSUPPORTED_FEATURE)));
}

$bench: "rgx_literal_alternation_teddy_1gib"(iterations: 5, warmup: 1)  { /? GB/s on 16 literals, target >= 8 GB/s on AVX2 ?/ }
$bench: "rgx_lazy_dfa_logline_1gib"(iterations: 5, warmup: 1)           { /? GB/s, target >= 1 GB/s per core ?/ }
$bench: "rgx_pikevm_captures_1mib"(iterations: 20, warmup: 3)           { /? MB/s with 8 captures ?/ }
$bench: "rgx_divergent_simd_vs_pikevm"(iterations: 20, warmup: 3)       { /? speed-up for a+a+b on 1 MiB runs ?/ }
```

- **Fuzzing**: `$fuzz` the parser with grammar-aware mutation, and differential-fuzz the divergent engine against PikeVM and (for the common subset) against RE2 and Rust `regex` reference outputs recorded as golden files; assert no panic, no allocation beyond limits, identical spans.
- **Coverage**: every `$state_regex_*` transition of `regex_automaton_fsm` and every `AsyncRegexEngineFSM` edge, including `backtrack_threshold_tripped`.

# 23. COMPLETE `$export` (ADDITIVE BLOCK FOR CHAPTERS 16-22)

```vetra
$export: {
    $enum: { RegexFlags, RegexEngineError };
    $struct: { RegexLimits, MatchSpan };
    $fn: {
        regex_compile, regex_compile_const, regex_is_match, regex_find, regex_find_at,
        regex_captures, regex_find_iter, regex_replace, regex_split, regex_find_stream
    };
}
```
