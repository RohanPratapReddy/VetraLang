# DIVERGENT GREEDY PARALLEL, PIPELINED & RECURRENT-CACHED REGEX ENGINE SPECIFICATION

- **NOTE**: This specification defines the architecture, compilation pipelines, formal automata models, SIME/MIME parallelization engines, concurrent pipelining, recurrent state memorization, and tail-subgraph fallback mechanisms for the native **Regex Parser & Execution Engine**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (rule book)**: the normative rules of the pattern language, match semantics, limits, pipeline invariants, state machines and hyper-async behaviour of this engine are in [`../others/regex-rules.md`](../others/regex-rules.md) (rule ids `RGX-<AREA>-<nn>`, chapter 24 below maps them to the chapters of this document). Where this document and the rule book disagree the rule book governs (RGX-GEN-02).

---

# 1. ARCHITECTURAL MOTIVATION & THEORETICAL FOUNDATIONS

## 1.1 The Fundamental Bottlenecks in Conventional Regex Engines
Regular expression engines in modern runtime systems generally fall into two categories, both suffering from severe theoretical and operational compromises:
1. **RecurrentMemorying NFAs (Perl, PCRE, Python `re`, JavaScript V8, Java `java.util.regex`)**:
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
3. **Concurrent Automaton Pipelining**: RecurrentMemorying-free execution allows preceding states ($s_0 \dots s_{j-1}$) to immediately ingest subsequent match targets like a CPU instruction pipeline, achieving 100% continuous stage utilization.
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

## 3.1 D-FSA Node Struct Definition (counting divergent state)

> **Round 3 (owner redesign)**: the node struct below is the state of the **counting divergent automaton** (CDA, chapter 26): one state per AST node, one divergent state per repetition, `catch_counter` mandatory in every divergent state (E4001 when absent). `recmemdep`, `comemsz`, `persistancedepth`, `fallback_secondary_fsa` and the memo fields are kept for the memo cache of RGX-DIV-14 and as documented aliases; `persistancedepth` and the tail FSA pointer are no-ops (RGX-DIV-10, RGX-DIV-11).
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
    u32 max_quantifier;             # Maximum allowed token repetitions (0xFFFFFFFF = unbounded sentinel; largest finite bound 0xFFFFFFFE)
    u32 catch_counter;              # MANDATORY in every divergent state (is_div = true): completed matches of the body; never above max_quantifier,
                                    # saturates at min_quantifier when unbounded (regex-rules.md RGX-CNT-02..04); 0 in non-divergent states
    u32 k_static;                   # static fork width of this state in fork groups (RGX-CDA-09)
    u8  fork_form;                  # 0 interval, 1 bit set, 2 list (RGX-CDA-10)
    u32 fork_base;                  # index of this state's slice of the volatile recurrent memory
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

> **Superseded in part by the CDA (chapter 26).** The fork windows of `MAX_PARALLEL_LANES = 64` counts described here are replaced by the single-pass lock-step fork groups of RGX-CDA-14/15 (alias table: regex-rules.md 7.15.7). The priority, arbitration and determinism material of this chapter stays valid.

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

> **Retired by the CDA (chapter 26).** Tiers re-scan the input and can be quadratic; the tail-subgraph instances and `persistancedepth` of this chapter are replaced by the fork groups of the volatile recurrent memory (RGX-CDA-15, RGX-DIV-10, RGX-DIV-11). The text below is kept as the description of the replaced scheme and of its terminology.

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

## 6.1 RecurrentMemorying-Free Pipelining Principle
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
    $own CompiledRegex re <- ($await regex_compile("id-(?:" + alts + ")", RegexFlags::None, RegexLimits::default())).unwrap();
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
| `a\|aa` | alternation order, not length | alt 0 | `[0,1)` (leftmost-first; with `LeftmostLongest` -> `[0,2)`) |

```vetra
$test: "arbitration_follows_priority_not_length" {
    $own CompiledRegex first <- regex_compile_const("a|aa", RegexFlags::None);
    $own CompiledRegex longest <- regex_compile_const("a|aa", RegexFlags::LeftmostLongest);
    $own CompiledRegex lazy <- regex_compile_const("a+?", RegexFlags::None);
    assert_eq(regex_find(&first, "aa"), Some(MatchSpan { start: 0u64, end: 1u64 }));
    assert_eq(regex_find(&longest, "aa"), Some(MatchSpan { start: 0u64, end: 2u64 }));
    assert_eq(regex_find(&lazy, "aaa"), Some(MatchSpan { start: 0u64, end: 1u64 }));
}

$bench: "arbitration_cas_cost" {
    $measure: ["cas_per_match", "cancelled_forks", "ns_per_match"];
    $own CompiledRegex re <- regex_compile_const("(?:[a-z]+|[a-z]+[0-9])+!", RegexFlags::None);
    $iter: regex_find(&re, "abc123 abc456 abc789!");
}
```

Upstream parity: RE2/Rust `regex` implement leftmost-first by thread priority in the PikeVM (thread list order) rather than by CAS; PCRE2/Java/Python get it for free from backtracking order; POSIX leftmost-longest (RE2 `longest_match`, Rust `regex-automata` `MatchKind::All` + overlap) corresponds to `LeftmostLongest`.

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

# Added by regex-rules.md RGX-FSM-10: compile failure had no state
$struct: $state_regex_compile_failed {
    $id: 10;
    $name: "COMPILE_FAILED";
    $desc: "Compile aborted by a RegexError; no program published";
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

    # Compile failures (regex-rules.md T02, T04): syntax, semantic, gating, limits
    $transition: ($from <- &$state_regex_uncompiled, $to <- &$state_regex_compile_failed, $guard <- (compile_error == true)) {
        $current_state <- &$state_regex_compile_failed;
    }
    $transition: ($from <- &$state_regex_ast_built, $to <- &$state_regex_compile_failed, $guard <- (compile_error == true)) {
        $current_state <- &$state_regex_compile_failed;
    }

    $transition: ($from <- &$state_regex_fsa_constructed, $to <- &$state_regex_pipelined_stage, $guard <- (stream_ingested == true)) {
        $current_state <- &$state_regex_pipelined_stage;
    }

    $transition: ($from <- &$state_regex_pipelined_stage, $to <- &$state_regex_memo_checked, $guard <- (memo_active == true)) {
        $current_state <- &$state_regex_memo_checked;
    }

    # Memo disabled (recmemdep == 0): go straight to forking (regex-rules.md T07)
    $transition: ($from <- &$state_regex_pipelined_stage, $to <- &$state_regex_div_forked, $guard <- (memo_active == false)) {
        $current_state <- &$state_regex_div_forked;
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

    # Primary forks exhausted and further tiers remain -> activate tail-subgraph fallback
    $transition: ($from <- &$state_regex_parallel_dispatched, $to <- &$state_regex_tail_subgraph_fallback, $guard <- (primary_window_failed == true && tiers_remaining == true)) {
        $current_state <- &$state_regex_tail_subgraph_fallback;
    }

    $transition: ($from <- &$state_regex_tail_subgraph_fallback, $to <- &$state_regex_parallel_dispatched, $guard <- (sub_fsa_spawned == true)) {
        $current_state <- &$state_regex_parallel_dispatched;
    }

    $transition: ($from <- &$state_regex_parallel_dispatched, $to <- &$state_regex_arbitrated_accept, $guard <- (accept_state_reached == true)) {
        $current_state <- &$state_regex_arbitrated_accept;
    }

    # all_branches_failed = primary_window_failed && !tiers_remaining && no live fork (regex-rules.md RGX-FSM-08)
    $transition: ($from <- &$state_regex_parallel_dispatched, $to <- &$state_regex_match_failed, $guard <- (all_branches_failed == true)) {
        $current_state <- &$state_regex_match_failed;
    }

    # Re-arm for the next target / next search (iterators, streams); regex-rules.md T15, T16
    $transition: ($from <- &$state_regex_arbitrated_accept, $to <- &$state_regex_fsa_constructed, $guard <- (rearm == true)) {
        $current_state <- &$state_regex_fsa_constructed;
    }
    $transition: ($from <- &$state_regex_match_failed, $to <- &$state_regex_fsa_constructed, $guard <- (rearm == true)) {
        $current_state <- &$state_regex_fsa_constructed;
    }
}
```

> **NOTE (rule book)**: the legal transitions, the guard partition at `$state_regex_parallel_dispatched`, the per-state invariants and the new state `$state_regex_compile_failed` are specified in [`regex-rules.md`](../others/regex-rules.md) Section 8.2 (RGX-FSM-01..10). The strategy ladder and the chunked matcher have their own machines, `regex_ladder_fsm` (8.3) and `regex_stream_fsm` (8.4), which this chapter does not repeat.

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
    $mtd:"scan_parallel"(&$buf[u8] haystack, &CompiledRegex re) -> $handle[Result[$list[MatchSpan], RegexError]];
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
        $state_regex_match_failed,
        $state_regex_compile_failed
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
- **Conventional RecurrentMemorying Engine Trace**:
  - $s_0$ (`a+`) greedily consumes all 5 `'a'`s.
  - $s_1$ (`a+`) finds no `'a'`s remaining $\implies$ Fails.
  - RecurrentMemorys $s_0$ to 4 `'a'`s. $s_1$ consumes 1 `'a'`. $s_2$ (`b`) consumes `'b'`. Total steps: 12 sequential pointer movements and state stack pops.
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
  2. Degrades execution to a **deterministic linear-time fallback mode**: transitions from a recurrent-memory run of a *regular* program to the plain CDA in lock-step (pure-local, preemptible, not a gate); there is no backtracking engine to fall back from.
  3. Guarantees $O(N \cdot M)$ worst-case execution time, extracts matches safely, and prevents thread hangs.
  4. **Applicability (RGX-RMM-16)**: the hand-off exists only for a *regular* program; a program that contains a back-reference, look-around, atomic group or possessive quantifier cannot be handed to the plain CDA and ends with `ERR_RGX_COST_BUDGET_EXCEEDED` (or `ERR_RGX_MEMORY_BUDGET_EXCEEDED`) when its budget is exhausted.

## 14.6 Formal Asynchronous Regex State Machine (`$stmac`)

The scan-job machine below is written in the edge-list form (Form E) of [`state-machines.md`](../conventions/state-machines.md) 1.6.1 (the earlier text used a third spelling). It gained three groups of edges that the first version lacked: normal completion (`scan_completed`), failure (`scan_failed`) and cancellation (`cancel`); without them a job could only leave `async_matching` through the ReDoS fault. The legal transitions and invariants are RGX-FSM-18 and RGX-FSM-19 of [`regex-rules.md`](../others/regex-rules.md).

```vetra
# Explicit Structs for Each Regex State Machine Phase (E4001 compliance)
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

## 14.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **D-FSA Compile & Immutable Publication** | **`ASYNC` compute + pure-local atomic publish (not a gate)** | Compilation is an ordinary `O(M)` computation (`regex_compile` returns `$handle[...]`); the finished, immutable table is published with one atomic release store, so worker lanes either see no table or a complete one. No `SYNC-GATE` is needed because nothing is shared before publication. |
| **Ring-0 `__pipeline__` Slot Commit** | **Minimal Internal Sync Gate** | Commits the PB-FCFE scan waitlist slot (`cmpxchg16b`/`ldaxp`+`stlxp`/`casp`), `O(1)`, non-allocating. |
| **ReDoS Interception & Plain-CDA Lock-Step Fallback** | pure-local deterministic mode (not a gate) | On `cost_threshold_tripped` the recurrent-memory lanes are frozen and the same routine runs the plain CDA in lock-step; bounded by `O(N * (m_nd + n_div * k))`, may be long, hence it must remain preemptible at chunk boundaries (`$yield`) and is never executed inside a gate. |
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
    $own CompiledRegex dfa <- await regex_compile(pattern, RegexFlags::None, RegexLimits::default())?;
    # Hyper-Async: stream matches non-blockingly across SIMD worker lanes
    $handle[MatchStream] matches <- dfa.match_stream_async(input);
    $ret Ok(matches);
}
```

**Failure & Stability Invariants**:
1. Worker lanes never observe a partially constructed D-FSA transition table because the immutable table is published with a single atomic release store after construction completes.
2. When `cost_threshold_tripped` fires, the lock-step plain-CDA fallback bounds worst-case execution to $O(N)$ for a fixed pattern without stack overflow.

---

# 15. REFERENCE SUPPLEMENT: REGEX API CONTRACTS, SYNTAX PARITY, EDGE CASES & BENCHMARK GUIDANCE

> The authoritative API reference is Chapter 18 (`ENG-API-SIG`); this chapter keeps the cross-language parity matrix and the edge-case catalogue.

## 15.1 Cross-Language Regex Engine Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`RegexEngine`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Standard regex | POSIX `regcomp`/`regexec` | `std::regex` (ECMAScript) | `re` / `regex` | `regex` crate (DFA/PikeVM) | `java.util.regex.Pattern` | Registrar CDA (`O(m)` states, no backtracking) |
| ReDoS immunity | NFA/DFA (varies) | backtracking (vulnerable) | backtracking (vulnerable) | linear-time `O(N*M)` | backtracking (vulnerable) | `O(N)` for a fixed pattern (CDA, `O(m + n_div * k)` space), SIME fork lanes |
| SIMD / vector scan | PCRE2 JIT / Hyperscan | Hyperscan / RE2 | none | `regex-automata` + `memchr` | none | SIME / AVX-512 / SVE2 wavefront + `$einsum` parser |
| Streaming / chunked | Hyperscan stream | RE2 / Hyperscan | `re.finditer` (buffer) | `regex-automata` Stream | `Scanner` | Zero-wait async stream iterator + Ring-0 `__pipeline__` |
| Capture groups | `regmatch_t` | `std::smatch` | `Match.group()` | `Captures` | `Matcher.group()` | Zero-copy `MatchSpan` / `CaptureSet` borrowing input |
| Unicode properties | PCRE2 UCP | Boost.Regex | `regex` `\p{L}` | `unicode-case` / `\p{L}` | `\p{IsAlphabetic}` | Full UTF-8 + Unicode UCD category tables (`\p{...}`) |

## 15.2 API Reference
See Chapter 18 for `regex_compile`, `regex_is_match`, `regex_find`, `regex_captures`, `regex_find_stream` and the remaining entry points with execution classes, complexity, thread-safety and ownership.

## 15.3 Error Codes, Edge Cases & Required Behavior

1. **Invalid syntax (`ERR_RGX_PATTERN_SYNTAX`, std alias `ERR_RE_001` `PATTERN_SYNTAX_ERROR`)**: Unclosed `(`, `[`, invalid quantifier `{5,2}`, or dangling `\`, returns exact byte offset and diagnostic snippet at compile time (for `$const` patterns) or `Err` at runtime.
2. **Empty pattern `""` or empty match**: Matches at index `0` (`[0, 0)`); `find_all` / `find_stream` MUST advance by at least 1 UTF-8 codepoint after a zero-width match to avoid infinite loops.
3. **Catastrophic backtracking (`a+a+b`)**: the default engines are linear and never backtrack; divergent greedy forks resolve in SIME parallel lanes; a recurrent-memory run of a **regular** program that exhausts its cost budget is handed to `$state_aregex_sync_cda_fallback` (`O(N*M)`, RGX-RMM-16); a program with a recurrent-memory matcher-only construct fails with `ERR_RGX_COST_BUDGET_EXCEEDED` instead.
4. **Invalid UTF-8 in byte mode vs. text mode**: Text mode (`$str`) validates UTF-8 boundaries and never splits multi-byte codepoints; `RegexFlags::Bytes` allows arbitrary binary scanning.
5. **Pattern size / DFA state explosion**: the lazy DFA is only a capped accelerator (`4 * m + 8` states); when the cap is exceeded it is **permanently disabled** for the program (no clear, no thrash cycle) and the search continues on the CDA (RGX-CDA-19); the owner's bomb `(a|b)*a(a|b){20}` has 7 CDA states against `2^21` DFA states; `comemsz` and `recmemdep` bound only the per-state memo cache (RGX-DIV-14).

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

$async $fn:"extract_iso_timestamps"($ref str log_chunk) -> Result[uint64, RegexError] {
    $own CompiledRegex re <- await regex_compile("\\d{4}-\\d{2}-\\d{2}T\\w+", RegexFlags::None, RegexLimits::default())?;
    Option[MatchSpan] hit = regex_find(&re, log_chunk);
    match (hit) {
        case Some(span): $ret Ok(span.end - span.start);
        case None: $ret Ok(0);
    }
}
```

## 15.5 Performance, Platform & Test Guidance

- **Performance notes**: Compile patterns once and share `&CompiledRegex` across worker threads; tune `recmemdep` / `comemsz` for repetitive log prefixes; use `regex_is_match` instead of `regex_captures` when capture offsets are not needed.
- **Platform notes**: x86-64 lowers character-class prefilters to AVX2/AVX-512 `VPCMPESTRI`/`VPTESTMB`; ARM64 uses NEON/SVE2 `CMEQ`/`MATCH`; the scalar CDA runs identically on all targets.
- **Test & benchmark guidance**: Include ReDoS pathological inputs (`(a+)+$`, `(?:a?){30}a{30}` over thirty `a`; the corpus is RGX-TST-21) in `$test` suites with strict `< 1 ms` timeouts; benchmark GB/s throughput with `$bench`; fuzz pattern compiler with `$fuzz`.

## 15.6 Cross-Links
[`compilation-engine.md`](compilation-engine.md) · [`network-engine.md`](network-engine.md) · [`../conventions/strings-and-encoding.md`](../conventions/strings-and-encoding.md) · [`../conventions/state-machines.md`](../conventions/state-machines.md)

---

# 16. MATCH SEMANTICS, SYNTAX COVERAGE & FEATURE MATRIX

## 16.1 Match Semantics (Leftmost-First, Priority-Ordered Forks)

The engine implements **leftmost-first** semantics (Perl, PCRE2, Python `re`, Java, Rust `regex`, RE2 default): among all matches that start at the leftmost possible position, the reported one is the match the equivalent backtracking engine would find first. `RegexFlags::LeftmostLongest` selects POSIX leftmost-longest instead (`regcomp`/`regexec`, RE2 `longest_match`).

- **Priority order**: every fork carries a priority vector. At a divergent state `s_j` with a greedy quantifier, `Fork_0` (consumes the most tokens) has the highest priority and `Fork_{k-1}` the lowest; for a lazy quantifier (`*?`, `+?`, `??`, `{n,m}?`) the order is reversed. Alternation `a|b` orders `a` before `b`. Nested divergent states concatenate their indices lexicographically.
- **Winner rule**: the winning fork is the **highest-priority fork that reaches `$state_accept`**. For a single greedy quantifier this coincides with the formula of Section 9 (`argmax matched_count`), and the early-termination pruning rule (`Fork_0` accepts => cancel all lower forks) is exactly "the highest-priority fork accepted". With lazy quantifiers or nested alternations the generalised rule above applies; it is what the PikeVM fallback computes by thread-list order, so both engines return identical captures.
- **Capture semantics**: captures record the last iteration of a repeated group (`(a|b)+` on `"ab"` captures `"b"`), unmatched groups are `None`, offsets are UTF-8 byte offsets on code point boundaries.
- **Empty matches**: `find_iter` advances by one scalar value after an empty match; an empty match immediately after a non-empty match at the same position is skipped (Rust `regex` / RE2 behaviour). Python 3.7+ `re.finditer` and Java `Matcher.find` do the opposite and *report* an empty match adjacent to the previous non-empty match (`re.sub("x*", "-", "abxd")` -> `"-a-b--d-"`); the Vetra engine follows the Rust rule, so a migration from Python/Java must account for this difference (see the cross-language table).

## 16.2 Supported Syntax

| Construct | Syntax | CDA, linear time (default) | Recurrent-memory mode (`RegexFlags::RecurrentMemory`, RM) | Notes / upstream parity |
| :--- | :--- | :---: | :---: | :--- |
| Literals, escapes | `a`, `\n \t \r \f \v \a \0`, `\xHH`, `\x{H..}`, `\U{H..}` | yes | yes | `\U{}` follows the Vetra scalar escape; C/PCRE `\x{}` accepted |
| Character classes | `[a-z]`, `[^..]`, `[[:alpha:]]`, class intersection `[a-z&&[^aeiou]]`, subtraction | yes | yes | POSIX classes are ASCII-only in every mode; `&&`, `--`, `~~` as in Java/Rust (RGX-GRM-11) |
| Perl classes | `\d \D \w \W \s \S \h \R \N` | yes (Unicode-aware unless `AsciiOnly`) | yes | `\R` = any line break sequence |
| Unicode properties | `\p{L}`, `\p{Greek}`, `\p{Script=Latin}`, `\p{Nd}`, `\P{..}` | yes | yes | tables from `$std::strings` UCD |
| Anchors | `^ $ \A \z \Z \b \B \G` | yes (`\G` search-start only) | yes | `\b` is Unicode word boundary by default |
| Quantifiers greedy | `* + ? {n} {n,} {n,m}` | yes | yes | counted repetition compiled by state expansion: each bound `<= max_repeat` (default `1000`, else `ERR_RE_QUANTIFIER_OVERFLOW`), total expansion charged to `size_limit` (`ERR_RGX_SIZE_LIMIT`); rules RGX-LIM-04, RGX-LIM-05 |
| Quantifiers lazy | `*? +? ?? {n,m}?` | yes | yes | reverses fork priority (Section 16.1) |
| Quantifiers possessive / atomic groups | `*+ ++ ?+`, `(?>...)` | no (`ERR_RGX_UNSUPPORTED_FEATURE`) | yes | not regular in the leftmost-first capture model; RE2/Rust reject too |
| Groups | `(..)`, `(?:..)`, `(?P<n>..)`, `(?<n>..)`, `(?'n'..)` | yes | yes | all three named-group spellings accepted |
| Inline flags | `(?i) (?m) (?s) (?x) (?U) (?u) (?a) (?R) (?-i) (?i:..)` | yes | yes | `x` = extended/verbose (whitespace and `#` comments ignored); flags apply to the rest of the enclosing group (RGX-FLG-05) |
| Comments, literal spans | `(?#..)`, `\Q..\E` | yes | yes | RGX-LEX-09, RGX-LEX-10 |
| Alternation | `a\|b` | yes | yes | ordered (leftmost-first) |
| Backreferences | `\1`, `\k<name>`, `(?P=name)` | no (not regular) | yes | enabling it forfeits the `O(N*M)` guarantee; bounded by the step budget |
| Lookahead | `(?=..)`, `(?!..)` | no | yes | RE2/Rust reject; DFA-incompatible with capture semantics |
| Lookbehind | `(?<=..)`, `(?<!..)` | no | yes (bounded length only) | unbounded -> `ERR_RGX_LOOKBEHIND_UNBOUNDED` |
| Conditionals / recursion / `\K` | `(?(1)a\|b)`, `(?R)`, `\K` | no | no | not supported in any mode (RGX-SUP-12; the earlier "partial" claim contradicted `std-regex-library.md` 15.3); enabling them is PENDING R3-RGX-06 |
| Grapheme cluster | `\X` | yes (Unicode extended grapheme DFA) | yes | UAX #29 |
| Case folding | `(?i)` | simple case folding (1:1) | simple | full folding (`ß` <-> `ss`) is not applied; documented difference from ICU/Java `CANON_EQ` |
| Multi-pattern | `RegexSet` | yes (single pass, which patterns matched) | n/a | RE2::Set / Rust `RegexSet` / Hyperscan parity |

## 16.3 Upstream Engine Comparison

| Engine | Strategy | Backrefs | ReDoS-safe | SIMD | Vetra counterpart |
| :--- | :--- | :---: | :---: | :---: | :--- |
| PCRE2 (+JIT) | backtracking, JIT | yes | no (`match_limit`) | no | RM mode with cost and memory budget; no backtracking engine |
| RE2 | lazy DFA + NFA + one-pass | no | yes | no | default linear engine; `max_mem` = `dfa_size_limit` |
| Rust `regex` / `regex-automata` | literal prefilter + lazy DFA + PikeVM + recurrent-memory matcher + one-pass | no | yes | `memchr`/Teddy | strategy ladder of Section 17.1 |
| Hyperscan / Vectorscan | multi-pattern NFA/DFA hybrid, Teddy, streaming | no | yes | AVX2/AVX-512/NEON | `RegexSet` + `MatchStream` + Teddy prefilter |
| Java `java.util.regex` | backtracking | yes | no | no | `RecurrentMemory` |
| Python `re` / `regex` | backtracking (`regex` adds fuzzy/recursion) | yes | no | no | `RecurrentMemory`; fuzzy matching not provided |
| C++ `std::regex` | backtracking (ECMAScript), also POSIX grammars | yes | no | no | ECMAScript escapes accepted; POSIX BRE/ERE via `RegexFlags::PosixBasic`/`POSIX_EXTENDED` |
| POSIX `regcomp`/`regexec` | NFA/DFA, leftmost-longest | BRE only | varies | no | `LeftmostLongest` + POSIX flags |
| ECMAScript (V8 Irregexp) | backtracking, experimental linear engine | yes | optional | no | same as Java row |
| Oniguruma / Ruby | backtracking, many encodings | yes | no | no | encodings outside UTF-8/bytes: Not provided |

# 17. MATCHING STRATEGY LADDER, PREFILTERS & MULTI-PATTERN SETS

## 17.1 Engine Selection

The compiler picks the cheapest correct engine per pattern and per haystack (decision is cached in `CompiledRegex`):

| Order | Engine | Chosen when | Per-byte cost | Memory |
| :--- | :--- | :--- | :--- | :--- |
| 1 | literal / `memmem` | pattern is one literal (or alternation of `<= 64` literals -> Teddy) | `~0.1`-`0.3 ns/B` (SIMD) | `O(L)` |
| 2 | prefilter + verify | a required literal (prefix, suffix or inner `memmem` anchor) exists; candidates verified by the engines below | skips non-candidate bytes | `O(L)` |
| 1 (extended) | Aho-Corasick over **any number** of literals (leftmost-first), exempt from the per-byte ceiling | the whole pattern is an alternation of literals | `O(L)` | `O(sum of lengths)` |
| 3 | one-pass automaton (capped at `4 * m + 8` states) | pattern is unambiguous at every step (anchored) and captures are requested | `~1`-`2 ns/B` | `O(m * stride)` |
| 4 | capped lazy DFA (accelerator for `is_match`, `shortest_match` and skip-ahead; **never produces a span**, RGX-BMB-04) | optional accelerator; hard cap `4 * m + 8` states, then permanently disabled for the program (no clear, no thrash cycle) | `~1 ns/B` while enabled | `O(m * stride)`, never exponential |
| 5 | CDA dense mode (bit-parallel live set) | `m <= 4096`, empty signature, interval forks only | `O(m / 64)` words per byte | `O(m / 64)` words |
| 6 | **CDA** (counting divergent automaton; the default linear engine) | always, for the linear class (`k_static <= k_hard`) | `O(live forks + m_nd)` per byte | `O(m + n_div * k)` words |
| 8 | CDA in **RM mode** (recurrent-memory matcher) | only with `RecurrentMemory` and a feature the regular programs lack (back-reference, look-around, atomic, possessive; conditionals in the Python dialect) | `O(live forks + m_nd)` per byte under budgets | live forks, `cost_budget` / `memory_budget` |

The PikeVM is **not** a rung: it is the oracle of the conformance suite (RGX-CDA-21). Row numbers 5 and 6 keep the numbering of the rule book (RGX-CDA-22); row 7 of the earlier table (the divergent accelerator) is the **lane form** of rows 5, 6 and 8.

> **NOTE (rule book, historical)**: the earlier row 7 was an *accelerator* that replaces the scan loop of rows 3-6 over the divergence window of single-token class-run states (RGX-LAD-02, RGX-DIV-02); it is not a rung after the PikeVM, which is the always-correct rung. Row 8 is used instead of rows 3-6 whenever the program contains a construct that only the recurrent-memory matcher supports (RGX-LAD-03). The equivalence of all rows is RGX-LAD-01.

- **Prefilters**: required-literal extraction on the AST (prefix/suffix/inner literal sets up to `64` strings); single literal -> `memchr`/`memmem` (Two-Way with SIMD first-byte filter); `2`-`64` literals -> Teddy (`PSHUFB` nibble masks on x86-64 with SSSE3/AVX2, `TBL` on AArch64) with Aho-Corasick for larger sets. A prefilter whose candidate hit rate exceeds `1/16` bytes is disabled adaptively (`W_RGX_PREFILTER_USELESS`, RGX-PRE-09). Inner and suffix literals serve only as an absence test and a skip-ahead bound (RGX-PRE-08); the start of a match is always recovered by the reverse search from a known end (RGX-DFA-18).
- **Reverse search**: leftmost-first start is found by running the reversed regex backwards from the end found by the forward DFA, so the lazy DFA never needs capture tracking.

## 17.2 `RegexSet` and Streaming

- `RegexSet::new(patterns)` compiles one combined automaton; `matches(text)` returns the set of pattern ids that matched (`$list[u32]`), `O(N)` independent of the number of patterns for the DFA path; `ERR_RGX_SET_TOO_LARGE` when the combined automaton exceeds `size_limit`.
- `MatchStream` consumes `Stream[uint8]` chunks; it keeps only the resume state (the CDA's live non-divergent states and live forks) plus a carry window of `max(max_lookbehind, required_lookbehind, 4, span of the earliest live thread)` bytes (RGX-ASY-09; `persistancedepth` is a count of targets, never a byte window), so memory is `O(window)` regardless of stream length. A match that spans a chunk boundary is emitted when it completes; matches are delivered in stream order through the `$rob` ordered reorder buffer.

# 18. API REFERENCE (`$std::regex` ENGINE SURFACE)

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); the regex engine surface is `$std::regex` ([`std-regex-library.md`](../std/core/std-regex-library.md)). User code never names a regex engine dunder.

```vetra
# One flag enum for the engine and the library (regex-rules.md RGX-FLG-01): the names and bits are those of std-regex-library.md section 3,
# plus the engine-level flags Bytes, PosixBasic and PosixExtended (bits 0x10000, 0x20000, 0x40000 there).
# Former engine spellings: DEFAULT=None, IGNORE_CASE=IgnoreCase, MULTILINE=Multiline, DOT_ALL=DotAll, EXTENDED=Extended, UNGREEDY=SwapGreed,
# ASCII_ONLY=AsciiOnly, BYTES=Bytes, LEFTMOST_LONGEST=LeftmostLongest, BACKTRACK_BOUNDED=RecurrentMemory, POSIX_BASIC=PosixBasic, POSIX_EXTENDED=PosixExtended.
$enum: RegexFlags : u32 {
    None = 0x0000, IgnoreCase = 0x0001, Multiline = 0x0002, DotAll = 0x0004, Extended = 0x0008, AsciiOnly = 0x0010,
    Unicode = 0x0020, SwapGreed = 0x0400, CrLf = 0x0800, LeftmostLongest = 0x4000, RecurrentMemory = 0x2000, NoCaptures = 0x8000,
    Bytes = 0x10000, PosixBasic = 0x20000, PosixExtended = 0x40000
}

$struct: RegexLimits {
    $field: size_limit: u64;            # compiled program bytes, default 10485760 (10 MiB)
    $field: dfa_size_limit: u64;        # table bytes of the capped lazy-DFA accelerator, default 2097152 (2 MiB); state cap 4 * m + 8 (RGX-CDA-19)
    $field: nest_limit: u32;            # parenthesis nesting, default 250
    $field: cost_budget: u64;           # recurrent-memory cost units (work + 4 * allocations, RGX-RMM-09), default 10000000, 0 = unlimited
    $field: max_set_patterns: u32;      # default 4096
    $field: max_repeat: u32;            # largest counted-repetition bound, default and maximum 4294967294 (counting states do not expand, RGX-CNT-22)
    $field: memory_budget: u64;         # live bytes of the volatile recurrent memory and sub-run stack, default 67108864 (64 MiB), 0 = unlimited
    $field: k_max: u32;                 # lane width of one vector step, default 64 (RGX-CDA-11)
    $field: k_hard: u32;                # rejection threshold of k_static in words or entries, default 65536 (RGX-BMB-06)
    $field: max_work_per_byte: u32;     # static per-byte work ceiling, default 65536 (RGX-BMB-07)
    $field: compile_work_budget: u64;   # default 64 * |pattern| + 1000000 (RGX-BMB-13)
    $field: rescan_factor: u32;         # forward iteration rescan budget 4 * L + 4096 (RGX-BMB-03)
    $field: cost_per_byte: u32;         # RM budget per haystack byte, default 64 (RGX-BMB-14)
    $field: max_rm_members: u32;        # RM members per PatternSet, default 16
    $field: max_output_bytes: u64;      # 0 = default 8 * L + 16 MiB (RGX-BMB-23)
    $field: max_template_expansion: u32; # default 4096
    $field: cache_bytes: u64;           # facade compile cache, default 67108864 (RGX-BMB-12)
    $field: companion_lane: bool;       # default true; effective only for eligible programs (RGX-CRL-18)
    $field: target_size: u64;           # declared target-size class, default 4294967296 (RGX-AK-02)
    $field: work_budget_units: u64;     # declared logical work budget, 0 = 65536 * target_size (RGX-AK-02, RGX-AW-01)
    $field: compute_profile: ComputeProfile;   # declared lanes / cores / clones, never measured (RGX-AK-02)
    $field: k_abs: u32;                 # absolute sanity bound, default 1048576 (alias k_hard) (RGX-AK-03)
    $field: ak_grow_hi: f32; $field: ak_shrink_lo: f32; $field: ak_hold: u32;   # 0.75 / 0.125 / 4096 (RGX-AK-06)
    $field: swl_window: u64; $field: swl_latency_bytes: u64; $field: swl_hold: u32; $field: swl_rescan_ratio: u32;   # stream window lane (RGX-SWL-09)
    $field: lka_block_bits: u32;        # 0 = ceil(sqrt(L * |A|)) rounded to 64 (RGX-LKA-02)
    $field: learn_mode: u8; $field: trial_floor: u64; $field: trial_tau: f32;   # Shared / 4194304 / 4.0 (RGX-LRN-39)
    $field: crl_learn: bool; $field: crl_worth: u32; $field: crl_notworth_ttl: u32; $field: crl_notworth_cap: u32; $field: crl_lanes_max: u8;   # true / 4 / 8 / 64 / 2 (RGX-LRN-CRL-26)
    $field: conv_mode: u8; $field: conv_tiny_len: u32; $field: conv_tiny_ops: u32; $field: conv_kappa: f32; $field: conv_stack_cap: u32;   # On / 4096 / 256 / 4.0 / 1048576 (RGX-CONV-30)
    $field: cost_weights: CostWeights; $field: expected_calls: u32; $field: route_margin: f32; $field: explore_rate: f32; $field: explore_cap: f32;   # (1,1,16) / 1 / 1.25 / 1/32 / 0.03
    $field: compile_cache_entries: u32; $field: compile_cache_bytes: u64;   # 4096 / 16 MiB (RGX-CONV-25)
    $field: frozen_mode: u8; $field: frozen_gamma: f32; $field: frozen_kappa: f32; $field: k_la: u8; $field: u_max: u8;   # Learned / 2.0 / 4.0 / 1 / 6 (RGX-FRZ-19, RGX-LRN-39; Seed = the former Catalog)
    $field: bt_memo_cap: u32; $field: bt_backref_cap: u32; $field: rm_cache: u8; $field: rm_cache_cap: u32; $field: rm_cache_bytes: u64;
    $field: crl_theta: u32; $field: crl_c: u32; $field: crl_min_remaining: u64; $field: crl_speed: u32; $field: crl_max_arms: u32; $field: crl_density_window: u32;   # 2 / 4096 / 262144 / 4 / 3 / 16
    $field: max_div_states: u32;        # default 4096 (RGX-CDA-08)
    $field: linear_mode: u8;            # 0 StrictLinear (default), 1 Budgeted (RGX-CDA-11)
    $field: capture_scheme: u8;         # 0 Trace (default), 1 Slots (RGX-CDA-20)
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
| `regex_compile` | `ASYNC` (compute); publication of the immutable program is one atomic release store, **not** a gate | `O(M)` parse and construction (counted repetition is not expanded) | result is `Send + Sync` | owns tables in `$tier2_dram` (hot rows in `$tier0_cache`) |
| `regex_compile_const` | compile time | `O(M)` | n/a | embedded in `.rodata` |
| `regex_is_match`/`find`/`captures` | pure-local | `O(N)` for a fixed pattern in the linear class (`<= N * (c1 + m_nd + n_div * k)`), captures extra `O(len(match) log len(match))` (RGX-CDA-06, RGX-CDA-20) | lock-free concurrent reads, per-thread scratch | borrows `text`; no heap allocation on the hot path |
| `regex_find_stream` | `ASYNC` | `O(N)` streaming | async-safe | retains only the boundary window |
| `regex_replace`/`split` | pure-local | `O(N + out)` | thread-safe | allocates the result once, capacity estimated from match count |

```vetra
# Self-cloning entry points (chapter 25). ASYNC: the caller never blocks; results equal the sequential calls for every clone count (RGX-CLONE-02).
$enum: ParallelMode : u8 { Off = 0, Auto = 1, Require = 2 }
$enum: FallbackPolicy : u8 { Sequential = 0, Fail = 1 }
$enum: VerifyMode : u8 { None = 0, Sampled = 1, Full = 2 }
$enum: DegradeReason : u8 { None = 0, BelowThreshold = 1, NotParallelSafe = 2, PolicyOff = 3, SpawnDenied = 4, TenantCap = 5, MemoryBudget = 6, OsPressure = 7, IdleTimeout = 8, Mispredict = 9, CloneFault = 10, CatastrophicFault = 11, Cancelled = 12 }

$struct: CostWeights { $field: w_setup: f32; $field: w_work: f32; $field: w_memory: f32; }   # declared, range [0, 1000] (RGX-CONV-10)
$struct: FrozenSetInfo { $field: epoch: u64; $field: root_hash: [u8; 32]; $field: entries: u32; $field: seed_entries: u32; $field: tenant_entries: u32; }   # read-only view (RGX-LRN-02)

$struct: ComputeProfile { $field: lanes: u32; $field: cores: u32; $field: clones: u32; }   # declared accounting values (defaults 64 / 1 / 1), never detected (RGX-AK-02)

$struct: ParallelPolicy {
    $field: mode: ParallelMode;                  # default Auto
    $field: min_clones: u32; $field: max_clones: u32;          # 1 / 0 (automatic)
    $field: min_parallel_bytes: u64;             # 4 MiB
    $field: min_parallel_haystacks: u32;         # 8
    $field: chunk_bytes: u64; $field: min_chunk_bytes: u64; $field: max_chunk_bytes: u64;   # 0 (auto) / 256 KiB / 64 MiB; floor 4096
    $field: oversubscribe: u32; $field: theta: u32; $field: runout_limit: u64;               # 4 / 8 / max(4 * chunk, 1 MiB)
    $field: clone_memory_budget: u64; $field: tenant_max_clones: u32; $field: job_max_clones: u32; $field: priority: u8;  # 16 MiB / 8 / 8 / 128
    $field: memo_cap: u32; $field: reorder_cap: u64;            # 65536 entries per chunk trace / 64 MiB (RGX-BMB-19)
    $field: host_clone_ceiling: u32; $field: deadline_units: u64;   # declared hard ceiling and optional logical deadline (RGX-AS-02, 12)
    $field: as_tick: u32; $field: as_hold: u32; $field: as_cooldown: u32;   # 8 / 8 / 16 chunk completions (RGX-AS-08)
    $field: spawn_rate_job: u32; $field: spawn_rate_tenant: u32; $field: spawn_rate_host: u32;   # tokens per second 8 / 64 / 256 (RGX-AS-06)
    $field: payoff_margin: f32; $field: serial_fraction_floor: f32;   # 2.0 / 0.02 (RGX-AS-04)
    $field: idle_timeout_ms: u32; $field: drain_deadline_ms: u32; $field: repair_ratio_max: f32; # 500 / 50 / 0.25
    $field: verify: VerifyMode; $field: fallback: FallbackPolicy;
}

$struct: ParallelStats {
    $field: clones_spawned: u32; $field: clones_peak: u32; $field: chunks: u64; $field: chunks_rerun: u64;
    $field: memo_hits: u64; $field: memo_misses: u64; $field: repaired_bytes: u64; $field: repair_ratio: f32;
    $field: degraded_reason: DegradeReason; $field: fallback_engaged: bool;
    $field: forks_spawned: u64; $field: forks_flushed_fail: u64; $field: forks_flushed_dominated: u64;
    $field: forks_flushed_lower_priority: u64; $field: forks_live_peak: u64;
    $field: crl_started: u64; $field: crl_blocks_demanded: u64; $field: crl_cancelled: u64; $field: crl_flushed_bytes: u64;   # companion reverse lane (RGX-CRL-18)
    $field: k_static_max: u32; $field: k_cap: u32; $field: k_eff_peak: u32; $field: k_grow_events: u64; $field: k_shrink_events: u64; $field: k_hysteresis_holds: u64;   # adaptive k (RGX-AK-16)
    $field: clone_cap: u32; $field: spawn_granted: u64; $field: spawn_denied_budget: u64; $field: spawn_denied_rate: u64; $field: spawn_denied_fair_share: u64; $field: clones_degraded: u64; $field: spawn_thrash_holds: u64;   # adaptive spawn (RGX-AS-12)
    $field: w_pat: u32; $field: w_cap: u32; $field: w_eff_min: u32; $field: lka_checkpoints: u64; $field: lka_block_bits_used: u32;   # work ceiling, look-ahead (RGX-AW-06, RGX-LKA-08)
    $field: swl_window_now: u64; $field: swl_rescan_ratio_obs: f32; $field: swl_windows: u64; $field: swl_doublings: u64; $field: swl_halvings: u64;   # stream window lane (RGX-SWL-09)
    $field: frozen_routed: u64; $field: bt_steps: u64; $field: bt_steps_saved: u64; $field: bt_bailouts: u64; $field: rm_cache_hits: u64; $field: rm_cache_evictions: u64; $field: rm_cache_bytes_used: u64;   # FROZEN lane (RGX-FRZ-19)
    $field: snapshot_epoch: u64; $field: route_epoch: u64; $field: route_rechecks: u64; $field: learn_submitted: u64; $field: learn_submit_dropped: u64;   # learned set (RGX-LRN-39)
    $field: trial_started: u64; $field: trial_cda_won: u64; $field: trial_bt_won: u64; $field: trial_bailed: u64; $field: trial_overhead_units: u64; $field: fragment_hits: u64; $field: quarantined_hits: u64;
    $field: crl_eager_arms: u64; $field: crl_lazy_arms: u64; $field: crl_not_worth_blocks: u64; $field: crl_strikes: u64; $field: crl_instantiate_units: u64;   # learned reverse lanes (RGX-LRN-CRL-26)
    $field: conv_routed: u64; $field: conv_steps: u64; $field: conv_stack_peak: u32; $field: conv_setup_units: u64; $field: conv_bailouts: u64;   # CONV (RGX-CONV-30)
    $field: explore_started: u64; $field: explore_overhead_units: u64; $field: compile_cache_hits: u64; $field: compile_cache_misses: u64; $field: compile_cache_evictions: u64; $field: gain_conv_q8: u16;
}

$fn:"regex_find_all_parallel"($ref CompiledRegex re, $ref str text, ParallelPolicy policy) -> $handle[Result[$list[MatchSpan], RegexError]];
$fn:"regex_is_match_parallel"($ref CompiledRegex re, $ref str text, ParallelPolicy policy) -> $handle[Result[bool, RegexError]];
$fn:"regex_replace_all_parallel"($ref CompiledRegex re, $ref str text, $ref str replacement, ParallelPolicy policy) -> $handle[Result[$own str, RegexError]];
$fn:"regex_split_parallel"($ref CompiledRegex re, $ref str text, u32 limit, ParallelPolicy policy) -> $handle[Result[$list[$ref str], RegexError]];
$fn:"regex_find_batch_parallel"($ref CompiledRegex re, $list[$ref str] texts, ParallelPolicy policy) -> $handle[$list[Result[$list[MatchSpan], RegexError]]];

# Test and introspection hooks (RGX-CDA-FLUSH-04, RGX-CDA-FLUSH-11); FlushMode::Off is available in test builds only.
$enum: FlushMode : u8 { On = 0, Off = 1 }
$struct: SearchTrace {
    $field: result: Option[MatchSpan];
    $field: forks_spawned: u64; $field: forks_flushed_fail: u64; $field: forks_flushed_dominated: u64;
    $field: forks_flushed_lower_priority: u64; $field: forks_accepted: u64; $field: forks_cancelled: u64; $field: forks_live_peak: u64;
    $field: live_per_step: $list[u32];            # live forks after each match step (the trace tables of Section 10.15)
}
$fn:"regex_find_traced"($ref CompiledRegex re, $ref str text, FlushMode mode) -> SearchTrace;
$fn:"regex_program_states"($ref CompiledRegex re) -> u32;      # m_cda
```

- **Output limits**: `max_output_bytes` (default `8 * L + 16 MiB`), `max_matches`, `max_template_expansion` (4096): `ERR_RGX_OUTPUT_LIMIT_EXCEEDED` before the output is allocated (RGX-BMB-23).
- **Replacement syntax**: `$0`/`$1`/`${name}`, `$$` literal; an unknown group is `ERR_RE_004` (std-facade-only condition raised by `sub`/`expand`, no engine member). **Limits** (regex-rules.md Section 6): pattern source `<= 1 MiB`, nesting `<= nest_limit` (`ERR_RGX_NEST_LIMIT`), every counted-repetition bound `<= max_repeat` (`ERR_RE_QUANTIFIER_OVERFLOW`, std level only, PENDING R3-RGX-01), compiled program `<= size_limit` including repetition expansion (`ERR_RGX_SIZE_LIMIT`).
- **Thread-local scratch**: `Cache` objects (capped lazy-DFA tables, the CDA's `N` and `V` fork memory) are pooled per `CompiledRegex` and checked out lock-free; a `$worker_pool` of `N` workers holds at most `N` caches.

# 19. REGEX ENGINE ERROR REGISTRY (`RegexEngineError`)

User-visible std-level failures keep the `ERR_RE_001`-`ERR_RE_008` ids of [`std-regex-library.md`](../std/core/std-regex-library.md) §15.2 carried inside the std exception `RegexError` (`regex_err_kind` = that ordinal). Engine-only conditions use this enum (band `E9290..E9299` in the TOOLCHAIN block; registry row in error-handling §8.12). `RegexError.regex_err_kind` holds either an `ERR_RE_*` ordinal or a `RegexEngineError` code. **Prefix rule**: `ERR_RGX_*` is the real prefix of every engine enum member below; `ERR_RE_*` are retained only as *std-level aliases* (the alias table below gives the one-to-one mapping, and `from_engine` maps in both directions); `RegexError::from_engine(RegexEngineError) -> RegexError` builds the wrapper.

> **Registry**: `RegexEngineError` -> `E9290..E9299` with the **overflow band** `E1-929000000..E1-929000019` (owner rule R3-REG-04, registry 8.5.6; the primary band is full, the 18 new members continue in the mirror of `lo = 9290`) has its row in §8.12 of the error registry (toolchain block). The underlying type is `u64` because overflow codes are `u64`. Members `E1-929000000..E1-929000010` are the clone and partition failures of the rule book (Section 13.9); `ERR_RGX_QUANTIFIER_OVERFLOW` resolves PENDING R3-RGX-01 for the engine; `ERR_RGX_MEMORY_BUDGET_EXCEEDED` is the engine counterpart of the redefined `ERR_RE_MEMORY_BUDGET_EXCEEDED`. Renamed members: `ERR_RGX_STEP_BUDGET_EXCEEDED` -> `ERR_RGX_COST_BUDGET_EXCEEDED` (same code `E9291`).

```vetra
@error_band("E9290..E9299", overflow: "E1-929000000..E1-929000019")
$enum: RegexEngineError : u64 {
    ERR_RGX_UNSUPPORTED_FEATURE,        # E9290: backref/lookaround/possessive/atomic without RecurrentMemory
    ERR_RGX_COST_BUDGET_EXCEEDED,       # E9291: recurrent-memory cost budget exhausted (was ERR_RGX_STEP_BUDGET_EXCEEDED)
    ERR_RGX_NEST_LIMIT,                 # E9292
    ERR_RGX_SIZE_LIMIT,                 # E9293: compiled program, k_hard, per-byte work ceiling, n_div or capture_cap exceeded
    ERR_RGX_PREFILTER_BUILD,            # E9294
    ERR_RGX_STREAM_WINDOW_OVERFLOW,     # E9295
    ERR_RGX_SET_TOO_LARGE,              # E9296
    ERR_RGX_LOOKBEHIND_UNBOUNDED,       # E9297
    ERR_RGX_CANCELLED,                  # E9298
    ERR_RGX_PATTERN_SYNTAX,             # E9299: parser rejected the pattern (byte offset + snippet); std alias ERR_RE_001
    ERR_RGX_CLONE_SPAWN_FAILED = E1-929000000,       # clone creation refused (Require)
    ERR_RGX_CLONE_LOST = E1-929000001,               # clone lost, retries exhausted, FallbackPolicy::Fail
    ERR_RGX_CLONE_BUDGET_EXCEEDED = E1-929000002,    # per-clone memory budget or tenant cap (Require)
    ERR_RGX_NOT_PARALLEL_SAFE = E1-929000003,        # Require on a SEQ program
    ERR_RGX_PARALLEL_POLICY_INVALID = E1-929000004,  # invalid ParallelPolicy
    ERR_RGX_PARTITION_INVALID = E1-929000005,        # computed partition violates RGX-CLONE-18/19
    ERR_RGX_PARTITION_TOO_SMALL = E1-929000006,      # explicit chunk_bytes below the 4096 floor (Require)
    ERR_RGX_MERGE_CONFLICT = E1-929000007,           # two memo entries disagree on Search(p, adv) (verify)
    ERR_RGX_CLONE_DIVERGENCE = E1-929000008,         # verify = Full: parallel result differs from sequential
    ERR_RGX_SCALE_DOWN_TIMEOUT = E1-929000009,       # drain exceeded drain_deadline_ms (event)
    ERR_RGX_QUANTIFIER_OVERFLOW = E1-929000010,      # counted bound above max_repeat (resolves R3-RGX-01)
    ERR_RGX_MEMORY_BUDGET_EXCEEDED = E1-929000011,   # recurrent memory live bytes above memory_budget (std ERR_RE_MEMORY_BUDGET_EXCEEDED)
    ERR_RGX_BOUND_VIOLATED = E1-929000012,           # internal: the run-time bound assertion of RGX-BMB-09 failed (defect of the static analysis)
    ERR_RGX_OUTPUT_LIMIT_EXCEEDED = E1-929000013,    # max_output_bytes, max_matches or max_template_expansion exceeded (std ERR_RE_OUTPUT_LIMIT_EXCEEDED, E14219)
    ERR_RGX_CATALOG_VERSION = E1-929000014,          # a serialised program needs a newer FROZEN catalog version than this engine has (RGX-FRZ-05)
    ERR_RGX_NOT_FROZEN = E1-929000015,               # Engine::Frozen forced on a pattern that is not FROZEN (std ERR_RE_UNSUPPORTED_FEATURE, RGX-FRZ-01)
    ERR_RGX_SNAPSHOT_INTEGRITY = E1-929000016,       # a frozen-set image fails its Merkle root, signature or parent check; returned by frozen_set_verify only, no std mapping (RGX-LRN-05, 38)
    ERR_RGX_SNAPSHOT_ROLLBACK = E1-929000017         # a frozen-set image whose epoch is not above the installed epoch; returned by frozen_set_verify only (RGX-LRN-05, 38)
}
```

| Std id (`std-regex-library.md`) | Engine counterpart | Mapping |
| :--- | :--- | :--- |
| `ERR_RE_001` `PATTERN_SYNTAX_ERROR` | `ERR_RGX_PATTERN_SYNTAX` (E9299) | exact byte offset + snippet |
| `ERR_RE_003` `DFA_STATE_LIMIT_EXCEEDED` | capped lazy-DFA accelerator | only `Engine::Dfa` forced with no fallback raises it; otherwise the accelerator disables itself and the CDA continues |
| `ERR_RE_005` (now `ERR_RE_MEMORY_BUDGET_EXCEEDED`) | recurrent-memory live bytes | `ERR_RGX_MEMORY_BUDGET_EXCEEDED`; `ERR_RGX_COST_BUDGET_EXCEEDED` is reported instead when the cost budget triggers |
| `ERR_RE_006` `INVALID_UTF8_INPUT` | text-mode scan | byte mode (`Bytes`) never raises it |
| `ERR_RE_007` `QUANTIFIER_OVERFLOW` | `ERR_RGX_QUANTIFIER_OVERFLOW` (`E1-929000010`, overflow band) | a counted bound above `max_repeat` (`4294967294`); counted repetition is not expanded, so no `size_limit` charge |
| `ERR_RE_002` `CONFLICTING_FLAGS`, `ERR_RE_004` `INVALID_CAPTURE_GROUP`, `ERR_RE_008` `GREP_FILE_OR_MMAP_ERROR` | none (std facade only) | raised by `RegexBuilder`, `sub`, and `GrepEngine`; never produced by the matching engines |

# 20. DIVERGENT-ENGINE CONTRACTS AND ALGORITHMIC NOTES

- **Lane count `k`**: `k = min(n - min + 1, MAX_PARALLEL_LANES)`; `MAX_PARALLEL_LANES = 64` (one 512-bit register of 8-bit lane masks, or two `u32x16` registers), `32`/`64` per warp/wavefront on GPU, `16` on 128-bit NEON/SSE targets.
- **Complexity**: `O(N)` for a fixed pattern in the linear class, at most `N * (c1 + m_nd + n_div * k)` word operations, per byte `O(live forks + m_nd)`; space `O(m + n_div * k)` (chapter 26, RGX-CDA-06, RGX-CDA-07, RGX-CDA-FLUSH-02). The tail-fallback tiers of chapter 5 no longer exist.
- **Memoisation safety**: the `memo_cache` stores only *context-free* verified sub-matches (state id + fingerprint of the consumed tokens); entries are invalidated whenever a pattern with backreferences or lookaround is involved, and never cross a `CompiledRegex` boundary. The 64-bit fingerprint is non-cryptographic (xxHash/MetroHash) and a hit is re-verified on a 1/1024 sample in debug builds; adversarial collision resistance is obtained by seeding with a per-process key (`RegexLimits` seed from the CSPRNG) so crafted inputs cannot force collisions.
- **Determinism**: results are independent of lane count, chunking and thread count (the tests below enforce this); only timing differs.
- **Memory tiers**: transition tables of hot rows live in `$tier0_cache`, the remainder in `$tier2_dram`; patterns over `dfa_size_limit` never place tables on `$tier1_vram` (GPU scans use a compacted byte-class table of `<= 64 KiB` in shared memory).
- **Cancellation**: `MatchStream`/`regex_find_iter` check the `CancelToken` at chunk boundaries; `ERR_RGX_CANCELLED`.

# 21. WORKED EXAMPLES

## 21.1 Priority-Correct Lazy Quantifier

```vetra
$fn:"extract_tag_body"($ref str html) -> Option[$ref str] {
    # Lazy quantifier: Fork priorities are reversed, so the shortest body wins (leftmost-first)
    $own CompiledRegex re <- regex_compile_const("<b>(.*?)</b>", RegexFlags::DotAll);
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
    # Linear engine only (no RecurrentMemory), tight limits: worst case O(N*M) with M <= 64 KiB
    $var: RegexLimits lim <- RegexLimits {
        size_limit: 65536u64, dfa_size_limit: 262144u64, nest_limit: 32u32,
        cost_budget: 0u64, max_set_patterns: 1u32
    };
    $ret regex_compile(pattern, RegexFlags::None, lim);
}
```

# 22. TESTS & BENCHMARKS

```vetra
$test: "rgx_aab_pathological_linear" {
    $own CompiledRegex re <- regex_compile_const("(a+)+b", RegexFlags::None);
    $var: str hay <- "a".repeat(100000) + "c";
    $var: Instant t0 <- Instant::now();
    assert(!regex_is_match(&re, &hay));
    assert(t0.elapsed() < Duration::from_millis(5));
}

$test: "rgx_leftmost_first_equals_pikevm" {
    # Differential test: CDA vs the PikeVM oracle must return identical spans and captures
    for (case in corpus("rgx_cases")) {
        $own CompiledRegex re <- await regex_compile(case.pat, case.flags, RegexLimits::default()).unwrap();
        assert_eq(find_divergent(&re, &case.text), find_pikevm(&re, &case.text));
    }
}

$test: "rgx_lazy_vs_greedy_priority" {
    $own CompiledRegex g <- regex_compile_const("a+(a*)", RegexFlags::None);
    $own CompiledRegex l <- regex_compile_const("a+?(a*)", RegexFlags::None);
    assert_eq(regex_captures(&g, "aaaa").unwrap().get(1), Some(""));      # a+ is greedy: takes all four, (a*) is empty
    assert_eq(regex_captures(&l, "aaaa").unwrap().get(1), Some("aaa"));   # a+? takes 1 'a', (a*) takes the rest
    assert_eq(regex_find(&g, "aaaa"), Some(MatchSpan { start: 0u64, end: 4u64 }));
}

$test: "rgx_empty_match_advances" {
    $own CompiledRegex re <- regex_compile_const("x*", RegexFlags::None);
    assert_eq(regex_find_iter(&re, "aa").count(), 3u64);                  # positions 0, 1, 2
}

$test: "rgx_chunk_boundary_match_streamed" {
    # a match split across two chunks is emitted exactly once, in order
    assert_eq(stream_matches("\\d{6}", ["12", "34", "56"]), [MatchSpan { start: 0u64, end: 6u64 }]);
}

$test: "rgx_backref_requires_bounded_mode" {
    assert_eq(await regex_compile("(a)\\1", RegexFlags::None, RegexLimits::default()),
              Err(RegexError::from_engine(RegexEngineError::ERR_RGX_UNSUPPORTED_FEATURE)));
}

$bench: "rgx_literal_alternation_teddy_1gib"(iterations: 5, warmup: 1)  { /? GB/s on 16 literals, target >= 8 GB/s on AVX2 ?/ }
$bench: "rgx_lazy_dfa_logline_1gib"(iterations: 5, warmup: 1)           { /? GB/s, target >= 1 GB/s per core ?/ }
$bench: "rgx_pikevm_captures_1mib"(iterations: 20, warmup: 3)           { /? MB/s with 8 captures ?/ }
$bench: "rgx_divergent_simd_vs_pikevm"(iterations: 20, warmup: 3)       { /? speed-up for a+a+b on 1 MiB runs ?/ }
```

```vetra
$test: "rgx_cda_kbomb_seven_states" {
    $own CompiledRegex re <- regex_compile_const("(?:a|b)*a(?:a|b){20}", RegexFlags::None);
    assert_eq(regex_program_states(&re), 7u32);                       # states proportional to the pattern (RGX-CDA-02); a DFA needs 2^21
    $var: str ok <- "ab".repeat(524288u64);                            # 1 MiB; character 21 from the end is 'b'
    assert(!regex_is_match(&re, &(ok + "")));                          # linear time, no state growth (TV-KB20 family)
    assert(regex_find_traced(&re, &ok, FlushMode::On).forks_live_peak <= 21u64);
}

$test: "rgx_counting_state_is_one_counter" {
    $own CompiledRegex re <- regex_compile_const("a{4294967294}", RegexFlags::None);   # one counting state, one counter word
    assert_eq(regex_program_states(&re), 3u32);
    assert_eq(regex_find(&re, "aaaa"), None);
}

$test: "rgx_flush_off_equals_flush_on" {
    for (case in corpus("rgx_tv_flush")) {
        $own CompiledRegex re <- (await regex_compile(case.pat, case.flags, RegexLimits::default())).unwrap();
        $var: SearchTrace on <- regex_find_traced(&re, case.text, FlushMode::On);
        $var: SearchTrace off <- regex_find_traced(&re, case.text, FlushMode::Off);
        assert_eq(on.result, off.result);
        assert(on.forks_live_peak <= off.forks_live_peak);
    }
}

$test: "rgx_parallel_equals_sequential" {
    $own CompiledRegex re <- regex_compile_const("ab+c", RegexFlags::None);
    $var: str hay <- "xabbbbcxabc";
    $var: ParallelPolicy pol <- ParallelPolicy { mode: ParallelMode::Require, min_clones: 4u32, max_clones: 4u32, min_parallel_bytes: 0u64, chunk_bytes: 4096u64 };
    assert_eq((await regex_find_all_parallel(&re, &hay, pol)).unwrap(), regex_find_iter(&re, &hay).collect());   # TV-P03
}

$bench: "rgx_cda_linear_scaling"(iterations: 5, warmup: 1)   { /? time over L = 2^10 .. 2^26 fits a * L + b; counters within RGX-CDA-06 ?/ }
$bench: "rgx_kbomb_k20_64mib"(iterations: 5, warmup: 1)       { /? (a|b)*a(a|b){20}: 7 states, flush on versus off ?/ }
$bench: "rgx_find_all_parallel_1gib"(iterations: 3, warmup: 1) { /? scaling with 1, 2, 4, 8, 16 clones; repair ratio ?/ }
```

- **Conformance additions**: the suite of the rule book now has 860 vectors (Section 10 there: 94 parallel/clone vectors, 334 Python-compat vectors, 83 counting and recurrent-memory vectors with 8 budget vectors, 23 flush-trace vectors, 30 k-bomb vectors) and the properties RGX-TST-24..30 (clone-count invariance, fault injection, counting oracle, flush equivalence, linear-work law, dialect conformance).
- **Fuzzing**: `$fuzz` the parser with grammar-aware mutation, and differential-fuzz the CDA against the PikeVM oracle and (for the common subset) against RE2 and Rust `regex` reference outputs recorded as golden files; assert no panic, no allocation beyond limits, identical spans.
- **Coverage**: every `$state_regex_*` transition of `regex_automaton_fsm`, every `AsyncRegexEngineFSM` edge (including `cost_threshold_tripped`), every transition of `regex_clone_coordinator_fsm` (C01..C16), `regex_clone_fsm` (K01..K09) and `regex_fork_fsm` (X01..X08).

# 23. COMPLETE `$export` (ADDITIVE BLOCK FOR CHAPTERS 16-22)

```vetra
$export: {
    $enum: { RegexFlags, RegexEngineError, ParallelMode, FallbackPolicy, VerifyMode, DegradeReason, FlushMode };
    $struct: { RegexLimits, MatchSpan, ParallelPolicy, ParallelStats, SearchTrace, $vrm_entry,
               $state_rcoord_idle, $state_rcoord_scaling_up, $state_rcoord_running, $state_rcoord_draining,
               $state_rcoord_scaled_down, $state_rcoord_faulted, $state_rcoord_fallback,
               $state_rclone_spawned, $state_rclone_warming, $state_rclone_working, $state_rclone_draining, $state_rclone_terminated,
               $state_fork_spawned, $state_fork_stepping, $state_fork_flushed, $state_fork_accepted,
               $state_crl_idle, $state_crl_armed, $state_crl_running, $state_crl_cancelled, $state_crl_exhausted, $state_crl_flushed,
               $state_bt_idle, $state_bt_armed, $state_bt_exploring, $state_bt_backtracking, $state_bt_accepted, $state_bt_failed, $state_bt_bailed_out, $state_bt_flushed,
               $state_learner_idle, $state_learner_collecting, $state_learner_validating, $state_learner_admitting, $state_learner_ranking, $state_learner_publishing, $state_learner_backoff,
               $state_trial_idle, $state_trial_watching, $state_trial_racing, $state_trial_cda_won, $state_trial_alt_won, $state_trial_alt_bailed, $state_trial_cancelled, $state_trial_flushed,
               $state_conv_idle, $state_conv_compiled, $state_conv_running, $state_conv_backtracking, $state_conv_accepted, $state_conv_failed, $state_conv_bailed_out, $state_conv_flushed,
               ComputeProfile, CostWeights, FrozenSetInfo };
    $fn: {
        regex_compile, regex_compile_const, regex_is_match, regex_find, regex_find_at,
        regex_captures, regex_find_iter, regex_replace, regex_split, regex_find_stream,
        regex_find_all_parallel, regex_is_match_parallel, regex_replace_all_parallel, regex_split_parallel, regex_find_batch_parallel,
        regex_find_traced, regex_program_states, frozen_set_info, frozen_set_verify
    };
    $stmac: { regex_clone_coordinator_fsm, regex_clone_fsm, regex_fork_fsm, regex_crl_fsm, regex_bt_fsm, regex_learner_fsm, regex_trial_fsm, regex_conv_fsm };
}
```

# 25. SELF-CLONING AND SELF-GRACEFUL DEGRADATION (PARALLEL PROCESSING OF LARGE INPUT)

The engine may **clone itself** for one compiled pattern (`CompiledRegex`, `PatternSet`) to scan a large haystack, many haystacks or a stream in parallel, and the clones **degrade themselves gracefully** under load, OS pressure and faults. The normative text is Section 13 of [`regex-rules.md`](../others/regex-rules.md) (rules `RGX-CLONE-01..58`); this chapter is the engine-side architecture. **Hard invariant (RGX-CLONE-02):** matches, spans, captures, order, errors and diagnostics are identical to the single-clone sequential run for every clone count `1..N` and every partition.

## 25.1 What a clone is

- **Shared immutable program** (the host image held once per host by the singleton `$vetra_host_ctrl`): AST facts, NFA and counting instructions, UTF-8 automata, byte classes, prefilters, DFA seed tables. Mapped **read-only** into every clone (RGX-CLONE-05).
- **Per-clone mutable state**, private: the CDA's non-divergent set `N` and volatile recurrent memory `V` (`n_div * k` words), capture arrays, RM interned data, capped lazy-DFA tables, scan cursors, memo of chunk-local searches, output buffer; carved from a slab of `$clone_warm_pool`, in `$vmem.$tier0_cache` / `$tier2_dram` (haystack views in `$tier2_dram` or a `$tier5_storage` mapping), `secure_zero`ed on despawn (RGX-CLONE-06).
- **Copy-on-write from the host singleton**: DFA seed pages and zero templates are mapped shared and copied on first write (`__vetragot__` re-anchor); creation is a pointer flip (RGX-CLONE-07).
- **Cache rule**: per-clone private caches over a frozen seed; a sharded shared mutable cache is forbidden (it would need atomics on the fill path and make cache ids, clear counters and thrash decisions schedule-dependent); states cross clones only by canonical identity; harvest at scale-down publishes a new immutable seed epoch by one atomic release store (RGX-CLONE-08, RGX-CLONE-09).
- **Creation is ASYNC**: a lock-free request to `$vetra_host_ctrl`, a `$handle`, a warm-pool lease; the coordinator never waits. The only gates on the path are the existing `__pipeline__` waitlist slot commit and the `$stmac` state-pointer commit; the user never touches `__pipeline__` (RGX-CLONE-10).

## 25.2 Partitioning

Chunks `[c_i, c_{i+1})`; a match belongs to the chunk that contains its start (RGX-CLONE-18). Cuts: scalar boundaries in text mode (moved forward, never inside a scalar), any byte in `(?-u)` byte mode (RGX-CLONE-19); preferred cuts after `\n` for line-closed programs, at non-word gaps for `\b`, leaving `ctx_back` bytes for look-behind (RGX-CLONE-20); context bytes are real in shared mode, copied in copy mode (RGX-CLONE-21); `chunk_bytes = clamp(align_up(max(ceil(n / (clones * oversubscribe)), min_chunk_bytes), 64), min_chunk_bytes, max_chunk_bytes)` (RGX-CLONE-22); run-out and overlap windows `max_len - 1 + ctx_ahead` for bounded programs (RGX-CLONE-23).

## 25.3 Algorithms that keep leftmost-first correct

1. **Memoised pure search with ordered merge and repair (`find_all`).** `Search(p, adv)` is a pure function; each clone runs the chunk-local iteration and records every call as a memo interval; the coordinator runs the sequential iteration of RGX-SEM-07 and answers each `Search` from the memo by the interval lemma (hit) or computes it itself (miss = repair). A match from an earlier chunk that extends into the next suppresses matches that start inside it, the earliest start wins, ties follow the leftmost-first priority, empty matches follow RGX-SEM-07 (default) or the `must_advance` rule of the Python dialect (RGX-CLONE-24..27). Truncated or lost traces are always completed by the coordinator.
2. **Speculative DFA state-transition composition** (parallel prefix) for `is_match`, `shortest_match`, the end of the first match and `PatternSet`: chunks run from the start-state classes and speculated boundary states as lanes, maps over canonical states compose associatively, coalescence at checkpoints repairs mismatches (RGX-CLONE-29); with the CDA the composed object is a configuration `(N, V)` and is allowed only for small programs (RGX-CDA-27).
3. **Overlap windows** for bounded `max_len`, **reverse start recovery** by the reverse CDA across chunk boundaries (RGX-CLONE-23, RGX-CLONE-32), **multi-haystack batches** (embarrassingly parallel, results in input order, RGX-CLONE-31) and **streaming** with resumable per-chunk state and an ordered, finality-checked emission in the coordinator (RGX-CLONE-33).

**Parallel-safe**: regular programs on the CDA, `LeftmostLongest`, captures (resolved per accepted match), context assertions with real or copied context, `PatternSet` of FSA members, the Python dialect. **Must degrade to one clone** (RGX-CLONE-15): back-references; RM programs unless `rm_poly` with a budget that cannot be exhausted (RGX-RMM-20); `\G`; constructs the rule book rejects; context-dependent anchors without context bytes; forced `Engine::RecurrentMemory` and ReDoS-guarded runs; sizes below the threshold.

## 25.4 Policy, triggers and graceful degradation

`ParallelPolicy` (Section 18): `min_clones`/`max_clones`, `min_parallel_bytes = 4 MiB`, chunk size rule, per-tenant cap `tenant_max_clones`, `clone_memory_budget = 16 MiB`, `priority` (PB-FCFE queue), `idle_timeout_ms`. Triggers: input size, `$tc` telemetry (`os_pressure`, ring fill, `dq_dt`), queue depth; the **elastic pool formula** `clones = min(Pool_max, Pool_base * 2^ceil(log2(Depth / theta)))` (RGX-CLONE-41). **Scale-down protocol** (RGX-CLONE-45): stop accepting chunks; finish or checkpoint at a safepoint; hand results and memo to the coordinator; release `$vmem` tiers and caches; terminate. **OS pressure -> one clone** (`$tc` giveaway, RGX-CLONE-47); **idle timeout** with the anti-thrash hysteresis `$clone_despawn_solo_wm = 0.25` over `$clone_despawn_cooldown_ms = 500` (RGX-CLONE-46); **fault**: a lost clone's chunk is idempotent and re-run, at most 2 times, then done by the coordinator; **catastrophic** fault: deterministic synchronous fallback on one clone in lock-step from the current position (RGX-CLONE-48, RGX-CLONE-49); **cancellation** propagates and delivers the ordered prefix (RGX-CLONE-50); **no result loss** (RGX-CLONE-51).

## 25.5 State machines and diagnostics

`regex_clone_coordinator_fsm` (idle -> scaling_up -> running -> draining -> scaled_down, plus faulted and fallback; rule book 8.8) and `regex_clone_fsm` (spawned -> warming -> working -> draining -> terminated; 8.9) integrate with `regex_ladder_fsm` (one instance per `Search` call inside a clone), `regex_stream_fsm` (one in the coordinator for stream jobs) and `AsyncRegexEngineFSM` (the job's waitlist slot). Each state is its own `$struct: $state_*` (E4001). Failures are the new `RegexEngineError` members of chapter 19 (overflow band `E1-929000000..`).

# 26. THE COUNTING DIVERGENT AUTOMATON (CDA), THE VOLATILE RECURRENT MEMORY AND IMMEDIATE FLUSH

Normative text: Sections 7.10, 7.14 and 7.15 of the rule book (`RGX-RMM-*`, `RGX-CNT-*`, `RGX-CDA-*`, `RGX-CDA-FLUSH-*`). Owner redesign: *the number of states is proportional to the pattern, the time to parse a target is `O(len(target))` and the space is `O(n(div_States) * k)` for `n(div_States)` divergent states each doing `k` parallel steps instead of backtracking*.

> **PENDING CONVENTION (R3-RGX-31)**: lazy DFA kept as a capped optional accelerator versus removed from the ladder (default: capped accelerator, `4 * m + 8` states). **PENDING CONVENTION (R3-RGX-32)**: `k_max = 64` fork groups and the capture scheme (Trace default, Slots alternative). **PENDING CONVENTION (R3-RGX-21)**: "recurrent memory" is realised as the volatile memory of live forks. **PENDING CONVENTION (R3-RGX-26)**: bounds are written `{100000}` / `{100_000}`. All logged in `.dmp/.oth/round3/pending-decisions.md`.

## 26.1 States proportional to the pattern

One state per AST node (`m_cda <= 2 * |AST| + c0`); every repetition `X{m,n}`, `X+`, `X*`, `X?` is **one divergent state `S_j`** with a mandatory `catch_counter` (no per-count copies, no subset construction on the default path, no per-history states). `a{4000000000}` costs one counter; `(a{1000}){1000}` costs two counting states. The lazy DFA is only a **capped optional accelerator** (`4 * m + 8` states, then permanently disabled; PENDING R3-RGX-31); the one-pass analysis obeys the same cap; the start of a match is found by the **reverse CDA**. The PikeVM is the oracle, not an engine.

The owner's bomb `(a|b)*a(a|b){20}` needs `2^21` DFA states; the CDA has **7 states** for every `k` of `(a|b)*a(a|b){k}` (Section 10.14 of the rule book: 60 vectors for `k = 1..30`).

## 26.2 Counting, greedy exits as forks, no backtracking

`S_j` increments `catch_counter` once per completed match of the body and takes **no transition before the counter reaches `m`**; `+` is `{1,inf}`, `*` is `{0,inf}`, `?` is `{0,1}` and an unbounded counter saturates at `m`. A greedy state consumes its run first; **only at the state transition** its up-to-`k` exits (counters `c` in `[m, reached]`) become divergent continuation forks. **Normative realisation (RGX-BMB-08): the continuation of exit `c` is spawned at the frontier as the scan reaches its exit offset**, all threads are at the same offset, equal futures merge at every step, and a continuation such as `.*` costs `O(m_nd)` per byte, not `k` times that; the behind-the-frontier SIME lane form (forks reading their own offsets) is an optional accelerator for continuations with `max_len <= 4096`; each fork carries its priority rank; the highest-priority fork that reaches the accepting state wins; **lazy** ranks ascend; **possessive/atomic** keep one fork; nested counters re-initialise per outer iteration and compose by lexicographic rank (RGX-CDA-14). Fork windows and tiers are replaced by this single pass (RGX-CDA-15).

## 26.3 The volatile recurrent memory and fork forms

The live forks of all divergent states are the **volatile recurrent memory** `V`: short, precise, updated at every match step, bounded by `n_div * k` fork groups. A fork group is up to 64 counters in one word. Forms: **interval** `(c_lo, c_hi, stride)` = `O(1)` words (`a{100000}`, `+`, `*`), **bit set** = `ceil(span / 64)` words (the `k`-th-from-last family; one lock-step shift advances all counters), **list** (variable-width bodies, explicit ranks). `k_static(S_j)` is computed at compile time in closed form (RGX-BMB-05): **dense** entry (the state is entered at every position: `a{100000}`, `[ab]{5,100000}c`) and **once** entry (`\\Aa{100000}`) are interval forms with `k = 1`; **sparse** entry (`\\b\\w{5,100000}`, the `(a|b)*a(a|b){k}` family) is a bit set of `ceil(span / 64)` words; variable-width bodies are lists of `|e| * (n_b + 1)` entries. The rejection threshold is `k_hard = 65 536` words or entries (`k_max = 64` is only the lane width); in `StrictLinear` a program outside the linear class is rejected with `ERR_RE_SIZE_LIMIT_EXCEEDED`, in `Budgeted` mode it runs under `cost_budget` / `memory_budget` with deterministic exhaustion; never exponential, never backtracking (RGX-CDA-09..13, RGX-CDA-24, RGX-CDA-25). Back-references, look-around, conditionals, atomic and possessive constructs use the **same fork mechanism** with the extra fork fields (capture signature, look-around verdict): the recurrent-memory matcher (RM mode, rung 8).

```vetra
$struct: $vrm_entry {                # one fork (48 bytes), RGX-CNT-10
    u32 pc;  u64 pos;  u32 c_lo;  u32 c_hi;  u8 dir;  u8 stride;  u64 run_end;
    u32 sig;  u32 verdicts;  u32 rank;
}
```

## 26.4 Immediate flush on fail

The instant a fork cannot take its next transition on the current input scalar it is **flushed at that step**: its entry in `V` is freed, its lane is compacted away and it is never advanced again (no deferred sweep). Per-byte work is `O(live forks + m_nd)`, the high-water mark is `<= n_div * k`, and when all forks of a divergent state are flushed the state dies and releases its counter and fork words (RGX-CDA-FLUSH-01, -02). Also flushed at once: forks of lower priority than an accepted fork, forks whose future is identical to a higher-priority fork's (merged), possessive/atomic forks on fail (-03). Flush decisions are pure functions of (program, haystack, position, ranks): identical for every lane width, platform and clone count; ranks are never renumbered by stable compaction; flush never changes a result (tested against a no-flush oracle, RGX-TST-28). Captures of a flushed fork are discarded, RM cost is credited (`cost_net = work + W * (created - flushed)`), a clone's flushed forks never cross a chunk boundary and the stream carry holds live forks only (-05..-08). Counters: `forks_spawned`, `forks_flushed_fail`, `forks_flushed_dominated`, `forks_flushed_lower_priority`, `forks_live_peak` (-11).

State machine of one fork, `regex_fork_fsm` (rule book 8.10; each state its own `$struct: $state_*`, E4001):

```vetra
$struct: $state_fork_spawned  { u32 fork_id; u32 parent_state_id; u32 counter; u32 rank; u64 offset; }
$struct: $state_fork_stepping { u32 fork_id; u32 pc; u64 offset; u32 rank; }
$struct: $state_fork_flushed  { u32 fork_id; u8 reason; }
$struct: $state_fork_accepted { u32 fork_id; u64 end_offset; u32 rank; }
# transitions: spawned -> stepping (lane_assigned), spawned -> flushed (fail_on_spawn), stepping -> stepping (step_ok),
# stepping -> flushed (step_failed | lower_priority | merged | cancel), stepping -> accepted (reached_accept)
```

## 26.5 Complexity and captures

> **Round 3 (blow-up register fixes, rule book 7.16)**: iteration without rescan for bounded and **counter-free** unbounded programs (backward all-matches mode, RGX-BMB-02) and a forward rescan budget `4 * L + 4096` for every other program (RGX-BMB-03), `origin`-based start recovery, `k_hard`/`W` acceptance, exits at the frontier, single-pass prefilter only, hard cap on eager DFAs (`8 * m + 64` states), per-job RM budgets with `pyre` opt-in, monotone cost, `O(len)` capture trace, output limits, grapheme-safe cuts. See `regex-rules.md` Sections 7.16 and 15.

| Quantity | Bound |
| :-- | :-- |
| time, fixed pattern in the linear class | `O(L)` for one search **and for the whole iteration family** (`find_all`, `replace_all`, `split`, `captures_all`: bounded programs by the overshoot bound, unbounded **counter-free** regular programs by the backward all-matches mode; every other program, e.g. unbounded programs with counted repetitions, RM constructs, `\\G`, `\\X` and streams, has the budgeted guarantee `<= 5 * L` reads or `ERR_RE_COST_BUDGET_EXCEEDED`, RGX-BMB-01, 02, 03): at most `L * W` word operations with `W <= max_work_per_byte = 65 536` (RGX-BMB-07); per byte `O(live forks + m_nd)` |
| space | `O(m + n_div * k)` words, independent of `L` and of the repetition bounds; high-water `<= n_div * k` fork groups |
| compile | `O(|pattern|)` states, no expansion |
| captures (`Trace`, default) | extra `O(len(match) * log len(match) * (m_nd + n_div * k))` time, `O((m_nd + n_div * k) * log len(match) + groups)` space; `Slots`: per-fork capture delta of the groups inside the body, capped by `capture_cap` |
| RM mode | `O(L * (m_nd + n_div * k) * sigs)` under `cost_budget`, `memory_budget` |
| capped DFA accelerator | `O(L)` time, `O(m * stride)` space |

Captures (RGX-CDA-20, RGX-BMB-15): the forward CDA with rank-only forks and `origin` tracking finds the match and its start (no reverse scan, RGX-BMB-04); the captures are recovered by a **checkpointed parent-pointer trace**: one replay of `[s, e)` keeps the ordered live lists at checkpoints every `ceil(sqrt(len))` positions, the winning chain is followed backwards segment by segment (each segment recomputed from its checkpoint) and only `Save` instructions on the chain are read: **time `<= 2 * len(match) * W` = `O(len(match))`, space `O(sqrt(len(match)) * W + groups)`**. The PikeVM thread-slot memory `O(m * slots)` is not in the default path. PENDING R3-RGX-48 (`sqrt` space adopted over `O(len log len)` time).

## 26.6 The companion reverse lane (CRL), lazy tail-only assistance for iteration

Normative text: Section 7.17 of the rule book (`RGX-CRL-01..22`, machine `regex_crl_fsm`, Section 8.11). The CRL is an **optimisation on top of the backward all-matches mode** (RGX-BMB-02), for the same programs only: counter-free, unbounded-overshoot regular programs on in-memory haystacks (never streams; never counted, RM, `\G`, `\X` programs). Where `a+b|a`, `x*y|x`, `(a|b)*c|a` make a forward iteration reread the overshoot, the main lane **arms the lane lazily**: after a reported match, when `rescan > crl_theta_k * adv + crl_c_k` (defaults `2` and `4096`, multiplied by `4^k` for the `k`-th arm, at most 3 arms) and `L - pos >= crl_min_remaining = 262 144`, and the unified budget check passes (`rescan + crl_planned + 2 * (L - pos) <= 4 * L + 4096`). The lane runs the right-to-left recurrence over the **overshoot-prone tail only** (the states reachable from an unbounded loop that sits in a higher-priority alternative followed by a mandatory element, with a lower-priority alternative that can match), publishes block summaries `(epoch, block)` through lock-free SPSC rings (`demand`, `cancel` main to lane; `summary`, `exhausted`, `failed` lane to main), and the main lane **resolves** a thread that enters the tail by a lookup `B_p[interface]` (undefined: flushed at once; defined: a pending candidate), so the tail is never scanned forward. The switch-over happens at the **logical tick** `t_star = t_arm + ceil((L - pos_arm) / crl_speed)`, so counters, budget errors and results do not depend on lane speed. The main lane **cancels** (and the lane stops at the next block boundary and flushes its checkpoints, tables and tail forks at once, ready and zero-filled for the next haystack) when the overshoot has subsided (16 matches within the thresholds), when `L - pos < crl_min_remaining`, when the budget check would fail, or on an external cancel or scale-down. **The CRL gives no asymptotic gain over the eager backward mode** (the dependency is sequential: the lane must reach the left end of the needed region first); its gains are memory (tail states only), laziness and early cancellation. Statistics: `crl_started`, `crl_blocks_demanded`, `crl_cancelled`, `crl_flushed_bytes`.

```vetra
$struct: $state_crl_idle      { u64 generation; }
$struct: $state_crl_armed     { u64 epoch; u64 pos_arm; u64 planned_charge; }
$struct: $state_crl_running   { u64 epoch; u64 block; u64 blocks_total; u64 bytes_processed; }
$struct: $state_crl_cancelled { u64 epoch; u64 below_block; u8 reason; }
$struct: $state_crl_exhausted { u64 epoch; u64 blocks_held; }
$struct: $state_crl_flushed   { u64 epoch; u64 flushed_bytes; }
# idle -> armed (crl_arm) -> running (demand_received) -> exhausted (all_blocks_done) | cancelled (cancel_received, lane_failed)
# exhausted -> flushed (release) | cancelled; cancelled -> flushed (flush_done); flushed -> idle (return_to_pool)
```

# 27. PYTHON `re` COMPATIBILITY DIALECT AND THE RECURRENT-MEMORY MATCHER

- `Dialect::PythonRe` (flag `RegexFlags::PythonRe`, bit `0x80000`; module `$std::regex::pyre` of the library) switches **every** difference of the rule book's comparison table 11.1 to CPython `re` 3.13 behaviour (`$` before a final newline, `\Z` = absolute end, empty matches adjacent to the previous match reported with the `must_advance` rule, only `(?P<n>..)`, unknown ASCII-letter escapes are errors, global inline flags only at the start, `re.A I L M S X U DEBUG`, `\p \X \G \K \R \h \Q` not recognised, fixed-width look-behind, atomic/possessive (3.11), conditionals `(?(id)yes|no)`, CPython class definitions and case folding, template syntax, `split`/`findall` shapes, `escape`, Match API with code point offsets, `pos`/`endpos`, `re.error` mapped to the existing `RegexError` variants). Rules `RGX-PYC-01..32`; 334 vectors generated by running CPython 3.14.4 (`P`, with `P14` for 3.14-only rows); deviations D1-D10. The dialect runs on the **same CDA core**; back-references, look-around, conditionals, atomic and possessive constructs are RM constructs.
- **Recurrent-memory matcher (RM)** replaces the bounded backtracker (aliases in rule book 7.10.1): the same fork mechanism with the capture signature and look-around verdict as extra fork fields, **cost budget** (`cost_budget`, units = entry updates + 4 per allocation, credited on flush) and **memory budget** (`memory_budget`, live bytes), deterministic exhaustion (`ERR_RGX_COST_BUDGET_EXCEEDED`, `ERR_RGX_MEMORY_BUDGET_EXCEEDED`), no partial results, volatile memory tiered in `$tier0_cache` / `$tier2_dram` / `$tier4_zram`, whole-haystack per clone (never chunk-split unless `rm_poly` and a non-exhaustible budget). Old names (`Backtrack`, `backtrack_steps`, `backtrack_depth`, `step_budget`, `ERR_RE_STEP_BUDGET_EXCEEDED`, `ERR_RE_BACKREF_DEPTH_EXCEEDED`, `RGX-BKT-*`) remain valid aliases.

# 28. ADAPTIVE LIMITS: k, SPAWN, WORK CEILING, LOOK-AHEAD AND STREAM WINDOWS

Normative text: Sections 7.18-7.22 of [`regex-rules.md`](../others/regex-rules.md) (`RGX-AK-*`, `RGX-AS-*`, `RGX-AW-*`, `RGX-LKA-*`, `RGX-SWL-*`). The fixed limits of the first revision are **functions of declared parameters**; the dividing line is determinism.

- **Adaptive `k` (BOMB-12, RGX-AK).** Compile time: `rho = min(1, M_fork / sum_j(e_j * k_static_j), W_fork / sum_j(k_static_j))` with `M_fork = memory_budget - M_aux` (`M_aux = 16 * ceil(sqrt(L_decl * m)) + 8 * 4096 + 2^20 + M_lka`: backward mode, companion lane, look-ahead checkpoints, trace, output) and `W_fork = w_cap - (c1 + 4 * leaves)`; `k_cap_j = ceil(rho * k_static_j)`; `StrictLinear` accepts iff `rho = 1`. Run time: `k_eff_j` starts at `min(k_cap_j, max(1, ceil(min(span_j, L_chunk) / 64)), lanes)`, **doubles** when the live demand reaches `3/4` of the capacity and **halves** after `4096` scalars below `1/8` (hysteresis); `k_eff` is capacity only, results never depend on it. **Determinism rule:** everything that can change a result or an error is a function of declared values and logical counters; measured hardware (cores, SIMD width, free memory, clock) changes speed only. `$std::regex::calibrate` (outside the engine) turns measurements into plain option values that the caller passes in.
- **Adaptive spawn (BOMB-18, RGX-AS).** `clone_cap = clamp(1, min(C_pay, C_mem, C_cpu, C_fair), C_hard)`; payoff model `C_pay = floor((1 + sqrt(1 + 4 * n * w * (1 - rho) / (mu * (S + G)))) / 2)` with `S = 2^20 + M_clone / 16`, `G = 2^16`, `mu = 2`; weighted max-min fairness over tenants (weights `(1 + priority / 32)` discounted by recent usage); token buckets 8 / 64 / 256 spawns per second (job / tenant / host); start with the minimum useful clones, **grow** by doubling, **shrink** by the scale-down protocol, hysteresis `as_hold = 8`, `as_cooldown = 16`. **Unlike `k`, measured load and hardware may drive the limit** because the clone count never changes a result; a spawn denial degrades to fewer clones and never raises an error.
- **Adaptive work ceiling (BOMB-34, RGX-AW).** `w_cap = work_budget_units / target_size` (default `65 536`); `StrictLinear` accepts iff `W <= w_cap`; `Budgeted` runs under `search_work_budget = w_cap * (L + 1) + 4 * w_cap` with the deterministic `ERR_RE_COST_BUDGET_EXCEEDED`; pure literal alternations are exempt (Aho-Corasick).
- **Look-ahead checkpointing (BOMB-35, RGX-LKA).** A mode of the companion reverse lane: the right-to-left reverse state `R_p` of the look-ahead body is checkpointed at block boundaries (`nb * |A|` bits) and one block of verdict bits is recomputed on demand: **time `<= 2 * L * W_A`, space `2 * sqrt(L * |A|)` bits** (`bp = sqrt(L * |A|)`); `r` look-aheads: `2 * sqrt(r * L * sum|A_i|)` bits.
- **Stream window lane (BOMB-36, RGX-SWL).** Counter-free streams are processed in windows defined by **stream positions** (never by delivery chunks): the companion lane runs right to left over the buffered window; a window slides only when it advances by at least half its size; total work `<= 4 * consumed * W + 2 * Wn * W`; the window size adapts from the observed overshoot ratio with hysteresis; every other stream program keeps the budgeted route.

# 29. THE FROZEN LANE: SCOPED BACKTRACKING FOR CATALOGUED SHAPES

Normative text: Section 7.23 and machine `regex_bt_fsm` (Section 8.12) of the rule book (`RGX-FRZ-01..20`). **Owner instruction:** a frozen class of patterns that explode the counting divergent automaton (large sparse `k_static`, for example `(a|b)*a(a|b){5000}`) but run cheaply on backtracking; for them the same compiled FSA is run by a sequential backtracking executor with **backward state transitions** (choice-point stack, trail of undo records), **no divergent forks, no `k` parallel steps, no pipelining, no companion reverse lane**, with a volatile memory (failed-state memo, run cache) and a recurrent memory (persistent cache of pure facts across target strings). **This is a scoped override of "no backtracking anywhere": backtracking exists only here.**

- **Class and classifier (RGX-FRZ-02, 03).** Frozen-eligible iff: no nested unbounded loops; every unbounded loop body is an unambiguous code (prefix-code alternation or single tokens); no consecutive unbounded loops with overlapping first sets; alternations inside loops have disjoint `FIRST_{k_la}`; no counted multi-token body; at most `u_max = 6` unresolved choices outside loops; back-references only over bounded groups. This excludes every EDA/IDA structure (the Weber-Seidl criteria), so `(a+)+$`, `(a|aa)+$`, `(x+x+)+y`, `(?:a|ab|abc){2000}` are **never** frozen. The classifier is conservative: it may reject a cheap pattern, it never accepts an exponential one.
- **Cost model and routing (RGX-FRZ-04).** `C_cda = (L + 1) * W`, `C_bt = (L + 1) * beta` with `beta = 2^{u_out} * (c_b + m_det + 2 * m_memo)`; route iff `gamma * beta <= W`, `beta <= w_cap` and the shape is in the **frozen catalog** (immutable, versioned, hash-consed shape signatures: class symbols by Venn pattern, counted bounds by magnitude class); all inputs declared or static, never measured.
- **Bail-out (RGX-FRZ-12).** Logical step budget `bt_budget = ceil(4 * beta * (L + 1)) + 4 * beta`; on exceeding it the lane abandons at that step deterministically and the **CDA runs the search from scratch**: total cost `<= bt_budget + C_cda`.
- **Memory (RGX-FRZ-09..11).** Volatile: failed-state memo (interval form for runs), run cache, flushed at the end of each search. Recurrent: per-program persistent cache of pure facts `(state, length, digest)` of closed sub-programs, exact bytes up to 64 bytes, keyed 128-bit digest above (collision probability `<= Q * N / 2^128`), deterministic logical-clock eviction, invalidation by `program_hash` / `limits_hash` / `catalog_version`, per-tenant isolation, per-clone private view over a frozen seed; cache state never changes a result or error (`bt_steps` is charged as if every lookup missed, `bt_steps_saved` reports the saving).
- **Integration.** Self-clone: not chunk-splittable (one clone per haystack, batches may use clones). Python dialect: native (`(a|b)\1` frozen, `(\w+)\s\1` not). Machines: `regex_bt_fsm` (idle, armed, exploring, backtracking, accepted, failed, bailed_out, flushed) and the coordinator events `frozen_route`, `bt_bailout`. Diagnostics: `ERR_RGX_NOT_FROZEN`, `ERR_RGX_CATALOG_VERSION` (overflow band). Statistics: `frozen_routed`, `bt_steps`, `bt_bailouts`, `rm_cache_hits`, `rm_cache_evictions`, `rm_cache_bytes`.

> **PENDING CONVENTION (R3-RGX-60)**: is backtracking allowed beyond FROZEN patterns? Default **NO**. **PENDING CONVENTION (R3-RGX-61, R3-RGX-62)**: defaults and the catalog-only routing. **PENDING CONVENTION (R3-RGX-54..59)**: adaptive-k and adaptive-spawn defaults, machine-dependent limits (not implemented), admission control, timing side channel. Logged in `.dmp/.oth/round3/pending-decisions.md`.

# 30. THE FROZEN SET WITH ONLINE LEARNING

Normative text: Section 7.24 of [`regex-rules.md`](../others/regex-rules.md) (`RGX-LRN-01..40`); machines `regex_learner_fsm` (8.13, `RGX-FSM-27`) and `regex_trial_fsm` (8.14, `RGX-FSM-28`). **Owner clarification (2026-11-14):** the set is *frozen from users* (they cannot edit it or slow the engine through it), while the engine **continuously learns** which fragments run cheaper on backtracking, certifies them, ranks them (PageRank style), and routes to the backtracking lane **at pattern start**. Backtracking is allowed only for frozen-set fragments (seed, learned, tenant-private) and the bounded trial.

- **Snapshot (RGX-LRN-02..05).** Immutable, versioned, signed image `header, entries sorted by fragment hash (<= 4 KiB each), hash index, signature`; Merkle root over `SHA-256(0x00 || entry)` leaves; readers pin an epoch and get it through an **RCU atomic pointer swap**; only the **learner** (internal, sandboxed, low priority) publishes epoch `N + 1`; a replayed, forked, tampered or unsigned image is dropped (`ERR_RGX_SNAPSHOT_INTEGRITY` `E1-929000016`, `ERR_RGX_SNAPSHOT_ROLLBACK` `E1-929000017`, diagnostics only: compile and search never fail or change because of a snapshot error). The seed set (epoch 0) is built into the engine (catalog v1 plus a few `CRL` and `CONV` shapes). Persistence: an atomic file replace through the registered file service; **no SYNC-GATE of its own**.
- **Fragments, not patterns (RGX-LRN-08..11).** An entry stores the **canonical shape** of the sub-automaton where the strategy pays (repetition window for `BT`/`CONV`, overshoot-prone tail for `CRL`, look-ahead body for `CRL_LKA`): classes become Venn symbols, literals length and class membership, counts magnitude classes, commutative alternations sorted. A **keyed Merkle-style hash** (`BLAKE3-128`) of every subtree is computed bottom-up in `O(pattern size)` and probed in the index: **a new pattern is compared with all entries at once**. Three generalisation levels (`L0` exact, `L1` magnitude, `L2` class membership). The stored **certificate** holds the soundness class (from the static analysis), the backtrack degree bound and the simulated and observed cost ratios.
- **Routing and trial (RGX-LRN-12..18).** At compile time a hit plus the whole-program static analysis plus the cost model routes **directly** to the lane (`strategy`, `route_epoch` recorded; re-checked at most once per epoch). For an **unknown** but statically eligible program, when the CDA's logical cost counter reaches `trial_floor = 2^22` units **and** `W >= tau * beta` (`tau = 4`), the **BT lane starts as a race** on a second lane (two-way logical-time messages, first to finish wins in logical time, ties to the CDA, loser cancelled and flushed, results identical; total `<= 2 * C_cda`). A winning run only submits **evidence** (no user bytes); **trial is never proof**: the learner admits only after the static gate (G1), the simulated cost at three sizes (G2), the quorum (G3) and the capacity and rate limits (G4).
- **Safety (RGX-LRN-19..25).** The BT lane **always** runs under `bt_budget` with bail-out to the CDA (also for certified entries). Poisoning defence: per-tenant rate limits, **`k`-anonymity quorum** (`N_q = 3` qualified tenants, `J_q = 8` jobs over 2 epochs, 4 counted jobs per tenant) before the **global** set (until then a **private** set per tenant), sybil resistance by the age floor and by **TrustRank**, deterministic admission delay `PRF mod 8` epochs, quarantine and demotion by bail-out rate (`> 1/16` over `>= 64` uses), removal only by the learner. Privacy: shape-level global set, isolated private sets, leakage `<= 1` bit per fragment per epoch with `k = 3`. Learner limits: 2 % CPU, 64 MiB, throttling; learning never blocks searching.
- **Ranking (RGX-LRN-26..30).** `S = (30 PR^ + 25 U^ + 25 B^ + 10 R + 10 C^) / 100 * (1 - min(1, 16 * bail))` with TrustRank `PR` (damping `0.85`, teleport to seed and quorum-admitted entries mixed with capped usage, 24 fixed iterations in Q32.32 integer arithmetic: bit-identical everywhere), usage, measured benefit, recency decay (half-life 8 epochs), certificate strength; capacity `65 536` entries, eviction to 90 %, 2-epoch probation, seed entries pinned; hot entries in the fastest tier.
- **Determinism (RGX-LRN-31..34).** The learned set changes **speed only**. Budget errors use the **engine-independent model meter** `(p_end + 1) * W(P)` (`p_end` = end of the match or `L`): a BT or CONV run charges as the CDA would have. `learn_mode = Test(seed)` makes the learner a pure function (epochs only by `learner_step`). Volatile and recurrent memories are keyed by the **route** and invalidated when it changes.

# 31. LEARNING THE REVERSE LANES (STRATEGY TAGS, EAGER ARMING, NOT-WORTH)

Normative text: Section 7.25 (`RGX-LRN-CRL-01..28`). Entries carry `strategy in { BT, CRL, CRL_LKA, SWL, CONV, CDA }`. A lazy-armed companion lane that **finishes and saves work** (`rescan_avoided >= 4 * crl_planned`, logical counters) submits the **canonical overshoot-prone tail** (RGX-CRL-04) with an **interface description** (tail states in canonical numbering, **already edge-reversed** transitions in priority order, interface and accepting states, block-size hint); admission needs the **static eligibility** (counter-free, in-memory, regular, non-empty proper tail), so counted, back-reference (RM), stream, no-prone-loop and whole-program-tail programs are **never admitted**. A compiled program with a hit gets `eager = true`: the first iterating search **arms the lane at once** (reversed tables instantiated from the entry in `O(|T| + classes)`, pooled lane, planned switch tick `ceil(L_remaining / crl_speed)`), with no counter wait and no forward rescan. **Negative learning:** a lane cancelled for density, small remaining region or cost records a strike (`ttl = min(64, 8 * 2^(strikes - 1))` epochs) and the fragment is not armed eagerly until it expires; an external cancel creates no strike; a worthwhile lazy run clears strikes. **Reverse details:** the reversed tail `R_T` has the states `T + ACC`, reversed edges, start and accept swapped (the run starts at `ACC` and accepts at the interface states); leftmost-first priority is kept because `B_p[q]` is the end of the **first successful path in forward priority order**; blocks are walked right to left with boundaries moved to scalar starts (UTF-8 safe), checkpoints of `|T|` words, two materialised blocks. **Precedence:** `BT` and `CRL` are mutually exclusive on one program (BT runs the whole program in sequential order; a BT fragment makes the program non-counter-free); `CRL` tail and `CRL_LKA` body on disjoint regions may combine (`crl_lanes_max = 2`); otherwise the lower weighted cost wins, ties `CDA > CRL > BT > CONV`. Results are identical with eager, lazy, off, cancelled lanes and any learner state (RGX-TST-40).

# 32. THE CONVENTIONAL STRATEGY CONV AND THE ROUTER

Normative text: Section 7.26 (`RGX-CONV-01..33`), machine `regex_conv_fsm` (8.15, `RGX-FSM-29`). **Owner extension (2026-11-14):** for some patterns and targets the old conventional way (a lean sequential backtracking matcher in the style of CPython `sre`) is cheaper in compute, memory or time than every other method; this is a **second scoped backtracking executor** beside the BT-FSA lane.

- **The VM (RGX-CONV-02..07).** Compact opcode program (`LITERAL, NOT_LITERAL, ANY, IN, AT, SPLIT/JUMP, REPEAT_ONE, MIN_REPEAT_ONE, REPEAT_INIT/CHECK/NEXT, MARK, GROUPREF, ASSERT/ASSERT_NOT/ASSERT_END, SUCCESS`), explicit choice stack and trail, info block (literal prefix, first-byte set, widths, anchor) with Horspool-style skipping and the next-literal shortcut of tight loops. **Compile is `O(pattern size)`: no automaton, no `k_static` analysis, no fork or volatile-memory allocation** (`S_conv = 8 * ops` against `S_cda = 4096 + 64 * nodes + 8 * k_words`). **Safety:** the CONV certificate (no nested unbounded loops, unambiguous loop bodies, disjoint first sets in loop alternations, no nullable unbounded loop body, bounded back-reference groups) **or** the tiny-input guard (`L <= 4096`, `ops <= 256`); the **logical step budget** `conv_budget = ceil(4 * beta_u * (L + 1)) + 4 * beta_u` always applies and a bail-out runs the **CDA from scratch**: total `<= conv_budget + S_cda + C_cda`. Look-behind, conditionals, atomic and possessive forms, `\K` and recursion are never CONV-eligible. Results equal the CDA, the PikeVM oracle and (Python dialect) CPython `re`; `7088` random comparisons with CPython showed `0` differences.
- **Cost vector and router (RGX-CONV-10..14).** `C_s = (S, U, M)` (setup units, work units, peak memory words), weights `(w_setup, w_work, w_memory) = (1, 1, 16)`, `expected_calls n`; `J_s = w_setup * S / n + w_work * U + w_memory * M`; the router picks `CDA` unless another eligible strategy has `route_margin * g_s * J_s <= g_CDA * J_CDA` (`route_margin = 1.25`, learned gains `g` in `[1/4, 4]`), ties `CDA > CRL > BT > CONV`. Declared parameters may change eligibility and routing; learned gains only choose among eligible strategies; none changes a result, an error or a budget-error decision.
- **One-shot calls (RGX-CONV-15).** A call on an uncompiled pattern runs parse, `O(pattern size)` static features, the router with `n = 1`, and compiles **only what the chosen strategy needs**; a compile cache keyed by `(pattern hash, flags, dialect, options hash, route epoch class, tenant)` (4096 entries, 16 MiB, quota 256, logical-clock LRU) avoids recompilation. Example: `\d{3}-\d{4}` on `555-1234`: CDA `4686` units, CONV `47` units.
- **Learning (RGX-CONV-20..26).** Evidence records carry the cost-vector ratio per strategy; the learner learns a **gain `g_s` per shape class** (Q8.8, `[1/4, 4]`, at most a factor 2 per epoch); crossover thresholds emerge where `g_conv * J_conv = g_alt * J_alt`. **Bounded exploration:** epsilon-greedy `1/32` by a deterministic PRF, only inside the uncertainty band `|ln(J'_a / J'_b)| <= ln 2.5`, a **hard overhead cap of 3 %** of the work so far, shadow run on a second lane under the same budget (race of RGX-LRN-16). The CONV trial triggers: (i) router at first use, (ii) race when the CDA counter exceeds the threshold, (iii) submission after a cheaper finish within budget and the certificate or guard. Ranking benefit term: compile units + steps + memory saved; demotion when `g_conv >= 1 / route_margin`.

# 24. RULE BOOK ALIGNMENT (`regex-rules.md`)

| Chapter of this document | Governing rules in [`regex-rules.md`](../others/regex-rules.md) |
| :-- | :-- |
| 2 pipeline, `is_div` | RGX-AST-01..04, RGX-DIV-01, RGX-DIV-02 |
| 3 state structs | RGX-FSM-01, RGX-FSM-06, RGX-DIV-14 (memo fields) |
| 4 greedy parallelisation | RGX-DIV-03..05 (superseded by RGX-CDA-14, RGX-CDA-15), RGX-SEM-02 |
| 5 tail-subgraph fallbacks, persistence | RGX-DIV-05, RGX-DIV-10, RGX-DIV-11 (retired, RGX-CDA-15) |
| 6 pipelining | RGX-DIV-12 |
| 7 recurrent memoization | RGX-DIV-14 |
| 8 SIME / MIME | RGX-DIV-13, RGX-ASY-06, RGX-ASY-07 |
| 9 arbitration | RGX-DIV-06..09 |
| 10 `regex_automaton_fsm` | RGX-FSM-01..10 (states 0..10, transitions T01..T16) |
| 11 worker pools | RGX-DIV-15, RGX-ASY-07 |
| 14 hyper-async, `AsyncRegexEngineFSM` | RGX-ASY-01..17, RGX-FSM-18, RGX-FSM-19, RGX-RMM-16 |
| 16 semantics and syntax coverage | RGX-SEM-*, RGX-CAP-*, RGX-FLG-*, RGX-GRM-*, RGX-SUP-* (support matrix: Section 4.9 there) |
| 17 ladder, prefilters, sets | RGX-LAD-*, RGX-PRE-*, RGX-DFA-*, RGX-ONE-*, RGX-PIK-*, RGX-RMM-*; machine `regex_ladder_fsm` (RGX-FSM-11) |
| 17.2 streaming | RGX-FSM-12..17, RGX-ASY-08..11; machine `regex_stream_fsm` |
| 18 API, limits | RGX-LIM-*, RGX-FLG-01 |
| 19 error registry | Section 1.4 of the rule book (variant table), RGX-GEN-07, RGX-GEN-08 |
| 22 tests | Section 10 of the rule book (860 vectors, properties RGX-TST-05..30, corpora) |
| 25 self-cloning, degradation | RGX-CLONE-01..58, RGX-FSM-22, RGX-FSM-23 (machines 8.8, 8.9), RGX-ASY-02, RGX-ASY-06 |
| 26 CDA, counting states, volatile recurrent memory, flush | RGX-CDA-01..30, RGX-CDA-FLUSH-01..14, RGX-CNT-01..34, RGX-RMM-01..22, RGX-FSM-24 (machine 8.10) |
| 27 Python dialect, RM | RGX-PYC-01..32, RGX-RMM-* |
| 28 adaptive limits | RGX-AK-01..20, RGX-AS-01..13, RGX-AW-01..06, RGX-LKA-01..11, RGX-SWL-01..09 |
| 29 FROZEN lane | RGX-FRZ-01..20, RGX-FSM-26 (machine 8.12); catalog superseded by chapter 30 |
| 30 frozen set with online learning | RGX-LRN-01..40, RGX-FSM-27, RGX-FSM-28 (machines 8.13, 8.14), RGX-TST-39 |
| 31 learned reverse lanes | RGX-LRN-CRL-01..28, RGX-TST-40 |
| 32 CONV strategy and router | RGX-CONV-01..33, RGX-FSM-29 (machine 8.15), RGX-TST-41 |

Corrections made to this document by the rule book (each is a rule, not a preference):

1. one `RegexFlags` enum shared with the library, library names, plus `Bytes`, `PosixBasic`, `PosixExtended` (RGX-FLG-01); the `UPPER_SNAKE` constants of the earlier text are gone;
2. `RegexLimits` gained `max_repeat` and `memory_budget` and is the same knob set as `RegexOptions` (RGX-LIM-12);
3. conditionals and `\K` are not supported in any mode (RGX-SUP-12); the table of 16.2 also lists `(?#..)`, `\Q..\E` and the flags `a`, `R`;
4. counted repetition: every bound `<= max_repeat`, expansion charged to `size_limit` (RGX-LIM-04, RGX-LIM-05); the invented "10_000 states" cap is removed, and `ERR_RE_007` has no engine member (PENDING R3-RGX-01);
5. lazy-DFA thrash is "at least 3 clears and fewer than 10 bytes per state built" (RGX-DFA-17); `comemsz` and `recmemdep` bound the memo cache only, the DFA cache is bounded by `dfa_size_limit` and is cleared, not evicted (RGX-DFA-14, RGX-DIV-14);
6. the stream carry window is derived from the program (RGX-ASY-09) and not from `persistancedepth`;
7. the divergent D-FSA is an accelerator of rungs 3-6, not a rung (RGX-LAD-02); the ReDoS hand-off to the plain CDA exists only for regular programs (RGX-RMM-16);
8. `regex_automaton_fsm` gained `$state_regex_compile_failed`, the memo-off edge and the re-arm edges; `AsyncRegexEngineFSM` is in Form E and gained completion, failure and cancel edges (Section 8 of the rule book);
9. inner and suffix literals are an absence test and a skip-ahead bound only (RGX-PRE-08).
10. **Round 3 owner redesigns (RGX-CNT, RGX-CDA, RGX-RMM, RGX-CLONE, RGX-PYC)**: counted repetition is one counting state with `catch_counter` (no expansion, bound `2^32 - 2`); the engine core is the counting divergent automaton with `O(m)` states, `O(len(target))` time and `O(m + n_div * k)` space and immediate flush of failed forks; the PikeVM is the oracle only; the backtracker is replaced by the recurrent-memory matcher on the volatile recurrent memory with cost and memory budgets; the engine can clone itself and degrade gracefully; a Python `re` dialect exists.
