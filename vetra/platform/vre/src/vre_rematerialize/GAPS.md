# vre_rematerialize: open points against docs/platform/seal/7, 8 and docs/platform/vre/2, 6

| Doc | State |
| :--- | :--- |
| seal 7 (transaction) | state machine driven by stage results done; journal append and recovery are in `seal_rematerialize` (model); staging area, locks, rename, fsync, worker, cache blocked (OS) |
| seal 8 (hardening) | hooks for crash regions, degraded staging and isolation level done; key stores, ptrace and core dump controls blocked |
| vre 2 section 3.4 (sealing options) | not built: options are not in the flag table |
| vre 6 (policy, agent off in server profile) | admission rule done as inputs |
| materializer component (lowering, assembler, linker inside the worker) | blocked: needs the VDK back ends |
| `seal_verify_public` V10 and V14 recomputation | follow seal GAPS (V14 and V15 blocked on VBF and the agent) |

Rigorous tests needed later: every abort edge, journal hash chain with the runtime inputs, a real container through `vre_remat_verify` (the seal worked example), the runtime packing against the manifest field.

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
