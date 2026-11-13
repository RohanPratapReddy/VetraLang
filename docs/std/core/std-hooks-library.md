# STANDARD UNIVERSAL HOOKS & RUNTIME INTERCEPTION LIBRARY ($std::hooks / pkg: std-hooks)

- **NOTE**: This specification defines the **Standard Universal Hooks & Runtime Interception Library (`$std::hooks`, package `std-hooks`)**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.hooks" get .`).
- **NOTE**: `$std::hooks` brings **100% of Python/PyTorch's hook ecosystem** (`register_forward_pre_hook`, `register_forward_hook`, `register_full_backward_pre_hook`, `register_full_backward_hook`, `register_backward_hook`, `Tensor.register_hook`, `register_post_accumulate_grad_hook`, `SavedTensorsHooksGuard`, `state_dict` / `load_state_dict` pre/post hooks, global `register_module_*_hook`, `Optimizer` step hooks, and `DDP`/`FSDP` `register_comm_hook`) into Vetra **and extrapolates hooks to every part and segment of Vetra code**—functions, loops, branches, variables, containers, `$vmem` slabs, structs, classes, `$stmac` transitions, `$pl`/`$ppl`/`$flowchart` stages, `$routine`/`$tc`/`$async_shadow_ring` async events, compiler/AST/SSA/JIT passes, polyglot bridges, debuggers, profilers, and I/O/Net/DB pipelines.
- **NOTE**: Unlike compile-time static `$@` decorators ([`std-decorators-library.md`](std-decorators-library.md), `$std::decorators`), `$std::hooks` provides **dynamic, attachable/detachable, priority-ordered, RAII-scoped runtime interception** via `RemovableHandle` and `HookGuard`, with zero-cost branch-predicted fast paths when no hooks are armed.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is strictly forbidden inside `$fn`, `$cls`, `$struct`, `$stmac`, `$dec`, and `$export` blocks per [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).

---

# 1. PACKAGE MANIFEST (`$pkg`), ARCHITECTURE & SUB-NAMESPACE LAYOUT

```vetra
$pkg: {
    $name: "std-hooks",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language, Runtime & Deep Learning Systems Group"],
    $license: "Apache-2.0",

    $dependencies: {
        "std-decorators":  "$default",
        "std-profiler":    "$default",
        "std-concurrency": "$default",
        "std-dl":          "$default"
    }
}
```

| Sub-Namespace | Primary Responsibilities | Target Constructs & Engines |
| :--- | :--- | :--- |
| **`$std::hooks::core`** | `RemovableHandle`, `HookPriority`, `HookMode`, `HookContext`, `HookChain`, `HookRegistry`, `HookGuard`, `HookDispatchPolicy` | Universal runtime hook engine & RAII lifecycle |
| **`$std::hooks::ml_dl`** | Complete PyTorch/Keras Module, Tensor, Autograd, `SavedTensorsHooksGuard`, `state_dict`, `Optimizer`, and `DDP`/`FSDP` communication hooks | [`std-dl-library.md`](../ml-dl/std-dl-library.md), [`std-dl-optimizers-schedules-library.md`](../ml-dl/std-dl-optimizers-schedules-library.md), [`std-dl-distributed-compiler-deploy-library.md`](../ml-dl/std-dl-distributed-compiler-deploy-library.md) |
| **`$std::hooks::code_segments`** | `FnHookPoint`, `ControlFlowHookPoint`, `DataSlabHookPoint`, `ObjectStateHookPoint`, `PipelineHookPoint`, `AsyncRuntimeHookPoint` | Functions, loops, branches, `$var`/`$param`/`$vmem` slabs, `$cls`/`$struct`/`$stmac`, `$pl`/`$ppl`, `$routine`/`$tc` |
| **`$std::hooks::engines`** | `CompilerPassHookPoint`, `PolyglotHookPoint`, `DebugProfilerHookPoint`, `IoNetDbHookPoint` | AST/SSA/JIT, Translational FFI, Debug, Profiler, File/Store, Net, DB |
| **`$std::hooks::stmac`** | `HookLifecycleStateMachine` (`$state_hook_*`), error hierarchy (`HookRegistrationError`, `HookSignatureMismatchError`, `HookCycleError`, `HookDetachedHandleError`) | Deterministic hook safety & zero-leak detachment |

---

# 2. CORE HOOK ENGINE (`$std::hooks::core`)

## 2.1 Priorities, Modes, Context & `RemovableHandle`

Every hook registered anywhere in Vetra returns a `RemovableHandle` (or attaches to a `HookGuard` for automatic scope-exit removal). Hooks execute in deterministic ascending `(priority, registration_seq)` order, or prepend ahead of existing hooks when `prepend <- true`.

```vetra
$struct: HookPriority {
    i32 level; # Critical = -1000, High = -100, Normal = 0, Low = 100, Audit = 1000
}

$struct: HookMode {
    str kind;          # "Sync" | "AsyncShadowRing" | "OneShot" | "Conditional" | "WithKwargs"
    bool prepend;      # Insert at head of HookChain instead of tail
    bool allow_mutate; # Whether hook may replace/transform inputs, outputs, or grads
    bool dni_safe;     # Safe to run inside unlocked DNI compute windows
}

$struct: HookContext {
    u64 hook_id;
    str target_kind;   # "module" | "tensor" | "fn" | "loop" | "slab" | "stmac" | "pipeline" | "compiler_pass" | ...
    str hook_point;    # e.g. "forward_pre", "full_backward", "on_write", "pre_transition"
    u64 tc_coord;      # Monotonic $tc time-coordinate
    u64 got_epoch;     # Current EBR epoch for wait-free $async_shadow_ring hooks
    u64 thread_id;
    bool is_async;
}

$cls: "RemovableHandle" {
    $field: u64 handle_id;
    $field: u64 registry_id;
    $field: bool active;
    $field: bool auto_detach_on_drop;

    $mtd: "is_active"($ref self) -> bool;
    $mtd: "suspend"($mut self) -> void;
    $mtd: "resume"($mut self) -> void;
    $mtd: "remove"($mut self) -> bool;
}

$cls: "HookGuard" {
    $field: $arr[RemovableHandle] handles;

    $mtd: "new"() -> HookGuard;
    $mtd: "track"($mut self, RemovableHandle h) -> void;
    $mtd: "remove_all"($mut self) -> u64;
}

$cls: "HookChain" {
    $field: str point_name;
    $field: u64 active_count;
    $field: bool fastpath_bypass; # true when active_count == 0 (zero-overhead branch)

    $mtd: "append"($mut self, u64 hook_id, HookPriority prio, HookMode mode) -> RemovableHandle;
    $mtd: "prepend"($mut self, u64 hook_id, HookPriority prio, HookMode mode) -> RemovableHandle;
    $mtd: "clear"($mut self) -> u64;
}

$cls: "HookRegistry" {
    $field: u64 registry_id;
    $field: bool global_enabled;

    $mtd: "new"(str scope_name) -> HookRegistry;
    $mtd: "register"($mut self, str target_id, str hook_point, Fn[Any(&HookContext, Any)] callback, HookPriority prio, HookMode mode) -> RemovableHandle;
    $mtd: "dispatch_sync"($ref self, str target_id, str hook_point, &HookContext ctx, Any payload) -> Any;
    $mtd: "dispatch_async_ring"($ref self, str target_id, str hook_point, &HookContext ctx, u64 slab_id) -> u64;
    $mtd: "detach_all_for"($mut self, str target_id) -> u64;
}
```

---

# 3. FULL PYTORCH / KERAS / DL HOOK PARITY (`$std::hooks::ml_dl`)

`$std::hooks::ml_dl` implements every PyTorch module, tensor, autograd, `state_dict`, optimizer, and distributed communication hook over Vetra's 9-Container Parametric Family (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`) and `$vmem` tiers.

## 3.1 Module, Global Module & Parameter/Buffer Registration Hooks

| PyTorch / Python Hook API | Vetra `$std::hooks::ml_dl` Function / Method | Signature & Mutation Semantics |
| :--- | :--- | :--- |
| `module.register_forward_pre_hook(hook, prepend=False, with_kwargs=False)` | `register_forward_pre_hook` | `Fn[Option[Tuple](&Module, &Tuple, &Dict)]` — inspects or replaces `(args, kwargs)` before `forward`. |
| `module.register_forward_hook(hook, prepend=False, with_kwargs=False, always_call=False)` | `register_forward_hook` | `Fn[Option[Any](&Module, &Tuple, &Dict, &Any)]` — inspects/replaces `output`; `always_call` runs even if `forward` raises. |
| `module.register_full_backward_pre_hook(hook, prepend=False)` | `register_full_backward_pre_hook` | `Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]])]` — intercepts `grad_output` before module VJP. |
| `module.register_full_backward_hook(hook, prepend=False)` | `register_full_backward_hook` | `Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]], &$arr[$preg[Any]])]` — inspects/modifies `(grad_input, grad_output)`. |
| `module.register_backward_hook(hook)` | `register_backward_hook` | Legacy compatibility alias emitting `[WARN_HOOK_LEGACY]` and delegating to `register_full_backward_hook`. |
| `torch.nn.modules.module.register_module_forward_pre_hook` | `register_module_forward_pre_hook` | Global hook attached to **all** `Module` instances across the process. |
| `torch.nn.modules.module.register_module_forward_hook` | `register_module_forward_hook` | Global post-forward hook across all `Module` instances. |
| `torch.nn.modules.module.register_module_full_backward_pre_hook` | `register_module_full_backward_pre_hook` | Global pre-backward hook across all `Module` instances. |
| `torch.nn.modules.module.register_module_full_backward_hook` | `register_module_full_backward_hook` | Global full-backward hook across all `Module` instances. |
| `register_module_buffer_registration_hook` | `register_module_buffer_registration_hook` | Intercepts `$pbuf` registration on any `Module`. |
| `register_module_parameter_registration_hook` | `register_module_parameter_registration_hook` | Intercepts `$param` registration on any `Module`. |
| `register_module_module_registration_hook` | `register_module_module_registration_hook` | Intercepts child `Module` registration on any `Module`. |

## 3.2 Tensor, Post-Accumulate-Grad & `SavedTensorsHooksGuard`

- **`register_tensor_grad_hook(tensor_or_param, hook)`**: Equivalent to `Tensor.register_hook(hook)`. Runs every time a gradient `$preg` is computed with respect to a tensor; returning a new `$preg` replaces the gradient in the VJP graph.
- **`register_post_accumulate_grad_hook(param, hook)`**: Equivalent to `Tensor.register_post_accumulate_grad_hook(hook)`. Fires strictly **after** `.grad` accumulation completes for a leaf `$param` (ideal for fused `PagedAdamW8bit` or async gradient compression before the optimizer step).
- **`SavedTensorsHooksGuard` (`torch.autograd.graph.saved_tensors_hooks`)**: Scoped guard installing `(pack_hook, unpack_hook)` on all tensors saved for backward inside `with` / block scope—natively wired to `$vmem` `page_migrate` (`$tier1_vram <-> $tier2_dram`) and `$std::quant` (`FP8`/`INT8`/`NF4` activation compression).

## 3.3 `state_dict`, `load_state_dict`, `Optimizer` & `DDP`/`FSDP` Comm Hooks

- **State Dict Hooks**: `register_state_dict_pre_hook`, `register_state_dict_post_hook`, `register_load_state_dict_pre_hook`, `register_load_state_dict_post_hook` (both per-module and global) for key remapping, quantization metadata injection, and `Origin ± Delta` LoRA adapter merging during checkpointing.
- **Optimizer Hooks**: `register_step_pre_hook`, `register_step_post_hook`, `register_optimizer_state_dict_pre_hook`, `register_optimizer_load_state_dict_post_hook`.
- **Distributed Comm Hooks (`$pshard`)**: `register_ddp_comm_hook`, `fp16_compress_hook`, `bf16_compress_hook`, `powerSGD_comm_hook`, and `hook_async_allreduce` over `extended_256` RDMA `$pshard` slabs.

```vetra
$cls: "SavedTensorsHooksGuard" {
    $field: Fn[u64(&$pbuf)] pack_hook;
    $field: Fn[&$pbuf(u64)] unpack_hook;
    $field: bool compress_fp8;
    $field: bool offload_tier2_dram;

    $mtd: "new"(Fn[u64(&$pbuf)] pack_fn, Fn[&$pbuf(u64)] unpack_fn) -> SavedTensorsHooksGuard;
    $mtd: "quant_tier2_offload"(str quant_dtype <- "fp8_e4m3") -> SavedTensorsHooksGuard;
    $mtd: "enter"($mut self) -> void;
    $mtd: "exit"($mut self) -> void;
}

$fn:"register_forward_pre_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any)] hook, bool prepend <- false, bool with_kwargs <- false) -> RemovableHandle;
$fn:"register_forward_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any, &Any)] hook, bool prepend <- false, bool with_kwargs <- false, bool always_call <- false) -> RemovableHandle;
$fn:"register_full_backward_pre_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any)] hook, bool prepend <- false) -> RemovableHandle;
$fn:"register_full_backward_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any, &Any)] hook, bool prepend <- false) -> RemovableHandle;
$fn:"register_tensor_grad_hook"($mut Any param_ref, Fn[Option[Any](&Any)] hook) -> RemovableHandle;
$fn:"register_post_accumulate_grad_hook"($mut Any param_ref, Fn[void(&Any)] hook) -> RemovableHandle;
$fn:"register_state_dict_pre_hook"($mut Any module_ref, Fn[void(&Any, str, bool)] hook) -> RemovableHandle;
$fn:"register_state_dict_post_hook"($mut Any module_ref, Fn[void(&Any, &Any, str, &Any)] hook) -> RemovableHandle;
$fn:"register_load_state_dict_pre_hook"($mut Any module_ref, Fn[void(&Any, &Any, str, bool, bool, &Any, &Any)] hook) -> RemovableHandle;
$fn:"register_load_state_dict_post_hook"($mut Any module_ref, Fn[void(&Any, &Any)] hook) -> RemovableHandle;
$fn:"register_step_pre_hook"($mut Any opt_ref, Fn[void(&Any, &Any, &Any)] hook, bool with_kwargs <- false) -> RemovableHandle;
$fn:"register_step_post_hook"($mut Any opt_ref, Fn[void(&Any, &Any, &Any)] hook, bool with_kwargs <- false) -> RemovableHandle;
$fn:"register_ddp_comm_hook"($mut Any ddp_pshard, Any state, Fn[Any(Any, Any)] comm_hook) -> RemovableHandle;
```

---

# 4. UNIVERSAL CODE-SEGMENT EXTRAPOLATION (`$std::hooks::code_segments`)

Vetra extrapolates PyTorch's hook model beyond neural layers so **any code block, variable, container, loop, state machine, pipeline, or async routine** can be observed, audited, transformed, or fault-guarded dynamically at runtime:

| Code Segment | Hook Point Enum / Struct | Triggering Event | Typical Use Cases |
| :--- | :--- | :--- | :--- |
| **Functions & Methods (`$fn`, `$mtd`)** | `FnHookPoint`: `PreCall`, `PostCall`, `AroundCall`, `OnReturn`, `OnRaise` | Entering, wrapping, returning from, or raising out of any function/method | Argument validation, memoization, dynamic fault injection, latency telemetry |
| **Loops & Control Flow (`$for`, `$while`, `$if`, `$match`)** | `ControlFlowHookPoint`: `PreIter`, `PostIter`, `OnBreak`, `OnContinue`, `OnBranchSelect`, `OnMatchArm` | Each loop iteration, early exit, or branch/match selection | Bounded loop watchdogs, iteration profiling, branch coverage, adaptive early stopping |
| **Variables, Containers & `$vmem` Slabs (`$var`, `$param`, `$pbuf`, `$arr`, `$tree`, `$graph`)** | `DataSlabHookPoint`: `OnRead`, `OnWrite`, `OnMutate`, `OnMove`, `OnDrop`, `OnPageMigrate`, `OnQuantDequant` | Value read/write, container mutation, ownership `$move`, RAII drop, `$vmem` tier migration, tile dequant | NaN/Inf watchpoints, CoW delta logging, `MPK` audit, `$vmem` tier-spill telemetry |
| **Structs, Classes & `$stmac` (`$struct`, `$cls`, `$stmac`)** | `ObjectStateHookPoint`: `OnInit`, `OnDestroy`, `PreTransition`, `PostTransition`, `OnGuardEval`, `OnStateFault` | Construction, destruction, `$stmac` state transitions, guard failures | Protocol auditing, invariant enforcement, live state-machine visualization |
| **Pipelines & Flowcharts (`$pl`, `$ppl`, `$flowchart`)** | `PipelineHookPoint` & `FlowchartHookPoint`: `PreStage`, `PostStage`, `OnEdgeTransfer`, `OnPipelineFlush`, `OnNodePre`, `OnNodePost`, `OnGuardEval`, `OnSwitchVariant`, `OnForkScatter`, `OnJoinGather`, `OnPplVjpStage` | Stage entry/exit, node/edge/guard evaluation, `$switch_group` RCU swaps, `++>>`/`>>++` fork-join, `$ppl` VJP | Stage-level bottleneck tracing, dynamic batch shaping, switchable topology auditing, hybrid ML+DL stage inspection (see [`std-flowchart-library.md`](../graphics-flow/std-flowchart-library.md)) |
| **Routines, Threads & Time-Async (`$routine`, `$tc`, `$async_shadow_ring`)** | `AsyncRuntimeHookPoint`: `OnRoutineSpawn`, `OnYield`, `OnResume`, `OnTcAdvance`, `OnEbrReclaim`, `OnIrqDispatch` | Routine spawn/yield/resume, `$tc` advancement, `got_epoch++` EBR, hardware IRQ | Lock-free `$tc` timeline tracing, `DNI`/`FF` window auditing, async backpressure |

```vetra
$struct: FnHookPoint            { str kind; } # "PreCall" | "PostCall" | "AroundCall" | "OnReturn" | "OnRaise"
$struct: ControlFlowHookPoint   { str kind; } # "PreIter" | "PostIter" | "OnBreak" | "OnContinue" | "OnBranchSelect" | "OnMatchArm"
$struct: DataSlabHookPoint      { str kind; } # "OnRead" | "OnWrite" | "OnMutate" | "OnMove" | "OnDrop" | "OnPageMigrate" | "OnQuantDequant"
$struct: ObjectStateHookPoint   { str kind; } # "OnInit" | "OnDestroy" | "PreTransition" | "PostTransition" | "OnGuardEval" | "OnStateFault"
$struct: PipelineHookPoint      { str kind; } # "PreStage" | "PostStage" | "OnEdgeTransfer" | "OnPipelineFlush"
$struct: FlowchartHookPoint     { str kind; } # "OnNodePre" | "OnNodePost" | "OnNodeError" | "OnEdgeTransfer" | "OnGuardEval" | "OnSwitchVariant" | "OnForkScatter" | "OnJoinGather" | "OnPplVjpStage"
$struct: AsyncRuntimeHookPoint  { str kind; } # "OnRoutineSpawn" | "OnYield" | "OnResume" | "OnTcAdvance" | "OnEbrReclaim" | "OnIrqDispatch"

$fn:"register_fn_hook"(str fn_symbol, FnHookPoint point, Fn[Option[Any](&HookContext, Any)] hook, HookPriority prio) -> RemovableHandle;
$fn:"register_loop_hook"(str loop_label, ControlFlowHookPoint point, Fn[bool(&HookContext, u64)] hook) -> RemovableHandle;
$fn:"register_slab_watch_hook"(u64 slab_or_var_id, DataSlabHookPoint point, Fn[void(&HookContext, &Any)] hook) -> RemovableHandle;
$fn:"register_stmac_hook"(str stmac_name, ObjectStateHookPoint point, Fn[void(&HookContext, str, str)] hook) -> RemovableHandle;
$fn:"register_pipeline_hook"(str pipeline_name, PipelineHookPoint point, Fn[Option[Any](&HookContext, str, Any)] hook) -> RemovableHandle;
$fn:"register_async_tc_hook"(AsyncRuntimeHookPoint point, Fn[void(&HookContext, u64)] hook) -> RemovableHandle;
```

---

# 5. COMPILER, TRANSLATIONAL, DEBUG, PROFILER & I/O ENGINE HOOKS (`$std::hooks::engines`)

```vetra
$struct: CompilerPassHookPoint { str phase; } # "OnAstParse" | "OnSsaLower" | "OnOptPass" | "OnJitEmit"
$struct: PolyglotHookPoint     { str stage; } # "OnForeignMarshal" | "OnStoreLoad" | "OnCrossLangCall"
$struct: DebugProfilerHookPoint{ str event; } # "OnBreakpoint" | "OnTraceSpan" | "OnFlopSample"
$struct: IoNetDbHookPoint      { str op;    } # "PreSerialize" | "PostDeserialize" | "PreQuery" | "PostQuery" | "PreHttpRequest" | "PostHttpResponse"

$fn:"register_compiler_pass_hook"(CompilerPassHookPoint point, Fn[void(&HookContext, &Any)] hook) -> RemovableHandle;
$fn:"register_polyglot_hook"(PolyglotHookPoint point, Fn[Option[Any](&HookContext, str, Any)] hook) -> RemovableHandle;
$fn:"register_debug_profiler_hook"(DebugProfilerHookPoint point, Fn[void(&HookContext, &Any)] hook) -> RemovableHandle;
$fn:"register_io_net_db_hook"(IoNetDbHookPoint point, Fn[Option[Any](&HookContext, Any)] hook) -> RemovableHandle;
```

---

# 6. HOOK LIFECYCLE STATE MACHINE (`$stmac`), ERRORS & WORKED EXAMPLES

Every state in `HookLifecycleStateMachine` is strictly declared as its own individual `$struct: $state_hook_*` (`E4001`):

```vetra
$struct: HookRegistrationError    { str target_id; str reason; }
$struct: HookSignatureMismatchError { str expected_sig; str actual_sig; }
$struct: HookCycleError           { str hook_chain_id; u32 depth; }
$struct: HookDetachedHandleError  { u64 handle_id; }

$struct: $state_hook_registered { u64 handle_id; str target_id; }
$struct: $state_hook_armed      { u64 handle_id; i32 priority; }
$struct: $state_hook_executing  { u64 handle_id; u64 tc_coord; }
$struct: $state_hook_suspended  { u64 handle_id; str reason; }
$struct: $state_hook_detached   { u64 handle_id; u64 freed_epoch; }
$struct: $state_hook_faulted    { u64 handle_id; u32 error_code; }

$stmac: ($name <- "HookLifecycleStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_hook_registered;

    $transition: ($from <- &$state_hook_registered, $to <- &$state_hook_armed, $guard <- (signature_valid == true)) {
        $current_state <- &$state_hook_armed;
    }
    $transition: ($from <- &$state_hook_registered, $to <- &$state_hook_faulted, $guard <- (signature_valid == false)) {
        $current_state <- &$state_hook_faulted;
    }
    $transition: ($from <- &$state_hook_armed, $to <- &$state_hook_executing, $guard <- (hook_point_hit == true)) {
        $current_state <- &$state_hook_executing;
    }
    $transition: ($from <- &$state_hook_executing, $to <- &$state_hook_armed, $guard <- (exec_succeeded == true && is_oneshot == false)) {
        $current_state <- &$state_hook_armed;
    }
    $transition: ($from <- &$state_hook_executing, $to <- &$state_hook_detached, $guard <- (exec_succeeded == true && is_oneshot == true)) {
        $current_state <- &$state_hook_detached;
    }
    $transition: ($from <- &$state_hook_executing, $to <- &$state_hook_faulted, $guard <- (exec_succeeded == false)) {
        $current_state <- &$state_hook_faulted;
    }
    $transition: ($from <- &$state_hook_armed, $to <- &$state_hook_suspended, $guard <- (suspend_requested == true)) {
        $current_state <- &$state_hook_suspended;
    }
    $transition: ($from <- &$state_hook_suspended, $to <- &$state_hook_armed, $guard <- (resume_requested == true)) {
        $current_state <- &$state_hook_armed;
    }
    $transition: ($from <- &$state_hook_armed, $to <- &$state_hook_detached, $guard <- (remove_called == true)) {
        $current_state <- &$state_hook_detached;
    }
    $transition: ($from <- &$state_hook_suspended, $to <- &$state_hook_detached, $guard <- (remove_called == true)) {
        $current_state <- &$state_hook_detached;
    }
}

$export: {
    HookPriority, HookMode, HookContext, RemovableHandle, HookGuard, HookChain, HookRegistry,
    SavedTensorsHooksGuard,
    register_forward_pre_hook, register_forward_hook,
    register_full_backward_pre_hook, register_full_backward_hook,
    register_tensor_grad_hook, register_post_accumulate_grad_hook,
    register_state_dict_pre_hook, register_state_dict_post_hook,
    register_load_state_dict_pre_hook, register_load_state_dict_post_hook,
    register_step_pre_hook, register_step_post_hook, register_ddp_comm_hook,
    FnHookPoint, ControlFlowHookPoint, DataSlabHookPoint, ObjectStateHookPoint,
    PipelineHookPoint, FlowchartHookPoint, AsyncRuntimeHookPoint,
    register_fn_hook, register_loop_hook, register_slab_watch_hook,
    register_stmac_hook, register_pipeline_hook, register_async_tc_hook,
    CompilerPassHookPoint, PolyglotHookPoint, DebugProfilerHookPoint, IoNetDbHookPoint,
    register_compiler_pass_hook, register_polyglot_hook,
    register_debug_profiler_hook, register_io_net_db_hook,
    HookRegistrationError, HookSignatureMismatchError, HookCycleError, HookDetachedHandleError,
    $state_hook_registered, $state_hook_armed, $state_hook_executing,
    $state_hook_suspended, $state_hook_detached, $state_hook_faulted,
    HookLifecycleStateMachine
};
```

## 6.1 Worked Examples (PyTorch Activation Probe, `SavedTensorsHooksGuard` + Code-Segment Watchpoints)

```vetra
at $env:$path::$default <- "std.hooks" get .

# 1. PyTorch-parity forward hook + post-accumulate grad hook
$var: HookGuard guard <- HookGuard::new();
$var: RemovableHandle h_fwd <- register_forward_hook(attn_layer, ($ref mod, $ref inp, $ref out) => {
    # Inspect activation norms without mutating forward output
    $ret None;
}, false, false, false);
guard.track(h_fwd);

# 2. Quantized FP8 + $tier2_dram SavedTensorsHooksGuard during backward
$var: SavedTensorsHooksGuard st_guard <- SavedTensorsHooksGuard::quant_tier2_offload("fp8_e4m3");
st_guard.enter();
# ... forward & backward pass automatically packs saved activations to FP8 in $tier2_dram ...
st_guard.exit();

# 3. Extrapolated code-segment hooks: watch a $vmem slab mutation & $stmac transition
$var: RemovableHandle h_slab <- register_slab_watch_hook(101u, DataSlabHookPoint { kind: "OnPageMigrate" }, ($ref ctx, $ref info) => {
    # Audit async $tc migration across tiers
});
$var: RemovableHandle h_fsm <- register_stmac_hook("WeightsUpdateEngineStateMachine", ObjectStateHookPoint { kind: "PostTransition" }, ($ref ctx, str from_s, str to_s) => {
    # Stream state transitions to profiler
});
guard.track(h_slab);
guard.track(h_fsm);
```

---

# 7. EXTENDED API REFERENCE: REENTRANCY, ERRORS, THREAD-SAFETY & PARITY (`$std::hooks`)

## 1. Reentrancy, Self-Removal & Fast-Path Guarantees

- **Zero-cost disabled fast path**: when `HookChain.fastpath_bypass == true` (`active_count == 0`), the call site executes a single statically-predicted branch (`< 1 ns`, zero heap allocation, zero `HookContext` construction).
- **Safe mutation during dispatch**: `HookChain` iteration snapshots the active hook list under Epoch-Based Reclamation (`got_epoch`); a hook may call `handle.remove()`, `handle.suspend()`, or register new hooks during `dispatch_sync` without invalidating the active traversal (newly registered hooks take effect on the next invocation).
- **Reentrancy / Cycle guard**: if a hook triggers the same `(target_id, hook_point)` recursively beyond `MAX_HOOK_REENTRANCY` (default `16`), `HookRegistry` aborts the cycle with `ERR_HOOK_003` (`HookCycleError`).
- **Idempotent `RemovableHandle.remove()`**: first call returns `true` and transitions the handle to `$state_hook_detached`; subsequent calls return `false` without error. If `auto_detach_on_drop == true`, `$drop` calls `remove()` automatically.

## 2. Error Codes (`ERR_HOOK_001`–`ERR_HOOK_008`)

| Code | Name | Struct / Condition |
| :--- | :--- | :--- |
| `ERR_HOOK_001` | `HOOK_REGISTRATION_FAILED` | `HookRegistrationError`: unknown `target_id` or immutable/sealed target |
| `ERR_HOOK_002` | `HOOK_SIGNATURE_MISMATCH` | `HookSignatureMismatchError`: callback arity or payload type mismatch |
| `ERR_HOOK_003` | `HOOK_CYCLE_DETECTED` | `HookCycleError`: recursive hook reentrancy exceeded depth limit (16) |
| `ERR_HOOK_004` | `HOOK_DETACHED_HANDLE` | `HookDetachedHandleError`: `suspend()`/`resume()` called on an already removed handle |
| `ERR_HOOK_005` | `HOOK_MUTATION_FORBIDDEN` | Hook attempted payload mutation with `HookMode.allow_mutate == false` |
| `ERR_HOOK_006` | `HOOK_DNI_UNSAFE` | Non-`dni_safe` hook invoked inside an unlocked DNI compute window |
| `ERR_HOOK_007` | `HOOK_SHADOW_RING_FULL` | `AsyncShadowRing` overflowed during non-blocking async hook dispatch |
| `ERR_HOOK_008` | `SAVED_TENSORS_UNBALANCED` | `SavedTensorsHooksGuard.exit()` called without matching `enter()` |

## 3. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `HookRegistry` and `HookChain` are `Send + Sync`. `dispatch_sync` is wait-free on read-mostly paths via RCU/EBR; `register` and `remove` serialize on a per-chain spinlock/mutex. `AsyncShadowRing` dispatches (`dispatch_async_ring`) copy fixed-size event descriptors into a lock-free ring buffer drained by `$tc` background workers.
- **Ownership**: `HookGuard` owns its tracked `RemovableHandle`s and detaches all of them in reverse registration order on `$drop` (panic-safe).

| Feature | C++ | Python / PyTorch | Rust | Java | Vetra (`$std::hooks`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Module forward/backward hooks | LibTorch `register_*_hook` | `nn.Module.register_*_hook` | `burn` / custom traits | – | `register_forward_*` / `register_full_backward_*` |
| Saved tensor offload | `SavedVariableHooks` | `saved_tensors_hooks` | – | – | `SavedTensorsHooksGuard` (`$vmem` / FP8) |
| RAII scope hook guard | RAII handle | `with` context | `Drop` guard | `AutoCloseable` | `HookGuard` / `RemovableHandle` |
| Universal code-segment hooks | – | `sys.settrace` (slow) | `tracing` spans | JVMTI / ByteBuddy | `FnHookPoint`, `ControlFlowHookPoint`, `DataSlabHookPoint` |

## 4. Test & Benchmark Guidance

- **Zero-overhead unarmed benchmark**: measure tight-loop `fn` / `Module.forward` throughput with 0 hooks armed vs `--no-hooks` baseline (must be within `< 1%` noise).
- **Self-detaching & panic-unwind tests**: register a `OneShot` hook and a hook that calls `handle.remove()` mid-dispatch; verify `HookGuard` cleans up all handles when an inner call returns `Err(...)`.

