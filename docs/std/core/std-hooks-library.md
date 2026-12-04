# STANDARD UNIVERSAL HOOKS & RUNTIME INTERCEPTION LIBRARY ($std::hooks / pkg: std-hooks)

- **NOTE**: This specification defines the **Standard Universal Hooks & Runtime Interception Library (`$std::hooks`, package `std-hooks`)**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.hooks" get .`).
- **NOTE**: `$std::hooks` brings **the complete Python/PyTorch hook ecosystem** (`register_forward_pre_hook`, `register_forward_hook`, `register_full_backward_pre_hook`, `register_full_backward_hook`, `register_backward_hook`, `Tensor.register_hook`, `Node.register_hook`/`register_prehook`, `register_multi_grad_hook`, `register_post_accumulate_grad_hook`, `saved_tensors_hooks`/`save_on_cpu`, `state_dict` / `load_state_dict` pre/post hooks, global `register_module_*_hook`, `Optimizer` step/state-dict hooks, and `DDP`/`FSDP` `register_comm_hook`) plus the Keras/Lightning/HF callback event model into Vetra **and extrapolates hooks to every part and segment of Vetra code**: functions, loops, branches, variables, containers, `$vmem` slabs, structs, classes, `$stmac` transitions, `$pl`/`$ppl`/`$flowchart` stages, `$routine`/`$tc`/`$async_shadow_ring` async events, compiler/AST/SSA/JIT passes, polyglot bridges, debuggers, profilers, and I/O/Net/DB pipelines. It also covers the system-level lifecycle hooks of other ecosystems (CPython `sys.monitoring`/`sys.audit`/`atexit`/`gc.callbacks`/import hooks, JVMTI/`java.lang.instrument`/shutdown hooks, Rust `tracing` layers/`panic::set_hook`, C `atexit`/`LD_PRELOAD` interposition) in Section 6.
- **NOTE**: Unlike compile-time static `$@` decorators ([`std-higher-order-functions-library.md`](std-higher-order-functions-library.md), `$std::decorators`), `$std::hooks` provides **dynamic, attachable/detachable, priority-ordered, RAII-scoped runtime interception** via `RemovableHandle` and `HookGuard`, with zero-cost branch-predicted fast paths when no hooks are armed.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is strictly forbidden inside `$fn`, `$cls`, `$struct`, `$stmac`, `$dec`, and `$export` blocks per [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (round 2)**: errors are the typed `$enum` `HooksError` (Section 8.2, band `E14460..E14479`, `ERR_HOOK_*`; the former ordinals `ERR_HOOK_001`..`ERR_HOOK_008` are documented aliases). The earlier stringly-typed `kind`/`phase` fields are now closed `$enum`s so that registration is checked at compile time.

## Table of contents

1. Package manifest, architecture & execution classes
2. Core hook engine (`$std::hooks::core`): priorities, modes, dispatch policy, handles, registry, probe model
3. PyTorch / Keras / DL hook parity (`$std::hooks::ml_dl`)
4. Universal code-segment hooks (`$std::hooks::code_segments`)
5. Compiler, translational, debug, profiler and I/O engine hooks (`$std::hooks::engines`)
6. System & lifecycle hooks (`$std::hooks::lifecycle`): audit, exit, trace, import, GC/`$vmem`, panic, logging
7. Hook lifecycle state machine (`$stmac`), export declarations & worked examples
8. Extended API reference: reentrancy, errors, thread-safety, parity, tests & migration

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
| **`$std::hooks::core`** | `RemovableHandle`, `HookPriority`, `HookMode`, `HookContext`, `HookChain`, `HookRegistry`, `HookGuard`, `HookDispatchPolicy`, `HookErrorPolicy` | Universal runtime hook engine & RAII lifecycle |
| **`$std::hooks::ml_dl`** | Complete PyTorch/Keras Module, Tensor, Autograd, `SavedTensorsHooksGuard`, `state_dict`, `Optimizer`, training callbacks, and `DDP`/`FSDP` communication hooks | [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md), [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md), [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md) |
| **`$std::hooks::code_segments`** | `FnHookPoint`, `ControlFlowHookPoint`, `DataSlabHookPoint`, `ObjectStateHookPoint`, `PipelineHookPoint`, `AsyncRuntimeHookPoint` | Functions, loops, branches, `$var`/`$param`/`$vmem` slabs, `$cls`/`$struct`/`$stmac`, `$pl`/`$ppl`, `$routine`/`$tc` |
| **`$std::hooks::engines`** | `CompilerPassHookPoint`, `PolyglotHookPoint`, `DebugProfilerHookPoint`, `IoNetDbHookPoint` | AST/SSA/JIT, Translational FFI, Debug, Profiler, File/Store, Net, DB |
| **`$std::hooks::lifecycle`** | `AuditEvent`, `ExitHook`, `TraceEventKind`, `ImportHookPoint`, `VmemEventKind`, `AllocHookPoint`, `LogRecordHook` | Audit trail, orderly exit, `sys.monitoring`-style tracing, module load, `$vmem` compaction/migration events, allocator telemetry |
| **`$std::hooks::stmac`** | `HookLifecycleStateMachine` (`$state_hook_*`), error hierarchy (`HookRegistrationError`, `HookSignatureMismatchError`, `HookCycleError`, `HookDetachedHandleError`), `HooksError` | Deterministic hook safety & zero-leak detachment |

## 1.1 Execution classes (Hyper-Async contract)

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | `register_*`, `RemovableHandle.*`, `HookGuard.*`, `HookChain.*`, `HookRegistry.dispatch_sync`, every `Mode::Sync` callback | runs inline on the routine that reached the probe; **a synchronous hook body must not `$await`, `$select` or `$yield`** (`E3000`-range concurrency diagnostic; same rule as spin-lock critical sections in [`std-sync-library.md`](std-sync-library.md)). Unarmed probes cost one predicted branch |
| **ASYNC** | `HookRegistry.dispatch_async_ring` and every callback registered with `HookModeKind::AsyncShadowRing`; `flush_async` ; `Mode::Sync` hooks marked `$async $fn` | the probe copies a fixed-size event descriptor into the lock-free shadow ring and returns; a `$tc` background worker runs the callback later and the optional `$handle[$void]` completes via `$intr_cycle`. Async hooks can **observe** but never mutate the payload (`ERR_HOOK_MUTATION_FORBIDDEN`) |
| **SYNC-GATE** | the atomic publish of a new chain snapshot (one pointer swap under EBR), the constant-time zeroization of a `SavedTensorsHooksGuard` secret slab, and the top-half ack when a hook runs inside an ISR (`HookMode.isr_safe`) | engine-internal gates only; everything else, including `remove()` of an executing hook, is non-blocking |

---

# 2. CORE HOOK ENGINE (`$std::hooks::core`)

## 2.1 Priorities, Modes, Context & `RemovableHandle`

Every hook registered anywhere in Vetra returns a `RemovableHandle` (or attaches to a `HookGuard` for automatic scope-exit removal). Hooks execute in deterministic ascending `(priority, registration_seq)` order, or prepend ahead of existing hooks when `prepend <- true`. `registration_seq` is a process-wide monotonic `u64` (never reused), so ordering is stable across `suspend`/`resume`.

```vetra
$struct: HookPriority {
    i32 level; # Critical = -1000, High = -100, Normal = 0, Low = 100, Audit = 1000
}

$enum: HookModeKind : u8 { Sync = 0, AsyncShadowRing = 1, OneShot = 2, Conditional = 3, WithKwargs = 4 }

$struct: HookMode {
    HookModeKind kind;
    bool prepend;      # Insert at head of HookChain instead of tail
    bool allow_mutate; # Whether hook may replace/transform inputs, outputs, or grads
    bool dni_safe;     # Safe to run inside unlocked DNI compute windows
    bool isr_safe;     # May run from a top-half ISR: no allocation, no locks, <= 1 us (interrupt library rules)
    bool always_call;  # Run even if the hooked operation fails (forward_hook always_call)
}

$struct: HookContext {
    u64 hook_id;
    HookTargetKind target_kind;
    str hook_point;    # e.g. "forward_pre", "full_backward", "on_write", "pre_transition"
    u64 tc_coord;      # Monotonic $tc time-coordinate
    u64 got_epoch;     # Current EBR epoch for wait-free $async_shadow_ring hooks
    u64 thread_id;
    u64 routine_id;    # 0 when not running inside a $routine
    u32 reentrancy;    # depth of nested dispatch on this (target, point), bounded by MAX_HOOK_REENTRANCY
    bool is_async;
}

$enum: HookTargetKind : u8 { Module = 0, Tensor = 1, Fn = 2, Loop = 3, Slab = 4, Stmac = 5, Pipeline = 6, CompilerPass = 7, Optimizer = 8, Comm = 9, Lifecycle = 10, Io = 11 }

$type: HookFn <- Fn[Option[Any](&HookContext, Any)];       # None = observe only; Some(x) = replace the payload with x (needs allow_mutate)

$cls: "RemovableHandle" {
    $field: u64 handle_id;
    $field: u64 registry_id;
    $field: bool active;
    $field: bool auto_detach_on_drop;

    $mtd: "is_active"() -> bool;
    $mtd: "suspend"() -> Result[void, HooksError];        # ERR_HOOK_DETACHED_HANDLE after remove()
    $mtd: "resume"() -> Result[void, HooksError];
    $mtd: "remove"() -> bool;                              # idempotent: true only on the first successful call
    $mtd: "id"() -> u64;
    $mtd: "forget"() -> u64;                               # disables auto_detach_on_drop; the hook then lives until detach_all_for/registry drop
}

$cls: "HookGuard" {
    $field: $arr[RemovableHandle] handles;

    $mtd: "new"() -> HookGuard;
    $mtd: "track"(RemovableHandle h) -> void;
    $mtd: "remove_all"() -> u64;                           # reverse registration order; returns the number removed
    $mtd: "len"() -> u64;
}
```

> **Receiver note**: the `$mtd` blocks in this file carry no receiver parameter (owner rule R3-1); bodies reach the instance through `$cslf`.

## 2.2 Dispatch policy, error policy and `HookChain`/`HookRegistry`

```vetra
$enum: HookDispatchPolicy : u8 {
    ChainThrough      = 0,   # default (PyTorch semantics): each hook sees the value produced by the previous replacing hook
    StopOnFirstReplace = 1,  # first hook returning Some(x) wins; later hooks are skipped
    Broadcast         = 2    # every hook sees the ORIGINAL payload; return values ignored (pure observers, safe for AsyncShadowRing)
}

$enum: HookErrorPolicy : u8 {
    PropagateFirst = 0,      # first hook error aborts the chain; the hooked operation receives Err(HooksError) (or panics for infallible probes)
    IsolateAndLog  = 1,      # a failing hook is logged, transitions to $state_hook_faulted, other hooks still run
    Quarantine     = 2       # as IsolateAndLog, and the faulted hook is auto-suspended after `max_faults` (default 3) consecutive faults
}

$cls: "HookChain" {
    $field: str point_name;
    $field: u64 active_count;
    $field: bool fastpath_bypass; # true when active_count == 0 (zero-overhead branch)
    $field: HookDispatchPolicy policy;
    $field: HookErrorPolicy error_policy;

    $mtd: "append"(u64 hook_id, HookPriority prio, HookMode mode) -> RemovableHandle;
    $mtd: "prepend"(u64 hook_id, HookPriority prio, HookMode mode) -> RemovableHandle;
    $mtd: "clear"() -> u64;
    $mtd: "snapshot"() -> $arr[u64];                  # hook ids in execution order (EBR-protected read)
}

$cls: "HookRegistry" {
    $field: u64 registry_id;
    $field: bool global_enabled;

    $mtd: "new"(str scope_name) -> HookRegistry;
    $mtd: "register"(str target_id, str hook_point, HookFn callback, HookPriority prio, HookMode mode) -> Result[RemovableHandle, HooksError];
    $mtd: "dispatch_sync"(str target_id, str hook_point, &HookContext ctx, Any payload) -> Result[Any, HooksError];
    $mtd: "dispatch_async_ring"(str target_id, str hook_point, &HookContext ctx, u64 slab_id) -> u64;   # returns the ring sequence number; never blocks, drops-oldest or backpressures per ring policy
    $mtd: "flush_async"() -> $handle[Result[u64, HooksError]];   # ASYNC: completes when every event enqueued before the call has been delivered
    $mtd: "detach_all_for"(str target_id) -> u64;
    $mtd: "set_enabled"(bool on) -> void;           # global kill-switch; disabled registry == fast path everywhere
    $mtd: "list"(str target_id) -> $arr[HookInfo];
    $mtd: "count"() -> u64;
}

$struct: HookInfo { u64 hook_id; str target_id; str hook_point; HookPriority priority; HookModeKind mode; bool active; u64 invocations; u64 faults; u64 total_ns; }
```

## 2.3 Probe model: how a hook point is reached

- **Probe site**: a hookable location (function entry/exit, loop back-edge, `$vmem` slab access, `$stmac` transition, pipeline stage boundary, `$tc` event, compiler pass boundary) is compiled as a **static-key branch**: a 5-byte `nop`/`jmp` (x86-64) or a single `nop`/`b` (AArch64) that the runtime patches atomically when the first hook arms and un-patches when the last hook detaches (the `jump_label`/`static_branch` technique). With zero hooks armed the cost is one `nop` (x86-64 macro-fused with the neighbouring `cmp`) and no `HookContext` is built; with hooks armed the probe jumps to an out-of-line stub that builds the context on the stack and calls `dispatch_sync`.
- **Where probes exist**: every function in `$debug`/`$profile` builds; in `$release` only on symbols marked hookable or listed in the build manifest (so release code size is unchanged by default). Slab/pipeline/`$stmac`/`$tc` probes belong to the runtime and always exist.
- **Patching is safe**: the patch is a cross-modifying-code sequence (`int3` byte, IPI/`isb` fence on all cores that may execute the site, then the final bytes), performed by the runtime as one SYNC-GATE-free background operation; the probe is armed *eventually* (bounded by one grace period) and a hook sees only fully published chains.

> **PENDING CONVENTION (R2-C6-02)**: the `$release` opt-in marker for hookable symbols (written `@hookable` here) and the manifest key `$hooks` are not defined in the conventions. C: `LD_PRELOAD`/`-pg`/`-finstrument-functions`; C++: `-finstrument-functions`, uprobes; Java: JVMTI `FunctionEnter`, `java.lang.instrument`; Python: `sys.monitoring`/`sys.settrace` (always on); Rust: `tracing::instrument`, `#[inline(never)]` + uprobes. Proposed Vetra form: attribute `@hookable` on `$fn`/`$mtd`/`$routine`, plus `$hooks: ["pkg::symbol", ...]` in the package manifest.

---

# 3. FULL PYTORCH / KERAS / DL HOOK PARITY (`$std::hooks::ml_dl`)

`$std::hooks::ml_dl` implements every PyTorch module, tensor, autograd, `state_dict`, optimizer, and distributed communication hook over Vetra's 9-Container Parametric Family (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`) and `$vmem` tiers.

## 3.1 Module, Global Module & Parameter/Buffer Registration Hooks

| PyTorch / Python Hook API | Vetra `$std::hooks::ml_dl` Function / Method | Signature & Mutation Semantics |
| :--- | :--- | :--- |
| `module.register_forward_pre_hook(hook, prepend=False, with_kwargs=False)` | `register_forward_pre_hook` | `Fn[Option[Tuple](&Module, &Tuple, &Dict)]` -- inspects or replaces `(args, kwargs)` before `forward`. |
| `module.register_forward_hook(hook, prepend=False, with_kwargs=False, always_call=False)` | `register_forward_hook` | `Fn[Option[Any](&Module, &Tuple, &Dict, &Any)]` -- inspects/replaces `output`; `always_call` runs even if `forward` fails. |
| `module.register_full_backward_pre_hook(hook, prepend=False)` | `register_full_backward_pre_hook` | `Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]])]` -- intercepts `grad_output` before module VJP. |
| `module.register_full_backward_hook(hook, prepend=False)` | `register_full_backward_hook` | `Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]], &$arr[$preg[Any]])]` -- inspects/modifies `(grad_input, grad_output)`. |
| `module.register_backward_hook(hook)` | `register_backward_hook` | Legacy compatibility alias emitting `WARN_HOOK_LEGACY` and delegating to `register_full_backward_hook`. |
| `torch.nn.modules.module.register_module_forward_pre_hook` | `register_module_forward_pre_hook` | Global hook attached to **all** `Module` instances across the process. |
| `torch.nn.modules.module.register_module_forward_hook` | `register_module_forward_hook` | Global post-forward hook across all `Module` instances. |
| `torch.nn.modules.module.register_module_full_backward_pre_hook` | `register_module_full_backward_pre_hook` | Global pre-backward hook across all `Module` instances. |
| `torch.nn.modules.module.register_module_full_backward_hook` | `register_module_full_backward_hook` | Global full-backward hook across all `Module` instances. |
| `register_module_buffer_registration_hook` | `register_module_buffer_registration_hook` | Intercepts `$pbuf` registration on any `Module`. |
| `register_module_parameter_registration_hook` | `register_module_parameter_registration_hook` | Intercepts `$param` registration on any `Module`. |
| `register_module_module_registration_hook` | `register_module_module_registration_hook` | Intercepts child `Module` registration on any `Module`. |
| `Module.register_module_forward_hook` ordering with `torch.compile` | `HookMode.dni_safe` + graph-break policy | hooks on compiled regions force a `$ppl` stage boundary (`graph_break_on_hook`), so compiled and eager runs observe the same payloads |
| `torch.utils.hooks.RemovableHandle` | `RemovableHandle` | `remove()` idempotent; `extra_dict` ids are the `hook_id` |

## 3.2 Tensor, Autograd-Node, Multi-Grad, Post-Accumulate-Grad & `SavedTensorsHooksGuard`

- **`register_tensor_grad_hook(tensor_or_param, hook)`**: Equivalent to `Tensor.register_hook(hook)`. Runs every time a gradient `$preg` is computed with respect to a tensor; returning a new `$preg` replaces the gradient in the VJP graph. Hooks run in registration order and chain (`ChainThrough`).
- **`register_node_hook(grad_fn, hook)` / `register_node_prehook(grad_fn, hook)`**: `torch.autograd.graph.Node.register_hook` / `register_prehook`; receive `(grad_inputs, grad_outputs)` / `(grad_outputs)` of one VJP node; used by tooling to trace the backward graph.
- **`register_multi_grad_hook(tensors, hook, mode: MultiGradMode)`**: `torch.autograd.graph.register_multi_grad_hook`; `MultiGradMode::All` fires once when all listed tensors have gradients (single call with the grad list), `MultiGradMode::Any` fires on each tensor as it becomes ready.
- **`register_post_accumulate_grad_hook(param, hook)`**: Equivalent to `Tensor.register_post_accumulate_grad_hook(hook)`. Fires strictly **after** `.grad` accumulation completes for a leaf `$param` (ideal for fused `PagedAdamW8bit` or async gradient compression before the optimizer step). Receives the parameter only, returns nothing.
- **`SavedTensorsHooksGuard` (`torch.autograd.graph.saved_tensors_hooks`)**: Scoped guard installing `(pack_hook, unpack_hook)` on all tensors saved for backward inside a block scope -- natively wired to `$vmem` `page_migrate` (`$tier1_vram <-> $tier2_dram`) and `$std::quant` (`FP8`/`INT8`/`NF4` activation compression). Related Torch helpers: `save_on_cpu(pin_memory)` = `SavedTensorsHooksGuard::quant_tier2_offload` without quantisation (`quant_dtype <- "none"`); `disable_saved_tensors_hooks(msg)` = `HookRegistry.set_enabled(false)` scoped to saved-tensor hooks and raising `ERR_HOOK_SAVED_TENSORS_DISABLED` if a pack hook is attempted; `allow_mutation_on_saved_tensors` = version-counter check relaxation (`allow_saved_mutation <- true`).
- **Pack/unpack contract**: `unpack(pack(t))` must return a tensor with identical shape/dtype/device (`ERR_HOOK_SIGNATURE_MISMATCH` otherwise); `pack` may be called from the forward routine, `unpack` from the backward routine (possibly another `$thread`) so hook state must be `Send`. An unpack that returns a different `VmemTier` than the pack saw triggers an implicit `vmem_migrate` (ASYNC under the hood; the backward routine awaits it).

## 3.3 `state_dict`, `load_state_dict`, `Optimizer` & `DDP`/`FSDP` Comm Hooks

- **State Dict Hooks**: `register_state_dict_pre_hook`, `register_state_dict_post_hook`, `register_load_state_dict_pre_hook`, `register_load_state_dict_post_hook` (both per-module and global: `register_module_state_dict_post_hook` ...) for key remapping, quantization metadata injection, and `Origin +/- Delta` LoRA adapter merging during checkpointing. Optimizer counterparts: `register_optimizer_state_dict_pre_hook`, `register_optimizer_state_dict_post_hook`, `register_optimizer_load_state_dict_pre_hook`, `register_optimizer_load_state_dict_post_hook`.
- **Optimizer Hooks**: `register_step_pre_hook(opt, hook(opt, args, kwargs) -> Option[(args, kwargs)])`, `register_step_post_hook(opt, hook(opt, args, kwargs))`, plus the global `register_optimizer_step_pre_hook`/`register_optimizer_step_post_hook`. `zero_grad` hooks are not provided (PyTorch has none); use `FnHookPoint` on `zero_grad`.
- **Distributed Comm Hooks (`$pshard`)**: `register_ddp_comm_hook(ddp, state, hook)` where `hook(state, bucket: GradBucket) -> $handle[$preg]` (ASYNC: the returned handle completes when the reduced bucket is ready). Built-in hooks: `allreduce_hook`, `fp16_compress_hook`, `bf16_compress_hook`, `fp16_compress_wrapper(hook)`, `bf16_compress_wrapper(hook)`, `powerSGD_hook`/`batched_powerSGD_hook` (state `PowerSGDState`: `matrix_approximation_rank`, `start_powerSGD_iter`, `use_error_feedback`, `warm_start`), `quantization_pertensor_hook`, `quantization_perchannel_hook`, `noop_hook`, and `hook_async_allreduce` over `extended_256` RDMA `$pshard` slabs. FSDP: `register_fsdp_comm_hook(fsdp, state, hook)`, `register_fsdp_forward_pre_hook`, `register_fsdp_state_dict_hook` (full/sharded/local state dict types).

### 3.3.1 Training-loop callbacks (Keras `Callback`, Lightning hooks, HF `TrainerCallback`)

```vetra
$enum: TrainingEventKind : u8 {
    TrainBegin = 0, TrainEnd = 1, EpochBegin = 2, EpochEnd = 3,
    BatchBegin = 4, BatchEnd = 5, ValidationBegin = 6, ValidationEnd = 7,
    BeforeBackward = 8, AfterBackward = 9, BeforeOptimizerStep = 10, AfterOptimizerStep = 11,
    CheckpointSave = 12, CheckpointLoad = 13, Exception = 14
}

$fn:"register_training_callback"($mut Any trainer_ref, TrainingEventKind event, Fn[Option[Any](&HookContext, &Any)] hook, HookPriority prio <- HookPriority { level: 0 }) -> RemovableHandle;
```

Event mapping: Keras `on_train_begin/on_train_end/on_epoch_begin/on_epoch_end/on_train_batch_begin/on_train_batch_end/on_test_*`; Lightning `on_before_backward`, `on_after_backward`, `on_before_optimizer_step`, `on_save_checkpoint`, `on_load_checkpoint`, `on_exception`; HF `TrainerCallback.on_step_end`, `on_save`, `on_evaluate`. A callback returning `Some(Any)` on `BatchEnd`/`EpochEnd` with the key `"stop_training"` requests an early stop at the next stage boundary (cooperative `hlt`).

```vetra
$struct: GradBucket { u64 index; $preg[f32] buffer; bool is_last; u64 element_count; }
$struct: PowerSGDState { u32 matrix_approximation_rank; u64 start_powerSGD_iter; bool use_error_feedback; bool warm_start; u64 min_compression_rate_x100; }
$enum: MultiGradMode : u8 { All = 0, Any = 1 }

$cls: "SavedTensorsHooksGuard" {
    $field: Fn[u64(&$pbuf)] pack_hook;
    $field: Fn[&$pbuf(u64)] unpack_hook;
    $field: bool compress_fp8;
    $field: bool offload_tier2_dram;
    $field: bool allow_saved_mutation;
    $field: u64 enter_depth;

    $mtd: "new"(Fn[u64(&$pbuf)] pack_fn, Fn[&$pbuf(u64)] unpack_fn) -> SavedTensorsHooksGuard;
    $mtd: "quant_tier2_offload"(str quant_dtype <- "fp8_e4m3") -> SavedTensorsHooksGuard;
    $mtd: "enter"() -> void;
    $mtd: "exit"() -> Result[void, HooksError];       # ERR_HOOK_SAVED_TENSORS_UNBALANCED without a matching enter
}

$fn:"register_forward_pre_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any)] hook, bool prepend <- false, bool with_kwargs <- false) -> RemovableHandle;
$fn:"register_forward_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any, &Any)] hook, bool prepend <- false, bool with_kwargs <- false, bool always_call <- false) -> RemovableHandle;
$fn:"register_full_backward_pre_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any)] hook, bool prepend <- false) -> RemovableHandle;
$fn:"register_full_backward_hook"($mut Any module_ref, Fn[Option[Any](&Any, &Any, &Any)] hook, bool prepend <- false) -> RemovableHandle;
$fn:"register_tensor_grad_hook"($mut Any param_ref, Fn[Option[Any](&Any)] hook) -> RemovableHandle;
$fn:"register_node_hook"($mut Any grad_fn_ref, Fn[Option[Any](&Any, &Any)] hook) -> RemovableHandle;
$fn:"register_node_prehook"($mut Any grad_fn_ref, Fn[Option[Any](&Any)] hook) -> RemovableHandle;
$fn:"register_multi_grad_hook"($arr[Any] tensors, Fn[void(&Any)] hook, MultiGradMode mode <- MultiGradMode::All) -> RemovableHandle;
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
| **Pipelines & Flowcharts (`$pl`, `$ppl`, `$flowchart`)** | `PipelineHookPoint` & `FlowchartHookPoint`: `PreStage`, `PostStage`, `OnEdgeTransfer`, `OnPipelineFlush`, `OnNodePre`, `OnNodePost`, `OnGuardEval`, `OnSwitchVariant`, `OnForkScatter`, `OnJoinGather`, `OnPplVjpStage` | Stage entry/exit, node/edge/guard evaluation, `$switch_group` RCU swaps, `++>>`/`>>++` fork-join, `$ppl` VJP | Stage-level bottleneck tracing, dynamic batch shaping, switchable topology auditing, hybrid ML+DL stage inspection (see [`std-flowchart-library.md`](std-flowchart-library.md)) |
| **Routines, Threads & Time-Async (`$routine`, `$tc`, `$async_shadow_ring`)** | `AsyncRuntimeHookPoint`: `OnRoutineSpawn`, `OnYield`, `OnResume`, `OnTcAdvance`, `OnEbrReclaim`, `OnIrqDispatch` | Routine spawn/yield/resume, `$tc` advancement, `got_epoch++` EBR, hardware IRQ | Lock-free `$tc` timeline tracing, `DNI`/`FF` window auditing, async backpressure |

```vetra
$enum: FnHookKind          : u8 { PreCall = 0, PostCall = 1, AroundCall = 2, OnReturn = 3, OnRaise = 4 }
$enum: ControlFlowHookKind : u8 { PreIter = 0, PostIter = 1, OnBreak = 2, OnContinue = 3, OnBranchSelect = 4, OnMatchArm = 5 }
$enum: DataSlabHookKind    : u8 { OnRead = 0, OnWrite = 1, OnMutate = 2, OnMove = 3, OnDrop = 4, OnPageMigrate = 5, OnQuantDequant = 6 }
$enum: ObjectStateHookKind : u8 { OnInit = 0, OnDestroy = 1, PreTransition = 2, PostTransition = 3, OnGuardEval = 4, OnStateFault = 5 }
$enum: PipelineHookKind    : u8 { PreStage = 0, PostStage = 1, OnEdgeTransfer = 2, OnPipelineFlush = 3 }
$enum: FlowchartHookKind   : u8 { OnNodePre = 0, OnNodePost = 1, OnNodeError = 2, OnEdgeTransfer = 3, OnGuardEval = 4, OnSwitchVariant = 5, OnForkScatter = 6, OnJoinGather = 7, OnPplVjpStage = 8 }
$enum: AsyncRuntimeHookKind: u8 { OnRoutineSpawn = 0, OnYield = 1, OnResume = 2, OnTcAdvance = 3, OnEbrReclaim = 4, OnIrqDispatch = 5 }

$struct: FnHookPoint            { FnHookKind kind; }
$struct: ControlFlowHookPoint   { ControlFlowHookKind kind; }
$struct: DataSlabHookPoint      { DataSlabHookKind kind; }
$struct: ObjectStateHookPoint   { ObjectStateHookKind kind; }
$struct: PipelineHookPoint      { PipelineHookKind kind; }
$struct: FlowchartHookPoint     { FlowchartHookKind kind; }
$struct: AsyncRuntimeHookPoint  { AsyncRuntimeHookKind kind; }

$fn:"register_fn_hook"(str fn_symbol, FnHookPoint point, Fn[Option[Any](&HookContext, Any)] hook, HookPriority prio) -> Result[RemovableHandle, HooksError];
$fn:"register_fn_around_hook"(str fn_symbol, Fn[Any(&HookContext, Fn[Any(Any)], Any)] hook, HookPriority prio) -> Result[RemovableHandle, HooksError];   # hook receives `proceed`; calling it 0 times skips the target, >1 times retries
$fn:"register_loop_hook"(str loop_label, ControlFlowHookPoint point, Fn[bool(&HookContext, u64)] hook) -> Result[RemovableHandle, HooksError];   # returning false from PostIter breaks the loop (watchdog)
$fn:"register_slab_watch_hook"(u64 slab_or_var_id, DataSlabHookPoint point, Fn[void(&HookContext, &Any)] hook) -> Result[RemovableHandle, HooksError];
$fn:"register_stmac_hook"(str stmac_name, ObjectStateHookPoint point, Fn[void(&HookContext, str, str)] hook) -> Result[RemovableHandle, HooksError];
$fn:"register_pipeline_hook"(str pipeline_name, PipelineHookPoint point, Fn[Option[Any](&HookContext, str, Any)] hook) -> Result[RemovableHandle, HooksError];
$fn:"register_flowchart_hook"(str flowchart_name, FlowchartHookPoint point, Fn[Option[Any](&HookContext, str, Any)] hook) -> Result[RemovableHandle, HooksError];
$fn:"register_async_tc_hook"(AsyncRuntimeHookPoint point, Fn[void(&HookContext, u64)] hook) -> Result[RemovableHandle, HooksError];
```

## 4.1 Segment semantics and constraints

| Hook point | Execution class | May mutate? | Constraint |
| :--- | :-: | :-: | :--- |
| `FnHookKind::PreCall` | COMPUTE (or ASYNC ring) | args (replace tuple) | runs before borrow of arguments is released to the callee; cannot change arity (`ERR_HOOK_SIGNATURE_MISMATCH`) |
| `FnHookKind::AroundCall` | COMPUTE | result, may skip | exactly one `AroundCall` hook per function per priority tier; nested around-hooks compose outermost-first |
| `FnHookKind::OnRaise` | COMPUTE | may convert `Err` to `Ok` only if the function returns `Result[T, E]` and the hook returns `Some(Ok(v))` | panics are observable but not suppressible here (use `$recover`) |
| `ControlFlowHookKind::*` | COMPUTE | loop control only (`false` = break) | probes cost one predicted branch per iteration when armed; restricted to loops with a `$label` or a compiler-assigned id |
| `DataSlabHookKind::OnRead/OnWrite` | COMPUTE (watch) | no | implemented by page-protection (`vmem_protect` write/read trap) for slabs `>= 1 page`, by instrumentation for smaller values; trap cost ~1-2 us |
| `DataSlabHookKind::OnPageMigrate` | ASYNC ring | no | delivered after the DMA/migration completes; carries `(from_tier, to_tier, bytes)` |
| `ObjectStateHookKind::PreTransition` | COMPUTE | may veto (`Some(false)` payload) | veto turns the transition into `$state_*_fault` per the state-machine conventions |
| `PipelineHookKind::PreStage` | COMPUTE | stage input | must be `dni_safe` inside DNI windows |
| `AsyncRuntimeHookKind::OnYield/OnResume` | ASYNC ring only | no | a synchronous hook here would re-enter the scheduler; rejected (`ERR_HOOK_MODE_NOT_ALLOWED`) |
| `AsyncRuntimeHookKind::OnIrqDispatch` | SYNC-GATE-adjacent (`isr_safe` required) | no | must satisfy the top-half rules of [`std-interrupts-library.md`](../systems/std-interrupts-library.md) |

---

# 5. COMPILER, TRANSLATIONAL, DEBUG, PROFILER & I/O ENGINE HOOKS (`$std::hooks::engines`)

```vetra
$enum: CompilerPassKind : u8 { OnAstParse = 0, OnSsaLower = 1, OnOptPass = 2, OnJitEmit = 3, OnLink = 4, OnCodegen = 5 }
$enum: PolyglotStageKind: u8 { OnForeignMarshal = 0, OnStoreLoad = 1, OnCrossLangCall = 2 }
$enum: DebugProfilerKind: u8 { OnBreakpoint = 0, OnTraceSpan = 1, OnFlopSample = 2, OnWatchpoint = 3, OnSignal = 4 }
$enum: IoNetDbKind      : u8 { PreSerialize = 0, PostDeserialize = 1, PreQuery = 2, PostQuery = 3, PreHttpRequest = 4, PostHttpResponse = 5, PreFileOp = 6, PostFileOp = 7 }

$struct: CompilerPassHookPoint { CompilerPassKind phase; }
$struct: PolyglotHookPoint     { PolyglotStageKind stage; }
$struct: DebugProfilerHookPoint{ DebugProfilerKind event; }
$struct: IoNetDbHookPoint      { IoNetDbKind op; }

$fn:"register_compiler_pass_hook"(CompilerPassHookPoint point, Fn[void(&HookContext, &Any)] hook) -> Result[RemovableHandle, HooksError];
$fn:"register_polyglot_hook"(PolyglotHookPoint point, Fn[Option[Any](&HookContext, str, Any)] hook) -> Result[RemovableHandle, HooksError];
$fn:"register_debug_profiler_hook"(DebugProfilerHookPoint point, Fn[void(&HookContext, &Any)] hook) -> Result[RemovableHandle, HooksError];
$fn:"register_io_net_db_hook"(IoNetDbHookPoint point, Fn[Option[Any](&HookContext, Any)] hook) -> Result[RemovableHandle, HooksError];
```

- Compiler-pass hooks are **compile-time** (they run inside `vetrac` plugins) and observe-only; they receive an immutable AST/SSA/VIR view, never a mutable one. Mutating passes are `$template`/`$build` constructs in the generics library.
- Polyglot hooks wrap the marshal/unmarshal boundary of the translational engine (`std::exception` -> `Result` conversion is **not** hookable: it is the fixed error converter).
- `IoNetDbHookKind::PreHttpRequest`/`PostHttpResponse` may replace headers/body; `PreQuery` may rewrite parameters but never the SQL text (injection safety; the prepared statement text is sealed at prepare time).

---

# 6. SYSTEM & LIFECYCLE HOOKS (`$std::hooks::lifecycle`)

Vetra is a compiled, hyper-async language, so the global-interception facilities of other runtimes are mapped to a small set of typed registrations here instead of monkey-patching.

## 6.1 Audit hooks (Python `sys.audit`/`sys.addaudithook`, PEP 578; Java `SecurityManager`-era `checkPermission`; Linux `audit`)

```vetra
$struct: AuditEvent { str name; u64 tc_coord; u64 thread_id; $arr[Any] args; }    # e.g. "open", "socket.connect", "vmem.protect", "import", "exec", "ffi.dlopen"

$fn:"audit"(str event, $arr[Any] args) -> void;                                              # raise an audit event (COMPUTE; no hooks armed = one branch)
$fn:"register_audit_hook"(Fn[Result[void, HooksError](&AuditEvent)] hook, HookPriority prio <- HookPriority { level: 1000 }) -> RemovableHandle;
```

An audit hook may veto an operation by returning `Err(HooksError::ERR_HOOK_AUDIT_DENIED)`; the library operation then fails with that error. **Audit hooks cannot be removed once installed when the process starts with a sealed audit registry** (matches CPython: audit hooks are for tamper-resistant tracing); a sealed registry returns `ERR_HOOK_REGISTRY_SEALED` for `remove()`.

> **PENDING CONVENTION (R2-C6-03)**: the switch that seals the audit registry (written `--seal-audit` runtime flag / `$sealed_audit` manifest key) is not defined in the conventions. C: n/a (`auditd` rules are kernel-side); C++: n/a; Java: `Policy.setPolicy` + `-Djava.security.manager`; Python: audit hooks are append-only by construction (`PySys_AddAuditHook`, cannot be removed); Rust: n/a. Proposed Vetra form: runtime flag `--seal-audit` and `[runtime] seal_audit = true` in the package manifest. Standard std events (names stable and documented in each library): `fs.open`, `fs.remove`, `net.connect`, `net.bind`, `vmem.protect`, `vmem.pin`, `process.spawn`, `ffi.dlopen`, `import`, `exec`.

## 6.2 Exit hooks (C `atexit`/`at_quick_exit`, Python `atexit`, Java `Runtime.addShutdownHook`)

```vetra
$struct: ExitHook { u64 id; str name; u64 deadline_ms; }
$fn:"register_exit_hook"(str name, Fn[$handle[$void]()] hook, u64 deadline_ms <- 2000) -> RemovableHandle;   # runs LIFO at orderly shutdown
```

Exit hooks run in reverse registration order after `$main` returns/`exit` is requested and **before** static `$drop`s; each is awaited (ASYNC) up to `deadline_ms`, after which the runtime logs `WARN_HOOK_EXIT_TIMEOUT` and continues. They do **not** run on `abort`, double panic, `_exit`, or a fatal signal (same contract as C `atexit`). For function-scope cleanup prefer `$defer` (conventions); `register_exit_hook` is for process-global flushes (log buffers, `$vmem` checkpoint, telemetry). C `atexit` maps here via `c_atexit` ([`std-clib-library.md`](std-clib-library.md)).

**Layer 0 primitive (built in `compl`):** the prelude has `at_exit(hook) -> bool` (a plain function without parameters and result) and `process_exit(code)`. Hooks run once, the last registered first, when the entry function returns or `process_exit` is called, and not after `panic`, a trap, a signal or `$sys_exit`; a forked child runs only the hooks it registers itself. `register_exit_hook`, its handle and its deadline are library work on top of it; none of that is built. Use and limits: [compiler and kernels audit](../../audit/compiler-and-kernels.md).

## 6.3 Trace/monitoring hooks (Python `sys.monitoring` 3.12+, `sys.settrace`/`setprofile`, JVMTI)

```vetra
$enum: TraceEventKind : u16 {
    FnStart = 0, FnReturn = 1, FnYield = 2, Call = 3, Line = 4, Branch = 5, Jump = 6,
    Raise = 7, Reraise = 8, ExceptionHandled = 9, StopIteration = 10, Unwind = 11
}   # mirrors sys.monitoring PY_START, PY_RETURN, PY_YIELD, CALL, LINE, BRANCH, JUMP, RAISE, RERAISE, EXCEPTION_HANDLED, STOP_ITERATION, PY_UNWIND

$fn:"register_trace_hook"(u8 tool_id, TraceEventKind events, Fn[void(&HookContext, &Any)] hook) -> Result[RemovableHandle, HooksError];   # tool ids 0-5 like sys.monitoring; events is a bit set
```

Event mapping onto Vetra probes: `Call`/`FnReturn` -> `FnHookKind::PreCall`/`PostCall`; `Line` requires debug info (`$debug`); `Branch`/`Jump` -> `ControlFlowHookKind`; `Raise` -> `OnRaise`; `Unwind` -> phase-2 unwinding landing pads. Events are **per tool id** and may be enabled per function (`set_local_events`) so a profiler pays only for instrumented code; this is the model JVMTI `SetEventNotificationMode` also uses.

## 6.4 Import / module-load hooks (Python `sys.meta_path`/import hooks, Java `ClassFileTransformer`/`ServiceLoader`)

```vetra
$enum: ImportHookKind : u8 { PreResolve = 0, PostResolve = 1, PreLoad = 2, PostLoad = 3 }
$struct: ImportHookPoint { ImportHookKind kind; }
$fn:"register_import_hook"(ImportHookPoint point, Fn[Result[void, HooksError](&HookContext, str)] hook) -> Result[RemovableHandle, HooksError];   # arg = canonical package path
```

Import hooks are observe/veto only; they cannot substitute module source (Vetra links verified, content-addressed packages; the supply-chain checks live in the package manager, see [`modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md)). Python's `meta_path` finders and Java's bytecode transformers are **N-A** by design.

## 6.5 GC / `$vmem` event hooks (Python `gc.callbacks`, Java `GarbageCollectorMXBean` notifications, Rust allocator stats)

```vetra
$enum: VmemEventKind : u8 { CompactStart = 0, CompactEnd = 1, TierMigrate = 2, TierSpill = 3, OomImminent = 4, CheckpointStart = 5, CheckpointEnd = 6 }
$struct: VmemEvent { VmemEventKind kind; u64 bytes; u8 from_tier; u8 to_tier; u64 duration_ns; }
$fn:"register_vmem_event_hook"(VmemEventKind kind, Fn[void(&HookContext, &VmemEvent)] hook) -> RemovableHandle;   # always ASYNC ring; never blocks the allocator
```

`OomImminent` fires when a tier drops below its low-watermark and is the supported trigger for cache eviction (`WeakPtr`-based caches): the hook must free memory without allocating from the exhausted tier. Vetra has no tracing GC, so there is no `gc.collect` hook; `CompactStart/End` correspond to `vmem_compact_*` background compaction.

## 6.6 Allocator, panic, logging and signal hooks

```vetra
$enum: AllocHookKind : u8 { OnAlloc = 0, OnFree = 1, OnRealloc = 2 }
$struct: AllocHookPoint { AllocHookKind kind; }
$fn:"register_alloc_hook"(AllocHookPoint point, Fn[void(&HookContext, u64, u64)] hook) -> RemovableHandle;      # (address-token, size); isr_safe forbidden; sampling only (default 1 in 4096)
$fn:"register_log_record_hook"(Fn[Option[LogRecord](&LogRecord)] hook) -> RemovableHandle;                       # logging.Filter/Rust tracing Layer analogue; Some(r) rewrites, None keeps
```

- **Panic hooks**: `set_panic_hook`/`take_panic_hook` are **defined** in [`std-errors-library.md`](std-errors-library.md) (error document Section 2.4: runs before unwinding, no allocation from exhausted tiers, a panic inside a hook is a double panic and aborts). `$std::hooks` does not add a second API; it only forwards `HookContext` metadata to a registered panic observer (`register_panic_observer`) that runs **after** the panic hook, cannot allocate, and is `isr_safe`-style restricted.
- **Uncaught error hooks**: Python `sys.excepthook`/`threading.excepthook`/`sys.unraisablehook`, Java `Thread.setDefaultUncaughtExceptionHandler`: map to the supervisor strategies of the error document (Section 6.4) and `$tc.dead_letter_ch`; no extra hook type.
- **Signals / interrupts**: C `signal`, `sigaction`, Python `signal.signal` are covered by [`std-interrupts-library.md`](../systems/std-interrupts-library.md) and `c_raise` in the clib; hooks do not duplicate them.
- **Not provided**: `LD_PRELOAD`/`dlsym(RTLD_NEXT)` symbol interposition and `__malloc_hook` (removed from glibc 2.34) -- Vetra's static linking model replaces them with probe sites and `$std::mem` allocator stacking; Python `sys.setprofile` thread hooks and `threading.settrace` -> `register_trace_hook`.

---

# 7. HOOK LIFECYCLE STATE MACHINE (`$stmac`), EXPORT DECLARATIONS & WORKED EXAMPLES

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
    $transition: ($from <- &$state_hook_faulted, $to <- &$state_hook_suspended, $guard <- (quarantine_threshold_reached == true)) {
        $current_state <- &$state_hook_suspended;
    }
    $transition: ($from <- &$state_hook_faulted, $to <- &$state_hook_armed, $guard <- (error_policy_isolate == true && faults_below_threshold == true)) {
        $current_state <- &$state_hook_armed;
    }
    $transition: ($from <- &$state_hook_faulted, $to <- &$state_hook_detached, $guard <- (remove_called == true)) {
        $current_state <- &$state_hook_detached;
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
    HookPriority, HookMode, HookModeKind, HookContext, HookTargetKind, HookFn, HookInfo, HookDispatchPolicy, HookErrorPolicy,
    RemovableHandle, HookGuard, HookChain, HookRegistry,
    SavedTensorsHooksGuard, GradBucket, PowerSGDState, MultiGradMode, TrainingEventKind,
    register_forward_pre_hook, register_forward_hook,
    register_full_backward_pre_hook, register_full_backward_hook,
    register_tensor_grad_hook, register_node_hook, register_node_prehook, register_multi_grad_hook, register_post_accumulate_grad_hook,
    register_state_dict_pre_hook, register_state_dict_post_hook,
    register_load_state_dict_pre_hook, register_load_state_dict_post_hook,
    register_step_pre_hook, register_step_post_hook, register_ddp_comm_hook, register_training_callback,
    FnHookKind, ControlFlowHookKind, DataSlabHookKind, ObjectStateHookKind, PipelineHookKind, FlowchartHookKind, AsyncRuntimeHookKind,
    FnHookPoint, ControlFlowHookPoint, DataSlabHookPoint, ObjectStateHookPoint,
    PipelineHookPoint, FlowchartHookPoint, AsyncRuntimeHookPoint,
    register_fn_hook, register_fn_around_hook, register_loop_hook, register_slab_watch_hook,
    register_stmac_hook, register_pipeline_hook, register_flowchart_hook, register_async_tc_hook,
    CompilerPassKind, PolyglotStageKind, DebugProfilerKind, IoNetDbKind,
    CompilerPassHookPoint, PolyglotHookPoint, DebugProfilerHookPoint, IoNetDbHookPoint,
    register_compiler_pass_hook, register_polyglot_hook,
    register_debug_profiler_hook, register_io_net_db_hook,
    AuditEvent, audit, register_audit_hook, ExitHook, register_exit_hook,
    TraceEventKind, register_trace_hook, ImportHookKind, ImportHookPoint, register_import_hook,
    VmemEventKind, VmemEvent, register_vmem_event_hook, AllocHookKind, AllocHookPoint, register_alloc_hook, register_log_record_hook,
    HooksError, HookRegistrationError, HookSignatureMismatchError, HookCycleError, HookDetachedHandleError,
    $state_hook_registered, $state_hook_armed, $state_hook_executing,
    $state_hook_suspended, $state_hook_detached, $state_hook_faulted,
    HookLifecycleStateMachine
};
```

## 7.1 Worked Examples (PyTorch Activation Probe, `SavedTensorsHooksGuard` + Code-Segment Watchpoints)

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
st_guard.exit()?;

# 3. Extrapolated code-segment hooks: watch a $vmem slab migration & $stmac transition
$var: RemovableHandle h_slab <- register_slab_watch_hook(101u, DataSlabHookPoint { kind: DataSlabHookKind::OnPageMigrate }, ($ref ctx, $ref info) => {
    # Audit async $tc migration across tiers
})?;
$var: RemovableHandle h_fsm <- register_stmac_hook("AutogradEngineStateMachine", ObjectStateHookPoint { kind: ObjectStateHookKind::PostTransition }, ($ref ctx, str from_s, str to_s) => {
    # Stream state transitions to profiler
})?;
guard.track(h_slab);
guard.track(h_fsm);
```

## 7.2 Example: latency watchdog with `AroundCall`, quarantine policy and async metrics

```vetra
at $env:$path::$default <- "std.hooks" get { "register_fn_around_hook", "HookPriority", "HookGuard", "HooksError", "register_vmem_event_hook", "VmemEventKind" }

$var: $atomic[u64] g_slow_calls <- $atomic[u64]::new(0u);

$fn:"install_latency_watchdog"(&mut HookGuard guard, u64 budget_ns) -> Result[void, HooksError] {
    $var: RemovableHandle h <- register_fn_around_hook("net::resolve", ($ref ctx, proceed, args) => {
        $var: u64 t0 <- now_monotonic_ns();
        $var: Any out <- proceed(args);                       # call the real function exactly once
        if (now_monotonic_ns() - t0 > budget_ns) { g_slow_calls.fetch_add(1u, MemoryOrder::Relaxed); }
        $ret out;                                              # unchanged result: observer semantics
    }, HookPriority { level: 100 })?;
    guard.track(h);
    $ret Ok(());
}

$fn:"install_pressure_relief"(&mut HookGuard guard, &mut LruCache cache) -> Result[void, HooksError] {
    # OomImminent is delivered through the async shadow ring, so the hook may run slower than the allocator
    $var: RemovableHandle h <- register_vmem_event_hook(VmemEventKind::OomImminent, ($ref ctx, $ref ev) => {
        cache.evict_fraction(0.5);                             # frees memory; allocates nothing
    });
    guard.track(h);
    $ret Ok(());
}
```

## 7.3 Example: audit hook denying outbound sockets in a sandboxed plugin

```vetra
at $env:$path::$default <- "std.hooks" get { "register_audit_hook", "AuditEvent", "HooksError" }

$fn:"deny_network_in_plugin"() -> RemovableHandle {
    $ret register_audit_hook(($ref ev) => {
        if (ev.name == "net.connect" || ev.name == "net.bind") {
            $ret Err(HooksError::ERR_HOOK_AUDIT_DENIED);       # the std::net call fails with this error
        }
        $ret Ok(());
    });
}
```

---

# 8. EXTENDED API REFERENCE: REENTRANCY, ERRORS, THREAD-SAFETY & PARITY (`$std::hooks`)

## 8.1 Reentrancy, Self-Removal & Fast-Path Guarantees

- **Zero-cost disabled fast path**: when `HookChain.fastpath_bypass == true` (`active_count == 0`), the call site executes a single statically-predicted branch (`< 1 ns`, zero heap allocation, zero `HookContext` construction).
- **Safe mutation during dispatch**: `HookChain` iteration snapshots the active hook list under Epoch-Based Reclamation (`got_epoch`); a hook may call `handle.remove()`, `handle.suspend()`, or register new hooks during `dispatch_sync` without invalidating the active traversal (newly registered hooks take effect on the next invocation).
- **Reentrancy / Cycle guard**: if a hook triggers the same `(target_id, hook_point)` recursively beyond `MAX_HOOK_REENTRANCY` (default `16`), `HookRegistry` aborts the cycle with `ERR_HOOK_CYCLE_DETECTED` (`HookCycleError`). Hooks that legitimately call hooked functions should use `HookContext.reentrancy` to bail out at depth 1, or register with `HookMode.kind == OneShot`.
- **Idempotent `RemovableHandle.remove()`**: first call returns `true` and transitions the handle to `$state_hook_detached`; subsequent calls return `false` without error. If `auto_detach_on_drop == true`, `$drop` calls `remove()` automatically.
- **Ordering guarantee**: a hook registered before another with equal `HookPriority` always runs first (`registration_seq`); `prepend <- true` assigns a `registration_seq` smaller than every existing hook of the same priority tier.
- **Panics inside hooks**: a panicking `Sync` hook is caught at the dispatch boundary and handled by `HookErrorPolicy` (`PropagateFirst` re-raises it as `HooksError::ERR_HOOK_CALLBACK_PANICKED`); a panic in an `isr_safe` hook aborts (double-panic rule).
- **Hooks never see torn state**: payload references passed to hooks are borrows valid only for the call; storing them past return is rejected by the borrow checker (`'static` is required for captured state of async hooks).
- **Complexity**: `register` `O(k)` for a chain of `k` hooks (sorted insert) plus one patch of the probe site on the 0->1 transition; `dispatch_sync` `O(k)`; `remove` `O(1)` amortised (tombstone + EBR reclaim); `snapshot` `O(k)`.
- **Memory**: one `HookInfo` + closure environment per hook (heap, `$tier2_dram`); an armed probe site adds one stub of ~64 B of code; shadow rings are fixed-size (default 4096 descriptors of 64 B per registry, `$tier0_cache`-resident head/tail).

## 8.2 Error enum `HooksError` (`E14460..E14479`)

> **Registry note (was R2-C6-01)**: band `E14460..E14479` (`HooksError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E14460..E14479")
$enum: HooksError : u16 {
    ERR_HOOK_REGISTRATION_FAILED   = 14460,   # unknown target_id or immutable/sealed target
    ERR_HOOK_SIGNATURE_MISMATCH    = 14461,   # callback arity or payload type mismatch
    ERR_HOOK_CYCLE_DETECTED        = 14462,   # recursive hook reentrancy exceeded MAX_HOOK_REENTRANCY (16)
    ERR_HOOK_DETACHED_HANDLE       = 14463,   # suspend()/resume() on an already removed handle
    ERR_HOOK_MUTATION_FORBIDDEN    = 14464,   # hook attempted payload mutation with allow_mutate == false (or AsyncShadowRing)
    ERR_HOOK_DNI_UNSAFE            = 14465,   # non-dni_safe hook invoked inside an unlocked DNI compute window
    ERR_HOOK_SHADOW_RING_FULL      = 14466,   # AsyncShadowRing overflowed during non-blocking async dispatch
    ERR_HOOK_SAVED_TENSORS_UNBALANCED = 14467,   # SavedTensorsHooksGuard.exit() without matching enter()
    ERR_HOOK_MODE_NOT_ALLOWED      = 14468,   # mode/class combination forbidden at this hook point (e.g. sync hook on OnYield)
    ERR_HOOK_AUDIT_DENIED          = 14469,   # an audit hook vetoed the operation
    ERR_HOOK_REGISTRY_SEALED       = 14470,   # remove() on a sealed audit registry
    ERR_HOOK_CALLBACK_PANICKED     = 14471,   # a Sync hook panicked and was caught at the dispatch boundary
    ERR_HOOK_SAVED_TENSORS_DISABLED = 14472,  # pack hook attempted while saved-tensor hooks are disabled
    ERR_HOOK_POINT_UNAVAILABLE     = 14473,   # symbol has no probe site (release build without @hookable)
    ERR_HOOK_FAULT_QUARANTINED     = 14474,   # hook auto-suspended after max_faults consecutive faults
    ERR_HOOK_PATCH_FAILED          = 14475    # probe-site patching failed (W^X policy / cross-modify fence timeout)
}
```

| Legacy ordinal | Variant | Struct / Condition |
| :--- | :--- | :--- |
| `ERR_HOOK_001` | `ERR_HOOK_REGISTRATION_FAILED` | `HookRegistrationError`: unknown `target_id` or immutable/sealed target |
| `ERR_HOOK_002` | `ERR_HOOK_SIGNATURE_MISMATCH` | `HookSignatureMismatchError`: callback arity or payload type mismatch |
| `ERR_HOOK_003` | `ERR_HOOK_CYCLE_DETECTED` | `HookCycleError`: recursive hook reentrancy exceeded depth limit (16) |
| `ERR_HOOK_004` | `ERR_HOOK_DETACHED_HANDLE` | `HookDetachedHandleError`: `suspend()`/`resume()` called on an already removed handle |
| `ERR_HOOK_005` | `ERR_HOOK_MUTATION_FORBIDDEN` | Hook attempted payload mutation with `HookMode.allow_mutate == false` |
| `ERR_HOOK_006` | `ERR_HOOK_DNI_UNSAFE` | Non-`dni_safe` hook invoked inside an unlocked DNI compute window |
| `ERR_HOOK_007` | `ERR_HOOK_SHADOW_RING_FULL` | `AsyncShadowRing` overflowed during non-blocking async hook dispatch |
| `ERR_HOOK_008` | `ERR_HOOK_SAVED_TENSORS_UNBALANCED` | `SavedTensorsHooksGuard.exit()` called without matching `enter()` |
| (new) | `ERR_HOOK_MODE_NOT_ALLOWED` ... `ERR_HOOK_PATCH_FAILED` | see enum comments |

Slots `E14476..E14479` are reserved. The four payload structs of Section 7 (`HookRegistrationError` ...) are the `Err` payloads carried in `HooksError`'s context chain; the `ERR_HOOK_NNN` ordinals are names only (error document Section 8.9). Warnings (not errors): `WARN_HOOK_LEGACY` (deprecated `register_backward_hook`), `WARN_HOOK_EXIT_TIMEOUT`.

## 8.3 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `HookRegistry` and `HookChain` are `Send + Sync`. `dispatch_sync` is wait-free on read-mostly paths via RCU/EBR; `register` and `remove` serialize on a per-chain spinlock/mutex (no `$await` inside, per Section 1.1). `AsyncShadowRing` dispatches (`dispatch_async_ring`) copy fixed-size event descriptors into a lock-free ring buffer drained by `$tc` background workers; delivery order is FIFO per ring, no ordering across rings.
- **Ownership**: `HookGuard` owns its tracked `RemovableHandle`s and detaches all of them in reverse registration order on `$drop` (panic-safe).
- **Platform**: probe patching uses `mprotect`/`vmem_protect` toggling (x86-64, AArch64) or a pre-reserved RWX-free trampoline page when W^X is enforced (macOS hardened runtime, OpenBSD); AArch64 requires `ic ivau` + `dsb ish` + `isb` after patching; x86-64 requires the `int3` handshake of Section 2.3. GPU kernels: hooks run on the **host** at launch/completion boundaries only (`OnTraceSpan`, `PreStage`/`PostStage`); device-side hooks are N-A.

| Feature | C++ | Python / PyTorch | Rust | Java | Vetra (`$std::hooks`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Module forward/backward hooks | LibTorch `register_*_hook` | `nn.Module.register_*_hook` | `burn` / custom traits | -- | `register_forward_*` / `register_full_backward_*` |
| Autograd node/multi-grad hooks | LibTorch `Node::add_post_hook` | `Node.register_hook`, `register_multi_grad_hook` | -- | -- | `register_node_hook`, `register_multi_grad_hook` |
| Saved tensor offload | `SavedVariableHooks` | `saved_tensors_hooks`, `save_on_cpu` | -- | -- | `SavedTensorsHooksGuard` (`$vmem` / FP8) |
| Training callbacks | -- | Keras `Callback`, Lightning, HF `TrainerCallback` | `burn::train::LearnerCallback` | DL4J `TrainingListener` | `register_training_callback` |
| Comm hooks | NCCL via Torch | `register_comm_hook` | -- | -- | `register_ddp_comm_hook` |
| RAII scope hook guard | RAII handle | `with` context | `Drop` guard | `AutoCloseable` | `HookGuard` / `RemovableHandle` |
| Universal code-segment hooks | `-finstrument-functions`, uprobes | `sys.settrace` / `sys.monitoring` | `tracing` spans, uprobes | JVMTI / ByteBuddy / `java.lang.instrument` | `FnHookPoint`, `ControlFlowHookPoint`, `DataSlabHookPoint` |
| Audit | Linux `auditd` | `sys.addaudithook` | -- | `SecurityManager` (removed 24) | `register_audit_hook` |
| Exit hooks | `atexit`, `at_quick_exit` | `atexit.register` | `ctor`/`libc::atexit` | `Runtime.addShutdownHook` | `register_exit_hook` |
| Import hooks | `dlopen` interposition | `sys.meta_path` | -- | `ClassFileTransformer` | `register_import_hook` (observe/veto only) |
| GC / memory events | `malloc_stats`, `mallinfo2` | `gc.callbacks` | `GlobalAlloc` wrappers | `GarbageCollectorMXBean` | `register_vmem_event_hook`, `register_alloc_hook` |
| Log filtering | -- | `logging.Filter` | `tracing_subscriber::Layer` | `java.util.logging.Filter` | `register_log_record_hook` |
| Not provided | `LD_PRELOAD` symbol interposition, `__malloc_hook` | monkey-patching functions, `meta_path` source substitution | -- | bytecode rewriting | N-A (static linking + probe sites) |

## 8.4 Migration: other ecosystems -> `$std::hooks`

| Source idiom | Vetra equivalent |
| :--- | :--- |
| `handle = layer.register_forward_hook(fn)`; `handle.remove()` | `$var: RemovableHandle h <- register_forward_hook(layer, fn, false, false, false); h.remove();` |
| `with torch.autograd.graph.save_on_cpu(): ...` | `SavedTensorsHooksGuard::quant_tier2_offload("none")` + `enter()`/`exit()` (or `$defer`) |
| `sys.addaudithook(h)` | `register_audit_hook(h)` |
| `atexit.register(f)` | `register_exit_hook("name", f)` (or `$defer` in `$main`) |
| `sys.monitoring.register_callback(tool, event, f)` | `register_trace_hook(tool, event_mask, f)` |
| `gc.callbacks.append(f)` | `register_vmem_event_hook(VmemEventKind::CompactStart, f)` |
| Java `Runtime.getRuntime().addShutdownHook(t)` | `register_exit_hook` |
| Rust `std::panic::set_hook(Box::new(f))` | `set_panic_hook(f)` (errors library) |
| Rust `tracing_subscriber::Layer::on_event` | `register_log_record_hook` / `register_trace_hook` |
| C `atexit(f)` | `c_atexit(f)` (clib) -> `register_exit_hook` |

## 8.5 Test & Benchmark Guidance

- **Zero-overhead unarmed benchmark**: measure tight-loop `fn` / `Module.forward` throughput with 0 hooks armed vs `--no-hooks` baseline (must be within `< 1%` noise). Armed overhead budget: `<= 40 ns` per synchronous hook on the reference core, `<= 15 ns` per `AsyncShadowRing` enqueue.
- **Self-detaching & panic-unwind tests**: register a `OneShot` hook and a hook that calls `handle.remove()` mid-dispatch; verify `HookGuard` cleans up all handles when an inner call returns `Err(...)`.
- **Concurrency tests**: register/remove from 8 routines while another dispatches 10^7 events; no hook may run after `remove()` returns plus one EBR grace period, and none may run twice per event.
- **Probe patching tests** (bare metal / VM): arm and disarm 10^5 times under load; no torn instruction fetch (stress on both x86-64 and AArch64).

```vetra
$test: "oneshot_hook_detaches_after_first_call" {
    $var: HookRegistry reg <- HookRegistry::new("test");
    $var: $atomic[u64] hits <- $atomic[u64]::new(0u);
    $var: RemovableHandle h <- reg.register("t", "pre", (ctx, p) => { hits.fetch_add(1u, MemoryOrder::Relaxed); $ret None; },
        HookPriority { level: 0 }, HookMode { kind: HookModeKind::OneShot, prepend: false, allow_mutate: false, dni_safe: false, isr_safe: false, always_call: false }).unwrap();
    reg.dispatch_sync("t", "pre", &ctx_for("t"), 0).unwrap();
    reg.dispatch_sync("t", "pre", &ctx_for("t"), 0).unwrap();
    assert_eq(hits.load(MemoryOrder::Relaxed), 1u);
    assert_eq(h.is_active(), false);
}

$test: "async_hook_cannot_mutate" {
    $var: HookRegistry reg <- HookRegistry::new("test");
    $var: Result[RemovableHandle, HooksError] r <- reg.register("t", "p", (ctx, p) => { $ret Some(1); },
        HookPriority { level: 0 }, HookMode { kind: HookModeKind::AsyncShadowRing, prepend: false, allow_mutate: true, dni_safe: false, isr_safe: false, always_call: false });
    assert_eq(r.unwrap_err(), HooksError::ERR_HOOK_MUTATION_FORBIDDEN);
}

$bench: "dispatch_sync_three_observers"(iterations: 200, warmup: 20) {
    $var: HookRegistry reg <- HookRegistry::new("bench");
    for (i in 0..3) { reg.register("t", "p", (ctx, pl) => { $ret None; }, HookPriority { level: i }, HookMode::sync_observer()).unwrap(); }
    for (i in 0..100000) { black_box(reg.dispatch_sync("t", "p", &ctx_for("t"), i)); }
}
```
