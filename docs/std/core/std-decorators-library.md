# STANDARD SIMPLE CUSTOM DECORATORS BUILDER LIBRARY ($std::decorators)

- **NOTE**: This specification defines the complete Standard Custom Decorators Library (`$std::decorators`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.decorators" get .`).
- **NOTE**: `$std::decorators` makes authoring custom **`$@` decorators** from **functions, classes, structs, state machines, pipelines (`$pl`/`$pipeline` & `$std::flowchart` graphs), routines, and containers** effortless, flat, and intuitive—deliberately eliminating Python's nested 3-layer closures, manual `@functools.wraps`, `*args/**kwargs` forwarding boilerplate, dual factory signatures, and metaclass complexity.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form (preserving `$preserve_meta` on `$dec` targets without `__name__`/`__doc__`, and banning `__xxx__` inside decorator bodies/functions/classes per [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md)).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_...`.
- **NOTE (execution model)**: decorator *expansion* is a compile-time (`$comptime`) transformation and has no run-time execution class of its own. The expanded hooks inherit the execution class of the decorated target: pure-local `COMPUTE` for a plain `$fn`; `ASYNC` (hooks run inside the target's `$handle[T]` continuation, completing through `$intr` / `$intr_cycle`) when the target is an `$async $fn`, `$routine` or `$micro_routine`. No hook introduces a SYNC-GATE; the library decorators that look blocking (`Retry` backoff, `RateLimit` token wait) are `ASYNC` suspend points (`$await` on a timer/token `$handle`), never thread parking. `Timed` reads the monotonic hardware clock (wait-free `COMPUTE`).
- **NOTE (errors)**: runtime-observable failures use `DecoratorError` (band `E14060..E14079`); expansion-time failures are symbolic compile diagnostics (`E_DEC_*`), mapped in Section 13.3. The legacy ordinals `ERR_DEC_001`..`ERR_DEC_007` survive as the mapping table there.
- **NOTE (receivers)**: method signatures carry no receiver parameter (owner rule R3-1); bodies reach the instance through `$cslf`.

## TABLE OF CONTENTS

1. Architecture, Simplicity Philosophy & `$default` Registration
2. Core Enumerations
3. Descriptors & Context Structs
4. Simple Builder & Adapter Classes
5. Declarative Flat `$dec` Syntax & Hook Phases (5.1 hook reference, 5.2 formal grammar, 5.3 parameters, 5.4 hook semantics matrix)
6. One-Line Construct Builders (`dec_from_*`)
7. Built-In Compiler Pipeline (`$pl`) & Formal State Machines (`$stmac`)
8. Ready-to-Use Combinators & Custom Decorator Cookbook
9. Usage-Site Decoration & One-Off Block Wrapping
10. Export Declarations (`$export`) & `$default` Prelude Manifest
11. Zero-Cost Lowering, Borrow Safety & Diagnostic Guarantees
12. Interoperability with Dynamic Runtime Hooks (`$std::hooks`)
13. Extended API Reference: Combinators, Edge Cases, Errors & Parity
14. Decorator Semantics in Depth (hygiene, async, generics, caching, ordering algebra)
15. Library Decorator Catalogue
16. Worked Examples
17. Migration Tables (Python / Java / Rust / C++ / TypeScript -> Vetra)
18. Tests & Benchmarks for Decorators

---

# 1. ARCHITECTURE, SIMPLICITY PHILOSOPHY & `$default` REGISTRATION

## 1.1 Why `$std::decorators` Eliminates Python Decorator Complexity

In Python, writing even a simple parameterized decorator requires three nested closures (`factory -> decorator -> wrapper`), `@functools.wraps` to avoid losing metadata, `*args, **kwargs` forwarding, and completely separate hacks (metaclasses/descriptors) if you want to modify classes—while structs, state machines, containers, or hardware pipelines cannot be cleanly decorated at all.

**In Vetra, building custom `$@` decorators uses ONE flat declarative form (`$dec`) or ONE-LINE construct builders (`dec_from_*`):**

| Complexity in Python `@` Decorators | Clean `$std::decorators` Design |
| :--- | :--- |
| 3 nested functions just to accept a parameter (`def log(lvl): def dec(fn): def wrap(*a, **kw): ...`) | **Single flat `$dec` block**—no nested closures ever required! |
| Needs `@dec` vs `@dec()` conditional argument hacks (`_func=None, *, ...`) | **Optional inline defaults** work natively with both `$@ MyDec` and `$@ MyDec(x <- 10)` automatically! |
| Must remember `@functools.wraps(fn)` or metadata breaks | **Metadata preserved automatically (`$preserve_meta: true` by default)** with zero code needed. |
| Only works cleanly on functions/classes | **Uniform flat hooks** cover functions, classes, structs, containers, state machines, pipelines, and usage blocks equally. |
| Combining decorators requires manual wrapper nesting | **Single call composition** (`dec_compose(A, B, C)`) or clean `$@` stacking. |

### Side-by-Side Comparison (Timed Retry Decorator):
```vetra
# Built in a few flat, readable lines — works with BOTH `$@ Retry` and `$@ Retry(max_tries <- 5)`:
$dec: "Retry"(u32 max_tries <- 3, u32 backoff_ms <- 10) for [Function, Routine] {
    $around($proceed): {
        for ($var: u32 attempt <- 1; attempt <= max_tries; attempt++) {
            $var: Result[$ret_t, $err_t] r <- $proceed_result();      # re-invokes the target with the original arguments
            if (r.is_ok() || attempt == max_tries) { $ret r.into_target_return(); }
            $await sleep_ms(backoff_ms * attempt);                    # ASYNC suspend point, never a thread park
        }
    }
}
```

> **PENDING CONVENTION (R2-C4-03)**: the older example of this file used Python-style `try { } except (Error e) { raise e; }`; Vetra has no exception statements, only `Result`/`?`/`$recover`/`$panic` ([`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §1-2). `$proceed_result() -> Result[R, E]` (non-propagating call of the wrapped target, `Err(PanicPayload)` after catching a `$panic` only when the decorator declares `$recover`), `$ret_t` / `$err_t` (the target's return/error types) and `into_target_return()` are proposed `$dec`-body helpers, not yet in conventions §14.3.

> **RESOLVED (R2 audit; conventions keywords §14.3 now states the single-shot / re-entrant split) (was PENDING R2-C4-11)**: [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) §14.3 says `$around` "must call `$proceed(...)` zero or one times", while this library's `Retry` calls the target up to `max_tries` times. Proposed reconciliation (documented in Section 13.2): `$proceed()` is the single-shot form (zero or one call, argument ownership may be consumed); `$proceed_result()` is the *re-entrant* form and is only legal when every argument is re-readable (borrowed or `Clone`; an `$own` argument moved by the first attempt makes the second call a use-after-move compile error `E0382`).

## 1.2 Sub-Namespace Layout & `$default` Prelude Integration
Because `$std::decorators` is embedded inside Vetra's **`$default`** standard library:
1. Direct `$default` imports resolve without filesystem searches or external dependencies.
2. Any `$dec` definition or `dec_from_*` builder exported under `$std::decorators` is resolved automatically inside `$@` chains unless shadowed locally.

| Sub-Namespace | Core Responsibilities | Compilation / Runtime Binding |
| :--- | :--- | :--- |
| **`$std::decorators::core`** | Flat `$dec` engine, `DecoratorSpec`, `InvocationContext`, `ProceedHandle` | Compile-time monomorphized / inline |
| **`$std::decorators::builders`** | 1-line constructors: `dec_from_fn`, `dec_from_class`, `dec_from_struct`, `dec_from_stmac`, `dec_from_pipeline`, `dec_from_container`, `dec_from_routine` | Zero-boilerplate adapter synthesis |
| **`$std::decorators::hooks`** | Structured flat phases (`$before`, `$after`, `$around`, `$on_error`, `$finally`, `$mix_fields`, `$mix_methods`, `$wrap_container`, `$on_transition`, `$on_stage`) | Direct AST hook injection |
| **`$std::decorators::compose`** | Ready combinators: `dec_compose`, `dec_chain`, `dec_conditional`, `dec_retry`, `dec_memoize`, `dec_timed`, `dec_rate_limit` | Stacks cleanly with `$std::routines` |
| **`$std::decorators::validate`** | Target-scope type checking, state-struct verification, post-expansion `$borrow_checker` validation | Static compile-time check |

```vetra
# Wildcard or selective $default ingestion:
at $env:$path::$default <- "std.decorators" get .
at $env:$path::$default <- "std.decorators.builders" get { "dec_from_fn", "dec_from_struct", "dec_from_pipeline" }
```

---

# 2. CORE ENUMERATIONS (`$enum`)

```vetra
$enum: DecoratorTargetScope {
    Any,             # Applicable across any target construct
    Function,        # Plain $fn functions
    Routine,         # $routine / $micro_routine / $nano_routine / $pico_routine
    Class,           # $cls / $obj OOP blueprints
    Struct,          # $struct value layouts
    Container,       # $buf, $arr, $list, $queue, $dict, $set, $chan, $deque
    Pipeline,        # $pl hardware/software staged pipelines
    ParamPipeline,   # $ppl / $parampipeline differentiable DL pipelines (LLMs, Transformers, MoE)
    StateMachine,    # $stmac state machines (with individual $struct states)
    UsageBlock       # Call-site expressions, loops, or scoped { ... } blocks
}

$enum: HookPhase {
    Before,          # Runs immediately before target callable executes
    After,           # Runs after successful return with access to $result
    Around,          # Full intercept receiving $proceed() handle
    OnError,         # Runs only if target raises an error ($err)
    Finally,         # Always runs on exit (success or error)
    MixFields,       # Injects fields/defaults into target $struct or $cls
    MixMethods,      # Injects methods into target $cls or trait interface
    OnInit,          # Runs after $cls/$struct construction ($build tail)
    WrapContainer,   # Upgrades/wraps target container storage or policies
    OnPush,          # Intercepts container insert / enqueue / push
    OnPop,           # Intercepts container remove / dequeue / pop
    OnEnterState,    # Intercepts $stmac entering any $struct: $state_*
    OnExitState,     # Intercepts $stmac leaving a $struct: $state_*
    OnTransition,    # Intercepts $stmac edge transition before commit
    OnStage,         # Injects logic before/after a $pl pipeline stage
    OnStall,         # Triggers on $pl hazard or $tc backpressure stall
    OnFlush          # Triggers when speculative $pl / $rob flushes
}

$enum: CompositionOrder {
    BottomUpStack,   # Python-identical default: inner wraps target first, outer wraps inner
    PipelineOrdered  # Left-to-right stage pipe order: dec_chain(A |> B |> C)
}

$enum: DecoratorLoweringMode {
    ZeroCostMonomorphized,   # Release/realtime default: flattens & inlines completely at compile time
    DynamicDispatch,         # Dev/JIT runtime-configurable wrapper table
    ScopedBlock              # Temporary usage-site wrapper active inside { ... } scope
}
```

---

# 3. DESCRIPTORS & CONTEXT STRUCTS (`$struct`)

Clean, small metadata structs passed into custom decorator hooks only when requested (omitting them incurs zero allocation):

```vetra
$struct: DecoratorSpec {
    $name: string;
    $allowed_targets: Arr[DecoratorTargetScope:8];
    $order: CompositionOrder;
    $preserve_meta: bool;        # Always true by default (no functools.wraps needed)
    $zero_cost: bool;
}

$struct: InvocationContext {
    $target_name: string;
    $arg_count: uint16;
    $caller_file: string;
    $caller_line: uint32;
    $timestamp_ns: uint64;
}

$struct: ProceedHandle {
    $can_proceed: bool;
    $attempt_num: uint32;
    $elapsed_ns: uint64;
}

$struct: StructMixinSpec {
    $field_prefix: string;
    $align_bytes: uint16;
    $overwrite_existing: bool;
}

$struct: ClassMixinSpec {
    $inject_methods: bool;
    $inject_build_hook: bool;
    $override_mode: string;   # "reject" | "wrap" | "replace"
}

$struct: ContainerWrapperSpec {
    $thread_safe: bool;
    $cache_aligned: bool;
    $max_capacity: uint64;
}

$struct: PipelineWrapperSpec {
    $target_stage: string;    # "ALL" | "IF" | "ID" | "EX" | "MEM" | "WB"
    $position: string;        # "before" | "after" | "around"
}

$struct: StmacWrapperSpec {
    $audit_transitions: bool;
    $enforce_guards: bool;
    $attach_supervisor_fsm: string;
}

$struct: DecoratorChainEntry {
    $decorator_id: uint32;
    $name: string;
    $priority: int16;
}

$struct: ComposedDecoratorConfig {
    $name: string;
    $chain: $list[DecoratorChainEntry];
    $lowering: DecoratorLoweringMode;
}
```

---

# 4. SIMPLE BUILDER & ADAPTER CLASSES (`$cls` / `$obj`)

If you prefer object-style builders over declarative `$dec` blocks—or want to assemble decorators dynamically at runtime—every adapter class below exposes clean, one-step methods:

```vetra
$cls: ($name <- "SimpleDecoratorBuilder") {
    $attr: spec: DecoratorSpec;

    $build: (string name) {
        $cslf.spec = DecoratorSpec { $name: name; $order: CompositionOrder.BottomUpStack; $preserve_meta: true; $zero_cost: true; };
    }

    $method: "for_targets"(Arr[DecoratorTargetScope:8] scopes) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "before"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "after"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "around"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "on_error"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "finally"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "build"() -> DecoratorSpec { $ret $cslf.spec; }

    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "FunctionDecoratorAdapter") {
    $attr: phases: $list[HookPhase];
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "StructFieldInjector") {
    $attr: spec: StructMixinSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "ClassCapabilityMixer") {
    $attr: spec: ClassMixinSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "ContainerBehaviorWrapper") {
    $attr: spec: ContainerWrapperSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "PipelineStageDecorator") {
    $attr: spec: PipelineWrapperSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "StmacSupervisionDecorator") {
    $attr: spec: StmacWrapperSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "DecoratorComposer") {
    $attr: config: ComposedDecoratorConfig;
    $method: "append"(DecoratorSpec dec) -> DecoratorComposer { $ret $cslf; }
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "DecoratorContractVerifier") {
    $method: "validate"(DecoratorSpec spec, DecoratorTargetScope target_kind) -> Result[bool, string] {
        $ret Ok(true);
    }
}
```

---

# 5. DECLARATIVE FLAT `$dec` SYNTAX & HOOK PHASES

The **`$dec`** keyword eliminates nested closures completely. Every custom decorator is written in one flat block:

```text
$dec: "<DecoratorName>"(<optional_typed_params_with_defaults>) for [<AllowedTargets>] {
    <hook_phase_clauses>
}
```

## 5.1 Complete Flat Hook Phase Reference

| Hook Clause | Valid Targets | What It Receives Automatically | Typical Usage |
| :--- | :--- | :--- | :--- |
| **`$before`** | `Function`, `Routine`, `UsageBlock` | `$ctx` (`InvocationContext`), target params | Validation, auth checks, timer start, trace log |
| **`$after($result)`** | `Function`, `Routine`, `UsageBlock` | Return value `$result`, `$ctx` | Metrics emit, post-condition verify, result transform |
| **`$around($proceed)`** | `Function`, `Routine`, `UsageBlock` | `$proceed()` call handle, `$ctx` | Retries, caching/memoization, conditional skip |
| **`$on_error($err)`** | `Function`, `Routine`, `UsageBlock` | Raised error `$err`, `$ctx` | Error mapping, telemetry alert, DLQ push |
| **`$finally`** | `Function`, `Routine`, `UsageBlock` | `$ctx` | Guaranteed cleanup, mutex/channel release |
| **`$mix_fields`** | `Struct`, `Class` | Target layout builder | Injecting shared `$id`, timestamps, `@align(64)`, headers |
| **`$mix_methods`** | `Class` | Target class interface | Injecting `.serialize()`, `.lock()`, `.metrics()` |
| **`$on_init`** | `Struct`, `Class` | Newly constructed `$cslf` | Post-build field validation & registration |
| **`$wrap_container`** | `Container` | Container config (`cap`, `tier`) | Upgrading `$arr`/`$buf` into ring/deque/bounded |
| **`$on_push` / `$on_pop`** | `Container` | Element `item` | Bounds checks, filtering, counters, `$tc` push notify |
| **`$on_enter_state` / `$on_exit_state` / `$on_transition`** | `StateMachine` | `$from_state`, `$to_state` (`&$state_*`) | Transition logging, invariants, supervisor triggers |
| **`$on_stage` / `$on_stall` / `$on_flush`** | `Pipeline` | Stage ID (`IF..WB`), `$latch` ref | Per-stage PMU timing, hazard recovery hooks |

> **Zero Optional-Argument Confusion**: When all `$dec` parameters define defaults (e.g. `(string tag <- "DEFAULT", bool log_args <- false)`), callers can invoke **either** `$@ TagIt` **or** `$@ TagIt(tag <- "AUTH")` with zero extra wrapper code!

## 5.2 Formal Grammar

```text
dec_decl    := "$dec" ":" STRING [ "(" param_list ")" ] "for" "[" target { "," target } "]" "{" { dec_var | hook_clause } "}"
target      := "Any" | "Function" | "Routine" | "Class" | "Struct" | "Container" | "Pipeline" | "ParamPipeline" | "StateMachine" | "UsageBlock"
param_list  := param { "," param }                       # typed parameter with optional "<- default", exactly as for a $fn (struct,classes-and-functions 3.4)
dec_var     := "$var" ":" type ident [ "<-" expr ] ";"   # per-application state (see 5.3)
hook_clause := HOOK [ "(" ident { "," ident } ")" ] ":" block
HOOK        := "$before" | "$after" | "$around" | "$on_error" | "$finally"
             | "$mix_fields" | "$mix_methods" | "$on_init"
             | "$wrap_container" | "$on_push" | "$on_pop"
             | "$on_enter_state" | "$on_exit_state" | "$on_transition"
             | "$on_stage" | "$on_stall" | "$on_flush"
use_site    := "$@" name [ "(" [ arg { "," arg } ] ")" ] NEWLINE target          # arg: positional or `name <- value`
```

Rules: a `$dec` is *declared* once and *applied* any number of times; each application gets its own copy of the `$var` state (Section 5.3). Parameter defaults make both `$@ Name` and `$@ Name()` and `$@ Name(p <- v)` legal. Hook clauses not valid for a declared target scope are rejected at declaration (`E_DEC_INVALID_HOOK_PHASE`, Section 13.3). Declaring two hooks of the same phase in one `$dec` is an error (merge them); multiple *decorators* may of course be stacked.

## 5.3 Parameters and Per-Application State

- **Parameters** are ordinary typed parameters. An argument that is a compile-time constant is substituted at expansion (constant-folded: `Retry(max_tries <- 5)` unrolls nothing, it just fixes the bound); an argument that is a run-time value (`Retry(max_tries <- cfg.retries)`) is captured *by value* into the wrapper's frame at the application site (for a function target: evaluated once per **definition** is impossible for a run-time value, so such an application is only legal at a `UsageBlock` or on a nested `$fn` defined inside the scope that owns the value). Zero-cost inlining is unaffected in both cases.
- **`$var` inside a `$dec`** (e.g. `Timed`'s `$var: uint64 t0;`) declares state with the lifetime of **one invocation** of the decorated callable (it lives in the generated wrapper's frame, `COMPUTE`, no heap). Cross-invocation state (counters, caches, token buckets) is declared `$static $var` (one copy per *application*, shared by all invocations and therefore `$atomic` or lock-protected; `E_DEC_BORROW_CONFLICT` otherwise).

> **PENDING CONVENTION (R2-C4-04)**: conventions §14.3 state only that shared decorator state must be `$atomic`/locked; the per-invocation vs per-application distinction (`$var` vs `$static $var` inside `$dec`) is proposed here.

## 5.4 Hook Semantics Matrix

| Hook | Runs when | Can read | Can change | Order with several decorators (outer = listed first) | On `Err` / `$panic` of the target |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `$before` | before the target body | args, `$ctx` | may replace arguments by returning a new argument tuple (`$ret Args(...)`); may abort by `$ret` of a target-typed value (short-circuit) | outer before inner | not run if an earlier `$before` short-circuited |
| `$after($result)` | after normal return | `$result`, `$ctx` | may rewrite `$result` (`$ret new`) | inner before outer (unwinding) | skipped |
| `$around($proceed)` | wraps the call | all | everything | outer wraps inner | the decorator sees the failure through `$proceed_result()` and decides |
| `$on_error($err)` | target returned `Err` / `$err` raised / `$panic` caught under `$recover` | error value, `$ctx` | may map the error (`$ret Err(new)`), or recover with `$ret Ok(v)` | inner before outer | this *is* the failure path |
| `$finally` | always, last | `$ctx` | nothing (cannot change result or suppress a panic) | inner before outer | runs, then failure continues |
| `$mix_fields` | at expansion, on `Struct`/`Class` | layout builder | adds fields | declaration order of decorators | collisions: `E_DEC_MIXIN_COLLISION` |
| `$mix_methods` | at expansion, on `Class` | class interface | adds methods | same | same |
| `$on_init` | after construction | `$cslf` | may validate/register; returns `Result` | same | constructor `Err` propagates |
| `$wrap_container` / `$on_push` / `$on_pop` | container policy / per element | config, `item` | `$ret Skip` drops the item | decl order | must be non-blocking |
| `$on_enter_state` / `$on_exit_state` / `$on_transition` | `$stmac` events | `$from_state`, `$to_state` | `$ret Veto` blocks the transition (guards only) | decl order | `E_DEC_STMAC_INVALID` if non-`$struct` state |
| `$on_stage` / `$on_stall` / `$on_flush` | `$pl` events | stage id, `$latch` | none (observe only) | decl order | n/a |

Stacking order (`$@ A` above `$@ B` above `$fn`): `A.$before -> B.$before -> body -> B.$after -> A.$after` (Section 13.2).

---

# 6. ONE-LINE CONSTRUCT BUILDERS (`dec_from_*`)

When you already have a normal **function, class, struct, state machine, pipeline, routine, or container** written in your codebase, `$std::decorators` lets you convert it into a reusable `$@` decorator in **one line** using the `dec_from_*` builder family:

| Builder Function | Source Input | Resulting `$@` Decorator Behavior |
| :--- | :--- | :--- |
| **`dec_from_fn`** | Plain `$fn` hooks (`before`, `after`, `around`, `on_error`) | Turns ordinary helper functions into an instant `$@` function/routine/block decorator. |
| **`dec_from_class`** | Any `$cls` blueprint (attributes + methods) | Injects that class's attributes & methods cleanly onto any target `$cls` or instance (mixin with zero metaclasses). |
| **`dec_from_struct`** | Any `$struct` layout | Prepends/appends that struct's fields & alignment onto any target `$struct`, `$cls`, or state struct. |
| **`dec_from_stmac`** | Any `$stmac` FSM | Attaches that FSM as a lifecycle supervisor or transition guard atop another `$stmac`, `$cls`, or `$worker_pool`. |
| **`dec_from_pipeline`** | Any `$pl` pipeline | Turns an existing `$pl` (`none`/`serial`/`parallel`) into a `$@` decorator wrapping functions, loops, or containers inside that pipeline! |
| **`dec_from_container`** | Any container (`$buf`, `$chan`, `$deque`, `$queue`) | Upgrades plain variables, structs, or targets to use that container's backing buffer/ring/deque semantics. |
| **`dec_from_routine`** | Any `$routine` / `$micro_routine` / `$nano_routine` | Runs any decorated function or block asynchronously via `~>` at that routine tier! |

```vetra
# Function signatures of all 7 one-line builders in $std::decorators::builders:
$fn:"dec_from_fn"($fn before_fn <- null, $fn after_fn <- null, $fn on_err_fn <- null) -> DecoratorSpec {}
$fn:"dec_from_class"(string class_name, bool inject_init <- true) -> DecoratorSpec {}
$fn:"dec_from_struct"(string struct_name, uint16 align_bytes <- 8) -> DecoratorSpec {}
$fn:"dec_from_stmac"(string stmac_name, bool enforce_guards <- true) -> DecoratorSpec {}
$fn:"dec_from_pipeline"(string pipeline_name, string stage_target <- "ALL") -> DecoratorSpec {}
$fn:"dec_from_container"(string container_type_name, uint64 cap <- 1024) -> DecoratorSpec {}
$fn:"dec_from_routine"(RoutineTier tier, string pool_name <- "default_ht_pool") -> DecoratorSpec {}
```

### Concrete One-Line Builder Examples (Zero Boilerplate!):
```vetra
# 1. From plain Functions -> TimedAudit decorator:
$fn:"log_start"(InvocationContext ctx) { log("[START]", ctx.$target_name); }
$fn:"log_end"(InvocationContext ctx)   { log("[DONE]", ctx.$target_name); }
$var: DecoratorSpec TimedAudit <- dec_from_fn(before_fn: log_start, after_fn: log_end);

# 2. From a Struct -> TraceHeader fields decorator:
$struct: TraceHeader { $trace_id: uint64; $span_id: uint32; $created_ns: uint64; }
$var: DecoratorSpec WithTraceHeader <- dec_from_struct("TraceHeader", align_bytes: 64);

# 3. From a Class -> MetricsMixin decorator:
$cls: ($name <- "MetricsMixin") {
    $attr: call_count: atomic[uint64];
    $method: "get_calls"() -> uint64 { $ret $cslf.call_count.load(); }
}
$var: DecoratorSpec WithMetrics <- dec_from_class("MetricsMixin");

# 4. From a State Machine -> AuditFsm decorator:
$var: DecoratorSpec SuperviseWithTc <- dec_from_stmac("stmac_tc_watermark_orchestrator_fsm");

# 5. From a Pipeline -> FastParallelPipe decorator:
$var: DecoratorSpec WithParallel8W <- dec_from_pipeline("pl_parallel_superscalar_rob_8w");

# 6. From a Container -> LockFreeRing decorator:
$var: DecoratorSpec AsMpmcRing <- dec_from_container("BoundedMpmcChanRing", cap: 4096);

# Now attach ANY of them cleanly via $@ at top of definitions or usages!
$@ WithTraceHeader
$struct: OrderEvent { $order_id: uint64; $amount_cents: int64; }

$@ TimedAudit
$@ WithMetrics
$cls: ($name <- "OrderService") {
    $@ WithParallel8W
    $fn:"process_batch"($arr[OrderEvent:1024] orders) -> uint32 { $ret 1024; }
}
```

---

# 7. BUILT-IN COMPILER PIPELINE (`$pl`) & FORMAL STATE MACHINES (`$stmac`)

## 7.1 Decorator Resolution & Zero-Cost Expansion Pipeline (`pl_decorator_lowering_4stage`)
```vetra
$pl: ($name <- "pl_decorator_lowering_4stage"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $stage: "RESOLVE"    <- $fn:"resolve_dec_symbol_in_default"() |> $latch[IF_ID];
    $stage: "TYPECHECK"  <- $fn:"verify_target_scope_and_params"() |> $latch[ID_EX];
    $stage: "FLATTEN"    <- $fn:"expand_hooks_bottom_up"()         |> $latch[EX_MEM];
    $stage: "MONOMORPH"  <- $fn:"inline_release_zero_overhead"();
}
```

## 7.2 Formal State Machines (`$stmac`)
Strictly honoring the **State Struct Invariant**, every individual state is declared as its own `$struct: $state_...`:

```vetra
# 1. Custom Decorator Lifecycle FSM (stmac_custom_decorator_lifecycle_fsm)
$struct: $state_dec_unregistered   { $id: 0; $name: "DEC_UNREGISTERED";   }
$struct: $state_dec_factory_eval   { $id: 1; $name: "DEC_FACTORY_EVAL";   }
$struct: $state_dec_binding_target { $id: 2; $name: "DEC_BINDING_TARGET"; }
$struct: $state_dec_weaving_hooks  { $id: 3; $name: "DEC_WEAVING_HOOKS";  }
$struct: $state_dec_active         { $id: 4; $name: "DEC_ACTIVE";         }
$struct: $state_dec_scoped_exit    { $id: 5; $name: "DEC_SCOPED_EXIT";    }

$stmac: ($name <- "stmac_custom_decorator_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dec_unregistered;

    $transition: ($from <- &$state_dec_unregistered, $to <- &$state_dec_factory_eval, $guard <- (has_args == true)) {
        $current_state <- &$state_dec_factory_eval;
    }
    $transition: ($from <- &$state_dec_unregistered, $to <- &$state_dec_binding_target, $guard <- (has_args == false)) {
        $current_state <- &$state_dec_binding_target;
    }
    $transition: ($from <- &$state_dec_factory_eval, $to <- &$state_dec_binding_target, $guard <- (config_ready == true)) {
        $current_state <- &$state_dec_binding_target;
    }
    $transition: ($from <- &$state_dec_binding_target, $to <- &$state_dec_weaving_hooks, $guard <- (scope_valid == true)) {
        $current_state <- &$state_dec_weaving_hooks;
    }
    $transition: ($from <- &$state_dec_weaving_hooks, $to <- &$state_dec_active, $guard <- (hooks_inlined == true)) {
        $current_state <- &$state_dec_active;
    }
    $transition: ($from <- &$state_dec_active, $to <- &$state_dec_scoped_exit, $guard <- (usage_scope_ended == true)) {
        $current_state <- &$state_dec_scoped_exit;
    }
}

# 2. Around/Hook Execution State Machine (stmac_around_invocation_fsm)
$struct: $state_inv_ready        { $id: 0; $name: "INV_READY";        }
$struct: $state_inv_before       { $id: 1; $name: "INV_BEFORE";       }
$struct: $state_inv_proceeding   { $id: 2; $name: "INV_PROCEEDING";   }
$struct: $state_inv_after_ok     { $id: 3; $name: "INV_AFTER_OK";     }
$struct: $state_inv_on_error     { $id: 4; $name: "INV_ON_ERROR";     }
$struct: $state_inv_finally_done { $id: 5; $name: "INV_FINALLY_DONE"; }

$stmac: ($name <- "stmac_around_invocation_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_inv_ready;

    $transition: ($from <- &$state_inv_ready, $to <- &$state_inv_before, $guard <- (invoked == true)) {
        $current_state <- &$state_inv_before;
    }
    $transition: ($from <- &$state_inv_before, $to <- &$state_inv_proceeding, $guard <- (before_ok == true)) {
        $current_state <- &$state_inv_proceeding;
    }
    $transition: ($from <- &$state_inv_proceeding, $to <- &$state_inv_after_ok, $guard <- (returned_ok == true)) {
        $current_state <- &$state_inv_after_ok;
    }
    $transition: ($from <- &$state_inv_proceeding, $to <- &$state_inv_on_error, $guard <- (raised_error == true)) {
        $current_state <- &$state_inv_on_error;
    }
    $transition: ($from <- &$state_inv_after_ok, $to <- &$state_inv_finally_done, $guard <- (after_done == true)) {
        $current_state <- &$state_inv_finally_done;
    }
    $transition: ($from <- &$state_inv_on_error, $to <- &$state_inv_finally_done, $guard <- (error_handled == true)) {
        $current_state <- &$state_inv_finally_done;
    }
}
```

---

# 8. READY-TO-USE COMBINATORS & CUSTOM DECORATOR COOKBOOK

`$std::decorators::compose` provides reusable combinators and built-in everyday custom decorators ready out of the box from `$default`:

```vetra
$fn:"dec_compose"(DecoratorSpec a, DecoratorSpec b) -> ComposedDecoratorConfig {}
$fn:"dec_chain"($list[DecoratorSpec] chain) -> ComposedDecoratorConfig {}
$fn:"dec_conditional"(bool cond, DecoratorSpec then_dec, DecoratorSpec else_dec) -> DecoratorSpec {}

$dec: "Timed"(string unit <- "us") for [Function, Routine, Pipeline, UsageBlock] {
    $var: uint64 t0;
    $before: { t0 <- hw_clock_ns(); }
    $after($result): { log("Elapsed", unit, ":", (hw_clock_ns() - t0)); }
}

$dec: "Memoize"(uint32 max_entries <- 1024) for [Function] {
    $around($proceed): { $ret cache_lookup_or_compute(max_entries, $proceed); }
}

$dec: "RateLimit"(uint32 ops_per_sec <- 10_000) for [Function, Routine, Container] {
    $before: { token_bucket_acquire(ops_per_sec); }
}
```

## 8.1 Custom Container, Pipeline & State Machine Decorators via `$dec`
```vetra
# Custom Container Decorator: bounds check + counter telemetry on push/pop
$dec: "BoundedTelemetryQueue"(uint64 max_len <- 2048) for [Container] {
    $wrap_container: { $capacity <- max_len; $thread_safe <- true; }
    $on_push($item): { metrics.incr("enqueued"); }
    $on_pop($item):  { metrics.incr("dequeued"); }
}

$@ BoundedTelemetryQueue(max_len <- 4096)
$var: $queue[TaskPacket] work_queue;

# Custom Pipeline Decorator: traces every stage latch & recovers cleanly on $stall
$dec: "StageLatencyMonitor"(string tag <- "PIPE") for [Pipeline] {
    $on_stage($stage_id): { log(tag, "stage active:", $stage_id); }
    $on_stall($cycles):    { metrics.add("stall_cycles", $cycles); }
}

$@ StageLatencyMonitor(tag <- "INGEST")
$pl: ($name <- "custom_ingest_pl"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $stage: "IF" <- fetch_packets() |> $latch[IF_ID];
    $stage: "EX" <- decode_packets();
}

# Custom State Machine Decorator: audits every state struct transition cleanly
$dec: "AuditTransitions"() for [StateMachine] {
    $on_transition($from_state, $to_state): {
        log("FSM transition:", $from_state.$name, "->", $to_state.$name);
    }
}

$struct: $state_idle   { $id: 0; $name: "IDLE"; }
$struct: $state_active { $id: 1; $name: "ACTIVE"; }

$@ AuditTransitions
$stmac: ($name <- "audited_device_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_idle;
    $transition: ($from <- &$state_idle, $to <- &$state_active, $guard <- (enable == true)) {
        $current_state <- &$state_active;
    }
}
```

## 8.2 Composing Custom `$std::decorators` Alongside `$std::routines` Parallel Accelerators
```vetra
# Combine user-built Retry & Timed with $std::routines worker pool + superscalar pipeline!
$var: ComposedDecoratorConfig FastSafeBulk <- dec_compose(
    Timed(unit <- "us"),
    Retry(max_tries <- 3)
);

$@ TrafficControllerGovernor($high_watermark <- 85%, $low_watermark <- 30%)
$@ FastSafeBulk
$@ HyperthreadWorkerPool($hyperthreads <- 8, $tier <- MicroRoutine)
$fn:"bulk_process_records"(Arr[Record:8192] recs) -> uint64 {
    $ret process_all(recs);
}
```

---

# 9. USAGE-SITE DECORATION & ONE-OFF BLOCK WRAPPING

Without changing any global function, struct, or class definition, place any custom **`$@`** decorator immediately above a **single call**, **loop**, **container expression**, or **scoped `{ ... }` block**:

```vetra
$fn:"run_workload"(Arr[Packet:2048] pkts) {
    # 1. One-off call-site decoration (applies Timed + Retry to ONLY this call)
    $@ Timed(unit <- "ms")
    $@ Retry(max_tries <- 5)
    sync_remote_checkpoint();

    # 2. Scoped block decoration (runs plain loop on parallel worker pool + timing)
    $@ Timed(unit <- "us")
    $@ HyperthreadWorkerPool($hyperthreads <- 8, $tier <- NanoRoutine) {
        for ($var: u32 i <- 0; i < 2048; i++) {
            hash_and_sign(pkts[i]);
        }
    }
}
```

---

## 9.1 Deep Learning & `$ppl` / `$parampipeline` Built-In Decorators (`$std::dl` / `$std::flowchart`)
```vetra
$dec: "flowchart_parampipeline"(str schedule <- "1f1b", bool force_static <- true) for [ParamPipeline] {
    $before: { $target.enforce_static_non_parametric(force_static, schedule); }
}
$dec: "torch_compile"(str backend <- "inductor", str mode <- "default", bool fullgraph <- true) for [Function, Class, ParamPipeline] {
    $around($proceed): { $ret DlCompiler::compile_callable($proceed, backend, mode, fullgraph); }
}
$dec: "tf_function"(bool jit_compile <- true, bool reduce_retracing <- true) for [Function, ParamPipeline] {
    $around($proceed): { $ret TfFunction::trace_callable($proceed, jit_compile, reduce_retracing); }
}
$dec: "no_grad"() for [Function, UsageBlock] {
    $around($proceed): { $var: NoGradGuard g <- NoGradGuard::enter(); $ret $proceed(); }
}
$dec: "custom_gradient"(str vjp_rule_name) for [Function, Routine] {
    $around($proceed): { $ret AutogradFunction::bind_custom_vjp($proceed, vjp_rule_name); }
}
$dec: "ml_static_lane"(str lane_prefix <- "ml::") for [Class, Struct, ParamPipeline] {
    $before: { $target.freeze_for_ppl_static_lane(lane_prefix); }
}
$dec: "dl_diff_lane"(str lane_prefix <- "dl::") for [Class, ParamPipeline] {
    $before: { $target.bind_differentiable_lane(lane_prefix); }
}
$dec: "hybrid_ste_bridge"(str bridge_policy <- "StraightThrough") for [Function, ParamPipeline] {
    $around($proceed): { $ret $proceed.with_surrogate_jacobian(bridge_policy); }
}
```

- **Standard Library `$@` Interrupt Decorators (`$std::interrupts`)**: Declarative interrupt decorators `$@ InterruptHandler(vector, priority, ist, auto_eoi)`, `$@ CustomInterrupt(name, trigger, storm_hz)`, `$@ IrqCriticalSection`, and `$@ IrqNoAllocGuard` are defined via the same `$dec` hook model in [`std-interrupts-library.md`](../systems/std-interrupts-library.md).

---

# 10. EXPORT DECLARATIONS (`$export`) & `$default` PRELUDE MANIFEST

Public APIs exported by [`std-decorators-library.md`](std-decorators-library.md) conforming to the 22-category `$export` taxonomy (available under `$default` via `at $env:$path::$default <- "std.decorators" get .`):

```vetra
$export: {
    $obj: {
        SimpleDecoratorBuilder,
        FunctionDecoratorAdapter,
        StructFieldInjector,
        ClassCapabilityMixer,
        ContainerBehaviorWrapper,
        PipelineStageDecorator,
        StmacSupervisionDecorator,
        DecoratorComposer,
        DecoratorContractVerifier
    };
    $fn: {
        dec_from_fn,
        dec_from_class,
        dec_from_struct,
        dec_from_stmac,
        dec_from_pipeline,
        dec_from_container,
        dec_from_routine,
        dec_compose,
        dec_chain,
        dec_conditional,
        dec_retry,
        dec_memoize,
        dec_timed,
        dec_rate_limit,
        dec_to_hook,
        hook_to_dec,
        Retry,
        Timed,
        Memoize,
        RateLimit,
        BoundedTelemetryQueue,
        StageLatencyMonitor,
        AuditTransitions,
        flowchart_parampipeline,
        torch_compile,
        tf_function,
        no_grad,
        custom_gradient,
        ml_static_lane,
        dl_diff_lane,
        hybrid_ste_bridge
    };
    $pl: {
        pl_decorator_lowering_4stage
    };
    $struct: {
        DecoratorSpec,
        InvocationContext,
        ProceedHandle,
        StructMixinSpec,
        ClassMixinSpec,
        ContainerWrapperSpec,
        PipelineWrapperSpec,
        StmacWrapperSpec,
        DecoratorChainEntry,
        ComposedDecoratorConfig,
        $state_dec_unregistered,
        $state_dec_factory_eval,
        $state_dec_binding_target,
        $state_dec_weaving_hooks,
        $state_dec_active,
        $state_dec_scoped_exit,
        $state_inv_ready,
        $state_inv_before,
        $state_inv_proceeding,
        $state_inv_after_ok,
        $state_inv_on_error,
        $state_inv_finally_done
    };
    $enum: {
        DecoratorTargetScope,
        HookPhase,
        CompositionOrder,
        DecoratorLoweringMode,
        DecoratorError
    };
    $stmac: {
        stmac_custom_decorator_lifecycle_fsm,
        stmac_around_invocation_fsm
    }
}
```

---

# 11. ZERO-COST LOWERING, BORROW SAFETY & DIAGNOSTIC GUARANTEES

| Diagnostic Code | Condition | Compiler Resolution |
| :--- | :--- | :--- |
| `E_DEC_TARGET_MISMATCH` | `$@` applied to construct outside declared `for [...]` scope | Rejected at AST expansion with valid target scope hint |
| `E_DEC_BORROW_CONFLICT` | `$before`/`$after` hook aliases mutable borrow held by `$proceed` | Caught by post-expansion `$borrow_checker` pass |
| `E_DEC_STMAC_INVALID` | State machine decorator references non-`$struct` state | Enforces strict `$struct: $state_*` invariant |

- **Zero Runtime Closure Overhead**: In `release` and `realtime` profiles, `pl_decorator_lowering_4stage` evaluates static `$dec` parameters at compile time and inlines `$before`/`$after`/`$around` hooks directly into target SSA IR—producing machine code identical to hand-written inline logic.
- **Post-Expansion Borrow Safety**: Because `$borrow_checker` runs *after* `$@` expansion and `$mix_fields`/`$wrap_container` injections, custom decorators can never introduce use-after-move bugs, unaligned structs, or cross-hyperthread data races.
- **State Struct Invariant Preservation**: `StmacSupervisionDecorator` and `$on_transition` hooks statically guarantee every state attached or inspected remains a valid individual `$struct: $state_...` descriptor.

---

# 12. INTEROPERABILITY WITH DYNAMIC RUNTIME HOOKS (`$std::hooks`)

While `$std::decorators` (`$dec`) performs **compile-time static aspect injection** with zero runtime dispatch overhead, [`std-hooks-library.md`](std-hooks-library.md) (`$std::hooks`) provides **dynamic, attachable/detachable, priority-ordered runtime hooks** (`RemovableHandle`, `HookGuard`, `HookRegistry`) across PyTorch-parity ML/DL modules, `$vmem` slabs, loops, functions, and engine passes:

| Dimension | `$std::decorators` (`$dec`) | `$std::hooks` (`HookRegistry` / `RemovableHandle`) |
| :--- | :--- | :--- |
| **Binding Time** | Compile-time AST/SSA expansion | Runtime dynamic attach/detach/suspend |
| **Removal** | Permanent for the decorated symbol | Instant via `handle.remove()` or RAII `HookGuard` |
| **Target Scope** | Annotated declarations (`$fn`, `$cls`, `$struct`, `$stmac`, `$pl`) | Any live instance, `Module`, `$param`, `$vmem` slab, loop, or engine pass |
| **Interop** | `dec_to_hook($dec)` wraps a static decorator into a `RemovableHandle` callback | `hook_to_dec(hook_fn)` promotes a runtime hook into a zero-cost compile-time `$dec` |

---

# 13. EXTENDED API REFERENCE: COMBINATORS, EDGE CASES, ERRORS & PARITY (`$std::decorators`)

## 13.1 Ready Combinator Signatures (`$std::decorators::compose`)

```vetra
$fn:"dec_retry"(u32 max_tries <- 3u, u32 backoff_ms <- 10u) -> DecoratorSpec;
$fn:"dec_memoize"(u32 max_entries <- 1024u, bool thread_safe <- true) -> DecoratorSpec;
$fn:"dec_timed"(string unit <- "us") -> DecoratorSpec;
$fn:"dec_rate_limit"(u32 ops_per_sec <- 10_000u) -> DecoratorSpec;
$fn:"dec_to_hook"(DecoratorSpec spec) -> $std::hooks::HookCallback;
$fn:"hook_to_dec"($std::hooks::HookCallback cb) -> DecoratorSpec;
```

## 13.2 Stacking Order, `$proceed()` Semantics & Edge Cases

- **Stacking order**: when multiple `$@` decorators are stacked above a declaration (`$@ A` above `$@ B` above `fn`), `BottomUpStack` wraps `B` around `fn` first and `A` around `B(fn)` (identical to Python `@A` / `@B` execution order: `A.$before` -> `B.$before` -> `fn` -> `B.$after` -> `A.$after`). Use `CompositionOrder::PipelineOrdered` in `dec_chain` for left-to-right `A |> B |> C`.
- **`$around($proceed)` call multiplicity**: the single-shot `$proceed()` is called `0` times (short-circuit / cache hit in `Memoize`) or `1` time (normal pass-through), per [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) §14.3; calling it twice is a compile error where visible and `ERR_DEC_PROCEED_REUSE` under `DynamicDispatch`. Re-invocation (`Retry`, `CircuitBreaker` half-open probes) uses `$proceed_result()`, which re-runs the target with the original argument tuple and is legal only when every argument is re-readable (borrowed or `Clone`; see `R2-C4-11`). Calling either form without forwarding arguments reuses the original call's argument tuple with zero copy.
- **`$finally` guarantee**: `$finally` executes on normal return, `$err` propagation, and `$panic` unwinding; it may NOT suppress a `$panic` or overwrite a non-error return value.
- **`$mix_fields` collision policy**: if an injected field already exists on the target `$struct` or `$cls`, `StructMixinSpec.override_mode` (`"reject"` default, `"wrap"`, `"replace"`) governs resolution (`ERR_DEC_004` on `"reject"`).
- **Generic targets**: decorating a generic `$fn[T]` or `$cls[T]` expands the `$dec` body *before* monomorphization so `$borrow_checker` and `$requires` constraints are verified per concrete `T`.
- **Cycle detection**: a `$dec` body that directly or indirectly triggers itself at compile-time expansion fails with `ERR_DEC_005` (`E_DEC_CYCLE_DETECTED`).

## 13.3 Error Codes: `DecoratorError` and Compile-Time Diagnostics

The legacy table `ERR_DEC_001`..`ERR_DEC_007` mixes *expansion-time* diagnostics (the compiler rejects the program) and *run-time* conditions. Per error doc §8.9 ordinal ids are names, not numbers, so the six expansion-time diagnostics keep their symbolic names (`E_DEC_*`), and the run-time-observable conditions form the registered enum `DecoratorError`:

```vetra
@error_band("E14060..E14079")
$enum: DecoratorError : u16 {
    ERR_DEC_MEMO_UNHASHABLE     = 14060,   # legacy ERR_DEC_007 (dynamic path: Memoize over any/FFI parameters that are not Hashable)
    ERR_DEC_RATE_LIMITED        = 14061,   # RateLimit(policy <- Reject): no token available
    ERR_DEC_INVALID_PARAM       = 14062,   # decorator argument out of range (max_tries == 0, ops_per_sec == 0, empty chain) in a dec_* builder
    ERR_DEC_PROCEED_REUSE       = 14063,   # single-shot $proceed() called twice under DynamicDispatch lowering
    ERR_DEC_BUILD_FAILED        = 14064,   # dec_from_* cannot resolve the named construct, or dec_compose has no common target scope
    ERR_DEC_RETRY_EXHAUSTED     = 14065    # Retry over a target whose error type cannot carry the last failure (unit-returning, panic converted)
}
```

| Legacy | Kind | Name | Trigger |
| :--- | :--- | :--- | :--- |
| `ERR_DEC_001` | compile diagnostic | `E_DEC_TARGET_MISMATCH` | `$@` applied to construct outside declared `for [...]` `DecoratorTargetScope` |
| `ERR_DEC_002` | compile diagnostic | `E_DEC_BORROW_CONFLICT` | `$before`/`$after` hook aliases a `&mut` borrow held by `$proceed` |
| `ERR_DEC_003` | compile diagnostic | `E_DEC_STMAC_INVALID` | State machine decorator references non-`$struct` state (an `E4001`-class violation) |
| `ERR_DEC_004` | compile diagnostic | `E_DEC_MIXIN_COLLISION` | `$mix_fields` / `$mix_methods` collides with existing member under `"reject"` mode |
| `ERR_DEC_005` | compile diagnostic | `E_DEC_CYCLE_DETECTED` | Recursive compile-time `$dec` expansion cycle |
| `ERR_DEC_006` | compile diagnostic | `E_DEC_INVALID_HOOK_PHASE` | Hook clause (e.g. `$on_stage`) used in a `$dec` whose scope excludes that target |
| `ERR_DEC_007` | compile diagnostic + `DecoratorError::ERR_DEC_MEMO_UNHASHABLE` | `E_DEC_MEMO_UNHASHABLE` | `@Memoize` applied to a function whose parameters do not satisfy `Hashable + Equatable` (static: compile error; dynamic parameters: run-time `Err`) |

> **PENDING CONVENTION (R2-C4-12)**: the six `E_DEC_*` compile diagnostics have no numeric registry slot (symbolic names only; `E_DEC_STMAC_INVALID` is an instance of `E4001`). Proposal: six consecutive numbers in the `E4000`-range `$stmac`/decorator sub-slot or a new `E1500`-range macro/decorator sub-slot assigned by the registrar.

## 13.4 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: stateless `$dec` wrappers (`Timed`, `Retry`) add zero shared state and are `Send + Sync`. `Memoize(thread_safe: true)` backs its LRU table in `$vmem.$tier2_dram` guarded by a sharded `SharedMutex`; `RateLimit` uses a lock-free `Atomic[u64]` token bucket.
- **Ownership**: `InvocationContext` is stack-allocated with call-scoped borrow lifetime; strings inside `$ctx` are `.rodata` slices (`&str` into `.rodata`) with zero heap allocation.

| Feature | C++ | Python | Rust | Java | Vetra (`$std::decorators`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Function wrapping | Templates / lambdas | `@decorator` (nested closures) | `#[proc_macro_attribute]` | `@Aspect` / dynamic proxy | Flat `$dec` (`$before`/`$after`/`$around`) |
| Metadata preservation | n/a | `@functools.wraps` | Preserved by macro | Reflection `@Retention` | Automatic (`$preserve_meta: true`) |
| Struct/Class mixins | CRTP / inheritance | Metaclasses / `__init_subclass__` | `#[derive(...)]` | Annotation processors | `$mix_fields`, `$mix_methods`, `dec_from_class` |
| Call-site block wrap | RAII scope guard | `with contextmanager:` | Macro block | Try-with-resources | Usage-site `$@ Dec { ... }` |

## 13.5 Test & Benchmark Guidance

- **Zero-cost verification**: inspect emitted MIR/assembly in `release` profile for `$@ Timed` / `$@ Retry` to confirm closure elimination and inline expansion.
- **Stacking order test**: stack `$@ LogA` over `$@ LogB` and assert exact `A_before -> B_before -> body -> B_after -> A_after` trace order.

```vetra
at $env:$path::$default <- "std.decorators" get { "dec_compose", "Timed", "Memoize" }

$@ Memoize(max_entries <- 256u)
$@ Timed(unit <- "ns")
$fn:"fib_fast"(u64 n) -> u64 {
    if (n <= 1u) { $ret n; }
    $ret fib_fast(n - 1u) + fib_fast(n - 2u);
}
```

---

# 14. DECORATOR SEMANTICS IN DEPTH

## 14.1 Hygiene

Names introduced by a hook body (`t0`, `attempt`, `r`) live in a generated scope and are *hygienic*: they can never capture or shadow a name of the decorated target, and the target cannot see them. Hooks reach the target only through the explicit channels: the argument tuple (`$args`, read-only unless the hook is `$around`/`$before` returning a replacement), `$ctx` (`InvocationContext`), `$result`, `$err`, `$proceed`/`$proceed_result`, and (for mixin hooks) the layout/interface builders. A hook cannot name a local variable of the target (the same boundary as Rust proc-macro hygiene and a stronger one than Python closures).

## 14.2 Async targets and `$await` inside hooks

- Target is `$async $fn` / `$routine`: `$before` runs synchronously before the first poll of the target body, `$after`/`$on_error`/`$finally` run in the continuation that receives the result, and `$around` wraps the `$handle[T]`: `$proceed()` returns the awaited value inside the (async) wrapper. The decorated symbol keeps the type `$handle[T]`.
- Hooks may `$await` (timers, tokens, I/O). If a hook uses `$await` and the target is a plain `$fn`, the compiler *lifts* the decorated symbol to return `$handle[R]` and reports the lifted signature at every call site (an `E1000`-range type error for callers that ignore the handle), so asynchrony is never hidden.
- Cancellation: a cancelled `$handle` runs `$finally` hooks (cleanup is part of the unwinding contract) and never `$after`.

> **PENDING CONVENTION (R2-C4-13)**: the lifting rule of a plain `$fn` target by an `$await`-using hook is proposed; conventions §14.3 only state that hooks have "the same [execution class] as the wrapped callable".

## 14.3 Generic targets and constraints

A decorator expands before monomorphization (Section 13.2), so `$requires`-constraints of the target stay checkable per concrete `T`. A `$dec` may itself carry `$requires` on its parameters or on the target (`$dec: "Memoize"(...) for [Function] $requires (all params: Hashable + Equatable)`); an unsatisfied requirement is the ordinary unsatisfied-bound diagnostic (`E1000` range) with a note pointing at the application site.

## 14.4 Composition algebra

| Law | Statement |
| :--- | :--- |
| Associativity | `dec_compose(dec_compose(A, B), C) == dec_compose(A, dec_compose(B, C))`: identical expansion (both equal `A(B(C(target)))`) |
| Identity | `dec_identity()` (a `$dec` with no hooks) is a two-sided identity of `dec_compose` |
| Stacking | `$@ A $@ B f` is `dec_compose(A, B)` applied to `f` (`CompositionOrder::BottomUpStack`); `dec_chain([A, B, C])` with `PipelineOrdered` is `C(B(A(f)))` |
| Non-commutativity | `Timed` outside `Retry` measures *all attempts*, inside it measures *each attempt*; `Memoize` outside `Retry` caches the final result, inside it can cache a transient failure (never do that: `Memoize` does not cache `Err` unless `cache_errors <- true`) |
| Idempotent decorators | applying `Timed` twice is allowed (independent instances); applying `Once` twice has the effect of one |

## 14.5 Incremental compilation, debugging and limits

- **Caching**: the expansion of a decorator application is part of the interface-cache key (`.vdep`) of the decorated module: decorator source hash + application arguments. Editing a `$dec` body invalidates exactly the modules that apply it. The post-expansion IR can be inspected with `vetrac emit-ir` (CLI doc).
- **Source maps**: instructions generated from a hook body carry the decorator's source span and an "inlined from `$dec Name`" note, so panics, `$assert` failures and profiler samples inside hooks point at the decorator source. In the `dev` profile a hook that is not inlined appears as a frame `[decorator Name]`; `release` and `realtime` inline everything (no frames).
- **Limits**: at most 64 decorators stacked on one target, and expansion shares the `$comptime` step budget of the compilation engine (`E_DEC_CYCLE_DETECTED` on exhaustion of recursion, the generic comptime-budget diagnostic otherwise).
- **Interplay with `$@derive`**: `$@derive(...)` implementations and `$dec` decorators are independent mechanisms that both complete before borrow checking; a decorator sees the items synthesised by a `$@derive` on the same declaration only if written below it.

---

# 15. LIBRARY DECORATOR CATALOGUE

| Decorator | Defined in | Targets | Parameters (defaults) | Class | Behaviour |
| :--- | :--- | :--- | :--- | :-: | :--- |
| `Retry` | here | Function, Routine | `max_tries <- 3`, `backoff_ms <- 10`, `backoff <- Exponential` | ASYNC when it sleeps | re-invokes via `$proceed_result()` up to `max_tries`; sleeps `backoff_ms * 2^(attempt-1)` (cap 30 s) with full jitter; returns the last `Err` |
| `Timed` | here | Function, Routine, Pipeline, UsageBlock | `unit <- "us"` | COMPUTE | records elapsed time with the monotonic hardware clock; emits to `$std::profiler` |
| `Memoize` | here | Function | `max_entries <- 1024`, `thread_safe <- true`, `cache_errors <- false` | COMPUTE | LRU table in `$vmem.$tier2_dram`; key = arguments; same engine as [`lru_cache`](std-functional-dataclasses-library.md) |
| `RateLimit` | here | Function, Routine, Container | `ops_per_sec <- 10_000`, `burst <- ops_per_sec`, `policy <- Wait` | ASYNC (Wait) / COMPUTE (Reject) | token bucket (`Atomic[u64]`); `Reject` returns `DecoratorError::ERR_DEC_RATE_LIMITED` |
| `Deadline` | here | Function, Routine | `ms` | ASYNC | wraps the call in a `Deadline`/`CancelToken` ([`std-concurrency-library.md`](std-concurrency-library.md)); on expiry cancels and returns the timeout error of the target's error type |
| `CircuitBreaker` | here | Function, Routine | `failure_threshold <- 5`, `reset_ms <- 30_000`, `half_open_probes <- 1` | COMPUTE + timer | closed -> open after N consecutive `Err`; open fails fast; half-open lets probes through (`$proceed_result()`) |
| `Synchronized` | here | Function, Class | `lock <- Mutex` | ASYNC (lock wait) | serialises calls with an async mutex (`$std::sync`), never a thread park |
| `Once` | here | Function | none | COMPUTE | runs the target at most once per application (atomic once-guard), later calls return the stored `Clone` of the first result |
| `BoundedTelemetryQueue`, `StageLatencyMonitor`, `AuditTransitions` | here (8.1) | Container / Pipeline / StateMachine | see 8.1 | COMPUTE | container, pipeline and `$stmac` instrumentation |
| `flowchart_parampipeline`, `torch_compile`, `tf_function`, `no_grad`, `custom_gradient`, `ml_static_lane`, `dl_diff_lane`, `hybrid_ste_bridge` | here (9.1) | ParamPipeline, Function, Class | see 9.1 | per target | DL/`$ppl` decorators |
| `dataclass`, `lru_cache`, `cache`, `cached_property`, `singledispatch`, `contextmanager`, `total_ordering` | [`std-functional-dataclasses-library.md`](std-functional-dataclasses-library.md) | various | see there | per target | Python-parity decorators implemented as `$dec` |
| `runtime_checkable`, `overload`, `final`, `override`, `dataclass_transform` | [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md) | Class / Function | see there | COMPUTE | type-system decorators |
| `InterruptHandler`, `CustomInterrupt`, `IrqCriticalSection`, `IrqNoAllocGuard` | [`std-interrupts-library.md`](../systems/std-interrupts-library.md) | Function / UsageBlock | see there | per target | interrupt-context decorators |

```vetra
$dec: "Once"() for [Function] {
    $static $var: Atomic[u8] state <- Atomic::new(0u8);        # 0 empty, 1 running, 2 done (per application)
    $static $var: Option[$ret_t] stored <- None;
    $around($proceed): {
        if (state.load(Acquire) == 2u8) { $ret stored.clone().unwrap(); }
        if (state.compare_exchange(0u8, 1u8, AcqRel, Acquire).is_ok()) {
            $var: $ret_t v <- $proceed();
            stored <- Some(v.clone());
            state.store(2u8, Release);
            $ret v;
        }
        $ret $await_once_done(&state, &stored);                  # a concurrent caller waits asynchronously for completion
    }
}

$dec: "CircuitBreaker"(u32 failure_threshold <- 5u, u64 reset_ms <- 30_000u) for [Function, Routine] {
    $static $var: Atomic[u32] consecutive_failures <- Atomic::new(0u32);
    $static $var: Atomic[u64] opened_at_ms <- Atomic::new(0u64);
    $around($proceed): {
        $var: u64 now <- monotonic_ms();
        if (consecutive_failures.load(Acquire) >= failure_threshold && now - opened_at_ms.load(Acquire) < reset_ms) {
            $ret $err_t::circuit_open();                            # fail fast; target error type must implement CircuitOpen
        }
        $var: Result[$ret_t, $err_t] r <- $proceed_result();
        if (r.is_ok()) { consecutive_failures.store(0u32, Release); }
        else {
            if (consecutive_failures.fetch_add(1u32, AcqRel) + 1u32 >= failure_threshold) { opened_at_ms.store(now, Release); }
        }
        $ret r.into_target_return();
    }
}
```
`$await_once_done` and `$err_t::circuit_open()` are decorator-helper intrinsics of the same family as `$proceed_result` (`R2-C4-03`); `Once`/`CircuitBreaker` use only `$static $var` state, which is per application (`R2-C4-04`).

---

# 16. WORKED EXAMPLES

## 16.1 Retry + Timed on `Result`-returning targets
```vetra
at $env:$path::$default <- "std.decorators" get { "Retry", "Timed", "dec_compose" }

$@ Timed(unit <- "ms")                     # outer: measures all attempts together
$@ Retry(max_tries <- 4u, backoff_ms <- 5u)
$fn:"fetch_config"(&str url) -> Result[str, HttpError] {
    $ret http_get_text(url);               # an ASYNC call lifted by the decorator: caller receives $handle[Result[str, HttpError]]
}

$@ Retry(max_tries <- 2u)
$@ Timed(unit <- "us")                     # inner: measures each attempt separately
$fn:"parse_header"(&$buf[u8] raw) -> Result[Header, ParseError] { $ret Header::parse(raw); }
```

## 16.2 Mixing fields into structs and methods into classes
```vetra
$struct: TraceHeader { $trace_id: uint64; $span_id: uint32; $created_ns: uint64; }
$var: DecoratorSpec WithTraceHeader <- dec_from_struct("TraceHeader", align_bytes: 64);

$@ WithTraceHeader                          # prepends TraceHeader's fields, 64-byte aligned
$struct: OrderEvent { $order_id: uint64; $amount_cents: int64; }

$dec: "Counted"() for [Class] {
    $mix_fields: { $field: Atomic[u64] call_count <- Atomic::new(0u64); }
    $mix_methods: { $method: "calls"() -> u64 { $ret $cslf.call_count.load(Relaxed); } }
}
```

## 16.3 Per-application state: a call counter
```vetra
$dec: "CountCalls"(str label <- "calls") for [Function, Routine] {
    $static $var: Atomic[u64] n <- Atomic::new(0u64);       # one counter per application, shared by all invocations
    $before: { n.fetch_add(1u64, Relaxed); }
    $finally: { metrics.gauge(label, n.load(Relaxed)); }
}

$@ CountCalls(label <- "parse.calls")
$fn:"parse_line"(&str s) -> Result[Record, ParseError] { $ret Record::parse(s); }
```

## 16.4 Rate-limited ingest with rejection policy
```vetra
$@ RateLimit(ops_per_sec <- 5_000u, policy <- Reject)
$fn:"ingest_event"(Event e) -> Result[$void, IngestError] { $ret enqueue(e); }
# When the bucket is empty the decorated function returns IngestError::from(DecoratorError::ERR_DEC_RATE_LIMITED)
# (the target's error type must implement From[DecoratorError]; otherwise the application is E1000-range type error).
```

---

# 17. MIGRATION TABLES (PYTHON / JAVA / RUST / C++ / TYPESCRIPT -> VETRA)

| Source construct | Source language | Vetra equivalent |
| :--- | :--- | :--- |
| `def deco(fn): ... return wrapper` | Python | `$dec: "Deco"() for [Function] { $around($proceed): { ... } }` |
| `def deco(arg): def decorator(fn): def wrapper(*a, **kw)` | Python | `$dec: "Deco"(T arg <- default) for [Function] { ... }` (no nesting) |
| `functools.wraps(fn)` | Python | automatic (`$preserve_meta: true`) |
| class decorator returning a modified class | Python | `$dec ... for [Class] { $mix_fields / $mix_methods }` |
| `@classmethod` / `@staticmethod` / `@property` stacked on decorators | Python | language-level `$static`/accessor forms; decorators apply to the `$method` |
| `@Aspect` + `@Around("execution(...)")`, `@Transactional`, `@Retryable` | Java / Spring | `$dec` with `$around`; pointcut = explicit `$@` application (no pattern-matching pointcuts) |
| annotation + annotation processor generating a class | Java | `$@derive(...)` / `$dec ... for [Struct, Class]` at `$comptime` |
| `#[proc_macro_attribute]` fn wrapper (`#[tracing::instrument]`, `#[tokio::main]`) | Rust | `$dec` with hooks; for item-generating macros `$@derive` / `$template` |
| `#[derive(Trait)]` | Rust | `$@derive(Trait)` |
| RAII scope guard or CRTP mixin | C++ | usage-site `$@ Dec { ... }` / `$mix_methods` |
| `[[nodiscard]]`, `[[deprecated]]` | C++ | attributes `@must_use`, `@deprecated` (not decorators) |
| `@Decorator()` class/method/property decorators | TypeScript | `$dec` for the matching target scope |
| Resilience4j `@CircuitBreaker`, `@RateLimiter`, `@TimeLimiter` | Java | `CircuitBreaker`, `RateLimit`, `Deadline` |
| `tenacity.retry`, `backoff.on_exception` | Python | `Retry` |
| `functools.lru_cache`, Caffeine `@Cacheable` | Python / Java | `Memoize`, `lru_cache` |

---

# 18. TESTS & BENCHMARKS FOR DECORATORS

- **Expansion tests**: for every hook, a `vetra`-fenced expected-expansion fixture compared with the post-expansion IR (`vetrac emit-ir`); stacking, composition-law and hygiene tests (a hook-local `t0` must not capture a target local named `t0`).
- **Diagnostic tests**: one `[HARD ERROR ...]` fixture per `E_DEC_*` name of Section 13.3.
- **Concurrency tests**: `Memoize`, `RateLimit`, `Once`, `CircuitBreaker` under `--sanitize=thread` with 64 racing callers.

```vetra
at $env:$path::$default <- "std.decorators" get { "Retry", "Timed", "Once", "CountCalls", "DecoratorError" }

$static $var: Atomic[u32] ATTEMPTS <- Atomic::new(0u32);

$@ Retry(max_tries <- 3u, backoff_ms <- 0u)
$fn:"flaky"() -> Result[u32, str] {
    $if (ATTEMPTS.fetch_add(1u32, Relaxed) < 2u32) { $ret Err("transient"); }
    $ret Ok(7u32);
}

$test: "retry_succeeds_on_third_attempt" {
    $assert($await flaky() == Ok(7u32));
    $assert(ATTEMPTS.load(Relaxed) == 3u32);
}

$test: "retry_returns_last_error_after_exhaustion" {
    ATTEMPTS.store(0u32, Relaxed);
    $@ Retry(max_tries <- 2u, backoff_ms <- 0u)
    $fn:"always_fails"() -> Result[u32, str] { ATTEMPTS.fetch_add(1u32, Relaxed); $ret Err("down"); }
    $assert($await always_fails() == Err("down"));
    $assert(ATTEMPTS.load(Relaxed) == 2u32);
}

$test: "stacking_order_is_outer_first" {
    $static $var: Guarded[$list[str]] trace <- Guarded::new([]);
    $dec: "LogA"() for [Function] { $before: { trace.lock().push("A_before"); } $after($result): { trace.lock().push("A_after"); } }
    $dec: "LogB"() for [Function] { $before: { trace.lock().push("B_before"); } $after($result): { trace.lock().push("B_after"); } }
    $@ LogA
    $@ LogB
    $fn:"body"() -> u32 { trace.lock().push("body"); $ret 1u32; }
    body();
    $assert(trace.lock().as_slice() == ["A_before", "B_before", "body", "B_after", "A_after"]);
}

$bench: "once_hit_path"(iterations: 100, warmup: 10) {
    $@ Once
    $fn:"expensive"() -> u64 { $ret 42u64; }
    $var: u64 acc <- 0u;
    for (i in 0..1_000_000u32) { acc <- acc + expensive(); }
    black_box(acc);
}
```


## Additional source libraries: rust macros (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `proc-macro2` | token stream types for macros | decorators module token streams |
| `derive_more` | derive macros for common traits | decorators module derive attributes |
