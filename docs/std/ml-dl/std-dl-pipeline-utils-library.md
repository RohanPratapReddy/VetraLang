# VETRA NATIVE PIPELINE CONTAINERS & `ml-dl` SPECIAL UTILITY LIBRARY (`$pl` / `$ppl` / `$std::dl::pipeline_utils` / `pkg: std-dl-pipeline-utils`)

> Target file: [`pipeline.md`](file:///root/projects/Vetra/.dmp/.oth/nw/pipeline.md)
> Special Utility Source Root: [`sentinel/backend/src`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src)

- **Design Split (Vetra Native vs. `ml-dl` Special Utility Library)**:
  1. **Part I (Sections 0–2) — Extrapolation to Vetra's Native Pipeline Containers**: General pipeline abstractions — 4-stage `build -> generation -> check -> control` compilation, Kahn topological DAG synthesis from Mermaid graphs, 5-plane execution semantics (`model`, `data`, `train`, `inference`, `os`, plus `siggen`), verb-priority stage dispatch, 6-group tier security, hierarchical MoE routing, and live structural modification — are extrapolated directly onto **Vetra's first-class pipeline containers** (`$pl`, `$ppl` / `$parampipeline`, `$sig`, `$cl`, `$log`, `@pl`, `@ppl`, `@sig`) as defined in [`struct,classes-and-functions.md` §§20, 23, 25](file:///root/projects/Vetra/docs/conventions/struct,classes-and-functions.md) and [`std-dl-library.md` §2.9](file:///root/projects/Vetra/docs/std/ml-dl/std-dl-library.md).
  2. **Part II (Sections 3–7 & 9) — Special Utility Library in Vetra's Standard `ml-dl` Package (`$std::dl::pipeline_utils` / `$std::ml_dl::pipeline_utils`)**: Every concrete framework detail specific to [`sentinel/backend/src`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src) — including `AdvancedPipeline`, `SigGenPipeline`, `DataPipeline`, `InferencePipeline`, `OSPipeline`, `TrainPipeline`, `FlagRegistry` 64-bit word decoders, `nexus_ports` (`0x000A..0x4FFF`), `NexusVPUHost` / `BindingTable` / atomic `_Ownership` host migration, 6-file `save_pretrain`/`from_pretrain` bundles, `pipeline/models/moe/`, Rust VPU ISA `0x0F`/`0x14`/`0x20`–`0x3B` mirrors, and all subsystem pipeline modules — is housed cleanly inside this **special utility sub-library under Vetra's standard `ml-dl` package**, complete with bidirectional `SentinelPipelineContainerBridge` adapters that lift Sentinel pipelines into native `$pl`/`$ppl` containers and lower `$pl`/`$ppl` containers into Nexus-controlled utility graphs.
- **NOTE (Error Band)**: Uses `@error_band("E6130..E6199") $enum: DlPipelineError : uint16` (the free `E6130..E6199` slice inside Vetra's `E6000..E6499` DL band).

---

## TABLE OF CONTENTS

- **0.** Foundations: Native Pipeline Containers vs. `$std::dl::pipeline_utils`, Execution Classes, `$vmem` Ownership & `DlPipelineError` (`E6130..E6199`)
- **1.** Package Manifest (`$pkg: "std-dl-pipeline-utils"` under `ml-dl`) & Two-Layer Architecture Diagram
- **2.** Part I — Extrapolation to Vetra's Native Pipeline Containers (`$pl`, `$ppl`, `$sig`, `$cl`, `$log`, `@pl`, `@ppl`, `@sig`)
  - **2.1** Native `$pl` / `$ppl` Syntax: `SISE`/`SIME`/`MISE`/`MIME`, `$pipelining`, `$latch`, `|>`, `||>`, `$rob`, Multi-Scale Routines & `$ppl` Schedules
  - **2.2** Extrapolated 4-Stage Native Lifecycle (`$build -> $generation -> $check -> $control`) & `@pl` / `@ppl` / `@sig` Live Mutation
  - **2.3** Extrapolated 5-Plane Native Container Polymorphism, 6-Group Permission Guard, Native `$ppl` MoE Trees & Hybrid `ml::*` / `dl::*` Disjoint Lanes
- **3.** Part II — `$std::dl::pipeline_utils`: Core Sentinel Model Pipeline Engine (`pipeline/models/`) & `SentinelPipelineContainerBridge`
- **4.** Part II — `$std::dl::pipeline_utils::permissions` & `::moe` (Cross-Plane Tier Matrix & Sentinel 3-Level MoE Utilities)
- **5.** Part II — `$std::dl::pipeline_utils::planes` (`DataPipeline`, `InferencePipeline`, `OSPipeline`, `TrainPipeline`, `*SigGenPipeline` & `*NodeAdapter`)
- **6.** Part II — `$std::dl::pipeline_utils::vpu_rust` (Rust VPU `PipelineGraph`, `class_pipeline` `0x0F`/`0x14`, `pipeline_rt` `0x20`–`0x3B`)
- **7.** Part II — `$std::dl::pipeline_utils::subsystems` (Data/Streaming, Vision Encoder/Decoder, Kernel Wave Executor, OS WorkflowDAG/Parallel/P4, LossPipeline, DynamicPipelineManager & HRMPipelineBuilder)
- **8.** Formal Lifecycle State Machines (`$stmac` with `$struct: $state_*`) & End-to-End `$ppl` / `$pl` Execution Pipelines
- **9.** Exhaustive AST-Translated Vetra Module & Symbol Implementations Under `$std::dl::pipeline_utils` (149 `.py` + 7 `.rs` + 7 Config/Schema Files)
- **10.** Authoritative `$export` Block, End-to-End Worked Vetra Examples (Native Containers + `pipeline_utils` Bridge) & `$test:` / `$bench:` Suites

---

# 0. FOUNDATIONS: EXECUTION CLASSES, `$vmem` OWNERSHIP & `DlPipelineError` (`E6130..E6199`)

| Layer & API | Execution Class | `$vmem` / `$tc` / Bus Contract |
|---|---|---|
| Native `$pl` stage dispatch (`|>`, `||>`, `$latch`, `$rob`), `$ppl` `1f1b`/`zero_bubble` | `ASYNC` (`$async out <- pl.run(...)`) | Scheduled directly across `$worker_pool` & `$tc` over Ring-0 `__vetragot__` ($tier0_cache..$tier2_dram); `$ppl` coerces all non-`$p*` captures to `$static` (`PplStaticCoercionGuard`). |
| Native `@pl` / `@ppl` / `@sig` mutations (`.add`, `.chg`, `.rm`, `$overload`) & lifecycle (`start`/`pause`/`restart`/`hlt`) | `SYNC-GATE` (stage-boundary `__pipeline__` commit) | Atomically updates pipeline descriptor slot table between micro-batches without tearing active `$latch` or `$preg` gradients. |
| `SentinelPipelineContainerBridge::lift_to_ppl` / `lower_to_nexus` | `COMPUTE` | Compiles between Mermaid/`AdvancedPipeline` utility graphs and native Vetra `$pl`/`$ppl`/`$cl`/`$sig`/`$log` containers. |
| Utility `AdvancedPipeline::build`, `MermaidParser::parse_mermaid`, `permissions::can_access` | `COMPUTE` | Kahn topological sort over DAG nodes/edges; zero tensor or module allocation. |
| Utility `AdvancedPipeline::$fw`, `DataPipeline::$fw`, `InferencePipeline::$fw`, `OSPipeline::$fw`, `TrainPipeline::$fw` | `ASYNC` | Decodes 64-bit `FlagRegistry` buses & `intr_word` / `siggen_recv_ctl` gates; dispatches by domain `VERB_ORDER`; emits `intr_word_out` / `siggen_bus`. |
| Utility `NexusVPUHost::migrate_pipeline`, `AdvancedPipeline::save_pretrain` / `from_pretrain` | `SYNC-GATE` | Locks hosts in deterministic ID order, flips atomic `_Ownership` tuple, writes 6-file bundle (`weights.pt`, `decoder.json`, `config.json`, `vpu_state.json`, `flow.mermaid`, `manifest.json`) to `$tier5_storage`. |

```vetra
@error_band("E6130..E6199")
$enum: DlPipelineError : uint16 {
    ERR_PIP_MERMAID_SYNTAX       = 6130, # Invalid Mermaid flowchart syntax or unparsed edge label
    ERR_PIP_GRAPH_CYCLE          = 6131, # Kahn topological sort detected cycle in pipeline DAG
    ERR_PIP_NODE_UNRESOLVED      = 6132, # Node label missing from SUB_BLOCK_REGISTRY or plane catalog
    ERR_PIP_SHAPE_GATE_FAILED    = 6133, # Tensor shape/dtype/concat leg reconciliation failed in check stage
    ERR_PIP_BACKPROP_CHECK_FAIL  = 6134, # check() backprop probe detected severed gradient path in $preg
    ERR_PIP_FLAG_BIT_OVERLAP     = 6135, # FlagRegistry bit_alloc slice exceeds 64-bit word or collides
    ERR_PIP_FLAG_LOCKED          = 6136, # Mutation attempted on immutable locked FlagRegistry during inference
    ERR_PIP_BUS_CAPACITY         = 6137, # Words exceeded NEXUS_CONTROL_MAX (64) or LOW_PRIORITY_MAX (65536)
    ERR_PIP_UNTRUSTED_INTR       = 6138, # user_intr (0x00F2) attempted privileged control rejected by trust policy
    ERR_PIP_SIGGEN_FORBIDS_CTL   = 6139, # SigGenPipeline rejected control block (_SignalBlock or bind_bus)
    ERR_PIP_HOST_DUP_REGISTER    = 6140, # Pipeline already bound to another NexusVPUHost
    ERR_PIP_BINDING_FK_CONFLICT  = 6141, # BindingTable unique FK violated on bind(adv_id, sig_id)
    ERR_PIP_MIGRATION_ROLLBACK   = 6142, # Target pre-provision failed during migrate_pipeline; source preserved
    ERR_PIP_PRETRAIN_CORRUPT     = 6143, # 6-file save_pretrain bundle missing manifest/flow/weights
    ERR_PIP_ACCESS_DENIED        = 6144, # Cross-plane AccessDenied: group cannot reach or accept from caller
    ERR_PIP_BLOCKED_LABEL        = 6145, # Restricted Pipeline attempted CLI/API/RBAC blocked label
    ERR_PIP_MOE_ROUTER_INVALID   = 6146, # MoE router top-k / capacity / branch tree invariant violated
    ERR_PIP_MOE_SCHEMA_ERROR     = 6147, # YAML/Mermaid MoE schema specification invalid
    ERR_PIP_VERB_MISSING         = 6148, # Domain *NodeAdapter found no primary verb on resolved block
    ERR_PIP_VPU_HOST_MISSING     = 6149, # Compiled VPU shared library unavailable or failed port parity check
    ERR_PIP_VPU_STAGE_FAULT      = 6150, # VPU PipelineRuntime stage circuit open or invalid handle
    ERR_PIP_STREAM_STEP_FAIL     = 6151, # Streaming pipeline step failed schema or param validation
    ERR_PIP_NATIVE_LIFT_UNSAFE   = 6152, # Utility pipeline contains non-$static non-$p* state preventing $ppl lift
    ERR_PIP_NATIVE_STAGE_HAZARD  = 6153, # Native $pl/$ppl serial or superscalar stage hazard unresolvable by $rob
    ERR_PIP_RESERVED_MAX         = 6199  # Upper sentinel of E6130..E6199 pipeline band
}
```

| Code | Variant | Meaning |
|---|---|---|
| `E6130` | `ERR_PIP_MERMAID_SYNTAX` | Invalid Mermaid flowchart syntax or unparsed edge label |
| `E6131` | `ERR_PIP_GRAPH_CYCLE` | Kahn topological sort detected cycle in pipeline DAG |
| `E6132` | `ERR_PIP_NODE_UNRESOLVED` | Node label missing from SUB_BLOCK_REGISTRY or plane catalog |
| `E6133` | `ERR_PIP_SHAPE_GATE_FAILED` | Tensor shape/dtype/concat leg reconciliation failed in check stage |
| `E6134` | `ERR_PIP_BACKPROP_CHECK_FAIL` | check() backprop probe detected severed gradient path in $preg |
| `E6135` | `ERR_PIP_FLAG_BIT_OVERLAP` | FlagRegistry bit_alloc slice exceeds 64-bit word or collides |
| `E6136` | `ERR_PIP_FLAG_LOCKED` | Mutation attempted on immutable locked FlagRegistry during inference |
| `E6137` | `ERR_PIP_BUS_CAPACITY` | Words exceeded NEXUS_CONTROL_MAX (64) or LOW_PRIORITY_MAX (65536) |
| `E6138` | `ERR_PIP_UNTRUSTED_INTR` | user_intr (0x00F2) attempted privileged control rejected by trust policy |
| `E6139` | `ERR_PIP_SIGGEN_FORBIDS_CTL` | SigGenPipeline rejected control block (_SignalBlock or bind_bus) |
| `E6140` | `ERR_PIP_HOST_DUP_REGISTER` | Pipeline already bound to another NexusVPUHost |
| `E6141` | `ERR_PIP_BINDING_FK_CONFLICT` | BindingTable unique FK violated on bind(adv_id, sig_id) |
| `E6142` | `ERR_PIP_MIGRATION_ROLLBACK` | Target pre-provision failed during migrate_pipeline; source preserved |
| `E6143` | `ERR_PIP_PRETRAIN_CORRUPT` | 6-file save_pretrain bundle missing manifest/flow/weights |
| `E6144` | `ERR_PIP_ACCESS_DENIED` | Cross-plane AccessDenied: group cannot reach or accept from caller |
| `E6145` | `ERR_PIP_BLOCKED_LABEL` | Restricted Pipeline attempted CLI/API/RBAC blocked label |
| `E6146` | `ERR_PIP_MOE_ROUTER_INVALID` | MoE router top-k / capacity / branch tree invariant violated |
| `E6147` | `ERR_PIP_MOE_SCHEMA_ERROR` | YAML/Mermaid MoE schema specification invalid |
| `E6148` | `ERR_PIP_VERB_MISSING` | Domain *NodeAdapter found no primary verb on resolved block |
| `E6149` | `ERR_PIP_VPU_HOST_MISSING` | Compiled VPU shared library unavailable or failed port parity check |
| `E6150` | `ERR_PIP_VPU_STAGE_FAULT` | VPU PipelineRuntime stage circuit open or invalid handle |
| `E6151` | `ERR_PIP_STREAM_STEP_FAIL` | Streaming pipeline step failed schema or param validation |
| `E6152` | `ERR_PIP_NATIVE_LIFT_UNSAFE` | Utility pipeline contains non-$static non-$p* state preventing $ppl lift |
| `E6153` | `ERR_PIP_NATIVE_STAGE_HAZARD` | Native $pl/$ppl serial or superscalar stage hazard unresolvable by $rob |
| `E6199` | `ERR_PIP_RESERVED_MAX` | Upper sentinel of E6130..E6199 pipeline band |

---

# 1. PACKAGE MANIFEST (`$pkg: "std-dl-pipeline-utils"`) & ARCHITECTURE

```text
+----------------------------------------------------------------------------------------------------------+
|  Layer 1 — Vetra Language Native Pipeline Containers (Part I: First-Class Compiler / Runtime Constructs) |
|                                                                                                          |
|   $pl   ($threading: SISE|SIME|MISE|MIME; $pipelining: none|serial|parallel; $latch; ||>; $rob; $tc)      |
|   $ppl / $parampipeline  ($param/$pbuf/$preg/$pshard/$pslice/$parray + $static non-parametric coercion)  |
|   $sig  (Spectral / Control Signal Pipeline)   $cl (Branching Logic Rules)   $log (Combinational Gates)  |
|   @pl / @ppl / @sig  (.add / .chg / .rm / $overload; start / pause / restart / hlt / $async / await)     |
+----------------------------------------------------------------------------------------------------------+
                                            ^         |
              SentinelPipelineContainerBridge (lift_to_ppl / lower_to_nexus)
                                            |         v
+----------------------------------------------------------------------------------------------------------+
|  Layer 2 — $std::dl::pipeline_utils Special Utility Library inside ml-dl (Part II: Sentinel Specifics)   |
|                                                                                                          |
|   ::core       AdvancedPipeline, SigGenPipeline, MermaidParser, FlagRegistry, nexus_ports, NexusVPUHost  |
|   ::perms_moe  6-Group Tier Matrix (OS..NEUTRAL), Top/Micro/Nano MoE Hierarchy, NoisyTopK, TreeGovernor  |
|   ::planes     DataPipeline, InferencePipeline, OSPipeline, TrainPipeline, *NodeAdapter, *SigGenPipeline |
|   ::vpu_rust   Rust VPU PipelineGraph, ISA 0x0F (PIPELINEDEF..), 0x14 (IOBIND..HOTSWAP), pipeline_rt     |
|   ::subsystems Dataset/Tabular/Streaming, Vision FullPipeline/ObjectExtract, KernelWaves, WorkflowDAG    |
+----------------------------------------------------------------------------------------------------------+
```

```vetra
$pkg: {
    $name: "std-dl-pipeline-utils",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default", # Special utility library registered under standard ml-dl package suite
    $parent_package: "std-dl",

    $dependencies: {
        "std-dl":          "$default",
        "std-dl-training": "$default",
        "std-ml":          "$default",
        "std-flowchart":   "$default",
        "std-routines":    "$default",
        "std-concurrency": "$default"
    },

    $features: {
        "default":      ["native_pl_ppl_extrapolation", "sentinel_pipeline_utils", "moe_utils", "domain_twins", "vpu_rust_mirror"],
        "vpu_hardware": ["compiled_vpu_ports", "atomic_host_migration", "siggen_recv_gating", "superscalar_rob"]
    }
}

# Register both the native ml-dl pipeline helpers and the Sentinel special utility namespace:
at $env:$path::$default <- "std.dl" get .
at $env:$path::$default <- "std.dl.pipeline_utils" get .
at $env:$path::$default <- "std.ml_dl.pipeline_utils" get .
```

---

# 2. PART I — EXTRAPOLATION TO VETRA'S NATIVE PIPELINE CONTAINERS (`$pl`, `$ppl`, `$sig`, `$cl`, `$log`)

General pipeline concepts originated in Sentinel (`build -> generation -> check -> control`, Kahn DAG topology, 5 execution planes, verb dispatch, dynamic capture, signal buses, and hierarchical MoE fan-out/fan-in) map natively onto Vetra's built-in pipeline containers — requiring **zero external framework overhead** unless interoperating with Sentinel Nexus VPUs via `$std::dl::pipeline_utils`.

## 2.1 Concept Extrapolation Mapping Table (Sentinel Concept -> Vetra Native Construct)

| Sentinel Concept (`sentinel/backend/src/pipeline`) | Extrapolated Vetra Native Container Construct | Why Native Vetra Handles It Directly |
|---|---|---|
| `MermaidParser` + Kahn topological sort | Compile-time `$pl` / `$ppl` DAG stage graph | Vetra's `__pipeline__` Engine parses stage dependencies `|>` (serial) and `||>` (parallel fan-out) natively at compile time. |
| `AdvancedPipeline::build -> generation -> check -> control` | Native `$pl`/`$ppl` 4-phase lowering (`$topo_build -> $stage_bind -> $grad_shape_probe -> $bus_gate_arm`) | Stage containers hold strongly typed `$param`/`$preg`/`$pbuf` wires verified by `ParametricGradGuard` & `PplStaticCoercionGuard`. |
| Dynamic external refs (`_dynamic_modules` / `persist_value`) | Explicit `$ppl` capture discipline (`$param`/`$pbuf`/`$preg` mutable vs. `$static` immutable captures) | Compiler rejects mutable non-parametric captures inside `$ppl` (`E6002`) so zero gradients ever cut off silently (`E6003`). |
| `FlagRegistry` 64-bit word decoder + `ControlSignalBus` | Native `$cl` (conditional logic dispatch table) + `$log` (combinational bitmask gates) + `$sig` (signal pipeline) | Bit-slicing, threshold routing, and bypass switches become first-class language gates with sub-ns hardware lowering. |
| `SigGenPipeline` generating runtime control signals | Asynchronous `$sig` + `$routine` emitter feeding `$chan[u64]` into a controlled `$pl` / `$ppl` | Decouples signal synthesis cleanly from execution while statically prohibiting control mutations inside signal emitters. |
| `DataPipeline` / `InferencePipeline` / `TrainPipeline` / `OSPipeline` | Polymorphic native `$pl` with `$plane` + `$threading` (`SISE`/`SIME`/`MISE`/`MIME`) + multi-scale stages (`$routine`..`$pico_routine`) | Each plane picks optimal memory tier (`$tier0_cache`..`$tier5_storage`), vector width, and worker pool policy automatically. |
| `NexusVPUHost::migrate_pipeline` / freeze / hot-swap | Native `@pl` / `@ppl` / `@sig` modifiers (`.add`, `.chg`, `.rm`, `$overload`) + `start`/`pause`/`restart`/`hlt` | `__pipeline__` slot commits are atomic hardware gates across `__vetragot__` with `$tc` congestion backpressure. |
| `pipeline/models/moe` (Top/Micro/Nano MoE + `Hybrid` ML+DL) | Nested `$ppl` expert containers + `MlStaticExpertAdapter` (`ml::*`) & `HybridPipelineRegistry` (`dl::*`) | Disjoint expert index ranges prevent ML/DL lane collisions (`E6004`) and freeze unfitted classical estimators (`E6005`). |

## 2.2 Extrapolated Native `$pl` (Serial / Superscalar Parallel) & Differentiable `$ppl` (`$parampipeline`) Containers

```vetra
# 2.2A Native Vetra $pl Container Extrapolating Sentinel's 4-Stage Lifecycle & 5-Plane Threading
$pl: ($name <- "vetra_native_five_plane_exec"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 8) {
    $pu:  { $type: "hetero"; $cpu_cores: 8; $gpu_sms: 64; $mpu_tiles: 16; };
    $mem: { $tier: "$tier1_vram"; $size: "8 GB"; };
    $tc:  "native_pipeline_tc";
    $workers: "dl_stage_workers";
    $rob: ($entries <- 64; $commit_width <- 8; $precise_exceptions <- true);

    # Native conditional logic & combinational bitmask gate replacing external FlagRegistry decoding
    $cl: "plane_route_rules" {
        $match status_flag {
            0u => $ret "NORMAL",
            1u => $ret "BYPASS",
            2u => $ret "HALT_GATE",
            _  => $ret "FALLBACK",
        }
    }
    $log: "mask_gate" {
        enable_mask <- ctl_word & 0xFFFFu64;
        bypass_bit  <- (ctl_word >& 16u) & 1u64;
    }

    # Stage 1 (Data Plane twin): micro-routine ingress & normalization into $latch
    $stage: "data_ingest"     <- $micro_routine:"validate_and_batch"(raw_stream) |> $latch[STG_DATA_MODEL];
    # Stage 2 (Model/Train Plane): 8-wide parallel $worker_pool execution of $param layers
    $stage: "model_forward"   <- $worker_pool:"dl_stage_workers"                 ||> $latch[STG_MODEL_EVAL];
    # Stage 3 (Check/XAI Probe): nano-routine NaN/range/grad sanity guard in 0B stack regs
    $stage: "nan_grad_guard"  <- $nano_routine:"verify_finite_preg"()            |> $latch[STG_EVAL_OUT];
    # Stage 4 (OS/Egress Plane): ROB-ordered retire + streaming non-temporal commit
    $stage: "egress_retire"   <- $rob_retire(out_channel);
}

# 2.2B Native Differentiable $ppl / $parampipeline Container Extrapolating Mermaid NN + MoE DAGs
$fn: "build_native_moe_parampipeline"(
    $static &$dict[str, Any] moe_cfg,
    &$static MlStaticExpertAdapter tab_expert,
    $mut $param[float32] router_w,
    $mut $param[float32] expert_bank_w
) -> Result[$ppl[float32], DlPipelineError] {
    $ppl: ($name <- "vetra_native_moe_1f1b"; $schedule <- "1f1b") {
        # Note: PplStaticCoercionGuard enforces that moe_cfg & tab_expert remain $static;
        # router_w & expert_bank_w are trainable $param containers routed on $tc lanes.
        $stage: "ml_static_feature_lane" { # ml::* disjoint frozen classical pre-conditioner
        }
        $stage: "dl_top_micro_nano_moe"  { # dl::* hierarchical Top/Micro/Nano Gated MoE forward
        }
        $stage: "vjp_backward_and_aux"   { # dL/d($param) + NoisyTopK balance loss into $preg
        }
    }
    $ret Ok(vetra_native_moe_1f1b);
}

# 2.2C Native $sig Signal Pipeline Container (Extrapolated SigGenPipeline)
$sig: $name <- "vetra_native_siggen" {
    $sampling_rate: 1000;
    $window: "hann";
    $points: 64;
    $dtype: float64;
    # Control feedback flows strictly outward via $chan[uint64] onto target @pl / @ppl gates
    $filter: (type: "threshold_gate", low: 0.1, high: 0.9);
    $transform: "pack_control_words";
}

# 2.2D Native @pl / @ppl / @sig Live Structural Modification & Lifecycle Control (Zero Host boilerplate)
$fn: "mutate_and_run_native_pipeline"(Any raw_input) -> Result[Any, DlPipelineError] {
    @pl: "vetra_native_five_plane_exec".add {
        $stage: "post_audit_metric" <- $fn:"record_stage_latency";
    }
    @pl: "vetra_native_five_plane_exec".chg {
        $threading <- MIME;
        $overload <- "1.1.0";
    }
    start vetra_native_five_plane_exec;
    $var: $handle[Any] h <- $async vetra_native_five_plane_exec.run(raw_input);
    $var: Any out <- $await h;
    ack out;
    pause vetra_native_five_plane_exec;
    $ret Ok(out);
}
```

---

# 3. PART II — SPECIAL UTILITY LIBRARY IN `ml-dl` (`$std::dl::pipeline_utils`): CORE SENTINEL PIPELINES (`pipeline/models/`) & BRIDGE

All `/root/projects/sentinel-agentic-platforms/sentinel/backend/src`-specific pipeline code lives inside the **`$std::dl::pipeline_utils` (`$std::ml_dl::pipeline_utils`, `pkg: std-dl-pipeline-utils`) special utility library** under Vetra's standard `ml-dl` package so legacy Sentinel Mermaid graphs, Nexus VPU bit-field buses, host binding tables, and 6-file pretrain bundles work seamlessly AND bridge into native Vetra `$pl`/`$ppl` containers via `SentinelPipelineContainerBridge`.

## 3.1 `SentinelPipelineContainerBridge` (Lifting & Lowering Between `pipeline_utils` and Native `$pl`/`$ppl`)

```vetra
$cls: "SentinelPipelineContainerBridge" {
    # Lifts a Sentinel Mermaid AdvancedPipeline / TrainPipeline / DataPipeline into a native Vetra $pl or $ppl container
    $mtd: "lift_to_pl"(&AdvancedPipeline util_pipe, str threading <- "MIME", str pipelining <- "parallel") -> Result[Any, DlPipelineError];
    $mtd: "lift_to_ppl"(&AdvancedPipeline util_pipe, str schedule_kind <- "1f1b") -> Result[$ppl[Any], DlPipelineError];
    # Lowers a Vetra native $pl/$ppl descriptor back into a Nexus-controlled AdvancedPipeline + FlagRegistry table
    $mtd: "lower_to_nexus"(Any native_pl, &NexusVPUHost host) -> Result[AdvancedPipeline, DlPipelineError];
}
```

## 3.2 `pipeline/models/` Core Engine (`AdvancedPipeline`, `SigGenPipeline`, `MermaidParser`, `FlagRegistry`, `NexusPorts`, `NexusVPUHost`, `BindingTable`)

```vetra
$const: uint64 NEXUS_CONTROL_MAX  <- 64u;
$const: uint64 LOW_PRIORITY_MAX   <- 65536u;
$const: uint64 SIGGEN_MAX_SIGNALS <- 65536u;

$const: uint16 PORT_CTL_0         <- 0x000Au; # pipeline_ctl_0..3 @ 0x000A..0x000D (x16 each)
$const: uint16 PORT_LOW_PRIO_MIN  <- 0x2000u; # nexus_low_priority_signal_bus 0x2000..0x2FFF
$const: uint16 PORT_EXT_RX_MIN    <- 0x3000u; # external RX 0x3000..0x37FF | TX 0x3800..0x3FFF
$const: uint16 PORT_SIGGEN_MIN    <- 0x4000u; # siggen_bus 0x4000..0x4FFF (65536w duplex)
$const: uint16 PORT_NEXUS_LINK    <- 0x00EFu; # [47:32]=pipeline_sel (16b) | [31:0]=siggen_field (32b)
$const: uint16 PORT_DAEMON_INTR   <- 0x00F0u; # Highest trust: sentinel-kernel-daemon inbound
$const: uint16 PORT_ADMIN_INTR    <- 0x00F1u; # Internal trust: admin/internal APIs
$const: uint16 PORT_USER_INTR     <- 0x00F2u; # Untrusted: external user/service inbound
$const: uint16 PORT_INTR_OUT      <- 0x00FCu; # Outbound pipeline -> VPU
$const: uint16 PORT_SIGGEN_RECV   <- 0x00FDu; # KIND[63:60] | SIGGEN_SEL[59:28] | WHEN[27:12] | COUNT[11:0]
$const: uint16 PORT_INTR_RESERVED <- 0x00FEu; # Bits [63:48] reserved (must be zero)
$const: uint16 PORT_INTR_IN       <- 0x00FFu; # Inbound VPU -> pipeline apply-flag handshake

$struct: MermaidNode { str node_id; str label; $dict[str, Any] config; }
$struct: MermaidParseResult {
    $list[MermaidNode] nodes;
    $list[(str, str, Option[str])] edges;
    $list[str] topo_order;
    $dict[str, $list[str]] predecessors;
    $list[str] entry_nodes;
    $list[str] exit_nodes;
}

$fn: "parse_mermaid"(str text) -> Result[MermaidParseResult, DlPipelineError];
$fn: "encode_nexus_link"(uint16 pipeline_sel, uint32 siggen_field) -> uint64 { $ret ((pipeline_sel as uint64) <& 32u) | (siggen_field as uint64); }
$fn: "nexus_link_pipeline"(uint64 word) -> uint16 { $ret ((word >& 32u) & 0xFFFFu) as uint16; }
$fn: "nexus_link_siggen"(uint64 word)   -> uint32 { $ret (word & 0xFFFFFFFFu) as uint32; }
$fn: "module_ctl_key"(uint16 pipeline_sel, uint32 local_idx) -> uint64 { $ret ((pipeline_sel as uint64) <& 32u) | (local_idx as uint64); }

$struct: Flag {
    uint32 flag_id;
    str flag_name;
    $arr[uint32] word_ids;
    $arr[(uint8, uint8)] bit_ranges;
    $arr[uint32] controlled_module_ids;
    str action; # "active" | "value" | "route" | "signal" | "auto"
    str bus;    # "control" | "low_priority"
    bool mutable <- false;
}

$cls: "FlagRegistry" {
    $field: $list[Flag] flags;
    $field: bool locked <- false;
    $mtd: "decode"(&$arr[uint64] words) -> $dict[uint32, uint64];
    $mtd: "lock"() -> void { $cslf.locked <- true; }
    $mtd: "to_list"() -> $list[$dict[str, Any]];
}

$struct: PipelineOwnership { Option[Any] host; Option[Any] vpu; Option[uint16] pipeline_id; }

$cls: "AdvancedPipeline" {
    $field: MermaidParseResult graph;
    $field: $pdict[str, Module] blocks;
    $field: $pdict[str, Module] dynamic_modules;
    $field: $pdict[str, $param[Any]] dynamic_params;
    $field: FlagRegistry flags_reg;
    $field: FlagRegistry low_priority_flags_reg;
    $field: PipelineOwnership ownership;
    $field: $list[uint64] external_outbox;

    $mtd: "build"(str mermaid_src) -> Result[void, DlPipelineError];
    $mtd: "generation"(&$dict[str, Any] configs) -> Result[void, DlPipelineError];
    $mtd: "check"(&TorchTensor[float32] sample) -> Result[bool, DlPipelineError];
    $mtd: "control"() -> Result[void, DlPipelineError];
    $mtd: $fw(&TorchTensor[Any] x, Option[&$arr[uint64]] nexus_control_signals <- None, Option[&$arr[uint64]] nexus_low_priority_signal_bus <- None, Option[uint64] intr_word <- None) -> TorchTensor[Any];
    $mtd: "register_dynamic_modules"() -> uint64;
    $mtd: "freeze_nodes"(&$arr[str] node_ids) -> void;
    $mtd: "thaw_nodes"(&$arr[str] node_ids) -> void;
    $mtd: "save_pretrain"(str save_dir) -> Result[void, DlPipelineError];
    $mtd: "from_pretrain"(str load_dir, &$dict[str, Any] modules) -> Result[AdvancedPipeline, DlPipelineError];
}

$cls: "SigGenPipeline": AdvancedPipeline {
    $mtd: "generate_signals"(Any output) -> $arr[uint64];
    $mtd: "emit_signals"(Any output, Option[uint32] siggen_field <- None) -> uint64;
}

$cls: "NexusVPUHost" {
    $field: $dict[uint16, AdvancedPipeline] pipelines;
    $field: Any bindings; # BindingTable: unique FK on (AdvancedPipeline_id, SigGenPipeline_id)
    $mtd: "register_pipeline"($mut AdvancedPipeline pipe) -> Result[uint16, DlPipelineError];
    $mtd: "bind"(uint16 adv_id, uint16 sig_id) -> Result[uint64, DlPipelineError];
    $mtd: "migrate_pipeline"($mut AdvancedPipeline pipe, $mut NexusVPUHost target) -> Result[void, DlPipelineError];
}
```

---

# 4. `$std::dl::pipeline_utils::permissions` & `::moe` (CROSS-PLANE SECURITY & 3-LEVEL MOE UTILITIES)

Six groups govern cross-plane reachability in both Python utility pipelines and Rust VPU binaries (`vpu/<plane>/rust/src/groups.rs`) via inbound/outbound **union rule** + reflexivity:

| ID | Group | Tier | `accessed_by` | `accesses_to` |
| :-: | :--- | :-: | :--- | :--- |
| `0` | `OS` | `0` | `[]` | `[1, 2, 3, 4]` *(plus `NEUTRAL` via union rule)* |
| `1` | `MODEL` | `1` | `[0]` | `[5]` |
| `2` | `DATA` | `1` | `[0]` | `[4, 5]` |
| `3` | `TRAIN` | `1` | `[0]` | `[4, 5]` |
| `4` | `INFERENCE` | `2` | `[0, 2, 3]` | `[5]` |
| `5` | `NEUTRAL` | `3` | `[0, 1, 2, 3, 4]` | `[]` |

```vetra
$const: uint8 GRP_OS        <- 0u;
$const: uint8 GRP_MODEL     <- 1u;
$const: uint8 GRP_DATA      <- 2u;
$const: uint8 GRP_TRAIN     <- 3u;
$const: uint8 GRP_INFERENCE <- 4u;
$const: uint8 GRP_NEUTRAL   <- 5u;

$struct: GroupSpec { uint8 group_id; str group_name; uint8 group_tier; $arr[uint8] accessed_by; $arr[uint8] accesses_to; }

$fn: "can_access"(uint8 src_grp, uint8 dst_grp) -> bool {
    $if (src_grp == dst_grp) { $ret true; }
    $ret GROUPS[src_grp].accesses_to.contains(dst_grp) || GROUPS[dst_grp].accessed_by.contains(src_grp);
}
```

- **Sentinel MoE Pipeline Utilities (`pipeline/models/moe/`)**: `TopLevelMoE` -> `MicroLevelMoE` (`HeadExpertBank`, `last_aux_loss`) -> `NanoLevelMoE` (`NanoBlockBank`, `make_pico_factory`); stacks (`SequentialMoE`, `ParallelMoE`, `HierarchicalMoE`, `MoEPipelineBuilder`); routers (`DenseRouter`, `TopKRouter`, `NoisyTopKRouter`, `GateShaper`, `BranchPlan`); governance (`HeadCompressor`, `RecurrentHeadMemory`, `TreeGovernor`, `PathGovernor`); adapters (`moeify`, `moeify_model_ffn`, `moeify_block`) & YAML/Mermaid schemas (`load_schema`, `moe_from_mermaid`, `example_moe.yaml`).

---

# 5. `$std::dl::pipeline_utils::planes` — DOMAIN EXECUTION TWIN PLANES

All four domain planes subclass `AdvancedPipeline` (skipping tensor-only `check`), reuse the 64-bit nexus bus & `FlagRegistry`, pair with `NexusDataVPUHost` / `NexusInferenceVPUHost` / `NexusOSVPUHost` / `NexusTrainVPUHost`, and dispatch heterogeneous blocks by primary verb via `*NodeAdapter::pick_verb`:

| Utility Plane | SigGen Twin | Adapter & Host | `VERB_ORDER` Precedence |
|---|---|---|---|
| `DataPipeline` | `DataSigGenPipeline` | `DataNodeAdapter`, `NexusDataVPUHost` | `run`, `process`, `route`, `split`, `fit_transform`, `transform`, `encode`, `decode`, `parse`, `forward` |
| `InferencePipeline` | `InferenceSigGenPipeline` | `InferenceNodeAdapter`, `NexusInferenceVPUHost` | `generate`, `decode`, `sample`, `should_stop`, `apply`, `plan`, `tick`, `run`, `score`, `evaluate`, `forward` |
| `OSPipeline` | `OSSigGenPipeline` | `OSNodeAdapter`, `NexusOSVPUHost` | `decide`, `recommend`, `dispatch`, `schedule`, `admit`, `submit`, `enqueue`, `route`, `run`, `step`, `tick`, `observe`, `scale`, `throttle`, `rebalance`, `allocate`, `update`, `poll`, `build`, `compute`, `score`, `evaluate`, `forward` |
| `TrainPipeline` | `TrainSigGenPipeline` | `TrainNodeAdapter`, `NexusTrainVPUHost` | `fit`, `train_step`, `training_step`, `step`, `compute`, `run`, `apply`, `forward` |

---

# 6. `$std::dl::pipeline_utils::vpu_rust` — HARDWARE/VIRTUAL PROCESSOR PIPELINE RUNTIMES

- **`vpu/models/rust/src/pipeline.rs`**: `PipelineStage`, `DataflowChannel`, `PipelineGraph`, `SwitchingRule`, `PipelineRegistry` (`bind_io`, `unbind_io`, `set_gate`, `is_gate_open`, `register_async_handler`, `set_routing`, `arm_rules`, `set_reconfig`, `set_adaptation_policy`, `define_pipeline`, `load_pipeline`, `switch_pipeline`, `add_switching_rule`, `check_and_fire_rules`).
- **`vpu/models/rust/src/opcodes_execute/class_pipeline.rs`**:
  - **CLASS `0x0F` (Pipeline-Architecture Control, ops `0..13`)**: `PIPELINEDEF` (0), `STAGEDEF` (1), `PIPEVALIDATE` (4), `PIPELOAD` (5), `PIPESWITCH` (6), `PIPEBIND` (7), `PIPERUN` (8), `PIPEPARAM` (9), `PIPESNAP` (10), `PIPERESTORE` (11), `PIPEUNLOAD` (12), `PIPELIST` (13).
  - **CLASS `0x14` (Pipeline I/O & Adaptive Switching, ops `0..19`)**: `IOBIND` (0), `IOUNBIND` (1), `IOWRITE` (2), `IOREAD` (3), `IOSAMPLE` (4), `IOWAIT` (5), `IOGATE` (6), `IOTRI` (7), `IOSWITCH` (8), `IOSNAP` (9), `IOCMP` (10), `SWITCHON` (11), `ROUTEON` (12), `RECFGON` (13), `SWITCHARM` (14), `SWITCHFIRE` (15), `HOTSWAP` (16), `ADAPTSET` (17), `PORTBOND` (18), `OUTBIND` (19).
- **`vpu/models/rust/src/utils/pipeline_rt.rs`**: `Stage`, `Edge`, `PipelineRuntime` (`0x20` stage/graph, `0x21` profiling/tracing/fault-inject, `0x22` retry/circuit/checkpoint/restore, `0x3B` `check_graph`/`compat`/`lint_pipeline`/`schema_evolve`/`contract_check`/`abi_check`/`golden_test`).
- **Domain VPU Stage Mirrors (`StageKind`, `DataStage`, `PipelineRegistry`)**: `vpu/data/rust/src/pipeline.rs`, `vpu/inference/rust/src/pipeline.rs`, `vpu/os/rust/src/pipeline.rs`, `vpu/train/rust/src/pipeline.rs`.

---

# 7. `$std::dl::pipeline_utils::subsystems` — SUBSYSTEM & MODALITY PIPELINE UTILITIES

- **Data & Streaming Pipelines**: `blocks/data/dataset_pipeline/dataset_ops.py` (`Sharding`, `Sampling`, `Interleaving`, `Bucketing`, `CurriculumSampler`, `DPOPairDataset`, `RewardDataset`); `modules/data/preprocessing/pipeline/` (`Pipeline`, `TabularPipeline`); `modules/data/streaming/pipeline/pipeline.py` (`Pipeline`, `PipelineStep`, `StepParam`, `load_pipeline`); `modules/data/streaming/nlp_asr.py` (`StreamingASRPipeline`); `modules/data/paradigms/paradigm_unsupervised.py` (`UnsupervisedAutoencoderPipeline`).
- **Vision & Multimodal Pipelines**: `modules/models/ai/decoder/vision/pipeline/` (`ObjectExtractionPipeline`, `PipelineHeads`, `DynamicsTemplate`, `MasterAdapter`, `DynamicsFeatureBank`, `EmbeddingCompressor`); `modules/models/ai/encoder/vision/image_encoder/` (`FullPipeline`, `FullPipelineLoss`, `ImageVideoEncoder`, `ConsolidatedObjectVectorWriter`, `CustomNMS`, `PanopticFusionModule`, `EyePriorityStacking`).
- **Kernel & OS Pipelines**: `modules/kernels/tasks/pipelines.py` & `async_executor.py` (`PipelineSpec`, `PipelineStep`, `PipelineExecutor`, `execute_pipeline`, `execute_pipeline_async`, `pipeline_waves`); `blocks/os/workflow_engine/dag_steps.py` (`WorkflowDAG`, `DagStage`, `make_steps`); `blocks/os/collective_comm/parallelism.py` (`PipelineParallel`); `blocks/os/control_systems/autoscaling.py` (`InputPipelineAutotuning`); `blocks/os/network_stack/packet_forwarding.py` (`P4Pipeline`).
- **Training, API & Restricted Model Pipelines**: `modules/train/loss_pipeline/pipeline.py` (`LossPipeline`); `modules/train/train_pipeline/` (`UniversalTrainer`, `UnifiedOptimizer`); `modules/models/models.py` (`Pipeline`, `PIPELINE_BLOCKED_LABELS`); `modules/models/api/dynamic_pipeline.py` (`DynamicPipelineManager`); `modules/models/deep_learning/transformers/hrm/builder.py` (`HRMPipelineBuilder`).

---

# 8. FORMAL LIFECYCLE STATE MACHINES (`$stmac`) & `$ppl` / `$pl` EXECUTION

```vetra
# 8.1 Native Vetra Pipeline Container Lifecycle State Machine
$struct: $state_npl_declared     { str name; str threading; str pipelining; }
$struct: $state_npl_topo_verified{ u32 stages; bool zero_grad_cutoff; }
$struct: $state_npl_running      { u64 active_lanes; u64 rob_occupancy; }
$struct: $state_npl_mutating     { str overload_ver; }
$struct: $state_npl_paused       { u64 checkpoint_epoch; }
$struct: $state_npl_fault        { DlPipelineError error_code; }

$stmac: ($name <- "VetraNativePipelineContainerStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_npl_declared;
    $transition: ($from <- &$state_npl_declared, $to <- &$state_npl_topo_verified, $guard <- (parametric_guard_ok == true)) { $current_state <- &$state_npl_topo_verified; }
    $transition: ($from <- &$state_npl_declared, $to <- &$state_npl_fault, $guard <- (parametric_guard_ok == false)) { $current_state <- &$state_npl_fault; }
    $transition: ($from <- &$state_npl_topo_verified, $to <- &$state_npl_running, $guard <- (workers_bound == true)) { $current_state <- &$state_npl_running; }
    $transition: ($from <- &$state_npl_running, $to <- &$state_npl_mutating, $guard <- (at_op_triggered == true)) { $current_state <- &$state_npl_mutating; }
    $transition: ($from <- &$state_npl_mutating, $to <- &$state_npl_running, $guard <- (vmem_gate_committed == true)) { $current_state <- &$state_npl_running; }
    $transition: ($from <- &$state_npl_running, $to <- &$state_npl_paused, $guard <- (pause_cmd == true)) { $current_state <- &$state_npl_paused; }
}

# 8.2 $std::dl::pipeline_utils Nexus Host Lifecycle State Machine
$struct: $state_pip_unbuilt    { str mermaid_digest; }
$struct: $state_pip_topo_built { u32 node_count; u32 edge_count; }
$struct: $state_pip_generated  { u64 module_count; u64 param_count; }
$struct: $state_pip_checked    { bool fwd_ok; bool bwd_ok; }
$struct: $state_pip_armed      { u16 pipeline_sel; bool siggen_bound; }
$struct: $state_pip_running    { u64 active_flags; bool gate_open; }
$struct: $state_pip_migrating  { u16 src_host_id; u16 dst_host_id; }
$struct: $state_pip_fault      { DlPipelineError error_code; }

$stmac: ($name <- "SentinelPipelineUtilsHostStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_pip_unbuilt;
    $transition: ($from <- &$state_pip_unbuilt, $to <- &$state_pip_topo_built, $guard <- (kahn_acyclic == true)) { $current_state <- &$state_pip_topo_built; }
    $transition: ($from <- &$state_pip_unbuilt, $to <- &$state_pip_fault, $guard <- (kahn_acyclic == false)) { $current_state <- &$state_pip_fault; }
    $transition: ($from <- &$state_pip_topo_built, $to <- &$state_pip_generated, $guard <- (blocks_resolved == true)) { $current_state <- &$state_pip_generated; }
    $transition: ($from <- &$state_pip_generated, $to <- &$state_pip_checked, $guard <- (check_passed == true)) { $current_state <- &$state_pip_checked; }
    $transition: ($from <- &$state_pip_checked, $to <- &$state_pip_armed, $guard <- (control_bound == true)) { $current_state <- &$state_pip_armed; }
    $transition: ($from <- &$state_pip_armed, $to <- &$state_pip_running, $guard <- (bus_valid == true)) { $current_state <- &$state_pip_running; }
    $transition: ($from <- &$state_pip_running, $to <- &$state_pip_migrating, $guard <- (migrate_requested == true)) { $current_state <- &$state_pip_migrating; }
    $transition: ($from <- &$state_pip_migrating, $to <- &$state_pip_running, $guard <- (atomic_flip_ok == true)) { $current_state <- &$state_pip_running; }
}

$fn: "execute_five_plane_pipeline_ppl"(
    $mut AdvancedPipeline pipe,
    &$static $dict[str, Any] bus_cfg,
    &TorchTensor[Any] payload
) -> Result[TorchTensor[Any], DlPipelineError] {
    $ppl: ($name <- "execute_five_plane_pipeline_ppl"; $schedule <- "1f1b") {
        $stage: "decode_flag_and_siggen_gates" { # FlagRegistry::decode + apply_siggen_recv_ctl }
        $stage: "check_cross_plane_permissions" { # permissions::can_access across 6 tiers }
        $stage: "topological_node_dispatch"     { # Kahn order + domain *NodeAdapter::pick_verb }
        $stage: "emit_outbound_intr_and_signals"{ # intr_word_out (0x00FC) + siggen_bus (0x4000) }
    }
    $ret Ok(pipe.$fw(payload, None, None, None));
}
```

---

# 9. EXHAUSTIVE AST-TRANSLATED VETRA MODULES UNDER `$std::dl::pipeline_utils`

## 9.1 `$std::dl::pipeline_utils::core` & `::moe` & `::planes` (`pipeline/` — 89 Python Utility Modules)

- **Utility Module [`pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/__init__.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/data/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/data/data_blocks.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/data_blocks.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_is_dlmodule`, `_has_real_verb`, `pick_verb`, `invoke_data_block`, `_REGISTRY_BUILT`, `register_data_source`, `_build_registry`, `list_data_blocks`, `_instantiate`, `get_data_block`, `_source_model_sub_blocks`, `_register_builtin_sources`, `_classes_from`, `_source_processing_steps`, `_source_formats`, `_source_modality_codecs`, `_source_estimators`, `_source_splitters`, `_source_tokenizers`, `_register_data_catalogs`, `__all__`
- **Utility Module [`pipeline/data/flag_registry.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/flag_registry.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/data/mermaid_parser.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/mermaid_parser.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/data/nexus_host.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/nexus_host.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_load_data_vpu`, `NexusDataVPUHost`, `__init__`, `__all__`
- **Utility Module [`pipeline/data/nexus_ports.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/nexus_ports.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/data/permissions.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/permissions.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `self_group`, `can_reach`, `require_reach`, `accept_from`
- **Utility Module [`pipeline/data/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_describe`, `DataPipeline`, `build`, `_as_node_module`, `generation`, `_get_module_for_node`, `_gather_input`, `_unwrap_node_output`, `_input_validation_gate`, `forward`, `data_flow_test`, `check`, `DataSigGenPipeline`, `__all__`
- **Utility Module [`pipeline/data/tests/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/tests/__init__.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/data/tests/test_data_vpu_integration.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/data/tests/test_data_vpu_integration.py)** — source items: `_REPO_ROOT`, `_compiled_vpu_available`, `test_host_binds_the_real_compiled_data_vpu`, `test_module_control_roundtrips_through_the_handle`, `test_pipeline_control_port_is_byte_compatible_with_model`, `test_record_flow_program_runs_end_to_end`, `test_data_pipeline_forward_under_the_compiled_vpu`
- **Utility Module [`pipeline/inference/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/inference/flag_registry.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/flag_registry.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/inference/inference_blocks.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/inference_blocks.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_is_dlmodule`, `_has_real_verb`, `pick_verb`, `invoke_inference_block`, `_REGISTRY_BUILT`, `register_inference_source`, `_build_registry`, `list_inference_blocks`, `_instantiate`, `get_inference_block`, `_classes_from`, `_classes_from_dotted`, `_source_decoding_strategies`, `_source_agent_orchestration`, `_source_eval_graph`, `_source_metrics`, `_source_validation_blocks`, `_source_model_sub_blocks`, `_register_inference_catalogs`, `_register_builtin_sources`, `__all__`
- **Utility Module [`pipeline/inference/mermaid_parser.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/mermaid_parser.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/inference/nexus_host.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/nexus_host.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_load_inference_vpu`, `NexusInferenceVPUHost`, `__init__`, `__all__`
- **Utility Module [`pipeline/inference/nexus_ports.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/nexus_ports.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/inference/permissions.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/permissions.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `self_group`, `can_reach`, `require_reach`, `accept_from`

```vetra
$namespace: "std::dl::pipeline_utils::core";
# Source utility file: pipeline/__init__.py
$module: "pipeline::__init__" {
}
# Source utility file: pipeline/data/__init__.py
$module: "pipeline::data::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/data/data_blocks.py
$module: "pipeline::data::data_blocks" {
    $fn: "_is_dlmodule"(Any block) -> Any;
    $fn: "_has_real_verb"(Any block, Any verb) -> Any;
    $fn: "pick_verb"(Any block, Option[Any] prefer <- None) -> Any;
    $fn: "invoke_data_block"(Any block, Option[Any] payload <- None, Option[Any] prefer <- None, Option[Any] verb <- None, **Any ctx) -> Any;
    $const: Any _REGISTRY_BUILT;
    $fn: "register_data_source"(Any name, Any loader) -> Any;
    $fn: "_build_registry"() -> Any;
    $fn: "list_data_blocks"() -> Any;
    $fn: "_instantiate"(Any factory, **Any kwargs) -> Any;
    $fn: "get_data_block"(Any label, **Any kwargs) -> Any;
    $fn: "_source_model_sub_blocks"() -> Any;
    $fn: "_register_builtin_sources"() -> Any;
    $fn: "_classes_from"(Any module, Option[Any] names <- None) -> Any;
    $fn: "_source_processing_steps"() -> Any;
    $fn: "_source_formats"() -> Any;
    $fn: "_source_modality_codecs"() -> Any;
    $fn: "_source_estimators"() -> Any;
    $fn: "_source_splitters"() -> Any;
    $fn: "_source_tokenizers"() -> Any;
    $fn: "_register_data_catalogs"() -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/data/flag_registry.py
$module: "pipeline::data::flag_registry" {
    $const: Any $exports;
}
# Source utility file: pipeline/data/mermaid_parser.py
$module: "pipeline::data::mermaid_parser" {
    $const: Any $exports;
}
# Source utility file: pipeline/data/nexus_host.py
$module: "pipeline::data::nexus_host" {
    $fn: "_load_data_vpu"() -> Any;
    $cls: "NexusDataVPUHost": NexusVPUHost {
        $mtd: $init(Option[Any] vpu <- None, Option[Any] build_vpu <- None) -> NexusDataVPUHost;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/data/nexus_ports.py
$module: "pipeline::data::nexus_ports" {
}
# Source utility file: pipeline/data/permissions.py
$module: "pipeline::data::permissions" {
    $const: Any $exports;
    $fn: "self_group"() -> Any;
    $fn: "can_reach"(Any to) -> Any;
    $fn: "require_reach"(Any to) -> Any;
    $fn: "accept_from"(Any other) -> Any;
}
# Source utility file: pipeline/data/pipeline.py
$module: "pipeline::data::pipeline" {
    $fn: "_describe"(Any payload) -> Any;
    $cls: "DataPipeline": AdvancedPipeline {
        $mtd: "build"() -> Any; $mtd: "_as_node_module"(Any block, Any label) -> Any; $mtd: "generation"(Any modules) -> Any;
        $mtd: "_get_module_for_node"(Any node_id) -> Any; $mtd: "_gather_input"(Any nid, Any node_outputs, Any fallback) -> Any; $mtd: "_unwrap_node_output"(Any mod, Any out) -> Any;
        $mtd: "_input_validation_gate"(Any x, Any node_id) -> Any; $mtd: $fw(Option[Any] x <- None, Option[Any] nexus_control_signals <- None, *Any external_args, Option[Any] intr_word <- None, Option[Any] nexus_low_priority_signal_bus <- None, Option[Any] siggen_recv_ctl <- None, **Any external_inputs) -> TorchTensor[Any]; $mtd: "data_flow_test"(Option[Any] sample <- None) -> Any;
        $mtd: "check"(Option[Any] sample <- None, Option[Any] input_shape <- None, Option[Any] run_backprop <- None, Option[Any] gradient_clip_max_norm <- None) -> Any;
    }
    $cls: "DataSigGenPipeline": SigGenPipeline {
        $mtd: "build"() -> Any; $mtd: "_get_module_for_node"(Any node_id) -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/data/tests/__init__.py
$module: "pipeline::data::tests::__init__" {
}
# Source utility file: pipeline/data/tests/test_data_vpu_integration.py
$module: "pipeline::data::tests::test_data_vpu_integration" {
    $const: Any _REPO_ROOT;
    $fn: "_compiled_vpu_available"() -> Any;
    $fn: "test_host_binds_the_real_compiled_data_vpu"() -> Any;
    $fn: "test_module_control_roundtrips_through_the_handle"() -> Any;
    $fn: "test_pipeline_control_port_is_byte_compatible_with_model"() -> Any;
    $fn: "test_record_flow_program_runs_end_to_end"() -> Any;
    $fn: "test_data_pipeline_forward_under_the_compiled_vpu"() -> Any;
}
# Source utility file: pipeline/inference/__init__.py
$module: "pipeline::inference::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/inference/flag_registry.py
$module: "pipeline::inference::flag_registry" {
    $const: Any $exports;
}
# Source utility file: pipeline/inference/inference_blocks.py
$module: "pipeline::inference::inference_blocks" {
    $fn: "_is_dlmodule"(Any block) -> Any;
    $fn: "_has_real_verb"(Any block, Any verb) -> Any;
    $fn: "pick_verb"(Any block, Option[Any] prefer <- None) -> Any;
    $fn: "invoke_inference_block"(Any block, Option[Any] payload <- None, Option[Any] prefer <- None, Option[Any] verb <- None, **Any ctx) -> Any;
    $const: Any _REGISTRY_BUILT;
    $fn: "register_inference_source"(Any name, Any loader) -> Any;
    $fn: "_build_registry"() -> Any;
    $fn: "list_inference_blocks"() -> Any;
    $fn: "_instantiate"(Any factory, **Any kwargs) -> Any;
    $fn: "get_inference_block"(Any label, **Any kwargs) -> Any;
    $fn: "_classes_from"(Any module, Option[Any] names <- None) -> Any;
    $fn: "_classes_from_dotted"(Any dotted_names) -> Any;
    $fn: "_source_decoding_strategies"() -> Any;
    $fn: "_source_agent_orchestration"() -> Any;
    $fn: "_source_eval_graph"() -> Any;
    $fn: "_source_metrics"() -> Any;
    $fn: "_source_validation_blocks"() -> Any;
    $fn: "_source_model_sub_blocks"() -> Any;
    $fn: "_register_inference_catalogs"() -> Any;
    $fn: "_register_builtin_sources"() -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/inference/mermaid_parser.py
$module: "pipeline::inference::mermaid_parser" {
    $const: Any $exports;
}
# Source utility file: pipeline/inference/nexus_host.py
$module: "pipeline::inference::nexus_host" {
    $fn: "_load_inference_vpu"() -> Any;
    $cls: "NexusInferenceVPUHost": NexusVPUHost {
        $mtd: $init(Option[Any] vpu <- None, Option[Any] build_vpu <- None) -> NexusInferenceVPUHost;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/inference/nexus_ports.py
$module: "pipeline::inference::nexus_ports" {
}
# Source utility file: pipeline/inference/permissions.py
$module: "pipeline::inference::permissions" {
    $const: Any $exports;
    $fn: "self_group"() -> Any;
    $fn: "can_reach"(Any to) -> Any;
    $fn: "require_reach"(Any to) -> Any;
    $fn: "accept_from"(Any other) -> Any;
}
```

- **Utility Module [`pipeline/inference/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_describe`, `InferencePipeline`, `build`, `_as_node_module`, `generation`, `_get_module_for_node`, `_gather_input`, `_unwrap_node_output`, `_input_validation_gate`, `forward`, `decode_flow_test`, `check`, `InferenceSigGenPipeline`, `__all__`
- **Utility Module [`pipeline/inference/tests/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/tests/__init__.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/inference/tests/test_inference_vpu_integration.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/inference/tests/test_inference_vpu_integration.py)** — source items: `_REPO_ROOT`, `_compiled_vpu_available`, `test_host_binds_the_real_compiled_inference_vpu`, `test_module_control_roundtrips_through_the_handle`, `test_pipeline_control_port_is_byte_compatible_with_model`, `test_decode_program_runs_end_to_end`, `test_inference_pipeline_forward_under_the_compiled_vpu`
- **Utility Module [`pipeline/models/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/models/flag_registry.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/flag_registry.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `BUS_MULTIPLIER_MAX`, `NEXUS_CONTROL_MAX`, `LOW_PRIORITY_BASE`, `LOW_PRIORITY_END`, `LOW_PRIORITY_PORTS`, `LOW_PRIORITY_MAX`, `EXTERNAL_IO_BASE`, `EXTERNAL_IO_END`, `EXTERNAL_IO_PORTS`, `EXTERNAL_RX_BASE`, `EXTERNAL_TX_BASE`, `INTR_WORD_PORT`, `_U64_MASK`, `FLAG_ID_MAX`, `FLAG_ACTIONS`, `FLAG_BUSES`, `extract_bits`, `extract_flag_value`, `flag_bit_width`, `_split_bit_alloc`, `normalize_controlled_ids`, `Flag`, `__init__`, `to_dict`, `FlagRegistry`, `_next_id`, `load`, `add`, `update`, `remove`, `set_locked`, `get`, `by_name`, `flags`, `to_list`, `__len__`, `decode`, `INTR_KIND_SHIFT`, `INTR_FLAG_SHIFT`, `INTR_WHEN_SHIFT`, `INTR_KIND_MASK`, `INTR_FLAG_MASK`, `INTR_WHEN_MASK`, `INTR_ARG_MASK`, `INTR_NOP`, `INTR_APPLY_FLAG`, `INTR_APPLY_ALL`, `INTR_OUTBOUND_FLAG`, `INTR_OUTBOUND_DATA`, `INTR_ACK`, `INTR_KIND_NAMES`, `IntrWord`, `__new__`, `encode_intr_word`, `decode_intr_word`, `DUPLEX_TRIGGER_WIDTHS`, `DUPLEX_TRIGGER_SAT`, `_duplex_saturation`, `encode_duplex_flag`, `decode_duplex_flag`, `INTR_SRC_DAEMON`, `INTR_SRC_ADMIN`, `INTR_SRC_USER`, `INTR_SOURCE_PORTS`, `INTR_SOURCE_NAMES`, `INTR_SOURCE_TRUST`, `intr_source_name`, `is_trusted_intr_source`, `SIGGEN_RECV_PORT`, `SIGGEN_RECV_KIND_SHIFT`, `SIGGEN_RECV_SEL_SHIFT`, `SIGGEN_RECV_WHEN_SHIFT`, `SIGGEN_RECV_KIND_MASK`, `SIGGEN_RECV_SEL_MASK`, `SIGGEN_RECV_WHEN_MASK`, `SIGGEN_RECV_COUNT_MASK`, `SIGGEN_RECV_NOP`, `SIGGEN_RECV_OPEN`, `SIGGEN_RECV_CLOSE`, `SIGGEN_RECV_ONESHOT`, `SIGGEN_RECV_KIND_NAMES`, `SiggenRecv`, `encode_siggen_recv`, `decode_siggen_recv`, `INTR_RESERVED_PORT`, `INTR_RESERVED_HI_SHIFT`, `INTR_RESERVED_HI_MASK`, `intr_reserved_hi`, `check_intr_reserved`, `float_to_u64`, `u64_to_float`, `to_signed`, `__all__`
- **Utility Module [`pipeline/models/mermaid_parser.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/mermaid_parser.py)** — source items: `MermaidNode`, `MermaidParseResult`, `NODE_PATTERN`, `EDGE_PATTERN`, `PARAM_RANGE_PATTERN`, `_extract_param_range`, `parse_mermaid`, `parse_mermaid_file`, `diff_mermaid`
- **Utility Module [`pipeline/models/moe/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/models/moe/adapters/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/adapters/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/models/moe/adapters/block_adapter.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/adapters/block_adapter.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `moeify_block`, `moe_from_block_factory`, `__all__`
- **Utility Module [`pipeline/models/moe/adapters/model_adapter.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/adapters/model_adapter.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `get_submodule`, `set_submodule`, `moeify_submodule`, `moeify_model_ffn`, `__all__`
- **Utility Module [`pipeline/models/moe/adapters/moeify.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/adapters/moeify.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `replicate`, `MoEConfig`, `build_moe`, `moeify`, `__all__`
- **Utility Module [`pipeline/models/moe/adapters/pipeline_adapter.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/adapters/pipeline_adapter.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_load_pipeline_cls`, `build_moe_pipeline`, `moe_mermaid`, `__all__`
- **Utility Module [`pipeline/models/moe/base.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/base.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `MoELevel`, `StackKind`, `Granularity`, `ExpertSpec`, `build_bank`, `ExpertBank`, `__init__`, `__len__`, `forward`, `combine_weighted`, `pool_sequence`, `MoEBase`, `describe`, `get_manifest`, `__all__`
- **Utility Module [`pipeline/models/moe/builder.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/builder.py)** — source items: `MoEPipelineBuilder`, `_save_mermaid`, `create_parallel_moe_pipeline`, `create_sequential_moe_pipeline`, `wrap_moe_pipeline`, `create_moe_pipeline`, `create_top_moe_pipeline`, `create_micro_moe_pipeline`, `create_nano_moe_pipeline`, `create_hierarchical_moe_pipeline`, `from_schema`, `from_schema_file`, `from_mermaid`
- **Utility Module [`pipeline/models/moe/experts.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/experts.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `ExpertWrapper`, `__init__`, `_get_system_pipeline`, `forward`, `get_class_type`
- **Utility Module [`pipeline/models/moe/gating.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/gating.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `GatingNetwork`, `__init__`, `_get_system_pipeline`, `forward`, `get_class_type`
- **Utility Module [`pipeline/models/moe/governance/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/governance/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/models/moe/governance/head_memory.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/governance/head_memory.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `adaptive_rms_pool`, `HeadCompressor`, `__init__`, `forward`, `RecurrentHeadMemory`, `reset`, `push`, `decayed_aggregate`, `__all__`

```vetra
$namespace: "std::dl::pipeline_utils::core";
# Source utility file: pipeline/inference/pipeline.py
$module: "pipeline::inference::pipeline" {
    $fn: "_describe"(Any payload) -> Any;
    $cls: "InferencePipeline": AdvancedPipeline {
        $mtd: "build"() -> Any; $mtd: "_as_node_module"(Any block, Any label) -> Any; $mtd: "generation"(Any modules) -> Any;
        $mtd: "_get_module_for_node"(Any node_id) -> Any; $mtd: "_gather_input"(Any nid, Any node_outputs, Any fallback) -> Any; $mtd: "_unwrap_node_output"(Any mod, Any out) -> Any;
        $mtd: "_input_validation_gate"(Any x, Any node_id) -> Any; $mtd: $fw(Option[Any] x <- None, Option[Any] nexus_control_signals <- None, *Any external_args, Option[Any] intr_word <- None, Option[Any] nexus_low_priority_signal_bus <- None, Option[Any] siggen_recv_ctl <- None, **Any external_inputs) -> TorchTensor[Any]; $mtd: "decode_flow_test"(Option[Any] sample <- None) -> Any;
        $mtd: "check"(Option[Any] sample <- None, Option[Any] input_shape <- None, Option[Any] run_backprop <- None, Option[Any] gradient_clip_max_norm <- None) -> Any;
    }
    $cls: "InferenceSigGenPipeline": SigGenPipeline {
        $mtd: "build"() -> Any; $mtd: "_get_module_for_node"(Any node_id) -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/inference/tests/__init__.py
$module: "pipeline::inference::tests::__init__" {
}
# Source utility file: pipeline/inference/tests/test_inference_vpu_integration.py
$module: "pipeline::inference::tests::test_inference_vpu_integration" {
    $const: Any _REPO_ROOT;
    $fn: "_compiled_vpu_available"() -> Any;
    $fn: "test_host_binds_the_real_compiled_inference_vpu"() -> Any;
    $fn: "test_module_control_roundtrips_through_the_handle"() -> Any;
    $fn: "test_pipeline_control_port_is_byte_compatible_with_model"() -> Any;
    $fn: "test_decode_program_runs_end_to_end"() -> Any;
    $fn: "test_inference_pipeline_forward_under_the_compiled_vpu"() -> Any;
}
# Source utility file: pipeline/models/__init__.py
$module: "pipeline::models::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/models/flag_registry.py
$module: "pipeline::models::flag_registry" {
    $const: Any BUS_MULTIPLIER_MAX;
    $const: Any NEXUS_CONTROL_MAX;
    $const: Any LOW_PRIORITY_BASE;
    $const: Any LOW_PRIORITY_END;
    $const: Any LOW_PRIORITY_PORTS;
    $const: Any LOW_PRIORITY_MAX;
    $const: Any EXTERNAL_IO_BASE;
    $const: Any EXTERNAL_IO_END;
    $const: Any EXTERNAL_IO_PORTS;
    $const: Any EXTERNAL_RX_BASE;
    $const: Any EXTERNAL_TX_BASE;
    $const: Any INTR_WORD_PORT;
    $const: Any _U64_MASK;
    $const: Any FLAG_ID_MAX;
    $const: Any FLAG_ACTIONS;
    $const: Any FLAG_BUSES;
    $fn: "extract_bits"(Any word, Any lo, Any hi) -> Any;
    $fn: "extract_flag_value"(Any words, Any bit_alloc) -> Any;
    $fn: "flag_bit_width"(Any bit_alloc) -> Any;
    $fn: "_split_bit_alloc"(Any bit_alloc) -> Any;
    $fn: "normalize_controlled_ids"(Any value) -> Any;
    $cls: "Flag" {
        $mtd: $init(Any flag_id, Any bit_alloc, Option[Any] flag_name <- None, Option[Any] work <- None, Option[Any] controlled_module_ids <- None, Option[Any] action <- None, Option[Any] bus <- None, Option[Any] mutable <- None, Option[Any] signal <- None) -> Flag; $mtd: "to_dict"() -> Any;
    }
    $cls: "FlagRegistry" {
        $mtd: $init(Option[Any] flags <- None, Option[Any] bus <- None) -> FlagRegistry; $mtd: "_next_id"() -> Any; $mtd: "load"(Any flags) -> Any;
        $mtd: "add"(Any raw, Option[Any] _bulk <- None) -> Any; $mtd: "update"(Any flag_id, **Any fields) -> Any; $mtd: "remove"(Any flag_id) -> Any;
        $mtd: "set_locked"(Option[Any] locked <- None) -> Any; $mtd: "get"(Any flag_id) -> Any; $mtd: "by_name"(Any name) -> Any;
        $mtd: "flags"() -> Any; $mtd: "to_list"() -> Any; $mtd: "$len"() -> Any;
        $mtd: "decode"(Any words) -> Any;
    }
    $const: Any INTR_KIND_SHIFT;
    $const: Any INTR_FLAG_SHIFT;
    $const: Any INTR_WHEN_SHIFT;
    $const: Any INTR_KIND_MASK;
    $const: Any INTR_FLAG_MASK;
    $const: Any INTR_WHEN_MASK;
    $const: Any INTR_ARG_MASK;
    $const: Any INTR_NOP;
    $const: Any INTR_APPLY_FLAG;
    $const: Any INTR_APPLY_ALL;
    $const: Any INTR_OUTBOUND_FLAG;
    $const: Any INTR_OUTBOUND_DATA;
    $const: Any INTR_ACK;
    $const: Any INTR_KIND_NAMES;
    $cls: "IntrWord": tuple {
        $mtd: "$new"(Any kind, Any flag_id, Any when, Any arg) -> Any;
    }
    $fn: "encode_intr_word"(Any kind, Option[Any] flag_id <- None, Option[Any] when <- None, Option[Any] arg <- None) -> Any;
    $fn: "decode_intr_word"(Any word) -> Any;
    $const: Any DUPLEX_TRIGGER_WIDTHS;
    $const: Any DUPLEX_TRIGGER_SAT;
    $fn: "_duplex_saturation"(Any width) -> Any;
    $fn: "encode_duplex_flag"(Any bit, Option[Any] width <- None) -> Any;
    $fn: "decode_duplex_flag"(Any word, Option[Any] width <- None) -> Any;
    $const: Any INTR_SRC_DAEMON;
    $const: Any INTR_SRC_ADMIN;
    $const: Any INTR_SRC_USER;
    $const: Any INTR_SOURCE_PORTS;
    $const: Any INTR_SOURCE_NAMES;
    $const: Any INTR_SOURCE_TRUST;
    $fn: "intr_source_name"(Any port_id) -> Any;
    $fn: "is_trusted_intr_source"(Any port_id) -> Any;
    $const: Any SIGGEN_RECV_PORT;
    $const: Any SIGGEN_RECV_KIND_SHIFT;
    $const: Any SIGGEN_RECV_SEL_SHIFT;
    $const: Any SIGGEN_RECV_WHEN_SHIFT;
    $const: Any SIGGEN_RECV_KIND_MASK;
    $const: Any SIGGEN_RECV_SEL_MASK;
    $const: Any SIGGEN_RECV_WHEN_MASK;
    $const: Any SIGGEN_RECV_COUNT_MASK;
    $const: Any SIGGEN_RECV_NOP;
    $const: Any SIGGEN_RECV_OPEN;
    $const: Any SIGGEN_RECV_CLOSE;
    $const: Any SIGGEN_RECV_ONESHOT;
    $const: Any SIGGEN_RECV_KIND_NAMES;
    $cls: "SiggenRecv": tuple {
        $mtd: "$new"(Any kind, Any siggen_sel, Any when, Any count) -> Any;
    }
    $fn: "encode_siggen_recv"(Any kind, Option[Any] siggen_sel <- None, Option[Any] when <- None, Option[Any] count <- None) -> Any;
    $fn: "decode_siggen_recv"(Any word) -> Any;
    $const: Any INTR_RESERVED_PORT;
    $const: Any INTR_RESERVED_HI_SHIFT;
    $const: Any INTR_RESERVED_HI_MASK;
    $fn: "intr_reserved_hi"(Any word) -> Any;
    $fn: "check_intr_reserved"(Any word) -> Any;
    $fn: "float_to_u64"(Any value) -> Any;
    $fn: "u64_to_float"(Any bits) -> Any;
    $fn: "to_signed"(Any value, Option[Any] bits <- None) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/mermaid_parser.py
$module: "pipeline::models::mermaid_parser" {
    $cls: "MermaidNode" {
    }
    $cls: "MermaidParseResult" {
    }
    $const: Any NODE_PATTERN;
    $const: Any EDGE_PATTERN;
    $const: Any PARAM_RANGE_PATTERN;
    $fn: "_extract_param_range"(Any label) -> Any;
    $fn: "parse_mermaid"(Any content) -> Any;
    $fn: "parse_mermaid_file"(Any path) -> Any;
    $fn: "diff_mermaid"(Any old_result, Any new_result) -> Any;
}
# Source utility file: pipeline/models/moe/__init__.py
$module: "pipeline::models::moe::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/adapters/__init__.py
$module: "pipeline::models::moe::adapters::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/adapters/block_adapter.py
$module: "pipeline::models::moe::adapters::block_adapter" {
    $fn: "moeify_block"(Any block, Any num_experts, Any d_model, Option[Any] level <- None, **Any cfg_kwargs) -> Any;
    $fn: "moe_from_block_factory"(Any block_factory, Any d_model, Option[Any] num_experts <- None, Option[Any] level <- None, **Any cfg_kwargs) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/adapters/model_adapter.py
$module: "pipeline::models::moe::adapters::model_adapter" {
    $fn: "get_submodule"(Any model, Any path) -> Any;
    $fn: "set_submodule"(Any model, Any path, Any value) -> Any;
    $fn: "moeify_submodule"(Any model, Any path, Any num_experts, Any d_model, Option[Any] level <- None, Option[Any] inplace <- None, **Any cfg_kwargs) -> Any;
    $fn: "moeify_model_ffn"(Any model, Any d_model, Option[Any] ffn_path <- None, Option[Any] num_experts <- None, **Any cfg_kwargs) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/adapters/moeify.py
$module: "pipeline::models::moe::adapters::moeify" {
    $fn: "replicate"(Any module, Any count, Option[Any] reinit <- None) -> Any;
    $cls: "MoEConfig" {
    }
    $fn: "build_moe"(Any config, Any d_model, Option[Any] num_heads <- None, Option[Any] expert_factory <- None, Option[Any] prototype <- None) -> Any;
    $fn: "moeify"(Any module, Any num_experts, Any d_model, Option[Any] level <- None, Option[Any] reinit <- None, **Any cfg_kwargs) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/adapters/pipeline_adapter.py
$module: "pipeline::models::moe::adapters::pipeline_adapter" {
    $fn: "_load_pipeline_cls"() -> Any;
    $fn: "build_moe_pipeline"(Any name, Any moe, Option[Any] module_key <- None, Option[Any] pipeline_kwargs <- None) -> Any;
    $fn: "moe_mermaid"(Any moe) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/base.py
$module: "pipeline::models::moe::base" {
    $cls: "MoELevel": str, Enum {
    }
    $cls: "StackKind": str, Enum {
    }
    $cls: "Granularity": str, Enum {
    }
    $cls: "ExpertSpec" {
        $mtd: "build_bank"() -> Any;
    }
    $cls: "ExpertBank": nn.Module {
        $mtd: $init(Any experts, Option[Any] kind <- None) -> ExpertBank; $mtd: "$len"() -> Any; $mtd: $fw(Any x, Option[Any] run_mask <- None) -> TorchTensor[Any];
    }
    $fn: "combine_weighted"(Any stacked, Any gates) -> Any;
    $fn: "pool_sequence"(Any x, Any granularity) -> Any;
    $cls: "MoEBase": DLModule {
        $mtd: "describe"() -> Any; $mtd: "get_manifest"() -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/builder.py
$module: "pipeline::models::moe::builder" {
    $cls: "MoEPipelineBuilder" {
        $mtd: "_save_mermaid"(Any name, Any structure) -> Any; $mtd: "create_parallel_moe_pipeline"(Any name, Any experts, Any in_features, Option[Any] hrm <- None, Option[Any] gating_hidden_dim <- None, Option[Any] pipeline_kwargs <- None) -> Any; $mtd: "create_sequential_moe_pipeline"(Any name, Any experts, Any thresholds, Option[Any] pipeline_kwargs <- None) -> Any;
        $mtd: "wrap_moe_pipeline"(Any name, Any moe_module, Option[Any] pipeline_kwargs <- None) -> Any; $mtd: "create_moe_pipeline"(Any name, Any config, Any d_model, Option[Any] num_heads <- None, Option[Any] prototype <- None, Option[Any] expert_factory <- None, Option[Any] pipeline_kwargs <- None) -> Any; $mtd: "create_top_moe_pipeline"(Any name, Any d_model, Option[Any] num_experts <- None, Option[Any] router <- None, Option[Any] pipeline_kwargs <- None, **Any config_kwargs) -> Any;
        $mtd: "create_micro_moe_pipeline"(Any name, Any d_model, Any num_heads, Option[Any] experts_per_head <- None, Option[Any] pipeline_kwargs <- None, **Any config_kwargs) -> Any; $mtd: "create_nano_moe_pipeline"(Any name, Any d_model, Any num_heads, Option[Any] blocks <- None, Option[Any] experts_per_block <- None, Option[Any] pipeline_kwargs <- None, **Any config_kwargs) -> Any; $mtd: "create_hierarchical_moe_pipeline"(Any name, Any d_model, Any num_heads, Option[Any] pipeline_kwargs <- None, **Any config_kwargs) -> Any;
        $mtd: "from_schema"(Any name, Any schema, Option[Any] d_model <- None, Option[Any] num_heads <- None, Option[Any] modules_input <- None, Option[Any] pipeline_kwargs <- None) -> Any; $mtd: "from_schema_file"(Any name, Any path, Option[Any] d_model <- None, Option[Any] num_heads <- None, Option[Any] modules_input <- None, Option[Any] pipeline_kwargs <- None) -> Any; $mtd: "from_mermaid"(Any name, Any mermaid_text, Option[Any] d_model <- None, Option[Any] num_heads <- None, Option[Any] modules_input <- None, Option[Any] pipeline_kwargs <- None) -> Any;
    }
}
# Source utility file: pipeline/models/moe/experts.py
$module: "pipeline::models::moe::experts" {
    $cls: "ExpertWrapper": DLModule {
        $mtd: $init(Any ml_model, Any out_features, **Any kwargs) -> ExpertWrapper; $mtd: "_get_system_pipeline"() -> Any; $mtd: $fw(Any x) -> TorchTensor[Any];
        $mtd: "get_class_type"() -> Any;
    }
}
# Source utility file: pipeline/models/moe/gating.py
$module: "pipeline::models::moe::gating" {
    $cls: "GatingNetwork": DLModule {
        $mtd: $init(Any in_features, Any num_experts, Option[Any] hidden_dim <- None, **Any kwargs) -> GatingNetwork; $mtd: "_get_system_pipeline"() -> Any; $mtd: $fw(Any x) -> TorchTensor[Any];
        $mtd: "get_class_type"() -> Any;
    }
}
# Source utility file: pipeline/models/moe/governance/__init__.py
$module: "pipeline::models::moe::governance::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/governance/head_memory.py
$module: "pipeline::models::moe::governance::head_memory" {
    $fn: "adaptive_rms_pool"(Any x, Option[Any] dim <- None, Option[Any] eps <- None) -> Any;
    $cls: "HeadCompressor": nn.Module {
        $mtd: $init(Any dim, Option[Any] stages <- None, Option[Any] kernel <- None) -> HeadCompressor; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "RecurrentHeadMemory": nn.Module {
        $mtd: $init(Any dim, Option[Any] max_steps <- None, Option[Any] decay_delta <- None) -> RecurrentHeadMemory; $mtd: "reset"() -> Any; $mtd: "push"(Any head) -> Any;
        $mtd: "decayed_aggregate"(Any like) -> Any;
    }
    $const: Any $exports;
}
```

- **Utility Module [`pipeline/models/moe/governance/tree_governor.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/governance/tree_governor.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `TreeNodeIndex`, `from_counts`, `TreeMask`, `live`, `for_span`, `GovernedTree`, `TreeGovernor`, `__init__`, `forward`, `PathGovernor`, `__all__`
- **Utility Module [`pipeline/models/moe/levels/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/levels/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `LEVELS`, `__all__`
- **Utility Module [`pipeline/models/moe/levels/_common.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/levels/_common.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `default_linear_factory`, `resolve_gates`, `align_gates`, `build_router_and_shaper`, `__all__`
- **Utility Module [`pipeline/models/moe/levels/micro.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/levels/micro.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `HeadExpertBank`, `__init__`, `forward`, `MicroLevelMoE`, `last_aux_loss`, `get_class_type`, `__all__`
- **Utility Module [`pipeline/models/moe/levels/nano.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/levels/nano.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `NanoBlockBank`, `__init__`, `forward`, `NanoLevelMoE`, `get_class_type`, `make_pico_factory`, `__all__`
- **Utility Module [`pipeline/models/moe/levels/top.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/levels/top.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `TopLevelMoE`, `__init__`, `forward`, `get_class_type`, `__all__`
- **Utility Module [`pipeline/models/moe/parallel.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/parallel.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `ParallelMoE`, `__init__`, `_get_system_pipeline`, `forward`, `get_class_type`
- **Utility Module [`pipeline/models/moe/registry.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/registry.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `register_moe`, `get_moe`, `list_moe`, `__all__`
- **Utility Module [`pipeline/models/moe/routing/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/routing/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/models/moe/routing/gates.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/routing/gates.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `GATE_MODES`, `GateControl`, `GateShaper`, `__init__`, `_soft`, `_hard`, `forward`, `__all__`
- **Utility Module [`pipeline/models/moe/routing/routers.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/routing/routers.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `RouteResult`, `DenseRouter`, `__init__`, `forward`, `TopKRouter`, `NoisyTopKRouter`, `_balance_loss`, `ROUTERS`, `build_router`, `__all__`
- **Utility Module [`pipeline/models/moe/routing/tree.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/routing/tree.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `NanoPlan`, `total_experts`, `MicroPlan`, `BranchPlan`, `_as_nano`, `_as_micro`, `resolve_expert_tree`, `resolve_branches`, `homogeneous_max_tree`, `__all__`
- **Utility Module [`pipeline/models/moe/schema/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/schema/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/models/moe/schema/loader.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/schema/loader.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_parse_text`, `load_schema`, `moe_from_schema`, `moe_from_file`, `dump_schema`, `__all__`
- **Utility Module [`pipeline/models/moe/schema/mermaid.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/schema/mermaid.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_BOUNDARY_IDS`, `_BOUNDARY_LABELS`, `_NODE_RE`, `_EDGE_RE`, `_DIRECTIVE_RE`, `_BOOL`, `_KEY_ALIASES`, `_coerce`, `_parse_node_label`, `_is_boundary`, `parse_mermaid`, `_compose`, `mermaid_to_schema`, `moe_from_mermaid`, `__all__`
- **Utility Module [`pipeline/models/moe/schema/spec.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/schema/spec.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_MINI_DEFAULT_GROUPS`, `_lazy_get_sub_block`, `_reinit`, `_is_level_or_stack`, `resolve_module`, `_WIDTH_KW`, `_IO_PAIRS`, `_blocks_model_index`, `_resolve_model_class`, `_instantiate_model_class`, `_resolve_ref`, `make_expert_wf`, `_tag`, `_build_level`, `_is_expertish`, `_children`, `_build_stack`, `_as_list`, `build_node`, `_req`, `__all__`
- **Utility Module [`pipeline/models/moe/sequential.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/sequential.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `SequentialMoE`, `__init__`, `_get_system_pipeline`, `forward`, `get_class_type`
- **Utility Module [`pipeline/models/moe/smoke_moe.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/smoke_moe.py)** — source items: `_ROOT`, `check`, `run`, `main`

```vetra
$namespace: "std::dl::pipeline_utils::core";
# Source utility file: pipeline/models/moe/governance/tree_governor.py
$module: "pipeline::models::moe::governance::tree_governor" {
    $cls: "TreeNodeIndex" {
        $mtd: "from_counts"(Any counts) -> Any;
    }
    $cls: "TreeMask" {
        $mtd: "live"() -> Any; $mtd: "for_span"(Any span) -> Any;
    }
    $cls: "GovernedTree" {
    }
    $cls: "TreeGovernor": nn.Module {
        $mtd: $init(Any dim, Any index, Option[Any] always_on <- None, Option[Any] off_eps <- None, Option[Any] mem_steps <- None, Option[Any] decay_delta <- None, Option[Any] use_memory <- None) -> TreeGovernor; $mtd: $fw(Any x, Option[Any] context <- None) -> TorchTensor[Any];
    }
    $cls: "PathGovernor": nn.Module {
        $mtd: $init(Any dim, Any path_names, Option[Any] always_on <- None) -> PathGovernor; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/levels/__init__.py
$module: "pipeline::models::moe::levels::__init__" {
    $const: Any LEVELS;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/levels/_common.py
$module: "pipeline::models::moe::levels::_common" {
    $fn: "default_linear_factory"(Any d_in, Any d_out) -> Any;
    $fn: "resolve_gates"(Any rr, Any shaper) -> Any;
    $fn: "align_gates"(Any gates, Any stacked) -> Any;
    $fn: "build_router_and_shaper"(Any router, Any in_features, Any num_experts, Any gate_mode, Option[Any] router_kwargs <- None) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/levels/micro.py
$module: "pipeline::models::moe::levels::micro" {
    $cls: "HeadExpertBank": nn.Module {
        $mtd: $init(Any head_dim, Any num_experts, Any expert_factory, Option[Any] router <- None, Option[Any] gate_mode <- None, Option[Any] granularity <- None, Option[Any] top_k <- None) -> HeadExpertBank; $mtd: $fw(Any xh) -> TorchTensor[Any];
    }
    $cls: "MicroLevelMoE": MoEBase {
        $mtd: $init(Any d_model, Any num_heads, Option[Any] experts_per_head <- None, Option[Any] head_expert_factory <- None, Option[Any] router <- None, Option[Any] gate_mode <- None, Option[Any] granularity <- None, Option[Any] top_k <- None, **Any kwargs) -> MicroLevelMoE; $mtd: "last_aux_loss"() -> Any; $mtd: $fw(Any x, Option[Any] context <- None) -> TorchTensor[Any];
        $mtd: "get_class_type"() -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/levels/nano.py
$module: "pipeline::models::moe::levels::nano" {
    $cls: "NanoBlockBank": nn.Module {
        $mtd: $init(Any head_dim, Any blocks, Option[Any] experts_per_block <- None, Option[Any] block_expert_factory <- None) -> NanoBlockBank; $mtd: $fw(Any xh) -> TorchTensor[Any];
    }
    $cls: "NanoLevelMoE": MoEBase {
        $mtd: $init(Any d_model, Any num_heads, Option[Any] blocks <- None, Option[Any] experts_per_block <- None, Option[Any] block_expert_factory <- None, **Any kwargs) -> NanoLevelMoE; $mtd: $fw(Any x, Option[Any] context <- None) -> TorchTensor[Any]; $mtd: "get_class_type"() -> Any;
    }
    $fn: "make_pico_factory"(Any sub_blocks, Option[Any] experts_per_sub_block <- None) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/levels/top.py
$module: "pipeline::models::moe::levels::top" {
    $cls: "TopLevelMoE": MoEBase {
        $mtd: $init(Any d_in, Option[Any] d_out <- None, Option[Any] num_experts <- None, Option[Any] expert_factory <- None, Option[Any] router <- None, Option[Any] gate_mode <- None, Option[Any] granularity <- None, Option[Any] top_k <- None, Option[Any] governance <- None, **Any kwargs) -> TopLevelMoE; $mtd: $fw(Any x, Option[Any] context <- None) -> TorchTensor[Any]; $mtd: "get_class_type"() -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/parallel.py
$module: "pipeline::models::moe::parallel" {
    $cls: "ParallelMoE": DLModule {
        $mtd: $init(Any experts, Any in_features, Option[Any] hrm <- None, Option[Any] gating_hidden_dim <- None, **Any kwargs) -> ParallelMoE; $mtd: "_get_system_pipeline"() -> Any; $mtd: $fw(Any x) -> TorchTensor[Any];
        $mtd: "get_class_type"() -> Any;
    }
}
# Source utility file: pipeline/models/moe/registry.py
$module: "pipeline::models::moe::registry" {
    $fn: "register_moe"(Any name) -> Any;
    $fn: "get_moe"(Any name) -> Any;
    $fn: "list_moe"() -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/routing/__init__.py
$module: "pipeline::models::moe::routing::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/routing/gates.py
$module: "pipeline::models::moe::routing::gates" {
    $const: Any GATE_MODES;
    $cls: "GateControl" {
    }
    $cls: "GateShaper": nn.Module {
        $mtd: $init(Option[Any] mode <- None, Option[Any] temperature <- None) -> GateShaper; $mtd: "_soft"(Any logits) -> Any; $mtd: "_hard"(Any logits) -> Any;
        $mtd: $fw(Any logits) -> TorchTensor[Any];
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/routing/routers.py
$module: "pipeline::models::moe::routing::routers" {
    $cls: "RouteResult" {
    }
    $cls: "DenseRouter": nn.Module {
        $mtd: $init(Any in_features, Any num_experts) -> DenseRouter; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "TopKRouter": nn.Module {
        $mtd: $init(Any in_features, Any num_experts, Option[Any] top_k <- None, Option[Any] norm_topk <- None) -> TopKRouter; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "NoisyTopKRouter": nn.Module {
        $mtd: $init(Any in_features, Any num_experts, Option[Any] top_k <- None, Option[Any] balance_coef <- None) -> NoisyTopKRouter; $mtd: "_balance_loss"(Any probs, Any gates) -> Any; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $const: Any ROUTERS;
    $fn: "build_router"(Any name, Any in_features, Any num_experts, **Any kwargs) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/routing/tree.py
$module: "pipeline::models::moe::routing::tree" {
    $cls: "NanoPlan" {
        $mtd: "total_experts"() -> Any;
    }
    $cls: "MicroPlan" {
        $mtd: "total_experts"() -> Any;
    }
    $cls: "BranchPlan" {
        $mtd: "total_experts"() -> Any;
    }
    $fn: "_as_nano"(Any spec) -> Any;
    $fn: "_as_micro"(Any spec) -> Any;
    $fn: "resolve_expert_tree"(Any spec, Option[Any] name <- None) -> Any;
    $fn: "resolve_branches"(Any specs) -> Any;
    $fn: "homogeneous_max_tree"(Any branches) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/schema/__init__.py
$module: "pipeline::models::moe::schema::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/schema/loader.py
$module: "pipeline::models::moe::schema::loader" {
    $fn: "_parse_text"(Any text, Option[Any] fmt <- None) -> Any;
    $fn: "load_schema"(Any path) -> Any;
    $fn: "moe_from_schema"(Any schema, Option[Any] d_model <- None, Option[Any] num_heads <- None, Option[Any] modules <- None, Option[Any] resolver <- None) -> Any;
    $fn: "moe_from_file"(Any path, Option[Any] d_model <- None, Option[Any] num_heads <- None, Option[Any] modules <- None, Option[Any] resolver <- None) -> Any;
    $fn: "dump_schema"(Any schema, Any path) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/schema/mermaid.py
$module: "pipeline::models::moe::schema::mermaid" {
    $const: Any _BOUNDARY_IDS;
    $const: Any _BOUNDARY_LABELS;
    $const: Any _NODE_RE;
    $const: Any _EDGE_RE;
    $const: Any _DIRECTIVE_RE;
    $const: Any _BOOL;
    $const: Any _KEY_ALIASES;
    $fn: "_coerce"(Any v) -> Any;
    $fn: "_parse_node_label"(Any label) -> Any;
    $fn: "_is_boundary"(Any node_id, Any label) -> Any;
    $fn: "parse_mermaid"(Any text) -> Any;
    $fn: "_compose"(Any nodes, Any edges, Any directives, Any boundary) -> Any;
    $fn: "mermaid_to_schema"(Any text) -> Any;
    $fn: "moe_from_mermaid"(Any text, Option[Any] d_model <- None, Option[Any] num_heads <- None, Option[Any] modules <- None, Option[Any] resolver <- None) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/schema/spec.py
$module: "pipeline::models::moe::schema::spec" {
    $const: Any _MINI_DEFAULT_GROUPS;
    $fn: "_lazy_get_sub_block"() -> Any;
    $fn: "_reinit"(Any module) -> Any;
    $fn: "_is_level_or_stack"(Any node) -> Any;
    $fn: "resolve_module"(Any child, Any width, Any num_heads, Any modules, Any resolver) -> Any;
    $const: Any _WIDTH_KW;
    $const: Any _IO_PAIRS;
    $fn: "_blocks_model_index"() -> Any;
    $fn: "_resolve_model_class"(Any label) -> Any;
    $fn: "_instantiate_model_class"(Any args, Any width) -> Any;
    $fn: "_resolve_ref"(Any label, Any args, Any modules, Any resolver, Any width) -> Any;
    $fn: "make_expert_wf"(Any expert_spec, Any num_heads, Any modules, Any resolver) -> Any;
    $fn: "_tag"(Any module, Any level_name) -> Any;
    $fn: "_build_level"(Any node, Any d_model, Any num_heads, Any modules, Any resolver) -> Any;
    $fn: "_is_expertish"(Any v) -> Any;
    $fn: "_children"(Any node) -> Any;
    $fn: "_build_stack"(Any node, Any d_model, Any num_heads, Any modules, Any resolver) -> Any;
    $fn: "_as_list"(Any children) -> Any;
    $fn: "build_node"(Any node, Option[Any] d_model <- None, Option[Any] num_heads <- None, Option[Any] modules <- None, Option[Any] resolver <- None) -> Any;
    $fn: "_req"(Any d_model, Any node) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/sequential.py
$module: "pipeline::models::moe::sequential" {
    $cls: "SequentialMoE": DLModule {
        $mtd: $init(Any experts, Any thresholds, Option[Any] confidence_fn <- None, **Any kwargs) -> SequentialMoE; $mtd: "_get_system_pipeline"() -> Any; $mtd: $fw(Any x) -> TorchTensor[Any];
        $mtd: "get_class_type"() -> Any;
    }
}
# Source utility file: pipeline/models/moe/smoke_moe.py
$module: "pipeline::models::moe::smoke_moe" {
    $const: Any _ROOT;
    $fn: "check"(Any name, Any cond) -> Any;
    $fn: "run"(Any name, Any module, Any x, Any expect_shape) -> Any;
    $fn: "main"() -> Any;
}
```

- **Utility Module [`pipeline/models/moe/stacks/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/stacks/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `STACKS`, `__all__`
- **Utility Module [`pipeline/models/moe/stacks/_common.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/stacks/_common.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `call_stage`, `__all__`
- **Utility Module [`pipeline/models/moe/stacks/hierarchical.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/stacks/hierarchical.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `HierarchicalMoE`, `__init__`, `from_branch_plan`, `from_spec`, `forward`, `get_class_type`, `__all__`
- **Utility Module [`pipeline/models/moe/stacks/parallel.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/stacks/parallel.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `ParallelExpertStack`, `__init__`, `forward`, `get_class_type`, `__all__`
- **Utility Module [`pipeline/models/moe/stacks/sequential.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/stacks/sequential.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `SequentialExpertStack`, `__init__`, `forward`, `get_class_type`, `__all__`
- **Utility Module [`pipeline/models/nexus_host.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/nexus_host.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `MAX_PIPELINE_INSTANCES`, `MAX_SIGGEN_INSTANCES`, `_peer_group`, `BindingTable`, `__init__`, `bind`, `unbind`, `unbind_adv`, `unbind_sig`, `by_adv`, `by_sig`, `rows`, `__len__`, `NexusVPUHost`, `vpu`, `binding_table`, `pipelines`, `siggens`, `self_group`, `can_access`, `accept_from`, `require_access`, `invoke`, `_alloc_adv_id`, `_alloc_sig_id`, `register_pipeline`, `_attach_vpu`, `detach_pipeline`, `register_siggen`, `_require_adv_id`, `_require_sig_id`, `link_word`, `resolve_link_word`, `migrate_pipeline`, `_bound_siggen`, `export_pipeline_state`, `_own_control_records`, `import_pipeline_state`, `_link_geometry`, `route_siggen_signals`, `_jsonable`, `_iter_control_records`, `__all__`
- **Utility Module [`pipeline/models/nexus_ports.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/nexus_ports.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_PORTS_JSON`, `_LOCK`, `MAX_WIDTH_MULTIPLIER`, `MAX_PORT_ID`, `PORT_ID_SPACE`, `is_valid_port_id`, `_parse_int`, `_load`, `reload`, `spec`, `port_id`, `port_width`, `port_slots`, `port_bits`, `memory_kind_code`, `device_kind_code`, `CLUSTER_LANES`, `CLUSTER_PEERS_PER_LANE`, `CLUSTER_SLOT_BITS`, `CLUSTER_PEERS`, `cluster_topology_code`, `control`, `instruction`, `data_io`, `flags`, `daemon_tx`, `daemon_rx`, `pipeline_ctl_0`, `pipeline_ctl_1`, `pipeline_ctl_2`, `pipeline_ctl_3`, `warnings`, `errors`, `cluster`, `cluster_peer`, `NEXUS_CONTROL_LANES`, `NEXUS_CONTROL_MAX_WORDS`, `LOW_PRIORITY_BASE`, `LOW_PRIORITY_END`, `LOW_PRIORITY_PORTS`, `LOW_PRIORITY_MAX_WORDS`, `EXTERNAL_IO_BASE`, `EXTERNAL_IO_END`, `EXTERNAL_IO_PORTS`, `EXTERNAL_RX_BASE`, `EXTERNAL_TX_BASE`, `INTR_WORD_ID`, `intr_word`, `INTR_WORD_OUT_ID`, `SIGGEN_RECV_CTL_ID`, `INTR_RESERVED_ID`, `DAEMON_INTR_ID`, `ADMIN_INTR_ID`, `USER_INTR_ID`, `INTR_SOURCE_PORTS`, `INTR_RESERVED_HI_SHIFT`, `INTR_RESERVED_HI_MASK`, `intr_word_out`, `siggen_recv_ctl`, `intr_reserved`, `daemon_intr`, `admin_intr`, `user_intr`, `intr_source_ports`, `intr_source_of`, `is_trusted_intr_source`, `low_priority_bus`, `external_rx`, `external_tx`, `nexus_control_lane_ids`, `in_low_priority_range`, `in_external_range`, `external_is_tx`, `NEXUS_BUS_LINK_ID`, `NEXUS_LINK_PIPELINE_SHIFT`, `NEXUS_LINK_PIPELINE_MASK`, `NEXUS_LINK_SIGGEN_SHIFT`, `NEXUS_LINK_SIGGEN_MASK`, `MAX_PIPELINE_INSTANCES`, `nexus_bus_link`, `encode_nexus_link`, `nexus_link_pipeline`, `nexus_link_siggen`, `MODULE_CTL_LOCAL_SHIFT`, `MODULE_CTL_LOCAL_MASK`, `module_ctl_key`, `module_ctl_pipeline`, `module_ctl_local`, `SIGGEN_BUS_BASE`, `SIGGEN_BUS_END`, `SIGGEN_BUS_PORTS`, `SIGGEN_MAX_SIGNALS`, `siggen_bus`, `in_siggen_range`, `CTRL_BOOT`, `CTRL_RESET`, `CTRL_HALT`, `CTRL_LOAD_PROGRAM`, `CTRL_LOAD_LIFECYCLE`, `ID_TABLE_BAND_BASE`, `ID_TABLE_BAND_END`, `in_id_table_band`, `nvpid`, `intr_service`, `id_table_reserved`, `TABLE_CMD_OPCODE_SHIFT`, `TABLE_CMD_OPCODE_MASK`, `table_cmd_opcode`, `NVPID_OP_NOP`, `NVPID_OP_INSERT`, `NVPID_OP_UPDATE`, `NVPID_OP_REMOVE`, `NVPID_OP_QUERY`, `NVPID_OP_REAP`, `NVPID_CMD_PID_MASK`, `NVPID_ROW_FIELD_WORDS`, `NVST_NEW`, `NVST_READY`, `NVST_RUNNING`, `NVST_DETACH`, `NVST_QUEUED`, `NVST_BLOCKED`, `NVST_STOPPED`, `NVST_ZOMBIE`, `ISR_OP_NOP`, `ISR_OP_INSERT`, `ISR_OP_UPDATE`, `ISR_OP_REMOVE`, `ISR_OP_QUERY`, `ISR_CMD_TABLE_SHIFT`, `ISR_CMD_TABLE_MASK`, `ISR_TABLE_INBOUND`, `ISR_TABLE_OUTBOUND`, `ISR_CMD_INTR_ID_MASK`, `ISR_ROW_FIELD_WORDS`, `INTR_WORD_FLAG_ID_SHIFT`, `INTR_WORD_FLAG_ID_MASK`, `intr_word_flag_id`, `__all__`
- **Utility Module [`pipeline/models/permissions.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/permissions.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `GroupSpec`, `AccessDenied`, `__init__`, `is_group`, `group_id`, `group_name`, `group_tier`, `accessed_by`, `accesses_to`, `can_access`, `_group_id_safe`, `require_access`, `self_group`, `can_reach`, `require_reach`, `accept_from`
- **Utility Module [`pipeline/models/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_graph_anchor`, `_as_group`, `_topological_order`, `_json_safe`, `_Ownership`, `AdvancedPipeline`, `__init__`, `group`, `can_reach`, `require_reach`, `accept_from`, `require_accept_from`, `build`, `generation`, `_get_module_for_node`, `_successors_of`, `_resolve_adaptive_policy`, `_adaptive_ctx`, `_input_validation_gate`, `_gather_input`, `_reconcile_concat_legs`, `forward`, `dummy_propagate`, `check`, `forward_pass_test`, `backprop_test`, `params_calculator`, `_config_optimizer`, `control`, `set_signal`, `get_signal`, `raise_signal_interrupt`, `bind_vpu`, `register_dynamic_modules`, `_host`, `_vpu`, `_nexus_pipeline_id`, `_nexus_warn`, `_build_nexus_tables`, `_control_fields_of`, `flags`, `low_priority_flags`, `auto_registry`, `lock_flags`, `apply_flags`, `apply_siggen_recv_ctl`, `siggen_source_open`, `receive_siggen_signals`, `_clip_bus`, `_apply_registry`, `_apply_flag_value`, `register_config_modules`, `activate_config`, `_set_external`, `_emit_words`, `emit_intr_word`, `emit_flag`, `set_interrupt_trigger_width`, `trigger_interrupt`, `interrupt_signal`, `interrupt_pending`, `pending_interrupts`, `acknowledge_interrupt_registered`, `mark_interrupt_done`, `emit_external_output`, `get_external_inputs`, `flush_external_outbox`, `bind_vpu_control`, `_node_for_index`, `_index_for_node`, `_resolve_device`, `set_module_control`, `_own_module_control`, `_module_ctl_key`, `apply_module_control`, `pull_vpu_control`, `get_input_shape`, `get_output_shape`, `get_param_ranges`, `get_version_stamp`, `get_class_type`, `to_advanced_pipeline`, `get_system_pipeline`, `get_metadata_store`, `get_graph_anchor`, `get_manifest`, `etp_profiler`, `freeze_nodes`, `thaw_nodes`, `state_get`, `state_set`, `save_model`, `_decoder_state`, `_config_state`, `_vpu_state`, `save_pretrain`, `from_pretrain`, `get_optimizer`, `get_scheduler`, `quantize_pipeline`, `export_onnx`, `SigGenPipeline`, `_is_control_block`, `generate_signals`, `_coerce_words`, `emit_signals`
- **Utility Module [`pipeline/models/tests/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/tests/__init__.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/models/tests/test_cfgmgr.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/tests/test_cfgmgr.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_BACKEND_ROOT`, `FeatIn`, `__init__`, `forward`, `SeqResample`, `WidthAttr`, `_lazy`, `test_registry_resolves_aliases_to_cfgmgr`, `test_mode_opcode_selects_mode_name`, `test_normal_is_pure_passthrough_no_surface`, `test_lazy_passthrough_and_empty_adapters`, `test_reconcile_tier2_projection_cached_and_trainable`, `test_adapter_persists_in_state_dict`, `test_reconcile_tier1_reconfigures_linear_in_place`, `test_reconcile_tier2_1x1_conv_channel_projection`, `test_strict_weight_free_and_raises`, `test_pipeline_global_lazy_heals_reconfigure`, `test_pipeline_global_lazy_builds_tier2_adapter`, `test_pipeline_global_strict_surfaces_mismatch`, `test_pipeline_local_lazy_scoped_to_successor_module`, `test_pipeline_global_conflict_strict_beats_lazy`, `test_concernA_live_rebuild_warns_demo_silent`, `test_concernA_end_to_end_live_forward_warns`, `test_concernB_retry_failure_warns_then_degrades`, `test_reconcile_legs_harmonizes_interior_dims`, `test_reconcile_legs_passthrough_when_already_aligned`, `test_reconcile_legs_idempotent_same_adapter_reused`, `test_reconcile_legs_leaves_unbridgeable_leg_untouched`, `test_pipeline_global_lazy_reconciles_concat_fanin`, `test_pipeline_ungoverned_concat_mismatch_surfaces`, `test_reconcile_tier1_reconfigures_conv2d_in_channels`, `test_reconcile_tier1_reconfigures_conv1d_in_channels`, `test_reconcile_tier1_conv_live_forward_warns`, `test_reconcile_grouped_conv_falls_back_to_tier2_adapter`, `test_expected_in_recognizes_broadened_width_attrs`, `test_channel_width_rank3_heals_axis1_not_last`, `test_channel_width_rank5_heals_axis1_conv3d`, `test_trailing_width_rank3_projects_last_axis`, `test_override_exposes_control_surface_others_do_not`, `test_siggen_allows_nonoverride_cfgmgr_rejects_override`, `main`
- **Utility Module [`pipeline/models/tests/test_nexus_control.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/tests/test_nexus_control.py)** — source items: `_BACKEND_ROOT`, `_override`, `MM_ROUTER`, `MM_OVERRIDE`, `_build_router`, `_build_override`, `_mid_of`, `_in_state_dict`, `test_extract_bits_and_flag_value`, `test_registry_add_decode_roundtrip`, `test_registry_lock_and_mutable`, `test_intr_word_roundtrip_and_masking`, `test_auto_registry_links_and_readonly`, `test_forward_applies_value_flag`, `test_forward_applies_route_flag`, `test_low_priority_bus_applies`, `test_intr_apply_flag_restricts_to_one`, `test_bus_capacity_clamped`, `test_config_modules_persist_and_activate`, `test_emit_intr_and_external_through_vpu`, `test_outbox_buffer_then_flush`, `test_lock_flags_freezes_both`, `test_forward_stashes_external_inputs`, `test_value_flag_is_signed_over_field_width`, `test_explicit_flag_id_over_wire_warns`, `test_duplicate_flag_id_in_load_warns`, `test_bus_mismatch_coerced_and_warns`, `test_intr_word_nonzero_when_warns`, `test_intr_source_classification`, `test_intr_source_ports_parity_across_mirrors`, `test_siggen_recv_codec_roundtrip_and_masking`, `test_apply_siggen_recv_ctl_open_close_oneshot`, `test_siggen_recv_nonzero_when_warns`, `test_forward_applies_siggen_recv_ctl`, `test_receive_siggen_gate_actually_gates`, `test_receive_siggen_count_budget_and_oneshot`, `test_check_intr_reserved_bits_48_63`, `main`
- **Utility Module [`pipeline/models/tests/test_nexus_host.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/tests/test_nexus_host.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_BACKEND_ROOT`, `MERMAID`, `_modules`, `_build_adv`, `_build_siggen`, `_RecordingVPU`, `__init__`, `write_port`, `read_port`, `set_module_control`, `get_pipeline_control`, `words_on`, `test_binding_table_pk_and_unique_fks`, `test_host_register_and_bind`, `test_cardinality_one_host_per_pipeline`, `test_link_word_roundtrip`, `test_siggen_rejects_control_blocks`, `test_siggen_control_is_restricted_noop`, `test_siggen_forward_emits_signals`, `test_save_from_pretrain_roundtrip`, `test_migration_atomic_never_orphaned`, `test_migration_rebinds_when_siggen_on_target`, `test_siggen_forward_routes_to_recording_vpu`, `test_route_siggen_returns_zero_without_vpu`, `test_migration_carries_control_without_clobbering_coresidents`, `main`
- **Utility Module [`pipeline/os/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/os/flag_registry.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/flag_registry.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/os/inference_blocks.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/inference_blocks.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_is_dlmodule`, `_has_real_verb`, `pick_verb`, `invoke_inference_block`, `_REGISTRY_BUILT`, `register_inference_source`, `_build_registry`, `list_inference_blocks`, `_instantiate`, `get_inference_block`, `_classes_from`, `_classes_from_dotted`, `_source_decoding_strategies`, `_source_agent_orchestration`, `_source_eval_graph`, `_source_metrics`, `_source_validation_blocks`, `_source_model_sub_blocks`, `_register_inference_catalogs`, `_register_builtin_sources`, `__all__`
- **Utility Module [`pipeline/os/mermaid_parser.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/mermaid_parser.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/os/nexus_host.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/nexus_host.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_load_os_vpu`, `NexusOSVPUHost`, `__init__`, `__all__`

```vetra
$namespace: "std::dl::pipeline_utils::core";
# Source utility file: pipeline/models/moe/stacks/__init__.py
$module: "pipeline::models::moe::stacks::__init__" {
    $const: Any STACKS;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/stacks/_common.py
$module: "pipeline::models::moe::stacks::_common" {
    $fn: "call_stage"(Any module, Any x, Option[Any] context <- None) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/stacks/hierarchical.py
$module: "pipeline::models::moe::stacks::hierarchical" {
    $cls: "HierarchicalMoE": MoEBase {
        $mtd: $init(Any d_model, Any num_heads, Option[Any] levels <- None, Option[Any] top_experts <- None, Option[Any] micro_experts_per_head <- None, Option[Any] nano_blocks <- None, Option[Any] nano_experts_per_block <- None, Option[Any] router <- None, Option[Any] gate_mode <- None, **Any kwargs) -> HierarchicalMoE; $mtd: "from_branch_plan"(Any d_model, Any num_heads, Any plan, **Any kwargs) -> Any; $mtd: "from_spec"(Any d_model, Any num_heads, Any spec, **Any kwargs) -> Any;
        $mtd: $fw(Any x, Option[Any] context <- None) -> TorchTensor[Any]; $mtd: "get_class_type"() -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/stacks/parallel.py
$module: "pipeline::models::moe::stacks::parallel" {
    $cls: "ParallelExpertStack": MoEBase {
        $mtd: $init(Any branches, Any d_model, Option[Any] combine <- None, Option[Any] granularity <- None, **Any kwargs) -> ParallelExpertStack; $mtd: $fw(Any x, Option[Any] context <- None) -> TorchTensor[Any]; $mtd: "get_class_type"() -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/moe/stacks/sequential.py
$module: "pipeline::models::moe::stacks::sequential" {
    $cls: "SequentialExpertStack": MoEBase {
        $mtd: $init(Any stages, Option[Any] d_model <- None, Option[Any] mode <- None, Option[Any] norm <- None, **Any kwargs) -> SequentialExpertStack; $mtd: $fw(Any x, Option[Any] context <- None) -> TorchTensor[Any]; $mtd: "get_class_type"() -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/models/nexus_host.py
$module: "pipeline::models::nexus_host" {
    $const: Any MAX_PIPELINE_INSTANCES;
    $const: Any MAX_SIGGEN_INSTANCES;
    $fn: "_peer_group"(Any other) -> Any;
    $cls: "BindingTable" {
        $mtd: $init() -> BindingTable; $mtd: "bind"(Any adv_id, Any sig_id) -> Any; $mtd: "unbind"(Any bind_id) -> Any;
        $mtd: "unbind_adv"(Any adv_id) -> Any; $mtd: "unbind_sig"(Any sig_id) -> Any; $mtd: "by_adv"(Any adv_id) -> Any;
        $mtd: "by_sig"(Any sig_id) -> Any; $mtd: "rows"() -> Any; $mtd: "$len"() -> Any;
    }
    $cls: "NexusVPUHost" {
        $mtd: $init(Option[Any] vpu <- None) -> NexusVPUHost; $mtd: "vpu"() -> Any; $mtd: "binding_table"() -> Any;
        $mtd: "pipelines"() -> Any; $mtd: "siggens"() -> Any; $mtd: "self_group"() -> Any;
        $mtd: "can_access"(Any other) -> Any; $mtd: "accept_from"(Any other) -> Any; $mtd: "require_access"(Any other) -> Any;
        $mtd: "invoke"(Any op, Option[Any] args_json <- None) -> Any; $mtd: "_alloc_adv_id"() -> Any; $mtd: "_alloc_sig_id"() -> Any;
        $mtd: "register_pipeline"(Any pipeline, Option[Any] adv_id <- None) -> Any; $mtd: "_attach_vpu"(Any pipeline) -> Any; $mtd: "detach_pipeline"(Any pipeline) -> Any;
        $mtd: "register_siggen"(Any siggen, Option[Any] sig_id <- None) -> Any; $mtd: "bind"(Any pipeline, Any siggen) -> Any; $mtd: "unbind"(Any pipeline) -> Any;
        $mtd: "_require_adv_id"(Any pipeline) -> Any; $mtd: "_require_sig_id"(Any siggen) -> Any; $mtd: "link_word"(Any pipeline, Option[Any] siggen_field <- None) -> Any;
        $mtd: "resolve_link_word"(Any word) -> Any; $mtd: "migrate_pipeline"(Any pipeline, Any target) -> Any; $mtd: "_bound_siggen"(Any adv_id) -> Any;
        $mtd: "export_pipeline_state"(Any pipeline) -> Any; $mtd: "_own_control_records"(Any ctrl, Any adv_id) -> Any; $mtd: "import_pipeline_state"(Any adv_id, Any state) -> Any;
        $mtd: "_link_geometry"() -> Any; $mtd: "route_siggen_signals"(Any words, Option[Any] target <- None) -> Any;
    }
    $fn: "_jsonable"(Any obj) -> Any;
    $fn: "_iter_control_records"(Any ctrl) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/nexus_ports.py
$module: "pipeline::models::nexus_ports" {
    $const: Any _PORTS_JSON;
    $const: Any _LOCK;
    $const: Any MAX_WIDTH_MULTIPLIER;
    $const: Any MAX_PORT_ID;
    $const: Any PORT_ID_SPACE;
    $fn: "is_valid_port_id"(Any port_id) -> Any;
    $fn: "_parse_int"(Any value) -> Any;
    $fn: "_load"() -> Any;
    $fn: "reload"() -> Any;
    $fn: "spec"(Any name) -> Any;
    $fn: "port_id"(Any name) -> Any;
    $fn: "port_width"(Any name) -> Any;
    $fn: "port_slots"(Any name) -> Any;
    $fn: "port_bits"(Any name) -> Any;
    $fn: "memory_kind_code"(Any name) -> Any;
    $fn: "device_kind_code"(Any name) -> Any;
    $const: Any CLUSTER_LANES;
    $const: Any CLUSTER_PEERS_PER_LANE;
    $const: Any CLUSTER_SLOT_BITS;
    $const: Any CLUSTER_PEERS;
    $fn: "cluster_topology_code"(Any name) -> Any;
    $fn: "control"() -> Any;
    $fn: "instruction"() -> Any;
    $fn: "data_io"() -> Any;
    $fn: "flags"() -> Any;
    $fn: "daemon_tx"() -> Any;
    $fn: "daemon_rx"() -> Any;
    $fn: "pipeline_ctl_0"() -> Any;
    $fn: "pipeline_ctl_1"() -> Any;
    $fn: "pipeline_ctl_2"() -> Any;
    $fn: "pipeline_ctl_3"() -> Any;
    $fn: "warnings"() -> Any;
    $fn: "errors"() -> Any;
    $fn: "cluster"(Any n) -> Any;
    $fn: "cluster_peer"(Any p) -> Any;
    $const: Any NEXUS_CONTROL_LANES;
    $const: Any NEXUS_CONTROL_MAX_WORDS;
    $const: Any LOW_PRIORITY_BASE;
    $const: Any LOW_PRIORITY_END;
    $const: Any LOW_PRIORITY_PORTS;
    $const: Any LOW_PRIORITY_MAX_WORDS;
    $const: Any EXTERNAL_IO_BASE;
    $const: Any EXTERNAL_IO_END;
    $const: Any EXTERNAL_IO_PORTS;
    $const: Any EXTERNAL_RX_BASE;
    $const: Any EXTERNAL_TX_BASE;
    $const: Any INTR_WORD_ID;
    $fn: "intr_word"() -> Any;
    $const: Any INTR_WORD_OUT_ID;
    $const: Any SIGGEN_RECV_CTL_ID;
    $const: Any INTR_RESERVED_ID;
    $const: Any DAEMON_INTR_ID;
    $const: Any ADMIN_INTR_ID;
    $const: Any USER_INTR_ID;
    $const: Any INTR_SOURCE_PORTS;
    $const: Any INTR_RESERVED_HI_SHIFT;
    $const: Any INTR_RESERVED_HI_MASK;
    $fn: "intr_word_out"() -> Any;
    $fn: "siggen_recv_ctl"() -> Any;
    $fn: "intr_reserved"() -> Any;
    $fn: "daemon_intr"() -> Any;
    $fn: "admin_intr"() -> Any;
    $fn: "user_intr"() -> Any;
    $fn: "intr_source_ports"() -> Any;
    $fn: "intr_source_of"(Any port_id_val) -> Any;
    $fn: "is_trusted_intr_source"(Any port_id_val) -> Any;
    $fn: "low_priority_bus"() -> Any;
    $fn: "external_rx"() -> Any;
    $fn: "external_tx"() -> Any;
    $fn: "nexus_control_lane_ids"() -> Any;
    $fn: "in_low_priority_range"(Any port_id_val) -> Any;
    $fn: "in_external_range"(Any port_id_val) -> Any;
    $fn: "external_is_tx"(Any port_id_val) -> Any;
    $const: Any NEXUS_BUS_LINK_ID;
    $const: Any NEXUS_LINK_PIPELINE_SHIFT;
    $const: Any NEXUS_LINK_PIPELINE_MASK;
    $const: Any NEXUS_LINK_SIGGEN_SHIFT;
    $const: Any NEXUS_LINK_SIGGEN_MASK;
    $const: Any MAX_PIPELINE_INSTANCES;
    $fn: "nexus_bus_link"() -> Any;
    $fn: "encode_nexus_link"(Any pipeline_sel, Option[Any] siggen_field <- None) -> Any;
    $fn: "nexus_link_pipeline"(Any word) -> Any;
    $fn: "nexus_link_siggen"(Any word) -> Any;
    $const: Any MODULE_CTL_LOCAL_SHIFT;
    $const: Any MODULE_CTL_LOCAL_MASK;
    $fn: "module_ctl_key"(Any pipeline_sel, Any local_idx) -> Any;
    $fn: "module_ctl_pipeline"(Any key) -> Any;
    $fn: "module_ctl_local"(Any key) -> Any;
    $const: Any SIGGEN_BUS_BASE;
    $const: Any SIGGEN_BUS_END;
    $const: Any SIGGEN_BUS_PORTS;
    $const: Any SIGGEN_MAX_SIGNALS;
    $fn: "siggen_bus"() -> Any;
    $fn: "in_siggen_range"(Any port_id_val) -> Any;
    $const: Any CTRL_BOOT;
    $const: Any CTRL_RESET;
    $const: Any CTRL_HALT;
    $const: Any CTRL_LOAD_PROGRAM;
    $const: Any CTRL_LOAD_LIFECYCLE;
    $const: Any ID_TABLE_BAND_BASE;
    $const: Any ID_TABLE_BAND_END;
    $fn: "in_id_table_band"(Any port_id_val) -> Any;
    $fn: "nvpid"() -> Any;
    $fn: "intr_service"() -> Any;
    $fn: "id_table_reserved"(Any slot) -> Any;
    $const: Any TABLE_CMD_OPCODE_SHIFT;
    $const: Any TABLE_CMD_OPCODE_MASK;
    $fn: "table_cmd_opcode"(Any word) -> Any;
    $const: Any NVPID_OP_NOP;
    $const: Any NVPID_OP_INSERT;
    $const: Any NVPID_OP_UPDATE;
    $const: Any NVPID_OP_REMOVE;
    $const: Any NVPID_OP_QUERY;
    $const: Any NVPID_OP_REAP;
    $const: Any NVPID_CMD_PID_MASK;
    $const: Any NVPID_ROW_FIELD_WORDS;
    $const: Any NVST_NEW;
    $const: Any NVST_READY;
    $const: Any NVST_RUNNING;
    $const: Any NVST_DETACH;
    $const: Any NVST_QUEUED;
    $const: Any NVST_BLOCKED;
    $const: Any NVST_STOPPED;
    $const: Any NVST_ZOMBIE;
    $const: Any ISR_OP_NOP;
    $const: Any ISR_OP_INSERT;
    $const: Any ISR_OP_UPDATE;
    $const: Any ISR_OP_REMOVE;
    $const: Any ISR_OP_QUERY;
    $const: Any ISR_CMD_TABLE_SHIFT;
    $const: Any ISR_CMD_TABLE_MASK;
    $const: Any ISR_TABLE_INBOUND;
    $const: Any ISR_TABLE_OUTBOUND;
    $const: Any ISR_CMD_INTR_ID_MASK;
    $const: Any ISR_ROW_FIELD_WORDS;
    $const: Any INTR_WORD_FLAG_ID_SHIFT;
    $const: Any INTR_WORD_FLAG_ID_MASK;
    $fn: "intr_word_flag_id"(Any word) -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/models/permissions.py
$module: "pipeline::models::permissions" {
    $const: Any $exports;
    $cls: "GroupSpec" {
    }
    $cls: "AccessDenied": PermissionError {
        $mtd: $init(Any from_group, Any to_group) -> AccessDenied;
    }
    $fn: "is_group"(Any g) -> Any;
    $fn: "group_id"(Any group) -> Any;
    $fn: "group_name"(Any g) -> Any;
    $fn: "group_tier"(Any g) -> Any;
    $fn: "accessed_by"(Any g) -> Any;
    $fn: "accesses_to"(Any g) -> Any;
    $fn: "can_access"(Any from_group, Any to_group) -> Any;
    $fn: "_group_id_safe"(Any group) -> Any;
    $fn: "require_access"(Any from_group, Any to_group) -> Any;
    $fn: "self_group"() -> Any;
    $fn: "can_reach"(Any to) -> Any;
    $fn: "require_reach"(Any to) -> Any;
    $fn: "accept_from"(Any other) -> Any;
}
# Source utility file: pipeline/models/pipeline.py
$module: "pipeline::models::pipeline" {
    $fn: "_graph_anchor"(Any s) -> Any;
    $fn: "_as_group"(Any other) -> Any;
    $fn: "_topological_order"(Any edges, Any nodes) -> Any;
    $fn: "_json_safe"(Any obj, Option[Any] _depth <- None) -> Any;
    $cls: "_Ownership": NamedTuple {
    }
    $cls: "AdvancedPipeline": DLModule {
        $mtd: $init(Any mermaid_flowchart, Any modules, Option[Any] configs <- None, Option[Any] overriding_params <- None, Option[Any] device <- None, Option[Any] dtype <- None, Option[Any] flags <- None, Option[Any] nexus_low_priority_flags <- None, Option[Any] module_configs <- None, **Any kwargs) -> AdvancedPipeline; $mtd: "group"() -> Any; $mtd: "can_reach"(Any other) -> Any;
        $mtd: "require_reach"(Any other) -> Any; $mtd: "accept_from"(Any other) -> Any; $mtd: "require_accept_from"(Any other) -> Any;
        $mtd: "build"() -> Any; $mtd: "generation"(Any modules) -> Any; $mtd: "_get_module_for_node"(Any node_id) -> Any;
        $mtd: "_successors_of"(Any nid) -> Any; $mtd: "_resolve_adaptive_policy"(Option[Any] force <- None) -> Any; $mtd: "_adaptive_ctx"(Any nid, Any inp) -> Any;
        $mtd: "_input_validation_gate"(Any x, Any node_id) -> Any; $mtd: "_gather_input"(Any nid, Any node_outputs, Any fallback) -> Any; $mtd: "_reconcile_concat_legs"(Any nid, Any tensors) -> Any;
        $mtd: $fw(Any x, Option[Any] nexus_control_signals <- None, *Any external_args, Option[Any] intr_word <- None, Option[Any] nexus_low_priority_signal_bus <- None, Option[Any] siggen_recv_ctl <- None, **Any external_inputs) -> TorchTensor[Any]; $mtd: "dummy_propagate"(Any input_shape) -> Any; $mtd: "check"(Option[Any] input_shape <- None, Option[Any] gradient_clip_max_norm <- None) -> Any;
        $mtd: "forward_pass_test"(Any input_shape, Option[Any] check_nan_inf <- None) -> Any; $mtd: "backprop_test"(Any input_shape, Option[Any] check_grad_norms <- None, Option[Any] gradient_clip_max_norm <- None) -> Any; $mtd: "params_calculator"() -> Any;
        $mtd: "_config_optimizer"() -> Any; $mtd: "control"(Option[Any] signals <- None) -> Any; $mtd: "set_signal"(Any name, Any value) -> Any;
        $mtd: "get_signal"(Any name, Option[Any] default <- None) -> Any; $mtd: "raise_signal_interrupt"(Any line, Option[Any] payload <- None) -> Any; $mtd: "bind_vpu"(Any source) -> Any;
        $mtd: "register_dynamic_modules"() -> Any; $mtd: "_host"() -> Any; $mtd: "_host"(Any value) -> Any;
        $mtd: "_vpu"() -> Any; $mtd: "_vpu"(Any value) -> Any; $mtd: "_nexus_pipeline_id"() -> Any;
        $mtd: "_nexus_pipeline_id"(Any value) -> Any; $mtd: "_nexus_warn"(Any msg) -> Any; $mtd: "_build_nexus_tables"() -> Any;
        $mtd: "_control_fields_of"(Any blk) -> Any; $mtd: "flags"() -> Any; $mtd: "low_priority_flags"() -> Any;
        $mtd: "auto_registry"() -> Any; $mtd: "lock_flags"(Option[Any] locked <- None) -> Any; $mtd: "apply_flags"(Option[Any] control_words <- None, Option[Any] low_priority_words <- None, Option[Any] intr_word <- None) -> Any;
        $mtd: "apply_siggen_recv_ctl"(Any word) -> Any; $mtd: "siggen_source_open"(Any siggen_sel) -> Any; $mtd: "receive_siggen_signals"(Any words, Any siggen_sel) -> Any;
        $mtd: "_clip_bus"(Any name, Any words, Any cap) -> Any; $mtd: "_apply_registry"(Any registry, Any words, Any counts, Any only_flag) -> Any; $mtd: "_apply_flag_value"(Any flag, Any value) -> Any;
        $mtd: "register_config_modules"() -> Any; $mtd: "activate_config"(Any config_id) -> Any; $mtd: "_set_external"(Any key, Any value) -> Any;
        $mtd: "_emit_words"(Any port_name, Any words) -> Any; $mtd: "emit_intr_word"(Any kind, Option[Any] flag_id <- None, Option[Any] when <- None, Option[Any] arg <- None) -> Any; $mtd: "emit_flag"(Any flag_id, Option[Any] when <- None) -> Any;
        $mtd: "set_interrupt_trigger_width"(Any width) -> Any; $mtd: "trigger_interrupt"(Any flag_id, Option[Any] when <- None, Option[Any] emit <- None) -> Any; $mtd: "interrupt_signal"(Option[Any] width <- None) -> Any;
        $mtd: "interrupt_pending"(Option[Any] flag_id <- None) -> Any; $mtd: "pending_interrupts"() -> Any; $mtd: "acknowledge_interrupt_registered"(Any flag_id) -> Any;
        $mtd: "mark_interrupt_done"(Any flag_id) -> Any; $mtd: "emit_external_output"(Any payload, Option[Any] port <- None, Option[Any] announce <- None) -> Any; $mtd: "get_external_inputs"() -> Any;
        $mtd: "flush_external_outbox"() -> Any; $mtd: "bind_vpu_control"(Any vpu) -> Any; $mtd: "_node_for_index"(Any key) -> Any;
        $mtd: "_index_for_node"(Any node) -> Any; $mtd: "_resolve_device"(Any memory_kind, Any device_kind) -> Any; $mtd: "set_module_control"(Any node, Option[Any] memory_kind <- None, Option[Any] device_kind <- None, Option[Any] flags <- None) -> Any;
        $mtd: "_own_module_control"(Any raw) -> Any; $mtd: "_module_ctl_key"(Any local_idx) -> Any; $mtd: "apply_module_control"(Option[Any] control_map <- None) -> Any;
        $mtd: "pull_vpu_control"() -> Any; $mtd: "get_input_shape"() -> Any; $mtd: "get_output_shape"() -> Any;
        $mtd: "get_param_ranges"() -> Any; $mtd: "get_version_stamp"() -> Any; $mtd: "get_class_type"() -> Any;
        $mtd: "to_advanced_pipeline"() -> Any; $mtd: "get_system_pipeline"() -> Any; $mtd: "get_metadata_store"() -> Any;
        $mtd: "get_graph_anchor"() -> Any; $mtd: "get_manifest"() -> Any; $mtd: "etp_profiler"(Any input_shape) -> Any;
        $mtd: "freeze_nodes"(Any node_ids) -> Any; $mtd: "thaw_nodes"(Any node_ids) -> Any; $mtd: "state_get"(Any key) -> Any;
        $mtd: "state_set"(Any key, Any value) -> Any; $mtd: "save_model"(Any save_path, Option[Any] save_type <- None, *Any args, **Any kwargs) -> Any; $mtd: "_decoder_state"() -> Any;
        $mtd: "_config_state"() -> Any; $mtd: "_vpu_state"() -> Any; $mtd: "save_pretrain"(Any save_dir, *Any args, **Any kwargs) -> Any;
        $mtd: "from_pretrain"(Any load_dir, Option[Any] modules <- None, *Any args, **Any kwargs) -> Any; $mtd: "get_optimizer"(Any name, Option[Any] lr <- None, **Any kwargs) -> Any; $mtd: "get_scheduler"(Any optimizer, Any scheduler_type, **Any kwargs) -> Any;
        $mtd: "quantize_pipeline"(Option[Any] mode <- None) -> Any; $mtd: "export_onnx"(Any output_path, Option[Any] input_shape <- None, Option[Any] opset <- None) -> Any;
    }
    $cls: "SigGenPipeline": AdvancedPipeline {
        $mtd: $init(Any mermaid_flowchart, Any modules, *Any args, Option[Any] signal_fn <- None, **Any kwargs) -> SigGenPipeline; $mtd: "_is_control_block"(Any mod) -> Any; $mtd: "generation"(Any modules) -> Any;
        $mtd: "control"(Option[Any] signals <- None) -> Any; $mtd: "bind_vpu_control"(Any vpu) -> Any; $mtd: "generate_signals"(Any output) -> Any;
        $mtd: "_coerce_words"(Any payload) -> Any; $mtd: "emit_signals"(Any words, Option[Any] targets <- None, Option[Any] siggen_field <- None) -> Any; $mtd: $fw(Any x, *Any external_args, Option[Any] targets <- None, Option[Any] emit <- None, **Any external_inputs) -> TorchTensor[Any];
    }
}
# Source utility file: pipeline/models/tests/__init__.py
$module: "pipeline::models::tests::__init__" {
}
# Source utility file: pipeline/models/tests/test_cfgmgr.py
$module: "pipeline::models::tests::test_cfgmgr" {
    $const: Any _BACKEND_ROOT;
    $cls: "FeatIn": nn.Module {
        $mtd: $init(Any in_features, Any out_features) -> FeatIn; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "SeqResample": nn.Module {
        $mtd: $init(Any out_t) -> SeqResample; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "WidthAttr": nn.Module {
        $mtd: $init(Any attr, Any width, Any out) -> WidthAttr; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $fn: "_lazy"() -> Any;
    $fn: "test_registry_resolves_aliases_to_cfgmgr"() -> Any;
    $fn: "test_mode_opcode_selects_mode_name"() -> Any;
    $fn: "test_normal_is_pure_passthrough_no_surface"() -> Any;
    $fn: "test_lazy_passthrough_and_empty_adapters"() -> Any;
    $fn: "test_reconcile_tier2_projection_cached_and_trainable"() -> Any;
    $fn: "test_adapter_persists_in_state_dict"() -> Any;
    $fn: "test_reconcile_tier1_reconfigures_linear_in_place"() -> Any;
    $fn: "test_reconcile_tier2_1x1_conv_channel_projection"() -> Any;
    $fn: "test_strict_weight_free_and_raises"() -> Any;
    $fn: "test_pipeline_global_lazy_heals_reconfigure"() -> Any;
    $fn: "test_pipeline_global_lazy_builds_tier2_adapter"() -> Any;
    $fn: "test_pipeline_global_strict_surfaces_mismatch"() -> Any;
    $fn: "test_pipeline_local_lazy_scoped_to_successor_module"() -> Any;
    $fn: "test_pipeline_global_conflict_strict_beats_lazy"() -> Any;
    $fn: "test_concernA_live_rebuild_warns_demo_silent"() -> Any;
    $fn: "test_concernA_end_to_end_live_forward_warns"() -> Any;
    $fn: "test_concernB_retry_failure_warns_then_degrades"() -> Any;
    $fn: "test_reconcile_legs_harmonizes_interior_dims"() -> Any;
    $fn: "test_reconcile_legs_passthrough_when_already_aligned"() -> Any;
    $fn: "test_reconcile_legs_idempotent_same_adapter_reused"() -> Any;
    $fn: "test_reconcile_legs_leaves_unbridgeable_leg_untouched"() -> Any;
    $fn: "test_pipeline_global_lazy_reconciles_concat_fanin"() -> Any;
    $fn: "test_pipeline_ungoverned_concat_mismatch_surfaces"() -> Any;
    $fn: "test_reconcile_tier1_reconfigures_conv2d_in_channels"() -> Any;
    $fn: "test_reconcile_tier1_reconfigures_conv1d_in_channels"() -> Any;
    $fn: "test_reconcile_tier1_conv_live_forward_warns"() -> Any;
    $fn: "test_reconcile_grouped_conv_falls_back_to_tier2_adapter"() -> Any;
    $fn: "test_expected_in_recognizes_broadened_width_attrs"() -> Any;
    $fn: "test_channel_width_rank3_heals_axis1_not_last"() -> Any;
    $fn: "test_channel_width_rank5_heals_axis1_conv3d"() -> Any;
    $fn: "test_trailing_width_rank3_projects_last_axis"() -> Any;
    $fn: "test_override_exposes_control_surface_others_do_not"() -> Any;
    $fn: "test_siggen_allows_nonoverride_cfgmgr_rejects_override"() -> Any;
    $fn: "main"() -> Any;
}
# Source utility file: pipeline/models/tests/test_nexus_control.py
$module: "pipeline::models::tests::test_nexus_control" {
    $const: Any _BACKEND_ROOT;
    $fn: "_override"(**Any kw) -> Any;
    $const: Any MM_ROUTER;
    $const: Any MM_OVERRIDE;
    $fn: "_build_router"() -> Any;
    $fn: "_build_override"(**Any kw) -> Any;
    $fn: "_mid_of"(Any pipe, Any cls_name) -> Any;
    $fn: "_in_state_dict"(Any pipe, Any tensor) -> Any;
    $fn: "test_extract_bits_and_flag_value"() -> Any;
    $fn: "test_registry_add_decode_roundtrip"() -> Any;
    $fn: "test_registry_lock_and_mutable"() -> Any;
    $fn: "test_intr_word_roundtrip_and_masking"() -> Any;
    $fn: "test_auto_registry_links_and_readonly"() -> Any;
    $fn: "test_forward_applies_value_flag"() -> Any;
    $fn: "test_forward_applies_route_flag"() -> Any;
    $fn: "test_low_priority_bus_applies"() -> Any;
    $fn: "test_intr_apply_flag_restricts_to_one"() -> Any;
    $fn: "test_bus_capacity_clamped"() -> Any;
    $fn: "test_config_modules_persist_and_activate"() -> Any;
    $fn: "test_emit_intr_and_external_through_vpu"() -> Any;
    $fn: "test_outbox_buffer_then_flush"() -> Any;
    $fn: "test_lock_flags_freezes_both"() -> Any;
    $fn: "test_forward_stashes_external_inputs"() -> Any;
    $fn: "test_value_flag_is_signed_over_field_width"() -> Any;
    $fn: "test_explicit_flag_id_over_wire_warns"() -> Any;
    $fn: "test_duplicate_flag_id_in_load_warns"() -> Any;
    $fn: "test_bus_mismatch_coerced_and_warns"() -> Any;
    $fn: "test_intr_word_nonzero_when_warns"() -> Any;
    $fn: "test_intr_source_classification"() -> Any;
    $fn: "test_intr_source_ports_parity_across_mirrors"() -> Any;
    $fn: "test_siggen_recv_codec_roundtrip_and_masking"() -> Any;
    $fn: "test_apply_siggen_recv_ctl_open_close_oneshot"() -> Any;
    $fn: "test_siggen_recv_nonzero_when_warns"() -> Any;
    $fn: "test_forward_applies_siggen_recv_ctl"() -> Any;
    $fn: "test_receive_siggen_gate_actually_gates"() -> Any;
    $fn: "test_receive_siggen_count_budget_and_oneshot"() -> Any;
    $fn: "test_check_intr_reserved_bits_48_63"() -> Any;
    $fn: "main"() -> Any;
}
# Source utility file: pipeline/models/tests/test_nexus_host.py
$module: "pipeline::models::tests::test_nexus_host" {
    $const: Any _BACKEND_ROOT;
    $const: Any MERMAID;
    $fn: "_modules"() -> Any;
    $fn: "_build_adv"() -> Any;
    $fn: "_build_siggen"() -> Any;
    $cls: "_RecordingVPU" {
        $mtd: $init() -> _RecordingVPU; $mtd: "write_port"(Any port_id, Any words) -> Any; $mtd: "read_port"(Any port_id) -> Any;
        $mtd: "set_module_control"(Any key, Any memory_kind, Any device_kind, Any flags) -> Any; $mtd: "get_pipeline_control"() -> Any; $mtd: "words_on"(Any port_id) -> Any;
    }
    $fn: "test_binding_table_pk_and_unique_fks"() -> Any;
    $fn: "test_host_register_and_bind"() -> Any;
    $fn: "test_cardinality_one_host_per_pipeline"() -> Any;
    $fn: "test_link_word_roundtrip"() -> Any;
    $fn: "test_siggen_rejects_control_blocks"() -> Any;
    $fn: "test_siggen_control_is_restricted_noop"() -> Any;
    $fn: "test_siggen_forward_emits_signals"() -> Any;
    $fn: "test_save_from_pretrain_roundtrip"() -> Any;
    $fn: "test_migration_atomic_never_orphaned"() -> Any;
    $fn: "test_migration_rebinds_when_siggen_on_target"() -> Any;
    $fn: "test_siggen_forward_routes_to_recording_vpu"() -> Any;
    $fn: "test_route_siggen_returns_zero_without_vpu"() -> Any;
    $fn: "test_migration_carries_control_without_clobbering_coresidents"() -> Any;
    $fn: "main"() -> Any;
}
# Source utility file: pipeline/os/__init__.py
$module: "pipeline::os::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/os/flag_registry.py
$module: "pipeline::os::flag_registry" {
    $const: Any $exports;
}
# Source utility file: pipeline/os/inference_blocks.py
$module: "pipeline::os::inference_blocks" {
    $fn: "_is_dlmodule"(Any block) -> Any;
    $fn: "_has_real_verb"(Any block, Any verb) -> Any;
    $fn: "pick_verb"(Any block, Option[Any] prefer <- None) -> Any;
    $fn: "invoke_inference_block"(Any block, Option[Any] payload <- None, Option[Any] prefer <- None, Option[Any] verb <- None, **Any ctx) -> Any;
    $const: Any _REGISTRY_BUILT;
    $fn: "register_inference_source"(Any name, Any loader) -> Any;
    $fn: "_build_registry"() -> Any;
    $fn: "list_inference_blocks"() -> Any;
    $fn: "_instantiate"(Any factory, **Any kwargs) -> Any;
    $fn: "get_inference_block"(Any label, **Any kwargs) -> Any;
    $fn: "_classes_from"(Any module, Option[Any] names <- None) -> Any;
    $fn: "_classes_from_dotted"(Any dotted_names) -> Any;
    $fn: "_source_decoding_strategies"() -> Any;
    $fn: "_source_agent_orchestration"() -> Any;
    $fn: "_source_eval_graph"() -> Any;
    $fn: "_source_metrics"() -> Any;
    $fn: "_source_validation_blocks"() -> Any;
    $fn: "_source_model_sub_blocks"() -> Any;
    $fn: "_register_inference_catalogs"() -> Any;
    $fn: "_register_builtin_sources"() -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/os/mermaid_parser.py
$module: "pipeline::os::mermaid_parser" {
    $const: Any $exports;
}
# Source utility file: pipeline/os/nexus_host.py
$module: "pipeline::os::nexus_host" {
    $fn: "_load_os_vpu"() -> Any;
    $cls: "NexusOSVPUHost": NexusVPUHost {
        $mtd: $init(Option[Any] vpu <- None, Option[Any] build_vpu <- None) -> NexusOSVPUHost;
    }
    $const: Any $exports;
}
```

- **Utility Module [`pipeline/os/nexus_ports.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/nexus_ports.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/os/os_blocks.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/os_blocks.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_is_dlmodule`, `_has_real_verb`, `pick_verb`, `invoke_os_block`, `_REGISTRY_BUILT`, `register_os_source`, `_build_registry`, `list_os_blocks`, `_instantiate`, `get_os_block`, `_classes_from`, `_classes_from_dotted`, `_source_scheduler`, `_source_request_dispatch`, `_source_control_systems`, `_source_distributed_coordination`, `_source_collective_comm`, `_source_network_stack`, `_source_device_runtime`, `_source_runtime_observability`, `_source_workflow_engine`, `_source_reliability`, `_source_hardware_logic`, `_source_model_sub_blocks`, `_register_os_catalogs`, `_register_builtin_sources`, `__all__`
- **Utility Module [`pipeline/os/permissions.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/permissions.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `self_group`, `can_reach`, `require_reach`, `accept_from`
- **Utility Module [`pipeline/os/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_describe`, `OSPipeline`, `build`, `_as_node_module`, `generation`, `_get_module_for_node`, `_gather_input`, `_unwrap_node_output`, `_input_validation_gate`, `forward`, `os_flow_test`, `check`, `OSSigGenPipeline`, `__all__`
- **Utility Module [`pipeline/os/tests/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/tests/__init__.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/os/tests/test_inference_vpu_integration.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/tests/test_inference_vpu_integration.py)** — source items: `_REPO_ROOT`, `_compiled_vpu_available`, `test_host_binds_the_real_compiled_inference_vpu`, `test_module_control_roundtrips_through_the_handle`, `test_pipeline_control_port_is_byte_compatible_with_model`, `test_decode_program_runs_end_to_end`, `test_inference_pipeline_forward_under_the_compiled_vpu`
- **Utility Module [`pipeline/os/tests/test_os_vpu_integration.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/os/tests/test_os_vpu_integration.py)** — source items: `_REPO_ROOT`, `_compiled_vpu_available`, `test_host_binds_the_real_compiled_os_vpu`, `test_module_control_roundtrips_through_the_handle`, `test_pipeline_control_port_is_byte_compatible_with_model`, `test_os_control_program_runs_end_to_end`, `test_os_pipeline_forward_under_the_compiled_vpu`
- **Utility Module [`pipeline/train/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/train/flag_registry.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/flag_registry.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/train/mermaid_parser.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/mermaid_parser.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`pipeline/train/nexus_host.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/nexus_host.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_load_train_vpu`, `NexusTrainVPUHost`, `__init__`, `__all__`
- **Utility Module [`pipeline/train/nexus_ports.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/nexus_ports.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/train/permissions.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/permissions.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `self_group`, `can_reach`, `require_reach`, `accept_from`
- **Utility Module [`pipeline/train/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_describe`, `TrainPipeline`, `build`, `_as_node_module`, `generation`, `_get_module_for_node`, `_gather_input`, `_unwrap_node_output`, `_input_validation_gate`, `forward`, `training_flow_test`, `check`, `TrainSigGenPipeline`, `__all__`
- **Utility Module [`pipeline/train/tests/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/tests/__init__.py)** — source items: _module constants/init_
- **Utility Module [`pipeline/train/tests/test_train_vpu_integration.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/tests/test_train_vpu_integration.py)** — source items: `_REPO_ROOT`, `_compiled_vpu_available`, `test_host_binds_the_real_compiled_train_vpu`, `test_module_control_roundtrips_through_the_handle`, `test_pipeline_control_port_is_byte_compatible_with_model`, `test_training_loop_program_runs_end_to_end`, `test_train_pipeline_forward_under_the_compiled_vpu`
- **Utility Module [`pipeline/train/train_blocks.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/train/train_blocks.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_is_dlmodule`, `_has_real_verb`, `pick_verb`, `invoke_train_block`, `_REGISTRY_BUILT`, `register_train_source`, `_build_registry`, `list_train_blocks`, `_instantiate`, `get_train_block`, `_classes_from`, `_source_losses`, `_source_loss_blocks`, `_source_algorithms`, `_source_optimization_blocks`, `_source_control_blocks`, `_source_model_sub_blocks`, `_register_train_catalogs`, `_register_builtin_sources`, `__all__`

```vetra
$namespace: "std::dl::pipeline_utils::core";
# Source utility file: pipeline/os/nexus_ports.py
$module: "pipeline::os::nexus_ports" {
}
# Source utility file: pipeline/os/os_blocks.py
$module: "pipeline::os::os_blocks" {
    $fn: "_is_dlmodule"(Any block) -> Any;
    $fn: "_has_real_verb"(Any block, Any verb) -> Any;
    $fn: "pick_verb"(Any block, Option[Any] prefer <- None) -> Any;
    $fn: "invoke_os_block"(Any block, Option[Any] payload <- None, Option[Any] prefer <- None, Option[Any] verb <- None, **Any ctx) -> Any;
    $const: Any _REGISTRY_BUILT;
    $fn: "register_os_source"(Any name, Any loader) -> Any;
    $fn: "_build_registry"() -> Any;
    $fn: "list_os_blocks"() -> Any;
    $fn: "_instantiate"(Any factory, **Any kwargs) -> Any;
    $fn: "get_os_block"(Any label, **Any kwargs) -> Any;
    $fn: "_classes_from"(Any module, Option[Any] names <- None) -> Any;
    $fn: "_classes_from_dotted"(Any dotted_names) -> Any;
    $fn: "_source_scheduler"() -> Any;
    $fn: "_source_request_dispatch"() -> Any;
    $fn: "_source_control_systems"() -> Any;
    $fn: "_source_distributed_coordination"() -> Any;
    $fn: "_source_collective_comm"() -> Any;
    $fn: "_source_network_stack"() -> Any;
    $fn: "_source_device_runtime"() -> Any;
    $fn: "_source_runtime_observability"() -> Any;
    $fn: "_source_workflow_engine"() -> Any;
    $fn: "_source_reliability"() -> Any;
    $fn: "_source_hardware_logic"() -> Any;
    $fn: "_source_model_sub_blocks"() -> Any;
    $fn: "_register_os_catalogs"() -> Any;
    $fn: "_register_builtin_sources"() -> Any;
    $const: Any $exports;
}
# Source utility file: pipeline/os/permissions.py
$module: "pipeline::os::permissions" {
    $const: Any $exports;
    $fn: "self_group"() -> Any;
    $fn: "can_reach"(Any to) -> Any;
    $fn: "require_reach"(Any to) -> Any;
    $fn: "accept_from"(Any other) -> Any;
}
# Source utility file: pipeline/os/pipeline.py
$module: "pipeline::os::pipeline" {
    $fn: "_describe"(Any payload) -> Any;
    $cls: "OSPipeline": AdvancedPipeline {
        $mtd: "build"() -> Any; $mtd: "_as_node_module"(Any block, Any label) -> Any; $mtd: "generation"(Any modules) -> Any;
        $mtd: "_get_module_for_node"(Any node_id) -> Any; $mtd: "_gather_input"(Any nid, Any node_outputs, Any fallback) -> Any; $mtd: "_unwrap_node_output"(Any mod, Any out) -> Any;
        $mtd: "_input_validation_gate"(Any x, Any node_id) -> Any; $mtd: $fw(Option[Any] x <- None, Option[Any] nexus_control_signals <- None, *Any external_args, Option[Any] intr_word <- None, Option[Any] nexus_low_priority_signal_bus <- None, Option[Any] siggen_recv_ctl <- None, **Any external_inputs) -> TorchTensor[Any]; $mtd: "os_flow_test"(Option[Any] sample <- None) -> Any;
        $mtd: "check"(Option[Any] sample <- None, Option[Any] input_shape <- None, Option[Any] run_backprop <- None, Option[Any] gradient_clip_max_norm <- None) -> Any;
    }
    $cls: "OSSigGenPipeline": SigGenPipeline {
        $mtd: "build"() -> Any; $mtd: "_get_module_for_node"(Any node_id) -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/os/tests/__init__.py
$module: "pipeline::os::tests::__init__" {
}
# Source utility file: pipeline/os/tests/test_inference_vpu_integration.py
$module: "pipeline::os::tests::test_inference_vpu_integration" {
    $const: Any _REPO_ROOT;
    $fn: "_compiled_vpu_available"() -> Any;
    $fn: "test_host_binds_the_real_compiled_inference_vpu"() -> Any;
    $fn: "test_module_control_roundtrips_through_the_handle"() -> Any;
    $fn: "test_pipeline_control_port_is_byte_compatible_with_model"() -> Any;
    $fn: "test_decode_program_runs_end_to_end"() -> Any;
    $fn: "test_inference_pipeline_forward_under_the_compiled_vpu"() -> Any;
}
# Source utility file: pipeline/os/tests/test_os_vpu_integration.py
$module: "pipeline::os::tests::test_os_vpu_integration" {
    $const: Any _REPO_ROOT;
    $fn: "_compiled_vpu_available"() -> Any;
    $fn: "test_host_binds_the_real_compiled_os_vpu"() -> Any;
    $fn: "test_module_control_roundtrips_through_the_handle"() -> Any;
    $fn: "test_pipeline_control_port_is_byte_compatible_with_model"() -> Any;
    $fn: "test_os_control_program_runs_end_to_end"() -> Any;
    $fn: "test_os_pipeline_forward_under_the_compiled_vpu"() -> Any;
}
# Source utility file: pipeline/train/__init__.py
$module: "pipeline::train::__init__" {
    $const: Any $exports;
}
# Source utility file: pipeline/train/flag_registry.py
$module: "pipeline::train::flag_registry" {
    $const: Any $exports;
}
# Source utility file: pipeline/train/mermaid_parser.py
$module: "pipeline::train::mermaid_parser" {
    $const: Any $exports;
}
# Source utility file: pipeline/train/nexus_host.py
$module: "pipeline::train::nexus_host" {
    $fn: "_load_train_vpu"() -> Any;
    $cls: "NexusTrainVPUHost": NexusVPUHost {
        $mtd: $init(Option[Any] vpu <- None, Option[Any] build_vpu <- None) -> NexusTrainVPUHost;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/train/nexus_ports.py
$module: "pipeline::train::nexus_ports" {
}
# Source utility file: pipeline/train/permissions.py
$module: "pipeline::train::permissions" {
    $const: Any $exports;
    $fn: "self_group"() -> Any;
    $fn: "can_reach"(Any to) -> Any;
    $fn: "require_reach"(Any to) -> Any;
    $fn: "accept_from"(Any other) -> Any;
}
# Source utility file: pipeline/train/pipeline.py
$module: "pipeline::train::pipeline" {
    $fn: "_describe"(Any payload) -> Any;
    $cls: "TrainPipeline": AdvancedPipeline {
        $mtd: "build"() -> Any; $mtd: "_as_node_module"(Any block, Any label) -> Any; $mtd: "generation"(Any modules) -> Any;
        $mtd: "_get_module_for_node"(Any node_id) -> Any; $mtd: "_gather_input"(Any nid, Any node_outputs, Any fallback) -> Any; $mtd: "_unwrap_node_output"(Any mod, Any out) -> Any;
        $mtd: "_input_validation_gate"(Any x, Any node_id) -> Any; $mtd: $fw(Option[Any] x <- None, Option[Any] nexus_control_signals <- None, *Any external_args, Option[Any] intr_word <- None, Option[Any] nexus_low_priority_signal_bus <- None, Option[Any] siggen_recv_ctl <- None, **Any external_inputs) -> TorchTensor[Any]; $mtd: "training_flow_test"(Option[Any] sample <- None) -> Any;
        $mtd: "check"(Option[Any] sample <- None, Option[Any] input_shape <- None, Option[Any] run_backprop <- None, Option[Any] gradient_clip_max_norm <- None) -> Any;
    }
    $cls: "TrainSigGenPipeline": SigGenPipeline {
        $mtd: "build"() -> Any; $mtd: "_get_module_for_node"(Any node_id) -> Any;
    }
    $const: Any $exports;
}
# Source utility file: pipeline/train/tests/__init__.py
$module: "pipeline::train::tests::__init__" {
}
# Source utility file: pipeline/train/tests/test_train_vpu_integration.py
$module: "pipeline::train::tests::test_train_vpu_integration" {
    $const: Any _REPO_ROOT;
    $fn: "_compiled_vpu_available"() -> Any;
    $fn: "test_host_binds_the_real_compiled_train_vpu"() -> Any;
    $fn: "test_module_control_roundtrips_through_the_handle"() -> Any;
    $fn: "test_pipeline_control_port_is_byte_compatible_with_model"() -> Any;
    $fn: "test_training_loop_program_runs_end_to_end"() -> Any;
    $fn: "test_train_pipeline_forward_under_the_compiled_vpu"() -> Any;
}
# Source utility file: pipeline/train/train_blocks.py
$module: "pipeline::train::train_blocks" {
    $fn: "_is_dlmodule"(Any block) -> Any;
    $fn: "_has_real_verb"(Any block, Any verb) -> Any;
    $fn: "pick_verb"(Any block, Option[Any] prefer <- None) -> Any;
    $fn: "invoke_train_block"(Any block, Option[Any] payload <- None, Option[Any] prefer <- None, Option[Any] verb <- None, **Any ctx) -> Any;
    $const: Any _REGISTRY_BUILT;
    $fn: "register_train_source"(Any name, Any loader) -> Any;
    $fn: "_build_registry"() -> Any;
    $fn: "list_train_blocks"() -> Any;
    $fn: "_instantiate"(Any factory, **Any kwargs) -> Any;
    $fn: "get_train_block"(Any label, **Any kwargs) -> Any;
    $fn: "_classes_from"(Any module, Option[Any] names <- None) -> Any;
    $fn: "_source_losses"() -> Any;
    $fn: "_source_loss_blocks"() -> Any;
    $fn: "_source_algorithms"() -> Any;
    $fn: "_source_optimization_blocks"() -> Any;
    $fn: "_source_control_blocks"() -> Any;
    $fn: "_source_model_sub_blocks"() -> Any;
    $fn: "_register_train_catalogs"() -> Any;
    $fn: "_register_builtin_sources"() -> Any;
    $const: Any $exports;
}
```

## 9.2 `$std::dl::pipeline_utils::subsystems` Across `sentinel/backend/src` (60 Python Utility Modules)

- **Utility Module [`blocks/data/dataset_pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/blocks/data/dataset_pipeline/__init__.py)** — source items: _module constants/init_
- **Utility Module [`blocks/data/dataset_pipeline/dataset_ops.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/blocks/data/dataset_pipeline/dataset_ops.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `Sharding`, `__init__`, `indices`, `__call__`, `__repr__`, `Sampling`, `sample`, `batches`, `DatasetCombinators`, `concat`, `subset`, `split`, `SourceMixing`, `mix`, `Interleaving`, `interleave`, `Bucketing`, `bucket_of`, `batch`, `Filtering`, `apply`, `Rebalancing`, `resample`, `Collation`, `TabularRouting`, `partition`, `cut`, `qcut`, `broadcast_join`, `DatasetLoader`, `build`, `__iter__`, `__len__`, `CurriculumSampler`, `competence`, `admissible`, `_first_key`, `DPOPairDataset`, `__getitem__`, `RewardDataset`
- **Utility Module [`blocks/os/collective_comm/parallelism.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/blocks/os/collective_comm/parallelism.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_reduce`, `DataParallel`, `__init__`, `forward`, `extra_repr`, `ShardedDataParallel`, `shards`, `gather_weight`, `TensorParallel`, `SequenceParallel`, `PipelineParallel`, `ExpertParallel`
- **Utility Module [`blocks/os/control_systems/autoscaling.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/blocks/os/control_systems/autoscaling.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `HorizontalAutoscaler`, `__init__`, `decide`, `__repr__`, `VerticalAutoscaler`, `observe`, `recommend`, `ClusterAutoscaler`, `AdaptiveConcurrencyLimiter`, `update`, `CongestionControl`, `on_loss`, `on_ack`, `InputPipelineAutotuning`, `ThermalPowerThrottling`, `throttle`
- **Utility Module [`blocks/os/network_stack/packet_forwarding.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/blocks/os/network_stack/packet_forwarding.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `XDP_PASS`, `XDP_DROP`, `XDP_TX`, `XDP_REDIRECT`, `ACCEPT`, `DROP`, `Packet`, `__init__`, `get`, `copy`, `__repr__`, `OpenFlowTable`, `add_flow`, `set_miss`, `_matches`, `process`, `stats`, `P4Table`, `add_entry`, `apply`, `P4Pipeline`, `set_parser`, `add_table`, `run`, `XDPProgram`, `NfChains`, `add_chain`, `add_rule`, `traverse`
- **Utility Module [`blocks/os/workflow_engine/dag_steps.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/blocks/os/workflow_engine/dag_steps.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `_num`, `_ITree`, `__init__`, `path_length`, `_c_factor`, `IsolationForestTrim`, `_vector`, `fit`, `score`, `run`, `__repr__`, `SequencePacking`, `_as_tokens`, `DagStage`, `WorkflowDAG`, `labels`, `kinds`, `__len__`, `list_stage_labels`, `make_steps`
- **Utility Module [`config/data/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/config/data/__init__.py)** — source items: `_REGISTRY_PATH`, `get_pipeline_registry`, `get_pipeline_for_source`
- **Utility Module [`config/machine_learning/preprocessing/pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/config/machine_learning/preprocessing/pipeline/__init__.py)** — source items: _module constants/init_
- **Utility Module [`config/machine_learning/preprocessing/pipeline/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/config/machine_learning/preprocessing/pipeline/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `PipelineConfig`, `__init__`
- **Utility Module [`modules/data/paradigms/paradigm_unsupervised.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/paradigms/paradigm_unsupervised.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `normalize_l2`, `UnsupervisedAutoencoderPipeline`, `__init__`, `fit_transform`, `transform`, `build_loader`
- **Utility Module [`modules/data/preprocessing/modality/nlp.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/preprocessing/modality/nlp.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `IGNORE_INDEX`, `ENGLISH_STOP_WORDS`, `_TOKEN`, `_clean`, `_nltk_resources`, `classical_nlp_pipeline`, `get_huggingface_tokenizer`, `tokenize_texts`, `mask_prompt_tokens`, `SFTCollator`, `__init__`, `__call__`
- **Utility Module [`modules/data/preprocessing/pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/preprocessing/pipeline/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`modules/data/preprocessing/pipeline/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/preprocessing/pipeline/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `_Bunch`, `__getattr__`, `__setattr__`, `__delattr__`, `__repr__`, `_to_tensor`, `_get_method_params`, `Pipeline`, `__init__`, `_validate_steps`, `_is_passthrough`, `_update_named_steps`, `_final_estimator`, `_final_step_name`, `_fit_transform_one`, `_transform_up_to`, `_split_params`, `_cache_key`, `_get_joblib_memory`, `fit`, `fit_transform`, `transform`, `predict`, `predict_proba`, `predict_log_proba`, `decision_function`, `score`, `get_params`, `set_params`, `__len__`, `__getitem__`, `forward`
- **Utility Module [`modules/data/preprocessing/pipeline/tabular.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/preprocessing/pipeline/tabular.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `MISSING_CATEGORY`, `_SIDECAR_SUFFIX`, `_FORMAT_VERSION`, `_canon_category`, `_digest`, `_sidecar_tag`, `_make_loader`, `TabularPipeline`, `__init__`, `_check_columns`, `_numeric`, `_categorical`, `_features`, `fit`, `fit_tensors`, `fit_transform`, `transform`, `save`, `verify`, `load`
- **Utility Module [`modules/data/streaming/nlp_asr.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/streaming/nlp_asr.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `classify_text_online`, `StreamingASRPipeline`, `__init__`, `process_chunk`, `reset_state`
- **Utility Module [`modules/data/streaming/pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/streaming/pipeline/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`modules/data/streaming/pipeline/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/streaming/pipeline/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `STEPS_FILE`, `_TYPE_MAP`, `PipelineError`, `secret_ref`, `StepParam`, `from_dict`, `validate`, `to_dict`, `PipelineStep`, `secrets`, `defaults`, `configure`, `Pipeline`, `step_slugs`, `get_step`, `run`, `load_pipeline`
- **Utility Module [`modules/data/tests_migrated/test_cleaning.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/tests_migrated/test_cleaning.py)** — source items: `test_butter_lowpass_removes_high_tone`, `test_butter_validates`, `test_noise_gate`, `test_median_filter_tensor_removes_salt`, `test_denoise_image_cv2_optional`, `test_winsorise_clips_to_quantiles`, `test_log_transform_positive_and_mark_nan`, `test_clean_tabular`, `test_clean_text_pipeline`, `test_clean_code`

```vetra
$namespace: "std::dl::pipeline_utils::subsystems";
# Source utility file: blocks/data/dataset_pipeline/__init__.py
$module: "blocks::data::dataset_pipeline::__init__" {
}
# Source utility file: blocks/data/dataset_pipeline/dataset_ops.py
$module: "blocks::data::dataset_pipeline::dataset_ops" {
    $cls: "Sharding" {
        $mtd: $init(Any num_shards, Any shard_id, Option[Any] drop_last <- None) -> Sharding; $mtd: "indices"(Any n) -> Any; $mtd: $fw(Any n) -> TorchTensor[Any];
        $mtd: "$repr"() -> Any;
    }
    $cls: "Sampling" {
        $mtd: $init(Any weights, Option[Any] subset <- None, Option[Any] replacement <- None) -> Sampling; $mtd: "sample"(Any num, Option[Any] generator <- None) -> Any; $mtd: "batches"(Any num, Any batch_size, Option[Any] generator <- None) -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "DatasetCombinators" {
        $mtd: "concat"(Any datasets) -> Any; $mtd: "subset"(Any dataset, Any indices) -> Any; $mtd: "split"(Any dataset, Any lengths, Option[Any] generator <- None) -> Any;
    }
    $cls: "SourceMixing" {
        $mtd: $init(Any weights, Option[Any] temperature <- None) -> SourceMixing; $mtd: "mix"(Any sources, Any num, Option[Any] generator <- None) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "Interleaving" {
        $mtd: $init(Option[Any] block_length <- None) -> Interleaving; $mtd: "interleave"(Any sources) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "Bucketing" {
        $mtd: $init(Any boundaries, Any batch_size) -> Bucketing; $mtd: "bucket_of"(Any lengths) -> Any; $mtd: "batch"(Any lengths) -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "Filtering" {
        $mtd: $init(Option[Any] predicate <- None, Option[Any] dedup <- None, Option[Any] key <- None) -> Filtering; $mtd: "apply"(Any items) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "Rebalancing" {
        $mtd: $init(Any target) -> Rebalancing; $mtd: "resample"(Any labels, Option[Any] generator <- None) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "Collation" {
        $mtd: $init(Option[Any] pad_value <- None) -> Collation; $mtd: $fw(Any samples) -> TorchTensor[Any]; $mtd: "$repr"() -> Any;
    }
    $cls: "TabularRouting" {
        $mtd: "partition"(Any keys, Any num_partitions) -> Any; $mtd: "cut"(Any values, Any edges) -> Any; $mtd: "qcut"(Any values, Any q) -> Any;
        $mtd: "broadcast_join"(Any left_keys, Any right_keys, Any right_vals) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "DatasetLoader" {
        $mtd: $init(Any dataset, Option[Any] batch_size <- None, Option[Any] shuffle <- None, Option[Any] collate_fn <- None, Option[Any] sampler <- None, Option[Any] num_workers <- None, Option[Any] drop_last <- None) -> DatasetLoader; $mtd: "build"() -> Any; $mtd: "$iter"() -> Any;
        $mtd: "$len"() -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "CurriculumSampler" {
        $mtd: $init(Any difficulty, Option[Any] pacing <- None, Option[Any] start_frac <- None, Option[Any] end_step <- None) -> CurriculumSampler; $mtd: "competence"(Any step) -> Any; $mtd: "admissible"(Any step) -> Any;
        $mtd: "sample"(Any step, Any num, Option[Any] generator <- None) -> Any; $mtd: "$repr"() -> Any;
    }
    $fn: "_first_key"(Any record, Any keys) -> Any;
    $cls: "DPOPairDataset": Dataset {
        $mtd: $init(Option[Any] prompts <- None, Option[Any] chosen <- None, Option[Any] rejected <- None, Option[Any] records <- None) -> DPOPairDataset; $mtd: "$len"() -> Any; $mtd: "$getitem"(Any i) -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "RewardDataset": Dataset {
        $mtd: $init(Option[Any] prompts <- None, Option[Any] responses <- None, Option[Any] rewards <- None, Option[Any] records <- None) -> RewardDataset; $mtd: "$len"() -> Any; $mtd: "$getitem"(Any i) -> Any;
        $mtd: "$repr"() -> Any;
    }
}
# Source utility file: blocks/os/collective_comm/parallelism.py
$module: "blocks::os::collective_comm::parallelism" {
    $fn: "_reduce"(Any x, Any op, Option[Any] dim <- None) -> Any;
    $cls: "DataParallel": DLModule {
        $mtd: $init(Any module) -> DataParallel; $mtd: $fw(Any x) -> TorchTensor[Any]; $mtd: "extra_repr"() -> Any;
    }
    $cls: "ShardedDataParallel": DLModule {
        $mtd: $init(Any in_features, Any out_features, Option[Any] world_size <- None) -> ShardedDataParallel; $mtd: "shards"() -> Any; $mtd: "gather_weight"() -> Any;
        $mtd: $fw(Any x) -> TorchTensor[Any]; $mtd: "extra_repr"() -> Any;
    }
    $cls: "TensorParallel": DLModule {
        $mtd: $init(Any in_features, Any out_features, Option[Any] world_size <- None, Option[Any] mode <- None) -> TensorParallel; $mtd: $fw(Any x) -> TorchTensor[Any]; $mtd: "extra_repr"() -> Any;
    }
    $cls: "SequenceParallel": DLModule {
        $mtd: $init(Any module, Option[Any] world_size <- None) -> SequenceParallel; $mtd: $fw(Any x) -> TorchTensor[Any]; $mtd: "extra_repr"() -> Any;
    }
    $cls: "PipelineParallel": DLModule {
        $mtd: $init(Any stages, Option[Any] num_microbatches <- None) -> PipelineParallel; $mtd: $fw(Any x) -> TorchTensor[Any]; $mtd: "extra_repr"() -> Any;
    }
    $cls: "ExpertParallel": DLModule {
        $mtd: $init(Any dim, Any num_experts, Option[Any] hidden <- None, Option[Any] world_size <- None) -> ExpertParallel; $mtd: $fw(Any x, Any expert_idx) -> TorchTensor[Any]; $mtd: "extra_repr"() -> Any;
    }
}
# Source utility file: blocks/os/control_systems/autoscaling.py
$module: "blocks::os::control_systems::autoscaling" {
    $cls: "HorizontalAutoscaler" {
        $mtd: $init(Any target, Option[Any] min_replicas <- None, Option[Any] max_replicas <- None, Option[Any] tolerance <- None) -> HorizontalAutoscaler; $mtd: "decide"(Any current_replicas, Any metric_per_replica) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "VerticalAutoscaler" {
        $mtd: $init(Option[Any] percentile <- None, Option[Any] margin <- None, Option[Any] window <- None) -> VerticalAutoscaler; $mtd: "observe"(Any usage) -> Any; $mtd: "recommend"() -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "ClusterAutoscaler" {
        $mtd: $init(Option[Any] pods_per_node <- None, Option[Any] scale_down_util <- None, Option[Any] min_nodes <- None, Option[Any] max_nodes <- None) -> ClusterAutoscaler; $mtd: "decide"(Any nodes, Any pending_pods, Any utilization) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "AdaptiveConcurrencyLimiter" {
        $mtd: $init(Option[Any] limit <- None, Option[Any] min_limit <- None, Option[Any] max_limit <- None) -> AdaptiveConcurrencyLimiter; $mtd: "update"(Any rtt) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "CongestionControl" {
        $mtd: $init(Option[Any] C <- None, Option[Any] beta <- None, Option[Any] w_max <- None) -> CongestionControl; $mtd: "on_loss"() -> Any; $mtd: "on_ack"(Option[Any] dt <- None) -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "InputPipelineAutotuning" {
        $mtd: $init(Option[Any] setting <- None, Option[Any] min_setting <- None, Option[Any] max_setting <- None) -> InputPipelineAutotuning; $mtd: "update"(Any throughput) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "ThermalPowerThrottling" {
        $mtd: $init(Option[Any] temp_limit <- None, Option[Any] power_limit <- None, Option[Any] min_scale <- None) -> ThermalPowerThrottling; $mtd: "throttle"(Any temp, Any power) -> Any; $mtd: "$repr"() -> Any;
    }
}
# Source utility file: blocks/os/network_stack/packet_forwarding.py
$module: "blocks::os::network_stack::packet_forwarding" {
    $const: Any XDP_PASS;
    $const: Any XDP_DROP;
    $const: Any XDP_TX;
    $const: Any XDP_REDIRECT;
    $const: Any ACCEPT;
    $const: Any DROP;
    $cls: "Packet" {
        $mtd: $init(**Any fields) -> Packet; $mtd: "get"(Any key, Option[Any] default <- None) -> Any; $mtd: "copy"() -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "OpenFlowTable" {
        $mtd: $init() -> OpenFlowTable; $mtd: "add_flow"(Any match, Any actions, Option[Any] priority <- None) -> Any; $mtd: "set_miss"(Any actions) -> Any;
        $mtd: "_matches"(Any match, Any packet) -> Any; $mtd: "process"(Any packet) -> Any; $mtd: "stats"() -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "P4Table" {
        $mtd: $init(Any name, Any keys, Option[Any] default_action <- None) -> P4Table; $mtd: "add_entry"(Any key_values, Any action, Option[Any] params <- None) -> Any; $mtd: "apply"(Any packet, Any meta) -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "P4Pipeline" {
        $mtd: $init() -> P4Pipeline; $mtd: "set_parser"(Any parser) -> Any; $mtd: "add_table"(Any table) -> Any;
        $mtd: "run"(Any raw) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "XDPProgram" {
        $mtd: $init(Any fn) -> XDPProgram; $mtd: "run"(Any packet) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "NfChains" {
        $mtd: $init() -> NfChains; $mtd: "add_chain"(Any name, Option[Any] policy <- None) -> Any; $mtd: "add_rule"(Any chain, Any match, Any target) -> Any;
        $mtd: "traverse"(Any chain, Any packet, Option[Any] _depth <- None) -> Any; $mtd: "$repr"() -> Any;
    }
}
# Source utility file: blocks/os/workflow_engine/dag_steps.py
$module: "blocks::os::workflow_engine::dag_steps" {
    $const: Any $exports;
    $fn: "_num"(Any value) -> Any;
    $cls: "_ITree" {
        $mtd: $init(Any rows, Any fields, Any depth, Any limit, Any rng) -> _ITree; $mtd: "path_length"(Any row, Option[Any] depth <- None) -> Any;
    }
    $fn: "_c_factor"(Any n) -> Any;
    $cls: "IsolationForestTrim" {
        $mtd: $init(Option[Any] fields <- None, Option[Any] contamination <- None, Option[Any] n_trees <- None, Option[Any] sample_size <- None, Option[Any] seed <- None) -> IsolationForestTrim; $mtd: "_vector"(Any record) -> Any; $mtd: "fit"(Any records) -> Any;
        $mtd: "score"(Any record) -> Any; $mtd: "run"(Any records) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "SequencePacking" {
        $mtd: $init(Option[Any] field <- None, Option[Any] max_len <- None, Option[Any] into <- None, Option[Any] separator <- None, Option[Any] drop_remainder <- None, Option[Any] pad <- None) -> SequencePacking; $mtd: "_as_tokens"(Any value) -> Any; $mtd: "run"(Any records) -> Any;
        $mtd: "$repr"() -> Any;
    }
    $cls: "DagStage" {
        $mtd: "run"(Any records) -> Any; $mtd: "$repr"() -> Any;
    }
    $cls: "WorkflowDAG" {
        $mtd: $init(Any stages) -> WorkflowDAG; $mtd: "labels"() -> Any; $mtd: "kinds"() -> Any;
        $mtd: "run"(Any records) -> Any; $mtd: "$len"() -> Any; $mtd: "$repr"() -> Any;
    }
    $fn: "list_stage_labels"() -> Any;
    $fn: "make_steps"(Option[Any] config <- None) -> Any;
}
# Source utility file: config/data/__init__.py
$module: "config::data::__init__" {
    $const: Any _REGISTRY_PATH;
    $fn: "get_pipeline_registry"() -> Any;
    $fn: "get_pipeline_for_source"(Any source) -> Any;
}
# Source utility file: config/machine_learning/preprocessing/pipeline/__init__.py
$module: "config::machine_learning::preprocessing::pipeline::__init__" {
}
# Source utility file: config/machine_learning/preprocessing/pipeline/pipeline.py
$module: "config::machine_learning::preprocessing::pipeline::pipeline" {
    $cls: "PipelineConfig": ConfigTemplate {
        $mtd: $init(Option[Any] immutable <- None, Option[Any] steps <- None, Option[Any] transform_input <- None, Option[Any] memory <- None, Option[Any] verbose <- None, Option[Any] device <- None, Option[Any] dtype <- None, **Any kwargs) -> PipelineConfig;
    }
}
# Source utility file: modules/data/paradigms/paradigm_unsupervised.py
$module: "modules::data::paradigms::paradigm_unsupervised" {
    $const: Any $exports;
    $fn: "normalize_l2"(Any X, Option[Any] dim <- None) -> Any;
    $cls: "UnsupervisedAutoencoderPipeline" {
        $mtd: $init(Option[Any] apply_l2 <- None) -> UnsupervisedAutoencoderPipeline; $mtd: "fit_transform"(Any X) -> Any; $mtd: "transform"(Any X) -> Any;
        $mtd: "build_loader"(Any X_scaled, Option[Any] batch_size <- None, Option[Any] shuffle <- None) -> Any;
    }
}
# Source utility file: modules/data/preprocessing/modality/nlp.py
$module: "modules::data::preprocessing::modality::nlp" {
    $const: Any $exports;
    $const: Any IGNORE_INDEX;
    $const: Any ENGLISH_STOP_WORDS;
    $const: Any _TOKEN;
    $fn: "_clean"(Any text) -> Any;
    $fn: "_nltk_resources"(Any allow_download) -> Any;
    $fn: "classical_nlp_pipeline"(Any text, Option[Any] method <- None, Option[Any] allow_download <- None) -> Any;
    $fn: "get_huggingface_tokenizer"(Any model_name, **Any kwargs) -> Any;
    $fn: "tokenize_texts"(Any tokenizer, Any texts, Option[Any] max_length <- None) -> Any;
    $fn: "mask_prompt_tokens"(Any input_ids, Any response_start_idx) -> Any;
    $cls: "SFTCollator" {
        $mtd: $init(Option[Any] tokenizer <- None, Option[Any] pad_token_id <- None) -> SFTCollator; $mtd: $fw(Any batch) -> TorchTensor[Any];
    }
}
# Source utility file: modules/data/preprocessing/pipeline/__init__.py
$module: "modules::data::preprocessing::pipeline::__init__" {
    $const: Any $exports;
}
# Source utility file: modules/data/preprocessing/pipeline/pipeline.py
$module: "modules::data::preprocessing::pipeline::pipeline" {
    $const: Any $exports;
    $cls: "_Bunch": dict {
        $mtd: "$getattr"(Any key) -> Any; $mtd: "$setattr"(Any key, Any value) -> Any; $mtd: "$delattr"(Any key) -> Any;
        $mtd: "$repr"() -> Any;
    }
    $fn: "_to_tensor"(Any X, Any device, Any dtype) -> Any;
    $fn: "_get_method_params"(Any obj, Any method_name) -> Any;
    $cls: "Pipeline": MLModule {
        $mtd: $init(Option[Any] steps <- None, Option[Any] transform_input <- None, Option[Any] memory <- None, Option[Any] verbose <- None, Option[Any] device <- None, Option[Any] dtype <- None, *Any args, **Any kwargs) -> Pipeline; $mtd: "_validate_steps"(Any steps) -> Any; $mtd: "_is_passthrough"(Any estimator) -> Any;
        $mtd: "_update_named_steps"() -> Any; $mtd: "_final_estimator"() -> Any; $mtd: "_final_step_name"() -> Any;
        $mtd: "_fit_transform_one"(Any name, Any estimator, Any X, Any y, **Any params) -> Any; $mtd: "_transform_up_to"(Any X, Option[Any] stop <- None, **Any params) -> Any; $mtd: "_split_params"(Any params) -> Any;
        $mtd: "_cache_key"(Any name, Any estimator) -> Any; $mtd: "_get_joblib_memory"() -> Any; $mtd: "fit"(Any data_or_X, Option[Any] y <- None, **Any params) -> Any;
        $mtd: "fit_transform"(Any data_or_X, Option[Any] y <- None, **Any params) -> Any; $mtd: "transform"(Any X, **Any params) -> Any; $mtd: "predict"(Any X, **Any params) -> Any;
        $mtd: "predict_proba"(Any X, **Any params) -> Any; $mtd: "predict_log_proba"(Any X, **Any params) -> Any; $mtd: "decision_function"(Any X, **Any params) -> Any;
        $mtd: "score"(Any X, Option[Any] y <- None, Option[Any] sample_weight <- None, **Any params) -> Any; $mtd: "get_params"(Option[Any] deep <- None) -> Any; $mtd: "set_params"(**Any params) -> Any;
        $mtd: "$len"() -> Any; $mtd: "$getitem"(Any ind) -> Any; $mtd: "$repr"() -> Any;
        $mtd: $fw(Any X) -> TorchTensor[Any];
    }
}
# Source utility file: modules/data/preprocessing/pipeline/tabular.py
$module: "modules::data::preprocessing::pipeline::tabular" {
    $const: Any $exports;
    $const: Any MISSING_CATEGORY;
    $const: Any _SIDECAR_SUFFIX;
    $const: Any _FORMAT_VERSION;
    $fn: "_canon_category"(Any v) -> Any;
    $fn: "_digest"(Any path, Any key) -> Any;
    $fn: "_sidecar_tag"(Any key) -> Any;
    $fn: "_make_loader"(Any X, Any y, Any batch_size, Any val_split, Option[Any] shuffle <- None, Option[Any] seed <- None) -> Any;
    $cls: "TabularPipeline" {
        $mtd: $init(Any num_cols, Any cat_cols, Option[Any] target_col <- None, Option[Any] imputation_strategy <- None) -> TabularPipeline; $mtd: "_check_columns"(Any df) -> Any; $mtd: "_numeric"(Any df) -> Any;
        $mtd: "_categorical"(Any df) -> Any; $mtd: "_features"(Any df, Any fit) -> Any; $mtd: "fit"(Any df_raw) -> Any;
        $mtd: "fit_tensors"(Any df_raw) -> Any; $mtd: "fit_transform"(Any df_raw, Option[Any] batch_size <- None, Option[Any] val_split <- None) -> Any; $mtd: "transform"(Any df_raw) -> Any;
        $mtd: "save"(Any path, Option[Any] key <- None) -> Any; $mtd: "verify"(Any path, Option[Any] key <- None) -> Any; $mtd: "load"(Any path, Option[Any] key <- None) -> Any;
    }
}
# Source utility file: modules/data/streaming/nlp_asr.py
$module: "modules::data::streaming::nlp_asr" {
    $const: Any $exports;
    $fn: "classify_text_online"(Any text, Any tokenizer, Any model, Option[Any] max_length <- None) -> Any;
    $cls: "StreamingASRPipeline" {
        $mtd: $init(Option[Any] beam_width <- None, Option[Any] bundle <- None) -> StreamingASRPipeline; $mtd: "process_chunk"(Any audio_chunk) -> Any; $mtd: "reset_state"() -> Any;
    }
}
# Source utility file: modules/data/streaming/pipeline/__init__.py
$module: "modules::data::streaming::pipeline::__init__" {
    $const: Any $exports;
}
# Source utility file: modules/data/streaming/pipeline/pipeline.py
$module: "modules::data::streaming::pipeline::pipeline" {
    $const: Any $exports;
    $const: Any STEPS_FILE;
    $const: Any _TYPE_MAP;
    $cls: "PipelineError": ValueError {
    }
    $fn: "secret_ref"(Any step, Any field_name) -> Any;
    $cls: "StepParam" {
        $mtd: "from_dict"(Any name, Any d) -> Any; $mtd: "validate"(Any value) -> Any; $mtd: "to_dict"() -> Any;
    }
    $cls: "PipelineStep" {
        $mtd: "secrets"() -> Any; $mtd: "from_dict"(Any d) -> Any; $mtd: "defaults"() -> Any;
        $mtd: "configure"(Option[Any] overrides <- None) -> Any; $mtd: "validate"(Any config) -> Any; $mtd: "to_dict"() -> Any;
    }
    $cls: "Pipeline" {
        $mtd: "step_slugs"() -> Any; $mtd: "get_step"(Any slug) -> Any; $mtd: "configure"(Option[Any] overrides <- None) -> Any;
        $mtd: "run"(Any records, Any driver, Option[Any] overrides <- None) -> Any; $mtd: "to_dict"() -> Any;
    }
    $fn: "load_pipeline"(Option[Any] path <- None) -> Any;
    $fn: "get_step"(Any slug) -> Any;
}
# Source utility file: modules/data/tests_migrated/test_cleaning.py
$module: "modules::data::tests_migrated::test_cleaning" {
    $fn: "test_butter_lowpass_removes_high_tone"() -> Any;
    $fn: "test_butter_validates"() -> Any;
    $fn: "test_noise_gate"() -> Any;
    $fn: "test_median_filter_tensor_removes_salt"() -> Any;
    $fn: "test_denoise_image_cv2_optional"() -> Any;
    $fn: "test_winsorise_clips_to_quantiles"() -> Any;
    $fn: "test_log_transform_positive_and_mark_nan"() -> Any;
    $fn: "test_clean_tabular"() -> Any;
    $fn: "test_clean_text_pipeline"() -> Any;
    $fn: "test_clean_code"() -> Any;
}
```

- **Utility Module [`modules/data/tests_migrated/test_modality.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/tests_migrated/test_modality.py)** — source items: `_has`, `test_audio_fix_length`, `test_audio_torchaudio_paths`, `test_audio_librosa_augment`, `test_compute_mean_std_any_channels`, `test_mixup_and_cutmix`, `test_extract_patches_matches_einops_semantics`, `test_normalize_multichannel`, `test_image_transforms_optional`, `_Tok`, `test_mask_prompt_tokens`, `test_sft_collator_mask_from_lengths_even_when_pad_equals_eos`, `test_classical_nlp_pipeline_optional`, `test_hf_tokenizer_optional`, `test_clip_starts_and_build_clips`, `test_video_decoding_optional`
- **Utility Module [`modules/data/tests_migrated/test_paradigms.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/tests_migrated/test_paradigms.py)** — source items: `test_pack_documents_shifted_labels_and_drop_tail`, `test_quality_filter`, `test_noise_schedule_and_add_noise`, `test_gradient_penalty_linear_critic`, `test_minhash_optional`, `test_running_normalizer_matches_numpy`, `test_reward_scaler_resets_on_done`, `test_replay_buffer_fifo_and_sampling`, `test_frame_stack`, `test_contrastive_dataset_two_views`, `test_ntxent_low_for_aligned_high_for_shuffled`, `test_consistency_loss_threshold`, `test_class_weights_and_sampler`, `test_stratified_split_preserves_ratio`, `test_heavy_tail_roundtrip`, `test_smote_optional`, `test_unsupervised_pipeline`
- **Utility Module [`modules/data/tests_migrated/test_tabular_pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/tests_migrated/test_tabular_pipeline.py)** — source items: `_df`, `_fit`, `test_fit_transform_shapes_and_scaling`, `test_transform_category_codes_are_order_independent`, `test_transform_keeps_rows_and_handles_unknown_category`, `test_fit_transform_returns_loaders`, `test_transform_before_fit_and_missing_columns`, `test_save_load_roundtrip`, `test_load_rejects_tampered_payload`, `test_load_rejects_missing_or_malformed_sidecar`, `test_load_never_unpickles_foreign_file`, `test_hmac_key_mode`
- **Utility Module [`modules/kernels/tasks/async_executor.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/kernels/tasks/async_executor.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_PARALLEL`, `_MAX_WORKERS`, `_pool`, `AtomJob`, `PipelineExecutor`, `__init__`, `execute`, `_wave_jobs`, `_store_result`, `execute_sync`, `execute_async`, `_run_wave_async`, `execute_pipeline`, `execute_pipeline_async`, `run_async`
- **Utility Module [`modules/kernels/tasks/pipelines.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/kernels/tasks/pipelines.py)** — source items: `PipelineStep`, `PipelineSpec`, `_step`, `PIPELINE_LORA_FORWARD`, `PIPELINE_MAMBA_SCAN`, `PIPELINE_SPARSE_ATTENTION`, `PIPELINE_PATHWAY_ROUTER`, `PIPELINE_PATHWAY_LOWRANK`, `PIPELINE_PATHWAY_SEQ_SUM`, `PIPELINE_PATHWAY_LINGUISTIC`, `PIPELINE_PATHWAY_DENOISE`, `PIPELINE_BILINEAR_DOWN`, `get_pipeline`, `list_pipelines`, `pipeline_waves`, `pipeline_status`, `build_step_bindings`
- **Utility Module [`modules/models/ai/decoder/vision/pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/decoder/vision/pipeline/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`modules/models/ai/decoder/vision/pipeline/dynamics.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/decoder/vision/pipeline/dynamics.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_masked_stats`, `DynamicsTemplate`, `__init__`, `forward`, `MasterAdapter`, `_all_scalars`, `_collect`
- **Utility Module [`modules/models/ai/decoder/vision/pipeline/dynamics_features.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/decoder/vision/pipeline/dynamics_features.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_EPS`, `_MASTER_COMPONENTS`, `_N_STATS`, `_GRID_S`, `_GRID_C`, `_K_MAX`, `_IMG_GLOBAL`, `_T_BLOCK`, `_MOTION_GRID`, `_MGRID_S`, `_T_WIDTHS`, `_luma`, `_grad`, `_laplacian`, `_gauss_kernel`, `_blur`, `_rgb_to_hsv`, `_hist`, `_stats`, `DynamicsFeatureBank`, `__init__`, `_make_gabor_bank`, `_make_dct_matrix`, `_gather_leaves`, `_master_stats`, `_moments`, `_hu`, `_panoptic`, `_symmetry`, `_posture`, `_color_hist`, `_color_moments`, `_lbp`, `_gabor`, `_glcm`, `_keypoints`, `_dct`, `_wavelet`, `_spectrum`, `_energy_info`, `_kinematics`, `_rotational`, `_depth_saliency`, `_local_grid`, `_median`, `_deriv`, `_kin_block`, `_ang_block`, `_shape_block`, `_t1_band_energy`, `_t2_linear`, `_t3_angular`, `_t4_scale_shape`, `_t5_flow_moments`, `_t6_temporal_texture`, `_t7_dwell`, `_t8_band_hold`, `_t9_temporal_spectrum`, `_t10_cross_band`, `_motion_grid`, `_temporal_block`, `forward`, `feature_layout`, `last_layout`
- **Utility Module [`modules/models/ai/decoder/vision/pipeline/embed_compress.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/decoder/vision/pipeline/embed_compress.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_EPS`, `LowRankLinear`, `__init__`, `forward`, `Proj`, `RMSNorm`, `PushPullSelfAttn`, `CoAttn`, `MLP`, `_window_pool`, `SpectralDualLayer`, `to_freq`, `from_freq`, `EmbeddingCompressor`, `ConformerActivation2d`, `ConformerResize2d`
- **Utility Module [`modules/models/ai/decoder/vision/pipeline/heads.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/decoder/vision/pipeline/heads.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `PipelineHeads`, `__init__`, `forward`, `InpaintNet`
- **Utility Module [`modules/models/ai/decoder/vision/pipeline/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/decoder/vision/pipeline/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_TYPE_ID`, `_warp`, `_bbox_from_mask`, `_crop_resize`, `_norm_box`, `_masked_mean`, `_active`, `ObjectExtractionPipeline`, `__init__`, `_bank_dynamics`, `_stack_batch`, `_vec_image_tensor`, `_mask_series`, `_struct_volume`, `_bank_dynamics_video`, `_one_structure`, `_process_image`, `forward`, `_vec_video_tensor`, `forward_video`
- **Utility Module [`modules/models/ai/decoder/vision/smoke_test.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/decoder/vision/smoke_test.py)** — source items: `_DEVICE`, `_shape`, `run_individual`, `run_master`, `run_taxonomy`, `run_dims`, `run_pipeline`, `run_tokenizer`, `run_codebook`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/config.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/config.py)** — source items: `BackboneConfig`, `InstanceHeadConfig`, `parts_channels`, `DetectionHeadConfig`, `AttributeHeadConfig`, `EmbeddingConfig`, `EmbeddingDimLayout`, `as_dict`, `total`, `validate`, `VISUAL_MIN_FRACTION`, `resolve_embed_dims`, `ResidualStreamConfig`, `dynamics_total`, `validate_dynamics`, `PositionalEncoderConfig`, `TokenizerConfig`, `MotionConfig`, `VideoConfig`, `LossConfig`, `TrainConfig`, `InputNormalizeConfig`, `PipelineConfig`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/default_config.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/default_config.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `PRODUCT_DIM`, `PRODUCT_LORA_RANK`, `PRODUCT_LATENT_LAYERS`, `PRODUCT_PERCEPTION_LAYERS`, `PRODUCT_CHUNK_SIZE`, `default_vision_latent_config`, `default_vit_perception_config`, `default_tokenizer_config`, `default_pipeline_config`, `__all__`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/losses/composite_loss.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/losses/composite_loss.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `PHNetLoss`, `__init__`, `forward`, `FullPipelineLoss`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/models/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/models/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `FullPipeline`, `__init__`, `select_detection_features`, `forward_train`, `forward`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_ops/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_ops/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_ops/fragment_writer.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_ops/fragment_writer.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `ConsolidatedObjectVectorWriter`, `__init__`, `attach_pose`, `attach_facial`, `attach_pixel_crop`, `write_all`

```vetra
$namespace: "std::dl::pipeline_utils::subsystems";
# Source utility file: modules/data/tests_migrated/test_modality.py
$module: "modules::data::tests_migrated::test_modality" {
    $fn: "_has"(Any mod) -> Any;
    $fn: "test_audio_fix_length"() -> Any;
    $fn: "test_audio_torchaudio_paths"() -> Any;
    $fn: "test_audio_librosa_augment"() -> Any;
    $fn: "test_compute_mean_std_any_channels"() -> Any;
    $fn: "test_mixup_and_cutmix"() -> Any;
    $fn: "test_extract_patches_matches_einops_semantics"() -> Any;
    $fn: "test_normalize_multichannel"() -> Any;
    $fn: "test_image_transforms_optional"() -> Any;
    $cls: "_Tok" {
    }
    $fn: "test_mask_prompt_tokens"() -> Any;
    $fn: "test_sft_collator_mask_from_lengths_even_when_pad_equals_eos"() -> Any;
    $fn: "test_classical_nlp_pipeline_optional"() -> Any;
    $fn: "test_hf_tokenizer_optional"() -> Any;
    $fn: "test_clip_starts_and_build_clips"() -> Any;
    $fn: "test_video_decoding_optional"(Any tmp_path) -> Any;
}
# Source utility file: modules/data/tests_migrated/test_paradigms.py
$module: "modules::data::tests_migrated::test_paradigms" {
    $fn: "test_pack_documents_shifted_labels_and_drop_tail"() -> Any;
    $fn: "test_quality_filter"() -> Any;
    $fn: "test_noise_schedule_and_add_noise"() -> Any;
    $fn: "test_gradient_penalty_linear_critic"() -> Any;
    $fn: "test_minhash_optional"() -> Any;
    $fn: "test_running_normalizer_matches_numpy"() -> Any;
    $fn: "test_reward_scaler_resets_on_done"() -> Any;
    $fn: "test_replay_buffer_fifo_and_sampling"() -> Any;
    $fn: "test_frame_stack"() -> Any;
    $fn: "test_contrastive_dataset_two_views"() -> Any;
    $fn: "test_ntxent_low_for_aligned_high_for_shuffled"() -> Any;
    $fn: "test_consistency_loss_threshold"() -> Any;
    $fn: "test_class_weights_and_sampler"() -> Any;
    $fn: "test_stratified_split_preserves_ratio"() -> Any;
    $fn: "test_heavy_tail_roundtrip"() -> Any;
    $fn: "test_smote_optional"() -> Any;
    $fn: "test_unsupervised_pipeline"() -> Any;
}
# Source utility file: modules/data/tests_migrated/test_tabular_pipeline.py
$module: "modules::data::tests_migrated::test_tabular_pipeline" {
    $fn: "_df"() -> Any;
    $fn: "_fit"() -> Any;
    $fn: "test_fit_transform_shapes_and_scaling"() -> Any;
    $fn: "test_transform_category_codes_are_order_independent"() -> Any;
    $fn: "test_transform_keeps_rows_and_handles_unknown_category"() -> Any;
    $fn: "test_fit_transform_returns_loaders"() -> Any;
    $fn: "test_transform_before_fit_and_missing_columns"() -> Any;
    $fn: "test_save_load_roundtrip"(Any tmp_path) -> Any;
    $fn: "test_load_rejects_tampered_payload"(Any tmp_path) -> Any;
    $fn: "test_load_rejects_missing_or_malformed_sidecar"(Any tmp_path) -> Any;
    $fn: "test_load_never_unpickles_foreign_file"(Any tmp_path, Any monkeypatch) -> Any;
    $fn: "test_hmac_key_mode"(Any tmp_path) -> Any;
}
# Source utility file: modules/kernels/tasks/async_executor.py
$module: "modules::kernels::tasks::async_executor" {
    $const: Any _PARALLEL;
    $const: Any _MAX_WORKERS;
    $fn: "_pool"() -> Any;
    $cls: "AtomJob" {
    }
    $cls: "PipelineExecutor" {
        $mtd: $init(Any device) -> PipelineExecutor; $mtd: "execute"(Any pipeline_id, Any bindings, Option[Any] ctx <- None) -> Any; $mtd: "_wave_jobs"(Any wave, Any step_fns, Any store) -> Any;
        $mtd: "_store_result"(Any store, Any job, Any value) -> Any; $mtd: "execute_sync"(Any pipeline_id, Any bindings, **Any ctx) -> Any; $mtd: "execute_async"(Any pipeline_id, Any bindings, Option[Any] ctx <- None) -> Any;
        $mtd: "_run_wave_async"(Any wave, Any step_fns, Any store, Any loop) -> Any;
    }
    $fn: "execute_pipeline"(Any pipeline_id, Any bindings, Option[Any] device <- None, Option[Any] ctx <- None) -> Any;
    $fn: "execute_pipeline_async"(Any pipeline_id, Any bindings, Option[Any] device <- None, Option[Any] ctx <- None) -> Any;
    $fn: "run_async"(Any coro) -> Any;
}
# Source utility file: modules/kernels/tasks/pipelines.py
$module: "modules::kernels::tasks::pipelines" {
    $cls: "PipelineStep" {
    }
    $cls: "PipelineSpec" {
    }
    $fn: "_step"(Any step_id, Any atom_id, Any worker, Option[Any] deps <- None, Option[Any] output_key <- None, Option[Any] parallel_group <- None, Option[Any] description <- None) -> Any;
    $const: Any PIPELINE_LORA_FORWARD;
    $const: Any PIPELINE_MAMBA_SCAN;
    $const: Any PIPELINE_SPARSE_ATTENTION;
    $const: Any PIPELINE_PATHWAY_ROUTER;
    $const: Any PIPELINE_PATHWAY_LOWRANK;
    $const: Any PIPELINE_PATHWAY_SEQ_SUM;
    $const: Any PIPELINE_PATHWAY_LINGUISTIC;
    $const: Any PIPELINE_PATHWAY_DENOISE;
    $const: Any PIPELINE_BILINEAR_DOWN;
    $fn: "get_pipeline"(Any pipeline_id) -> Any;
    $fn: "list_pipelines"() -> Any;
    $fn: "pipeline_waves"(Any spec) -> Any;
    $fn: "pipeline_status"() -> Any;
    $fn: "build_step_bindings"(Any spec, Any bindings) -> Any;
}
# Source utility file: modules/models/ai/decoder/vision/pipeline/__init__.py
$module: "modules::models::ai::decoder::vision::pipeline::__init__" {
    $const: Any $exports;
}
# Source utility file: modules/models/ai/decoder/vision/pipeline/dynamics.py
$module: "modules::models::ai::decoder::vision::pipeline::dynamics" {
    $fn: "_masked_stats"(Any image, Any mask, Any depth, Any saliency, Any box) -> Any;
    $cls: "DynamicsTemplate": DLModule {
        $mtd: $init(Option[Any] template_dim <- None, Option[Any] hidden <- None) -> DynamicsTemplate; $mtd: $fw(Any image, Any mask, Any depth, Any saliency, Any box, Any type_id) -> TorchTensor[Any];
    }
    $cls: "MasterAdapter": DLModule {
        $mtd: $init(Any master, Option[Any] other_dim <- None) -> MasterAdapter; $mtd: "_all_scalars"(Any node, Any acc) -> Any; $mtd: "_collect"(Any node, Any acc) -> Any;
        $mtd: $fw(Any crop) -> TorchTensor[Any];
    }
}
# Source utility file: modules/models/ai/decoder/vision/pipeline/dynamics_features.py
$module: "modules::models::ai::decoder::vision::pipeline::dynamics_features" {
    $const: Any _EPS;
    $const: Any _MASTER_COMPONENTS;
    $const: Any _N_STATS;
    $const: Any _GRID_S;
    $const: Any _GRID_C;
    $const: Any _K_MAX;
    $const: Any _IMG_GLOBAL;
    $const: Any _T_BLOCK;
    $const: Any _MOTION_GRID;
    $const: Any _MGRID_S;
    $const: Any _T_WIDTHS;
    $fn: "_luma"(Any img) -> Any;
    $fn: "_grad"(Any x) -> Any;
    $fn: "_laplacian"(Any x) -> Any;
    $fn: "_gauss_kernel"(Any sigma, Any device, Any dtype) -> Any;
    $fn: "_blur"(Any x, Any sigma) -> Any;
    $fn: "_rgb_to_hsv"(Any img) -> Any;
    $fn: "_hist"(Any vals, Any bins, Option[Any] lo <- None, Option[Any] hi <- None, Option[Any] weights <- None) -> Any;
    $fn: "_stats"(Any v, Option[Any] n <- None) -> Any;
    $cls: "DynamicsFeatureBank": DLModule {
        $mtd: $init(Option[Any] out_dim <- None, Option[Any] n_types <- None) -> DynamicsFeatureBank; $mtd: "_make_gabor_bank"(Option[Any] ksize <- None, Option[Any] sigma <- None, Option[Any] lam <- None) -> Any; $mtd: "_make_dct_matrix"(Any n) -> Any;
        $mtd: "_gather_leaves"(Any node, Any acc) -> Any; $mtd: "_master_stats"(Any master_out, Any device, Any dtype) -> Any; $mtd: "_moments"(Any f) -> Any;
        $mtd: "_hu"(Any mask) -> Any; $mtd: "_panoptic"(Any mask, Any box_n, Any type_id, Any device, Any dtype) -> Any; $mtd: "_symmetry"(Any luma, Any mask) -> Any;
        $mtd: "_posture"(Any luma) -> Any; $mtd: "_color_hist"(Any img, Any mask) -> Any; $mtd: "_color_moments"(Any img, Any mask) -> Any;
        $mtd: "_lbp"(Any luma) -> Any; $mtd: "_gabor"(Any luma) -> Any; $mtd: "_glcm"(Any luma) -> Any;
        $mtd: "_keypoints"(Any luma) -> Any; $mtd: "_dct"(Any luma) -> Any; $mtd: "_wavelet"(Any luma) -> Any;
        $mtd: "_spectrum"(Any luma) -> Any; $mtd: "_energy_info"(Any luma, Any mask) -> Any; $mtd: "_kinematics"(Any luma, Any mask, Any box_n) -> Any;
        $mtd: "_rotational"(Any luma, Any mask) -> Any; $mtd: "_depth_saliency"(Any depth, Any sal, Any mask) -> Any; $mtd: "_local_grid"(Any img, Any mask, Any depth, Any sal) -> Any;
        $mtd: "_median"(Any x) -> Any; $mtd: "_deriv"(Any q, Any dt) -> Any; $mtd: "_kin_block"(Any q) -> Any;
        $mtd: "_ang_block"(Any a) -> Any; $mtd: "_shape_block"(Any s, Any dt) -> Any; $mtd: "_t1_band_energy"(Any band, Any traj) -> Any;
        $mtd: "_t2_linear"(Any traj) -> Any; $mtd: "_t3_angular"(Any traj, Any mask) -> Any; $mtd: "_t4_scale_shape"(Any traj) -> Any;
        $mtd: "_t5_flow_moments"(Any flow, Any mask) -> Any; $mtd: "_t6_temporal_texture"(Any traj) -> Any; $mtd: "_t7_dwell"(Any traj, Any admission) -> Any;
        $mtd: "_t8_band_hold"(Any band) -> Any; $mtd: "_t9_temporal_spectrum"(Any traj) -> Any; $mtd: "_t10_cross_band"(Any band, Any traj) -> Any;
        $mtd: "_motion_grid"(Any flow, Any traj) -> Any; $mtd: "_temporal_block"(Any band, Any flow, Any traj, Any mask, Any admission) -> Any; $mtd: $fw(Any crop, Any mask, Any depth, Any sal, Any box_n, Any type_id, Option[Any] master_out <- None, Option[Any] band <- None, Option[Any] flow <- None, Option[Any] traj <- None, Option[Any] admission <- None) -> TorchTensor[Any];
        $mtd: "feature_layout"(Option[Any] mode <- None) -> Any; $mtd: "last_layout"() -> Any;
    }
}
# Source utility file: modules/models/ai/decoder/vision/pipeline/embed_compress.py
$module: "modules::models::ai::decoder::vision::pipeline::embed_compress" {
    $const: Any _EPS;
    $cls: "LowRankLinear": DLModule {
        $mtd: $init(Any d_in, Any d_out, Any rank, Option[Any] bias <- None) -> LowRankLinear; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "Proj": DLModule {
        $mtd: $init(Any d_in, Any d_out, Any rank, Option[Any] kernel <- None) -> Proj; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "RMSNorm": DLModule {
        $mtd: $init(Any d, Option[Any] eps <- None) -> RMSNorm; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "PushPullSelfAttn": DLModule {
        $mtd: $init(Any d_model, Any d_attn, Any rank, Any kernel) -> PushPullSelfAttn; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "CoAttn": DLModule {
        $mtd: $init(Any d_model, Any d_attn, Any rank, Any kernel) -> CoAttn; $mtd: $fw(Any q, Any kv) -> TorchTensor[Any];
    }
    $cls: "MLP": DLModule {
        $mtd: $init(Any d_model, Any rank, Any act) -> MLP; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $fn: "_window_pool"(Any x, Any norm, Option[Any] win <- None) -> Any;
    $cls: "SpectralDualLayer": DLModule {
        $mtd: $init(Any d_model, Any d_attn, Any rank, Any kernel, Any compress, Any act) -> SpectralDualLayer; $mtd: "to_freq"(Any x) -> Any; $mtd: "from_freq"(Any hf) -> Any;
        $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "EmbeddingCompressor": DLModule {
        $mtd: $init(Any d_model, Any seq_len, Option[Any] d_attn <- None, Option[Any] rank <- None, Option[Any] kernel <- None, Option[Any] act <- None) -> EmbeddingCompressor; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "ConformerActivation2d": DLModule {
        $mtd: $init(Any ch, Option[Any] kernel <- None) -> ConformerActivation2d; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "ConformerResize2d": DLModule {
        $mtd: $init(Any in_size, Option[Any] out_size <- None, Option[Any] in_ch <- None, Option[Any] hidden <- None, Option[Any] out_ch <- None, Option[Any] kernel <- None) -> ConformerResize2d; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
}
# Source utility file: modules/models/ai/decoder/vision/pipeline/heads.py
$module: "modules::models::ai::decoder::vision::pipeline::heads" {
    $cls: "PipelineHeads": DLModule {
        $mtd: $init(Option[Any] base <- None, Option[Any] levels <- None, Option[Any] max_objects <- None, Option[Any] max_fg <- None, Option[Any] max_bg <- None) -> PipelineHeads; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $cls: "InpaintNet": DLModule {
        $mtd: $init(Option[Any] hidden <- None) -> InpaintNet; $mtd: $fw(Any x, Any known) -> TorchTensor[Any];
    }
}
# Source utility file: modules/models/ai/decoder/vision/pipeline/pipeline.py
$module: "modules::models::ai::decoder::vision::pipeline::pipeline" {
    $const: Any _TYPE_ID;
    $fn: "_warp"(Any field, Any u, Any v) -> Any;
    $fn: "_bbox_from_mask"(Any mask, Option[Any] thr <- None) -> Any;
    $fn: "_crop_resize"(Any img, Any box, Any size) -> Any;
    $fn: "_norm_box"(Any box, Any H, Any W, Any device, Any dtype) -> Any;
    $fn: "_masked_mean"(Any field, Any mask) -> Any;
    $fn: "_active"(Any scores, Any thr) -> Any;
    $cls: "ObjectExtractionPipeline": DLModule {
        $mtd: $init(Option[Any] base <- None, Option[Any] levels <- None, Option[Any] work_size <- None, Option[Any] ref_size <- None, Option[Any] max_objects <- None, Option[Any] max_fg <- None, Option[Any] max_bg <- None, Option[Any] res_grid <- None, Option[Any] obj_thr <- None, Option[Any] fg_thr <- None, Option[Any] bg_thr <- None, Option[Any] res_thr <- None, Option[Any] dynamics_dim <- None, Option[Any] dynamics_master_size <- None, Option[Any] K <- None, Option[Any] band_taper <- None, Option[Any] spectral_lora <- None, Option[Any] fft_tile <- None, Option[Any] chunk <- None, Option[Any] flow_levels <- None, Option[Any] flow_iters <- None, Option[Any] master <- None, Option[Any] use_master <- None, Option[Any] use_vec_image_tensor <- None, Option[Any] vec_tile <- None, Option[Any] vec_embed <- None, Option[Any] vec_rank <- None, Option[Any] vec_branch_features <- None, Option[Any] vec_latent_channels <- None, Option[Any] vec_compress <- None) -> ObjectExtractionPipeline; $mtd: "_bank_dynamics"(Any crop, Any mask, Any depth, Any sal, Any box_n, Any type_key) -> Any; $mtd: "_stack_batch"(Any tensors) -> Any;
        $mtd: "_vec_image_tensor"(Any crops) -> Any; $mtd: "_mask_series"(Any mask, Any flow_uv) -> Any; $mtd: "_struct_volume"(Any vol_work, Any mask_series, Any box) -> Any;
        $mtd: "_bank_dynamics_video"(Any crop, Any mask, Any depth, Any sal, Any box_n, Any type_key, Any vol_work, Any flow_uv) -> Any; $mtd: "_one_structure"(Any xi, Any source, Any mask, Any depth, Any sal, Any type_key, Option[Any] video_ctx <- None) -> Any; $mtd: "_process_image"(Any xi, Any heads_b, Any want_recon, Option[Any] video_ctx <- None) -> Any;
        $mtd: $fw(Any image, Option[Any] return_reconstruction <- None) -> TorchTensor[Any]; $mtd: "_vec_video_tensor"(Any band_list) -> Any; $mtd: "forward_video"(Any vol, Option[Any] src_fps <- None, Option[Any] return_reconstruction <- None) -> Any;
    }
}
# Source utility file: modules/models/ai/decoder/vision/smoke_test.py
$module: "modules::models::ai::decoder::vision::smoke_test" {
    $const: Any _DEVICE;
    $fn: "_shape"(Any x) -> Any;
    $fn: "run_individual"() -> Any;
    $fn: "run_master"() -> Any;
    $fn: "run_taxonomy"() -> Any;
    $fn: "run_dims"() -> Any;
    $fn: "run_pipeline"() -> Any;
    $fn: "run_tokenizer"() -> Any;
    $fn: "run_codebook"() -> Any;
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/config.py
$module: "modules::models::ai::encoder::vision::image_encoder::config" {
    $cls: "BackboneConfig" {
    }
    $cls: "InstanceHeadConfig" {
        $mtd: "parts_channels"() -> Any;
    }
    $cls: "DetectionHeadConfig" {
    }
    $cls: "AttributeHeadConfig" {
    }
    $cls: "EmbeddingConfig" {
    }
    $cls: "EmbeddingDimLayout" {
        $mtd: "as_dict"() -> Any; $mtd: "total"() -> Any; $mtd: "validate"() -> Any;
    }
    $const: Any VISUAL_MIN_FRACTION;
    $fn: "resolve_embed_dims"(Any output_embed_dim, Any dim_fractions, Option[Any] dim_absolute <- None, Option[Any] include_track_id <- None, Option[Any] include_frame_index <- None, Option[Any] track_id_dim <- None, Option[Any] frame_index_dim <- None) -> Any;
    $cls: "ResidualStreamConfig" {
        $mtd: "dynamics_total"() -> Any; $mtd: "validate_dynamics"() -> Any;
    }
    $cls: "PositionalEncoderConfig" {
    }
    $cls: "TokenizerConfig" {
    }
    $cls: "MotionConfig" {
    }
    $cls: "VideoConfig" {
    }
    $cls: "LossConfig" {
    }
    $cls: "TrainConfig" {
    }
    $cls: "InputNormalizeConfig" {
    }
    $cls: "PipelineConfig" {
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/default_config.py
$module: "modules::models::ai::encoder::vision::image_encoder::default_config" {
    $const: Any PRODUCT_DIM;
    $const: Any PRODUCT_LORA_RANK;
    $const: Any PRODUCT_LATENT_LAYERS;
    $const: Any PRODUCT_PERCEPTION_LAYERS;
    $const: Any PRODUCT_CHUNK_SIZE;
    $fn: "default_vision_latent_config"(**Any overrides) -> Any;
    $fn: "default_vit_perception_config"(**Any overrides) -> Any;
    $fn: "default_tokenizer_config"(**Any overrides) -> Any;
    $fn: "default_pipeline_config"(**Any overrides) -> Any;
    $const: Any $exports;
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/losses/composite_loss.py
$module: "modules::models::ai::encoder::vision::image_encoder::losses::composite_loss" {
    $cls: "PHNetLoss": DLModule {
        $mtd: $init(Any cfg) -> PHNetLoss; $mtd: $fw(Any pred_semantic, Any pred_heatmap, Any pred_primary, Any pred_parts, Any gt) -> TorchTensor[Any];
    }
    $cls: "FullPipelineLoss": DLModule {
        $mtd: $init(Any cfg) -> FullPipelineLoss; $mtd: $fw(Any pred_sem, Any pred_hm, Any pred_pri, Any pred_prt, Any raw_det_scales, Any gt, Any image_hw, Option[Any] pose_logits <- None, Option[Any] face_scores <- None, Option[Any] expr_logits <- None) -> TorchTensor[Any];
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/models/pipeline.py
$module: "modules::models::ai::encoder::vision::image_encoder::models::pipeline" {
    $cls: "FullPipeline": DLModule {
        $mtd: $init(Any cfg) -> FullPipeline; $mtd: "select_detection_features"(Any pyramid) -> Any; $mtd: "forward_train"(Any image) -> Any;
        $mtd: $fw(Any image) -> TorchTensor[Any];
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_ops/__init__.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_ops::__init__" {
    $const: Any $exports;
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_ops/fragment_writer.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_ops::fragment_writer" {
    $cls: "ConsolidatedObjectVectorWriter" {
        $mtd: $init(Option[Any] crop_size <- None) -> ConsolidatedObjectVectorWriter; $mtd: "attach_pose"(Any fragment, Any pose_label) -> Any; $mtd: "attach_facial"(Any fragment, Any face_present, Any expression) -> Any;
        $mtd: "attach_pixel_crop"(Any fragment, Any source_image) -> Any; $mtd: "write_all"(Any fragments, Any source_image, Any pose_labels, Any face_present_list, Any expression_list) -> Any;
    }
}
```

- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_ops/integration.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_ops/integration.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_mask_box_iou`, `IntegrationModule`, `__init__`, `_iou_table`, `consolidate`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_ops/nms.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_ops/nms.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `box_iou`, `_nms_torch_local`, `nms_boxes`, `CustomNMS`, `__init__`, `__call__`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_ops/panoptic_fusion.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_ops/panoptic_fusion.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `PanopticFusionModule`, `__init__`, `fuse`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_ops/saliency_engine.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_ops/saliency_engine.py)** — source items: `MOVING_POSES`, `EyePriorityStacking`, `assign_priorities`, `sort`, `sort_bundles`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_stack/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_stack/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_stack/args_schema.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_stack/args_schema.py)** — source items: `default_pipeline_args`, `default_tokenizer_args`, `default_latent_args`, `default_perception_args`, `default_all_args`, `describe_arg_namespaces`, `PIPELINE_ARG_KEYS`, `TOKENIZER_ARG_TOP_KEYS`, `LATENT_ARG_TOP_KEYS`, `PERCEPTION_ARG_TOP_KEYS`, `validate_namespace_keys`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_stack/config_builder.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_stack/config_builder.py)** — source items: `build_pipeline_args`, `build_tokenizer_config`, `build_latent_config`, `build_perception_config`, `resolve_stage_flags`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_stack/dict_utils.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_stack/dict_utils.py)** — source items: `T`, `deep_merge`, `_unwrap_optional`, `dataclass_from_dict`, `dataclass_to_dict`, `defaults_dict`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_stack/image_video_encoder.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_stack/image_video_encoder.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `ImageVideoEncoder`, `__init__`, `arg_namespaces`, `default_args`, `config_summary`, `forward`, `_parse_image`, `_run_tokenizer`, `_freeze_module`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_stack/output.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_stack/output.py)** — source items: `ImageVideoEncoderOutput`, `embed_dim`
- **Utility Module [`modules/models/ai/encoder/vision/image_encoder/pipeline_stack/parser.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/ai/encoder/vision/image_encoder/pipeline_stack/parser.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `InferenceRunnerParser`, `__init__`, `__call__`, `from_checkpoint`
- **Utility Module [`modules/models/api/dynamic_pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/api/dynamic_pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `CONFIG_FILE`, `_default_config`, `DynamicPipelineManager`, `__init__`, `_load_config`, `_save_config`, `_instantiate_model`, `_initialize_from_config`, `add_model`, `bind_component`, `execute_component`, `execute_daemon_action`
- **Utility Module [`modules/models/deep_learning/transformers/hrm/builder.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/deep_learning/transformers/hrm/builder.py)** — source items: `HRMPipelineBuilder`, `_save_template`, `create_hrm_pipeline`
- **Utility Module [`modules/models/deep_learning/transformers/models/_base.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/deep_learning/transformers/models/_base.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_resolve_pipeline_module`, `_parse_model_config`, `_broadcast_layer_configs`, `BaseTransformerModel`, `__init__`, `_run_tokenizer`, `encode_text`, `generate`, `forward`
- **Utility Module [`modules/models/models.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/models.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`, `_extract_block_name`, `_sanitize_mermaid`, `_resolve_mermaid`, `Pipeline`, `__init__`, `_get_system_pipeline`, `forward`, `params_calculator`, `get_config_combinations`, `forward_pass_test`, `backprop_test`, `get_build_signature`, `to_advanced_pipeline`, `dummy_propagate`, `get_class_type`, `get_version_stamp`, `get_metadata_store`
- **Utility Module [`modules/test/test_kimi_delta_bidirectional.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/test/test_kimi_delta_bidirectional.py)** — source items: `DK`, `VARIANTS`, `_x`, `_build`, `_seq`, `test_project_shapes_and_ranges`, `test_keys_are_unit_norm_per_head`, `test_beta_is_not_doubled_here`, `test_delta_write_equals_delete_then_write`, `test_key_only_write_recalls_the_value`, `test_the_two_writes_commute_and_land_on_the_same_base`, `test_query_write_breaks_exact_key_recall_by_design`, `test_push_directions_differ_and_reversing_the_input_swaps_them`, `test_push_state_shape_is_independent_of_length`, `test_push_accepts_a_carry_in_state`, `test_alpha_zero_erases_the_carried_state`, `test_pull_shape_and_that_it_is_a_plain_matvec`, `test_pull_is_non_causal_every_position_reads_the_same_state`, `test_mixer_shape_and_both_inputs_matter`, `test_gate_mixer_is_a_convex_interpolation`, `test_unknown_mix_mode_rejected`, `test_every_mixer_parameter_gets_a_gradient`, `test_pipeline_shape`, `test_every_direction_runs_and_single_directions_skip_the_mixer`, `test_pipeline_under_every_mix_mode`, `test_forward_and_backward_only_differ`, `test_return_states_gives_both_memories`, `test_single_direction_leaves_the_other_state_none`, `test_carry_in_states_are_shape_checked`, `test_carry_in_state_changes_the_output`, `test_module_is_non_causal_in_both_directions`, `test_query_write_switch_changes_the_output`, `test_conv_is_centred_not_causal`, `test_rejects_indivisible_head_count`, `test_rejects_unknown_direction`, `test_asymmetric_value_width`, `test_every_parameter_gets_a_live_gradient`, `test_forget_gate_map_is_live_on_step_one`, `test_forget_gate_starts_open`, `test_backward_is_finite`, `test_lora_variant_is_smaller_than_dense`, `test_row_gates_are_learnable_and_regularised`, `test_closing_every_row_kills_both_directions`, `test_sparsity_none_has_no_gate`, `test_unknown_sparsity_mode_rejected`
- **Utility Module [`modules/test/test_spectral_compression.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/test/test_spectral_compression.py)** — source items: `_x`, `_model`, `_dead`, `test_p_is_two_blocks_of_d_by_half_d`, `test_p_is_one_generated_square_not_two_matrices`, `test_an_odd_width_is_rejected`, `test_project_gives_a_complex_half_width_tensor`, `test_the_two_projections_land_on_real_and_imaginary`, `test_unproject_reuses_p_transposed`, `test_unproject_comes_back_at_the_full_width`, `test_the_tail_takes_the_real_part_of_the_first_and_the_imag_of_the_second`, `test_the_tail_rms_norms_by_default`, `test_every_merge_mode_keeps_the_width`, `test_an_unknown_merge_is_rejected`, `test_the_projection_is_differentiable_end_to_end`, `test_variant_two_still_gives_the_shape_contract`, `test_the_filter_starts_at_exactly_one`, `test_the_identity_start_is_not_a_dead_start`, `test_the_response_is_positive_and_interpolated_to_the_length`, `test_one_filter_works_at_every_compression_level`, `test_the_response_is_clamped`, `test_a_per_channel_response_differs_across_channels`, `test_a_per_channel_filter_checks_its_width`, `test_a_symmetric_response_mirrors_about_the_middle`, `test_the_filter_passes_complex_tensors_through`, `test_bad_filter_geometry_is_rejected`, `test_the_bank_has_one_filter_per_between`, `test_a_disabled_bank_builds_nothing`, `test_per_pathway_banks_are_independent`, `test_a_shared_bank_gives_every_pathway_the_same_filter`, `test_an_out_of_range_boundary_is_a_pass_through`, `test_the_stack_calls_the_hook_between_layers_only`, `test_a_one_layer_stack_has_no_between`, `test_the_hook_actually_changes_the_output`, `test_a_non_callable_hook_is_rejected`, `test_the_wrapper_keeps_the_shape_contract`, `test_p_layers_give_two_to_the_p`, `test_both_complex_modes_run`, `test_concat_widens_the_stack_and_batched_does_not`, `test_the_batched_mode_does_not_leak_between_the_parts`, `test_the_concat_round_trip_is_exact`, `test_the_transform_is_a_unitary_fft_by_default`, `test_fft_shift_centres_dc`, `test_the_transform_can_be_turned_off`, `test_the_inverse_round_trips_when_nothing_was_compressed`, `test_the_inverse_is_on_by_default`, `test_turning_the_inverse_off_gives_the_frequency_reading_back`, `test_the_wrapper_has_p_minus_one_filters`, `test_the_filters_receive_gradient_through_the_whole_pipeline`, `test_the_bank_is_not_registered_twice`, `test_the_projection_generator_is_evaluated_once_per_forward`, `test_no_dead_parameters_in_any_configuration`, `test_every_mixer_runs`, `test_a_complex_input_is_refused`, `test_an_odd_model_width_is_refused`, `test_an_unknown_complex_mode_is_refused`, `test_return_info_describes_the_frequency_layout`, `test_report_shows_the_generated_projection_is_cheaper_than_dense`, `test_stack_kwargs_reach_the_stack`, `test_the_shift_stops_pooling_across_nyquist`, `test_the_shift_is_undone_before_the_inverse`, `test_the_defaults_make_the_output_a_resampled_signal`, `test_the_sample_rate_factor_tracks_the_compression`, `test_a_frequency_output_has_no_sample_rate_of_its_own`, `test_pooling_bins_then_inverting_shortens_the_signal`, `test_the_batched_layout_lets_the_filter_carry_phase`, `test_the_concat_layout_falls_back_to_zero_phase`, `test_asking_for_phase_under_concat_raises_rather_than_dropping_it`, `test_a_phase_response_is_complex_and_unit_gain_at_init`, `test_phase_rotates_without_changing_magnitude`, `test_the_phase_start_is_not_a_dead_start`, `test_a_phase_filter_refuses_a_real_stream`, `test_a_symmetric_phase_is_antisymmetric`, `test_the_pair_assembly_round_trips_exactly`, `test_the_pair_assembly_finds_the_right_halves`, `test_pair_mode_refuses_to_guess_the_batch`, `test_the_batch_size_is_cleared_after_every_forward`, `test_a_mismatched_pair_layout_is_rejected`, `test_the_roundtrip_multiplies_in_time`, `test_the_roundtrip_is_the_identity_at_init`, `test_the_window_does_something_a_frequency_response_cannot`, `test_the_roundtrip_trains_through_the_wrapper`, `test_no_window_is_allocated_when_the_roundtrip_is_off`, `test_an_unknown_mid_transform_is_rejected`, `test_the_new_paths_have_no_dead_parameters`
- **Utility Module [`modules/train/loss_pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/train/loss_pipeline/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`

```vetra
$namespace: "std::dl::pipeline_utils::subsystems";
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_ops/integration.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_ops::integration" {
    $fn: "_mask_box_iou"(Any mask, Any box) -> Any;
    $cls: "IntegrationModule" {
        $mtd: $init(Option[Any] iou_match_threshold <- None) -> IntegrationModule; $mtd: "_iou_table"(Any detections, Any seg_keys, Any panoptic_map) -> Any; $mtd: "consolidate"(Any detections, Any panoptic_map, Any img_h, Any img_w) -> Any;
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_ops/nms.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_ops::nms" {
    $fn: "box_iou"(Any a, Any b) -> Any;
    $fn: "_nms_torch_local"(Any boxes, Any scores, Any iou_threshold) -> Any;
    $fn: "nms_boxes"(Any boxes, Any scores, Any iou_threshold) -> Any;
    $cls: "CustomNMS" {
        $mtd: $init(Option[Any] iou_threshold <- None, Option[Any] score_threshold <- None) -> CustomNMS; $mtd: $fw(Any detections, Option[Any] learned_threshold <- None) -> TorchTensor[Any];
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_ops/panoptic_fusion.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_ops::panoptic_fusion" {
    $cls: "PanopticFusionModule" {
        $mtd: $init(Option[Any] stuff_threshold <- None) -> PanopticFusionModule; $mtd: "fuse"(Any semantic_logits, Any instance_masks, Any instance_class_ids) -> Any;
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_ops/saliency_engine.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_ops::saliency_engine" {
    $const: Any MOVING_POSES;
    $cls: "EyePriorityStacking" {
        $mtd: "assign_priorities"(Any fragments, Option[Any] motion_by_id <- None) -> Any; $mtd: "sort"(Any fragments) -> Any; $mtd: "sort_bundles"(Any bundles) -> Any;
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_stack/__init__.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_stack::__init__" {
    $const: Any $exports;
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_stack/args_schema.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_stack::args_schema" {
    $fn: "default_pipeline_args"() -> Any;
    $fn: "default_tokenizer_args"() -> Any;
    $fn: "default_latent_args"() -> Any;
    $fn: "default_perception_args"() -> Any;
    $fn: "default_all_args"() -> Any;
    $fn: "describe_arg_namespaces"() -> Any;
    $const: Any PIPELINE_ARG_KEYS;
    $const: Any TOKENIZER_ARG_TOP_KEYS;
    $const: Any LATENT_ARG_TOP_KEYS;
    $const: Any PERCEPTION_ARG_TOP_KEYS;
    $fn: "validate_namespace_keys"(Any namespace, Any args, Option[Any] strict <- None) -> Any;
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_stack/config_builder.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_stack::config_builder" {
    $fn: "build_pipeline_args"(Option[Any] override <- None) -> Any;
    $fn: "build_tokenizer_config"(Option[Any] tokenizer_args <- None, Option[Any] strict <- None) -> Any;
    $fn: "build_latent_config"(Option[Any] latent_args <- None, Option[Any] strict <- None, Option[Any] force_enabled <- None) -> Any;
    $fn: "build_perception_config"(Option[Any] perception_args <- None, Option[Any] strict <- None, Option[Any] force_enabled <- None) -> Any;
    $fn: "resolve_stage_flags"(Any pipeline_args, Any latent_cfg, Any perception_cfg) -> Any;
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_stack/dict_utils.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_stack::dict_utils" {
    $const: Any T;
    $fn: "deep_merge"(Any base, Any override) -> Any;
    $fn: "_unwrap_optional"(Any tp) -> Any;
    $fn: "dataclass_from_dict"(Option[Any] data <- None) -> Any;
    $fn: "dataclass_to_dict"(Any obj) -> Any;
    $fn: "defaults_dict"() -> Any;
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_stack/image_video_encoder.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_stack::image_video_encoder" {
    $cls: "ImageVideoEncoder": DLModule {
        $mtd: $init(Option[Any] tokenizer_args <- None, Option[Any] latent_args <- None, Option[Any] perception_args <- None, Option[Any] pipeline_args <- None, Option[Any] strict_args <- None, Option[Any] parser <- None) -> ImageVideoEncoder; $mtd: "arg_namespaces"() -> Any; $mtd: "default_args"() -> Any;
        $mtd: "config_summary"() -> Any; $mtd: $fw(Any inputs, Option[Any] fragments <- None, Option[Any] parse_fn <- None, Option[Any] materialize_dense <- None, Option[Any] skip_renorm <- None, Option[Any] return_latent_aux <- None, Option[Any] return_perception_tokens <- None, Option[Any] fps <- None, Option[Any] source_fps <- None) -> TorchTensor[Any]; $mtd: "_parse_image"(Any inputs) -> Any;
        $mtd: "_run_tokenizer"(Any inputs, Any fragments, Any parse_fn, Any materialize_dense, Any skip_renorm, Any fps, Any source_fps) -> Any; $mtd: "_freeze_module"(Any module) -> Any;
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_stack/output.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_stack::output" {
    $cls: "ImageVideoEncoderOutput" {
        $mtd: "embed_dim"() -> Any;
    }
}
# Source utility file: modules/models/ai/encoder/vision/image_encoder/pipeline_stack/parser.py
$module: "modules::models::ai::encoder::vision::image_encoder::pipeline_stack::parser" {
    $cls: "InferenceRunnerParser" {
        $mtd: $init(Any runner, Any class_names) -> InferenceRunnerParser; $mtd: $fw(Any frame) -> TorchTensor[Any]; $mtd: "from_checkpoint"(Any checkpoint_path, Any cfg, Option[Any] class_names <- None) -> Any;
    }
}
# Source utility file: modules/models/api/dynamic_pipeline.py
$module: "modules::models::api::dynamic_pipeline" {
    $const: Any CONFIG_FILE;
    $fn: "_default_config"() -> Any;
    $cls: "DynamicPipelineManager" {
        $mtd: $init() -> DynamicPipelineManager; $mtd: "_load_config"() -> Any; $mtd: "_save_config"() -> Any;
        $mtd: "_instantiate_model"(Any model_id, Any model_conf) -> Any; $mtd: "_initialize_from_config"() -> Any; $mtd: "add_model"(Any model_id, Any config) -> Any;
        $mtd: "bind_component"(Any component, Any model_id, Any prompt_template) -> Any; $mtd: "execute_component"(Any component, Any input_data, **Any kwargs) -> Any; $mtd: "execute_daemon_action"(Any command, Option[Any] plane <- None, **Any kwargs) -> Any;
    }
}
# Source utility file: modules/models/deep_learning/transformers/hrm/builder.py
$module: "modules::models::deep_learning::transformers::hrm::builder" {
    $cls: "HRMPipelineBuilder" {
        $mtd: "_save_template"(Any template_name, Any mmd_content) -> Any; $mtd: "create_hrm_pipeline"(Any template_name, Any hrm_config, Option[Any] n_classes <- None, **Any pipeline_kwargs) -> Any;
    }
}
# Source utility file: modules/models/deep_learning/transformers/models/_base.py
$module: "modules::models::deep_learning::transformers::models::_base" {
    $fn: "_resolve_pipeline_module"(Any explicit, Any cfg) -> Any;
    $fn: "_parse_model_config"(Any model_config) -> Any;
    $fn: "_broadcast_layer_configs"(Any shared_cfg, Any per_layer_cfgs, Any n) -> Any;
    $cls: "BaseTransformerModel": DLModule {
        $mtd: $init(Option[Any] device <- None, Option[Any] dtype <- None, **Any kwargs) -> BaseTransformerModel; $mtd: "_run_tokenizer"(Any x, Any tokenizer) -> Any; $mtd: "encode_text"(Any x, Option[Any] tokenizer <- None, Option[Any] embeddings <- None, Option[Any] positional_encoder <- None) -> Any;
        $mtd: "generate"(Any input_ids, Option[Any] max_new_tokens <- None, Option[Any] eos_token_id <- None, Option[Any] pad_token_id <- None, **Any kwargs) -> Any; $mtd: $fw(Any x, **Any kwargs) -> TorchTensor[Any];
    }
}
# Source utility file: modules/models/models.py
$module: "modules::models::models" {
    $const: Any $exports;
    $fn: "_extract_block_name"(Any label) -> Any;
    $fn: "_sanitize_mermaid"(Any mermaid, Any blocked) -> Any;
    $fn: "_resolve_mermaid"(Option[Any] mermaid_flowchart <- None, Option[Any] mermaid_path <- None, Option[Any] template_name <- None) -> Any;
    $cls: "Pipeline": DLModule {
        $mtd: $init(Option[Any] mermaid_flowchart <- None, Option[Any] mermaid_path <- None, Option[Any] template_name <- None, Option[Any] modules <- None, Option[Any] configs <- None, Option[Any] overriding_params <- None, Option[Any] device <- None, Option[Any] dtype <- None, **Any kwargs) -> Pipeline; $mtd: "_get_system_pipeline"() -> Any; $mtd: $fw(Any x) -> TorchTensor[Any];
        $mtd: "params_calculator"() -> Any; $mtd: "get_config_combinations"(Option[Any] max_combinations <- None, Option[Any] sample_strategy <- None) -> Any; $mtd: "forward_pass_test"(Any input_shape, Option[Any] check_nan_inf <- None) -> Any;
        $mtd: "backprop_test"(Any input_shape, Option[Any] check_grad_norms <- None, Option[Any] gradient_clip_max_norm <- None) -> Any; $mtd: "get_build_signature"() -> Any; $mtd: "to_advanced_pipeline"() -> Any;
        $mtd: "dummy_propagate"(Any input_shape) -> Any; $mtd: "get_class_type"() -> Any; $mtd: "get_version_stamp"() -> Any;
        $mtd: "get_metadata_store"() -> Any;
    }
}
# Source utility file: modules/test/test_kimi_delta_bidirectional.py
$module: "modules::test::test_kimi_delta_bidirectional" {
    $const: Any DK;
    $const: Any VARIANTS;
    $fn: "_x"(Option[Any] seed <- None) -> Any;
    $fn: "_build"(Any name, **Any kw) -> Any;
    $fn: "_seq"(Option[Any] seed <- None, Option[Any] dv <- None) -> Any;
    $fn: "test_project_shapes_and_ranges"(Any name) -> Any;
    $fn: "test_keys_are_unit_norm_per_head"() -> Any;
    $fn: "test_beta_is_not_doubled_here"() -> Any;
    $fn: "test_delta_write_equals_delete_then_write"() -> Any;
    $fn: "test_key_only_write_recalls_the_value"() -> Any;
    $fn: "test_the_two_writes_commute_and_land_on_the_same_base"() -> Any;
    $fn: "test_query_write_breaks_exact_key_recall_by_design"() -> Any;
    $fn: "test_push_directions_differ_and_reversing_the_input_swaps_them"() -> Any;
    $fn: "test_push_state_shape_is_independent_of_length"() -> Any;
    $fn: "test_push_accepts_a_carry_in_state"() -> Any;
    $fn: "test_alpha_zero_erases_the_carried_state"() -> Any;
    $fn: "test_pull_shape_and_that_it_is_a_plain_matvec"() -> Any;
    $fn: "test_pull_is_non_causal_every_position_reads_the_same_state"() -> Any;
    $fn: "test_mixer_shape_and_both_inputs_matter"(Any mode) -> Any;
    $fn: "test_gate_mixer_is_a_convex_interpolation"() -> Any;
    $fn: "test_unknown_mix_mode_rejected"() -> Any;
    $fn: "test_every_mixer_parameter_gets_a_gradient"(Any mode) -> Any;
    $fn: "test_pipeline_shape"(Any name) -> Any;
    $fn: "test_every_direction_runs_and_single_directions_skip_the_mixer"(Any name, Any directions) -> Any;
    $fn: "test_pipeline_under_every_mix_mode"(Any mode) -> Any;
    $fn: "test_forward_and_backward_only_differ"() -> Any;
    $fn: "test_return_states_gives_both_memories"() -> Any;
    $fn: "test_single_direction_leaves_the_other_state_none"() -> Any;
    $fn: "test_carry_in_states_are_shape_checked"() -> Any;
    $fn: "test_carry_in_state_changes_the_output"() -> Any;
    $fn: "test_module_is_non_causal_in_both_directions"(Any name) -> Any;
    $fn: "test_query_write_switch_changes_the_output"() -> Any;
    $fn: "test_conv_is_centred_not_causal"() -> Any;
    $fn: "test_rejects_indivisible_head_count"() -> Any;
    $fn: "test_rejects_unknown_direction"() -> Any;
    $fn: "test_asymmetric_value_width"(Any name) -> Any;
    $fn: "test_every_parameter_gets_a_live_gradient"(Any name, Any directions) -> Any;
    $fn: "test_forget_gate_map_is_live_on_step_one"() -> Any;
    $fn: "test_forget_gate_starts_open"() -> Any;
    $fn: "test_backward_is_finite"(Any name) -> Any;
    $fn: "test_lora_variant_is_smaller_than_dense"() -> Any;
    $fn: "test_row_gates_are_learnable_and_regularised"(Any mode) -> Any;
    $fn: "test_closing_every_row_kills_both_directions"() -> Any;
    $fn: "test_sparsity_none_has_no_gate"() -> Any;
    $fn: "test_unknown_sparsity_mode_rejected"() -> Any;
}
# Source utility file: modules/test/test_spectral_compression.py
$module: "modules::test::test_spectral_compression" {
    $fn: "_x"(Option[Any] b <- None, Option[Any] n <- None, Option[Any] d <- None) -> Any;
    $fn: "_model"(**Any kw) -> Any;
    $fn: "_dead"(Any module) -> Any;
    $fn: "test_p_is_two_blocks_of_d_by_half_d"() -> Any;
    $fn: "test_p_is_one_generated_square_not_two_matrices"() -> Any;
    $fn: "test_an_odd_width_is_rejected"() -> Any;
    $fn: "test_project_gives_a_complex_half_width_tensor"() -> Any;
    $fn: "test_the_two_projections_land_on_real_and_imaginary"() -> Any;
    $fn: "test_unproject_reuses_p_transposed"() -> Any;
    $fn: "test_unproject_comes_back_at_the_full_width"() -> Any;
    $fn: "test_the_tail_takes_the_real_part_of_the_first_and_the_imag_of_the_second"() -> Any;
    $fn: "test_the_tail_rms_norms_by_default"() -> Any;
    $fn: "test_every_merge_mode_keeps_the_width"(Any merge) -> Any;
    $fn: "test_an_unknown_merge_is_rejected"() -> Any;
    $fn: "test_the_projection_is_differentiable_end_to_end"() -> Any;
    $fn: "test_variant_two_still_gives_the_shape_contract"() -> Any;
    $fn: "test_the_filter_starts_at_exactly_one"() -> Any;
    $fn: "test_the_identity_start_is_not_a_dead_start"() -> Any;
    $fn: "test_the_response_is_positive_and_interpolated_to_the_length"() -> Any;
    $fn: "test_one_filter_works_at_every_compression_level"() -> Any;
    $fn: "test_the_response_is_clamped"() -> Any;
    $fn: "test_a_per_channel_response_differs_across_channels"() -> Any;
    $fn: "test_a_per_channel_filter_checks_its_width"() -> Any;
    $fn: "test_a_symmetric_response_mirrors_about_the_middle"() -> Any;
    $fn: "test_the_filter_passes_complex_tensors_through"() -> Any;
    $fn: "test_bad_filter_geometry_is_rejected"() -> Any;
    $fn: "test_the_bank_has_one_filter_per_between"() -> Any;
    $fn: "test_a_disabled_bank_builds_nothing"() -> Any;
    $fn: "test_per_pathway_banks_are_independent"() -> Any;
    $fn: "test_a_shared_bank_gives_every_pathway_the_same_filter"() -> Any;
    $fn: "test_an_out_of_range_boundary_is_a_pass_through"() -> Any;
    $fn: "test_the_stack_calls_the_hook_between_layers_only"() -> Any;
    $fn: "test_a_one_layer_stack_has_no_between"() -> Any;
    $fn: "test_the_hook_actually_changes_the_output"() -> Any;
    $fn: "test_a_non_callable_hook_is_rejected"() -> Any;
    $fn: "test_the_wrapper_keeps_the_shape_contract"() -> Any;
    $fn: "test_p_layers_give_two_to_the_p"(Any p) -> Any;
    $fn: "test_both_complex_modes_run"(Any mode) -> Any;
    $fn: "test_concat_widens_the_stack_and_batched_does_not"() -> Any;
    $fn: "test_the_batched_mode_does_not_leak_between_the_parts"() -> Any;
    $fn: "test_the_concat_round_trip_is_exact"() -> Any;
    $fn: "test_the_transform_is_a_unitary_fft_by_default"() -> Any;
    $fn: "test_fft_shift_centres_dc"() -> Any;
    $fn: "test_the_transform_can_be_turned_off"() -> Any;
    $fn: "test_the_inverse_round_trips_when_nothing_was_compressed"() -> Any;
    $fn: "test_the_inverse_is_on_by_default"() -> Any;
    $fn: "test_turning_the_inverse_off_gives_the_frequency_reading_back"() -> Any;
    $fn: "test_the_wrapper_has_p_minus_one_filters"() -> Any;
    $fn: "test_the_filters_receive_gradient_through_the_whole_pipeline"() -> Any;
    $fn: "test_the_bank_is_not_registered_twice"() -> Any;
    $fn: "test_the_projection_generator_is_evaluated_once_per_forward"() -> Any;
    $fn: "test_no_dead_parameters_in_any_configuration"(Any kw) -> Any;
    $fn: "test_every_mixer_runs"(Any mixer) -> Any;
    $fn: "test_a_complex_input_is_refused"() -> Any;
    $fn: "test_an_odd_model_width_is_refused"() -> Any;
    $fn: "test_an_unknown_complex_mode_is_refused"() -> Any;
    $fn: "test_return_info_describes_the_frequency_layout"() -> Any;
    $fn: "test_report_shows_the_generated_projection_is_cheaper_than_dense"() -> Any;
    $fn: "test_stack_kwargs_reach_the_stack"() -> Any;
    $fn: "test_the_shift_stops_pooling_across_nyquist"() -> Any;
    $fn: "test_the_shift_is_undone_before_the_inverse"() -> Any;
    $fn: "test_the_defaults_make_the_output_a_resampled_signal"() -> Any;
    $fn: "test_the_sample_rate_factor_tracks_the_compression"() -> Any;
    $fn: "test_a_frequency_output_has_no_sample_rate_of_its_own"() -> Any;
    $fn: "test_pooling_bins_then_inverting_shortens_the_signal"() -> Any;
    $fn: "test_the_batched_layout_lets_the_filter_carry_phase"() -> Any;
    $fn: "test_the_concat_layout_falls_back_to_zero_phase"() -> Any;
    $fn: "test_asking_for_phase_under_concat_raises_rather_than_dropping_it"() -> Any;
    $fn: "test_a_phase_response_is_complex_and_unit_gain_at_init"() -> Any;
    $fn: "test_phase_rotates_without_changing_magnitude"() -> Any;
    $fn: "test_the_phase_start_is_not_a_dead_start"() -> Any;
    $fn: "test_a_phase_filter_refuses_a_real_stream"() -> Any;
    $fn: "test_a_symmetric_phase_is_antisymmetric"() -> Any;
    $fn: "test_the_pair_assembly_round_trips_exactly"() -> Any;
    $fn: "test_the_pair_assembly_finds_the_right_halves"() -> Any;
    $fn: "test_pair_mode_refuses_to_guess_the_batch"() -> Any;
    $fn: "test_the_batch_size_is_cleared_after_every_forward"() -> Any;
    $fn: "test_a_mismatched_pair_layout_is_rejected"() -> Any;
    $fn: "test_the_roundtrip_multiplies_in_time"() -> Any;
    $fn: "test_the_roundtrip_is_the_identity_at_init"() -> Any;
    $fn: "test_the_window_does_something_a_frequency_response_cannot"() -> Any;
    $fn: "test_the_roundtrip_trains_through_the_wrapper"() -> Any;
    $fn: "test_no_window_is_allocated_when_the_roundtrip_is_off"() -> Any;
    $fn: "test_an_unknown_mid_transform_is_rejected"() -> Any;
    $fn: "test_the_new_paths_have_no_dead_parameters"(Any kw) -> Any;
}
# Source utility file: modules/train/loss_pipeline/__init__.py
$module: "modules::train::loss_pipeline::__init__" {
    $const: Any $exports;
}
```

- **Utility Module [`modules/train/loss_pipeline/pipeline.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/train/loss_pipeline/pipeline.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `LossNode`, `_Edge`, `_NODE_RE`, `_EDGE_RE`, `_EDGE_TEXT_RE`, `_parse_label`, `_coerce`, `_parse_edge_label`, `LossPipeline`, `__init__`, `from_mermaid`, `_build_incoming`, `_find_terminals`, `_toposort`, `compute`, `_collect_total`, `to_mermaid`, `describe`, `__repr__`, `_reduce`, `_infer_device`, `__all__`
- **Utility Module [`modules/train/train_pipeline/__init__.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/train/train_pipeline/__init__.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `__all__`
- **Utility Module [`modules/train/train_pipeline/optimizer.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/train/train_pipeline/optimizer.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `register_optimizer`, `register_scheduler`, `available_optimizers`, `available_schedulers`, `make_optimizer`, `_sign_sgd_update`, `_lion_update`, `_lamb_update`, `_sophia_update`, `Muon`, `__init__`, `_orthogonalize`, `step`, `ScipyOptimizer`, `_gather_flat`, `_scatter_flat`, `_lambda_sched`, `_warmup_cosine`, `_build_param_groups`, `UnifiedOptimizer`, `build`, `zero_grad`, `scheduler_step`, `lrs`, `state_dict`, `load_state_dict`, `__repr__`, `_accepts_kwargs`, `__all__`
- **Utility Module [`modules/train/train_pipeline/trainer.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/train/train_pipeline/trainer.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `TrainState`, `UniversalTrainer`, `__init__`, `_resolve_algorithm`, `_emit`, `train_step`, `_closure_step`, `fit`, `evaluate`, `state_dict`, `load_state_dict`, `summary`, `pipeline_mermaid`, `__repr__`, `build_pipeline_mermaid`, `load_pretrained`, `__all__`
- **Utility Module [`modules/train/train_pipeline/utils.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/train/train_pipeline/utils.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `set_seed`, `EMA`, `__init__`, `update`, `copy_to`, `__call__`, `state_dict`, `load_state_dict`, `sigmoid_rampup`, `linear_rampup`, `discount_cumsum`, `generalized_advantage`, `EMABaseline`, `value`, `advantage`, `ReplayBuffer`, `__len__`, `_ensure`, `add`, `sample`, `EnvAdapter`, `reset`, `step`, `__getattr__`, `count_parameters`, `__all__`
- **Utility Module [`modules/utils/utils.py`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/utils/utils.py)** *(symbol map: `__init__`->`$init`, `forward`/`__call__`->`$fw`, `eval`->`$eval`, `__all__`->`$exports`)* — source items: `_PipelineDelegate`, `__init__`, `forward`, `_move_nested_estimators_to_device`, `__all__`, `ActFuncWrapper`, `ActFuncUtils`, `train`, `get_len`, `get_funcs`, `get_outputs`, `_broadcast_params`, `_smart_broadcast`, `_Linear`, `_linear`, `_LinearParametricActivation`, `_apply_linear`, `Forward_hook`, `__call__`, `Backward_hook`, `DLModule`, `__init_subclass__`, `device_param`, `dtype_param`, `_get_system_pipeline`, `to_advanced_pipeline`, `get_system_pipeline`, `detach_pipeline`, `attach_pipeline`, `get_class_type`, `get_manifest`, `fit`, `from_pretrained`, `save_pretrained`, `save_model`, `load_model`, `fine_tune`, `register_forward_hook`, `register_backward_hook`, `quantize`, `dequantize`, `_resolve_func`, `_resolve_funcs`, `_to_numpy`, `MLModule`, `to`, `_apply_to_nested`, `_apply`, `__setattr__`, `_remove_accelerate_hooks`, `__getstate__`, `predict`, `vmap_predict`, `_parallel_predict`, `_vmap_multi_target_predict`, `_vmap_compute_grads`, `prediction_loss`, `score`, `save`, `load`, `get_metadata_routing`, `get_params`, `set_params`, `_get_param_names`, `_validate_data`, `_register_fitted_state`, `get_extra_state`, `set_extra_state`, `_reset_params`, `MLRegressor`, `MLClassifier`, `predict_proba`, `predict_log_proba`, `decision_function`, `MLCluster`, `dist_calc`, `_create_metric`, `_string_metric`, `_callable_metric`, `fit_predict`, `fit_transform`, `transform`, `MLTransform`, `compute_total_grad_norm`

```vetra
$namespace: "std::dl::pipeline_utils::subsystems";
# Source utility file: modules/train/loss_pipeline/pipeline.py
$module: "modules::train::loss_pipeline::pipeline" {
    $cls: "LossNode" {
    }
    $cls: "_Edge" {
    }
    $const: Any _NODE_RE;
    $const: Any _EDGE_RE;
    $const: Any _EDGE_TEXT_RE;
    $fn: "_parse_label"(Any label) -> Any;
    $fn: "_coerce"(Any v) -> Any;
    $fn: "_parse_edge_label"(Any label) -> Any;
    $cls: "LossPipeline" {
        $mtd: $init(Any nodes, Any edges, Option[Any] source <- None) -> LossPipeline; $mtd: "from_mermaid"(Any text) -> Any; $mtd: "_build_incoming"() -> Any;
        $mtd: "_find_terminals"() -> Any; $mtd: "_toposort"() -> Any; $mtd: "compute"(Any ctx) -> Any;
        $mtd: "_collect_total"(Any values) -> Any; $mtd: "to_mermaid"() -> Any; $mtd: "describe"() -> Any;
        $mtd: "$repr"() -> Any;
    }
    $fn: "_reduce"(Any op, Any xs) -> Any;
    $fn: "_infer_device"(Any ctx) -> Any;
    $const: Any $exports;
}
# Source utility file: modules/train/train_pipeline/__init__.py
$module: "modules::train::train_pipeline::__init__" {
    $const: Any $exports;
}
# Source utility file: modules/train/train_pipeline/optimizer.py
$module: "modules::train::train_pipeline::optimizer" {
    $fn: "register_optimizer"(Any name, Option[Any] factory <- None) -> Any;
    $fn: "register_scheduler"(Any name, Option[Any] factory <- None) -> Any;
    $fn: "available_optimizers"() -> Any;
    $fn: "available_schedulers"() -> Any;
    $fn: "make_optimizer"(Any update_fn, Option[Any] init <- None, Option[Any] name <- None, **Any defaults) -> Any;
    $fn: "_sign_sgd_update"(Any p, Any g, Any state, Any group) -> Any;
    $fn: "_lion_update"(Any p, Any g, Any state, Any group) -> Any;
    $fn: "_lamb_update"(Any p, Any g, Any state, Any group) -> Any;
    $fn: "_sophia_update"(Any p, Any g, Any state, Any group) -> Any;
    $cls: "Muon": Optimizer {
        $mtd: $init(Any params, Option[Any] lr <- None, Option[Any] momentum <- None, Option[Any] nesterov <- None, Option[Any] ns_steps <- None, Option[Any] weight_decay <- None) -> Muon; $mtd: "_orthogonalize"(Any g, Any steps) -> Any; $mtd: "step"(Option[Any] closure <- None) -> Any;
    }
    $cls: "ScipyOptimizer": Optimizer {
        $mtd: $init(Any params, Option[Any] method <- None, Option[Any] maxiter <- None, Option[Any] bounds <- None, Option[Any] options <- None) -> ScipyOptimizer; $mtd: "_gather_flat"(Any attr) -> Any; $mtd: "_scatter_flat"(Any flat) -> Any;
        $mtd: "step"(Option[Any] closure <- None) -> Any;
    }
    $fn: "_lambda_sched"(Any opt, Any lr_lambda, **Any kw) -> Any;
    $fn: "_warmup_cosine"(Any opt, Option[Any] warmup_steps <- None, Option[Any] total_steps <- None, Option[Any] min_lr_ratio <- None) -> Any;
    $fn: "_build_param_groups"(Any model, Any default_args, Any group_specs, Option[Any] frozen <- None) -> Any;
    $cls: "UnifiedOptimizer" {
        $mtd: "build"(Any model, Any spec, Option[Any] frozen <- None) -> Any; $mtd: "zero_grad"(Option[Any] set_to_none <- None) -> Any; $mtd: "step"(Option[Any] closure <- None) -> Any;
        $mtd: "scheduler_step"(Any interval, Option[Any] metric <- None) -> Any; $mtd: "lrs"() -> Any; $mtd: "state_dict"() -> Any;
        $mtd: "load_state_dict"(Any sd) -> Any; $mtd: "$repr"() -> Any;
    }
    $fn: "_accepts_kwargs"(Any factory, Any args) -> Any;
    $const: Any $exports;
}
# Source utility file: modules/train/train_pipeline/trainer.py
$module: "modules::train::train_pipeline::trainer" {
    $cls: "TrainState" {
    }
    $cls: "UniversalTrainer" {
        $mtd: $init(Any model, Any algorithm, Option[Any] loss_pipeline <- None, Option[Any] constraints <- None, Option[Any] optimizer <- None, Option[Any] device <- None, Option[Any] grad_accum <- None, Option[Any] max_grad_norm <- None, Option[Any] mode <- None, Option[Any] callbacks <- None) -> UniversalTrainer; $mtd: "_resolve_algorithm"(Any algo) -> Any; $mtd: "_emit"(Any event, Option[Any] logs <- None) -> Any;
        $mtd: "train_step"(Any batch, Option[Any] accum_index <- None) -> Any; $mtd: "_closure_step"(Any batch) -> Any; $mtd: "fit"(Any data, Option[Any] epochs <- None, Option[Any] steps_per_epoch <- None, Option[Any] log_every <- None) -> Any;
        $mtd: "evaluate"(Any data, Option[Any] metric_fns <- None) -> Any; $mtd: "state_dict"() -> Any; $mtd: "load_state_dict"(Any sd) -> Any;
        $mtd: "summary"() -> Any; $mtd: "pipeline_mermaid"() -> Any; $mtd: "$repr"() -> Any;
    }
    $fn: "build_pipeline_mermaid"(Any trainer) -> Any;
    $fn: "load_pretrained"(Any model, Any checkpoint, Option[Any] key_map <- None, Option[Any] exclude <- None, Option[Any] strict <- None, Option[Any] device <- None) -> Any;
    $const: Any $exports;
}
# Source utility file: modules/train/train_pipeline/utils.py
$module: "modules::train::train_pipeline::utils" {
    $fn: "set_seed"(Any seed) -> Any;
    $cls: "EMA" {
        $mtd: $init(Any model, Option[Any] decay <- None) -> EMA; $mtd: "update"(Any model) -> Any; $mtd: "copy_to"(Any model) -> Any;
        $mtd: $fw(*Any a, **Any k) -> TorchTensor[Any]; $mtd: "state_dict"() -> Any; $mtd: "load_state_dict"(Any sd) -> Any;
    }
    $fn: "sigmoid_rampup"(Any step, Any length) -> Any;
    $fn: "linear_rampup"(Any step, Any length) -> Any;
    $fn: "discount_cumsum"(Any x, Any gamma) -> Any;
    $fn: "generalized_advantage"(Any rewards, Any values, Any dones, Option[Any] last_value <- None, Option[Any] gamma <- None, Option[Any] lam <- None) -> Any;
    $cls: "EMABaseline" {
        $mtd: $init(Option[Any] momentum <- None) -> EMABaseline; $mtd: "value"() -> Any; $mtd: "update"(Any reward) -> Any;
        $mtd: "advantage"(Any reward) -> Any;
    }
    $cls: "ReplayBuffer" {
        $mtd: $init(Any capacity, Option[Any] seed <- None) -> ReplayBuffer; $mtd: "$len"() -> Any; $mtd: "_ensure"(Any key, Any value) -> Any;
        $mtd: "add"(**Any transition) -> Any; $mtd: "sample"(Any n, Option[Any] device <- None) -> Any;
    }
    $cls: "EnvAdapter" {
        $mtd: $init(Any env) -> EnvAdapter; $mtd: "reset"() -> Any; $mtd: "step"(Any action) -> Any;
        $mtd: "$getattr"(Any name) -> Any;
    }
    $fn: "count_parameters"(Any model) -> Any;
    $const: Any $exports;
}
# Source utility file: modules/utils/utils.py
$module: "modules::utils::utils" {
    $cls: "_PipelineDelegate": nn.Module {
        $mtd: $init(Any delegate) -> _PipelineDelegate; $mtd: $fw(Any x) -> TorchTensor[Any];
    }
    $fn: "_move_nested_estimators_to_device"(Any module, Any device) -> Any;
    $const: Any $exports;
    $cls: "ActFuncWrapper": nn.Module {
        $mtd: $init(Any func, *Any args, **Any kwargs) -> ActFuncWrapper; $mtd: $fw(Any x, *Any call_args, **Any call_kwargs) -> TorchTensor[Any];
    }
    $cls: "ActFuncUtils": nn.Module {
        $mtd: $init(Any funcs, *Any args, **Any kwargs) -> ActFuncUtils; $mtd: "train"(Option[Any] mode <- None) -> Any; $mtd: "get_len"() -> Any;
        $mtd: "get_funcs"() -> Any; $mtd: "get_outputs"(Any x) -> Any;
    }
    $fn: "_broadcast_params"(Any param, Any x) -> Any;
    $fn: "_smart_broadcast"(Any param, Any x) -> Any;
    $cls: "_Linear": nn.Module {
        $mtd: $init(**Any kwargs) -> _Linear; $mtd: "_linear"(Any x) -> Any;
    }
    $cls: "_LinearParametricActivation": nn.Module {
        $mtd: $init(Any dims, **Any kwargs) -> _LinearParametricActivation; $mtd: "_apply_linear"(Any x) -> Any;
    }
    $cls: "Forward_hook" {
        $mtd: $init(Option[Any] name <- None) -> Forward_hook; $mtd: $fw(Any module, Any input, Any output) -> TorchTensor[Any];
    }
    $cls: "Backward_hook" {
        $mtd: $init(Option[Any] name <- None) -> Backward_hook; $mtd: $fw(Any module, Any grad_input, Any grad_output) -> TorchTensor[Any];
    }
    $cls: "DLModule": nn.Module {
        $mtd: "$init_subclass"(*Any args, **Any kwargs) -> Any; $mtd: $init(*Any args, **Any kwargs) -> DLModule; $mtd: "device_param"() -> Any;
        $mtd: "device_param"(Any value) -> Any; $mtd: "dtype_param"() -> Any; $mtd: "dtype_param"(Any value) -> Any;
        $mtd: $fw(*Any args, **Any kwargs) -> TorchTensor[Any]; $mtd: "_get_system_pipeline"() -> Any; $mtd: "to_advanced_pipeline"() -> Any;
        $mtd: "get_system_pipeline"() -> Any; $mtd: "detach_pipeline"() -> Any; $mtd: "attach_pipeline"() -> Any;
        $mtd: "get_class_type"() -> Any; $mtd: "get_manifest"() -> Any; $mtd: "fit"(Any data, Option[Any] epochs <- None, Option[Any] batch_size <- None, Option[Any] learning_rate <- None, Option[Any] loss <- None, Option[Any] optimizer <- None, Option[Any] lr_scheduler <- None, Option[Any] weight_decay <- None, Option[Any] warmup <- None, Option[Any] gradient_accumulation_steps <- None, Option[Any] mixed_precision <- None, Option[Any] use_accelerate <- None, Option[Any] show_progress_bar <- None, Option[Any] verbose <- None, Option[Any] save_dir <- None, Option[Any] save_type <- None, Option[Any] val_split <- None, Option[Any] on_train_start <- None, Option[Any] on_epoch_end <- None, Option[Any] on_train_end <- None, Option[Any] on_error <- None) -> Any;
        $mtd: "from_pretrained"(Any model_name, Option[Any] model_path <- None, Option[Any] device_map <- None, Option[Any] dtype <- None, Option[Any] quantization_config <- None, Option[Any] low_cpu_mem_usage <- None, Option[Any] trust_remote_code <- None, Option[Any] revision <- None, Option[Any] variant <- None, Option[Any] token <- None, Option[Any] cache_dir <- None, Option[Any] force_download <- None, Option[Any] output_hidden_states <- None, **Any kwargs) -> Any; $mtd: "save_pretrained"(Any save_dir, Option[Any] save_type <- None, Option[Any] safe_serialization <- None, Option[Any] is_main_process <- None, Option[Any] max_shard_size <- None, Option[Any] push_to_hub <- None, Option[Any] token <- None, Option[Any] state_dict <- None, Option[Any] save_config <- None) -> Any; $mtd: "save_model"(Any save_path, Option[Any] save_type <- None, *Any args, **Any kwargs) -> Any;
        $mtd: "load_model"(Any load_path, *Any args, **Any kwargs) -> Any; $mtd: "fine_tune"(Any data, Option[Any] fine_tune_type <- None, Option[Any] epochs <- None, Option[Any] batch_size <- None, Option[Any] learning_rate <- None, **Any kwargs) -> Any; $mtd: "register_forward_hook"(Any hook, Option[Any] prepend <- None, Option[Any] with_kwargs <- None, Option[Any] always_call <- None) -> Any;
        $mtd: "register_backward_hook"(Any hook) -> Any; $mtd: "quantize"(Option[Any] mode <- None) -> Any; $mtd: "dequantize"() -> Any;
        $mtd: "_resolve_func"(Any func, *Any args, **Any kwargs) -> Any; $mtd: "_resolve_funcs"(Any funcs, *Any args, **Any kwargs) -> Any;
    }
    $fn: "_to_numpy"(Any X) -> Any;
    $cls: "MLModule": DLModule {
        $mtd: "$init_subclass"(**Any kwargs) -> Any; $mtd: $init(*Any args, **Any kwargs) -> MLModule; $mtd: "to"(*Any args, **Any kwargs) -> Any;
        $mtd: "_apply_to_nested"(Any obj, Any fn) -> Any; $mtd: "_apply"(Any fn, Option[Any] recurse <- None) -> Any; $mtd: "$setattr"(Any name, Any value) -> Any;
        $mtd: "_remove_accelerate_hooks"(Any module) -> Any; $mtd: "$getstate"() -> Any; $mtd: "fit"(Any data_or_X, Option[Any] y <- None, **Any kwargs) -> Any;
        $mtd: "predict"(Any X) -> Any; $mtd: "vmap_predict"(Any X) -> Any; $mtd: "_parallel_predict"(Any X_list, Option[Any] n_jobs <- None) -> Any;
        $mtd: "_vmap_multi_target_predict"(Any X, Any models) -> Any; $mtd: "_vmap_compute_grads"(Any loss_fn, Any params, Any X, Any y) -> Any; $mtd: "prediction_loss"(Any X, Option[Any] y <- None, Option[Any] criterion <- None, **Any kwargs) -> Any;
        $mtd: "score"(Any X, Any y, Option[Any] sample_weight <- None) -> Any; $mtd: "save_pretrained"(Any save_directory, Option[Any] save_type <- None, Option[Any] push_to_hub <- None, **Any kwargs) -> Any; $mtd: "from_pretrained"(Any pretrained_model_name_or_path, *Any args, **Any kwargs) -> Any;
        $mtd: "save_model"(Any save_path, Option[Any] save_type <- None, *Any args, **Any kwargs) -> Any; $mtd: "load_model"(Any load_path, *Any args, **Any kwargs) -> Any; $mtd: "save"(Any path) -> Any;
        $mtd: "load"(Any path) -> Any; $mtd: "get_metadata_routing"() -> Any; $mtd: "get_params"(Option[Any] deep <- None) -> Any;
        $mtd: "set_params"(**Any params) -> Any; $mtd: "_get_param_names"() -> Any; $mtd: "_validate_data"(Any X, Option[Any] y <- None) -> Any;
        $mtd: "_register_fitted_state"() -> Any; $mtd: "get_extra_state"() -> Any; $mtd: "set_extra_state"(Any state) -> Any;
        $mtd: "_reset_params"(Option[Any] force <- None) -> Any; $mtd: $fw(Any X, **Any kwargs) -> TorchTensor[Any];
    }
    $cls: "MLRegressor": MLModule {
        $mtd: $init(*Any args, **Any kwargs) -> MLRegressor; $mtd: "score"(Any X, Any y, Option[Any] sample_weight <- None) -> Any; $mtd: "predict"(Any X) -> Any;
        $mtd: "fit"(Any data_or_X, Option[Any] y <- None, **Any kwargs) -> Any;
    }
    $cls: "MLClassifier": MLModule {
        $mtd: $init(*Any args, **Any kwargs) -> MLClassifier; $mtd: "score"(Any X, Any y, Option[Any] sample_weight <- None) -> Any; $mtd: "fit"(Any data_or_X, Option[Any] y <- None, **Any kwargs) -> Any;
        $mtd: "predict"(Any X) -> Any; $mtd: "predict_proba"(Any X) -> Any; $mtd: "predict_log_proba"(Any X) -> Any;
        $mtd: "decision_function"(Any X) -> Any;
    }
    $cls: "MLCluster": MLModule {
        $mtd: $init(*Any args, **Any kwargs) -> MLCluster; $mtd: "dist_calc"(Any metric_type, Any xi, Any xj, **Any kwargs) -> Any; $mtd: "_create_metric"(Any metric, Option[Any] metric_params <- None) -> Any;
        $mtd: "_string_metric"(Any xi, Any xj) -> Any; $mtd: "_callable_metric"(Any xi, Any xj) -> Any; $mtd: "fit"(Any data_or_X, **Any kwargs) -> Any;
        $mtd: "predict"(Any X) -> Any; $mtd: "fit_predict"(Any X, **Any kwargs) -> Any; $mtd: "fit_transform"(Any X, **Any kwargs) -> Any;
        $mtd: "transform"(Any X, **Any kwargs) -> Any; $mtd: $fw(Any X, **Any kwargs) -> TorchTensor[Any]; $mtd: "score"(Any X, Option[Any] y <- None, Option[Any] sample_weight <- None) -> Any;
    }
    $cls: "MLTransform": MLModule {
        $mtd: $init(*Any args, **Any kwargs) -> MLTransform; $mtd: "fit"(Any data_or_X, Option[Any] y <- None, **Any kwargs) -> Any;
    }
    $fn: "compute_total_grad_norm"(Any model, Option[Any] norm_type <- None) -> Any;
}
```

## 9.3 `$std::dl::pipeline_utils::vpu_rust` Engines (7 Rust Utility Modules)

- **Rust Utility Module [`vpu/models/rust/src/pipeline.rs`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/vpu/models/rust/src/pipeline.rs)**: `PipelineStage`, `DataflowChannel`, `PipelineGraph`, `new`, `SwitchingRule`, `PipelineRegistry`, `bind_io`, `unbind_io`, `set_gate`, `is_gate_open`, `register_async_handler`, `set_routing`, `arm_rules`, `set_reconfig`, `set_adaptation_policy`, `define_pipeline`, `load_pipeline`, `switch_pipeline`, `add_switching_rule`, `check_and_fire_rules`
- **Rust Utility Module [`vpu/models/rust/src/opcodes_execute/class_pipeline.rs`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/vpu/models/rust/src/opcodes_execute/class_pipeline.rs)**: `F_T_BIT`, `execute`
- **Rust Utility Module [`vpu/models/rust/src/utils/pipeline_rt.rs`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/vpu/models/rust/src/utils/pipeline_rt.rs)**: `Stage`, `Edge`, `PipelineRuntime`, `new`, `alloc`, `stage_mut`, `new_stage`, `stage_count`, `run_all`, `fire`, `set_enabled`, `set_width`, `set_priority`, `set_rate`, `set_batch`, `remove_stage`, `drain_stage`, `add_edge`, `rewire`, `stage_stat`, `pipe_metrics`, `set_profiling`, `set_tracing`, `inject`, `set_retry`, `set_circuit`, `checkpoint`, `restore`, `set_schema`, `set_version`, `version`, `check_graph`, `compat`, `version_diff`, `lint_pipeline`, `schema_evolve`, `migrate_check`, `contract_check`, `abi_check`, `golden_test`, `conformance_check`, `dead_letter`, `add_subpipe`, `export_json`, `ab_switch`, `fuse_stages`, `split_stage`, `replace_stage`, `tap_stage`, `untap_stage`, `watch_stage`, `deprecate_pipeline`, `default`
- **Rust Utility Module [`vpu/data/rust/src/pipeline.rs`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/vpu/data/rust/src/pipeline.rs)**: `StageKind`, `as_str`, `from_class`, `DataStage`, `PipelineRegistry`, `new`, `push_stage`, `len`, `is_empty`, `ordered`, `clear`
- **Rust Utility Module [`vpu/inference/rust/src/pipeline.rs`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/vpu/inference/rust/src/pipeline.rs)**: `StageKind`, `as_str`, `from_class`, `DataStage`, `PipelineRegistry`, `new`, `push_stage`, `len`, `is_empty`, `ordered`, `clear`
- **Rust Utility Module [`vpu/os/rust/src/pipeline.rs`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/vpu/os/rust/src/pipeline.rs)**: `StageKind`, `as_str`, `from_class`, `DataStage`, `PipelineRegistry`, `new`, `push_stage`, `len`, `is_empty`, `ordered`, `clear`
- **Rust Utility Module [`vpu/train/rust/src/pipeline.rs`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/vpu/train/rust/src/pipeline.rs)**: `StageKind`, `as_str`, `from_class`, `DataStage`, `PipelineRegistry`, `new`, `push_stage`, `len`, `is_empty`, `ordered`, `clear`

```vetra
$namespace: "std::dl::pipeline_utils::vpu_rust";
# Source Rust file: vpu/models/rust/src/pipeline.rs
$module: "vpu::models::rust::src::pipeline" {
    $fn: "PipelineStage"() -> Any;
    $fn: "DataflowChannel"() -> Any;
    $fn: "PipelineGraph"() -> Any;
    $fn: "new"() -> Any;
    $fn: "SwitchingRule"() -> Any;
    $fn: "PipelineRegistry"() -> Any;
    $fn: "bind_io"() -> Any;
    $fn: "unbind_io"() -> Any;
    $fn: "set_gate"() -> Any;
    $fn: "is_gate_open"() -> Any;
    $fn: "register_async_handler"() -> Any;
    $fn: "set_routing"() -> Any;
    $fn: "arm_rules"() -> Any;
    $fn: "set_reconfig"() -> Any;
    $fn: "set_adaptation_policy"() -> Any;
    $fn: "define_pipeline"() -> Any;
    $fn: "load_pipeline"() -> Any;
    $fn: "switch_pipeline"() -> Any;
    $fn: "add_switching_rule"() -> Any;
    $fn: "check_and_fire_rules"() -> Any;
}
# Source Rust file: vpu/models/rust/src/opcodes_execute/class_pipeline.rs
$module: "vpu::models::rust::src::opcodes_execute::class_pipeline" {
    $fn: "F_T_BIT"() -> Any;
    $fn: "execute"() -> Any;
}
# Source Rust file: vpu/models/rust/src/utils/pipeline_rt.rs
$module: "vpu::models::rust::src::utils::pipeline_rt" {
    $fn: "Stage"() -> Any;
    $fn: "Edge"() -> Any;
    $fn: "PipelineRuntime"() -> Any;
    $fn: "new"() -> Any;
    $fn: "alloc"() -> Any;
    $fn: "stage_mut"() -> Any;
    $fn: "new_stage"() -> Any;
    $fn: "stage_count"() -> Any;
    $fn: "run_all"() -> Any;
    $fn: "fire"() -> Any;
    $fn: "set_enabled"() -> Any;
    $fn: "set_width"() -> Any;
    $fn: "set_priority"() -> Any;
    $fn: "set_rate"() -> Any;
    $fn: "set_batch"() -> Any;
    $fn: "remove_stage"() -> Any;
    $fn: "drain_stage"() -> Any;
    $fn: "add_edge"() -> Any;
    $fn: "rewire"() -> Any;
    $fn: "stage_stat"() -> Any;
    $fn: "pipe_metrics"() -> Any;
    $fn: "set_profiling"() -> Any;
    $fn: "set_tracing"() -> Any;
    $fn: "inject"() -> Any;
    $fn: "set_retry"() -> Any;
    $fn: "set_circuit"() -> Any;
    $fn: "checkpoint"() -> Any;
    $fn: "restore"() -> Any;
    $fn: "set_schema"() -> Any;
    $fn: "set_version"() -> Any;
    $fn: "version"() -> Any;
    $fn: "check_graph"() -> Any;
    $fn: "compat"() -> Any;
    $fn: "version_diff"() -> Any;
    $fn: "lint_pipeline"() -> Any;
    $fn: "schema_evolve"() -> Any;
    $fn: "migrate_check"() -> Any;
    $fn: "contract_check"() -> Any;
    $fn: "abi_check"() -> Any;
    $fn: "golden_test"() -> Any;
    $fn: "conformance_check"() -> Any;
    $fn: "dead_letter"() -> Any;
    $fn: "add_subpipe"() -> Any;
    $fn: "export_json"() -> Any;
    $fn: "ab_switch"() -> Any;
    $fn: "fuse_stages"() -> Any;
    $fn: "split_stage"() -> Any;
    $fn: "replace_stage"() -> Any;
    $fn: "tap_stage"() -> Any;
    $fn: "untap_stage"() -> Any;
    $fn: "watch_stage"() -> Any;
    $fn: "deprecate_pipeline"() -> Any;
    $fn: "default"() -> Any;
}
# Source Rust file: vpu/data/rust/src/pipeline.rs
$module: "vpu::data::rust::src::pipeline" {
    $fn: "StageKind"() -> Any;
    $fn: "as_str"() -> Any;
    $fn: "from_class"() -> Any;
    $fn: "DataStage"() -> Any;
    $fn: "PipelineRegistry"() -> Any;
    $fn: "new"() -> Any;
    $fn: "push_stage"() -> Any;
    $fn: "len"() -> Any;
    $fn: "is_empty"() -> Any;
    $fn: "ordered"() -> Any;
    $fn: "clear"() -> Any;
}
# Source Rust file: vpu/inference/rust/src/pipeline.rs
$module: "vpu::inference::rust::src::pipeline" {
    $fn: "StageKind"() -> Any;
    $fn: "as_str"() -> Any;
    $fn: "from_class"() -> Any;
    $fn: "DataStage"() -> Any;
    $fn: "PipelineRegistry"() -> Any;
    $fn: "new"() -> Any;
    $fn: "push_stage"() -> Any;
    $fn: "len"() -> Any;
    $fn: "is_empty"() -> Any;
    $fn: "ordered"() -> Any;
    $fn: "clear"() -> Any;
}
# Source Rust file: vpu/os/rust/src/pipeline.rs
$module: "vpu::os::rust::src::pipeline" {
    $fn: "StageKind"() -> Any;
    $fn: "as_str"() -> Any;
    $fn: "from_class"() -> Any;
    $fn: "DataStage"() -> Any;
    $fn: "PipelineRegistry"() -> Any;
    $fn: "new"() -> Any;
    $fn: "push_stage"() -> Any;
    $fn: "len"() -> Any;
    $fn: "is_empty"() -> Any;
    $fn: "ordered"() -> Any;
    $fn: "clear"() -> Any;
}
# Source Rust file: vpu/train/rust/src/pipeline.rs
$module: "vpu::train::rust::src::pipeline" {
    $fn: "StageKind"() -> Any;
    $fn: "as_str"() -> Any;
    $fn: "from_class"() -> Any;
    $fn: "DataStage"() -> Any;
    $fn: "PipelineRegistry"() -> Any;
    $fn: "new"() -> Any;
    $fn: "push_stage"() -> Any;
    $fn: "len"() -> Any;
    $fn: "is_empty"() -> Any;
    $fn: "ordered"() -> Any;
    $fn: "clear"() -> Any;
}
```

## 9.4 `$std::dl::pipeline_utils::assets` — Docs, Schemas & YAML/JSON Registries

- **Assets**: [`pipeline/models/README.md`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/README.md), [`pipeline/models/moe/schema/examples/example_moe.yaml`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/pipeline/models/moe/schema/examples/example_moe.yaml), [`config/data/pipeline_registry.json`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/config/data/pipeline_registry.json), [`config/machine_learning/preprocessing/pipeline/pipeline.json`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/config/machine_learning/preprocessing/pipeline/pipeline.json), [`modules/data/streaming/pipeline/__registry__.yaml`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/streaming/pipeline/__registry__.yaml), [`modules/data/streaming/pipeline/pipeline.schema.json`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/streaming/pipeline/pipeline.schema.json), [`modules/data/streaming/pipeline/steps.json`](file:///root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/data/streaming/pipeline/steps.json)

> AST Summary (`$std::dl::pipeline_utils`): Core `pipeline/` (89 files: 65 cls, 404 fn, 313 mtd) + Subsystems (60 files: 125 cls, 305 fn, 530 mtd) + 7 Rust files = **190 classes**, **709 functions**, **843 methods** coded in Vetra.

---

# 10. AUTHORITATIVE `$export` BLOCK, WORKED EXAMPLES & `$test:` / `$bench:` SUITES

## 10.1 Authoritative Package `$export` (`$std::dl::pipeline_utils`)

```vetra
$export: {
    $enums: { DlPipelineError },
    $structs: {
        MermaidNode, MermaidParseResult, Flag, PipelineOwnership, GroupSpec,
        $state_npl_declared, $state_npl_topo_verified, $state_npl_running,
        $state_npl_mutating, $state_npl_paused, $state_npl_fault,
        $state_pip_unbuilt, $state_pip_topo_built, $state_pip_generated, $state_pip_checked,
        $state_pip_armed, $state_pip_running, $state_pip_migrating, $state_pip_fault
    },
    $classes: {
        SentinelPipelineContainerBridge, AdvancedPipeline, SigGenPipeline,
        FlagRegistry, NexusVPUHost
    },
    $stmacs: {
        VetraNativePipelineContainerStateMachine, SentinelPipelineUtilsHostStateMachine
    },
    $functions: {
        build_native_moe_parampipeline, mutate_and_run_native_pipeline,
        parse_mermaid, encode_nexus_link, nexus_link_pipeline, nexus_link_siggen,
        module_ctl_key, can_access, execute_five_plane_pipeline_ppl
    }
};
```

## 10.2 End-to-End Worked Vetra Example (Native `$pl`/`$ppl` + `$std::dl::pipeline_utils` Bridge)

```vetra
at $env:$path::$default <- "std.dl" get .
at $env:$path::$default <- "std.dl.pipeline_utils" get .

$fn: "lift_sentinel_mermaid_and_run_native_and_nexus"(
    $mut AdvancedPipeline adv,
    $mut SigGenPipeline sig,
    $mut NexusVPUHost host_a,
    $mut NexusVPUHost host_b,
    &TorchTensor[float32] x
) -> Result[TorchTensor[float32], DlPipelineError] {
    # 1. Extrapolate utility AdvancedPipeline into native Vetra differentiable $ppl container
    $var: $ppl[float32] native_ppl <- SentinelPipelineContainerBridge::lift_to_ppl(&adv, "1f1b")?;

    # 2. Or execute directly through Sentinel Nexus VPU utility host + SigGen + atomic migration
    $var: uint16 adv_id <- host_a.register_pipeline(&$mut adv)?;
    $var: uint16 sig_id <- host_a.register_pipeline(&$mut sig)?;
    host_a.bind(adv_id, sig_id)?;
    $var: TorchTensor[float32] out <- adv.$fw(x, None, None, None);
    host_a.migrate_pipeline(&$mut adv, &$mut host_b)?;
    $ret Ok(out);
}

$test: "nexus_link_word_bit_roundtrip" {
    $var: uint64 w <- encode_nexus_link(0x1234u, 0x89ABCDEFu);
    assert_eq(nexus_link_pipeline(w), 0x1234u);
    assert_eq(nexus_link_siggen(w), 0x89ABCDEFu);
}

$test: "cross_plane_permission_union_rule" {
    assert_true(can_access(GRP_OS, GRP_NEUTRAL));
    assert_true(can_access(GRP_DATA, GRP_INFERENCE));
    assert_false(can_access(GRP_MODEL, GRP_TRAIN));
}

$bench: "mermaid_flag_decode_64_words" {
    $var: FlagRegistry reg <- FlagRegistry::default();
    $var: [uint64; 64] bus <- [0u64; 64];
    $var: $dict[uint32, uint64] decoded <- reg.decode(&bus);
    assert_eq(decoded.len(), 0u);
}
```
