# VBF CROSS-PLATFORM RECOMPILATION PROCEDURE (VRE)

- **NOTE**: This file defines the procedure the **VRE** follows to turn a sealed binary that carries a VBF portable payload into a native binary for the local operating system and CPU: decrypt, verify, VBF verify, lower, assemble, link, verify against the manifest, atomically install. It states the inputs, each step's checks and failure handling, the caching rule and what the VRE must contain to perform it. The transaction mechanics (journal, commit, cache layout) belong to the seal set; this file defines only what VBF contributes. Status: **DESIGN**.
- **NOTE (seal set)**: the seal set describes the same sequence as the "rematerialization transaction" executed by the protected seal agent; those files are [`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md) and [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md). Steps 1 and 2 are the seal's; steps 3 to 8 are VBF's; step 9 is shared.

## Table of Contents

1. [Trigger and Inputs](#1-trigger-and-inputs)
2. [What the VRE Must Contain](#2-what-the-vre-must-contain)
3. [The Procedure](#3-the-procedure)
4. [Policy Decisions Before Lowering](#4-policy-decisions-before-lowering)
5. [Failure Handling](#5-failure-handling)
6. [Manifest Verification and Provenance Record](#6-manifest-verification-and-provenance-record)
7. [Atomic Install and Caching](#7-atomic-install-and-caching)
8. [Concurrency and Resources](#8-concurrency-and-resources)
9. [Worked Walk-Through](#9-worked-walk-through)
10. [Unified 64-Bit Framing, UVCF, and `adv-math-calc` in VRE (Additive)](#10-unified-64-bit-framing-uvcf-and-adv-math-calc-in-vre-additive)
11. [Cross-Links](#11-cross-links)

---

# 1. Trigger and Inputs

| Trigger | Condition |
| :--- | :--- |
| run of a sealed binary on a target for which the container has no machine slice | rematerialize, then run the result |
| explicit install of a portable payload | `vre rematerialize` (proposal, [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)) |
| a machine slice exists but policy prefers local lowering (optimized for the local CPU baseline) | optional |

| Input | Source |
| :--- | :--- |
| sealed container | the file moved between machines |
| manifest | verified by the seal (signature, algorithms, targets, payload facts, `vbf_*` fields of [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 4.1) |
| content key | unwrapped by the seal agent for a recipient key the local installation holds |
| local target description | triple, CPU baseline, OS, installed library set |
| policy | trust store, rematerialization toggle, allowed target classes, resource limits |

# 2. What the VRE Must Contain

The VRE is defined as the VVM plus libraries and configuration, and **no compiler** ([`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) Section 3; VRE `compile .vtra source: no`). Rematerialization requires a **lowering subset** of the VDK back ends. It does not compile source: it reads VBF, not `.vtra`.

| Component | Needed | Source |
| :--- | :-: | :--- |
| VBF reader and verifier, including the **VLZ decoder** (section compression method 2, [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 9) and the `IMPI` resolver (import entries to imported entities by `core_hash`, in the module store) | yes | this set |
| VIR to LIR construction, instruction selection, register allocation, emission for the **local** target | yes | compilation engine phases 9 and 10 |
| object assembler | yes | same |
| linker (`vlink`) and the local standard library objects or `.vlib` files | yes | compilation engine Section 9.4, [`../vre/4-standard-library-as-shipped.md`](../vre/4-standard-library-as-shipped.md) |
| front end, borrow checker, macro expander | no | |
| optimizer (target-independent) | optional | cleanup only |
| other targets' back ends | no (cross-lowering is a VDK feature) | |
| seal agent integration | yes | seal set |

This is a **conflict** with the VRE document set's statement that the VRE contains no compiler; it is resolved by naming the subset a VRE component (`lowering`) and listing it in the installed layout. **PENDING CONVENTION (R8-VBF-24)**: the VRE layout and slim profiles must add the `lowering` component ([`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md), [`../vre/8-slim-profiles-containers-and-embedding.md`](../vre/8-slim-profiles-containers-and-embedding.md)); a slim runtime without it can run only slices and `.vmar` images.

# 3. The Procedure

| Step | Action | Success | Failure |
| :-: | :--- | :--- | :--- |
| 1 | **seal verification**: verify the manifest signature against the trust store; check policy (toggles, target class, `release_counter`) | trusted manifest | reject; nothing decrypted |
| 2 | **decrypt**: unwrap the content key, decrypt the portable payload into protected memory (AEAD authenticates) | plaintext VBF bytes in the protected region | reject; erase buffers |
| 3 | **container verification** (VBF check 1): magic, `major` 2, the 96-byte header, features, the variable section table (`96 + table_length + sum(stored) == file_size`), **VLZ decode** of every compressed section under the ratio cap, leaf hashes of the raw payloads, `core_hash` (which includes the import closure through `IMPI`), `full_hash`; compare with the manifest values | three-way agreement ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 4.2) | reject with `ERR_INTERP_BYTECODE_VERIFY` (`container`) |
| 4 | **policy against module facts**: `required_features` supported by the local lowering (including `GRAPH`, `VLZ` and `UID64`); `META.ptr_width` and the endian bits of `META.pof` compatible with the target; `TREQ` requirements satisfied; the module's `profile` allowed; limits | accept | refuse with `ERR_COMP_UNSUPPORTED_TARGET` before parsing bodies |
| 5 | **VBF verify** (safe level, checks 2 to 16): structure, `ident` (the import identity table and the uid numbering, check 4; the part that needs the imported modules, `V4.05`, runs here against the local module store), types, constants, declarations (`ENTY`, `EXPT`, `GRPH`), targets, operations, control flow, SSA, typing, effects, exceptions, natives, limits | verified module | reject with `ERR_INTERP_BYTECODE_VERIFY` and the payload of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 6 |
| 6 | **lower**: VBF to VIR, variant selection, layout folding, LIR, machine IR, object bytes ([`14-lowering-to-backends.md`](14-lowering-to-backends.md)) | object files for the module | `ERR_COMP_UNSUPPORTED_TARGET`, `ERR_COMP_IR_VERIFY_FAILED` (an ICE: reproducer written into a protected location, never the plaintext module) |
| 7 | **assemble and link**: resolve imports against the local libraries by the `core_hash` identity of each `IMPI` entry (a missing or different module is `ERR_COMP_LINK_UNDEFINED_SYMBOL`; there is no separate `PINNED` flag); link into the executable or shared object for the OS container; apply OS-required signing (Mach-O) | executable in a staging directory | `ERR_COMP_LINK_UNDEFINED_SYMBOL`, `ERR_COMP_LINK_DUPLICATE_SYMBOL`, `ERR_COMP_RELOC_OVERFLOW` |
| 8 | **verify against the manifest**: exports of the result equal the manifest's promised interface (`vbf_interface_hash`); the result's provenance record names the `core_hash` and the lowering configuration | match | reject; discard staging |
| 9 | **atomic install**: write the executable and provenance record to staging, then rename into place in one step; update the cache index | installed | roll back; previous state untouched |
| 10 | **erase**: clear the plaintext VBF and intermediate objects from protected memory; keep only the installed result and the cache entry (no plaintext VBF is stored unless the policy explicitly asks) | | |

Steps 3 to 8 run **asynchronously** per module and per function where the lowering allows (the compilation engine's non-blocking contract); the only synchronous gate is the final atomic rename of step 9.

# 4. Policy Decisions Before Lowering

| Decision | Rule |
| :--- | :--- |
| allow rematerialization at all | seal toggle `cross` (the cross-platform toggle of the seal set); off means refuse |
| specialized modules (`SPEC`) | allowed only when the local target satisfies the assumption; a policy may refuse all specialized modules for cross-class use |
| CPU baseline | the baseline recorded in the installation (for example `x86-64-v3`), never a live probe unless allowed; lowering for a higher baseline than the machine's is refused |
| debug sections | stripped before lowering unless the policy requests debug output |
| profile (`$dev`, `$release`) | a `$dev` module (trapping arithmetic) may be refused for production policy |
| capability classes of native imports | checked against the session policy before lowering (`native` check) |
| resource limits | file size, section sizes, instruction counts, wall-clock budget, memory budget per rematerialization |

# 5. Failure Handling

The seal transaction reports **one** outer error to its caller: any failure of steps 3 to 8 is wrapped as `ERR_SEAL_REBUILD_FAILED` with the inner error below as its cause ([`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section on `SealError`). The inner entries are:

| Failure | Registry entry | User-visible class | State left behind |
| :--- | :--- | :--- | :--- |
| manifest or signature invalid | seal set entries | exit `8`-class signature failure | none |
| decryption failed (AEAD tag) | seal set entries | integrity failure | none |
| hash mismatch (header, manifest, recomputation) | `ERR_INTERP_BYTECODE_VERIFY` (`container`) | verify failure | none |
| unsupported version, feature, target class | `ERR_COMP_UNSUPPORTED_TARGET` | refusal with the missing capability named | none |
| verifier rejection | `ERR_INTERP_BYTECODE_VERIFY` | verify failure with rule id | none |
| lowering ICE | `ERR_COMP_IR_VERIFY_FAILED` / `ERR_COMP_ICE` (`E9222`) | internal error; reproducer bundle to protected storage | staging discarded |
| link failure | `ERR_COMP_LINK_*` | link failure with symbol | staging discarded |
| out of memory or time budget | `ERR_INTERP_MEMORY_LIMIT`, `ERR_INTERP_TIMEOUT` | resource failure | staging discarded |
| manifest interface mismatch | seal set entry | integrity failure | staging discarded |
| interruption (signal, power loss) | none | resumable or restartable | staging only; the journal of the seal transaction lets the next run clean up |

Every failure **fails closed**: nothing is installed, nothing is executed, plaintext buffers are erased, and the previously installed version (if any) stays intact. The error message names the step and the rule id; it never prints plaintext module content.

# 6. Manifest Verification and Provenance Record

The lowered binary cannot equal the vendor's machine slice (a different target), so verification against the manifest checks what **can** be compared:

| Check | Compared |
| :--- | :--- |
| identity | the VBF `core_hash` the result was lowered from equals `vbf_core_hash` of the signed manifest |
| interface | the exported uids of the result and the structural types of those entities hash to `vbf_interface_hash` (uid-ordered; **no names are compared**: the module holds none) |
| target | the result's triple is the local target |
| completeness | every export of the VBF module is present; no extra exported symbol |

The **provenance record** stored with the installed result (a small sidecar or a custom section of the executable) contains: `core_hash`, `full_hash` (if present), VBF major and minor, target triple and CPU baseline, lowering build id, pass bit vector, linked library identities (the `core_hash` of each `IMPI` entry and its library version from `META`; a module has no name), manifest identity (signature key id, release counter). It contains no timestamp and no path (determinism). With it, a later rematerialization with the same configuration can be recognized as a cache hit, and the result can be re-verified by rebuilding (`vbf lower --verify-reproducible`, [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)).

# 7. Atomic Install and Caching

| Item | Rule |
| :--- | :--- |
| cache key | the seal transaction's key `(VBF hash, target triple, cpu_features, toolchain build id, policy digest)` ([`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md) Section 9), where the VBF hash is the module's **`core_hash`**; the VBF set additionally requires the pass bit vector and the library set identity to be part of the toolchain build id or the policy digest |
| lookup | a hit skips steps 5 to 7 after steps 1 to 4 (the seal and hash checks still run, because the cache is not a trust anchor) |
| content | the installed executable and provenance record only; no plaintext VBF |
| install | stage in a directory on the same file system, then one rename; the previous version is retained until the new one is verified runnable (rollback, [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 7) |
| invalidation | a new lowering build id, a changed library set, a changed policy baseline |
| concurrency | two processes rematerializing the same key take a lock on the staging path; the second waits and then hits the cache |

# 8. Concurrency and Resources

Functions are independent after verification (the `body_size` prefix of each body in `FLOW` allows parallel parsing; the entity table is parsed first so every callee type is known), so lowering parallelizes per function with deterministic commit order ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 8). Memory is bounded by the module size times a small factor plus per-function tables; the VRE enforces its configured limits ([`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md)). The procedure never blocks the rest of the VRE: it runs in the seal agent's worker and reports through the asynchronous interface.

# 9. Worked Walk-Through

A Linux x86-64 vendor ships `app.sealed` with a Linux x86-64 slice and a VBF payload (library `demo_sum` linked into the application). A user on macOS Apple Silicon runs it:

| Step | What happens |
| :-: | :--- |
| 1 | the VRE finds no `aarch64-apple-darwin` slice and policy allows rematerialization |
| 2 | manifest signature verified against the trust store; content key unwrapped; payload decrypted |
| 3 | the 96-byte header, the section table, the VLZ decode of the compressed `FLOW` and the three-way hash agreement pass |
| 4 | features supported; no `SPEC`; `TREQ` has a variant set with an `aarch64` alternative and a `true` default, so the target is covered |
| 5 | verify passes (the `IMPI` entry for `$std` is resolved by `core_hash` in the local module store) |
| 6 | variants selected for `aarch64`/`darwin`; `layout.*` folded with 8-byte pointers and 16 KiB pages; AArch64 object emitted |
| 7 | linked against the local `$std` objects; Mach-O ad-hoc signature applied by the linker |
| 8 | export interface hash matches the manifest |
| 9 | installed by rename; provenance record written; cache entry added |
| 10 | plaintext erased; the program runs |

# 10. Unified 64-Bit Framing, UVCF, and `adv-math-calc` in VRE (Additive)

| VRE Phase | Requirement |
| :--- | :--- |
| **Step 3 (UVCF Unwrapping)** | Unwrap UVCF segments ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md), `[Count:32 \| Value:32]` + `K*N` payload, `Domain 26` subtype `3` `N=64` for 64-bit word streams). For `compressed=1` (`[codec:16][raw_length:64][frame]`), enforce `raw_length` and the `1024×` cap before decompression; honor `encrypted=1` and `sealed=1` wrappers on `N=8` byte scalar segments. |
| **Steps 4–5 (MSB Classifiers & DAG Verify)** | Validate 64-bit MSB classifiers `[Byte 7 MSB Classifier:8 \| Bytes 6..4 Header:24 \| Bytes 3..0 Payload/IDs:32]`: reject reserved `0x05–0x1F` (`27`) and unassigned `0x25–0x7F` (`91`); check session capability grants for `0x01` Fast-Ctrl (`__pipeline__`/`__vetragot__`/`__vctrl__` `n >> 10,000` async tasks) and `0x80` User IRQs (`R3<->R3` + `0x80->0x01` chaining); verify `0x84` containers against `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1`, `D_32` (`0x21`), piecewise breakpoints) and `GRAD(42)`/`GRPH(8)`/`INOD(16)`/`ELNK(41)` DAGs. |
| **Steps 5–6 (Error Band & Lowering)** | Report verification/lowering failures via the `0x00` 56-bit Error Band (`[0x00:8 \| ns:24 \| local:32]`, `err.vrg`, `ns` `0..16777215`) alongside Section 5 registry entries; lower `0x02` (`$vmem`), `0x03` (Dunders & Kernels), `0x04` (Translational Engine Forward path), `0x20–0x24` system domains, and `0x82–0x84` dynamic packages/imports/modules. |

# 11. Cross-Links

[`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md) · [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) · [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md)
