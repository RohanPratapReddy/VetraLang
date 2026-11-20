# UNIFIED COMPUTE AND MEMORY: GAPS AND PENDING ITEMS

- **NOTE**: Part six of six. Gap list for the set [`30-...`](30-unified-compute-and-memory-backend-targets.md) to [`34-...`](34-unified-compute-and-memory-worked-example.md). Status: DESIGN; nothing is built. Items marked **PENDING** need owner confirmation.

| Id | Gap | Direction | Status |
| :-: | :--- | :--- | :--- |
| UC-01 | numeric `BackendTargetId` values (`0x0100`...) | confirm ranges | PENDING |
| UC-02 | error band `E9900..E9979` (`UnifiedComputeError`) in the reserved block `E9900..E9999` | add to error registry band table on confirmation | PENDING |
| UC-03 | packet opcodes `0x01..0x0D`, header layout, magic `0x5643` | freeze with the first implementation | PENDING |
| UC-04 | `@place` hint and `$determinism(...)` scope syntax | convention decision; no new syntax is introduced by this set | PENDING |
| UC-05 | scaffolding: rename or re-export of `x86_64/src`, `aarch64/src`, `gpu_ptx_spirv`, `gpu_amdgcn`, `tpu_soc`, `neuron` under `platform/vdk/backends/<target>` facades | owner | PENDING |
| UC-06 | ANE and AMX are proprietary or undocumented; encodings come only through system libraries or reverse-engineered tables; legal status and a stable emitter spec | research | open |
| UC-07 | TPU and Neuron: compile service is vendor tooling (XLA-class, Neuron compiler); the pure-Vetra emitter scope vs wrapping vendor compilers | owner | open |
| UC-08 | NVIDIA SASS ahead-of-time emission requires undocumented ISA tables per `sm_*`; PTX is the supported default | scope | open |
| UC-09 | kernel preemption: most GPUs cannot preempt, so the 50 ms slice rule needs a per-device measured limit | measure | open |
| UC-10 | bit-exact cross-device `exact` mode: needs certified kernels for matmul and reductions | numerics contract with the tensor engine | open |
| UC-11 | mapping of the 16 KiB page (Apple) to the `$vmem` tile size and compression frame size | memory doc owner | open |
| UC-12 | iOS: no JIT; ahead-of-time lowering at install and App Store constraints on device code signing vs the sealing scheme | owner | open |
| UC-13 | unified-memory `$tier1_vram` alias and the `__vmem_tiers__` string syntax (`t1_vram_paged`) for per-device tiers | convention follow-up | open |
| UC-14 | Windows aarch64 and OpenBSD W^X JIT paths | design detail | open |
| UC-15 | interaction with the swarm/dcompute engine: remote devices as device-set rows (network `COPY`) | swarm owner | open |
| UC-16 | CRC and TMR cost on the packet path against the `< 50 ns` top-half budget (header CRC may move to the bottom half) | measure | open |
| UC-17 | profile cache format and invalidation across VBF revisions | design detail | open |

---

# Cross-Links

[`30-unified-compute-and-memory-backend-targets.md`](30-unified-compute-and-memory-backend-targets.md) · [`33-unified-compute-and-memory-command-routing.md`](33-unified-compute-and-memory-command-routing.md)
