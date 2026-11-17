# VETRA STATE MACHINE (`$stmac`) BLOCK FORMAT SPECIFICATION

- **Companion Convention:** [`state-machines.md`](state-machines.md)
- **NOTE (purpose):** This specification defines the complete canonical block structure for Vetra `$stmac` declarations, covering all 12 architectural pillars of a production state machine: state structs (`$state:: $struct:`), state inventory (`$stdef:`), shared machine variables (`$stvar:`), state methods/functions (`$stmtd:`), start/end markers (`$stinit:`, `$stend:`), runtime state & history trackers (`$current_state`, `$prev_state`, `$state_age`), typed triggers/events (`$stev:`), lifecycle & timeout hooks (`$sthooks:`: `$on_enter`, `$on_stay`, `$on_exit`, `$on_transition`, `$on_timeout`), transition graph with wildcard routing (`$stgph:`), deterministic execution semantics, and invalid-transition/error fallback (`$sterr:`).

---

## 1. Canonical `$stmac` Syntax

```vetra
$stmac: "<MachineName>" {

    $state:: $struct: {
        # 1. Per-state $state_* struct bodies (E4001) — no repeated $struct: prefix needed
        #    $state_idle { ... }
    };

    $stdef: {
        # 2. Define all states needed, or specify the state count $n
    }

    $stvar: {
        # 3. Shared state-machine variables common to ALL states (persisted across transitions)
    }

    $stmtd: {
        # 4. State methods / functions ($mtd / $fn) to update $stvar or $state_* values,
        #    evaluate conditions, fire triggers/events, drive transitions, or run hook logic
    }

    $stev: {
        # 5. Explicit triggers / events / inputs (unit or typed payload) driving transitions
    }

    $stinit: # 6a. Start state ($state_*)
    $stend:  # 6b. Terminal / end state(s) ($state_*)
    # Runtime trackers (implicit/built-in):
    #   $current_state <- $stinit
    #   $prev_state    <- $null (updated on every non-self transition)
    #   $state_age     <- 0     (elapsed time in current state; reset on transition)

    $sthooks: {
        # 7. Lifecycle, continuous tick, and watchdog hooks:
        # $on_enter(<state>) { ... }
        # $on_stay(<state>)  { ... }
        # $on_exit(<state>)  { ... }
        # $on_transition(<from> -> <to>) { ... }
        # $on_timeout(<state>, <duration>) { ... }
    }

    $stgph: {
        # 8. Transition graph linking $state_* structs:
        # - trigger on event / value / timeout + optional guard condition
        # - jump to next state(s), remain in current state (self-loop),
        #   jump back to previous state ($prev_state) on false/else,
        #   wildcard (* -> <target>, <source> -> *, or Any -> Any: * -> * / any -> any),
        #   or multi-branch / matrix routing
    }

    $sterr: {
        # 9. Invalid / illegal transition & unhandled error policy:
        # ignore | error(code) | fallback -> $state_fault
    }
}
```

---

## 2. Complete 12-Component Checklist & Semantics

| # | Component | Clause / Symbol | Role & Rules |
| :-: | :--- | :--- | :--- |
| 1 | **States / Enums** | `$stdef: { ... }` | Finite list of all `$state_*` symbols or state count `$n` |
| 2 | **State Structs** | `$state:: $struct: { ... };` | Per-state `$struct: $state_*` records (`E4001`) encapsulating state-specific local payload |
| 3 | **Start & End State** | `$stinit:` / `$stend:` | Entry state and one or more terminal/completion state(s) |
| 4 | **Transition Logic** | `$stgph: { ... }` | Guarded conditions (`if`), value/event triggers (`on`), timeouts (`after`), self-loops, backward/else jumps, `* -> <state>`, `<state> -> *`, and **`Any -> Any` (`* -> *` / `any -> any`)** dynamic/mesh transitions |
| 5 | **Machine Variables (Common to All States)** | `$stvar: { ... }` | Shared variables **common to all states**, persisted across and modified by states/transitions/hooks |
| 6 | **State Methods / Functions** | `$stmtd: { ... }` | `$mtd` / `$fn` helpers scoped to the machine to update `$stvar`/`$state_*` values, evaluate guards, fire triggers, or execute hook/transition actions |
| 7 | **Typed Triggers / Events** | `$stev: { ... }` | Explicit internal/external inputs (`ev_*`), optionally carrying typed event payloads (`ev_recv(data: $bytes)`) |
| 8 | **Lifecycle & Tick Hooks** | `$on_enter`, `$on_stay`, `$on_exit`, `$on_transition` | Side-effect callbacks executed on entering a state, polling/ticking while inside a state, exiting a state, or crossing boundary `A -> B` |
| 9 | **Timeouts & Watchdogs** | `$on_timeout` / `after <time>` | Automatic state timer that triggers a callback or transition if a state remains active longer than `<duration>` |
| 10 | **Active & History State Pointers** | `$current_state`, `$prev_state`, `$state_age` | Built-in runtime registers tracking the active state, the previously exited state (for rollback/audit), and elapsed time in the current state |
| 11 | **Deterministic Execution Order** | *Runtime Semantics* | Strict evaluation pipeline when transitioning from `State A` to `State B` (see Section 4) |
| 12 | **Error / Invalid Transition** | `$sterr: { ... }` | Strategy for unexpected/illegal events, failed guards, or hook panics: `ignore`, explicit `error`, or fallback to `$state_fault` |

---

## 3. State Methods, Typed Events, Hooks, Transition Graph & Error Fallback Patterns

```vetra
$stev: {
    ev_tick;                                  # Unit signal event
    ev_packet(payload: $bytes, len: u16);     # Typed payload event
    ev_abort(reason_code: u8);                # Global interrupt event
}

$stmtd: {
    $mtd: reset_counters() -> void { attempt_cnt <- 0; }
    $mtd: can_advance() -> bool    { $ret (retry_pending == false && cond == true); }
    $mtd: emit_tick() -> void      { $trigger(ev_tick); }
}

$sthooks: {
    $on_enter($state_active)                     { $start(timer); }
    $on_stay($state_active)                      { poll_hardware_bus(); }
    $on_exit($state_active)                      { $flush(buf); }
    $on_transition($state_idle -> $state_active) { reset_counters(); }
    $on_timeout($state_active, 500ms)            { log_warn("Active state timed out"); }
}

$stgph: {
    # 1. Event + condition forward jump vs. self-loop (remain) vs. backward jump on false:
    $state_check -> $state_next   on ev_tick if (can_advance());
    $state_check -> $state_check  on ev_tick if (retry_pending == true);
    $state_check -> $prev_state   on ev_tick else;

    # 2. Value / event-driven multi-branch routing:
    $state_dispatch -> $state_a   on 0x01;
    $state_dispatch -> $state_b   on 0x02;

    # 3. Watchdog / deadline-driven transition:
    $state_active -> $state_retry after 500ms if (attempt_cnt < 3);
    $state_active -> $state_fault after 500ms else;

    # 4. Wildcard & Any -> Any transitions:
    * -> $state_fault             on ev_abort;                                 # Any -> Specific
    $state_dispatch -> *          on ev_route(target: $state);                 # Specific -> Any
    * -> *                        on ev_jump(target: $state) if (can_jump(target));  # Any -> Any (or `any -> any`)
}

$sterr: {
    on_invalid_event: fallback -> $state_fault;  # or: ignore | throw(ERR_INVALID_TRANSITION)
    on_hook_panic:    fallback -> $state_fault;
}
```

---

## 4. Deterministic Runtime Execution Order

When an event or trigger matches a rule in `$stgph:` from source state `A` to target state `B` (for `Any -> Any` / `* -> *` or `<state> -> *`, `A` is resolved from `$current_state` and `B` is resolved from the event/method target and validated against `$stdef:`, falling back to `$sterr:` if invalid):

1. **Guard Evaluation:** Evaluate `if (...)` condition in top-to-bottom declaration order without mutating state.
2. **Exit Hook:** If `A != B` (or if self-loop policy is `reentrant`), execute `$on_exit(A)`.
3. **Transition Hook:** Execute `$on_transition(A -> B)` with access to the event payload and both `A` and `B` state structs.
4. **Pointer & History Update:** Set `$prev_state <- A`, set `$current_state <- B`, and reset `$state_age <- 0`.
5. **Entry Hook:** If `A != B` (or `reentrant`), execute `$on_enter(B)` and arm any `after <duration>` / `$on_timeout(B, ...)` timers.
6. **Terminal Check:** If `$current_state` is in `$stend:`, halt event dispatch and mark machine as completed.

---

## 5. Worked Engine Example: Vetra Regex Engine (`$stmac` v2 Format)

> **Sources:** [`regex-parser-engine.md`](../engines/regex-parser-engine.md), [`std-regex-library.md`](../std/core/std-regex-library.md), [`regex-rules.md`](../others/regex-rules.md) (`RGX-FSM-01..19`, `RGX-CDA-03`, `RGX-RMM-16`)

### 5.1 `regex_automaton_fsm` (Compilation, Memoization, Divergent Forking & Arbitrated Accept)

```vetra
$stmac: "regex_automaton_fsm" {

    $state:: $struct: {
        $state_regex_uncompiled           { u32 id = 0; }
        $state_regex_ast_built            { u32 id = 1; bool has_divergence; }
        $state_regex_fsa_constructed      { u32 id = 2; u32 recmemdep; u32 comemsz; }
        $state_regex_pipelined_stage      { u32 id = 3; u64 stream_offset; }
        $state_regex_memo_checked         { u32 id = 4; bool memo_hit_valid; }
        $state_regex_div_forked           { u32 id = 5; u32 catch_counter; u32 k_forks; u8 mode; }
        $state_regex_tail_subgraph_fallback { u32 id = 6; u32 tier_idx; }
        $state_regex_parallel_dispatched  { u32 id = 7; u32 active_lanes; }
        $state_regex_arbitrated_accept    { u32 id = 8; u64 match_start; u64 match_end; }
        $state_regex_match_failed         { u32 id = 9; }
        $state_regex_compile_failed       { u32 id = 10; u32 err_code; u32 byte_offset; }
    };

    $stdef: {
        $n = 11;
        $state_regex_uncompiled, $state_regex_ast_built, $state_regex_fsa_constructed,
        $state_regex_pipelined_stage, $state_regex_memo_checked, $state_regex_div_forked,
        $state_regex_tail_subgraph_fallback, $state_regex_parallel_dispatched,
        $state_regex_arbitrated_accept, $state_regex_match_failed, $state_regex_compile_failed
    }

    $stvar: {
        # Shared variables common to all states in regex_automaton_fsm:
        u64  pattern_hash;
        u32  recmemdep;
        u32  dropped_events;
        bool memo_active;
        bool tiers_remaining;
        bool rearm;
        u32  last_err_code;
    }

    $stmtd: {
        $mtd: memo_enabled() -> bool        { $ret (recmemdep > 0 && memo_active == true); }
        $mtd: record_err(u32 code) -> void  { last_err_code <- code; }
        $mtd: reset_search() -> void        { tiers_remaining <- true; }
    }

    $stev: {
        ev_parse_ok;
        ev_compile_err(err_code: u32, byte_offset: u32);
        ev_dfsa_ready;
        ev_stream_ingest(chunk: $bytes, len: u32);
        ev_memo_result(hit: bool);
        ev_forks_ready(k: u32);
        ev_window_exhausted;
        ev_sub_fsa_spawned;
        ev_accept(start: u64, end: u64);
        ev_all_branches_failed;
        ev_rearm;
    }

    $stinit: $state_regex_uncompiled
    $stend:  $state_regex_compile_failed  # (accept/match_failed also terminate unless ev_rearm fires)
    # Runtime trackers: $current_state <- $stinit, $prev_state <- $null, $state_age <- 0

    $sthooks: {
        $on_enter($state_regex_fsa_constructed)     { reset_search(); }
        $on_stay($state_regex_parallel_dispatched)  { poll_sime_lanes(); }
        $on_transition($state_regex_uncompiled -> $state_regex_compile_failed) { record_err(err_code); }
        $on_transition($state_regex_ast_built  -> $state_regex_compile_failed) { record_err(err_code); }
    }

    $stgph: {
        $state_regex_uncompiled           -> $state_regex_ast_built            on ev_parse_ok;
        $state_regex_uncompiled           -> $state_regex_compile_failed       on ev_compile_err;
        $state_regex_ast_built            -> $state_regex_fsa_constructed      on ev_dfsa_ready;
        $state_regex_ast_built            -> $state_regex_compile_failed       on ev_compile_err;
        $state_regex_fsa_constructed      -> $state_regex_pipelined_stage      on ev_stream_ingest;
        $state_regex_pipelined_stage      -> $state_regex_memo_checked         if (memo_enabled());
        $state_regex_pipelined_stage      -> $state_regex_div_forked           else;
        $state_regex_memo_checked         -> $state_regex_arbitrated_accept    on ev_memo_result if (hit == true);
        $state_regex_memo_checked         -> $state_regex_div_forked           on ev_memo_result else;
        $state_regex_div_forked           -> $state_regex_parallel_dispatched  on ev_forks_ready;
        $state_regex_parallel_dispatched  -> $state_regex_arbitrated_accept    on ev_accept;
        $state_regex_parallel_dispatched  -> $state_regex_tail_subgraph_fallback on ev_window_exhausted if (tiers_remaining == true);
        $state_regex_parallel_dispatched  -> $state_regex_match_failed         on ev_all_branches_failed;
        $state_regex_tail_subgraph_fallback -> $state_regex_parallel_dispatched on ev_sub_fsa_spawned;
        $state_regex_arbitrated_accept    -> $state_regex_fsa_constructed      on ev_rearm if (rearm == true);
        $state_regex_match_failed         -> $state_regex_fsa_constructed      on ev_rearm if (rearm == true);
    }

    $sterr: {
        on_invalid_event: { dropped_events <- dropped_events + 1; ignore; }  # RGX-FSM-10
    }
}
```

### 5.2 `AsyncRegexEngineFSM` (Hyper-Async Scan Jobs, ReDoS Interception & Wildcard Cancel)

```vetra
$stmac: "AsyncRegexEngineFSM" {

    $state:: $struct: {
        $state_aregex_idle                   { u64 timestamp; }
        $state_aregex_waitlisted             { u64 scan_job_id; u8 priority_tier; u32 waitlist_depth; }
        $state_aregex_lookahead_prearmed     { u64 scan_job_id; u32 dfa_cached_states; }
        $state_aregex_rate_throttled         { f32 cpu_load_pct; u32 throttle_tokens; }
        $state_aregex_async_matching         { u64 scan_job_id; u64 stream_offset; }
        $state_aregex_near_miss_reused       { u64 scan_job_id; u32 reused_dfa_transitions; }
        $state_aregex_catastrophic_redos_fault { u64 scan_job_id; u64 cost_units; }
        $state_aregex_sync_cda_fallback      { u64 scan_job_id; bool lock_step_active; }
    };

    $stdef: {
        $n = 8;
        $state_aregex_idle, $state_aregex_waitlisted, $state_aregex_lookahead_prearmed,
        $state_aregex_rate_throttled, $state_aregex_async_matching,
        $state_aregex_near_miss_reused, $state_aregex_catastrophic_redos_fault,
        $state_aregex_sync_cda_fallback
    }

    $stvar: {
        u64 active_job_id;
        u64 cost_budget;
        u64 cost_units_used;
        u32 throttle_tokens;
    }

    $stmtd: {
        $mtd: budget_tripped() -> bool  { $ret (cost_units_used >= cost_budget); }
        $mtd: clear_job() -> void       { active_job_id <- 0; cost_units_used <- 0; }
    }

    $stev: {
        ev_scan_surge(job_id: u64, priority: u8);
        ev_lookahead_prearm;
        ev_cpu_pressure(load_pct: f32);
        ev_tokens_available;
        ev_tokens_replenished;
        ev_alternation_diverged;
        ev_adjacent_state_reused;
        ev_cost_threshold_tripped;
        ev_engage_sync_cda;
        ev_linear_match_completed;
        ev_scan_completed;
        ev_scan_failed(err_code: u32);
        ev_cancel;
    }

    $stinit: $state_aregex_idle
    $stend:  $state_aregex_idle
    # Runtime trackers: $current_state <- $stinit, $prev_state <- $null, $state_age <- 0

    $sthooks: {
        $on_enter($state_aregex_idle)            { clear_job(); }
        $on_stay($state_aregex_async_matching)   { advance_vmem_chunk(); }
        $on_timeout($state_aregex_rate_throttled, 250ms) { $trigger(ev_cancel); }
    }

    $stgph: {
        $state_aregex_idle                     -> $state_aregex_waitlisted               on ev_scan_surge;
        $state_aregex_waitlisted               -> $state_aregex_lookahead_prearmed       on ev_lookahead_prearm;
        $state_aregex_lookahead_prearmed       -> $state_aregex_rate_throttled           on ev_cpu_pressure;
        $state_aregex_lookahead_prearmed       -> $state_aregex_async_matching           on ev_tokens_available if (throttle_tokens > 0);
        $state_aregex_rate_throttled           -> $state_aregex_async_matching           on ev_tokens_replenished;
        $state_aregex_async_matching           -> $state_aregex_near_miss_reused         on ev_alternation_diverged;
        $state_aregex_near_miss_reused         -> $state_aregex_async_matching           on ev_adjacent_state_reused;
        $state_aregex_async_matching           -> $state_aregex_catastrophic_redos_fault on ev_cost_threshold_tripped if (budget_tripped());
        $state_aregex_catastrophic_redos_fault -> $state_aregex_sync_cda_fallback        on ev_engage_sync_cda;
        $state_aregex_sync_cda_fallback        -> $state_aregex_idle                     on ev_linear_match_completed;
        $state_aregex_async_matching           -> $state_aregex_idle                     on ev_scan_completed;
        $state_aregex_async_matching           -> $state_aregex_idle                     on ev_scan_failed;
        *                                      -> $state_aregex_idle                     on ev_cancel;
    }

    $sterr: {
        on_invalid_event: fallback -> $state_aregex_idle;
        on_hook_panic:    fallback -> $state_aregex_idle;
    }
}
```

---

## 6. Compiler Lowering & Zero-Allocation Execution Backend

Because `$stdef:` declares the exact state count `$n` and `$stev:` defines a closed set of typed events at compile time, the compiler has complete static knowledge of the machine topology and lowers `$stmac` blocks without pointer chasing, heap allocations, or deep branch mispredictions.

### 6.1 Zero-Allocation Memory Layout (Cache-Line Packing)

An entire `$stmac` instance fits inside a single contiguous, cache-aligned struct (typically 1–2 CPU cache lines, 64–128 bytes):

- **Double-Buffered State Union (`$state:: $struct:`):** All `$state_*` structs compile into a flat `union` (`state_data[2]`) so `$on_transition(A -> B)` can read both `A` and `B` payloads simultaneously without heap allocation.
- **Compact State & Event IDs:** `$state_*` (`0..$n-1`) and `ev_*` (`0..$m-1`) map to `u8` (when `<= 255`) or `u16`.
- **Flat Machine Context Struct:** Packs `$current_state`, `$prev_state`, `$state_age` / timeout deadline, `$stvar:` fields, and `state_data[2]` into one C-ABI layout:

```c
typedef struct __attribute__((aligned(64))) {
    uint8_t  current_state;       // $current_state (0..$n-1)
    uint8_t  prev_state;          // $prev_state
    uint8_t  flags;               // bit 0: is_terminal, bit 1: timer_armed
    uint8_t  active_slot;         // 0 or 1 (double-buffered state payload)
    uint64_t state_entered_ns;    // for $state_age and $on_timeout deadlines
    uint64_t timeout_deadline_ns;

    // Inlined $stvar: fields
    struct {
        uint64_t pattern_hash;
        uint32_t recmemdep;
        uint32_t dropped_events;
        bool     memo_active;
    } stvar;

    // Double-buffered union of all $state_* structs (allows A -> B access)
    union {
        State_Uncompiled         s0;
        State_AstBuilt           s1;
        State_FsaConstructed     s2;
        State_ParallelDispatched s7;
    } state_data[2];
} VetraMachine_regex_automaton_fsm;
```

### 6.2 Three Topology-Driven Lowering Tiers

| Strategy | Best For | Dispatch Complexity | Mechanism |
| :--- | :--- | :---: | :--- |
| **Monolithic Computed Goto / Tail-Call** | Small-to-medium hot FSMs (parsers, regex, protocols, `$n <= 64`) | $O(1)$ direct register jump | Fuses `Guard -> $on_exit -> $on_transition -> Pointer Flip -> $on_enter` into **Transition Superblocks**; ends with `[[clang::musttail]]` or `goto *dispatch_table[state][ev]` |
| **Flat 2D Transition Matrix (`TABLE[state][event]`)** | Dense or `Any -> Any` graphs (`* -> *`) | $O(1)$ single array lookup | Pre-expands all wildcard (`*`) and `$sterr:` rules into a static `$n x $m` `.rodata` table |
| **Bitset / SIMD Mask Dispatch** | Guard-heavy or multi-branch parallel FSMs | $O(1)$ bitwise `tzcnt` | Evaluates up to 64 guards in parallel into a `u64` bitmask and jumps via `__builtin_ctzll(mask)` |

**Compile-Time Wildcard (`*`) Expansion (3-Pass `.rodata` Materialization):**
1. **Pass 1 (Wildcard Fill):** Populate every cell `(s, ev)` for `s in 0..$n-1` (excluding `$stend:` states) matching `* -> target`.
2. **Pass 2 (Specific Override):** Overwrite cells where a state defines an explicit transition.
3. **Pass 3 (Fallback Fill):** Fill remaining empty cells with `$sterr: on_invalid_event` (`ignore`, `throw`, or `fallback -> $state_fault`), yielding zero extra runtime branches.

### 6.3 Fast Guard Evaluation & Branchless `$prev_state` Fallback

- **Pure Guard Hoisting:** Because Section 4 forbids state mutation in guards, `$stmtd:` guard functions are marked `pure` / `readonly` in LLVM IR, enabling CSE and branchless `select` (`cmov`) lowering.
- **Dynamic `$prev_state` Jump:** When an `else` edge targets `-> $prev_state`, the compiler emits an indirect lookup through a compact `on_enter_JumpTable[ctx->prev_state]`.

### 6.4 Register-Packed Event Payloads (`$stev:`) & Lazy Monotonic Timers (`$on_timeout`)

- **16-Byte Register-Pair Events:** `$stev:` payloads lower to `{ u64 tag_and_meta, u64 payload_or_ptr }`, passed entirely in two hardware registers (`rdi`/`rsi` on x86-64, `x0`/`x1` on ARM64) with zero stack spills.
- **Lazy Monotonic Deadlines (No OS Timer Threads):** Entering a timed state records `timeout_deadline_ns = clock_monotonic_ns() + duration_ns` (or `rdtsc` cycles for sub-microsecond FSMs). Each tick checks `if (UNLIKELY(now_ns >= ctx->timeout_deadline_ns))` before event dispatch.

### 6.5 Compiler Pipeline Summary

1. **Frontend / AST Validation (`E4001`):** Verify `$state_*` structs match `$stdef:` (`$n`), verify `$stinit:` and `$stend:` exist, and type-check `$stev:` payloads.
2. **CFG & Reachability Pass:** Detect dead/unreachable states, unguarded infinite loops, and overlapping non-deterministic guards.
3. **Transition Matrix Materialization:** Flatten `$stgph:`, wildcards (`*` / `* -> *`), and `$sterr:` into a static `(State x Event) -> EdgeChain` table.
4. **Superblock Lowering (IR Generation):** Emit fused basic blocks (`Guard -> $on_exit -> $on_transition -> Pointer Flip -> $on_enter`) with `musttail` calls or computed `goto` dispatch.
