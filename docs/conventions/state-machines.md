# STATE MACHINES AND CONTINUOUS DYNAMIC SYSTEMS SPECIFICATION

- **NOTE**: This specification defines the syntax, operational semantics, transition matrices, continuous integration methods, and concurrency models for all 11 state machine models supported by Vetra. For saving, loading, and transferring live `$stmac` FSMs (`.vsm`), see [`std-model-format-and-serialization-library.md`](../std/ml-dl/std-model-format-and-serialization-library.md).
- **CRITICAL INVARIANT**: Across ALL 11 models, **every individual state MUST strictly be defined as an individual `$struct`**. There are no untyped or anonymous states.
- **NOTE (round 2)**: the eleven `$model` identifiers and the two equivalent transition syntaxes are tabulated in Section 1.6; run-to-completion semantics, thread safety and determinism in Section 1.7; every diagnostic is an `ERR_STMAC_*` member of the `StmacError` enum (`E4001`..`E4017`, Section 14); statechart features that the conventions do not yet define (hierarchy, regions, history, deferral, timers) are documented as pending conventions in Section 13. Every control (`start`, `clock`, `trigger`, ...) has an explicit execution class (ASYNC unless stated; the active-state commit is the single SYNC-GATE).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

## Table of Contents

- [1. CORE ARCHITECTURE & THE STATE STRUCT INVARIANT](#1-core-architecture--the-state-struct-invariant)
  - [1.1 The Fundamental Invariant: Every State as an Individual $struct](#11-the-fundamental-invariant-every-state-as-an-individual-struct)
  - [1.2 Syntax for Defining a State Machine ($stmac)](#12-syntax-for-defining-a-state-machine-stmac)
  - [1.3 Transition Declarations & Transition Matrices ($transition / $matrix)](#13-transition-declarations--transition-matrices-transition--matrix)
  - [1.4 Execution Controls (start, pause, restart, hlt, clock, trigger, reset)](#14-execution-controls-start-pause-restart-hlt-clock-trigger-reset)
  - [1.5 Reading and Inspecting State ($state, history, telemetry)](#15-reading-and-inspecting-state-state-history-telemetry)
  - [1.6 The Eleven Model Identifiers, Syntactic Forms & Execution Classes](#16-the-eleven-model-identifiers-syntactic-forms--execution-classes)
  - [1.7 Run-to-Completion Semantics, Transition Selection & Memory Model](#17-run-to-completion-semantics-transition-selection--memory-model)
- [2. DISCRETE & CLASSICAL FINITE AUTOMATA MODELS](#2-discrete--classical-finite-automata-models)
  - [2.1 General Finite State Machine (finite-state-machines)](#21-general-finite-state-machine-finite-state-machines)
  - [2.2 Finite State Automaton (finite-state-automaton / DFA & NFA)](#22-finite-state-automaton-finite-state-automaton--dfa--nfa)
  - [2.3 Mealy Machine (mealy-machine)](#23-mealy-machine-mealy-machine)
  - [2.4 Moore Machine (moore-machine)](#24-moore-machine-moore-machine)
  - [2.5 Regular Expressions Automata (regular-expressions)](#25-regular-expressions-automata-regular-expressions)
  - [2.6 Automata Construction, Minimisation & Equivalence](#26-automata-construction-minimisation--equivalence)
- [3. STOCHASTIC & PROBABILISTIC STATE SYSTEMS](#3-stochastic--probabilistic-state-systems)
  - [3.1 Markov Chain (markov-chain)](#31-markov-chain-markov-chain)
  - [3.2 Transition Probability Matrix ($matrix)](#32-transition-probability-matrix-matrix)
  - [3.3 Markov Chains in Depth: Validation, Sampling, Long-Run Behaviour, CTMC & HMM](#33-markov-chains-in-depth-validation-sampling-long-run-behaviour-ctmc--hmm)
- [4. CONTINUOUS & HYBRID STATE SYSTEMS](#4-continuous--hybrid-state-systems)
  - [4.1 Non-Finite Continuous Linear State Systems (non-finite continuous linear state systems)](#41-non-finite-continuous-linear-state-systems-non-finite-continuous-linear-state-systems)
  - [4.2 Non-Finite Continuous Non-Linear State Systems (non-finite continuous non-linear state systems)](#42-non-finite-continuous-non-linear-state-systems-non-finite-continuous-non-linear-state-systems)
  - [4.3 Integrator Selection, Error Control, Stability & Hybrid (Flow + Jump) Systems](#43-integrator-selection-error-control-stability--hybrid-flow--jump-systems)
- [5. SPATIAL, FLUID & APPROXIMATED STATE SYSTEMS](#5-spatial-fluid--approximated-state-systems)
  - [5.1 Continuously Approximated Non-Finite State Systems (continuously approximated non finite state systems)](#51-continuously-approximated-non-finite-state-systems-continuously-approximated-non-finite-state-systems)
  - [5.2 Local Space-Time Approximated Non-Finite State Systems (local space-time approximated non finite state systems)](#52-local-space-time-approximated-non-finite-state-systems-local-space-time-approximated-non-finite-state-systems)
  - [5.3 Stability Limits, Fluid-Limit Accuracy & Bulk Execution of Grid Machines](#53-stability-limits-fluid-limit-accuracy--bulk-execution-of-grid-machines)
- [6. NON-LINEAR CHAOTIC STATE SYSTEMS](#6-non-linear-chaotic-state-systems)
  - [6.1 Chaotic Dynamics & Sensitivity to Initial Conditions](#61-chaotic-dynamics--sensitivity-to-initial-conditions)
  - [6.2 Lorenz Strange Attractor State Machine](#62-lorenz-strange-attractor-state-machine)
  - [6.3 Lyapunov Exponent Drift Detection & Divergence Control](#63-lyapunov-exponent-drift-detection--divergence-control)
  - [6.4 Quantitative Chaos Reference: Lorenz Invariants & Lyapunov Estimation](#64-quantitative-chaos-reference-lorenz-invariants--lyapunov-estimation)
- [7. STATE MACHINE MODIFICATION & METAPROGRAMMING](#7-state-machine-modification--metaprogramming)
  - [7.1 Adding States and Transitions (@stmac.add)](#71-adding-states-and-transitions-stmacadd)
  - [7.2 Modifying Transitions and Actions (@stmac.chg)](#72-modifying-transitions-and-actions-stmacchg)
  - [7.3 Removing States and Transitions (@stmac.rm)](#73-removing-states-and-transitions-stmacrm)
  - [7.4 Overloading State Machines ($overload)](#74-overloading-state-machines-overload)
  - [7.5 Namespacing State Machines (@namespace)](#75-namespacing-state-machines-namespace)
  - [7.6 Mutation Semantics: Epochs, Atomicity, Versioning & Validation](#76-mutation-semantics-epochs-atomicity-versioning--validation)
- [8. HARDWARE, PIPELINE & BULK CONCURRENCY INTEGRATION](#8-hardware-pipeline--bulk-concurrency-integration)
  - [8.1 State Machine Integration within Pipelines ($pl)](#81-state-machine-integration-within-pipelines-pl)
  - [8.2 Driving Traffic Controllers ($tc) from State Structs](#82-driving-traffic-controllers-tc-from-state-structs)
  - [8.3 SIME Vectorized Multi-Instance State Machines (GPU Data-Parallel)](#83-sime-vectorized-multi-instance-state-machines-gpu-data-parallel)
  - [8.4 MISE Triple-Redundant Fault-Tolerant Lockstep State Machines](#84-mise-triple-redundant-fault-tolerant-lockstep-state-machines)
  - [8.5 MIME Distributed Multi-Handle State Machines](#85-mime-distributed-multi-handle-state-machines)
  - [8.6 Bulk Concurrency Semantics, Redundancy Mathematics & Distributed Handles](#86-bulk-concurrency-semantics-redundancy-mathematics--distributed-handles)
- [9. MULTI-SCALE ROUTINE SCHEDULER, MICROPROCESSOR PIPELINE & TRAFFIC CONTROLLER FSMs](#9-multi-scale-routine-scheduler-microprocessor-pipeline--traffic-controller-fsms)
  - [9.1 Multi-Scale Routine Scheduler State Machine (`routine_scheduler_fsm`)](#91-multi-scale-routine-scheduler-state-machine-routine_scheduler_fsm)
  - [9.2 Microprocessor Pipeline Stage State Machine (`microprocessor_pipeline_fsm`)](#92-microprocessor-pipeline-stage-state-machine-microprocessor_pipeline_fsm)
  - [9.3 Traffic Controller Worker Dispatch State Machine (`tc_worker_dispatch_fsm`)](#93-traffic-controller-worker-dispatch-state-machine-tc_worker_dispatch_fsm)
- [10. ATTACHING `$std::routines` STATE MACHINES & PIPELINES VIA `$@`](#attaching-routines-via-at)
  - [10.1 Lock-Free Hierarchical State Machine Event Dispatch Pipeline (`$pl`)](#101-lock-free-hierarchical-state-machine-event-dispatch-pipeline-pl)
- [11. TENSOR GRAPH LOWERING & EINSTEIN CONTRACTION STATE MACHINES](#11-tensor-graph-lowering--einstein-contraction-state-machines)
- [12. POLYNOMIAL FACTORIZATION & SPECTRAL MATRIX SOLVER STATE MACHINES (`$stmac`)](#12-polynomial-factorization--spectral-matrix-solver-state-machines-stmac)
- [13. STATECHART EXTENSIONS (HIERARCHY, REGIONS, HISTORY, DEFERRAL, TIMERS) -- PENDING CONVENTIONS](#13-statechart-extensions-hierarchy-regions-history-deferral-timers----pending-conventions)
- [14. DIAGNOSTICS: THE `StmacError` ENUM (`E4001`..)](#14-diagnostics-the-stmacerror-enum-e4001)
- [15. CROSS-LANGUAGE COMPARISON, INVARIANTS, MIGRATION, TESTING & CROSS-LINKS](#15-cross-language-comparison-invariants-migration-testing--cross-links)
  - [15.1 Cross-Language State Machine Comparison](#151-cross-language-state-machine-comparison)
  - [15.2 Invariants, Edge Cases & Thread-Safety](#152-invariants-edge-cases--thread-safety)
  - [15.3 Testing, Benchmarks & Visualisation](#153-testing-benchmarks--visualisation)
  - [15.4 Cross-Links](#154-cross-links)

---

# 1. CORE ARCHITECTURE & THE STATE STRUCT INVARIANT

## 1.1 The Fundamental Invariant: Every State as an Individual $struct
- In Vetra, state definitions are not abstract strings or integers; they are first-class, strictly-typed data structs (`$struct`).
- **Architectural Rationale**:
  1. **Deterministic Memory Footprint**: Each state struct has fixed, predictable byte alignment and cache line residency.
  2. **Encapsulated State Context**: Local timers, transition counters, diagnostic payload data, error registers, and output pins reside directly inside the state struct.
  3. **Zero Ambiguity in Transitions**: Transition functions pass typed state structs, guaranteeing compile-time verification of valid state transitions.
  4. **State Machine Serialization**: A running state machine can be checkpointed, migrated across NUMA nodes or network streams, and restored by simply serializing its active state struct.

## 1.2 Syntax for Defining a State Machine ($stmac)
- **v2 block layout**: the canonical block structure (`$state:: $struct:`, `$stdef`, `$stvar`, `$stmtd`, `$stev`, `$stinit`, `$stend`, `$sthooks`, `$stgph`, `$sterr`, runtime trackers and the deterministic execution order) is specified in [`state-machine-v2-format.md`](state-machine-v2-format.md); where this section shows another layout, the v2 document wins.
- The `$stmac` keyword defines a state machine instance.
- Syntax:
```vetra
$stmac: ($name <- "{StateMachine_Name}"; $model <- {model_type}){
    $states: [$struct:{State1}, $struct:{State2}, ...];
    $init: $struct:{InitialState};
    $transition: (from: {SourceState}, to: {TargetState}, on: {event}, if: {guard});
}
```

## 1.3 Transition Declarations & Transition Matrices ($transition / $matrix)
- **Edge Transition Syntax**:
  - `from`: Origin state struct type.
  - `to`: Destination state struct type.
  - `on`: Trigger event (`clock`, `trigger`, `reset`, or named signal).
  - `if`: Guard condition (boolean expression, threshold comparison, or `$cl` container evaluation).
  - `out`: Output action or emission payload.
- **Transition Matrix Representation ($matrix)**:
  - For high-density state machines, transitions can be declared as a 2D adjacency matrix table of transition rules.

## 1.4 Execution Controls (start, pause, restart, hlt, clock, trigger, reset)
- `start <sm>`: Initializes and enables the state machine in its `$init` state struct.
- `clock <sm>`: Advances the state machine by one synchronous clock step.
- `trigger <sm>`: Evaluates event-driven transitions immediately.
- `pause <sm>`: Halts state advancement while preserving the active state struct and counters.
- `restart <sm>`: Clears state history and resets to `$init` state struct.
- `hlt <sm>`: Disables the state machine and releases allocated resources.
- `reset <sm>`: Triggers hardware or software reset edge transition to the default reset state.

## 1.5 Reading and Inspecting State ($state, history, telemetry)
- `<sm>.$state`: Returns a reference to the currently active state `$struct`.
- Direct field reading: `<sm>.$state.field_name`.
- Telemetry: `<sm>.$telemetry` (transition count, time-in-state, last transition timestamp).

## 1.6 The Eleven Model Identifiers, Syntactic Forms & Execution Classes

The `$model` argument of `$stmac` selects one of exactly **eleven** model identifiers. The identifier is a string literal (quoted form preferred; the unquoted hyphenated token form used in older examples is accepted and canonicalised by the parser).

| # | `$model` identifier | Class | State-struct payload convention | Step operator | Output rule |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `finite-state-machines` | Discrete | arbitrary typed fields | `clock` / `trigger` | none (side effects in transition body) |
| 2 | `finite-state-automaton` | Discrete (DFA/NFA) | `bool is_accept` field | `clock` per input symbol | accept/reject on end of input |
| 3 | `mealy-machine` | Discrete | arbitrary | `clock` | `out:` / `$output` bound to the *transition* (`lambda(S, I)`) |
| 4 | `moore-machine` | Discrete | output fields inside the state struct | `clock` | emitted on state entry (`lambda(S)`) |
| 5 | `markov-chain` | Stochastic | probability fields / `prob:` weights | `clock` | none; successor drawn from the row distribution |
| 6 | `regular-expressions` | Discrete | `bool is_accept` + capture fields | `clock` per character | match / no-match |
| 7 | `non-finite continuous linear state systems` | Continuous | state vector `x`, input `u`, step `dt` | `clock` = one integration step | `y = C x + D u` |
| 8 | `non-finite continuous non-linear state systems` | Continuous | state vector + parameters | `clock` | `x' = f(x, u)` |
| 9 | `continuously approximated non finite state systems` | Fluid / mean-field | aggregate levels, rates | `clock` | fluid-limit drift |
| 10 | `local space-time approximated non finite state systems` | Spatial grid / FEM | one struct per cell | `clock` (bulk, `SIME`) | cell update from neighbours |
| 11 | `non-linear chaotic state systems` | Chaotic | `float64`+ state, step counter | `clock` | trajectory / Lyapunov telemetry |

Other `$model` strings that appear in older examples (`"synchronous-fsm"`, `"timed-automata"`, `mealy_machine` with underscores, `continuous_linear`) are **not** members of the registry: `synchronous` behaviour is `finite-state-machines` driven only by `on: clock`, and timed behaviour is `finite-state-machines` whose guards read a `$counter` / timer field (see Section 4.3 and the statechart extensions in Section 13). Using a non-registry identifier is `ERR_STMAC_UNKNOWN_MODEL` (Section 14).

> **PENDING CONVENTION (R2-A2-01)**: `timed-automata` (UPPAAL-style clocks with invariants) and `synchronous-fsm` are not model identifiers in the conventions; this document therefore expresses them with `finite-state-machines` plus a `$counter` guard field.

### 1.6.1 Two equivalent transition syntaxes

The conventions define two spellings of one transition and both appear in the corpus. They are **semantically identical**; the compiler normalises both to the same transition record `(from, to, event, guard, out, action)`.

| Concept | Edge-list form (Form E) | Guarded-block form (Form G) |
| :--- | :--- | :--- |
| Registration | `$states: [$struct:A, $struct:B]; $init: $struct:A;` | `$current_state: &$state_a;` (initial state is the first reference) |
| Transition | `$transition: (from: A, to: B, on: clock, if: g);` | `$transition: ($from <- &$state_a, $to <- &$state_b, $guard <- (g)) { ... }` |
| Event | `on: clock \| trigger \| reset \| <signal>` (default `trigger`) | implicit: evaluated on every `clock` / `trigger` / signal delivered to the machine |
| Output | `out: expr` | `$output <- expr;` inside the block |
| Probability | `prob: p` | `$prob <- p` |
| Continuous step | `eval: { ... }` | body of the transition block |
| Typical use | small, declarative machines, DFA/Markov/continuous models | machines whose actions mutate several fields; the runtime FSMs of Sections 9-12 |

Mixing the forms **within one `$stmac`** is rejected (`ERR_STMAC_MIXED_SYNTAX`).

### 1.6.2 Execution class of every control

All controls obey the Hyper-Async execution model. A `$stmac` step is **ASYNC** by default: the machine is a cooperative actor owned by one `$routine`, its event ring is a bounded MPSC `$chan_ring` in `$vmem.$tier0_cache`/`$tier2_dram`, and `clock`/`trigger` enqueue an event and return a `$handle[()]` that completes through `$intr` when the run-to-completion step has finished. Only the active-state-pointer commit is a minimal internal gate.

| Control | Effect | Execution class | Notes |
| :--- | :--- | :--- | :--- |
| `start <sm>` | enter `$init`, run entry action | ASYNC (`$handle`) | idempotent after first success |
| `clock <sm>` | enqueue one synchronous step | ASYNC; the **state-pointer commit** inside is SYNC-GATE (single CAS, `__pipeline__` slot-commit class) | bulk form `clock arr` steps every element (SIME) |
| `trigger <sm>` / `trigger <sm>.<signal>` | evaluate event-driven transitions now | ASYNC | signals are typed (payload struct) |
| `pause <sm>` | stop dequeuing events; queued events retained | ASYNC | state and counters preserved |
| `restart <sm>` | clear history/telemetry, re-enter `$init` | ASYNC | outstanding handles complete with `ERR_STMAC_RESTARTED` |
| `hlt <sm>` | disable and free the machine | ASYNC; **constant-time zeroization** of secret-tagged state fields is SYNC-GATE | releases event ring |
| `reset <sm>` | take the reset edge to the default reset state | ASYNC | hardware reset edge may arrive as `$intr` top half (SYNC-GATE ack only) |
| `<sm>.$state` read | snapshot reference to the active state struct | wait-free load (no gate) | torn-read free: see Section 1.7 |
| `<sm>.$telemetry` read | transition count, time-in-state, last timestamp | wait-free load | 64-byte cache-line padded counters |

## 1.7 Run-to-Completion Semantics, Transition Selection & Memory Model

**Run-to-completion (RTC) step.** Each dequeued event is processed to completion before the next event is dequeued; events delivered while a step runs are queued, never re-entered.

1. Dequeue event `e` (FIFO; the `$p0` lane of the machine's `$tc` is served first when the machine is `$tc`-attached).
2. Compute the *enabled set*: transitions with `from == active state`, event matching `e`, and guard evaluating `true`. Guards are **pure** (no assignments, no I/O, no blocking); a guard containing a side effect is rejected at compile time (`ERR_STMAC_IMPURE_GUARD`).
3. Select exactly one transition: (a) declaration order among enabled transitions of the *same* source state; (b) for `markov-chain` the enabled set is the full probability row and the successor is **drawn**, not picked by order (Section 3.3); (c) for the DFA/`regular-expressions` models more than one enabled transition from one source is a determinism violation reported by `vetra check --strict-stmac` (`ERR_STMAC_NONDETERMINISTIC` for `finite-state-automaton` marked DFA, and a legal set-of-states step for NFA).
4. Run, in order: exit action of the source (if declared), the transition body / `out:` / `eval:`, **commit** (atomic CAS of the active-state pointer, SYNC-GATE), entry action of the target (Moore outputs are emitted here).
5. Update telemetry; complete the `$handle` of the originating `clock`/`trigger`.

If no transition is enabled the event is **discarded** (no error) and telemetry records a `dropped_events` count; `vetra check --strict-stmac` additionally reports source states that have no transition for a declared event as a warning (not an error).

**Transition kinds.**

| Kind | `from` vs `to` | Exit/entry actions | Typical use |
| :--- | :--- | :--- | :--- |
| External | `from != to` | exit(from), entry(to) | normal edge |
| Self (external self-loop) | `from == to` | exit then entry both run | restart a timer, re-emit Moore output |
| Internal | action only, `to` omitted in Form E | neither runs | counters, logging; no state change |

**State identity and memory.** The active state is a pointer-sized tagged reference (`&$state_*`) into the machine's *state arena*: one slab slot per declared state struct, each cache-line aligned (`@align(64)` when the struct is `<= 64` bytes), placed in `$vmem.$tier0_cache` for `$nano_routine`/`$micro_routine` owners and `$vmem.$tier2_dram` otherwise. Large continuous state vectors (Section 4) may be placed in `$tier1_vram` by the owner annotation of the host `$bulk`. State structs are plain data: they are `Send`, may be serialized (`.vsm`), and may not contain references with a lifetime shorter than the machine.

**Thread safety.** A `$stmac` has exactly one *owner* routine. Any routine may `trigger`/`clock` it (enqueue is lock-free MPSC). `.$state` / `.$telemetry` reads from any thread are wait-free and return a consistent snapshot (seqlock over the state slot; a reader never sees a half-updated `$struct`). Concurrent structural mutation uses the epoch scheme of Section 7.6.

**Determinism.** Given the same initial state, event sequence, and (for stochastic models) the same seed, every model produces a bit-identical trajectory on x86-64 and ARM64 provided the continuous models evaluate their `eval:` bodies inside a `$fenv: ($round <- FE_TONEAREST)` block, whose compiler barrier forbids FMA re-association across the boundary -- see Section 4.3.

**Complexity.** Step cost is `O(k)` in the number of transitions leaving the active state for Form E/G machines compiled to guarded chains, and `O(1)` when the compiler emits a jump table (all guards are equality tests on one discriminant: DFA, regex, Mealy/Moore on enums). `markov-chain` step is `O(1)` with the alias method (Section 3.3) and `O(k)` with inverse-CDF.


---

# 2. DISCRETE & CLASSICAL FINITE AUTOMATA MODELS

## 2.1 General Finite State Machine (finite-state-machines)
- Formal discrete sequential controller.

```vetra
# Every state is defined as an individual $struct
$struct: $name <- "FsmOffState"{
    int32 id <- 0;
    str status <- "POWER_OFF";
    bool power_rail_en <- false;
}

$struct: $name <- "FsmBootState"{
    int32 id <- 1;
    str status <- "BOOTING";
    int32 boot_progress <- 0;
    float32 voltage <- 3.3;
}

$struct: $name <- "FsmReadyState"{
    int32 id <- 2;
    str status <- "READY";
    int64 uptime_ticks <- 0;
}

$stmac: ($name <- "power_sequencer"; $model <- finite-state-machines){
    $states: [$struct:FsmOffState, $struct:FsmBootState, $struct:FsmReadyState];
    $init: $struct:FsmOffState;

    $transition: (from: FsmOffState, to: FsmBootState, on: trigger, if: pwr_switch === true);
    $transition: (from: FsmBootState, to: FsmReadyState, on: clock, if: boot_progress >= 100);
    $transition: (from: FsmReadyState, to: FsmOffState, on: trigger, if: pwr_switch === false);
}
```

## 2.2 Finite State Automaton (finite-state-automaton / DFA & NFA)
- Symbol recognition engine for formal languages, protocol handshakes, and packet verification.
- Accept states are explicitly designated by embedding `bool is_accept <- true;` inside the state struct.

```vetra
# Deterministic Finite Automaton (DFA) recognizing binary sequence "101"
$struct: $name <- "DfaStartState"{
    int32 id <- 0;
    bool is_accept <- false;
}

$struct: $name <- "DfaSaw1State"{
    int32 id <- 1;
    bool is_accept <- false;
}

$struct: $name <- "DfaSaw10State"{
    int32 id <- 2;
    bool is_accept <- false;
}

$struct: $name <- "DfaAcceptState"{
    int32 id <- 3;
    bool is_accept <- true;        # String accepted
}

$stmac: ($name <- "binary_pattern_dfa"; $model <- finite-state-automaton){
    $states: [$struct:DfaStartState, $struct:DfaSaw1State, $struct:DfaSaw10State, $struct:DfaAcceptState];
    $init: $struct:DfaStartState;

    # Transitions over alphabet {0, 1}
    $transition: (from: DfaStartState, to: DfaSaw1State, on: clock, if: symbol === 1);
    $transition: (from: DfaStartState, to: DfaStartState, on: clock, if: symbol === 0);

    $transition: (from: DfaSaw1State, to: DfaSaw10State, on: clock, if: symbol === 0);
    $transition: (from: DfaSaw1State, to: DfaSaw1State, on: clock, if: symbol === 1);

    $transition: (from: DfaSaw10State, to: DfaAcceptState, on: clock, if: symbol === 1);
    $transition: (from: DfaSaw10State, to: DfaStartState, on: clock, if: symbol === 0);

    $transition: (from: DfaAcceptState, to: DfaSaw1State, on: clock, if: symbol === 1);
    $transition: (from: DfaAcceptState, to: DfaSaw10State, on: clock, if: symbol === 0);
}
```

## 2.3 Mealy Machine (mealy-machine)
- Output is determined dynamically by **both the current state struct AND current input**: $output = \lambda(S_t, I_t)$.
- The transition declaration defines the generated `out:` action.

```vetra
$struct: $name <- "MealyIdle"{ int32 id <- 0; }
$struct: $name <- "MealyActive"{ int32 id <- 1; }

$stmac: ($name <- "edge_detector"; $model <- mealy-machine){
    $states: [$struct:MealyIdle, $struct:MealyActive];
    $init: $struct:MealyIdle;

    # Output produced during transition edge evaluation
    $transition: (from: MealyIdle, to: MealyActive, on: clock, if: pin === 1, out: emit_pulse(0x01));
    $transition: (from: MealyActive, to: MealyActive, on: clock, if: pin === 1, out: emit_level(0x00));
    $transition: (from: MealyActive, to: MealyIdle, on: clock, if: pin === 0, out: emit_pulse(0xFF));
    $transition: (from: MealyIdle, to: MealyIdle, on: clock, if: pin === 0, out: emit_level(0x00));
}
```

## 2.4 Moore Machine (moore-machine)
- Output is determined **solely by the active state struct**: $output = \lambda(S_t)$.
- Output values and signals are declared as explicit fields inside each state's `$struct`. When the machine enters a state struct, the output fields are emitted synchronously.

```vetra
$struct: $name <- "MooreGreen"{
    int32 id <- 0;
    int32 light_code <- 0b001;     # Green light output pin
    int32 duration_sec <- 30;
}

$struct: $name <- "MooreYellow"{
    int32 id <- 1;
    int32 light_code <- 0b010;     # Yellow light output pin
    int32 duration_sec <- 5;
}

$struct: $name <- "MooreRed"{
    int32 id <- 2;
    int32 light_code <- 0b100;     # Red light output pin
    int32 duration_sec <- 25;
}

$stmac: ($name <- "traffic_controller_sm"; $model <- moore-machine){
    $states: [$struct:MooreGreen, $struct:MooreYellow, $struct:MooreRed];
    $init: $struct:MooreGreen;

    $transition: (from: MooreGreen, to: MooreYellow, on: clock, if: timer >= MooreGreen.duration_sec);
    $transition: (from: MooreYellow, to: MooreRed, on: clock, if: timer >= MooreYellow.duration_sec);
    $transition: (from: MooreRed, to: MooreGreen, on: clock, if: timer >= MooreRed.duration_sec);
}
```

## 2.5 Regular Expressions Automata (regular-expressions)
- Character-class matching, quantifiers, and pattern recognition implemented via compiled state structs without backtracking.

```vetra
$struct: $name <- "RegexInitState"{ int32 id <- 0; bool is_accept <- false; }
$struct: $name <- "RegexWordCharState"{ int32 id <- 1; bool is_accept <- true; char8 matched; }
$struct: $name <- "RegexDigitState"{ int32 id <- 2; bool is_accept <- true; int32 digit_val; }

$stmac: ($name <- "ident_regex_fsa"; $model <- regular-expressions){
    $states: [$struct:RegexInitState, $struct:RegexWordCharState, $struct:RegexDigitState];
    $init: $struct:RegexInitState;

    # Pattern: [a-zA-Z_][a-zA-Z0-9_]*   (identifier; accepts "a", "_x9", rejects "9a" and "")
    $transition: (from: RegexInitState, to: RegexWordCharState, on: clock, if: is_alpha(char) || char === '_');
    $transition: (from: RegexWordCharState, to: RegexWordCharState, on: clock, if: is_alpha(char) || char === '_');
    $transition: (from: RegexWordCharState, to: RegexDigitState, on: clock, if: is_digit(char));
    $transition: (from: RegexDigitState, to: RegexDigitState, on: clock, if: is_digit(char));
    $transition: (from: RegexDigitState, to: RegexWordCharState, on: clock, if: is_alpha(char) || char === '_');
}
```

## 2.6 Automata Construction, Minimisation & Equivalence

These are the compile-time and library algorithms behind models 1-4 and 6. All run in the compiler (`$comptime`) when the machine is fully static and in `$std::regex` ([`std-regex-library.md`](../std/core/std-regex-library.md)) when a pattern string is lowered at run time. They allocate only scratch in `$vmem.$tier2_dram` and are ASYNC when invoked on large automata through the toolchain daemon.

| Algorithm | Input -> Output | Time | Space | Notes |
| :--- | :--- | :---: | :---: | :--- |
| Thompson construction | regex AST -> NFA with epsilon edges | `O(m)` | `O(m)` | `m` = pattern length; at most `2m` states |
| Epsilon-closure + subset construction | NFA (`n` states) -> DFA | `O(2^n * k)` worst, typically `O(d * k)` | `O(2^n)` worst | `k` = alphabet size, `d` = DFA states built; construction is **lazy** for run-time matching with a bounded state cache |
| Hopcroft minimisation | DFA (`n` states) -> minimal DFA | `O(k * n log n)` | `O(k * n)` | unique minimal DFA up to renaming; Moore partition refinement is the `O(n^2 k)` fallback |
| Complement | complete DFA -> DFA | `O(n)` | `O(1)` extra | swap `is_accept`; requires a **complete** DFA (add one dead sink state) |
| Product (intersection / union) | DFA x DFA -> DFA | `O(n1 * n2 * k)` | `O(n1 * n2)` | accept = `a1 && a2` / `a1 \|\| a2` |
| Emptiness / reachability | DFA -> bool | `O(n * k)` | `O(n)` | BFS from `$init` over accept states; unreachable states are a warning |
| Equivalence of two DFAs | -> bool | `O(k * n alpha(n))` | `O(n)` | Hopcroft-Karp union-find on the product |
| Mealy -> Moore | `n` states, `o` outputs -> at most `n * o` states | `O(n * o * k)` | `O(n * o)` | new states are `(state, last output)` pairs |
| Moore -> Mealy | `n` states -> `n` states | `O(n * k)` | `O(n)` | transition output = output field of the target state struct |

**NFA execution.** A `finite-state-automaton` stmac whose Form-E transitions leave one source with several matching edges is an NFA. It is stepped as a *set of active state structs* kept in a dense bitset (`BUF[PIPO:bool:N]`, one bit per state, `N <= 64` fits one register; `N <= 512` one `zmm`); `clock` advances the whole set with one table gather per symbol. `<sm>.$state` returns the lowest-numbered active state and `<sm>.$state_set` the full set. Accept = any active state has `is_accept === true`. There is no backtracking, so worst-case input of length `L` costs `O(L * n)`, never exponential (the guarantee shared with RE2 and Rust `regex`; PCRE2, `java.util.regex` and Python `re` are backtracking engines and are *not* the model Vetra provides).

**Worked example: NFA vs DFA size.** Language: binary strings whose *second symbol from the end* is `1`. The NFA needs 3 states; the equivalent minimal DFA needs `2^2 = 4` (it must remember the last two symbols). The NFA is declared directly; the compiler derives and minimises the equivalent DFA when a DFA-typed machine is requested, and `vetrac compile --dump-state-machine` emits both automata for inspection.

```vetra
$struct: $name <- "NfaScan"   { int32 id <- 0; bool is_accept <- false; }
$struct: $name <- "NfaSaw1"   { int32 id <- 1; bool is_accept <- false; }
$struct: $name <- "NfaTail"   { int32 id <- 2; bool is_accept <- true;  }

$var: int32 symbol <- 0;

$stmac: ($name <- "second_from_last_is_one"; $model <- "finite-state-automaton"){
    $states: [$struct:NfaScan, $struct:NfaSaw1, $struct:NfaTail];
    $init: $struct:NfaScan;

    # Two edges on symbol 1 from NfaScan => NondeterministicStep (legal for NFA)
    $transition: (from: NfaScan, to: NfaScan, on: clock, if: symbol === 0);
    $transition: (from: NfaScan, to: NfaScan, on: clock, if: symbol === 1);
    $transition: (from: NfaScan, to: NfaSaw1, on: clock, if: symbol === 1);
    $transition: (from: NfaSaw1, to: NfaTail, on: clock, if: symbol === 0);
    $transition: (from: NfaSaw1, to: NfaTail, on: clock, if: symbol === 1);
}

$test: "nfa_second_from_last" {
    $var: Arr[int32:5] word <- [0, 1, 0, 0, 1];     # 4th symbol (second from end) is 0 -> reject
    start second_from_last_is_one;
    for (i in 0..5) {
        symbol <- word[i];
        await clock second_from_last_is_one;
    }
    assert_true(!second_from_last_is_one.$state_set.any_accept());
    restart second_from_last_is_one;
    word <- [1, 0, 1, 1, 0];                        # second from end is 1 -> accept
    for (i in 0..5) {
        symbol <- word[i];
        await clock second_from_last_is_one;
    }
    assert_true(second_from_last_is_one.$state_set.any_accept());
}
```

> **PENDING CONVENTION (R2-A2-02)**: `<sm>.$state_set` (the active-state *set* of an NFA) and its `any_accept()` query are not defined in the conventions; `<sm>.$state` (single state) is. Proposed form documented above.

**Mealy / Moore timing.** In hardware lowering a Moore output is a register (changes only on the clock edge, one cycle latency, glitch-free); a Mealy output is combinational in `(state, input)` and can change between clock edges, so a Mealy output that feeds another machine's guard creates a combinational path -- the scheduler therefore delivers Mealy outputs as the *next* event, not re-entrantly (RTC rule, Section 1.7).

**Engine comparison.**

| Engine | Guarantee | Backtracking | Vetra equivalent |
| :--- | :--- | :---: | :--- |
| RE2 (C++), Rust `regex`/`regex-automata` | linear time `O(L * n)` | no | `regular-expressions` model, `$std::regex` DFA/NFA modes |
| PCRE2, Java `Pattern`, Python `re` | exponential worst case (catastrophic backtracking) | yes | not provided as a model; `$std::regex` runs back-references and look-around only in an opt-in recurrent-memory matcher (live forks in a volatile memory, cost and memory budgets, no backtracking), and its default engine is the counting divergent automaton (`O(m)` states, `O(len)` time) |
| Ragel / flex generated scanners | DFA jump tables, zero allocation | no | `finite-state-automaton` compiled to a jump table (Section 1.7 complexity) |
| Boost.SML / Boost.MSM | compile-time transition table, `O(1)` dispatch | n/a | Form E/G with all-equality guards |

---

# 3. STOCHASTIC & PROBABILISTIC STATE SYSTEMS

## 3.1 Markov Chain (markov-chain)
- A memoryless stochastic model where the probability of transitioning to state $S_{t+1}$ depends solely on current state $S_t$:
  $$P(S_{t+1} = j \mid S_t = i) = P_{ij}$$
- Every state struct defines a transition probability distribution vector whose components sum to $1.0$.

```vetra
$struct: $name <- "MarketBullState"{
    int32 id <- 0;
    str regime <- "BULL";
    float32 prob_to_bull <- 0.80;
    float32 prob_to_bear <- 0.15;
    float32 prob_to_sideways <- 0.05;
}

$struct: $name <- "MarketBearState"{
    int32 id <- 1;
    str regime <- "BEAR";
    float32 prob_to_bull <- 0.20;
    float32 prob_to_bear <- 0.70;
    float32 prob_to_sideways <- 0.10;
}

$struct: $name <- "MarketSidewaysState"{
    int32 id <- 2;
    str regime <- "SIDEWAYS";
    float32 prob_to_bull <- 0.35;
    float32 prob_to_bear <- 0.35;
    float32 prob_to_sideways <- 0.30;
}

$stmac: ($name <- "regime_markov_chain"; $model <- markov-chain){
    $states: [$struct:MarketBullState, $struct:MarketBearState, $struct:MarketSidewaysState];
    $init: $struct:MarketBullState;

    # Stochastic transitions with probability weights
    $transition: (from: MarketBullState, to: MarketBullState, on: clock, prob: MarketBullState.prob_to_bull);
    $transition: (from: MarketBullState, to: MarketBearState, on: clock, prob: MarketBullState.prob_to_bear);
    $transition: (from: MarketBullState, to: MarketSidewaysState, on: clock, prob: MarketBullState.prob_to_sideways);

    $transition: (from: MarketBearState, to: MarketBullState, on: clock, prob: MarketBearState.prob_to_bull);
    $transition: (from: MarketBearState, to: MarketBearState, on: clock, prob: MarketBearState.prob_to_bear);
    $transition: (from: MarketBearState, to: MarketSidewaysState, on: clock, prob: MarketBearState.prob_to_sideways);

    $transition: (from: MarketSidewaysState, to: MarketBullState, on: clock, prob: MarketSidewaysState.prob_to_bull);
    $transition: (from: MarketSidewaysState, to: MarketBearState, on: clock, prob: MarketSidewaysState.prob_to_bear);
    $transition: (from: MarketSidewaysState, to: MarketSidewaysState, on: clock, prob: MarketSidewaysState.prob_to_sideways);
}
```

## 3.2 Transition Probability Matrix ($matrix)
- Direct declaration of transition probability matrices where each row sums to $1.0$:

```vetra
$matrix: ($name <- "markov_transition_matrix"; $dim <- [3, 3]){
    [0.80, 0.15, 0.05],
    [0.20, 0.70, 0.10],
    [0.35, 0.35, 0.30]
}
```

## 3.3 Markov Chains in Depth: Validation, Sampling, Long-Run Behaviour, CTMC & HMM

**Row-stochastic validation.** At compile time (all probabilities literal) or at `start` (probabilities read from state fields) the runtime checks, for every source state `i`, that each `P_ij` is in `[0, 1]` and `|sum_j P_ij - 1| <= 1e-9` for `float64` rows (`1e-5` for `float32`, `1e-2` for `float16`/`bf16`). A violating row is `ERR_STMAC_ROW_NOT_STOCHASTIC` (Section 14); the offending row index is reported in the diagnostic. Rows of the form `P_ii = 1` define *absorbing* states.

**Sampling a successor** (per `clock`):

| Method | Setup | Per-step | Space | When selected |
| :--- | :---: | :---: | :---: | :--- |
| Inverse CDF, linear scan | `O(k)` row prefix sums | `O(k)` | `O(k)` | `k <= 8` |
| Inverse CDF, binary search | `O(k)` | `O(log k)` | `O(k)` | `8 < k <= 64` |
| Walker/Vose alias table | `O(k)` | `O(1)` (one uniform draw split into index + coin) | `O(2k)` | `k > 64`, or when the row is reused `> k` times |

Randomness comes from `$std::numerics::random` ([`std-numerics-library.md`](../std/math/std-numerics-library.md)): the machine owns one engine (`Xoshiro256StarStar` default, `Philox4x32_10` when the machine is a `SIME` array so every lane has an independent counter-based stream). The seed is part of the checkpointed state, so a restored machine continues the *same* trajectory. Drawing is branch-free on SIMD targets (compare-and-mask against the prefix sums).

**n-step distributions and stationary behaviour.** With the row-stochastic matrix `P` (a `$mat`, Section 3.2) and an initial row vector `pi0`, `pi_n = pi0 @ P ** n`. The stationary distribution `pi` solves `pi @ P = pi`, `sum(pi) = 1`; it is the left eigenvector of `P` for eigenvalue 1 (`$eigvec`) or the fixed point of power iteration. For an irreducible aperiodic chain it is unique and `pi_n -> pi` geometrically at rate `|lambda_2|`.

Worked example for the regime chain of Section 3.1 (`P` rows `[0.80, 0.15, 0.05]`, `[0.20, 0.70, 0.10]`, `[0.35, 0.35, 0.30]`). Solving `pi P = pi` exactly gives `pi = (70/131, 49/131, 12/131) = (0.534351, 0.374046, 0.091603)`: the chain spends 53.4% of steps in `BULL`, 37.4% in `BEAR`, 9.2% in `SIDEWAYS`. The expected sojourn time in a state is `1 / (1 - P_ii)`: BULL 5.0, BEAR 3.33, SIDEWAYS 1.43 steps.

```vetra
$matrix: ($name <- "regime_p"; $dim <- [3, 3]){
    [0.80, 0.15, 0.05],
    [0.20, 0.70, 0.10],
    [0.35, 0.35, 0.30]
}

$fn:"stationary_by_power_iteration"($mat[f64, 3, 3] P, f64 tol <- 1e-12) -> Result[$vec[f64, 3], StmacError] {
    $var: $vec[f64, 3] pi <- $vec[f64, 3][1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0];
    for (iter in 0..100_000) {
        $var: $vec[f64, 3] next <- pi @ P;                 # row-vector times matrix
        $var: f64 delta <- (next - pi).norm_inf();
        pi <- next;
        if (delta < tol) { $ret Ok(pi); }
    }
    $ret Err(StmacError::ERR_STMAC_MARKOV_NO_CONVERGENCE);
}

$test: "regime_chain_stationary_distribution" {
    $var: $vec[f64, 3] pi <- stationary_by_power_iteration(regime_p).unwrap();
    assert_true(abs(pi[0] - 70.0 / 131.0) < 1e-9);
    assert_true(abs(pi[1] - 49.0 / 131.0) < 1e-9);
    assert_true(abs(pi[2] - 12.0 / 131.0) < 1e-9);
}
```

Power iteration converges at rate `|lambda_2|`; for this `P` the other eigenvalues solve `x^2 - 0.8 x + 0.1275 = 0` (trace `1.8 = 1 + lambda_2 + lambda_3`, determinant `0.1275 = lambda_2 * lambda_3`), i.e. `lambda_2 = 0.5803`, `lambda_3 = 0.2197`, so `tol = 1e-12` needs about `ln(1e-12) / ln(0.5803) = 51` iterations (47 in a reference run, because the starting error is below 1).

**Absorbing chains.** Reorder states so transient states `T` come first: `P = [[Q, R], [0, I]]`. The fundamental matrix `N = (I - Q)^(-1)` (`$inv`) gives expected visits; `N @ 1` is expected steps to absorption; `B = N @ R` is the absorption probability matrix. All are `O(t^3)` in the number `t` of transient states.

**Continuous-time Markov chains (CTMC).** Declared in the same model with `rate:` in place of `prob:` (generator matrix `Q`, `q_ij >= 0` off-diagonal, rows sum to 0). Holding time in state `i` is `Exp(-q_ii)`; the successor is drawn from `q_ij / (-q_ii)`. Simulation uses the Gillespie direct method: one draw for the time, one for the successor. `P(t) = $expm(Q * t)` via Pade (Section 3.3 of the vector/matrix spec). Uniformisation (`lambda >= max_i(-q_ii)`) turns a CTMC into a DTMC with `P = I + Q / lambda` for numerically stable transient analysis.

> **PENDING CONVENTION (R2-A2-03)**: the `rate:` transition attribute (CTMC) is not defined in the conventions; `prob:` (DTMC) is. Proposed: identical syntax to `prob:`, units 1/second, mutually exclusive with `prob:` in one machine.

**Hidden Markov models.** A hidden-state `markov-chain` plus an emission distribution per state struct is an HMM. Inference (forward `O(T k^2)`, Viterbi `O(T k^2)` with backpointers, Baum-Welch EM) is provided by `$std::ml` and is **outside** the `$stmac` core; the `$stmac` supplies the transition matrix and the `$state` stream. Tied to the lane rule of the hybrid ML/DL law (`E6004`/`E6005`): a fitted HMM inside a `$ppl` must be frozen `$static`.

**Edge cases.** (1) A *reducible* chain has no unique stationary distribution; power iteration returns a limit that depends on `pi0`. (2) A *periodic* chain (e.g. a deterministic 2-cycle) never converges: power iteration oscillates and returns `ERR_STMAC_MARKOV_NO_CONVERGENCE`; use the Cesaro average. (3) `float32` rows can drift from stochastic after repeated multiplication; renormalise every 1024 steps. (4) Probability 0 edges are never taken even when the guard of a sibling fails.

| Python / C++ / Rust / Java | Vetra |
| :--- | :--- |
| `numpy.random.choice(p=...)`, `random.choices` | row draw by inverse CDF / alias (built in) |
| `scipy.stats.rv_discrete`, `std::discrete_distribution` | alias table inside the `markov-chain` model |
| `rand::distributions::WeightedIndex` (Rust) | same |
| `pomegranate`, `hmmlearn`, `statrs` | `$std::ml` HMM + `markov-chain` stmac |
| Apache Commons Math `MarkovChain` helpers | `$mat ** n`, `$eigvec`, absorbing-chain formulas above |

---

# 4. CONTINUOUS & HYBRID STATE SYSTEMS

- **NOTE**: Full linear state-space canonical realizations (`CCF`/`OCF`/`Modal`/Balanced Truncation), exact `Padé` discretization, LQR/Riccati synthesis, and non-linear state-space **localization/linearization methods** (Equilibrium Trim + Taylor Jacobian, Gain-Scheduled LPV Mesh, Lie-Derivative Feedback Linearization, `EKF`/`UKF`, Describing Functions) are provided natively by [`$std::signals`](../std/math/std-signals-library.md) (`$std::signals::statespace` & `$std::signals::linearize`), backed by stiff/symplectic ODE, DAE, and PDE solvers in [`$std::advmath`](../std/math/std-advanced-math-library.md) (`$std::advmath::diff_eq` & `$std::advmath::fields`).

## 4.1 Non-Finite Continuous Linear State Systems (non-finite continuous linear state systems)
- Systems governed by continuous linear state-space differential equations:
  $$\dot{x}(t) = A x(t) + B u(t)$$
  $$y(t) = C x(t) + D u(t)$$
- State coordinate vectors, velocities, inputs, and integration step sizes ($\Delta t$) reside inside the state struct.

```vetra
$struct: $name <- "LinearMotionState"{
    Arr[float64:3] position <- [0.0, 0.0, 0.0];      # State vector x
    Arr[float64:3] velocity <- [10.0, 0.0, 0.0];     # Velocity dx/dt
    Arr[float64:3] acceleration <- [0.0, -9.81, 0.0]; # Input vector u
    float64 dt <- 0.001;                              # Simulation time step delta
}

$stmac: ($name <- "ballistic_linear_system"; $model <- non-finite continuous linear state systems){
    $states: [$struct:LinearMotionState];
    $init: $struct:LinearMotionState;

    # Continuous integration step evaluated per clock tick
    $transition: (
        from: LinearMotionState,
        to: LinearMotionState,
        on: clock,
        eval: {
            # Euler integration step
            LinearMotionState.velocity += LinearMotionState.acceleration * LinearMotionState.dt;
            LinearMotionState.position += LinearMotionState.velocity * LinearMotionState.dt;
        }
    );
}
```

## 4.2 Non-Finite Continuous Non-Linear State Systems (non-finite continuous non-linear state systems)
- Continuous state space governed by non-linear dynamics:
  $$\dot{x}(t) = f(x(t), u(t))$$
- Principle of superposition does not apply; models limit-cycle oscillators, non-linear aerodynamics, and reaction-diffusion kinetics.

```vetra
# Van der Pol non-linear relaxation oscillator
$struct: $name <- "VanDerPolState"{
    float64 x <- 1.0;
    float64 y <- 0.0;             # dy/dt
    float64 mu <- 2.5;            # non-linear damping coefficient
    float64 dt <- 0.0005;
}

$stmac: ($name <- "vanderpol_oscillator"; $model <- non-finite continuous non-linear state systems){
    $states: [$struct:VanDerPolState];
    $init: $struct:VanDerPolState;

    $transition: (
        from: VanDerPolState,
        to: VanDerPolState,
        on: clock,
        eval: {
            # Runge-Kutta step for non-linear oscillator: d2x/dt2 - mu(1 - x^2)dx/dt + x = 0
            float64 dx = VanDerPolState.y;
            float64 dy = VanDerPolState.mu * (1.0 - (VanDerPolState.x ** 2)) * VanDerPolState.y - VanDerPolState.x;
            VanDerPolState.x += dx * VanDerPolState.dt;
            VanDerPolState.y += dy * VanDerPolState.dt;
        }
    );
}
```

## 4.3 Integrator Selection, Error Control, Stability & Hybrid (Flow + Jump) Systems

Every continuous model advances by one integration step per `clock`. The step is a numerical method applied to `x' = f(x, u)`; the machine's `eval:` body (or the transition body of Form G) is that method. The table lists the methods the toolchain and `$std::advmath::diff_eq` ([`std-advmath-diffeq-library.md`](../std/math/std-advmath-diffeq-library.md)) provide; the examples of Sections 4.1-4.2 use explicit/semi-implicit Euler for brevity.

| Method | Order | Evaluations of `f` per step | Stability | Use in `$stmac` |
| :--- | :-: | :-: | :--- | :--- |
| Explicit Euler | 1 | 1 | conditionally stable: `\|1 + h*lambda\| <= 1` | demos, very small `dt`, hardware-in-loop at fixed rate |
| Semi-implicit (symplectic) Euler | 1 | 1 | symplectic; bounded energy error for Hamiltonian systems | the ballistic example of Section 4.1 (velocity first, position with the *new* velocity) |
| Heun / RK2 | 2 | 2 | conditionally stable | light fixed-step |
| Classic RK4 | 4 | 4 | conditionally stable, stability interval `\|h*lambda\| < 2.785` on the real axis | default fixed-step method |
| Dormand-Prince RK45 (FSAL) | 5(4) | 6 (7th reused) | adaptive step `h` from embedded error estimate | `rtol=1e-6`, `atol=1e-9` defaults; machine telemetry exposes accepted/rejected steps |
| Verlet / leapfrog | 2 | 1 (reuse) | symplectic, time-reversible | N-body, molecular dynamics, orbital |
| Backward Euler / BDF(1-5) | 1-5 | Newton iterations | A-stable (L-stable for BE) | stiff systems, `eigenvalue ratio > 1e3` |
| Radau IIA(5) | 5 | Newton | L-stable | very stiff, DAE index 1 |

**Stability rules the runtime enforces.** (1) For explicit Euler on the test equation `x' = lambda x` the step is stable iff `|1 + h*lambda| < 1`; a state struct that carries a user-declared `max_eigenvalue` field lets the runtime reject `dt` above `2 / |lambda|` at `start`. (2) Fixed-step methods stop the machine with `ERR_STMAC_STEP_UNSTABLE` as soon as any state component becomes `nan`/`inf` (the `intr(0x05)` float trap of the constants reference) instead of letting it propagate. (3) Adaptive methods fail with `ERR_STMAC_INTEGRATOR_DIVERGED` if the step falls below `16 * epsilon * |t|`.

**Order and accuracy check.** Halving `dt` reduces the global error by `2^p` for a method of order `p`: Euler 2x, Heun 4x, RK4 16x. This is the standard convergence test used in the `$test:` below.

**RK4 for the Van der Pol machine** (replaces the Euler body of Section 4.2; `mu` is the stiffness parameter, `mu = 2.5` is mildly stiff):

```vetra
$fn:"vdp_rhs"(float64 x, float64 y, float64 mu) -> (float64, float64) {
    $ret (y, mu * (1.0 - x * x) * y - x);
}

$stmac: ($name <- "vanderpol_rk4"; $model <- "non-finite continuous non-linear state systems"){
    $states: [$struct:VanDerPolState];
    $init: $struct:VanDerPolState;

    $transition: (
        from: VanDerPolState, to: VanDerPolState, on: clock,
        eval: {
            $fenv: ($round <- FE_TONEAREST) {
                $var: float64 h <- VanDerPolState.dt;
                $var: (float64, float64) k1 <- vdp_rhs(VanDerPolState.x,                VanDerPolState.y,                VanDerPolState.mu);
                $var: (float64, float64) k2 <- vdp_rhs(VanDerPolState.x + 0.5 * h * k1.0, VanDerPolState.y + 0.5 * h * k1.1, VanDerPolState.mu);
                $var: (float64, float64) k3 <- vdp_rhs(VanDerPolState.x + 0.5 * h * k2.0, VanDerPolState.y + 0.5 * h * k2.1, VanDerPolState.mu);
                $var: (float64, float64) k4 <- vdp_rhs(VanDerPolState.x + h * k3.0,       VanDerPolState.y + h * k3.1,       VanDerPolState.mu);
                VanDerPolState.x += (h / 6.0) * (k1.0 + 2.0 * k2.0 + 2.0 * k3.0 + k4.0);
                VanDerPolState.y += (h / 6.0) * (k1.1 + 2.0 * k2.1 + 2.0 * k3.1 + k4.1);
            }
        }
    );
}

$fn:"euler_decay"(float64 h) -> float64 {
    $var: float64 x <- 1.0;
    for (i in 0..((1.0 / h) as u64)) { x <- x - h * x; }
    $ret x;
}

$test: "exponential_decay_order_of_accuracy" {
    # x' = -x, x(0) = 1  =>  x(1) = e^-1 = 0.36787944117144233
    $var: float64 e1 <- abs(euler_decay(0.01)  - 0.36787944117144233);
    $var: float64 e2 <- abs(euler_decay(0.005) - 0.36787944117144233);
    assert_true(e1 / e2 > 1.9 && e1 / e2 < 2.1);       # first-order: error halves with h
}
```

**Semi-implicit versus explicit Euler (clarification of Section 4.1).** In the ballistic example the velocity line executes first, so the position update uses the *new* velocity: this is symplectic (semi-implicit) Euler, not explicit Euler. For constant acceleration `a = (0, -9.81, 0)` and initial `v0 = (10, 0, 0)` it yields `x_n = x0 + v0 t_n + a * dt * t_n/2 + a t_n^2 / 2` per component, i.e. an `O(dt)` bias of `a*dt*t/2` relative to the exact parabola; swapping the two lines yields explicit Euler with the opposite-sign bias `-a*dt*t/2`.

**Hybrid automata (continuous flow + discrete jumps).** A hybrid system is a `$stmac` whose states carry a continuous vector and whose transitions have a *guard on the continuous state* and a *reset map*. The integrator must locate the guard crossing: the step is bisected until `|g| < event_tol`, then the reset runs (event detection, like `scipy.integrate.solve_ivp(events=...)`). Bouncing ball (height `h`, velocity `v`, restitution `c`):

```vetra
$struct: $state_ball_flight  { $id: 0; $name: "FLIGHT"; float64 h <- 10.0; float64 v <- 0.0; float64 c <- 0.8; float64 dt <- 0.001; u32 bounces <- 0; }
$struct: $state_ball_rest    { $id: 1; $name: "REST";   float64 h <- 0.0;  }

$stmac: ($name <- "bouncing_ball"; $model <- "non-finite continuous non-linear state systems") {
    $current_state: &$state_ball_flight;

    # flow: free fall, evaluated every clock
    $transition: ($from <- &$state_ball_flight, $to <- &$state_ball_flight, $guard <- (h > 0.0)) {
        $state_ball_flight.v += -9.81 * $state_ball_flight.dt;
        $state_ball_flight.h += $state_ball_flight.v * $state_ball_flight.dt;
    }
    # jump: impact with reset v <- -c * v
    $transition: ($from <- &$state_ball_flight, $to <- &$state_ball_flight, $guard <- (h <= 0.0 && v < -0.01)) {
        $state_ball_flight.h <- 0.0;
        $state_ball_flight.v <- -$state_ball_flight.c * $state_ball_flight.v;
        $state_ball_flight.bounces++;
    }
    # Zeno cut-off: bounce velocity below threshold -> come to rest
    $transition: ($from <- &$state_ball_flight, $to <- &$state_ball_rest, $guard <- (h <= 0.0 && abs(v) <= 0.01)) {
        $current_state <- &$state_ball_rest;
    }
}
```

The restitution `c < 1` makes the bounce times a convergent geometric series: the first fall takes `t0 = sqrt(2*h0/g) = 1.428 s` (`h0 = 10 m`, `g = 9.81`), each later flight lasts `2*c^k*t0`, so the total time is `t0*(1 + 2c/(1-c)) = 12.85 s` for `c = 0.8` with infinitely many bounces in finite time -- a **Zeno** execution. A hybrid machine therefore *must* declare a cut-off transition (the `REST` state above; the `0.01 m/s` threshold is reached after `ln(0.01/14.007)/ln(0.8) = 33` bounces); without it `vetra check --strict-stmac` warns `ERR_STMAC_ZENO_RISK` and the runtime stops the machine after `2^20` jumps within one simulated second with `ERR_STMAC_INTEGRATOR_DIVERGED`.

**Linear systems and closed forms.** For `x' = A x` the exact step is `x(t+h) = $expm(A * h) @ x(t)` (Pade 13 with scaling-and-squaring, `O(n^3)` once, `O(n^2)` per step with the matrix cached); this removes truncation error and is preferred for time-invariant linear models when `A` is dense and `n <= 64`. Observability/controllability (`rank [B AB ... A^(n-1)B] = n`) and LQR synthesis live in `$std::signals` as stated in the section-opening note.

| Python / C++ / Rust / Java | Vetra |
| :--- | :--- |
| `scipy.integrate.solve_ivp` (`RK45`, `DOP853`, `Radau`, `BDF`, `LSODA`, events) | `$std::advmath::diff_eq::OdeSolver::solve_ivp`; stmac `clock` = one accepted step |
| `scipy.linalg.expm` | `$expm` |
| Boost.Odeint steppers (`runge_kutta4`, `controlled_runge_kutta`, `symplectic_rkn_sb3a_mclachlan`) | RK4 / RK45 / Verlet rows above |
| `ode_solvers`, `diffsol` (Rust), Apache Commons Math `FirstOrderIntegrator` | same |
| Simulink / Modelica hybrid events (zero-crossing) | hybrid-automaton transition with guard on state + reset body |

---

# 5. SPATIAL, FLUID & APPROXIMATED STATE SYSTEMS

## 5.1 Continuously Approximated Non-Finite State Systems (continuously approximated non finite state systems)
- Large or infinite discrete state populations (such as packet queues, chemical molecules, or distributed agents) approximated using continuous fluid limit equations and mean-field dynamics.

```vetra
$struct: $name <- "FluidQueueState"{
    float64 fluid_level <- 50000.0;    # continuous approximation of discrete packets
    float64 inflow_rate <- 12000.0;    # packets/sec fluid drift
    float64 service_capacity <- 15000.0;
    float64 dt <- 0.01;
}

$stmac: ($name <- "queue_fluid_approximator"; $model <- continuously approximated non finite state systems){
    $states: [$struct:FluidQueueState];
    $init: $struct:FluidQueueState;

    $transition: (
        from: FluidQueueState,
        to: FluidQueueState,
        on: clock,
        eval: {
            float64 net_rate = FluidQueueState.inflow_rate - FluidQueueState.service_capacity;
            FluidQueueState.fluid_level = max(0.0, FluidQueueState.fluid_level + (net_rate * FluidQueueState.dt));
        }
    );
}
```

## 5.2 Local Space-Time Approximated Non-Finite State Systems (local space-time approximated non finite state systems)
- Solves continuous physical fields across spatial coordinates and temporal intervals by breaking dimensions down into localized finite-element mesh grid cell structs.

```vetra
# Spatial mesh cell struct in 2D thermal conduction grid
$struct: $name <- "ThermalGridCell"{
    int32 grid_x;
    int32 grid_y;
    float64 temperature;
    float64 thermal_conductivity;
    Arr[float64:4] neighbor_temps;    # [North, South, East, West]
    float64 dt <- 0.001;
}

$stmac: ($name <- "heat_diffusion_mesh"; $model <- local space-time approximated non finite state systems){
    $states: [$struct:ThermalGridCell];
    $init: $struct:ThermalGridCell;

    $transition: (
        from: ThermalGridCell,
        to: ThermalGridCell,
        on: clock,
        eval: {
            # 2D discrete Laplacian finite-difference operator
            float64 laplacian = (neighbor_temps[0] + neighbor_temps[1] + neighbor_temps[2] + neighbor_temps[3]) - (4.0 * temperature);
            temperature += thermal_conductivity * laplacian * dt;
        }
    );
}
```

## 5.3 Stability Limits, Fluid-Limit Accuracy & Bulk Execution of Grid Machines

**Fluid queue worked numbers (Section 5.1).** With `inflow_rate = 12000`, `service_capacity = 15000` the drift is `-3000 packets/s`, so the initial level `50000` empties after `50000 / 3000 = 16.67 s`, i.e. `16.67 / 0.01 = 1667` steps at `dt = 0.01`; the `max(0.0, ...)` clamp makes the level an absorbing boundary at 0 (a reflecting boundary of the M/M/1 fluid limit). The fluid approximation is valid when the population is large: the relative error of the mean-field limit against the exact discrete chain scales as `O(1/sqrt(N))` (Kurtz's theorem); below `N ~ 100` use the exact `markov-chain` model instead. If `inflow_rate > service_capacity` the level grows linearly and the machine never terminates; add a `$guard` on `fluid_level >= capacity` to take a loss/shed state.

**Explicit diffusion stability (Section 5.2).** The 2-D thermal update `T += k * lap * dt` with unit grid spacing is the forward-time centred-space (FTCS) scheme; it is stable iff `k * dt <= 1/4` (in general `alpha * dt / dx^2 <= 1/(2d)` for `d` space dimensions: `1/2` in 1-D, `1/4` in 2-D, `1/6` in 3-D). With the example's `dt = 0.001` any `thermal_conductivity <= 250` is stable. The runtime check at `start` rejects violating configurations with `ERR_STMAC_STEP_UNSTABLE`. Courant-Friedrichs-Lewy (CFL) for advection: `c * dt / dx <= 1`. Implicit schemes (Crank-Nicolson, backward Euler with a sparse tridiagonal/ADI solve) are unconditionally stable and are provided by `$std::advmath::fields` ([`std-advmath-geometry-fields-library.md`](../std/math/std-advmath-geometry-fields-library.md)).

**Bulk execution of cell machines.** A mesh of `N` independent `ThermalGridCell` machines is stepped as one `SIME` bulk operation (Section 8.3): `clock cells` updates all cells from the **previous** step's neighbour values using a double-buffered pair of `Arr[$struct:ThermalGridCell:N]` (a Jacobi-style update; an in-place Gauss-Seidel update is a different, order-dependent scheme and is not what `clock cells` does). Neighbour exchange for a decomposed domain uses a halo of width 1 cell per face, copied through `$chan` rings between subdomains; compute and halo exchange overlap (ASYNC), with one barrier per step realised as a `RoutineWaitGroup` (a cache-padded atomic counter, not an OS barrier). Cell structs are padded to 64 bytes and tiled `16 x 16` (2 KB) to stay in `$tier0_cache`; the working set of `N = 4096` cells at 64 B is 256 KB (L2-resident).

**Boundary conditions** are expressed as additional states: `$state_cell_dirichlet` (fixed `temperature`, no update), `$state_cell_neumann` (mirror neighbour), `$state_cell_interior`; a cell machine's `$init` is chosen per cell by the mesh generator. Heat-equation test: with uniform `T = 100` interior, Dirichlet `T = 0` borders and `k*dt = 0.2`, the total thermal energy `sum(T)` must be non-increasing every step (discrete maximum principle); assert it in `$test:`.

```vetra
$fn:"grid_sum"($mat[f64, 18, 18] g) -> f64 {
    $var: f64 acc <- 0.0;
    for (i in 0..18) { for (j in 0..18) { acc += g[i, j]; } }
    $ret acc;
}

$test: "ftcs_total_energy_nonincreasing" {
    $var: $mat[f64, 18, 18] t_grid <- $mat[f64, 18, 18]::zeros();     # border rows/cols stay 0 (Dirichlet)
    for (i in 1..17) { for (j in 1..17) { t_grid[i, j] <- 100.0; } }
    $var: f64 prev <- grid_sum(t_grid);
    for (step in 0..500) {
        $var: $mat[f64, 18, 18] nxt <- t_grid;
        for (i in 1..17) { for (j in 1..17) {
            $var: f64 lap <- t_grid[i-1, j] + t_grid[i+1, j] + t_grid[i, j-1] + t_grid[i, j+1] - 4.0 * t_grid[i, j];
            nxt[i, j] <- t_grid[i, j] + 0.2 * lap;
        } }
        t_grid <- nxt;
        $var: f64 now <- grid_sum(t_grid);
        assert_true(now <= prev + 1e-9);
        prev <- now;
    }
}
```

| Scheme | Stability | Per-step cost (N cells) | Vetra location |
| :--- | :--- | :---: | :--- |
| FTCS explicit | `k dt/dx^2 <= 1/(2d)` | `O(N)` | cell `$stmac`, `SIME` |
| Backward Euler (implicit) | unconditional | `O(N)` (tridiagonal) to `O(N^1.5)` (2-D sparse LU) | `$std::advmath::fields` |
| Crank-Nicolson | unconditional, 2nd order | like backward Euler | `$std::advmath::fields` |
| Lax-Friedrichs / upwind (advection) | CFL `<= 1` | `O(N)` | cell `$stmac` |

---

# 6. NON-LINEAR CHAOTIC STATE SYSTEMS

## 6.1 Chaotic Dynamics & Sensitivity to Initial Conditions
- Deterministic, non-linear dynamical systems characterized by positive Lyapunov exponents, strange attractors, and extreme sensitivity to initial conditions (the butterfly effect).
- Requires double/quad precision (`float64` / `float128`) inside state structs to track sensitive state trajectories.

## 6.2 Lorenz Strange Attractor State Machine
- Classic chaotic system:
  $$\dot{x} = \sigma (y - x)$$
  $$\dot{y} = x (\rho - z) - y$$
  $$\dot{z} = x y - \beta z$$

```vetra
$struct: $name <- "LorenzChaoticState"{
    float64 x <- 0.1;
    float64 y <- 0.0;
    float64 z <- 0.0;
    float64 sigma <- 10.0;            # Prandtl number
    float64 rho <- 28.0;              # Rayleigh number
    float64 beta <- 2.6666667;        # Geometric factor (8/3)
    float64 dt <- 0.002;
    int64 step_count <- 0;
}

$stmac: ($name <- "lorenz_attractor"; $model <- non-linear chaotic state systems){
    $states: [$struct:LorenzChaoticState];
    $init: $struct:LorenzChaoticState;

    $transition: (
        from: LorenzChaoticState,
        to: LorenzChaoticState,
        on: clock,
        eval: {
            # Classical Lorenz equations
            float64 dx = LorenzChaoticState.sigma * (LorenzChaoticState.y - LorenzChaoticState.x);
            float64 dy = LorenzChaoticState.x * (LorenzChaoticState.rho - LorenzChaoticState.z) - LorenzChaoticState.y;
            float64 dz = (LorenzChaoticState.x * LorenzChaoticState.y) - (LorenzChaoticState.beta * LorenzChaoticState.z);

            LorenzChaoticState.x += dx * LorenzChaoticState.dt;
            LorenzChaoticState.y += dy * LorenzChaoticState.dt;
            LorenzChaoticState.z += dz * LorenzChaoticState.dt;
            LorenzChaoticState.step_count++;
        }
    );
}
```

## 6.3 Lyapunov Exponent Drift Detection & Divergence Control
- Using exponential divergence operators (`>>>`) to monitor trajectory divergence between perturbed state instances:

```vetra
if (abs(orbit_a.$state.x - orbit_b.$state.x) >>> divergence_threshold){
    # Exponential divergence detected (positive Lyapunov drift)
    trigger re_synchronize_orbits;
}
```

## 6.4 Quantitative Chaos Reference: Lorenz Invariants & Lyapunov Estimation

**Lorenz invariants** for the standard parameters `sigma = 10`, `rho = 28`, `beta = 8/3` (the example stores `beta = 2.6666667`): fixed points at the origin and at `(+-sqrt(beta*(rho-1)), +-sqrt(beta*(rho-1)), rho-1) = (+-8.4853, +-8.4853, 27)` (`sqrt(72) = 8.4853`), both of the latter unstable for `rho > 24.74`; the largest Lyapunov exponent is `lambda_1 ~ 0.9056 /s` (Lyapunov time `~ 1.10 s`), the Kaplan-Yorke dimension `~ 2.06`, and the trace of the Jacobian is `-(sigma + 1 + beta) = -13.667` so phase-space volume contracts at `e^(-13.667 t)`. Two orbits separated by `d0 = 1e-9` reach `O(1)` separation after `ln(1/1e-9)/0.9056 = 22.9 s`, so `float64` (`~1e-16` relative) limits any *pointwise* forecast to roughly `36 / 0.9056 = 40 s` of model time. The integration error of the Euler body of Section 6.2 (`dt = 0.002`) is first order and dominates after a few Lyapunov times: for quantitative work use RK4 (Section 4.3) or `Dop853`; statistical quantities (attractor shape, `lambda_1`) are robust, individual trajectories are not.

**Estimating the largest Lyapunov exponent (Benettin method).** Run a reference and a perturbed orbit, renormalise the separation to `d0` every `T_r` steps, and average `ln(d/d0)/(T_r*dt)`:

```vetra
$fn:"estimate_lyapunov_max"(float64 d0 <- 1e-8, u32 renorm_every <- 100, u32 n_renorms <- 20000) -> float64 {
    # orbit_a and orbit_b are two lorenz_attractor instances (Section 6.2)
    $var: float64 acc <- 0.0;
    for (r in 0..n_renorms) {
        for (s in 0..renorm_every) { clock orbit_a; clock orbit_b; }
        $var: float64 dx <- orbit_b.$state.x - orbit_a.$state.x;
        $var: float64 dy <- orbit_b.$state.y - orbit_a.$state.y;
        $var: float64 dz <- orbit_b.$state.z - orbit_a.$state.z;
        $var: float64 d <- sqrt(dx*dx + dy*dy + dz*dz);
        acc += ln(d / d0);
        $var: float64 scale <- d0 / d;                    # pull orbit_b back onto the d0-sphere
        orbit_b.$state.x <- orbit_a.$state.x + dx * scale;
        orbit_b.$state.y <- orbit_a.$state.y + dy * scale;
        orbit_b.$state.z <- orbit_a.$state.z + dz * scale;
    }
    $ret acc / ((n_renorms as float64) * (renorm_every as float64) * orbit_a.$state.dt);
}

$test: "lorenz_largest_lyapunov_exponent" {
    # converges slowly (error ~ 1/sqrt(total_time)); accept a generous window
    $var: float64 lam <- estimate_lyapunov_max();
    assert_true(lam > 0.7 && lam < 1.1);
}
```

**Divergence guard semantics.** `a >>> b` is true when `a > b * 1000` (equivalently `a >> e^b` in the log reading); it is a magnitude predicate, so `abs(orbit_a.x - orbit_b.x) >>> divergence_threshold` fires only after the separation exceeds a *thousand times* the threshold. Choose the threshold as the perturbation size `d0` for early warning. `re_synchronize_orbits` is an application signal (`trigger`) that copies one orbit's state into the other.

**Other chaotic reference systems** a `non-linear chaotic state systems` machine is commonly validated against: Rossler (`a = 0.2, b = 0.2, c = 5.7`, `lambda_1 ~ 0.071`), logistic map `x <- r x (1 - x)` (chaos for `r > 3.5699`, `lambda = ln 2` at `r = 4`), Henon map (`a = 1.4, b = 0.3`, `lambda_1 ~ 0.42`), double pendulum, Chua's circuit. A *map* (discrete-time) is a degenerate machine with `dt = 1` and no integration scheme; the same `clock` step applies.

---

# 7. STATE MACHINE MODIFICATION & METAPROGRAMMING

- **NOTE**: use `$` only when building state machine for the first time and `@` for modifying it.

## 7.1 Adding States and Transitions (@stmac.add)
```vetra
# Define new state struct
$struct: $name <- "MaintenanceState"{
    int32 id <- 5;
    str status <- "MAINTENANCE";
}

# Add state struct to state machine in-flight
@stmac: "power_sequencer".add{
    $state: $struct:MaintenanceState;
    $transition: (from: FsmReadyState, to: MaintenanceState, on: trigger, if: maint_flag === true);
    $transition: (from: MaintenanceState, to: FsmReadyState, on: trigger, if: maint_flag === false);
}
```

## 7.2 Modifying Transitions and Actions (@stmac.chg)
```vetra
@stmac: "power_sequencer".chg{
    $transition: (from: FsmBootState, to: FsmReadyState, on: clock, if: boot_progress >= 90);
}
```

## 7.3 Removing States and Transitions (@stmac.rm)
```vetra
@stmac: "power_sequencer".rm{
    $state: $struct:MaintenanceState;
}
```

## 7.4 Overloading State Machines ($overload)
```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@stmac: "power_sequencer"{
    $init: $struct:FsmBootState;
}
```

## 7.5 Namespacing State Machines (@namespace)
```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@stmac: "power_sequencer"{
    $init: $struct:FsmBootState;
}
```

## 7.6 Mutation Semantics: Epochs, Atomicity, Versioning & Validation

`@stmac.add` / `.chg` / `.rm` (Sections 7.1-7.3) are **transactional**: the block is validated as a whole against a *shadow copy* of the transition table, then published with a single atomic pointer swap.

1. **Validate** (off the hot path, ASYNC): every added state is an individual `$struct: $state_*` (`ERR_STMAC_STATE_NOT_STRUCT` = `E4001` otherwise); every `from`/`to` references a declared state (`ERR_STMAC_DANGLING_TRANSITION`); `markov-chain` rows still sum to 1 (`ERR_STMAC_ROW_NOT_STOCHASTIC`); the model-specific determinism rule still holds.
2. **Publish** (SYNC-GATE: one release-ordered pointer store of the new table descriptor).
3. **Reclaim**: the old table is retired through **epoch-based reclamation**. A machine step pins the current epoch for the duration of one RTC step; the old table is freed only when every step that pinned an earlier epoch has finished (no step ever observes a half-edited table). Cost: `O(#states + #transitions)` for validate and copy, `O(1)` publish, reclamation deferred by at most one step latency.

Rules:

| Operation | Allowed while the machine is running? | Active-state interaction | Failure |
| :--- | :---: | :--- | :--- |
| `.add` state / transition | yes | none | `ERR_STMAC_STATE_NOT_STRUCT`, `ERR_STMAC_DANGLING_TRANSITION` |
| `.chg` transition guard/target | yes | takes effect on the **next** dequeued event; the in-flight step uses the old table | `ERR_STMAC_DANGLING_TRANSITION` |
| `.rm` transition | yes | an event whose only enabled edge was removed is dropped | none |
| `.rm` state that is **not** active | yes | in-flight referencing transitions must also be removed in the same block | `ERR_STMAC_DANGLING_TRANSITION` |
| `.rm` the **active** state | no | the machine must first leave the state | `ERR_STMAC_REMOVE_ACTIVE_STATE` |
| `$init` change via `$overload` | only when stopped (`pause` + `restart`) | takes effect at next `start`/`restart` | `ERR_STMAC_EPOCH_CONFLICT` if running |
| Two concurrent mutation blocks | serialised by an MPSC mutation queue | second block validates against the first's result | `ERR_STMAC_EPOCH_CONFLICT` if the second was prepared against a stale version tag |

**`$overload` versioning.** `$overload <- "0.0.2"` stamps the patched table with a semantic-version tag; overloads apply in ascending version order and a lower tag never overrides a higher one. `@namespace: "Name"` scopes the patch to the machine registered under that namespace so two namespaces may each patch a machine called `power_sequencer`. The version history is part of the checkpoint (`.vsm`), so a restored machine replays to the same table.

**Mutation via `$@`.** A decorator on the `$stmac` header (Section 10) is applied once at declaration; mutation of a decorated machine re-applies decorators to the *new* table, so supervisory FSMs and `$on_transition` hooks survive `@stmac.add`.

```vetra
# Hot-patch a running machine in one validated transaction
$struct: $name <- "ThermalThrottleState"{ int32 id <- 6; str status <- "THROTTLE"; float32 duty_cycle <- 0.5; }

@stmac: "power_sequencer".add{
    $state: $struct:ThermalThrottleState;
    $transition: (from: FsmReadyState, to: ThermalThrottleState, on: trigger, if: die_temp_c > 95.0);
    $transition: (from: ThermalThrottleState, to: FsmReadyState, on: trigger, if: die_temp_c < 80.0);
}
@stmac: "power_sequencer".chg{
    $transition: (from: FsmBootState, to: FsmReadyState, on: clock, if: boot_progress >= 100);   # revert the Section 7.2 relaxation
}
```

---

# 8. HARDWARE, PIPELINE & BULK CONCURRENCY INTEGRATION

## 8.1 State Machine Integration within Pipelines ($pl)
- State machines can drive or filter stages within execution pipelines:

```vetra
$pl: ($name <- "controller_pipeline"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 4;};
    $stmac: "power_sequencer";

    $stage: 1 <- $routine:"monitor_stage"(raw_signals){
        clock power_sequencer;
        current_state = power_sequencer.$state;
        $ret (raw_signals, current_state);
    };
}
```

## 8.2 Driving Traffic Controllers ($tc) from State Structs
- State machine outputs directly govern queue priority and backpressure in traffic controllers:

```vetra
$tc: "mesh_tc";
if (power_sequencer.$state.status === "FAULT"){
    mesh_tc.throttle_all();
}
```

## 8.3 SIME Vectorized Multi-Instance State Machines (GPU Data-Parallel)
- Executes 4096 independent state machine instances in parallel across vector lanes:

```vetra
$bulk: ($name <- "parallel_fsm_grid"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 4096; $threads: 4096;};

    # 4096 independent state structs in vector array
    Arr[$struct:FsmReadyState:4096] agent_states;

    $kernel: $fn:"step_agents"(Arr[$struct:FsmReadyState:4096] states, Arr[int32:4096] inputs){
        # Parallel clock tick across all 4096 state machine instances
        clock states;
        $ret states;
    }
}
```

## 8.4 MISE Triple-Redundant Fault-Tolerant Lockstep State Machines
- High-reliability aerospace systems running 3 redundant state machines with voting consensus:

```vetra
$bulk: ($name <- "mise_fsm_lockstep"; $model <- MISE){
    $pu: {$type: "cpu"; $cores: 3; $threads: 3;};

    $stmac: "sm_core_1";
    $stmac: "sm_core_2";
    $stmac: "sm_core_3";

    $vote: (mode: majority_exact){
        if ($consensus){
            commit_state($consensus_value);
        } else {
            intr(0xFA);              # voting disparity interrupt
            hlt;
        }
    }
}
```

## 8.5 MIME Distributed Multi-Handle State Machines
- Massively distributed state machines spanning heterogeneous processing handles:

```vetra
$bulk: ($name <- "mime_distributed_fsm"; $model <- MIME){
    $pu: {
        $type: "gpu";
        $cores: 2048;
        $handles: ["h_sensor_fsm", "h_actuator_fsm"];
    };

    $handle: "h_sensor_fsm" <- $async $fn:"sensor_loop"(){
        while (true){
            clock sensor_state_machine;
            ack "h_sensor_fsm";
        }
    };

    $handle: "h_actuator_fsm" <- $async $fn:"actuator_loop"(){
        while (true){
            trigger actuator_state_machine;
            ack "h_actuator_fsm";
        }
    };
}
```

## 8.6 Bulk Concurrency Semantics, Redundancy Mathematics & Distributed Handles

**SIME (single-instruction, multiple-element).** `clock states` applies the same step to all `N` instances. Lowering: structure-of-arrays (each state field becomes one column), guards become lane masks (`m32x16`/`m64x8` on AVX-512, `P0-P15` on SVE2, predication on GPU warps), and divergent transitions are executed as masked blends. All instances are independent: there is **no** inter-instance communication inside one `clock` (use a separate pass or `$chan` halo). Cost per `clock`: `O(N / lanes)` for uniform guards; divergent guards cost the sum of the executed branch bodies. GPU launches are ASYNC (`$handle`), results are read after the stream's `$intr_cycle` completion -- never with a blocking host sync (`ERR_TENSOR_IMPLICIT_SYNC_VIOLATION`, `E9006`). A `$tier1_vram` placement of the state array uses a 128-bit vectorised load per field.

**MISE (triple modular redundancy, TMR).** Three replicas run the same step in lockstep; after each `clock` the voter compares the replicas' 64-bit state digests (`$state` field hash). `majority_exact` selects the value agreed by at least two; a three-way disagreement raises the voting-disparity interrupt (`intr(0xFA)`) and `hlt`. Reliability of the voted system with per-replica reliability `R` and a perfect voter: `R_tmr = 3R^2 - 2R^3`; for `R = 0.99` this is `0.999702` (failure probability `2.98e-4` instead of `1e-2`), and it exceeds `R` only for `R > 0.5`. A faulty replica is *scrubbed*: its state struct is overwritten from the majority copy (self-repair), so single-event upsets (SEU) do not accumulate; the voter itself is a single point of failure and is placed in the `$tier0_cache` domain with ECC (capability/ECC trap = SYNC-GATE class). Replicas must be on distinct cores (`$cores: 3; $threads: 3`) and must not share mutable data; floating-point replicas need identical rounding (`$fenv`) or the digest compare uses a tolerance field.

**MIME (multiple-instruction, multiple-element).** Heterogeneous handles (`h_sensor_fsm`, `h_actuator_fsm`) each own one machine. Handles run concurrently; the only coupling is message passing over `$chan[T]`. `ack "handle"` marks a completed iteration so the supervisor can detect a hung handle (watchdog = `$tc` hysteresis timers). Both loops must `await` or `ack` every iteration: a handle that never yields starves cooperative peers (the `$yield` scheduler yield is a different keyword from `$yld`).

| Bulk model | Instances | Communication | Failure behaviour |
| :--- | :--- | :--- | :--- |
| `SIME` | `N` identical machines | none inside a step | per-lane NaN trap -> that lane's machine goes to a fault state |
| `MISE` | 3 identical replicas | digest vote per step | vote disparity -> `intr(0xFA)`; one bad replica scrubbed |
| `MIME` | distinct machines | `$chan` messages | handle watchdog timeout -> restart that handle |

**Pipeline integration (Section 8.1) timing.** A stage that calls `clock power_sequencer` inside `$pl` adds one RTC step to that stage's latency; an event that arrives while the stage is occupied is queued in the machine's ring, not in the `$latch`, so a long-running guard cannot stall other pipeline stages beyond the ring capacity (full ring -> `ERR_STMAC_EVENT_RING_FULL`, surfaced as `$tc` back-pressure at the `$high_watermark_pct` default `85`).

---

# 9. MULTI-SCALE ROUTINE SCHEDULER, MICROPROCESSOR PIPELINE & TRAFFIC CONTROLLER FSMs

Following the universal **State Struct Invariant** (every individual state MUST strictly be declared as an individual `$struct: $state_...`), the runtime defines three canonical state machines governing Go-style routine scheduling, microprocessor-style stage execution, and `$tc` worker dispatch.

## 9.1 Multi-Scale Routine Scheduler State Machine (`routine_scheduler_fsm`)
```vetra
$struct: $state_rtn_created             { $id: 0; $name: "CREATED";             $tier: uint8; }
$struct: $state_rtn_queued_local        { $id: 1; $name: "QUEUED_LOCAL";        $dq_slot: uint32; }
$struct: $state_rtn_stolen_global       { $id: 2; $name: "STOLEN_GLOBAL";       $thief_id: uint16; }
$struct: $state_rtn_running_hyperthread { $id: 3; $name: "RUNNING_HYPERTHREAD"; $smt_id: uint16; }
$struct: $state_rtn_chan_blocked        { $id: 4; $name: "CHAN_BLOCKED";        $chan_ptr: uint64; }
$struct: $state_rtn_preempted           { $id: 5; $name: "PREEMPTED";           $quantum_ns: uint32; }
$struct: $state_rtn_completed           { $id: 6; $name: "COMPLETED";           $exit_code: int32; }

$stmac: ($name <- "routine_scheduler_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rtn_created;

    $transition: ($from <- &$state_rtn_created, $to <- &$state_rtn_queued_local, $guard <- (spawned == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_queued_local, $to <- &$state_rtn_stolen_global, $guard <- (thief_steal_ok == true)) {
        $current_state <- &$state_rtn_stolen_global;
    }
    $transition: ($from <- &$state_rtn_queued_local, $to <- &$state_rtn_running_hyperthread, $guard <- (worker_dispatched == true)) {
        $current_state <- &$state_rtn_running_hyperthread;
    }
    $transition: ($from <- &$state_rtn_stolen_global, $to <- &$state_rtn_running_hyperthread, $guard <- (worker_dispatched == true)) {
        $current_state <- &$state_rtn_running_hyperthread;
    }
    $transition: ($from <- &$state_rtn_running_hyperthread, $to <- &$state_rtn_chan_blocked, $guard <- (chan_wait == true)) {
        $current_state <- &$state_rtn_chan_blocked;
    }
    $transition: ($from <- &$state_rtn_chan_blocked, $to <- &$state_rtn_queued_local, $guard <- (chan_ready == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_running_hyperthread, $to <- &$state_rtn_preempted, $guard <- (tc_preempt == true)) {
        $current_state <- &$state_rtn_preempted;
    }
    $transition: ($from <- &$state_rtn_preempted, $to <- &$state_rtn_queued_local, $guard <- (requeued == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_running_hyperthread, $to <- &$state_rtn_completed, $guard <- (returned == true)) {
        $current_state <- &$state_rtn_completed;
    }
}
```

## 9.2 Microprocessor Pipeline Stage State Machine (`microprocessor_pipeline_fsm`)
```vetra
$struct: $state_pipe_idle           { $id: 0; $name: "IDLE";           }
$struct: $state_pipe_fetch          { $id: 1; $name: "FETCH_IF";       $pc: uint64; }
$struct: $state_pipe_decode         { $id: 2; $name: "DECODE_ID";      $opcode: uint32; }
$struct: $state_pipe_issue          { $id: 3; $name: "ISSUE_RS";       $rob_idx: uint16; }
$struct: $state_pipe_execute        { $id: 4; $name: "EXECUTE_EX";     $lane_mask: uint32; }
$struct: $state_pipe_hazard_stall   { $id: 5; $name: "HAZARD_STALL";   $stall_cycles: uint16; }
$struct: $state_pipe_forward_bypass { $id: 6; $name: "FORWARD_BYPASS"; $bypass_val: uint64; }
$struct: $state_pipe_writeback      { $id: 7; $name: "WRITEBACK_WB";   }
$struct: $state_pipe_commit_retired { $id: 8; $name: "COMMIT_RETIRED"; }
$struct: $state_pipe_flushed        { $id: 9; $name: "FLUSHED";        }

$stmac: ($name <- "microprocessor_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pipe_idle;

    $transition: ($from <- &$state_pipe_idle, $to <- &$state_pipe_fetch, $guard <- (clock_tick == true)) {
        $current_state <- &$state_pipe_fetch;
    }
    $transition: ($from <- &$state_pipe_fetch, $to <- &$state_pipe_decode, $guard <- (icache_hit == true)) {
        $current_state <- &$state_pipe_decode;
    }
    $transition: ($from <- &$state_pipe_decode, $to <- &$state_pipe_issue, $guard <- (rob_space_ok == true)) {
        $current_state <- &$state_pipe_issue;
    }
    $transition: ($from <- &$state_pipe_issue, $to <- &$state_pipe_hazard_stall, $guard <- (raw_stall == true && !forward_ok)) {
        $current_state <- &$state_pipe_hazard_stall;
    }
    $transition: ($from <- &$state_pipe_issue, $to <- &$state_pipe_forward_bypass, $guard <- (raw_stall == true && forward_ok == true)) {
        $current_state <- &$state_pipe_forward_bypass;
    }
    $transition: ($from <- &$state_pipe_hazard_stall, $to <- &$state_pipe_execute, $guard <- (hazard_cleared == true)) {
        $current_state <- &$state_pipe_execute;
    }
    $transition: ($from <- &$state_pipe_forward_bypass, $to <- &$state_pipe_execute, $guard <- (operands_latched == true)) {
        $current_state <- &$state_pipe_execute;
    }
    $transition: ($from <- &$state_pipe_issue, $to <- &$state_pipe_execute, $guard <- (operands_ready == true)) {
        $current_state <- &$state_pipe_execute;
    }
    $transition: ($from <- &$state_pipe_execute, $to <- &$state_pipe_flushed, $guard <- (branch_mispredict == true)) {
        $current_state <- &$state_pipe_flushed;
    }
    $transition: ($from <- &$state_pipe_execute, $to <- &$state_pipe_writeback, $guard <- (alu_done == true)) {
        $current_state <- &$state_pipe_writeback;
    }
    $transition: ($from <- &$state_pipe_writeback, $to <- &$state_pipe_commit_retired, $guard <- (is_rob_head == true)) {
        $current_state <- &$state_pipe_commit_retired;
    }
}
```

## 9.3 Traffic Controller Worker Dispatch State Machine (`tc_worker_dispatch_fsm`)
```vetra
$struct: $state_tc_nominal            { $id: 0; $name: "NOMINAL";            $queue_pct: uint8; }
$struct: $state_tc_steal_balancing    { $id: 1; $name: "STEAL_BALANCING";    $steal_rate: uint32; }
$struct: $state_tc_backpressure_stall { $id: 2; $name: "BACKPRESSURE_STALL"; $stalled_stages: uint16; }
$struct: $state_tc_autoscale_expand   { $id: 3; $name: "AUTOSCALE_EXPAND";   $active_workers: uint16; }
$struct: $state_tc_drain_recover      { $id: 4; $name: "DRAIN_RECOVER";      }

$stmac: ($name <- "tc_worker_dispatch_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_tc_nominal;

    $transition: ($from <- &$state_tc_nominal, $to <- &$state_tc_steal_balancing, $guard <- (worker_skew > 25)) {
        $current_state <- &$state_tc_steal_balancing;
    }
    $transition: ($from <- &$state_tc_steal_balancing, $to <- &$state_tc_backpressure_stall, $guard <- (queue_depth >= high_watermark)) {
        $current_state <- &$state_tc_backpressure_stall;
    }
    $transition: ($from <- &$state_tc_backpressure_stall, $to <- &$state_tc_autoscale_expand, $guard <- (sustained_pressure_ms > 5)) {
        $current_state <- &$state_tc_autoscale_expand;
    }
    $transition: ($from <- &$state_tc_autoscale_expand, $to <- &$state_tc_drain_recover, $guard <- (queue_depth <= low_watermark)) {
        $current_state <- &$state_tc_drain_recover;
    }
    $transition: ($from <- &$state_tc_drain_recover, $to <- &$state_tc_nominal, $guard <- (workers_balanced == true)) {
        $current_state <- &$state_tc_nominal;
    }
}
```

---

<a id="attaching-routines-via-at"></a>

# 10. ATTACHING `$std::routines` STATE MACHINES & PIPELINES VIA `$@`

Any `$stmac` definition or transition step can be decorated atop its header with `$@` to attach supervisory state machines (`stmac_tc_watermark_orchestrator_fsm`, `stmac_microprocessor_pipeline_fsm`) or pre-built `$pl` pipelines (`pl_parallel_superscalar_rob_8w`) from `$default` `$std::routines`. All states remain strictly declared as individual `$struct: $state_...` blocks:

```vetra
$struct: $state_job_ready   { $id: 0; $name: "JOB_READY"; }
$struct: $state_job_running { $id: 1; $name: "JOB_RUNNING"; }

$@ stmac_tc_watermark_orchestrator_fsm
$@ pl_serial_5stage_forwarded
$stmac: ($name <- "decorated_worker_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_job_ready;
    $transition: ($from <- &$state_job_ready, $to <- &$state_job_running, $guard <- (start == true)) {
        $current_state <- &$state_job_running;
    }
}
```

## 10.1 Lock-Free Hierarchical State Machine Event Dispatch Pipeline (`$pl`)

```vetra
$pl: ($name <- "stmac_event_dispatch_pipeline"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "stmac_tc_governor";
    $stage: "IF"  <- $nano_routine:"pop_event_ring"()            |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"lookup_jump_table_slot"()    |> $latch[ID_EX];
    $stage: "EX"  <- $nano_routine:"evaluate_transition_guard"() |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"run_exit_entry_actions"()   |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"commit_active_state_tag"();
}
```

---

# 11. TENSOR GRAPH LOWERING & EINSTEIN CONTRACTION STATE MACHINES

The [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`) models tensor computational graph capture, kernel fusion, zero-memory `$diagconv` virtual views, and `$einsum` contraction paths using formal `$stmac` state machines where **every state is strictly declared as an individual `$struct: $state_*`** (`E4001`):

```vetra
$struct: $state_tg_captured      { u64 graph_id; u32 op_count; }
$struct: $state_tg_fusing        { u32 fused_clusters; bool has_matmul; }
$struct: $state_tg_einsum_plan   { str equation; u64 flop_estimate; }
$struct: $state_tg_diag_strided  { u64 tensor_id; usize added_rank; }
$struct: $state_tg_dispatched    { u64 stream_id; u64 tc_coord; }
$struct: $state_tg_reclaimed     { u64 freed_bytes; u64 got_epoch; }

$stmac: ($name <- "tensor_graph_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_tg_captured;

    $transition: ($from <- &$state_tg_captured, $to <- &$state_tg_fusing, $guard <- (ast_ready == true)) {
        $current_state <- &$state_tg_fusing;
    }
    $transition: ($from <- &$state_tg_fusing, $to <- &$state_tg_diag_strided, $guard <- (has_diagconv == true)) {
        $current_state <- &$state_tg_diag_strided;
    }
    $transition: ($from <- &$state_tg_fusing, $to <- &$state_tg_einsum_plan, $guard <- (has_einsum == true)) {
        $current_state <- &$state_tg_einsum_plan;
    }
    $transition: ($from <- &$state_tg_fusing, $to <- &$state_tg_dispatched, $guard <- (kernels_fused == true)) {
        $current_state <- &$state_tg_dispatched;
    }
    $transition: ($from <- &$state_tg_diag_strided, $to <- &$state_tg_dispatched, $guard <- (strides_bound == true)) {
        $current_state <- &$state_tg_dispatched;
    }
    $transition: ($from <- &$state_tg_einsum_plan, $to <- &$state_tg_dispatched, $guard <- (contraction_tree_built == true)) {
        $current_state <- &$state_tg_dispatched;
    }
    $transition: ($from <- &$state_tg_dispatched, $to <- &$state_tg_reclaimed, $guard <- (execution_complete == true)) {
        $current_state <- &$state_tg_reclaimed;
    }
}
```


---

# 12. POLYNOMIAL FACTORIZATION & SPECTRAL MATRIX SOLVER STATE MACHINES (`$stmac`)

To maintain the fundamental state-machine struct invariant (`E4001`), the iterative decomposition and polynomial solving pipelines ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) define every lifecycle phase as an individual `$struct: $state_*`:

```vetra
# Explicit Structs for Each Individual Solver State (E4001 compliance)
$struct: $state_solver_init {
    u32 problem_dim;
    f64 tolerance;
}

$struct: $state_solver_triangularizing {
    u32 householder_reflector_step;
    f64 norm_subdiag;
}

$struct: $state_solver_qr_sweeping {
    u32 current_sweep;
    f64 wilkinson_shift;
}

$struct: $state_solver_companion_extracted {
    u32 polynomial_degree;
    f64 trace_companion;
}

$struct: $state_solver_converged {
    u32 total_iterations;
    f64 residual_error;
}

$struct: $state_solver_faulted {
    u32 error_code; # E9104 (ERR_MAT_SINGULAR) or E9108 (ERR_POLY_ZERO_DIVISOR)
    str failure_reason;
}

# Formal State Machine Orchestrating the Spectral / Polynomial Pipeline
$stmac: ($name <- "spectral_polynomial_solver_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_solver_init;

    $transition: ($from <- &$state_solver_init, $to <- &$state_solver_triangularizing, $guard <- (is_matrix == true)) {
        $current_state <- &$state_solver_triangularizing;
    }
    $transition: ($from <- &$state_solver_init, $to <- &$state_solver_companion_extracted, $guard <- (is_polynomial == true)) {
        $current_state <- &$state_solver_companion_extracted;
    }
    $transition: ($from <- &$state_solver_companion_extracted, $to <- &$state_solver_triangularizing, $guard <- (companion_matrix_built == true)) {
        $current_state <- &$state_solver_triangularizing;
    }
    $transition: ($from <- &$state_solver_triangularizing, $to <- &$state_solver_qr_sweeping, $guard <- (hessenberg_form_ready == true)) {
        $current_state <- &$state_solver_qr_sweeping;
    }
    $transition: ($from <- &$state_solver_qr_sweeping, $to <- &$state_solver_converged, $guard <- (residual < tolerance)) {
        $current_state <- &$state_solver_converged;
    }
    $transition: ($from <- &$state_solver_qr_sweeping, $to <- &$state_solver_faulted, $guard <- (max_iterations_exceeded == true)) {
        $current_state <- &$state_solver_faulted;
    }
}
```


---

# 13. STATECHART EXTENSIONS (HIERARCHY, REGIONS, HISTORY, DEFERRAL, TIMERS) -- PENDING CONVENTIONS

The conventions define flat machines. Statechart features (Harel statecharts / UML state machines / W3C SCXML / XState) are *expressible* as compositions of the existing constructs, but have no dedicated syntax. This section documents the composition pattern that works today and the proposed first-class form for each feature; every proposed form is a pending convention and gap-logged (`R2-A2-04` through `R2-A2-08`).

| Feature | UML / SCXML / XState | Boost.SML / MSM | Python `transitions` | Rust `statig` | Expressible today as | Proposed first-class form |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Hierarchical (composite) state | composite state / `<state>` nesting / `states` | `sml::state<sub_sm>` | `HierarchicalMachine` | `superstate` | a state struct holding a child `$stmac` handle (`$stmac_ref`-style field) whose `clock` the parent forwards | `$substates: [...]` inside a state struct |
| Orthogonal regions | parallel state / `<parallel>` | `sml::state<...>, ...` | `parallel` | n/a | one `$stmac` per region, started/stopped together by a parent in `MIME` mode | `$regions: [...]` |
| History (shallow/deep) | `H` / `H*` pseudo-state | `sml::history` | `remember=True` | n/a | child machine's last active state stored in the parent state struct and restored at re-entry | `$history: shallow \| deep` |
| Entry / exit actions | `entry` / `exit` | `on_entry` / `on_exit` | `on_enter_X` / `on_exit_X` | `entry_action` / `exit_action` | `$on_transition` hook of `$@` plus Moore output fields | `$on_entry` / `$on_exit` blocks |
| Deferred events | `deferred` | `sml::defer` | `queued=True` | `defer` | machine-level pending ring replayed after the next state change | `$defer: [signal, ...]` |
| Timers / `after(t)` | `after` / `<send delay>` | `sml::...` (timer lib) | `Timeout` state | external | `$counter` field + guard `timer >= T` (Section 1.6) | `after: <duration>` transition event |
| Choice / junction pseudo-states | choice / junction | `sml::...` guards | `conditions` | n/a | chained guards from one source state | `$choice` |
| Fork / join | fork / join | n/a | `parallel` | n/a | child machines started / `$wait_group` | `$fork` / `$join` |

> **PENDING CONVENTION (R2-A2-04)**: hierarchical composite states (`$substates: [...]`) are a proposed spelling; the composition pattern below is what the conventions allow today.
>
> **PENDING CONVENTION (R2-A2-05)**: orthogonal regions (`$regions: [...]`) are a proposed spelling.
>
> **PENDING CONVENTION (R2-A2-06)**: history pseudo-states (`$history: shallow | deep`) are a proposed spelling.
>
> **PENDING CONVENTION (R2-A2-07)**: per-state `$on_entry` / `$on_exit` blocks and `$defer: [signal, ...]` deferred events are proposed spellings (`$on_transition` exists only as a `$@` decorator hook).
>
> **PENDING CONVENTION (R2-A2-08)**: the `after: <duration>` timer event, `$choice` and `$fork` / `$join` pseudo-states are proposed spellings.

**Pattern: hierarchy by composition (works with the conventions as written).** The parent state struct carries the child machine's active state tag; the parent forwards `clock` and re-enters with the stored tag.

```vetra
$struct: $state_player_stopped { $id: 0; $name: "STOPPED"; }
$struct: $state_player_playing { $id: 1; $name: "PLAYING"; u8 child_tag <- 0; }      # child: 0 = NORMAL, 1 = FAST_FORWARD (history slot)
$struct: $state_player_paused  { $id: 2; $name: "PAUSED";  u8 saved_child_tag <- 0; } # shallow history of PLAYING

$stmac: ($name <- "media_player"; $model <- "finite-state-machines") {
    $current_state: &$state_player_stopped;

    $transition: ($from <- &$state_player_stopped, $to <- &$state_player_playing, $guard <- (play_pressed == true)) {
        $state_player_playing.child_tag <- 0;                                       # fresh entry: initial child
        $current_state <- &$state_player_playing;
    }
    $transition: ($from <- &$state_player_playing, $to <- &$state_player_paused, $guard <- (pause_pressed == true)) {
        $state_player_paused.saved_child_tag <- $state_player_playing.child_tag;    # record history
        $current_state <- &$state_player_paused;
    }
    $transition: ($from <- &$state_player_paused, $to <- &$state_player_playing, $guard <- (pause_pressed == true)) {
        $state_player_playing.child_tag <- $state_player_paused.saved_child_tag;    # restore (shallow history)
        $current_state <- &$state_player_playing;
    }
    $transition: ($from <- &$state_player_playing, $to <- &$state_player_stopped, $guard <- (stop_pressed == true)) {
        $current_state <- &$state_player_stopped;                                   # leaving the composite resets the child
    }
}
```

**Event priority and conflict resolution.** UML resolves conflicts inner-state-first; the flat form here resolves by declaration order (Section 1.7). In a composition pattern list *child-level* transitions before *parent-level* ones to reproduce inner-first behaviour.

**Why it matters for hardware targets.** Flattened statecharts blow up the transition count (`n*m` states for `n x m` orthogonal regions; the "state explosion"); regions as separate machines keep it `n + m`. For `MISE` lockstep (Section 8.6) all regions of one logical machine must be inside one replica.

# 14. DIAGNOSTICS: THE `StmacError` ENUM (`E4001`..)

All state-machine diagnostics are symbolic `ERR_STMAC_*` members of one error enum in the `E4000`..`E4099` slot of the `$stmac` band. `E4001` keeps the meaning it has had throughout the corpus (state-struct invariant).

```vetra
@error_band("E4000..E4099")
$enum: StmacError : uint16 {
    ERR_STMAC_STATE_NOT_STRUCT       = 4001,    # a state is not an individual $struct: $state_*
    ERR_STMAC_UNKNOWN_MODEL,                    # 4002  $model not one of the 11 identifiers (Section 1.6)
    ERR_STMAC_MIXED_SYNTAX,                     # 4003  Form E and Form G mixed in one $stmac
    ERR_STMAC_IMPURE_GUARD,                     # 4004  guard has a side effect / I/O / blocking call
    ERR_STMAC_NONDETERMINISTIC,                 # 4005  overlapping guards in a DFA-typed machine
    ERR_STMAC_ROW_NOT_STOCHASTIC,               # 4006  Markov row not in [0,1] or sum != 1 within tolerance
    ERR_STMAC_MARKOV_NO_CONVERGENCE,            # 4007  power iteration did not converge (periodic/reducible)
    ERR_STMAC_RESTARTED,                        # 4008  outstanding handle completed by restart
    ERR_STMAC_UNREACHABLE_STATE,                # 4009  state not reachable from $init (check warning, error under --strict-stmac)
    ERR_STMAC_STEP_UNSTABLE,                    # 4010  nan/inf produced or dt violates a stability bound
    ERR_STMAC_VOTE_DISPARITY,                   # 4011  MISE three-way disagreement
    ERR_STMAC_EPOCH_CONFLICT,                   # 4012  mutation prepared against a stale version tag / init change while running
    ERR_STMAC_REMOVE_ACTIVE_STATE,              # 4013  @stmac.rm of the active state
    ERR_STMAC_DANGLING_TRANSITION,              # 4014  transition names a missing state
    ERR_STMAC_EVENT_RING_FULL,                  # 4015  bounded event ring overflow
    ERR_STMAC_INTEGRATOR_DIVERGED,              # 4016  adaptive step underflow / jump storm
    ERR_STMAC_ZENO_RISK                         # 4017  hybrid machine without a cut-off transition
}
```

| Code | Symbol | Stage | Fatal | Recovery |
| :--- | :--- | :---: | :---: | :--- |
| `E4001` | `ERR_STMAC_STATE_NOT_STRUCT` | compile | yes | wrap the integer/string in `$struct: $state_*` |
| `E4002` | `ERR_STMAC_UNKNOWN_MODEL` | compile | yes | use one of the 11 identifiers |
| `E4003` | `ERR_STMAC_MIXED_SYNTAX` | compile | yes | pick Form E or Form G |
| `E4004` | `ERR_STMAC_IMPURE_GUARD` | compile | yes | move the effect into the transition body |
| `E4005` | `ERR_STMAC_NONDETERMINISTIC` | compile / `check --strict-stmac` | yes | order or disjoin the guards |
| `E4006` | `ERR_STMAC_ROW_NOT_STOCHASTIC` | compile / `start` | yes | renormalise the row |
| `E4007` | `ERR_STMAC_MARKOV_NO_CONVERGENCE` | runtime (library fn) | no | use the Cesaro average / check irreducibility |
| `E4008` | `ERR_STMAC_RESTARTED` | runtime | no | resubmit the event |
| `E4009` | `ERR_STMAC_UNREACHABLE_STATE` | compile | warning (error with `--strict-stmac`) | delete or connect the state |
| `E4010` | `ERR_STMAC_STEP_UNSTABLE` | runtime | yes (machine -> fault) | reduce `dt`, switch to implicit method |
| `E4011` | `ERR_STMAC_VOTE_DISPARITY` | runtime | yes (`hlt`) | operator intervention |
| `E4012` | `ERR_STMAC_EPOCH_CONFLICT` | runtime | no | re-prepare the patch |
| `E4013` | `ERR_STMAC_REMOVE_ACTIVE_STATE` | runtime | no | leave the state first |
| `E4014` | `ERR_STMAC_DANGLING_TRANSITION` | compile / runtime | yes | add the missing state or drop the edge |
| `E4015` | `ERR_STMAC_EVENT_RING_FULL` | runtime | no | back-pressure / enlarge ring |
| `E4016` | `ERR_STMAC_INTEGRATOR_DIVERGED` | runtime | yes | tighten tolerance / stiff solver |
| `E4017` | `ERR_STMAC_ZENO_RISK` | compile | warning | add a cut-off state |

---

# 15. CROSS-LANGUAGE COMPARISON, INVARIANTS, MIGRATION, TESTING & CROSS-LINKS

## 15.1 Cross-Language State Machine Comparison

| Concept | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| State machine construct | First-class `$stmac` | `enum` + `switch` / function-pointer table | `std::variant` + `std::visit`, Boost.SML, Boost.MSM, Boost.Statechart | `transitions`, `python-statemachine`, `enum` + `match` | Typestate structs, `enum` + `match`, `statig`, `rust-fsm`, `sm` | `Enum` state pattern, Spring Statemachine, Squirrel, Akka FSM |
| Per-state payload | Mandatory `$struct: $state_*` (`E4001`) | `union` in `struct` | `std::variant<States...>` | dataclass per state | `enum` tuple/struct variants | sealed interface + `record`s |
| Transition guards | First-class `$guard` / `if:` (pure) | `if` inside `case` | `if` / Boost.SML guards | guard callbacks (`conditions=`) | `match` `if` guards | `Guard<S,E>` predicates |
| Entry / exit / transition actions | transition body, Moore fields, `$on_transition` | manual | `on_entry`/`on_exit` (SML/MSM) | `before`/`after`/`on_enter_*` | `entry_action`/`exit_action` (`statig`) | `StateMachineListener` |
| Hierarchical / regions / history | composition (Section 13), proposed first-class | manual | SML/MSM sub-machines, orthogonal regions | `HierarchicalMachine` | `statig` superstates | Spring regions / `History` |
| Compile-time transition-table check | yes (`E4001`, `E4005`, `E4014`) | none | SML/MSM (templates) | none (runtime) | typestate = compile-time | none (runtime) |
| Stochastic / Continuous | Built-in `markov-chain`, 5 continuous/chaotic models | manual ODE/RNG | Boost.Odeint, `<random>` | SciPy `solve_ivp`, `numpy.random` | `ode_solvers`, `rand` | Apache Commons Math |
| Serialization / checkpoint | `.vsm` ([model-format library](../std/ml-dl/std-model-format-and-serialization-library.md)) | manual | Boost.Serialization | `pickle` | `serde` | `Serializable` / Jackson |
| Live trace / dump | `vetra debug --stmac-trace`, `--dump-state-machine` | manual logging | manual / Graphviz | `Machine.get_graph()` (Graphviz) | `tracing` | JMX / Graphviz |
| Formal export | DOT/Mermaid | n/a | Graphviz | `GraphMachine` | `smlang` diagrams | PlantUML (Spring) |
| Execution model | ASYNC actor, RTC steps, atomic active-state CAS | blocking | blocking / `std::jthread` | GIL-bound, `AsyncMachine` | `async` / threads | threads, Akka actors |

**Migration rules ("X -> Vetra").**

| Source idiom | Vetra translation |
| :--- | :--- |
| C `switch (state) { case S_A: ... }` | one `$struct: $state_*` per case, transitions as guarded edges; the `default:` arm becomes the "no transition enabled -> drop" rule |
| `enum class State { A, B }` + `std::variant` (C++) | each enumerator becomes its own `$struct`; payload fields move into the struct |
| Boost.SML `"idle"_s + event<start> [guard] / action = "run"_s` | `$transition: (from: Idle, to: Run, on: start, if: guard)` with `action` in the transition body |
| Python `Machine(model, states, transitions=[{'trigger': 'go', 'source': 'A', 'dest': 'B', 'conditions': 'ok'}])` | `$transition: (from: A, to: B, on: go, if: ok)` |
| Rust typestate `struct Door<Open>` / `impl Door<Open> { fn close(self) -> Door<Closed> }` | `$struct` per state; consuming transitions are `$move` of the state; invalid transitions are `E4014`/not declared edges |
| Spring `StateMachineBuilder.configureTransitions().withExternal().source(S1).target(S2).event(E1).guard(g)` | Form E `$transition` |
| XState/SCXML `<transition event="e" cond="g" target="b">` | Form E; `<parallel>`/`<history>` -> Section 13 |

## 15.2 Invariants, Edge Cases & Thread-Safety

1. **`E4001` State-Struct Invariant**: Every state referenced in `$states`, `$init`, `$current_state` or a `$transition` MUST be an individual `$struct: $state_*` (Form G) / `$struct: $name <- "..."` (Form E). Raw integers, strings, or anonymous inline structs raise `ERR_STMAC_STATE_NOT_STRUCT` (`E4001`).
2. **Guard determinism**: In `finite-state-machines` and DFA-typed `finite-state-automaton` machines, overlapping `$guard` predicates from the same source state without explicit declaration order are reported by `vetra check --strict-stmac` as `ERR_STMAC_NONDETERMINISTIC`.
3. **Pure guards**: guards are side-effect free and non-blocking (`ERR_STMAC_IMPURE_GUARD`); they may read `$state`/`$telemetry` of *other* machines (wait-free snapshots) but never wait on them.
4. **Concurrent transitions and mutation**: event dispatch is a single-owner RTC loop with an MPSC ring; the active-state commit is one CAS (SYNC-GATE); `@stmac.add/chg/rm` are epoch-reclaimed (Section 7.6) so in-flight transitions never observe torn tables.
5. **Numerical stability of continuous / chaotic machines**: step-size/stability bounds are checked at `start` (`ERR_STMAC_STEP_UNSTABLE`); non-finite state stops the machine; divergence guards (`>>>`) fire before `NaN`/`Inf` propagate.
6. **Event ordering**: events from a single producer are processed FIFO; events from different producers have no defined relative order unless they pass through a `PriorityChannel` lane; no event is processed re-entrantly.
7. **Checkpoint consistency**: a `.vsm` snapshot is taken between RTC steps (never mid-step); it contains the active state struct, all inactive state structs' current field values, version tags, telemetry, and the RNG state of stochastic machines.
8. **Resource bounds**: the event ring capacity is a power of two (default 256 entries); the `$vmem` footprint of a machine is `sum(sizeof(state struct)) + ring + telemetry (64 B)`.

## 15.3 Testing, Benchmarks & Visualisation

- **Visualisation**: emit DOT/Mermaid graphs of all `$stmac` machines via `vetrac compile --dump-state-machine`.
- **Runtime trace**: inspect live transitions and `$state_*` payloads via `vetra debug --stmac-trace` (`stmac list`, `stmac history <id>`).
- **Coverage rule**: assert every reachable state, both outcomes of every `$guard` boundary, invalid-transition rejection, `$state_*` payload preservation across transitions, and `E4001` for a deliberately non-struct state.
- **Model checks**: for DFAs compare against the equivalent regex over all strings of length `<= 12` (exhaustive differential test); for Markov machines run `10^6` steps and compare empirical state frequencies to the stationary distribution (tolerance `4 / sqrt(10^6)`); for continuous machines run the order-of-accuracy test of Section 4.3.

```vetra
$test: "dfa_101_exhaustive_vs_reference" {
    # exhaustively compare binary_pattern_dfa (Section 2.2) with a reference predicate for every word of length <= 10
    for (len in 0..=10) {
        for (bits in 0..(1u32 << len)) {
            start binary_pattern_dfa;
            $var: bool reference <- (len >= 3) && ((bits & 0b111) == 0b101);   # last three symbols read as 1,0,1
            for (k in 0..len) {
                symbol <- ((bits >> (len - 1 - k)) & 1) as int32;
                await clock binary_pattern_dfa;
            }
            assert_eq(binary_pattern_dfa.$state.is_accept, reference);
            restart binary_pattern_dfa;
        }
    }
}

$bench: "stmac_step_throughput"(iterations: 10_000_000, warmup: 100_000) {
    start power_sequencer;
    for (i in 0..iterations) { trigger power_sequencer; }
    # target: >= 100 M transitions/s on one x86-64 core for a jump-table machine (Section 1.7: O(1) step)
}
```

> The DFA test relies on `binary_pattern_dfa` accepting exactly when the last three symbols are `101`: from `DfaAcceptState` the transitions return to `DfaSaw1State`/`DfaSaw10State`, so overlapping occurrences (`10101`) are accepted at positions 3 and 5.

## 15.4 Cross-Links

- Keywords & state-machine reference: [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)
- Debug CLI (`--stmac-trace`): [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md)
- Error registry and `@error_band`: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) (Section 8)
- Regex engine behind model 6: [`std-regex-library.md`](../std/core/std-regex-library.md)
- Random engines for stochastic models: [`std-numerics-library.md`](../std/math/std-numerics-library.md)
- ODE/PDE solvers for continuous models: [`std-advmath-diffeq-library.md`](../std/math/std-advmath-diffeq-library.md)
- Linear algebra containers used by Markov / spectral machines: [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)
- `.vsm` serialization: [`std-model-format-and-serialization-library.md`](../std/ml-dl/std-model-format-and-serialization-library.md)
