# STANDARD SIMPLE CUSTOM DECORATORS BUILDER LIBRARY ($std::decorators)

- **NOTE**: This specification defines the complete Standard Custom Decorators Library (`$std::decorators`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.decorators" get .`).
- **NOTE**: `$std::decorators` makes authoring custom **`$@` decorators** from **functions, classes, structs, state machines, pipelines (`$pl`/`$pipeline` & `$std::flowchart` graphs), routines, and containers** effortless, flat, and intuitive—deliberately eliminating Python's nested 3-layer closures, manual `@functools.wraps`, `*args/**kwargs` forwarding boilerplate, dual factory signatures, and metaclass complexity.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form (preserving `$preserve_meta` on `$dec` targets without `__name__`/`__doc__`, and banning `__xxx__` inside decorator bodies/functions/classes per [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md)).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_...`.

---

# 1. ARCHITECTURE, SIMPLICITY PHILOSOPHY & `$default` REGISTRATION

## 1. Why `$std::decorators` Eliminates Python Decorator Complexity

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
# Built in 6 flat, readable lines — works with BOTH `$@ Retry` and `$@ Retry(max_tries <- 5)`:
$dec: "Retry"(u32 max_tries <- 3, u32 backoff_ms <- 10) for [Function, Routine] {
    $around($proceed): {
        for ($var: u32 attempt <- 1; attempt <= max_tries; attempt++) {
            try { $ret $proceed(); }
            except (Error e) {
                if (attempt == max_tries) { raise e; }
                sleep_ms(backoff_ms * attempt);
            }
        }
    }
}
```

## 2. Sub-Namespace Layout & `$default` Prelude Integration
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
    $chain: $list<DecoratorChainEntry>;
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
        $ins.spec = DecoratorSpec { $name: name; $order: CompositionOrder.BottomUpStack; $preserve_meta: true; $zero_cost: true; };
    }

    $method: "for_targets"(Arr[DecoratorTargetScope:8] scopes) -> SimpleDecoratorBuilder { $ret $ins; }
    $method: "before"($fn hook) -> SimpleDecoratorBuilder { $ret $ins; }
    $method: "after"($fn hook) -> SimpleDecoratorBuilder { $ret $ins; }
    $method: "around"($fn hook) -> SimpleDecoratorBuilder { $ret $ins; }
    $method: "on_error"($fn hook) -> SimpleDecoratorBuilder { $ret $ins; }
    $method: "finally"($fn hook) -> SimpleDecoratorBuilder { $ret $ins; }
    $method: "build"() -> DecoratorSpec { $ret $ins.spec; }

    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "FunctionDecoratorAdapter") {
    $attr: phases: $list<HookPhase>;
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
    $method: "append"(DecoratorSpec dec) -> DecoratorComposer { $ret $ins; }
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

### Complete Flat Hook Phase Reference

| Hook Clause | Valid Targets | What It Receives Automatically | Typical Usage |
| :--- | :--- | :--- | :--- |
| **`$before`** | `Function`, `Routine`, `UsageBlock` | `$ctx` (`InvocationContext`), target params | Validation, auth checks, timer start, trace log |
| **`$after($result)`** | `Function`, `Routine`, `UsageBlock` | Return value `$result`, `$ctx` | Metrics emit, post-condition verify, result transform |
| **`$around($proceed)`** | `Function`, `Routine`, `UsageBlock` | `$proceed()` call handle, `$ctx` | Retries, caching/memoization, conditional skip |
| **`$on_error($err)`** | `Function`, `Routine`, `UsageBlock` | Raised error `$err`, `$ctx` | Error mapping, telemetry alert, DLQ push |
| **`$finally`** | `Function`, `Routine`, `UsageBlock` | `$ctx` | Guaranteed cleanup, mutex/channel release |
| **`$mix_fields`** | `Struct`, `Class` | Target layout builder | Injecting shared `$id`, timestamps, `@align(64)`, headers |
| **`$mix_methods`** | `Class` | Target class interface | Injecting `.serialize()`, `.lock()`, `.metrics()` |
| **`$on_init`** | `Struct`, `Class` | Newly constructed `$ins` | Post-build field validation & registration |
| **`$wrap_container`** | `Container` | Container config (`cap`, `tier`) | Upgrading `$arr`/`$buf` into ring/deque/bounded |
| **`$on_push` / `$on_pop`** | `Container` | Element `item` | Bounds checks, filtering, counters, `$tc` push notify |
| **`$on_enter_state` / `$on_exit_state` / `$on_transition`** | `StateMachine` | `$from_state`, `$to_state` (`&$state_*`) | Transition logging, invariants, supervisor triggers |
| **`$on_stage` / `$on_stall` / `$on_flush`** | `Pipeline` | Stage ID (`IF..WB`), `$latch` ref | Per-stage PMU timing, hazard recovery hooks |

> **Zero Optional-Argument Confusion**: When all `$dec` parameters define defaults (e.g. `(string tag <- "DEFAULT", bool log_args <- false)`), callers can invoke **either** `$@ TagIt` **or** `$@ TagIt(tag <- "AUTH")` with zero extra wrapper code!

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
    $method: "get_calls"() -> uint64 { $ret $ins.call_count.load(); }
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

## 1. Decorator Resolution & Zero-Cost Expansion Pipeline (`pl_decorator_lowering_4stage`)
```vetra
$pl: ($name <- "pl_decorator_lowering_4stage"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $stage: "RESOLVE"    <- $fn:"resolve_dec_symbol_in_default"() |> $latch[IF_ID];
    $stage: "TYPECHECK"  <- $fn:"verify_target_scope_and_params"() |> $latch[ID_EX];
    $stage: "FLATTEN"    <- $fn:"expand_hooks_bottom_up"()         |> $latch[EX_MEM];
    $stage: "MONOMORPH"  <- $fn:"inline_release_zero_overhead"();
}
```

## 2. Formal State Machines (`$stmac`)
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
$fn:"dec_chain"($list<DecoratorSpec> chain) -> ComposedDecoratorConfig {}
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

## 1. Custom Container, Pipeline & State Machine Decorators via `$dec`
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

## 2. Composing Custom `$std::decorators` Alongside `$std::routines` Parallel Accelerators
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

## 3. Deep Learning & `$ppl` / `$parampipeline` Built-In Decorators (`$std::dl` / `$std::flowchart`)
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
        DecoratorLoweringMode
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

## 1. Ready Combinator Signatures (`$std::decorators::compose`)

```vetra
$fn:"dec_retry"(u32 max_tries <- 3u, u32 backoff_ms <- 10u) -> DecoratorSpec;
$fn:"dec_memoize"(u32 max_entries <- 1024u, bool thread_safe <- true) -> DecoratorSpec;
$fn:"dec_timed"(string unit <- "us") -> DecoratorSpec;
$fn:"dec_rate_limit"(u32 ops_per_sec <- 10_000u) -> DecoratorSpec;
$fn:"dec_to_hook"(DecoratorSpec spec) -> $std::hooks::HookCallback;
$fn:"hook_to_dec"($std::hooks::HookCallback cb) -> DecoratorSpec;
```

## 2. Stacking Order, `$proceed()` Semantics & Edge Cases

- **Stacking order**: when multiple `$@` decorators are stacked above a declaration (`$@ A` above `$@ B` above `fn`), `BottomUpStack` wraps `B` around `fn` first and `A` around `B(fn)` (identical to Python `@A` / `@B` execution order: `A.$before` -> `B.$before` -> `fn` -> `B.$after` -> `A.$after`). Use `CompositionOrder::PipelineOrdered` in `dec_chain` for left-to-right `A |> B |> C`.
- **`$around($proceed)` call multiplicity**: `$proceed()` may be called `0` times (short-circuit / cache hit in `Memoize`), `1` time (normal pass-through), or `N` times (`Retry`). Calling `$proceed()` without forwarding arguments reuses the original call's argument tuple with zero copy.
- **`$finally` guarantee**: `$finally` executes on normal return, `$err` propagation, and `$panic` unwinding; it may NOT suppress a `$panic` or overwrite a non-error return value.
- **`$mix_fields` collision policy**: if an injected field already exists on the target `$struct` or `$cls`, `StructMixinSpec.override_mode` (`"reject"` default, `"wrap"`, `"replace"`) governs resolution (`ERR_DEC_004` on `"reject"`).
- **Generic targets**: decorating a generic `$fn[T]` or `$cls[T]` expands the `$dec` body *before* monomorphization so `$borrow_checker` and `$requires` constraints are verified per concrete `T`.
- **Cycle detection**: a `$dec` body that directly or indirectly triggers itself at compile-time expansion fails with `ERR_DEC_005` (`E_DEC_CYCLE_DETECTED`).

## 3. Error Codes (`ERR_DEC_001`–`ERR_DEC_007`)

| Code | Alias | Trigger |
| :--- | :--- | :--- |
| `ERR_DEC_001` | `E_DEC_TARGET_MISMATCH` | `$@` applied to construct outside declared `for [...]` `DecoratorTargetScope` |
| `ERR_DEC_002` | `E_DEC_BORROW_CONFLICT` | `$before`/`$after` hook aliases a `&mut` borrow held by `$proceed` |
| `ERR_DEC_003` | `E_DEC_STMAC_INVALID` | State machine decorator references non-`$struct` state |
| `ERR_DEC_004` | `E_DEC_MIXIN_COLLISION` | `$mix_fields` / `$mix_methods` collides with existing member under `"reject"` mode |
| `ERR_DEC_005` | `E_DEC_CYCLE_DETECTED` | Recursive compile-time `$dec` expansion cycle |
| `ERR_DEC_006` | `E_DEC_INVALID_HOOK_PHASE` | Hook clause (e.g. `$on_stage`) used in a `$dec` whose scope excludes that target |
| `ERR_DEC_007` | `E_DEC_MEMO_UNHASHABLE` | `@Memoize` applied to a function whose parameters do not satisfy `Hashable + Equatable` |

## 4. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: stateless `$dec` wrappers (`Timed`, `Retry`) add zero shared state and are `Send + Sync`. `Memoize(thread_safe: true)` backs its LRU table in `$vmem.$tier2_dram` guarded by a sharded `SharedMutex`; `RateLimit` uses a lock-free `Atomic[u64]` token bucket.
- **Ownership**: `InvocationContext` is stack-allocated with call-scoped borrow lifetime; strings inside `$ctx` are `.rodata` slices (`&'static str`) with zero heap allocation.

| Feature | C++ | Python | Rust | Java | Vetra (`$std::decorators`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Function wrapping | Templates / lambdas | `@decorator` (nested closures) | `#[proc_macro_attribute]` | `@Aspect` / dynamic proxy | Flat `$dec` (`$before`/`$after`/`$around`) |
| Metadata preservation | n/a | `@functools.wraps` | Preserved by macro | Reflection `@Retention` | Automatic (`$preserve_meta: true`) |
| Struct/Class mixins | CRTP / inheritance | Metaclasses / `__init_subclass__` | `#[derive(...)]` | Annotation processors | `$mix_fields`, `$mix_methods`, `dec_from_class` |
| Call-site block wrap | RAII scope guard | `with contextmanager:` | Macro block | Try-with-resources | Usage-site `$@ Dec { ... }` |

## 5. Test & Benchmark Guidance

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


